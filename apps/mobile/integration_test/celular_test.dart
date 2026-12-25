// La app real en Android: Keystore, SQLCipher, pantallas y envío. La lanza scripts/probar-en-emulador.sh,
// que cierra el proceso y corta la señal entre fases. Cada fase se deduce de lo que quedó guardado y anuncia
// su nombre: si se perdiera la sesión o la cola, el script esperaría una fase que nunca llega y fallaría.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' show ImageByteFormat, PictureRecorder;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tractotag/app/proveedores.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/platform/boveda.dart';
import 'package:tractotag/core/platform/camara.dart';
import 'package:tractotag/main.dart' as app;

const _kmNuevo = '412345';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true; // un toque que no llega es una falla, no una advertencia

  testWidgets('en el celular', (t) async {
    // El emulador está en inglés, y esta prueba busca los textos en español.
    await BovedaSegura().escribir('idioma', 'es');
    await app.iniciar(camara: _CamaraDibujada());
    await _esperar(t, () => find.byKey(const Key('usuario')).evaluate().isNotEmpty || find.text('Flota').evaluate().isNotEmpty);

    if (find.byKey(const Key('usuario')).evaluate().isNotEmpty) {
      await _ingresar(t);
      return _anunciar('ingreso');
    }
    await _ver(t, 'TDM 101');
    final ref = ProviderScope.containerOf(t.element(find.byType(app.AppTractotag)));
    final espacio = await ref.read(espacioProvider.future);
    // Lo ya enviado también cuenta: con señal, el motor puede vaciar la cola antes de llegar aquí.
    final registrado = (await espacio.base.flota().get()).any((v) => '${v.km}' == _kmNuevo);
    if (!registrado) {
      await _sinSenal(t);
      return _anunciar('sin-senal');
    }
    await _enviarYSalir(t);
    _anunciar('envio');
  }, timeout: const Timeout(Duration(minutes: 4)));
}

Future<void> _ingresar(WidgetTester t) async {
  await _captura(t, '1-ingreso');
  await t.enterText(find.byKey(const Key('usuario')), 'tecnico@demo.tractotag.test');
  await t.enterText(find.byKey(const Key('clave')), 'tractotag-dev');
  FocusManager.instance.primaryFocus?.unfocus();
  await _tocar(t, find.byKey(const Key('politica')));
  await _tocar(t, find.widgetWithText(FilledButton, 'Iniciar sesión'));
  await _ver(t, 'TDM 101');
  await _captura(t, '2-flota');
  await _nadaLegible(t);
}

/// La base, la llave y los tokens no se pueden leer en los archivos de la app.
Future<void> _nadaLegible(WidgetTester t) async {
  final ref = ProviderScope.containerOf(t.element(find.byType(app.AppTractotag)));
  final sesion = ref.read(sesionProvider)!;
  final llave = await ref.read(bovedaProvider).leer('llave_${sesion.usuarioId}');
  expect(llave, matches(RegExp(r'^[0-9a-f]{64}$')));
  final base = await archivoDeBase(sesion.usuarioId);
  expect(base.existsSync(), isTrue);
  expect(latin1.decode((await base.readAsBytes()).take(15).toList()), isNot('SQLite format 3'));

  final raiz = (await getApplicationSupportDirectory()).parent;
  var revisados = 0;
  for (final f in raiz.listSync(recursive: true, followLinks: false).whereType<File>()) {
    // Código de la propia prueba en modo debug, que contiene estos textos.
    if (f.path.contains('/app_flutter/') || f.path.contains('/code_cache/') || f.path.contains('/lib/')) continue;
    final texto = latin1.decode(await f.readAsBytes());
    for (final secreto in ['TDM101', llave!, sesion.refreshToken, sesion.tokenAcceso]) {
      expect(texto.contains(secreto), isFalse, reason: 'hay datos legibles en ${f.path}');
    }
    revisados++;
  }
  expect(revisados, greaterThan(1));
}

Future<void> _sinSenal(WidgetTester t) async {
  await _ver(t, 'Sin señal');
  await _captura(t, '3-sin-senal');
  await _tocar(t, find.text('TDM 101'));
  await _ver(t, 'Actualizar kilometraje');
  await _captura(t, '4-vehiculo');
  await _tocar(t, find.text('Actualizar kilometraje'));
  await _esperar(t, () => find.byKey(const Key('km')).evaluate().isNotEmpty);
  await t.enterText(find.byKey(const Key('km')), _kmNuevo);
  await _captura(t, '5-kilometraje');
  await _tocar(t, find.widgetWithText(FilledButton, 'Guardar'));
  await _ver(t, '412.345 km');

  // Requinteo de la llanta que está vencida, también sin señal.
  await _tocar(t, find.text('Vencida hace 145 km').last);
  await _esperar(t, () => find.byKey(const Key('dato-torque_nm')).evaluate().isNotEmpty);
  await t.enterText(find.byKey(const Key('dato-torque_nm')), '610');
  await _captura(t, '6-requinteo');
  await _tocar(t, find.text('Guardar requinteo'));
  // El panel queda desplazado donde estaba: el encabezado no sirve para saber que se volvió.
  await _esperar(t, () => find.text('Guardar requinteo').evaluate().isEmpty, 'el requinteo no se guardó');
  await _esperar(t, () => find.text('Vencida hace 145 km').evaluate().isEmpty, 'el requinteo no cerró la tarea');
  await _captura(t, '7-cerrada');

  // Novedad con foto. Va al final del panel.
  await t.scrollUntilVisible(find.text('Reportar novedad'), 150, scrollable: find.byType(Scrollable).last);
  await _tocar(t, find.text('Reportar novedad'));
  await _ver(t, 'Guardar novedad');
  await _tocar(t, find.byKey(const Key('tomar-foto')));
  await _ver(t, 'Otra foto');
  await _tocar(t, find.text('Luces'));
  await t.enterText(find.byKey(const Key('descripcion')), 'Stop izquierdo fundido');
  await _captura(t, '8-novedad');
  await _tocar(t, find.text('Guardar novedad'));
  await _esperar(t, () => find.text('Guardar novedad').evaluate().isEmpty, 'la novedad no se guardó');
  final ref = ProviderScope.containerOf(t.element(find.byType(app.AppTractotag)));
  final base = (await ref.read(espacioProvider.future)).base;
  // Kilometraje, requinteo, novedad y la fila de su foto.
  expect(await base.porEnviar().get(), hasLength(4));
  expect(await base.fotosPorSubir().get(), hasLength(1));
}

