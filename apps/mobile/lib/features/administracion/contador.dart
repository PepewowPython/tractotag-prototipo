import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/administracion.dart';
import '../../core/domain/facturas.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../piezas/costos.dart' show pesos;
import '../registros/formulario.dart';
import '../vehiculo/pantalla_reporte.dart' show haceMeses;
import 'comun.dart';

/// Desde qué día cuenta la lista de compras cuando se elige un período: el mismo para esta pantalla y para el Resumen.
String desdeParaContador(int meses, DateTime hoy) => dia(haceMeses(hoy, meses));

/// Todo lo que se le entrega al contador, junto y explicado (RF-62, RF-63, RF-59). La app no envía nada a la DIAN:
/// arma listas en PDF o Excel. Antes de descargar dice qué le falta a cada una, con lo que hay en el celular.
class PantallaContador extends ConsumerStatefulWidget {
  const PantallaContador({super.key});

  @override
  ConsumerState<PantallaContador> createState() => _PantallaContadorState();
}

class _PantallaContadorState extends ConsumerState<PantallaContador> {
  int _meses = 1;
  String? _generando;
  String? _error;

  Future<void> _descargar(String formato, String desde) async {
    if (_generando != null) return;
    setState(() {
      _generando = formato;
      _error = null;
    });
    final linea = ref.read(enLineaProvider);
    final error = await intentar(() async {
      final url = await linea.compras({'formato': formato, 'desde': desde});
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
    final hoy = DateTime.now();
    final desde = desdeParaContador(_meses, hoy);
    final compras = ref.watch(comprasDesdeProvider(desde)).value;
    final falta = FaltaEnCompras(compras ?? const []);
    final sinFecha = ref.watch(sinFechaDeCompraProvider).value ?? 0;
    final facturas = FaltaEnFacturas(ref.watch(facturasProvider).value ?? const <LasFacturasResult>[]);
    final hayEnBodega = (ref.watch(inventarioProvider).value ?? const <InventarioResult>[]).any((i) => i.hay > 0);
    final ultimo = (ref.watch(inventariosProvider).value ?? const <LosInventariosResult>[]).where((i) => i.anuladoPor == null).firstOrNull;
    final pagos = ref.watch(gastosProvider).value ?? const <PagosResult>[];
    final gastosDelMes = GastoDelMes(hoy, const [], pagos).otros;
    const muestra = 5;

    Widget titulo(String t, String que) => Padding(
      padding: const EdgeInsets.fromLTRB(Medidas.margen, 28, Medidas.margen, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t, style: textos.titleLarge),
          const SizedBox(height: 4),
          Text(que, style: textos.bodyMedium),
        ],
      ),
    );
    Widget parrafo(Widget hijo, {double arriba = 8}) =>
        Padding(padding: EdgeInsets.fromLTRB(Medidas.margen, arriba, Medidas.margen, 0), child: hijo);

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Encabezado(
            tr('Para el contador'),
            detalle: tr(
              'Listas en PDF o Excel para entregarle a su contador. Tractotag no envía nada a la DIAN ni hace facturas electrónicas.',
            ),
          ),

          // 1. Repuestos comprados (RF-62).
          titulo(
            tr('Repuestos comprados'),
            tr(
              'Fecha, factura, proveedor, NIT, repuesto y valor, con el total por proveedor. Entran los que tienen fecha de compra en el período.',
            ),
          ),
          parrafo(
            Opciones<int>(
              opciones: {1: tr('Último mes'), 3: tr('3 meses'), 12: tr('Último año')},
              elegida: _meses,
              alElegir: (m) => setState(() => _meses = m),
            ),
            arriba: 12,
          ),
          if (compras != null)
            parrafo(
              compras.isEmpty
                  ? Text(tr('No hay compras con fecha en este período.'), style: textos.bodyMedium)
                  : falta.completa
                  ? TextoEstado(
                      Estado.verde,
                      texto: falta.total == 1
                          ? tr('1 compra, con factura y NIT')
                          : tr('{0} compras, todas con factura y NIT', [falta.total]),
                    )
                  : TextoEstado(Estado.amarillo, texto: tr('{0} de {1} compras por completar', [falta.incompletas.length, falta.total])),
              arriba: 12,
            ),
          if (!falta.completa) ...[
            for (final c in falta.incompletas.take(muestra))
              FilaValor(
                [trDato(c.clase), ?c.marca, ?c.referencia].join(' '),
                detalles: [
                  [fechaCorta(DateTime.parse(c.fechaCompra)), ?c.proveedor].join(', '),
                ],
                estado: (Estado.amarillo, FaltaEnCompras.deUna(c)),
                alTocar: () => context.push('/pieza/${c.id}'),
                linea: c != falta.incompletas.take(muestra).last,
              ),
            if (falta.incompletas.length > muestra)
              parrafo(Text(tr('Y {0} más.', [falta.incompletas.length - muestra]), style: textos.bodySmall)),
            parrafo(Text(tr('Toque uno y use Editar datos para completarlo.'), style: textos.bodySmall)),
          ],
          if (sinFecha > 0)
            parrafo(
              Text(
                sinFecha == 1
                    ? tr('1 repuesto con precio no tiene fecha de compra y no sale en la lista.')
                    : tr('{0} repuestos con precio no tienen fecha de compra y no salen en la lista.', [sinFecha]),
                style: textos.bodySmall,
              ),
            ),
          parrafo(
            Campo(
              _generando == null ? tr('Descargar la lista') : tr('Generando…'),
              Opciones(
                key: const Key('descargar-compras'),
                opciones: {'pdf': 'PDF', 'xlsx': tr('Excel')},
                elegida: _generando,
                alElegir: (f) => _descargar(f, desde),
              ),
            ),
            arriba: 0,
          ),
          if (_error != null)
            parrafo(
              Semantics(
                liveRegion: true,
                child: Aviso(_error!, icono: Icons.error_outline, estado: Estado.rojo),
              ),
            ),

          // 2. Facturas de compra (CAM-29).
          titulo(
            tr('Facturas de compra'),
            tr('Cada factura con su proveedor, tipo de soporte, IVA aparte y cómo se pagó. Salen en una hoja aparte del Excel.'),
          ),
          parrafo(
            facturas.vigentes.isEmpty
                ? Text(
                    tr('Todavía no hay facturas. Se crean solas al escribir el número de factura en un repuesto o un gasto.'),
                    style: textos.bodyMedium,
                  )
                : facturas.porCompletar == 0
                ? TextoEstado(
                    Estado.verde,
                    texto: facturas.vigentes.length == 1
                        ? tr('1 factura, completa')
                        : tr('{0} facturas, todas completas', [facturas.vigentes.length]),
                  )
                : TextoEstado(
                    Estado.amarillo,
                    texto: tr('{0} de {1} facturas por completar', [facturas.porCompletar, facturas.vigentes.length]),
                  ),
            arriba: 12,
          ),
          if (facturas.enEfectivo > 0)
            parrafo(
              TextoEstado(
                Estado.rojo,
                texto: facturas.enEfectivo == 1
                    ? tr('1 pagada en efectivo desde 100 UVT: no se acepta como costo')
                    : tr('{0} pagadas en efectivo desde 100 UVT: no se aceptan como costo', [facturas.enEfectivo]),
              ),
            ),
          parrafo(
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => context.push('/facturas'),
                child: Text(tr('Ver y completar facturas')),
              ),
            ),
            arriba: 0,
          ),

          // 3. Inventario de la bodega (RF-63).
          titulo(
            tr('Inventario de la bodega'),
            tr(
              'Cuente lo que hay en bodega y descargue el conteo con lo que falta, el motivo y espacio para las firmas. No reemplaza el acta de destrucción.',
            ),
          ),
          parrafo(
            Text(
              ultimo == null
                  ? tr('Todavía no hay inventarios.')
                  : tr('El último se hizo el {0}.', [fechaCorta(DateTime.parse(ultimo.contadoEn).toLocal())]),
              style: textos.bodyMedium,
            ),
          ),
          parrafo(
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (hayEnBodega) OutlinedButton(onPressed: () => context.push('/inventario/contar'), child: Text(tr('Hacer inventario'))),
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => context.push('/inventarios'),
                  child: Text(tr('Inventarios anteriores')),
                ),
              ],
            ),
          ),

          // 4. Otros gastos (RF-59).
          titulo(
            tr('Otros gastos'),
            tr(
              'Mano de obra, talleres, grúas y trámites, con el proveedor y su factura. No salen en la lista de repuestos, sí en la hoja de facturas.',
            ),
          ),
          parrafo(Text(tr('Este mes: {0}', [pesos(gastosDelMes)]), style: textos.bodyMedium)),
          parrafo(
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => context.push('/gastos'),
                child: Text(tr('Ver y anotar gastos')),
              ),
            ),
            arriba: 0,
          ),

          const SizedBox(height: 16),
          parrafo(
            Text(
              ref.watch(demoProvider)
                  ? tr('En la demostración no se descargan archivos: el PDF y el Excel los arma el servidor.')
                  : tr('Para descargar necesita señal.'),
              style: textos.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuántas compras del último mes le falta algo para la lista del contador: lo que muestra el Resumen.
int comprasPorCompletar(List<CompraParaContador>? compras) => compras == null ? 0 : FaltaEnCompras(compras).incompletas.length;
