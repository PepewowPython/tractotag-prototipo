import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/administracion.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

import '../cuenta/pantalla_plan.dart' show puedeRegistrar;
import '../flota/resumen.dart';
import '../piezas/costos.dart' show pesos;
import 'comun.dart';
import 'contador.dart';
import 'gastos.dart' show nombreMes;
import 'papeles.dart';

/// Lo que necesita la atención de quien administra, en una sola pantalla (RF-56). Sale de lo que hay en el celular.
class PantallaResumen extends ConsumerWidget {
  const PantallaResumen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final hoy = DateTime.now();
    final s = ref.watch(sesionProvider);
    final flota = ref.watch(flotaProvider).value ?? const <VehiculoConEstado>[];
    final puestos = ref.watch(repuestosPuestosProvider).value ?? const <RepuestosPuestosResult>[];
    final pagos = ref.watch(gastosProvider).value ?? const <PagosResult>[];
    final mes = GastoDelMes(hoy, puestos, pagos);
    final antes = GastoDelMes(mesAnterior(hoy), puestos, pagos);
    final parados = [
      for (final v in flota)
        if (v.datos.paradoDesde != null) v.datos,
    ];
    final papeles = [
      for (final p in ref.watch(papelesProvider).value ?? const <PapelesResult>[])
        if (estadoPapel(p.vence, hoy) != Estado.verde) p,
    ];
    final vencidos = papeles.where((p) => estadoPapel(p.vence, hoy) == Estado.rojo).length;
    final compras = (ref.watch(comprasProvider).value ?? const <ComprasResult>[]).where((c) => c.estado == 'pendiente').length;
    final pocos = (ref.watch(inventarioProvider).value ?? const <InventarioResult>[]).where(quedanPocos).length;
    final tareas = flota.expand((v) => v.pendientes).where((p) => p.tareaId != null && p.estado == Estado.rojo).length;
    final novedades = ref.watch(novedadesAbiertasProvider).value?.length ?? 0;
    final porCompletar = comprasPorCompletar(ref.watch(comprasDesdeProvider(desdeParaContador(1, hoy))).value);
    (Estado, String) cuenta(int n, String uno, String varios, {Estado si = Estado.amarillo, required String nada}) =>
        n == 0 ? (Estado.verde, nada) : (si, n == 1 ? uno : varios);
    Widget titulo(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(Medidas.margen, 28, Medidas.margen, 0),
      child: Text(t, style: textos.titleLarge),
    );
    final caros = mes.porVehiculo.take(5).toList();
    final individual = s?.individual ?? false;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SizedBox(height: 24),
            Encabezado(
              tr('Resumen'),
              hijos: [
                const SizedBox(height: 16),
                Text(tr('Gasto de {0}', [nombreMes(hoy).toLowerCase()]), style: textos.bodySmall),
                Text(pesos(mes.total), style: cifraGrande),
                Text(
                  [
                    tr('{0} en repuestos', [pesos(mes.repuestos)]),
                    tr('{0} en otros gastos', [pesos(mes.otros)]),
                  ].join(', '),
                  style: textos.bodyMedium,
                ),
                Text(tr('El mes anterior: {0}', [pesos(antes.total)]), style: textos.bodySmall),
                if (mes.sinPrecio > 0)
                  Text(
                    mes.sinPrecio == 1 ? tr('Falta el precio de 1 repuesto') : tr('Falta el precio de {0} repuestos', [mes.sinPrecio]),
                    style: textos.bodySmall,
                  ),
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => context.push('/gastos'),
                  child: Text(tr('Ver y anotar gastos')),
                ),
              ],
            ),
            if (caros.length > 1) ...[
              titulo(tr('En qué vehículos')),
              for (final (p, valor) in caros)
                FilaValor(p == null ? tr('Toda la flota') : placa(p), valor: pesos(valor), linea: (p, valor) != caros.last),
            ],
            titulo(tr('Para revisar')),
            FilaValor(
              tr('Papeles'),
              estado: papeles.isEmpty
                  ? (Estado.verde, tr('Ninguno por vencer'))
                  : (
                      vencidos > 0 ? Estado.rojo : Estado.amarillo,
                      [
                        if (vencidos > 0) vencidos == 1 ? tr('1 vencido') : tr('{0} vencidos', [vencidos]),
                        if (papeles.length - vencidos case final n when n > 0) n == 1 ? tr('1 por vencer') : tr('{0} por vencer', [n]),
                      ].join(', '),
                    ),
              alTocar: () => context.push('/papeles'),
            ),
            if (s?.editaFlota ?? false)
              FilaValor(
                tr('Para el contador'),
                estado: cuenta(
                  porCompletar,
                  tr('1 compra sin factura, NIT o precio'),
                  tr('{0} compras sin factura, NIT o precio', [porCompletar]),
                  nada: tr('Compras del último mes completas'),
                ),
                alTocar: () => context.push('/contador'),
              ),
            if (!individual)
              FilaValor(
                tr('Pedidos de compra'),
                estado: cuenta(compras, tr('1 por aprobar'), tr('{0} por aprobar', [compras]), nada: tr('Ninguna por aprobar')),
                alTocar: () => context.push('/compras'),
              ),
            FilaValor(
              tr('Bodega'),
              estado: cuenta(
                pocos,
                tr('Quedan pocos de 1 clase'),
                tr('Quedan pocos de {0} clases', [pocos]),
                nada: tr('Nada por debajo del mínimo'),
              ),
              alTocar: () => context.push('/inventario'),
            ),
            FilaValor(
              tr('Tareas'),
              estado: cuenta(tareas, tr('1 vencida'), tr('{0} vencidas', [tareas]), si: Estado.rojo, nada: tr('Ninguna vencida')),
              alTocar: () => context.go('/tareas'),
            ),
            FilaValor(
              tr('Novedades'),
              estado: cuenta(novedades, tr('1 abierta'), tr('{0} abiertas', [novedades]), nada: tr('Ninguna abierta')),
              alTocar: () => context.go('/flota'),
              linea: !individual,
            ),
            if (!individual)
              FilaValor(
                tr('Quién cambió qué'),
                detalles: [(s?.esAdministrador ?? false) ? tr('Los últimos cambios de su equipo') : tr('Los últimos cambios de su grupo')],
                alTocar: () => context.push('/bitacora'),
                linea: false,
              ),
            titulo(tr('Fuera de servicio')),
            if (parados.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 8, Medidas.margen, 0),
                child: Text(tr('Ningún vehículo está parado.'), style: textos.bodySmall),
              ),
            for (final v in parados)
              FilaValor(
                placa(v.placa),
                detalles: [textoParado(v, hoy)],
                alTocar: () => context.push('/vehiculo/${v.id}'),
                linea: v != parados.last,
              ),
          ],
        ),
      ),
    );
  }
}

