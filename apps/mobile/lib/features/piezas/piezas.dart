import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distancia.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import 'costos.dart';
import '../../core/idioma.dart';

/// Buscar una pieza por código, marca o clase (RF-08).
class PantallaPiezas extends ConsumerStatefulWidget {
  const PantallaPiezas({super.key});

  @override
  ConsumerState<PantallaPiezas> createState() => _PantallaPiezasState();
}

class _PantallaPiezasState extends ConsumerState<PantallaPiezas> {
  String _texto = '';
  String _lugar = 'en_bodega';
  bool _sinPrecio = false;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final piezas = ref.watch(piezasProvider((_texto, _lugar, _sinPrecio))).value;
    final verPrecios = ref.watch(sesionProvider)?.editaFlota ?? false;
    final pideCompras = !(ref.watch(sesionProvider)?.individual ?? true);
    final resumen = ref.watch(resumenRepuestosProvider).value?.where((r) => r.lugar == _lugar).firstOrNull;
    final sinPrecio = resumen?.sinPrecio ?? 0;
    return Scaffold(
      bottomNavigationBar: verPrecios
          ? BarraAccion(
              child: FilledButton(onPressed: () => context.push('/pieza-nueva'), child: Text(tr('Registrar repuesto'))),
            )
          : null,
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 28, Medidas.margen, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Repuestos'), style: textos.headlineLarge),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('buscar-pieza'),
                    autocorrect: false,
                    onChanged: (t) => setState(() => _texto = t.trim()),
                    decoration: InputDecoration(
                      hintText: tr('Código, marca o clase'),
                      prefixIcon: Icon(Icons.search),
                      fillColor: Colores.fondo,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(Medidas.radioCampo)),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            FilaDeslizante([
              for (final (lugar, nombre) in [
                ('en_bodega', tr('En bodega')),
                ('instalada', tr('Instaladas')),
                ('retirada', tr('Retiradas')),
              ])
                Pildora(
                  nombre,
                  elegida: _lugar == lugar,
                  alTocar: () => setState(() {
                    _lugar = lugar;
                    _sinPrecio = false;
                  }),
                ),
              if (verPrecios && (sinPrecio > 0 || _sinPrecio))
                Pildora(tr('Sin precio {0}', [sinPrecio]), elegida: _sinPrecio, alTocar: () => setState(() => _sinPrecio = !_sinPrecio)),
            ]),
            if (verPrecios) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 8, Medidas.margen, 4),
                child: Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(pesos(resumen?.costo ?? 0), style: cifraGrande),
                    Text(switch (resumen?.cuantos ?? 0) {
                      1 => tr('1 repuesto'),
                      final n => tr('{0} repuestos', [miles(n)]),
                    }, style: textos.bodySmall),
                  ],
                ),
              ),
              FilaDeslizante([
                for (final (nombre, ruta) in [
                  (tr('Costos'), '/costos'),
                  (tr('Para el contador'), '/contador'),
                  (tr('Lista de precios'), '/precios'),
                  (tr('Bodega y mínimos'), '/inventario'),
                  (tr('Cuánto duran'), '/duracion'),
                  if (pideCompras) (tr('Pedidos de compra'), '/compras'),
                ])
                  Pildora(nombre, elegida: false, alTocar: () => context.push(ruta)),
              ]),
            ] else if (pideCompras)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => context.push('/compras'),
                    child: Text(tr('Pedir una compra o ver las pedidas')),
                  ),
                ),
              ),
            if (piezas != null && piezas.isEmpty)
              Padding(
                padding: const EdgeInsets.all(Medidas.margen),
                child: Text(_texto.isEmpty ? tr('No hay repuestos en esta lista.') : tr('Ningún repuesto coincide.')),
              ),
            for (final p in piezas ?? const <BuscarPiezasResult>[])
              Fila(
                alTocar: () => context.push('/pieza/${p.id}'),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.codigo ?? tr('Sin código'), style: textos.titleSmall),
                          Text([trDato(p.tipo), ?p.marca, ?p.referencia].join(', '), style: textos.bodySmall),
                          if (p.placa != null) Text('${placa(p.placa!)}, ${enFrase(trDato(p.posicion!))}', style: textos.bodySmall),
                        ],
                      ),
                    ),
                    if (verPrecios) ...[const SizedBox(width: 12), Precio(p.costoCop)] else const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            if (piezas?.length == 100)
              Padding(
                padding: EdgeInsets.all(Medidas.margen),
                child: Text(tr('Se muestran 100. Escriba parte del código para ver las demás.')),
              ),
          ],
        ),
      ),
    );
  }
}

