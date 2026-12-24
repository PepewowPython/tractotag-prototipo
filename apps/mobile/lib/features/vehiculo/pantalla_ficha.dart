import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/catalogo_referencia.dart';
import '../../core/domain/ficha_tecnica.dart';
import '../../core/domain/vencimientos.dart';
import '../admin/catalogo.dart' show lugares;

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
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final equipo = (tipo: v.tipo, marca: v.marca, modelo: v.modelo, motor: v.motor);
    final motor = ficha.motor(v.motor);
    final repuestos = [
      for (final r in ref.watch(repuestosConocidosProvider).value ?? const <RepuestoConocido>[])
        if (r.referencia != null && sirve(r, equipo) == Sirve.si) r,
    ];
    final puedeEditar = ref.watch(sesionProvider)?.editaFlota ?? false;
    final falta = [
      if (v.marca == null || v.modelo == null) 'la marca y el modelo',
      if (v.tipo != 'remolque' && v.motor == null) 'el motor',
    ].join(' y ');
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
      if (suyos.isEmpty) return [dato(nombre, 'Sin ficha', nota: 'Use el del manual o pregúntelo en el concesionario.')];
      return [
        for (final t in suyos)
          dato(
            [nombre, ?t.tornillo].join(', '),
            t.rango,
            nota: t.nota,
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
                Text('Ficha técnica', style: textos.headlineLarge),
                const SizedBox(height: 6),
                Text([placa(v.placa), ?v.marca, ?v.modelo, ?v.motor].join(', '), style: textos.bodyMedium),
                if (falta.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Aviso(
                    'Anote $falta para ver todo lo que le corresponde.',
                    accion: puedeEditar
                        ? TextButton(onPressed: () => context.push('/vehiculo/$id/editar'), child: const Text('Completar datos'))
                        : null,
                  ),
                ],
              ],
            ),
          ),
          titulo('Requinteos'),
          ...torques('rueda', 'Tuercas de rueda'),
          ...torques('grapas', 'Grapas en U'),
          if (v.tipo != 'remolque') ...[
            titulo('Motor'),
            if (motor == null)
              dato('Intervalos', 'Sin ficha', nota: 'Se usan los del catálogo de la empresa.', linea: false)
            else ...[
              if (motor.aceite case (final a, final b))
                dato(
                  'Cambio de aceite',
                  a == b ? 'Cada ${miles(a)} km' : 'Cada ${miles(a)} a ${miles(b)} km',
                  nota: 'Lo menor, para trabajo pesado o mucho ralentí.',
                ),
              if (motor.valvulas != null) dato('Calibración de válvulas', motor.valvulas!),
              if (motor.nota != null || motor.fuente != null)
                dato('Tenga en cuenta', motor.nota ?? 'Dato del fabricante', fuente: motor.fuente, linea: false),
            ],
          ],
          titulo('Repuestos que le sirven'),
          if (repuestos.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 12, Medidas.margen, 0),
              child: Text('La lista todavía no tiene referencias confirmadas para este vehículo.', style: textos.bodyMedium),
            ),
          for (final r in repuestos)
            dato(lugares[r.tipo]?.$1 ?? r.tipo, '${r.marca} ${r.referencia}', nota: r.para, linea: r != repuestos.last),
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 24, Medidas.margen, 0),
            child: Text(
              'Son datos de fichas y catálogos, no reemplazan el manual. Antes de comprar o apretar, confírmelos con el VIN.',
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
    onPressed: () => ref.read(enLineaProvider).abrir(url),
    child: Text('Fuente: ${Uri.parse(url).host.replaceFirst('www.', '')}'),
  );
}
