import 'package:drift/drift.dart' show Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/piezas_ui.dart';
import '../app/proveedores.dart';
import '../app/theme.dart';
import '../core/db/base_local.dart';
import '../core/domain/tablero.dart';
import '../core/domain/vencimientos.dart';
import '../core/idioma.dart';

typedef RenglonReporte = ({String titulo, String detalle, String? nota});
typedef ReporteDemo = ({List<RenglonReporte> trabajos, List<RenglonReporte> novedades, List<RenglonReporte> repuestos});

/// Lo mismo que lleva el reporte del servidor (apps/api/src/reportes), con lo que hay en el celular.
Future<ReporteDemo> armarReporte(BaseLocal base, String vehiculo, String? desde) async {
  Future<List<Map<String, Object?>>> leer(String sql, List<Object> valores) async => [
    for (final r in await base.customSelect(sql, variables: [for (final v in valores) Variable(v)]).get()) r.data,
  ];
  String dia(Object? iso) => fechaCorta(DateTime.parse(iso! as String).toLocal());
  String unir(Iterable<Object?> partes, [String con = ', ']) => partes.whereType<String>().where((x) => x.isNotEmpty).join(con);

  final trabajos = await leer(
    '''SELECT i.tipo, i.km, i.realizado_en, i.resultado, i.observaciones, pt.nombre AS tarea, pos.nombre AS posicion, u.nombre AS quien,
         trim(coalesce(ps.marca, '') || ' ' || coalesce(ps.codigo, '')) AS sale, trim(coalesce(pe.marca, '') || ' ' || coalesce(pe.codigo, '')) AS entra
       FROM intervenciones i LEFT JOIN tareas_programadas t ON t.id = i.tarea_id LEFT JOIN plantillas_tarea pt ON pt.id = t.plantilla_id
         LEFT JOIN posiciones pos ON pos.id = i.posicion_id LEFT JOIN usuarios u ON u.id = i.realizado_por
         LEFT JOIN piezas ps ON ps.id = i.pieza_sale_id LEFT JOIN piezas pe ON pe.id = i.pieza_entra_id
       WHERE i.vehiculo_id = ? AND i.anulado_por IS NULL AND i.realizado_en >= ? ORDER BY i.realizado_en DESC''',
    [vehiculo, desde ?? ''],
  );
  final novedades = await leer(
    '''SELECT n.descripcion, n.km, n.reportado_en, n.estado, u.nombre AS quien FROM novedades n LEFT JOIN usuarios u ON u.id = n.reportado_por
       WHERE n.vehiculo_id = ? AND n.reportado_en >= ? ORDER BY n.reportado_en DESC''',
    [vehiculo, desde ?? ''],
  );
  final repuestos = await leer(
    '''SELECT tp.nombre AS clase, trim(coalesce(p.marca, '') || ' ' || coalesce(p.codigo, '')) AS repuesto, pos.nombre AS posicion,
         max(v.km_actual - i.km_desde, 0) AS km, tp.vida_util_km AS dura
       FROM instalaciones i JOIN piezas p ON p.id = i.pieza_id JOIN tipos_pieza tp ON tp.id = p.tipo_pieza_id
         JOIN posiciones pos ON pos.id = i.posicion_id JOIN vehiculos v ON v.id = pos.vehiculo_id
       WHERE v.id = ? AND i.hasta IS NULL ORDER BY tp.nombre, pos.eje, pos.nombre''',
    [vehiculo],
  );
  return (
    trabajos: [
      for (final t in trabajos)
        (
          titulo: unir([
            t['tarea'] == null
                ? switch (t['tipo']) {
                    'inspeccion' => tr('Inspección'),
                    'cambio_pieza' => tr('Cambio de pieza'),
                    _ => tr('Tarea'),
                  }
                : trDato(t['tarea']! as String),
            if (t['posicion'] case final String p) trDato(p),
          ]),
          detalle: unir([
            dia(t['realizado_en']),
            '${miles(t['km']! as int)} km',
            t['quien'],
            switch (t['resultado']) {
              'aprobado' => tr('aprobado'),
              'observacion' => tr('con observación'),
              'rechazado' => tr('rechazado'),
              _ => null,
            },
          ]),
          nota: unir([
            if ((t['sale'] ?? '') != '') tr('Sale: {0}', [t['sale']]),
            if ((t['entra'] ?? '') != '') tr('Entra: {0}', [t['entra']]),
            t['observaciones'],
          ], '. '),
        ),
    ],
    novedades: [
      for (final n in novedades)
        (
          titulo: mostrarNovedad(n['descripcion']! as String),
          detalle: unir([
            dia(n['reportado_en']),
            if (n['km'] case final int km) '${miles(km)} km',
            n['quien'],
            n['estado'] == 'cerrada' ? tr('atendida') : tr('abierta'),
          ]),
          nota: null,
        ),
    ],
    repuestos: [
      for (final r in repuestos)
        (
          titulo: unir([trDato(r['clase']! as String), trDato(r['posicion']! as String)]),
          detalle: unir([
            r['repuesto'],
            tr('{0} rodados', ['${miles(r['km']! as int)} km']),
            if (r['dura'] case final int dura) tr('suele durar {0}', ['${miles(dura)} km']),
          ]),
          nota: null,
        ),
    ],
  );
}