/// Datos de una pieza y dónde ha estado (RF-08, RF-09).
class FichaPieza extends ConsumerWidget {
  const FichaPieza(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final lectura = ref.watch(fichaPiezaProvider(id));
    final p = lectura.value;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: lectura.isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(padding: EdgeInsets.all(Medidas.margen), child: Aviso(tr('Esta pieza no está en el celular.'))),
      );
    }
    final puestas = ref.watch(instalacionesProvider(id)).value ?? const <InstalacionesDeResult>[];
    int rodo(InstalacionesDeResult i) => ((i.kmHasta ?? i.kmActual) - i.kmDesde).clamp(0, 1 << 31);
    final total = puestas.where((i) => !i.porRevisar).fold(0, (n, i) => n + rodo(i));
    String fecha(String iso) {
      final f = DateTime.parse(iso).toLocal();
      return fechaCorta(f);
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
                Text(p.codigo ?? tr('Sin código'), style: textos.headlineLarge),
                const SizedBox(height: 4),
                Text([trDato(p.tipo), ?p.marca, ?p.referencia].join(', '), style: textos.bodyMedium),
                const SizedBox(height: 12),
                if (ref.watch(sesionProvider)?.editaFlota ?? false) ...[
                  Text(p.costoCop == null ? tr('Sin precio') : pesos(p.costoCop!), style: cifraGrande),
                  if (p.costoCop != null && total >= 1000)
                    Text(tr('{0} cada 1.000 km', [pesos(cadaMil(p.costoCop! * 1000 / total))]), style: textos.bodyMedium),
                  const SizedBox(height: 8),
                ],
                for (final (nombre, valor) in [
                  (tr('Proveedor'), p.proveedor),
                  (tr('Lote'), p.lote),
                  (tr('Comprada'), p.fechaCompra == null ? null : fecha(p.fechaCompra!)),
                ])
                  if (valor != null) Text('$nombre: $valor', style: textos.bodySmall),
                if (ref.watch(sesionProvider)?.editaFlota ?? false) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(onPressed: () => context.push('/pieza/$id/editar'), child: Text(tr('Editar datos'))),
                ],
                const SizedBox(height: 24),
                Text(tr('Dónde ha estado'), style: textos.titleLarge),
                const SizedBox(height: 4),
                Text(
                  puestas.isEmpty
                      ? tr('Todavía no se ha instalado.')
                      : tr('Ha rodado {0} km. El celular guarda los últimos 12 meses.', [distancia(total)]),
                  style: textos.bodySmall,
                ),
              ],
            ),
          ),
          for (final i in puestas)
            Fila(
              linea: i != puestas.last,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${placa(i.placa)}, ${enFrase(trDato(i.posicion))}', style: textos.titleSmall),
                  Text(
                    i.hasta == null
                        ? tr('Desde el {0}, sigue instalada', [fecha(i.desde)])
                        : tr('Del {0} al {1}', [fecha(i.desde), fecha(i.hasta!)]),
                    style: textos.bodySmall,
                  ),
                  Text(
                    [
                      conUnidad(rodo(i)),
                      if (i.motivoRetiro != null) tr('se retiró por {0}', [enFrase(tr(i.motivoRetiro!))]),
                    ].join(', '),
                    style: textos.bodySmall,
                  ),
                  if (i.porRevisar) TextoEstado(Estado.amarillo, texto: tr('Por revisar: había otra pieza en esa posición')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
