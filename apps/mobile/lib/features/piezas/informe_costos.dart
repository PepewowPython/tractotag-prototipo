import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/distancia.dart';
import '../../core/domain/precios.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../registros/formulario.dart';
import '../vehiculo/pantalla_reporte.dart';
import 'costos.dart';

/// Cuánto se ha gastado en repuestos (RF-51). La ven el jefe y el administrador. Sale de lo que hay en el celular, sin señal.
class PantallaCostos extends ConsumerStatefulWidget {
  const PantallaCostos({super.key});

  @override
  ConsumerState<PantallaCostos> createState() => _PantallaCostosState();
}

class _PantallaCostosState extends ConsumerState<PantallaCostos> {
  int _meses = 3;
  AgruparGasto _por = AgruparGasto.vehiculo;
  String? _generando;
  String? _error;

  /// Medianoche: un valor fijo durante el día, para no pedir otra consulta cada vez que se pinta.
  DateTime get _desde => haceMeses(DateTime.now(), _meses);

  Future<void> _descargar(String cual, String formato) async {
    if (_generando != null) return;
    setState(() {
      _generando = '$cual $formato';
      _error = null;
    });
    final linea = ref.read(enLineaProvider);
    final error = await intentar(() async {
      final opciones = {'formato': formato, 'desde': _desde.toIso8601String().substring(0, 10)};
      final url = await (cual == 'compras' ? linea.compras(opciones) : linea.costos(opciones));
      if (!await linea.abrir(url)) throw StateError('sin navegador');
    }).catchError((Object _) => tr('No hay una app para abrir el reporte en este celular.'));
    if (!mounted) return;
    setState(() {
      _generando = null;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final desde = _desde.toUtc().toIso8601String();
    final gastos = ref.watch(costosProvider(desde)).value;
    final recorrido = {for (final r in ref.watch(recorridoProvider(desde)).value ?? const <RecorridoDesdeResult>[]) r.id: r.km};
    final filas = sumarGastos([
      for (final g in gastos ?? const <GastosDesdeResult>[])
        (vehiculoId: g.vehiculoId, placa: g.placa, clase: g.clase, marca: g.marca, proveedor: g.proveedor, costo: g.costoCop),
    ], _por);
    final total = filas.fold(0.0, (n, f) => n + f.costo);
    final sinPrecio = filas.fold(0, (n, f) => n + f.sinPrecio);
    final cuantos = gastos?.length ?? 0;

    String detalle(SumaGasto f) {
      final km = recorrido[f.vehiculoId] ?? 0;
      return [
        f.repuestos == 1 ? tr('1 repuesto') : tr('{0} repuestos', [f.repuestos]),
        if (f.sinPrecio > 0) tr('{0} sin precio', [f.sinPrecio]),
        if (km >= 1000 && f.costo > 0) tr('{0} cada 1.000 km', [pesos(cadaMil(f.costo * 1000 / km))]),
      ].join(', ');
    }

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Costos en repuestos'), style: textos.headlineLarge),
                const SizedBox(height: 12),
                Opciones<int>(
                  opciones: {1: tr('Último mes'), 3: tr('3 meses'), 12: tr('Último año')},
                  elegida: _meses,
                  alElegir: (m) => setState(() => _meses = m),
                ),
                const SizedBox(height: 20),
                Text(pesos(total), style: cifraGrande),
                Text(
                  [
                    cuantos == 1 ? tr('1 repuesto instalado') : tr('{0} repuestos instalados', [cuantos]),
                    if (sinPrecio > 0) tr('{0} sin precio', [sinPrecio]),
                  ].join(', '),
                  style: textos.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(tr('Cuenta lo que se puso nuevo en un cambio de pieza. La mano de obra está en Gastos.'), style: textos.bodySmall),
                Campo(
                  tr('Ver por'),
                  Opciones(
                    opciones: {
                      AgruparGasto.vehiculo: tr('Vehículo'),
                      AgruparGasto.clase: tr('Clase'),
                      AgruparGasto.marca: tr('Marca'),
                      AgruparGasto.proveedor: tr('Proveedor'),
                    },
                    elegida: _por,
                    alElegir: (p) => setState(() => _por = p),
                  ),
                ),
              ],
            ),
          ),
          if (gastos != null && gastos.isEmpty)
            Padding(padding: const EdgeInsets.all(Medidas.margen), child: Text(tr('No se instalaron repuestos en este período.'))),
          for (final f in filas)
            Fila(
              alTocar: f.vehiculoId == null ? null : () => context.push('/vehiculo/${f.vehiculoId}/repuestos'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(switch ((_por, f.nombre)) {
                          (_, null) => tr('Sin anotar'),
                          (AgruparGasto.vehiculo, final n?) => placa(n),
                          (AgruparGasto.clase, final n?) => trDato(n),
                          (_, final n?) => n,
                        }, style: textos.titleSmall),
                        Text(detalle(f), style: textos.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(pesos(f.costo), style: textos.titleSmall),
                      if (total > 0) Text('${(f.costo * 100 / total).round()} %', style: textos.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (cuantos > 0) _descarga(tr('Descargar el informe'), 'costos'),
                const SizedBox(height: 24),
                Text(tr('Compras para el contador'), style: textos.titleMedium),
                const SizedBox(height: 4),
                Text(
                  tr('Los repuestos con fecha de compra en este período, con factura y NIT del proveedor. No es un documento de la DIAN.'),
                  style: textos.bodySmall,
                ),
                _descarga(tr('Descargar la lista'), 'compras'),
                const SizedBox(height: 8),
                Text(
                  ref.watch(demoProvider)
                      ? tr('En la demostración no se descargan archivos: el PDF y el Excel los arma el servidor.')
                      : tr('Necesita señal.'),
                  style: textos.bodySmall,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Aviso(_error!, icono: Icons.error_outline, estado: Estado.rojo),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _descarga(String titulo, String cual) => Campo(
    _generando?.startsWith(cual) ?? false ? tr('Generando…') : titulo,
    Opciones(
      key: Key('descargar-$cual'),
      opciones: {'$cual pdf': 'PDF', '$cual xlsx': tr('Excel')},
      elegida: _generando,
      alElegir: (x) => _descargar(cual, x.split(' ').last),
    ),
  );
}
