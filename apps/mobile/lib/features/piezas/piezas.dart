import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../registros/formulario.dart';
import 'costos.dart';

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
    final resumen = ref.watch(resumenRepuestosProvider).value?.where((r) => r.lugar == _lugar).firstOrNull;
    final sinPrecio = resumen?.sinPrecio ?? 0;
    return Scaffold(
      bottomNavigationBar: verPrecios
          ? BarraAccion(
              child: FilledButton(onPressed: () => context.push('/pieza-nueva'), child: const Text('Registrar repuesto')),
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
                  Text('Repuestos', style: textos.headlineLarge),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('buscar-pieza'),
                    autocorrect: false,
                    onChanged: (t) => setState(() => _texto = t.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Código, marca o clase',
                      prefixIcon: Icon(Icons.search),
                      fillColor: Colores.fondo,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(Medidas.radioCampo)),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Opciones(
                    opciones: const {'en_bodega': 'En bodega', 'instalada': 'Instaladas', 'retirada': 'Retiradas'},
                    elegida: _lugar,
                    alElegir: (l) => setState(() {
                      _lugar = l;
                      _sinPrecio = false;
                    }),
                  ),
                  if (verPrecios) ...[
                    const SizedBox(height: 20),
                    Text(pesos(resumen?.costo ?? 0), style: cifraGrande),
                    Text(switch (resumen?.cuantos ?? 0) {
                      1 => '1 repuesto',
                      final n => '${miles(n)} repuestos',
                    }, style: textos.bodySmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (sinPrecio > 0 || _sinPrecio)
                          Pildora('Sin precio $sinPrecio', elegida: _sinPrecio, alTocar: () => setState(() => _sinPrecio = !_sinPrecio)),
                        Pildora('Cuánto duran', elegida: false, alTocar: () => context.push('/duracion')),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (piezas != null && piezas.isEmpty)
              Padding(
                padding: const EdgeInsets.all(Medidas.margen),
                child: Text(_texto.isEmpty ? 'No hay repuestos en esta lista.' : 'Ningún repuesto coincide.'),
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
                          Text(p.codigo ?? 'Sin código', style: textos.titleSmall),
                          Text([p.tipo, ?p.marca, ?p.referencia].join(', '), style: textos.bodySmall),
                          if (p.placa != null) Text('${placa(p.placa!)}, ${p.posicion!.toLowerCase()}', style: textos.bodySmall),
                        ],
                      ),
                    ),
                    if (verPrecios) ...[const SizedBox(width: 12), Precio(p.costoCop)] else const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            if (piezas?.length == 100)
              const Padding(
                padding: EdgeInsets.all(Medidas.margen),
                child: Text('Se muestran 100. Escriba parte del código para ver las demás.'),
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
            : const Padding(padding: EdgeInsets.all(Medidas.margen), child: Aviso('Esta pieza no está en el celular.')),
      );
    }
    final puestas = ref.watch(instalacionesProvider(id)).value ?? const <InstalacionesDeResult>[];
    int rodo(InstalacionesDeResult i) => ((i.kmHasta ?? i.kmActual) - i.kmDesde).clamp(0, 1 << 31);
    final total = puestas.where((i) => !i.porRevisar).fold(0, (n, i) => n + rodo(i));
    String fecha(String iso) {
      final f = DateTime.parse(iso).toLocal();
      return '${f.day}/${f.month}/${f.year}';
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
                Text(p.codigo ?? 'Sin código', style: textos.headlineLarge),
                const SizedBox(height: 4),
                Text([p.tipo, ?p.marca, ?p.referencia].join(', '), style: textos.bodyMedium),
                const SizedBox(height: 12),
                if (ref.watch(sesionProvider)?.editaFlota ?? false) ...[
                  Text(p.costoCop == null ? 'Sin precio' : pesos(p.costoCop!), style: cifraGrande),
                  if (p.costoCop != null && total >= 1000)
                    Text('${pesos(p.costoCop! * 1000 / total)} cada 1.000 km', style: textos.bodyMedium),
                  const SizedBox(height: 8),
                ],
                for (final (nombre, valor) in [
                  ('Proveedor', p.proveedor),
                  ('Lote', p.lote),
                  ('Comprada', p.fechaCompra == null ? null : fecha(p.fechaCompra!)),
                ])
                  if (valor != null) Text('$nombre: $valor', style: textos.bodySmall),
                if (ref.watch(sesionProvider)?.editaFlota ?? false) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(onPressed: () => context.push('/pieza/$id/editar'), child: const Text('Editar datos')),
                ],
                const SizedBox(height: 24),
                Text('Dónde ha estado', style: textos.titleLarge),
                const SizedBox(height: 4),
                Text(
                  puestas.isEmpty ? 'Todavía no se ha instalado.' : 'Ha rodado ${miles(total)} km. El celular guarda los últimos 12 meses.',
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
                  Text('${placa(i.placa)}, ${i.posicion.toLowerCase()}', style: textos.titleSmall),
                  Text(
                    i.hasta == null ? 'Desde el ${fecha(i.desde)}, sigue instalada' : 'Del ${fecha(i.desde)} al ${fecha(i.hasta!)}',
                    style: textos.bodySmall,
                  ),
                  Text(
                    ['${miles(rodo(i))} km', if (i.motivoRetiro != null) 'se retiró por ${i.motivoRetiro!.toLowerCase()}'].join(', '),
                    style: textos.bodySmall,
                  ),
                  if (i.porRevisar) const TextoEstado(Estado.amarillo, texto: 'Por revisar: había otra pieza en esa posición'),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
