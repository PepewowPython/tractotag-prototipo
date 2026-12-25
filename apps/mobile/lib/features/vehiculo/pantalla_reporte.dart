import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/proveedores.dart';
import '../../core/domain/vencimientos.dart';
import '../registros/formulario.dart';
import '../../core/idioma.dart';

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
      final dia = desde?.toIso8601String().substring(0, 10);
      final url = await linea.reporte(widget.vehiculoId, {
        'formato': _formato,
        'incluir_fotos': _formato == 'pdf' && _fotos,
        'desde': ?dia,
      });
      if (ref.read(demoProvider)) {
        if (mounted) unawaited(context.push(Uri(path: url, queryParameters: {'desde': ?dia}).toString()));
        return;
      }
      if (!await linea.abrir(url)) throw StateError('sin navegador');
    }).catchError((Object _) => tr('No hay una app para abrir el reporte en este celular.'));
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
      titulo: tr('Reporte para auditoría'),
      detalle: tr('{0}Trabajos, responsables, kilometraje y novedades. Necesita señal.', [v == null ? '' : '${placa(v.placa)}. ']),
      accion: _generando ? tr('Generando…') : tr('Generar reporte'),
      alGuardar: _generando ? null : _generar,
      error: _error,
      campos: [
        Campo(
          tr('Período'),
          Opciones<int?>(
            opciones: {1: tr('Último mes'), 3: tr('3 meses'), 12: tr('Último año'), null: tr('Todo')},
            elegida: _meses,
            alElegir: (m) => setState(() => _meses = m),
          ),
        ),
        Campo(
          tr('Formato'),
          Opciones(opciones: {'pdf': 'PDF', 'xlsx': tr('Excel')}, elegida: _formato, alElegir: (f) => setState(() => _formato = f)),
        ),
        if (_formato == 'pdf')
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _fotos,
              onChanged: (x) => setState(() => _fotos = x),
              title: Text(tr('Incluir fotos'), style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
      ],
    );
  }
}
