import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distancia.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vehiculo.dart';
import '../../core/domain/vencimientos.dart';
import '../registros/formulario.dart';
import '../../core/idioma.dart';

/// Crear una tarea o cambiarle el vencimiento (RF-26). Jefe y administrador; funciona sin señal.
class FormularioTarea extends ConsumerStatefulWidget {
  const FormularioTarea({this.id, this.vehiculo, this.posicion, super.key});

  /// Con id se edita; sin él se crea.
  final String? id;
  final String? vehiculo;
  final String? posicion;

  @override
  ConsumerState<FormularioTarea> createState() => _FormularioTareaState();
}

class _FormularioTareaState extends ConsumerState<FormularioTarea> {
  final _km = TextEditingController();
  final _horas = TextEditingController();
  late String? _vehiculo = widget.vehiculo;
  late String? _posicion = widget.posicion;
  String? _plantilla;
  String? _tecnico;
  DateTime? _fecha;

  /// Los kilómetros exactos que se propusieron.
  int? _propuesto;
  TareasAbiertasResult? _antes;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _km.dispose();
    _horas.dispose();
    super.dispose();
  }

  /// El vencimiento que tendría si se repitiera desde hoy. Se puede cambiar.
  void _proponer(PlantillasTareaData p, FlotaResult v) {
    final km = p.intervaloKm ?? p.kmTrasDisparo;
    _propuesto = km == null ? null : v.km + km;
    _km.text = km == null ? '' : '${aUnidad(v.km + km)}';
    _fecha = p.intervaloDias == null ? null : DateTime.now().add(Duration(days: p.intervaloDias!));
    _horas.text = p.intervaloHoras == null || v.horas == null ? '' : '${v.horas! + p.intervaloHoras!}';
  }

  String? _dia(DateTime? f) => f?.toIso8601String().substring(0, 10);

  Future<void> _guardar(FlotaResult v, List<Posicione> lugares) async {
    final a = _antes;
    final km = leerKm(_km.text, antes: a?.venceKm ?? _propuesto);
    final horas = int.tryParse(_horas.text);
    final abiertas = ref.read(tareasProvider).value ?? const <TareasAbiertasResult>[];
    final error = a == null && _plantilla == null
        ? tr('Elija qué hay que hacer.')
        : a == null && lugares.isNotEmpty && _posicion == null
        ? tr('Elija en qué pieza se hace.')
        : km == null && _fecha == null && horas == null
        ? tr('Escriba a qué kilometraje o en qué fecha vence.')
        : a == null && abiertas.any((t) => t.vehiculoId == v.id && t.plantillaId == _plantilla && t.posicionId == _posicion)
        ? tr('Esa tarea ya está abierta en esa pieza. Cámbiele el vencimiento desde la lista.')
        : null;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;
    final vence = {'vence_km': km, 'vence_fecha': _dia(_fecha), 'vence_horas': horas};
    final espacio = await ref.read(espacioProvider.future);
    if (a == null) {
      await espacio.base.guardar(
        [
          CambioLocal(
            'tareas_programadas',
            'insert',
            nuevoId(),
            {
              'vehiculo_id': v.id,
              'plantilla_id': _plantilla,
              'posicion_id': ?_posicion,
              for (final MapEntry(:key, :value) in vence.entries) key: ?value,
              'asignada_a': ?_tecnico,
            },
            soloLocal: {'estado': _tecnico == null ? 'pendiente' : 'asignada'},
          ),
        ],
        titulo: tr('Tarea nueva'),
        detalle: placa(v.placa),
      );
    } else {
      final viejos = {'vence_km': a.venceKm, 'vence_fecha': a.venceFecha?.substring(0, 10), 'vence_horas': a.venceHoras};
      final cambios = {
        for (final MapEntry(:key, :value) in vence.entries)
          if (value != viejos[key]) key: value,
      };
      if (cambios.isNotEmpty) {
        await espacio.base.guardar(
          [CambioLocal('tareas_programadas', 'update', a.id, cambios)],
          titulo: tr('Vencimiento de la tarea'),
          detalle: '${trDato(a.tarea)}, ${placa(v.placa)}',
        );
      }
    }
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(a == null ? tr('Tarea creada') : tr('Vencimiento cambiado'))));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final flota = ref.watch(flotaProvider).value;
    final tareas = ref.watch(tareasProvider).value;
    final plantillas = ref.watch(plantillasProvider).value;
    if (flota == null || tareas == null || plantillas == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (widget.id != null && _antes == null) {
      _antes = tareas.where((t) => t.id == widget.id).firstOrNull;
      if (_antes case final a?) {
        _vehiculo = a.vehiculoId;
        _km.text = '${a.venceKm ?? ''}';
        _horas.text = '${a.venceHoras ?? ''}';
        _fecha = a.venceFecha == null ? null : DateTime.parse(a.venceFecha!);
      }
    }
    final a = _antes;
    final v = flota.where((x) => x.datos.id == _vehiculo).firstOrNull?.datos;
    if (widget.id != null && (a == null || v == null)) {
      return Scaffold(
        appBar: AppBar(),
        body: Padding(padding: EdgeInsets.all(Medidas.margen), child: Text(tr('Esta tarea ya está cerrada.'))),
      );
    }
    final sesion = ref.watch(sesionProvider);
    final posiciones = v == null ? const <Posicione>[] : ref.watch(posicionesProvider(v.id)).value ?? const <Posicione>[];
    final fija = posiciones.where((p) => p.id == widget.posicion).firstOrNull;
    final tipos = {for (final p in posiciones) p.tipo};
    final posibles = [
      for (final p in plantillas)
        if (p.activo &&
            v != null &&
            aplicaA(p.aplicaA, v.tipo) &&
            (fija != null ? p.tipoPosicion == fija.tipo : p.tipoPosicion == null || tipos.contains(p.tipoPosicion)))
          p,
    ];
    final plantilla = posibles.where((p) => p.id == _plantilla).firstOrNull;
    final lugares = plantilla?.tipoPosicion == null || fija != null
        ? const <Posicione>[]
        : (posiciones.where((p) => p.tipo == plantilla!.tipoPosicion).toList()..sort((x, y) => x.codigo.compareTo(y.codigo)));
    final tecnicos = ref.watch(tecnicosProvider).value ?? const <TecnicosResult>[];
    void limpiar() => setState(() => _error = null);

    return Formulario(
      titulo: a == null ? tr('Crear tarea') : tr('Cambiar vencimiento'),
      detalle: a == null
          ? (v == null
                ? tr('Elija el vehículo y qué hay que hacerle.')
                : [placa(v.placa), if (fija != null) trDato(fija.nombre)].join(', '))
          : [trDato(a.tarea), placa(v!.placa), if (a.posicion case final x?) trDato(x)].join(', '),
      accion: a == null ? tr('Crear tarea') : tr('Guardar vencimiento'),
      alGuardar: _guardando || v == null ? null : () => _guardar(v, lugares),
      error: _error,
      campos: [
        if (a == null && widget.vehiculo == null)
          Campo(
            tr('Vehículo'),
            Opciones(
              opciones: {for (final x in flota) x.datos.id: placa(x.datos.placa)},
              elegida: _vehiculo,
              alElegir: (id) => setState(() {
                _vehiculo = id;
                _plantilla = _posicion = _error = null;
              }),
            ),
          ),
        if (a == null && v != null)
          Campo(
            tr('Qué hay que hacer'),
            posibles.isEmpty
                ? Text(tr('El catálogo no tiene tareas para esta pieza. El administrador las agrega.'))
                : Opciones(
                    opciones: {for (final p in posibles) p.id: trDato(p.nombre)},
                    elegida: _plantilla,
                    alElegir: (id) => setState(() {
                      _plantilla = id;
                      _error = null;
                      if (fija == null) {
                        final suyos = posiciones.where((x) => x.tipo == posibles.firstWhere((p) => p.id == id).tipoPosicion).toList();
                        _posicion = suyos.length == 1 ? suyos.single.id : null;
                      }
                      _proponer(posibles.firstWhere((p) => p.id == id), v);
                    }),
                  ),
          ),
        if (a == null && lugares.length > 1)
          Campo(
            tr('En qué pieza'),
            Opciones(
              opciones: {for (final p in lugares) p.id: trDato(p.nombre)},
              elegida: _posicion,
              alElegir: (id) => setState(() {
                _posicion = id;
                _error = null;
              }),
            ),
          ),
        if (a != null || plantilla != null) ...[
          Campo(
            tr('Vence a los'),
            TextField(
              key: const Key('vence-km'),
              controller: _km,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
              onChanged: (_) => limpiar(),
              decoration: InputDecoration(suffixText: siglaDistancia),
            ),
          ),
          const SizedBox(height: 6),
          Text(tr('Va en {0} km.', [distancia(v!.km)]), style: Theme.of(context).textTheme.bodySmall),
          if (v.horas != null)
            Campo(
              tr('O a las'),
              TextField(
                key: const Key('vence-horas'),
                controller: _horas,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                onChanged: (_) => limpiar(),
                decoration: InputDecoration(suffixText: tr('horas de motor')),
              ),
            ),
          Campo(
            tr('O en la fecha'),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final hoy = DateTime.now();
                      final f = await showDatePicker(
                        context: context,
                        initialDate: _fecha == null || _fecha!.isBefore(hoy) ? hoy : _fecha!,
                        firstDate: DateTime(hoy.year, hoy.month, hoy.day),
                        lastDate: DateTime(hoy.year + 10),
                      );
                      if (f != null) setState(() => _fecha = f);
                    },
                    child: Text(_fecha == null ? tr('Elegir fecha') : fechaCorta(_fecha!)),
                  ),
                ),
                if (_fecha != null)
                  IconButton(tooltip: tr('Quitar fecha'), onPressed: () => setState(() => _fecha = null), icon: const Icon(Icons.close)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(tr('Vence con lo primero que se cumpla.'), style: Theme.of(context).textTheme.bodySmall),
        ],
        if (a == null && plantilla != null && (sesion?.asignaTareas ?? false) && tecnicos.isNotEmpty)
          Campo(
            tr('Quién la hace (opcional)'),
            Opciones<String?>(
              opciones: {null: tr('Sin asignar'), for (final t in tecnicos) t.id: t.nombre},
              elegida: _tecnico,
              alElegir: (t) => setState(() => _tecnico = t),
            ),
          ),
      ],
    );
  }
}
