import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/proveedores.dart';
import '../../core/domain/vencimientos.dart';
import '../registros/formulario.dart';

/// El mismo día, meses atrás. Si ese mes es más corto, su último día: el 31 de marzo menos un mes es el 28 de febrero.
DateTime haceMeses(DateTime hoy, int meses) =>
    DateTime(hoy.year, hoy.month - meses, min(hoy.day, DateTime(hoy.year, hoy.month - meses + 1, 0).day));

/// Historial del vehículo para la auditoría PESV (RF-21). Lo arma el servidor, que tiene todo y no solo los últimos 12 meses.
class PantallaReporte extends ConsumerStatefulWidget {
  const PantallaReporte(this.vehiculoId, {super.key});
  final String vehiculoId;

  @override
  ConsumerState<PantallaReporte> createState() => _PantallaReporteState();
}

class _PantallaReporteState extends ConsumerState<PantallaReporte> {
  String _formato = 'pdf';
  int? _meses = 12;
  bool _fotos = true;
  bool _generando = false;
  String? _error;

  Future<void> _generar() async {
    setState(() {
      _generando = true;
      _error = null;
    });
    final hoy = DateTime.now();
    final desde = _meses == null ? null : haceMeses(hoy, _meses!);
    final linea = ref.read(enLineaProvider);
    final error = await intentar(() async {
      final url = await linea.reporte(widget.vehiculoId, {
        'formato': _formato,
        'incluir_fotos': _formato == 'pdf' && _fotos,
        'desde': ?desde?.toIso8601String().substring(0, 10),
      });
      if (!await linea.abrir(url)) throw StateError('sin navegador');
    }).catchError((Object _) => 'No hay una app para abrir el reporte en este celular.');
    if (!mounted) return;
    setState(() {
      _generando = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(flotaProvider).value?.where((x) => x.datos.id == widget.vehiculoId).firstOrNull?.datos;
    return Formulario(
      titulo: 'Reporte para auditoría',
      detalle: '${v == null ? '' : '${placa(v.placa)}. '}Trabajos, responsables, kilometraje y novedades. Necesita señal.',
      accion: _generando ? 'Generando…' : 'Generar reporte',
      alGuardar: _generando ? null : _generar,
      error: _error,
      campos: [
        Campo(
          'Período',
          Opciones<int?>(
            opciones: const {1: 'Último mes', 3: '3 meses', 12: 'Último año', null: 'Todo'},
            elegida: _meses,
            alElegir: (m) => setState(() => _meses = m),
          ),
        ),
        Campo(
          'Formato',
          Opciones(opciones: const {'pdf': 'PDF', 'xlsx': 'Excel'}, elegida: _formato, alElegir: (f) => setState(() => _formato = f)),
        ),
        if (_formato == 'pdf')
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _fotos,
              onChanged: (x) => setState(() => _fotos = x),
              title: Text('Incluir fotos', style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
      ],
    );
  }
}
