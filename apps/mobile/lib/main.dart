import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/proveedores.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'core/ajustes.dart';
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
  ajustes = await Ajustes.leer(boveda);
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

class AppTractotag extends ConsumerStatefulWidget {
  const AppTractotag({super.key});

  @override
  ConsumerState<AppTractotag> createState() => _AppTractotagState();
}

class _AppTractotagState extends ConsumerState<AppTractotag> {
  Object? _dibujado;

  @override
  Widget build(BuildContext context) {
    final idioma = ref.watch(idiomaProvider);
    final a = ref.watch(ajustesProvider);
    temaOscuro = switch (a.tema) {
      Tema.claro => false,
      Tema.oscuro => true,
      Tema.celular => MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    // Los textos, los colores y las distancias no dependen del contexto: al cambiar un ajuste se vuelve a dibujar todo, sin perder lo
    // que se estaba escribiendo.
    final ahora = (idioma, a, temaOscuro);
    if (_dibujado != null && _dibujado != ahora) {
      void redibujar(Element e) {
        e.markNeedsBuild();
        e.visitChildren(redibujar);
      }

      (context as Element).visitChildren(redibujar);
    }
    _dibujado = ahora;
    return MaterialApp.router(
      title: 'Tractotag',
      debugShowCheckedModeBanner: false,
      theme: temaTractotag(),
      themeAnimationDuration: Duration.zero,
      locale: idioma.region,
      supportedLocales: [for (final i in Idioma.values) i.region],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      builder: (context, pantalla) => _ConLetra(a.letra, child: pantalla!),
    );
  }
}

/// Aplica el tamaño de letra elegido, y los íconos de la barra del celular según el tema.
class _ConLetra extends StatelessWidget {
  const _ConLetra(this.letra, {required this.child});
  final Letra letra;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final medios = MediaQuery.of(context);
    final delCelular = medios.textScaler.scale(16) / 16;
    final iconos = temaOscuro ? Brightness.light : Brightness.dark;
    return MediaQuery(
      data: letra == Letra.normal
          ? medios
          : medios.copyWith(textScaler: TextScaler.linear(max(delCelular, min(Letra.maximo, delCelular * letra.factor)))),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: iconos,
          statusBarBrightness: temaOscuro ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colores.superficie,
          systemNavigationBarIconBrightness: iconos,
          systemNavigationBarContrastEnforced: false,
        ),
        child: child,
      ),
    );
  }
}
