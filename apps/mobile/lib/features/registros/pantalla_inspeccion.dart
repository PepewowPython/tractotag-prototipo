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

/// Revisar una posición sin que haya una tarea. La última inspección le da el color (RN-06): si no pasa, queda en rojo
/// hasta que otra inspección la apruebe.
class PantallaInspeccion extends ConsumerStatefulWidget {
  const PantallaInspeccion(this.posicionId, {super.key});
  final String posicionId;

  @override
  ConsumerState<PantallaInspeccion> createState() => _PantallaInspeccionState();
}

class _PantallaInspeccionState extends ConsumerState<PantallaInspeccion> {
  final _abierto = DateTime.now();
  late final Future<Posicione?> _posicion = _leer();
  final _km = TextEditingController();
  final _notas = TextEditingController();
  String _resultado = 'aprobado';
  List<FotoTomada> _fotos = const [];
  bool _guardando = false;
  bool _kmPuesto = false;
  String? _error;

  Future<Posicione?> _leer() async {
    final base = (await ref.read(espacioProvider.future)).base;
    return (base.select(base.posiciones)..where((p) => p.id.equals(widget.posicionId))).getSingleOrNull();
  }

  @override
  void dispose() {
    _km.dispose();
    _notas.dispose();
    super.dispose();
  }

  Future<void> _guardar(Posicione p, FlotaResult v) async {
    final km = leerKm(_km.text, antes: v.km);
    final notas = _notas.text.trim();
    final error = km == null || km <= 0 ? tr('Escriba el kilometraje que marca el tablero.') : faltaEnResultado(_resultado, notas, _fotos);
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;
    final usuario = ref.read(sesionProvider)!.usuarioId;
    final espacio = await ref.read(espacioProvider.future);
    final ahora = DateTime.now().toUtc().toIso8601String();
    final id = nuevoId();
    await espacio.base.guardar(
      [
        if (km! > v.km) lecturaKm(v.id, km, ahora, usuario),
        CambioLocal('intervenciones', 'insert', id, {
          'vehiculo_id': v.id,
          'posicion_id': p.id,
          'tipo': 'inspeccion',
          'km': km,
          'realizado_en': ahora,
          'realizado_por': usuario,
          'segundos_registro': ?segundosDesde(_abierto),
          'resultado': _resultado,
          if (notas.isNotEmpty) 'observaciones': notas,
        }),
      ],
      titulo: tr('Inspección'),
      detalle: [placa(v.placa), trDato(p.nombre)].join(', '),
      fotos: _fotos,
      fotosDe: ('intervencion_id', id),
    );
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Inspección guardada en el celular'))));
    context.pop();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _posicion,
    builder: (context, lectura) {
      final p = lectura.data;
      final v = ref.watch(flotaProvider).value?.where((x) => x.datos.id == p?.vehiculoId).firstOrNull?.datos;
      if (p == null || v == null) {
        return Scaffold(
          appBar: AppBar(),
          body: lectura.connectionState != ConnectionState.done
              ? const Center(child: CircularProgressIndicator())
              : Padding(padding: EdgeInsets.all(Medidas.margen), child: Aviso(tr('Esta posición ya no está en la flota.'))),
        );
      }
      if (!_kmPuesto) {
        _kmPuesto = true;
        _km.text = '${aUnidad(v.km)}';
      }
      void limpiar() => setState(() => _error = null);
      return Formulario(
        titulo: tr('Inspeccionar'),
        detalle: [placa(v.placa), trDato(p.nombre)].join(', '),
        accion: tr('Guardar inspección'),
        alGuardar: _guardando ? null : () => _guardar(p, v),
        error: _error,
        campos: [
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
            alEscribir: limpiar,
          ),
          Campo(
            tr('Kilometraje'),
            TextField(
              key: const Key('km-inspeccion'),
              controller: _km,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
              onChanged: (_) => limpiar(),
              decoration: InputDecoration(suffixText: siglaDistancia),
            ),
          ),
        ],
      );
    },
  );
}
