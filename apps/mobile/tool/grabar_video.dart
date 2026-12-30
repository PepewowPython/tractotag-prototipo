// Graba la app de verdad, con la flota ficticia, para el video y la presentación. No es una prueba: dibuja cada escena cuadro a
// cuadro y anota dónde se tocó. Uso, desde apps/mobile:
//   GRABAR=/ruta/de/salida flutter test tool/grabar_video.dart [--name escena]
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tractotag/app/proveedores.dart';
import 'package:tractotag/app/theme.dart';
import 'package:tractotag/core/ajustes.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/idioma.dart';
import 'package:tractotag/core/sync/motor_sync.dart';
import 'package:tractotag/demo/demo.dart';
import 'package:tractotag/features/auth/sesion.dart';
import 'package:tractotag/main.dart';

import '../test/apoyo.dart';

const _cuadro = Duration(microseconds: 33333);
// Con quién se entra, según el orden de personasDemo.
const _jefa = 0;
const _tecnica = 1;
const _conductor = 2;
const _admin = 3;

/// Una escena: cada paso es un toque, o ninguno, y los cuadros que siguen hasta que la pantalla queda quieta.
class Escena {
  Escena(this.t, this.nombre, this.espacio, this.almacen);
  final WidgetTester t;
  final String nombre;
  final Espacio espacio;
  final AlmacenSesion almacen;
  final _pasos = <Map<String, Object?>>[];
  int _n = 0;

  Directory get _carpeta => Directory('${Platform.environment['GRABAR']}/$nombre');

  /// Deja pasar un cuadro. Sin [grabar] solo prepara la pantalla.
  Future<void> _avanzar({bool grabar = true}) async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 6)));
    await t.pump(_cuadro);
    if (!grabar) return;
    await t.runAsync(() async {
      // La misma imagen que comparan las pruebas de pantallas, a tres pixeles por punto.
      final imagen = await captureImage(t.element(find.byType(AppTractotag)));
      final png = await imagen.toByteData(format: ui.ImageByteFormat.png);
      File('${_carpeta.path}/${'$_n'.padLeft(4, '0')}.png').writeAsBytesSync(png!.buffer.asUint8List());
      imagen.dispose();
    });
    _n++;
  }

  Future<void> preparar([int cuadros = 30]) async {
    for (var i = 0; i < cuadros; i++) {
      await _avanzar(grabar: false);
    }
  }

  /// Lleva [f] al centro de su lista, sin grabarlo.
  Future<void> mostrar(Finder f) async {
    if (f.evaluate().isEmpty) await t.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).last);
    await Scrollable.ensureVisible(t.element(f), alignment: 0.45);
    await preparar(10);
  }

  Future<void> _paso(int cuadros, {Offset? toque, required String que}) async {
    final desde = _n;
    for (var i = 0; i < cuadros; i++) {
      await _avanzar();
    }
    _pasos.add({
      'que': que,
      'desde': desde,
      'hasta': _n - 1,
      if (toque != null) 'toque': [toque.dx, toque.dy],
    });
  }

  Future<void> quieta([int cuadros = 1]) => _paso(cuadros, que: 'quieta');

  Future<void> tocar(Finder f, {int cuadros = 22}) async {
    final p = t.getCenter(f);
    await t.tapAt(p);
    await _paso(cuadros, toque: p, que: '$f'.split('"').elementAtOrNull(1) ?? 'toque');
    expect(t.takeException(), isNull);
  }

  /// Escribe letra por letra.
  Future<void> escribir(Finder f, String texto) async {
    final p = t.getCenter(f);
    final desde = _n;
    for (var i = 1; i <= texto.length; i++) {
      await t.enterText(f, texto.substring(0, i));
      for (var k = 0; k < 3; k++) {
        await _avanzar();
      }
    }
    _pasos.add({
      'que': 'escribir $texto',
      'desde': desde,
      'hasta': _n - 1,
      'toque': [p.dx, p.dy],
    });
  }

  /// Desliza como un dedo: arranca y frena suave.
  Future<void> deslizar(double dy, {int cuadros = 36, Finder? sobre}) async {
    final desde = _n;
    final g = await t.startGesture(t.getCenter(sobre ?? find.byType(Scrollable).last));
    await g.moveBy(Offset(0, dy.sign * 20));
    var llevado = 0.0;
    for (var i = 1; i <= cuadros; i++) {
      final meta = dy * Curves.easeInOutCubic.transform(i / cuadros);
      await g.moveBy(Offset(0, meta - llevado));
      llevado = meta;
      await _avanzar();
    }
    await g.up();
    await _avanzar();
    _pasos.add({'que': 'deslizar', 'desde': desde, 'hasta': _n - 1});
  }

  Future<void> cerrar() async {
    File('${_carpeta.path}/pasos.json').writeAsStringSync(jsonEncode({'cuadros': _n, 'pasos': _pasos}));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(espacio.cerrar);
  }
}

