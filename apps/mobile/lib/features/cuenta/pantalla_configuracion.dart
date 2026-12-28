import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/ajustes.dart';
import '../../core/idioma.dart';
import '../registros/formulario.dart';
import 'elegir_idioma.dart';

/// Idioma, tema, tamaño de letra y unidad de distancia (RF-41, RF-48, RF-49). Cada cambio se ve y se guarda al tocarlo.
class PantallaConfiguracion extends ConsumerWidget {
  const PantallaConfiguracion({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final a = ref.watch(ajustesProvider);
    final cambiar = ref.read(ajustesProvider.notifier).cambiar;
    Widget grupo(String nombre, Widget opciones, String nota) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Campo(nombre, opciones),
          const SizedBox(height: 6),
          Text(nota, style: textos.bodySmall),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(tr('Configuración'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Fila(
            key: const Key('idioma'),
            alTocar: () => elegirIdioma(context, ref),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Idioma'), style: textos.titleSmall),
                      const SizedBox(height: 2),
                      Text(ref.watch(idiomaProvider).nombre, style: textos.bodyMedium),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
          grupo(
            tr('Tema'),
            Opciones<Tema>(
              opciones: {Tema.claro: tr('Claro'), Tema.oscuro: tr('Oscuro'), Tema.celular: tr('Como el celular')},
              elegida: a.tema,
              alElegir: (x) => cambiar(a.con(tema: x)),
            ),
            tr('El claro se lee mejor al sol. El oscuro cansa menos de noche.'),
          ),
          grupo(
            tr('Tamaño de la letra'),
            Opciones<Letra>(
              opciones: {Letra.normal: tr('Normal'), Letra.grande: tr('Grande'), Letra.muyGrande: tr('Muy grande')},
              elegida: a.letra,
              alElegir: (x) => cambiar(a.con(letra: x)),
            ),
            tr('Se suma al tamaño que ya tiene en su celular.'),
          ),
          grupo(
            tr('Distancia'),
            Opciones<Distancia>(
              opciones: {Distancia.km: tr('Kilómetros'), Distancia.millas: tr('Millas')},
              elegida: a.distancia,
              alElegir: (x) => cambiar(a.con(distancia: x)),
            ),
            tr('Elija la que marca el tablero. Solo cambia en este celular; los reportes en PDF y Excel siguen en kilómetros.'),
          ),
        ],
      ),
    );
  }
}
