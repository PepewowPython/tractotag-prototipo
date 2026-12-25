import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/idioma.dart';

final _urlProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, id) => ref.watch(apiProvider).urlFoto(id),
  retry: (_, _) => null,
);

/// Las fotos de un trabajo o de una novedad. Las que siguen en el celular se ven sin señal; las demás se piden al servidor.
class PantallaFotos extends ConsumerWidget {
  const PantallaFotos(this.registro, {super.key});
  final String registro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fotos = ref.watch(fotosProvider(registro)).value ?? const <FotosDeResult>[];
    return Scaffold(
      appBar: AppBar(title: Text(tr('Fotos'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          for (final f in fotos) ...[
            _Imagen(f),
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 8, Medidas.margen, 20),
              child: Text(tr('Tomada {0}', [cuando(DateTime.parse(f.tomadaEn).toLocal())]), style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
        ],
      ),
    );
  }
}

class _Imagen extends ConsumerWidget {
  const _Imagen(this.f);
  final FotosDeResult f;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etiqueta = tr('Foto del registro');
    if (f.jpeg case final jpeg?) return Image.memory(jpeg, fit: BoxFit.fitWidth, semanticLabel: etiqueta);
    Widget mensaje(String t, [VoidCallback? reintentar]) => Padding(
      padding: const EdgeInsets.fromLTRB(Medidas.margen, Medidas.margen, Medidas.margen, 0),
      child: Aviso(
        t,
        icono: Icons.image_not_supported_outlined,
        accion: reintentar == null ? null : TextButton(onPressed: reintentar, child: Text(tr('Intentar de nuevo'))),
      ),
    );
    if (!f.subida) return mensaje(tr('Esta foto todavía no ha llegado desde el celular donde se tomó.'));
    void otraVez() => ref.invalidate(_urlProvider(f.id));
    const cargando = AspectRatio(
      aspectRatio: 4 / 3,
      child: Center(child: CircularProgressIndicator()),
    );
    return ref
        .watch(_urlProvider(f.id))
        .when(
          loading: () => cargando,
          error: (_, _) => mensaje(tr('Para ver esta foto necesita señal.'), otraVez),
          data: (url) => Image.network(
            url,
            fit: BoxFit.fitWidth,
            semanticLabel: etiqueta,
            loadingBuilder: (_, hijo, avance) => avance == null ? hijo : cargando,
            errorBuilder: (_, _, _) => mensaje(tr('No se pudo descargar la foto.'), otraVez),
          ),
        );
  }
}