bool quedanPocos(InventarioResult i) => i.minimoBodega != null && i.hay < i.minimoBodega!;

/// Cuántos repuestos hay en bodega de cada clase y desde cuándo son pocos (RF-58).
class PantallaInventario extends ConsumerWidget {
  const PantallaInventario({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hay = ref.watch(inventarioProvider).value;
    if (hay == null) return const SinDatos(null);
    final pone = ref.watch(sesionProvider)?.editaCatalogo ?? false;
    final orden = [...hay.where(quedanPocos), ...hay.where((i) => !quedanPocos(i))];
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: FilledButton(onPressed: () => context.push('/pieza-nueva'), child: Text(tr('Registrar repuesto'))),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Encabezado(
            tr('Bodega'),
            detalle: pone
                ? tr('Toque una clase para decir cuántos debe haber como mínimo. La app avisa cuando haya menos.')
                : tr('Cuántos repuestos hay de cada clase. El mínimo lo pone el administrador.'),
          ),
          if (ref.watch(sesionProvider)?.editaFlota ?? false)
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (hay.any((i) => i.hay > 0))
                    OutlinedButton(onPressed: () => context.push('/inventario/contar'), child: Text(tr('Hacer inventario'))),
                  TextButton(onPressed: () => context.push('/inventarios'), child: Text(tr('Inventarios anteriores'))),
                ],
              ),
            ),
          if (hay.isEmpty) Padding(padding: const EdgeInsets.all(Medidas.margen), child: Text(tr('No hay repuestos en bodega.'))),
          for (final i in orden)
            FilaValor(
              trDato(i.nombre),
              detalles: [
                if (i.minimoBodega != null && !quedanPocos(i)) tr('Mínimo {0}', [i.minimoBodega]),
                if (i.costo > 0) pesos(i.costo),
              ],
              estado: quedanPocos(i) ? (Estado.amarillo, tr('Quedan pocos: el mínimo es {0}', [i.minimoBodega])) : null,
              valor: '${i.hay}',
              alTocar: pone ? () => _minimo(context, ref, i) : null,
              linea: i != orden.last,
            ),
          if (pone)
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 16, Medidas.margen, 0),
              child: OutlinedButton(onPressed: () => _otraClase(context, ref, hay), child: Text(tr('Poner mínimo a otra clase'))),
            ),
        ],
      ),
    );
  }

  Future<void> _otraClase(BuildContext context, WidgetRef ref, List<InventarioResult> hay) async {
    final faltan = [
      for (final t in ref.read(tiposPiezaProvider).value ?? const <TiposPiezaData>[])
        if (t.activo && !hay.any((i) => i.id == t.id)) t,
    ];
    final t = await showModalBottomSheet<TiposPiezaData>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          for (final t in faltan) Fila(alTocar: () => Navigator.pop(context, t), linea: t != faltan.last, child: Text(trDato(t.nombre))),
        ],
      ),
    );
    if (t == null || !context.mounted) return;
    await _minimo(context, ref, InventarioResult(id: t.id, nombre: t.nombre, minimoBodega: null, hay: 0, costo: 0));
  }

  Future<void> _minimo(BuildContext context, WidgetRef ref, InventarioResult i) async {
    if (!puedeRegistrar(context)) return;
    final r = await showDialog<({int? minimo})>(context: context, builder: (_) => _Minimo(i));
    if (r == null || r.minimo == i.minimoBodega || !context.mounted) return;
    await guardarYAvisar(
      context,
      ref,
      [
        CambioLocal('tipos_pieza', 'update', i.id, {'minimo_bodega': r.minimo}),
      ],
      titulo: tr('Mínimo en bodega'),
      detalle: trDato(i.nombre),
      aviso: tr('Mínimo guardado'),
    );
  }
}

class _Minimo extends StatefulWidget {
  const _Minimo(this.i);
  final InventarioResult i;

  @override
  State<_Minimo> createState() => _MinimoState();
}

class _MinimoState extends State<_Minimo> {
  late final _valor = TextEditingController(text: '${widget.i.minimoBodega ?? ''}');

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(trDato(widget.i.nombre), style: Theme.of(context).textTheme.titleLarge),
    content: campoTexto(
      tr('¿Cuántos debe haber como mínimo?'),
      'minimo',
      _valor,
      alCambiar: () {},
      numero: true,
      maximo: 4,
      ayuda: tr('Vacío: no avisar'),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Volver'))),
      TextButton(onPressed: () => Navigator.pop(context, (minimo: int.tryParse(_valor.text))), child: Text(tr('Guardar'))),
    ],
  );
}
