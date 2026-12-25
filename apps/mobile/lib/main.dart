import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/proveedores.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'core/avisos/segundo_plano.dart';
import 'core/idioma.dart';
import 'core/network/cliente_api.dart';
import 'core/platform/boveda.dart';
import 'core/platform/camara.dart';
import 'demo/demo.dart';
import 'features/auth/sesion.dart';

Future<void> main() => iniciar();

/// [camara] la cambia la prueba en el emulador, que no puede manejar la app de cámara.
Future<void> iniciar({Camara? camara}) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode && !modoDemo && !urlApi.startsWith('https://')) {
    throw StateError('Una versión de entrega necesita --dart-define=API_URL=https://...');
  }
  LicenseRegistry.addLicense(() async* {
    for (final f in ['Inter', 'SpaceGrotesk']) {
      yield LicenseEntryWithLineBreaks([f], await rootBundle.loadString('assets/fonts/$f-OFL.txt'));
    }
    yield LicenseEntryWithLineBreaks(['SQLCipher'], await rootBundle.loadString('assets/SQLCipher-LICENSE.txt'));
  });
  final boveda = BovedaSegura();
  await cargarIdioma(boveda, abierta: true);
  final almacen = await AlmacenSesion.abrir(boveda);
  if (!modoDemo) await prepararSegundoPlano();
  runApp(
    ProviderScope(
      overrides: [
        bovedaProvider.overrideWithValue(boveda),
        almacenSesionProvider.overrideWithValue(almacen),
        if (camara != null) camaraProvider.overrideWithValue(camara),
      ],
      child: const AppTractotag(),
    ),
  );
}

class AppTractotag extends ConsumerWidget {
  const AppTractotag({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Los textos no dependen del contexto: al cambiar de idioma se vuelve a dibujar todo, sin perder lo que se estaba escribiendo.
    ref.listen(idiomaProvider, (_, _) {
      void redibujar(Element e) {
        e.markNeedsBuild();
        e.visitChildren(redibujar);
      }

      (context as Element).visitChildren(redibujar);
    });
    return MaterialApp.router(
      title: 'Tractotag',
      debugShowCheckedModeBanner: false,
      theme: temaTractotag(),
      locale: ref.watch(idiomaProvider).region,
      supportedLocales: [for (final i in Idioma.values) i.region],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
