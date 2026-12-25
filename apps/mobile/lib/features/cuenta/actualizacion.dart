import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

/// El número de construcción de esta app (versionCode). Lo pone quien arma el APK; en desarrollo es 0 y no se avisa nada.
const construccion = int.fromEnvironment('CONSTRUCCION');

class VersionPublicada {
  const VersionPublicada({required this.minima, required this.ultima, required this.url, this.reinstalar = false});

  static VersionPublicada? deJson(Map<String, dynamic> j) {
    final url = j['url'];
    if (url is! String || !url.startsWith('https://')) return null;
    return VersionPublicada(
      minima: (j['minima'] as num?)?.toInt() ?? 0,
      ultima: (j['ultima'] as num?)?.toInt() ?? 0,
      url: url,
      reinstalar: j['reinstalar'] == true,
    );
  }

  final int minima;
  final int ultima;
  final String url;

  /// La nueva está firmada con otra llave: Android no la instala encima, hay que quitar esta primero.
  final bool reinstalar;
}

final construccionProvider = Provider<int>((ref) => construccion);

/// La versión publicada, si es más nueva que esta. null: está al día, no hay señal o no se sabe.
final actualizacionProvider = FutureProvider<VersionPublicada?>((ref) async {
  final esta = ref.watch(construccionProvider);
  // El enlace es de un APK. En iPhone las versiones nuevas llegan por la App Store.
  if (esta == 0 || defaultTargetPlatform == TargetPlatform.iOS) return null;
  final v = await ref.watch(enLineaProvider).version();
  return v != null && v.ultima > esta ? v : null;
}, retry: (_, _) => null);

/// Avisa que hay una versión nueva. Android la descarga en el navegador y pregunta antes de instalarla.
class AvisoActualizacion extends ConsumerWidget {
  const AvisoActualizacion({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(actualizacionProvider).value;
    if (v == null) return const SizedBox.shrink();
    final urgente = ref.watch(construccionProvider) < v.minima;
    return Padding(
      padding: const EdgeInsets.only(bottom: Medidas.separacion),
      child: Aviso(
        [
          urgente ? tr('Esta versión ya no sirve. Actualice la app.') : tr('Hay una versión nueva de Tractotag.'),
          if (v.reinstalar)
            ref.watch(demoProvider)
                ? tr('Para instalarla, primero quite esta: se borra lo que registró.')
                : tr('Para instalarla, primero envíe sus registros y quite esta.'),
        ].join(' '),
        icono: Icons.system_update_outlined,
        estado: urgente ? Estado.rojo : null,
        accion: TextButton(onPressed: () => abrirEnlace(context, ref, v.url), child: Text(tr('Actualizar'))),
      ),
    );
  }
}
