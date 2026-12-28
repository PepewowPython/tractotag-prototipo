import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distancia.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import 'campos_resultado.dart';
import 'formulario.dart';
import '../../core/idioma.dart';

/// Un dato que pide la plantilla de la tarea: {"clave":"torque_nm","tipo":"numero","min":400}
class DatoRequerido {
  DatoRequerido.deJson(Map<String, dynamic> j) : clave = j['clave'] as String, esNumero = j['tipo'] == 'numero', minimo = j['min'] as num?;
  final String clave;
  final bool esNumero;
  final num? minimo;

  static Map<String, (String, String?)> get _conocidos => {
    'torque_nm': (tr('Torque aplicado'), 'N·m'),
    'litros': (tr('Aceite usado'), tr('litros')),
    'referencia_aceite': (tr('Referencia del aceite'), null),
    'flecha_mm': (tr('Flecha de la ballesta'), 'mm'),
    'presion_psi': (tr('Presión'), 'psi'),
  };

  String get nombre {
    if (_conocidos[clave] case (final n, _)) return n;
    final t = clave.replaceAll('_', ' ');
    return t[0].toUpperCase() + t.substring(1);
  }

  String? get unidad => _conocidos[clave]?.$2;

  /// El valor escrito, o el mensaje que explica qué corregir.
  (Object?, String?) leer(String texto) {
    final t = texto.trim();
    if (t.isEmpty) return (null, tr('Falta: {0}.', [enFrase(nombre)]));
    if (!esNumero) return (t, null);
    final n = num.tryParse(t.replaceAll(',', '.'));
    if (n == null) return (null, tr('{0} debe ser un número.', [nombre]));
    if (minimo != null && n < minimo!) {
      return (
        null,
        tr('{0}: el mínimo es {1}{2}. Revise el dato o márquelo como rechazado.', [nombre, minimo, unidad == null ? '' : ' $unidad']),
      );
    }
    return (n, null);
  }
}

/// "Requinteo de tuercas de rueda" → "Guardar requinteo"
String accionGuardar(String tarea) =>
    idiomaActual != Idioma.es ? tr('Guardar el trabajo') : tr('Guardar {0}', [tarea.split(' ').first.toLowerCase()]);

class PantallaTarea extends ConsumerStatefulWidget {
  const PantallaTarea(this.id, {super.key});
  final String id;

  @override
  ConsumerState<PantallaTarea> createState() => _PantallaTareaState();
}

class _PantallaTareaState extends ConsumerState<PantallaTarea> {
  final _abierto = DateTime.now();
  TareasAbiertasResult? _tarea;
  List<DatoRequerido> _datos = const [];
  final _campos = <String, TextEditingController>{};
  final _km = TextEditingController();
  final _notas = TextEditingController();
  String _resultado = 'aprobado';
  List<FotoTomada> _fotos = const [];
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [..._campos.values, _km, _notas]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar(FlotaResult v) async {
    final t = _tarea!;
    final rechazado = _resultado == 'rechazado';
    final mediciones = <String, Object?>{};
    String? error;
    for (final d in _datos) {
      final texto = _campos[d.clave]!.text;
      if (rechazado) {
        // Lo que no pasó puede quedar por debajo del mínimo, o no haberse podido medir.
        final valor = d.esNumero ? num.tryParse(texto.trim().replaceAll(',', '.')) : texto.trim();
        if (texto.trim().isNotEmpty && valor != null) mediciones[d.clave] = valor;
        continue;
      }
      final (valor, falla) = d.leer(texto);
      error ??= falla;
      mediciones[d.clave] = valor;
    }
    if (_tornillo != null) mediciones['tornillo'] = _tornillo;
    final km = leerKm(_km.text, antes: v.km);
    if (km == null || km <= 0) error ??= tr('Escriba el kilometraje que marca el tablero.');
    final notas = _notas.text.trim();
    error ??= faltaEnResultado(_resultado, notas, _fotos);
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;

    final usuario = ref.read(sesionProvider)!.usuarioId;
    final espacio = await ref.read(espacioProvider.future);
    final id = nuevoId();
    final ahora = DateTime.now().toUtc().toIso8601String();
    await espacio.base.guardar(
      [
        if (km! > v.km) lecturaKm(v.id, km, ahora, usuario),
        CambioLocal('intervenciones', 'insert', id, {
          'vehiculo_id': v.id,
          'posicion_id': ?t.posicionId,
          'tarea_id': t.id,
          'tipo': 'tarea',
          'km': km,
          'realizado_en': ahora,
          'realizado_por': usuario,
          'segundos_registro': ?segundosDesde(_abierto),
          'resultado': _resultado,
          'mediciones': mediciones,
          if (notas.isNotEmpty) 'observaciones': notas,
        }),
      ],
      titulo: trDato(t.tarea),
      detalle: [placa(v.placa), if (t.posicion case final x?) trDato(x)].join(', '),
      fotos: _fotos,
      fotosDe: ('intervencion_id', id),
    );
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Trabajo guardado en el celular'))));
    context.pop();
  }

  String? _tornillo;