Future<void> _enviarYSalir(WidgetTester t) async {
  final ref = ProviderScope.containerOf(t.element(find.byType(app.AppTractotag)));
  final sesion = ref.read(sesionProvider)!;
  await _tocar(t, find.text('Perfil'));
  await _ver(t, 'Todo está enviado');
  await _captura(t, '9-enviado');
  // La lista solo construye lo que se ve: en pantallas bajas el botón todavía no existe.
  final salir = find.widgetWithText(OutlinedButton, 'Cerrar sesión');
  await t.scrollUntilVisible(salir, 100, scrollable: find.byType(Scrollable).last);
  await _tocar(t, salir);
  await _ver(t, '¿Cerrar la sesión?');
  await _tocar(t, find.text('Cerrar sesión').last);
  await _esperar(t, () => find.byKey(const Key('usuario')).evaluate().isNotEmpty);
  final base = await archivoDeBase(sesion.usuarioId);
  await _esperar(t, () => !base.existsSync());
  await t.pump(const Duration(seconds: 1));
  expect(await ref.read(bovedaProvider).leer('llave_${sesion.usuarioId}'), isNull);
}

/// La prueba no puede manejar la app de cámara. Dibuja una imagen grande y difícil de comprimir, y usa la compresión real.
class _CamaraDibujada implements Camara {
  @override
  Future<FotoTomada?> tomar() async {
    const lado = Size(3000, 2250);
    final grabador = PictureRecorder();
    final lienzo = Canvas(grabador);
    final azar = Random(1);
    for (var i = 0; i < 12000; i++) {
      lienzo.drawCircle(
        Offset(azar.nextDouble() * lado.width, azar.nextDouble() * lado.height),
        5 + azar.nextDouble() * 60,
        Paint()..color = Color(0xFF000000 | azar.nextInt(0xFFFFFF)),
      );
    }
    final imagen = await grabador.endRecording().toImage(lado.width.toInt(), lado.height.toInt());
    final png = (await imagen.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List();
    final jpeg = await comprimir(png);
    debugPrint('FOTO de ${png.length} a ${jpeg.length} bytes');
    return FotoTomada(jpeg, DateTime.now());
  }
}

void _anunciar(String fase) => debugPrint('FASE $fase LISTA');

/// El script toma la foto de la pantalla cuando ve este texto en el registro.
Future<void> _captura(WidgetTester t, String nombre) async {
  await t.pump(const Duration(seconds: 1));
  debugPrint('CAPTURA $nombre');
  await t.pump(const Duration(seconds: 4));
}

Future<void> _ver(WidgetTester t, String texto) => _esperar(t, () => find.text(texto).evaluate().isNotEmpty, 'no apareció "$texto"');

Future<void> _tocar(WidgetTester t, Finder f) async {
  // En un celular lento, el teclado y las transiciones siguen moviendo la pantalla un buen rato. Se toca cuando el elemento
  // lleva dos revisiones en el mismo sitio y nada lo tapa; si no, el toque cae en otro lado sin que se note.
  final limite = DateTime.now().add(const Duration(seconds: 20));
  Rect? antes;
  while (true) {
    await t.pump(const Duration(milliseconds: 300));
    await t.ensureVisible(f);
    await t.pump(const Duration(milliseconds: 300));
    final ahora = t.getRect(f);
    if (ahora == antes && f.hitTestable().evaluate().isNotEmpty) break;
    if (DateTime.now().isAfter(limite)) fail('no se pudo tocar $f: sigue moviéndose o algo lo tapa');
    antes = ahora;
  }
  await t.tap(f);
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> _esperar(WidgetTester t, bool Function() listo, [String motivo = 'se acabó la espera']) async {
  final limite = DateTime.now().add(const Duration(seconds: 60));
  while (!listo()) {
    if (DateTime.now().isAfter(limite)) {
      final textos = [for (final w in t.widgetList<Text>(find.byType(Text))) w.data];
      fail('$motivo. En pantalla: $textos');
    }
    await t.pump(const Duration(milliseconds: 200));
  }
}
