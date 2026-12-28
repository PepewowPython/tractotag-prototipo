import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../../core/legal.dart';

/// Se pueden leer sin iniciar sesión, porque hay que conocerlos antes de aceptarlos.
class PantallaPolitica extends StatelessWidget {
  const PantallaPolitica({super.key});

  @override
  Widget build(BuildContext context) =>
      _TextoLegal(titulo: tr('Política de datos'), archivo: 'politica', version: versionPolitica, pie: const _AceptarCambio());
}

class PantallaTerminos extends StatelessWidget {
  const PantallaTerminos({super.key});

  @override
  Widget build(BuildContext context) => _TextoLegal(titulo: tr('Términos de uso'), archivo: 'terminos', version: versionTerminos);
}

/// La política cambió desde que esta persona la aceptó. En la demostración no se acepta nada.
final politicaPorAceptarProvider = Provider<bool>((ref) {
  final s = ref.watch(sesionProvider);
  return s != null && !s.vencida && !ref.watch(demoProvider) && s.politica != versionPolitica;
});

/// Lo muestra antes de seguir usando los datos con el texto nuevo (Decreto 1377 de 2013, artículo 5). No impide trabajar.
class AvisoPolitica extends ConsumerWidget {
  const AvisoPolitica({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(politicaPorAceptarProvider)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Medidas.separacion),
      child: Aviso(
        tr('Cambió la política de datos. Léala y acéptela.'),
        accion: TextButton(onPressed: () => context.push('/politica'), child: Text(tr('Leer la política'))),
      ),
    );
  }
}

class _AceptarCambio extends ConsumerStatefulWidget {
  const _AceptarCambio();

  @override
  ConsumerState<_AceptarCambio> createState() => _AceptarCambioState();
}

class _AceptarCambioState extends ConsumerState<_AceptarCambio> {
  bool _enviando = false;
  String? _error;

  Future<void> _aceptar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    final error = await intentar(() => ref.read(enLineaProvider).aceptarPolitica());
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _error = error;
    });
    if (error == null && context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(politicaPorAceptarProvider)) return const SizedBox.shrink();
    return BarraAccion(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null) ...[Aviso(_error!, estado: Estado.rojo), const SizedBox(height: Medidas.separacion)],
          FilledButton(onPressed: _enviando ? null : _aceptar, child: Text(_enviando ? tr('Guardando…') : tr('Aceptar la política'))),
        ],
      ),
    );
  }
}

class _TextoLegal extends StatefulWidget {
  const _TextoLegal({required this.titulo, required this.archivo, required this.version, this.pie});
  final String titulo;
  final String archivo;
  final String version;
  final Widget? pie;

  @override
  State<_TextoLegal> createState() => _TextoLegalState();
}

class _TextoLegalState extends State<_TextoLegal> {
  late final _texto = rootBundle.loadString('assets/legal/${widget.archivo}.txt', cache: false);

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo)),
      bottomNavigationBar: widget.pie,
      body: SafeArea(
        child: FutureBuilder(
          future: _texto,
          builder: (_, texto) => ListView(
            padding: const EdgeInsets.all(Medidas.margen),
            children: [
              if (widget.version.endsWith('borrador')) ...[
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
              Text(tr('Versión {0}', [widget.version]), style: textos.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