  /// El torque de la ficha técnica, en las dos unidades de las llaves. Si no hay ficha se dice, y no se sugiere el de otro vehículo.
  List<Widget> _recomendado(TareasAbiertasResult t, FlotaResult v) {
    final ficha = ref.watch(fichaTecnicaProvider).value;
    if (ficha == null) return const [];
    final torques = ficha.torques(t.sistema == 'ruedas' ? 'rueda' : 'grapas', (
      tipo: v.tipo,
      marca: v.marca,
      modelo: v.modelo,
      motor: v.motor,
    ));
    if (torques.isEmpty) {
      return [
        SizedBox(height: 16),
        Aviso(tr('No tenemos la ficha de este vehículo. Use el torque de su manual o pregúntelo en el concesionario.')),
      ];
    }
    final elegido = torques.length == 1 ? torques.single : torques.where((x) => x.tornillo == _tornillo).firstOrNull;
    final puesto = num.tryParse(_campos['torque_nm']!.text.replaceAll(',', '.'));
    final fuera = elegido != null && puesto != null && (puesto < elegido.min! || puesto > elegido.max!);
    return [
      if (torques.length > 1)
        Campo(
          tr('Tornillo'),
          Opciones(
            opciones: {for (final x in torques) x.tornillo!: tr(x.tornillo!)},
            elegida: _tornillo,
            alElegir: (x) => setState(() => _tornillo = x),
          ),
        ),
      const SizedBox(height: 16),
      Aviso(
        elegido == null
            ? tr('Elija la medida del tornillo para ver el torque recomendado.')
            : [
                fuera ? tr('Fuera de lo recomendado: {0}.', [elegido.rango]) : tr('Recomendado: {0}.', [elegido.rango]),
                if (torques.length == 1 && elegido.tornillo != null) tr('Tornillo {0}.', [tr(elegido.tornillo!)]),
                if (elegido.nota case final x?) tr(x),
                tr('Si el manual del vehículo dice otra cosa, use el manual.'),
              ].join(' '),
        icono: fuera ? Icons.warning_amber_rounded : Icons.build_outlined,
        estado: fuera ? Estado.amarillo : null,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tareas = ref.watch(tareasProvider).value;
    final flota = ref.watch(flotaProvider).value;
    // La tarea se toma una vez: al guardar deja de estar abierta y la pantalla todavía se ve.
    if (_tarea == null && tareas != null) {
      _tarea = tareas.where((t) => t.id == widget.id).firstOrNull;
      if (_tarea case final t?) {
        _datos = [for (final d in jsonDecode(t.datosRequeridos) as List) DatoRequerido.deJson((d as Map).cast())];
        for (final d in _datos) {
          _campos[d.clave] = TextEditingController();
        }
      }
    }
    final t = _tarea;
    final v = flota?.where((x) => x.datos.id == t?.vehiculoId).firstOrNull?.datos;
    if (t == null || v == null) {
      return Scaffold(
        appBar: AppBar(),
        body: tareas == null || flota == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(padding: EdgeInsets.all(Medidas.margen), child: Aviso(tr('Esta tarea ya se registró o se canceló.'))),
      );
    }
    if (_km.text.isEmpty && !_guardando && _error == null) _km.text = '${aUnidad(v.km)}';

    return Formulario(
      titulo: trDato(t.tarea),
      detalle: [placa(v.placa), if (t.posicion case final x?) trDato(x)].join(', '),
      accion: accionGuardar(t.tarea),
      alGuardar: _guardando ? null : () => _guardar(v),
      error: _error,
      campos: [
        if (_datos.any((d) => d.clave == 'torque_nm')) ..._recomendado(t, v),
        for (final (i, d) in _datos.indexed)
          Campo(
            d.nombre,
            TextField(
              key: Key('dato-${d.clave}'),
              controller: _campos[d.clave],
              autofocus: i == 0,
              style: d.esNumero ? cifraGrande : null,
              keyboardType: d.esNumero ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
              inputFormatters: [
                if (d.esNumero) FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                LengthLimitingTextInputFormatter(d.esNumero ? 8 : 80),
              ],
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(suffixText: d.unidad),
            ),
          ),
        Campo(
          tr('Kilometraje'),
          TextField(
            key: const Key('km-tarea'),
            controller: _km,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
            onChanged: (_) => setState(() => _error = _km.text.isEmpty ? tr('Escriba el kilometraje que marca el tablero.') : null),
            decoration: InputDecoration(suffixText: siglaDistancia),
          ),
        ),
        ...camposResultado(
          context,
          resultado: _resultado,
          notas: _notas,
          fotos: _fotos,
          alResultado: (x) => setState(() {
            _resultado = x;
            _error = null;
          }),
          alFotos: (f) => setState(() {
            _fotos = f;
            _error = null;
          }),
          alEscribir: () => setState(() => _error = null),
        ),
        if (_resultado == 'rechazado')
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(tr('La tarea sigue pendiente hasta que se apruebe.'), style: Theme.of(context).textTheme.bodySmall),
          ),
      ],
    );
  }
}