void escena(String nombre, int persona, Future<void> Function(Escena) guion, {Ajustes ajustes_ = const Ajustes()}) =>
    testWidgets(nombre, (t) async {
      final salida = Directory('${Platform.environment['GRABAR']}/$nombre');
      if (salida.existsSync()) salida.deleteSync(recursive: true);
      salida.createSync(recursive: true);
      t.view
        ..devicePixelRatio = 3
        ..physicalSize = const Size(1080, 2280);
      addTearDown(t.view.reset);
      late Espacio espacio;
      late AlmacenSesion almacen;
      final boveda = BovedaEnMemoria();
      var senal = () => true;
      await t.runAsync(() async {
        final base = BaseLocal(NativeDatabase.memory());
        final datos = datosDemo(File('assets/demo/datos.json.gz').readAsBytesSync(), DateTime.now());
        espacio = Espacio(
          base,
          MotorSync(base, ApiDemo(base, () async => datos, haySenal: () => senal()), dispositivoId: 'demo', subeFotos: false),
        );
        await espacio.motor.sincronizar();
        almacen = await AlmacenSesion.abrir(boveda);
        await almacen.guardar(personasDemo[persona].$1);
      });
      ajustes = ajustes_;
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            demoProvider.overrideWithValue(true),
            almacenSesionProvider.overrideWithValue(almacen),
            bovedaProvider.overrideWithValue(boveda),
            camaraProvider.overrideWithValue(CamaraFalsa()),
            espacioProvider.overrideWith((ref) {
              senal = () => ref.read(senalDemoProvider);
              return espacio;
            }),
          ],
          child: const AppTractotag(),
        ),
      );
      final e = Escena(t, nombre, espacio, almacen);
      await e.preparar();
      await guion(e);
      await e.cerrar();
    }, timeout: const Timeout(Duration(minutes: 8)));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  if (Platform.environment['GRABAR'] == null) return;
  tearDown(() {
    ajustes = const Ajustes();
    temaOscuro = false;
    idiomaActual = Idioma.es;
  });
  setUpAll(() async {
    for (final (familia, archivo) in [('Inter', 'Inter'), ('SpaceGrotesk', 'SpaceGrotesk')]) {
      await (FontLoader(familia)..addFont(rootBundle.load('assets/fonts/$archivo.ttf'))).load();
    }
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  Future<void> irA(Escena e, String ruta) async {
    GoRouter.of(e.t.element(find.byType(Scaffold).last)).push(ruta).ignore();
    await e.preparar(24);
  }

  Future<String> id(Escena e, String placa) async =>
      (await e.t.runAsync(() async => (await e.espacio.base.flota().get()).firstWhere((v) => v.placa == placa).id))!;
  Future<void> vehiculo(Escena e, String placa) async => irA(e, '/vehiculo/${await id(e, placa)}');

  escena('01-flota', _jefa, (e) async {
    await e.quieta();
    await e.deslizar(-900, cuadros: 48);
    await e.deslizar(900, cuadros: 34);
    await e.preparar(6);
    await e.quieta();
  });

  escena('02-diagrama', _jefa, (e) async {
    await e.quieta();
    await e.tocar(find.text('TFA 210'), cuadros: 26);
    await e.tocar(find.byKey(const Key('zona-2')), cuadros: 26);
    await e.tocar(find.textContaining('Llanta exterior').first, cuadros: 26);
    await e.deslizar(-260, cuadros: 26);
  });

  escena('03-requinteo', _tecnica, (e) async {
    final t = (await e.t.runAsync(
      () async => (await e.espacio.base.tareasAbiertas().get()).firstWhere((x) => x.tarea == 'Requinteo de tuercas de rueda'),
    ))!;
    await irA(e, '/tarea/${t.id}');
    await e.quieta();
    await e.escribir(find.byKey(const Key('dato-torque_nm')), '520');
    await e.escribir(find.byKey(const Key('dato-torque_nm')), '640');
    FocusManager.instance.primaryFocus?.unfocus();
    await e.preparar(4);
    await e.quieta();
    await e.tocar(find.textContaining('Guardar').last, cuadros: 26);
  });

  escena('04-cambio', _tecnica, (e) async {
    await vehiculo(e, 'TFA210');
    await e.tocar(find.byKey(const Key('zona-3')), cuadros: 26);
    await e.tocar(find.textContaining('Llanta exterior').first, cuadros: 26);
    await e.mostrar(find.text('Cambiar repuesto'));
    await e.quieta();
    await e.tocar(find.text('Cambiar repuesto'), cuadros: 26);
    await e.tocar(find.text('Desgaste'), cuadros: 12);
    await e.tocar(find.textContaining('LL-9001'), cuadros: 18);
    await e.tocar(find.text('Guardar cambio'), cuadros: 26);
  });

  escena('05-sin-senal', _tecnica, (e) async {
    GoRouter.of(e.t.element(find.byType(Scaffold).last)).go('/perfil');
    await e.preparar(24);
    await e.quieta();
    await e.tocar(find.byKey(const Key('sin-senal')), cuadros: 16);
    await vehiculo(e, 'TFA210');
    final km = find.text('Actualizar kilometraje');
    await e.mostrar(km);
    await e.quieta();
    await e.tocar(km, cuadros: 22);
    await e.escribir(find.byKey(const Key('km')), '845600');
    await e.tocar(find.widgetWithText(FilledButton, 'Guardar'), cuadros: 26);
    GoRouter.of(e.t.element(find.byType(Scaffold).last)).go('/perfil');
    await e.preparar(24);
    await e.quieta();
    await e.tocar(find.byKey(const Key('sin-senal')), cuadros: 34);
  });

  escena('06-conductor', _conductor, (e) async {
    await vehiculo(e, 'TFA210');
    await e.mostrar(find.text('Reportar novedad'));
    await e.quieta();
    await e.tocar(find.text('Reportar novedad'), cuadros: 24);
    await e.tocar(find.text('Luz del tablero'), cuadros: 16);
    await e.mostrar(find.text('Temperatura del motor'));
    await e.quieta();
    await e.tocar(find.text('Temperatura del motor'), cuadros: 16);
    await e.deslizar(-330, cuadros: 30, sobre: find.text('Baja presión de aire'));
  });

  escena('07-asignar', _jefa, (e) async {
    await e.tocar(find.text('Tareas'), cuadros: 14);
    await e.preparar(6);
    await e.quieta();
    await e.mostrar(find.text('Asignar técnico').first);
    await e.quieta();
    await e.tocar(find.text('Asignar técnico').first, cuadros: 22);
    await e.tocar(find.text('Nubia Téllez').last, cuadros: 26);
  });

  escena('08-repuestos', _admin, (e) async {
    await e.tocar(find.text('Repuestos'), cuadros: 14);
    await e.tocar(find.text('Instaladas'), cuadros: 14);
    await e.deslizar(-300, cuadros: 30);
    await e.deslizar(320, cuadros: 20);
    await e.mostrar(find.text('Cuánto duran'));
    await e.tocar(find.text('Cuánto duran'), cuadros: 24);
  });

  escena('09-resumen', _admin, (e) async {
    await e.tocar(find.text('Resumen'), cuadros: 14);
    await e.deslizar(-430, cuadros: 44);
    await e.preparar(4);
    await e.quieta();
  });

  escena('10-papeles', _admin, (e) async {
    await irA(e, '/papeles');
    await e.quieta();
    await e.deslizar(-160, cuadros: 24);
  });

  escena('11-compras', _admin, (e) async {
    await irA(e, '/compras');
    await e.quieta();
    await e.tocar(find.text('Aprobar').first, cuadros: 18);
    await e.tocar(find.text('Aprobar').last, cuadros: 28);
  });

  escena('12-bitacora', _admin, (e) async {
    await irA(e, '/bitacora');
    await e.quieta();
    await e.deslizar(-160, cuadros: 24);
  });

  escena('13-reporte', _jefa, (e) async {
    await irA(e, '/reporte/${await id(e, 'TFA210')}');
    await e.quieta();
    await e.tocar(find.text('Generar reporte'), cuadros: 28);
    await e.deslizar(-520, cuadros: 44);
  });

  for (final (i, p) in ['BSC530', 'CMC330', 'TFD536', 'TFB318', 'CMA110'].indexed) {
    escena('20-diagrama-$i', _jefa, (e) async {
      await vehiculo(e, p);
      await e.quieta();
    });
  }
  escena('21-ficha', _jefa, (e) async {
    await irA(e, '/vehiculo/${await id(e, 'TFB318')}/ficha');
    await e.quieta();
  });
  escena('22-oscuro', _jefa, (e) async => e.quieta(), ajustes_: const Ajustes(tema: Tema.oscuro));
  escena('23-oscuro-vehiculo', _jefa, (e) async {
    await vehiculo(e, 'TFA210');
    await e.quieta();
  }, ajustes_: const Ajustes(tema: Tema.oscuro));
  for (final i in [Idioma.en, Idioma.pt, Idioma.de, Idioma.fr]) {
    escena('24-idioma-${i.name}', _jefa, (e) async {
      await ProviderScope.containerOf(e.t.element(find.byType(AppTractotag))).read(idiomaProvider.notifier).elegir(i);
      await e.preparar(10);
      await e.quieta();
    });
  }
  escena('25-inventario', _admin, (e) async {
    await irA(e, '/inventario');
    await e.quieta();
  });
  escena('26-grupo', _admin, (e) async {
    await irA(e, '/usuarios/${personasDemo[0].$1.usuarioId}');
    await e.mostrar(find.text('Sus técnicos'));
    await e.quieta();
  });
  escena('27-gastos', _admin, (e) async {
    await irA(e, '/gastos');
    await e.quieta();
  });
  escena('28-catalogo', _admin, (e) async {
    await irA(e, '/catalogo');
    await e.quieta();
  });
  // Para la página de descarga.
  escena('29-mis-tareas', _tecnica, (e) async {
    GoRouter.of(e.t.element(find.byType(Scaffold).last)).go('/tareas');
    await e.preparar(24);
    await e.quieta();
  });
  escena('30-conductor', _conductor, (e) async => e.quieta());
}
