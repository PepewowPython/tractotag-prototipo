import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/tablero.dart';
import '../../core/domain/vencimientos.dart';
import 'campo_fotos.dart';
import 'formulario.dart';

const _tablero = 'Luz del tablero';
const _lugares = ['Llantas', 'Suspensión', 'Frenos', 'Motor', _tablero, 'Luces', 'Otro'];

/// Algo que anda mal y el taller debe saber. Lo usa sobre todo el conductor, en la vía.
class PantallaNovedad extends ConsumerStatefulWidget {
  const PantallaNovedad(this.vehiculoId, {super.key});
  final String vehiculoId;

  @override
  ConsumerState<PantallaNovedad> createState() => _PantallaNovedadState();
}

class _PantallaNovedadState extends ConsumerState<PantallaNovedad> {
  final _descripcion = TextEditingController();
  final _km = TextEditingController();
  final _spn = TextEditingController();
  final _fmi = TextEditingController();
  Set<String> _luces = const {};
  List<FotoTomada> _fotos = const [];
  String? _lugar;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_descripcion, _km, _spn, _fmi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar(FlotaResult v, Tablero? tablero) async {
    final escrito = _descripcion.text.trim();
    final spn = int.tryParse(_spn.text);
    final deTablero = _lugar == _tablero ? tablero?.resumen(_luces, spn, int.tryParse(_fmi.text)) ?? '' : '';
    final texto = [deTablero, escrito].where((t) => t.isNotEmpty).join('. ');
    final error = _lugar == null
        ? 'Elija dónde es.'
        : _lugar == _tablero && spn == null && _fmi.text.isNotEmpty
        ? 'Escriba también el SPN, el primer número del código.'
        : texto.isEmpty && _lugar == _tablero
        ? 'Elija la luz, escriba el código o cuente qué pasa.'
        : texto.isEmpty
        ? 'Escriba qué pasa.'
        : null;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;

    final usuario = ref.read(sesionProvider)!.usuarioId;
    final espacio = await ref.read(espacioProvider.future);
    final ahora = DateTime.now().toUtc().toIso8601String();
    final km = int.tryParse(_km.text);
    final id = nuevoId();
    await espacio.base.guardar(
      [
        if (km != null && km > v.km) lecturaKm(v.id, km, ahora, usuario),
        // La base no tiene un campo para el lugar: va al comienzo de la descripción.
        CambioLocal('novedades', 'insert', id, {
          'vehiculo_id': v.id,
          'descripcion': _lugar == 'Otro' ? texto : '$_lugar: $texto',
          'km': ?km,
          'reportado_en': ahora,
          'reportado_por': usuario,
        }),
      ],
      titulo: 'Novedad',
      detalle: placa(v.placa),
      fotos: _fotos,
      fotosDe: ('novedad_id', id),
    );
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Novedad guardada en el celular')));
    context.pop();
  }

  List<Widget> _camposTablero(Tablero tablero) {
    final textos = Theme.of(context).textTheme;
    final elegidas = [
      for (final l in tablero.luces)
        if (_luces.contains(l.id)) l,
    ]..sort((a, b) => b.urgencia.index - a.urgencia.index);
    final spn = int.tryParse(_spn.text);
    Widget numero(String nombre, String clave, TextEditingController c, int largo) => Expanded(
      child: TextField(
        key: Key(clave),
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(largo)],
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(labelText: nombre),
      ),
    );
    return [
      Campo(
        '¿Cuáles están encendidas?',
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final l in tablero.luces)
              Pildora(
                l.nombre,
                elegida: _luces.contains(l.id),
                alTocar: () => setState(() {
                  _luces = _luces.contains(l.id) ? ({..._luces}..remove(l.id)) : {..._luces, l.id};
                  _error = null;
                }),
              ),
          ],
        ),
      ),
      for (final l in elegidas)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Aviso(
            '${l.urgencia.texto}. ${l.nombre}: ${l.hacer}',
            icono: l.urgencia == Urgencia.pare ? Icons.error_outline : Icons.info_outline,
            estado: l.urgencia.estado,
          ),
        ),
      if (elegidas.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(
          'Son indicaciones de Cummins y Freightliner. Si el manual de su vehículo dice otra cosa, siga el manual.',
          style: textos.bodySmall,
        ),
      ],
      Campo(
        'Código de falla (opcional)',
        Row(children: [numero('SPN', 'spn', _spn, 6), const SizedBox(width: 12), numero('FMI', 'fmi', _fmi, 2)]),
      ),
      if (spn != null) ...[
        const SizedBox(height: 6),
        Text(
          tablero.significado(spn, int.tryParse(_fmi.text)) ?? 'Este código no está en la lista. Guárdelo igual: el taller lo busca.',
          style: textos.bodyMedium,
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final flota = ref.watch(flotaProvider).value;
    final v = flota?.where((x) => x.datos.id == widget.vehiculoId).firstOrNull?.datos;
    if (v == null) {
      return Scaffold(
        appBar: AppBar(),
        body: flota == null
            ? const Center(child: CircularProgressIndicator())
            : const Padding(padding: EdgeInsets.all(Medidas.margen), child: Aviso('Este vehículo ya no está a su cargo.')),
      );
    }
    final tablero = ref.watch(tableroProvider).value;
    return Formulario(
      titulo: 'Reportar novedad',
      detalle: '${placa(v.placa)}, el taller la verá con su nombre y la hora',
      accion: 'Guardar novedad',
      alGuardar: _guardando ? null : () => _guardar(v, tablero),
      error: _error,
      campos: [
        Campo('Fotos (opcional)', CampoFotos(fotos: _fotos, alCambiar: (f) => setState(() => _fotos = f))),
        Campo(
          '¿Dónde es?',
          Opciones(
            opciones: {for (final l in _lugares) l: l},
            elegida: _lugar,
            alElegir: (l) => setState(() {
              _lugar = l;
              _error = null;
            }),
          ),
        ),
        if (_lugar == _tablero && tablero != null) ..._camposTablero(tablero),
        Campo(
          _lugar == _tablero ? '¿Qué más pasa? (opcional)' : '¿Qué pasa?',
          TextField(
            key: const Key('descripcion'),
            controller: _descripcion,
            minLines: 2,
            maxLines: 5,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() => _error = null),
          ),
        ),
        Campo(
          'Kilometraje (opcional)',
          TextField(
            key: const Key('km-novedad'),
            controller: _km,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
            decoration: InputDecoration(suffixText: 'km', hintText: 'El último es ${miles(v.km)}'),
          ),
        ),
      ],
    );
  }
}
