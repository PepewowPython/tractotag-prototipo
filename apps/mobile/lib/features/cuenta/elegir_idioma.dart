import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/idioma.dart';

/// Los cinco idiomas, cada uno con su propio nombre (RF-41).
Future<void> elegirIdioma(BuildContext context, WidgetRef ref) async {
  final elegido = await showModalBottomSheet<Idioma>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 20, Medidas.margen, 8),
              child: Text(tr('Idioma'), style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final i in Idioma.values)
              Semantics(
                selected: i == idiomaActual,
                child: Fila(
                  key: Key('idioma-${i.name}'),
                  linea: i != Idioma.values.last,
                  alTocar: () => Navigator.of(context).pop(i),
                  child: Row(
                    children: [
                      Expanded(child: Text(i.nombre, style: Theme.of(context).textTheme.titleSmall)),
                      if (i == idiomaActual) const Icon(Icons.check),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  if (elegido != null) await ref.read(idiomaProvider.notifier).elegir(elegido);
}

/// Para cambiarlo antes de entrar, cuando la persona todavía no puede llegar a su perfil.
class BotonIdioma extends ConsumerWidget {
  const BotonIdioma({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
    key: const Key('idioma'),
    style: TextButton.styleFrom(foregroundColor: Colors.white, backgroundColor: Colores.tinta, minimumSize: const Size(48, 48)),
    onPressed: () => elegirIdioma(context, ref),
    icon: const Icon(Icons.language),
    label: Text(ref.watch(idiomaProvider).nombre),
  );
}