/// En la demostración el reporte se ve en pantalla: el PDF y el Excel los hace el servidor. Como ellos, va siempre en kilómetros.
class PantallaReporteDemo extends ConsumerStatefulWidget {
  const PantallaReporteDemo(this.vehiculoId, {this.desde, super.key});
  final String vehiculoId;
  final String? desde;

  @override
  ConsumerState<PantallaReporteDemo> createState() => _PantallaReporteDemoState();
}

class _PantallaReporteDemoState extends ConsumerState<PantallaReporteDemo> {
  late final Future<ReporteDemo> _reporte = ref
      .read(espacioProvider.future)
      .then((e) => armarReporte(e.base, widget.vehiculoId, widget.desde));

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final v = ref.watch(flotaProvider).value?.where((x) => x.datos.id == widget.vehiculoId).firstOrNull?.datos;
    final empresa = ref.watch(empresaProvider).value ?? '';
    List<Widget> parte(String titulo, List<RenglonReporte> filas, String vacia) => [
      Padding(
        padding: const EdgeInsets.fromLTRB(Medidas.margen, 24, Medidas.margen, 4),
        child: Text('$titulo (${filas.length})', style: textos.titleMedium),
      ),
      if (filas.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
          child: Text(vacia, style: textos.bodySmall),
        ),
      for (final f in filas)
        Fila(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(f.titulo, style: textos.titleSmall),
              const SizedBox(height: 2),
              Text(f.detalle, style: textos.bodySmall),
              if (f.nota?.isNotEmpty ?? false) Text(f.nota!, style: textos.bodyMedium),
            ],
          ),
        ),
    ];
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder(
        future: _reporte,
        builder: (context, s) {
          final r = s.data;
          if (r == null || v == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Historial de mantenimiento {0}', [placa(v.placa)]), style: textos.headlineLarge),
                    const SizedBox(height: 6),
                    Text(
                      [
                        empresa,
                        [v.marca, v.modelo, v.anio?.toString()].whereType<String>().join(' '),
                        '${miles(v.km)} km',
                      ].where((x) => x.isNotEmpty).join(', '),
                      style: textos.bodyMedium,
                    ),
                    const SizedBox(height: Medidas.separacion),
                    Aviso(tr('Así se ve en la demostración. La app con servidor entrega este reporte en PDF o Excel, con las fotos.')),
                  ],
                ),
              ),
              ...parte(tr('Trabajos'), r.trabajos, tr('No hay trabajos en este período.')),
              ...parte(tr('Novedades reportadas'), r.novedades, tr('No hay novedades en este período.')),
              ...parte(tr('Repuestos instalados'), r.repuestos, tr('No hay repuestos registrados.')),
            ],
          );
        },
      ),
    );
  }
}
