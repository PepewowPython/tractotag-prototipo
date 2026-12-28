import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/piezas_ui.dart';
import '../app/proveedores.dart';
import '../app/theme.dart';
import '../features/auth/pantalla_ingreso.dart' show Portada;
import 'demo.dart';
import '../core/idioma.dart';

/// Reemplaza el ingreso en la demostración: se elige un papel y se entra, sin contraseña.
class PantallaDemo extends ConsumerWidget {
  const PantallaDemo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: ListView(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 24),
          children: [
            const Portada(),
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 24, Medidas.margen, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('¿Con quién quiere entrar?'), style: textos.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    tr('Es una demostración con una flota ficticia. Lo que registre queda solo en este celular.'),
                    style: textos.bodySmall,
                  ),
                ],
              ),
            ),
            for (final (sesion, papel, detalle) in personasDemo)
              Fila(
                linea: sesion != personasDemo.last.$1,
                alTocar: () => ref.read(almacenSesionProvider).guardar(sesion),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr(papel), style: textos.titleLarge),
                          const SizedBox(height: 2),
                          Text('${sesion.nombre}. ${tr(detalle)}', style: textos.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 16, Medidas.margen, 0),
              child: OutlinedButton(onPressed: () => context.push('/registro'), child: Text(tr('Ver cómo se crea una cuenta'))),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 8, Medidas.margen, 0),
              child: OutlinedButton(onPressed: () => context.push('/recuperar'), child: Text(tr('Ver cómo se recupera la contraseña'))),
            ),
          ],
        ),
      ),
    );
  }
}
