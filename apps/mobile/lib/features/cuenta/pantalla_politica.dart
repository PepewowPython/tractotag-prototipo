import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/theme.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

/// Identifica el texto de assets/politica.txt. Cambiarla cada vez que cambie el texto: el servidor guarda
/// cuál aceptó cada usuario (Ley 1581 de 2012, artículos 9 y 12).
const versionPolitica = '2026-12-24.2-borrador';

/// Se puede leer sin iniciar sesión, porque hay que conocerla antes de aceptarla.
class PantallaPolitica extends StatefulWidget {
  const PantallaPolitica({super.key});

  @override
  State<PantallaPolitica> createState() => _PantallaPoliticaState();
}

class _PantallaPoliticaState extends State<PantallaPolitica> {
  late final _texto = rootBundle.loadString('assets/politica.txt');

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Política de datos'))),
      body: SafeArea(
        child: FutureBuilder(
          future: _texto,
          builder: (_, texto) => ListView(
            padding: const EdgeInsets.all(Medidas.margen),
            children: [
              if (versionPolitica.endsWith('borrador')) ...[
                Aviso(
                  tr('Borrador sin revisar por un abogado. Solo para pruebas con datos ficticios.'),
                  icono: Icons.info_outline,
                  estado: Estado.amarillo,
                ),
                const SizedBox(height: 16),
              ],
              for (final linea in (texto.data ?? '').split('\n'))
                if (linea.startsWith('# '))
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 6),
                    child: Semantics(header: true, child: Text(linea.substring(2), style: textos.titleMedium)),
                  )
                else if (linea.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(linea, style: textos.bodyMedium),
                  ),
              const SizedBox(height: 12),
              Text(tr('Versión {0}', [versionPolitica]), style: textos.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
