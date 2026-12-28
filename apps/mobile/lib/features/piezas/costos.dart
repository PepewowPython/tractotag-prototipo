import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distancia.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

String pesos(num n) => '\$ ${miles(n.round())}';

/// El precio de un repuesto, a la derecha de su fila. Lo que falta se dice, para que alguien lo complete.
class Precio extends StatelessWidget {
  const Precio(this.costo, {super.key});
  final double? costo;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return costo == null ? Text(tr('Sin precio'), style: textos.bodySmall) : Text(pesos(costo!), style: textos.titleSmall);
  }
}

/// Cuánto ha rodado un repuesto frente a lo que suele durar su clase. Solo avisa cuando ya pasó del 80 %.
class Rodado extends StatelessWidget {
  const Rodado(this.km, this.dura, {super.key});
  final int km;
  final int? dura;

  @override
  Widget build(BuildContext context) {
    final d = dura;
    if (d == null || km * 10 < d * 8) {
      return Text(
        [
          tr('Ha rodado {0} km', [distancia(km)]),
          if (d != null) tr('suele durar {0}', [distancia(d)]),
        ].join(', '),
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    return TextoEstado(
      Estado.amarillo,
      texto: km >= d
          ? tr('Ha rodado {0} km y suele durar {1}', [distancia(km), distancia(d)])
          : tr('Lleva {0} % de los {1} km que suele durar', [km * 100 ~/ d, distancia(d)]),
    );
  }
}

/// Lo que lleva puesto un vehículo y cuánto costó. La ven el jefe y el administrador.
class RepuestosDelVehiculo extends ConsumerWidget {
  const RepuestosDelVehiculo(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final v = ref.watch(flotaProvider).value?.where((x) => x.datos.id == id).firstOrNull?.datos;
    final repuestos = ref.watch(repuestosDeProvider(id)).value;
    if (v == null || repuestos == null) {
      return SinDatos(ref.watch(flotaProvider).value == null || v != null ? null : tr('Este vehículo ya no está en la flota.'));
    }
    final total = repuestos.fold(0.0, (n, r) => n + (r.costoCop ?? 0));
    final sinPrecio = repuestos.where((r) => r.costoCop == null).length;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Repuestos de {0}', [placa(v.placa).replaceAll(' ', '\u00a0')]), style: textos.headlineLarge),
                const SizedBox(height: 12),
                Text(pesos(total), style: cifraGrande),
                Text(
                  [
                    repuestos.length == 1 ? tr('1 repuesto instalado') : tr('{0} repuestos instalados', [repuestos.length]),
                    if (sinPrecio > 0) tr('{0} sin precio', [sinPrecio]),
                  ].join(', '),
                  style: textos.bodySmall,
                ),
              ],
            ),
          ),
          if (repuestos.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: Medidas.margen),
              child: Text(tr('Todavía no hay repuestos registrados. Toque una pieza en el diagrama para registrar el que lleva.')),
            ),
          for (final r in repuestos)
            Fila(
              linea: r != repuestos.last,
              alTocar: () => context.push('/pieza/${r.id}'),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(trDato(r.posicion), style: textos.titleSmall),
                        Text([r.marca ?? trDato(r.tipo), ?r.referencia, ?r.codigo].join(', '), style: textos.bodySmall),
                        Rodado((v.km - r.kmDesde).clamp(0, 1 << 31), r.vidaUtilKm),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Precio(r.costoCop),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Cuánto duran las marcas y cuánto cuestan por kilómetro (parte de RF-20). Sale de lo que se retiró por desgaste.
class PantallaDuracion extends ConsumerWidget {
  const PantallaDuracion({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final filas = ref.watch(duracionProvider).value ?? const <DuracionPorMarcaResult>[];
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
                Text(tr('Cuánto duran'), style: textos.headlineLarge),
                const SizedBox(height: 6),
                Text(
                  filas.isEmpty
                      ? tr(
                          'Aquí se comparan las marcas cuando se cambien repuestos por desgaste. Para eso, al registrarlos anote la marca y el precio.',
                        )
                      : tr('Promedio de los repuestos que se retiraron por desgaste, con los últimos 12 meses en el celular.'),
                  style: textos.bodySmall,
                ),
              ],
            ),
          ),
          for (final (i, f) in filas.indexed) ...[
            if (i == 0 || filas[i - 1].tipo != f.tipo)
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 20, Medidas.margen, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trDato(f.tipo), style: textos.titleLarge),
                    if (f.vidaUtilKm != null) Text(tr('Suele durar {0} km', [distancia(f.vidaUtilKm!)]), style: textos.bodySmall),
                  ],
                ),
              ),
            Fila(
              linea: i + 1 < filas.length && filas[i + 1].tipo == f.tipo,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.marca ?? '', style: textos.titleSmall),
                        Text(f.piezas == 1 ? tr('1 repuesto') : tr('{0} repuestos', [f.piezas]), style: textos.bodySmall),
                        if (f.vidaUtilKm case final d? when f.km != null && f.km! < d * .8)
                          TextoEstado(Estado.amarillo, texto: tr('Duró {0} % de lo que suele durar', [(f.km! * 100 / d).round()])),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(conUnidad((f.km ?? 0).round()), style: textos.titleSmall),
                      Text(
                        f.costoMilKm == null ? tr('Sin precio') : tr('{0} cada 1.000 km', [pesos(cadaMil(f.costoMilKm!))]),
                        style: textos.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
