import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distancia.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/catalogo_referencia.dart';
import '../../core/domain/ficha_tecnica.dart';
import '../../core/domain/vencimientos.dart';
import '../admin/catalogo.dart' show lugares;
import '../../core/idioma.dart';

/// Lo que dicen las fichas para este vehículo: torques, motor y repuestos que le sirven (RF-38). Funciona sin señal.
class PantallaFicha extends ConsumerWidget {
  const PantallaFicha(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final v = ref.watch(flotaProvider).value?.where((x) => x.datos.id == id).firstOrNull?.datos;
    final ficha = ref.watch(fichaTecnicaProvider).value;
    if (v == null || ficha == null) {
      return SinDatos(ref.watch(flotaProvider).value == null || v != null ? null : tr('Este vehículo ya no está en la flota.'));
    }
    final equipo = (tipo: v.tipo, marca: v.marca, modelo: v.modelo, motor: v.motor);
    final motor = ficha.motor(v.motor);
    final repuestos = [
      for (final r in ref.watch(repuestosConocidosProvider).value ?? const <RepuestoConocido>[])
        if (r.referencia != null && sirve(r, equipo) == Sirve.si) r,
    ];
    final puedeEditar = ref.watch(sesionProvider)?.editaFlota ?? false;
    final falta = [
      if (v.marca == null || v.modelo == null) tr('la marca y el modelo'),
      if (v.tipo != 'remolque' && v.motor == null) tr('el motor'),
    ].join(tr(' y '));
    Widget titulo(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(Medidas.margen, 28, Medidas.margen, 0),
      child: Text(t, style: textos.titleLarge),
    );
    Widget dato(String nombre, String valor, {String? nota, String? fuente, bool linea = true}) => Fila(
      linea: linea,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nombre, style: textos.bodySmall),
          Text(valor, style: textos.titleSmall),
          if (nota != null) Text(nota, style: textos.bodySmall),
          if (fuente != null) _Fuente(fuente),
        ],
      ),
    );
    List<Widget> torques(String que, String nombre) {
      final suyos = ficha.torques(que, equipo);
      if (suyos.isEmpty) return [dato(nombre, tr('Sin ficha'), nota: tr('Use el del manual o pregúntelo en el concesionario.'))];
      return [
        for (final t in suyos)
          dato(
            [nombre, if (t.tornillo case final x?) tr(x)].join(', '),
            t.rango,
            nota: t.nota == null ? null : tr(t.nota!),
            fuente: t == suyos.last || t.fuente != suyos.last.fuente ? t.fuente : null,
          ),
      ];
    }

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Ficha técnica'), style: textos.headlineLarge),
                const SizedBox(height: 6),
                Text([placa(v.placa), ?v.marca, ?v.modelo, ?v.motor].join(', '), style: textos.bodyMedium),
                if (falta.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Aviso(
                    tr('Anote {0} para ver todo lo que le corresponde.', [falta]),
                    accion: puedeEditar
                        ? TextButton(onPressed: () => context.push('/vehiculo/$id/editar'), child: Text(tr('Completar datos')))
                        : null,
                  ),
                ],
              ],
            ),
          ),
          titulo(tr('Requinteos')),
          ...torques('rueda', tr('Tuercas de rueda')),
          ...torques('grapas', tr('Grapas en U')),
          if (v.tipo != 'remolque') ...[
            titulo(tr('Motor')),
            if (motor == null)
              dato(tr('Intervalos'), tr('Sin ficha'), nota: tr('Se usan los del catálogo de la empresa.'), linea: false)
            else ...[
              if (motor.aceite case (final a, final b))
                dato(
                  tr('Cambio de aceite'),
                  a == b ? tr('Cada {0} km', [delFabricante(a)]) : tr('Cada {0} a {1} km', [delFabricante(a), delFabricante(b)]),
                  nota: tr('Lo menor, para trabajo pesado o mucho ralentí.'),
                ),
              if (motor.valvulas != null) dato(tr('Calibración de válvulas'), tr(motor.valvulas!)),
              if (motor.nota != null || motor.fuente != null)
                dato(
                  tr('Tenga en cuenta'),
                  motor.nota == null ? tr('Dato del fabricante') : tr(motor.nota!),
                  fuente: motor.fuente,
                  linea: false,
                ),
            ],
          ],
          titulo(tr('Repuestos que le sirven')),
          if (repuestos.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 12, Medidas.margen, 0),
              child: Text(tr('La lista todavía no tiene referencias confirmadas para este vehículo.'), style: textos.bodyMedium),
            ),
          for (final r in repuestos)
            dato(
              lugares[r.tipo]?.$1 ?? r.tipo,
              '${r.marca} ${r.referencia}',
              nota: r.para == null ? null : trDato(r.para!),
              linea: r != repuestos.last,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 24, Medidas.margen, 0),
            child: Text(
              tr('Son datos de fichas y catálogos, no reemplazan el manual. Antes de comprar o apretar, confírmelos con el VIN.'),
              style: textos.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _Fuente extends ConsumerWidget {
  const _Fuente(this.url);
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 12)),
    onPressed: () => abrirEnlace(context, ref, url),
    child: Text(tr('Fuente: {0}', [Uri.parse(url).host.replaceFirst('www.', '')])),
  );
}
