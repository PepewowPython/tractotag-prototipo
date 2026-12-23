import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/proveedores.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'core/avisos/segundo_plano.dart';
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
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Tractotag',
    debugShowCheckedModeBanner: false,
    theme: temaTractotag(),
    locale: const Locale('es', 'CO'),
    supportedLocales: const [Locale('es', 'CO')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    routerConfig: ref.watch(routerProvider),
  );
}
