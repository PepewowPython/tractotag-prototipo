// Simulacro (CAM-26): entra a la demostración con una persona y toca todos los botones que encuentre.
//   PERSONA=0 flutter test tool/recorrido.dart     (0 jefa, 1 técnica, 2 conductor, 3 administradora, 4 sin elegir)
// Descubre las pantallas tocando. El informe queda en la carpeta de INFORME, o en la salida.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tractotag/app/proveedores.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/sync/motor_sync.dart';
import 'package:tractotag/demo/demo.dart';
import 'package:tractotag/features/auth/sesion.dart';
import 'package:tractotag/main.dart';

import '../test/apoyo.dart';

typedef Boton = ({String llave, String nombre, Offset centro, int id, bool tapado});

// De cada pantalla con un id distinto (un vehículo, una pieza) se recorren estas.
const _porPantalla = 2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final persona = int.parse(Platform.environment['PERSONA'] ?? '3');

  testWidgets('recorrido de la persona $persona', (t) async {
    // Muy alta: así todo lo de una lista está a la vista y se puede tocar.
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 7000);
    addTearDown(t.view.reset);
    final semantica = t.ensureSemantics();
    final informe = <String>[], fallas = <String>{}, sinEfecto = <String>{}, abiertos = <String>[];
    var toques = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/url_launcher'), (_) async => true);

    final datos = File('assets/demo/datos.json.gz').readAsBytesSync();
    late AlmacenSesion almacen;
    late Espacio e;
    var senal = () => true;
    Espacio nuevo() {
      final base = BaseLocal(NativeDatabase.memory());
      return Espacio(
        base,
        MotorSync(base, ApiDemo(base, () async => datosDemo(datos, DateTime.now()), haySenal: () => senal()), dispositivoId: 'demo', subeFotos: false),
      );
    }

    final errores = <String>[];
    final anterior = FlutterError.onError;
    FlutterError.onError = (d) => errores.add('${d.exceptionAsString().split('\n').first} ${d.context ?? ''}');
    addTearDown(() => FlutterError.onError = anterior);

    Future<void> asentar([int veces = 5]) async {
      for (var i = 0; i < veces || (i < 25 && t.binding.hasScheduledFrame); i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 4)));
        await t.pump(const Duration(milliseconds: 80));
      }
    }

    // Una app recién instalada por pantalla: lo que borre un toque no afecta a las demás.
    Future<void> encender() async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      senal = () => true;
      await t.runAsync(() async {
        almacen = await AlmacenSesion.abrir(BovedaEnMemoria());
        if (persona < 4) await almacen.guardar(personasDemo[persona].$1);
        e = nuevo();
        await e.motor.sincronizar();
      });
      final mia = e;
      await t.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            demoProvider.overrideWithValue(true),
            almacenSesionProvider.overrideWithValue(almacen),
            bovedaProvider.overrideWithValue(BovedaEnMemoria()),
            camaraProvider.overrideWithValue(CamaraFalsa()),
            espacioProvider.overrideWith((ref) {
              senal = () => ref.read(senalDemoProvider);
              return mia;
            }),
          ],
          child: const AppTractotag(),
        ),
      );
      await asentar();
    }

    GoRouter ruta() => GoRouter.of(t.element(find.byType(Scaffold, skipOffstage: false).last));
    String donde() {
      final m = ruta().routerDelegate.currentConfiguration.last;
      return m is ImperativeRouteMatch ? m.matches.uri.toString() : ruta().routerDelegate.currentConfiguration.uri.toString();
    }

    List<Boton> botones() {
      final nodos = <(SemanticsNode, Rect)>[];
      void bajar(SemanticsNode n, Matrix4 m) {
        final aqui = n.transform == null ? m : m.multiplied(n.transform!);
        final d = n.getSemanticsData();
        if (!n.isInvisible &&
            d.hasAction(SemanticsAction.tap) &&
            !d.flagsCollection.isTextField &&
            !d.flagsCollection.isHidden) {
          nodos.add((n, MatrixUtils.transformRect(aqui, n.rect)));
        }
        // Una casilla y su texto son un solo botón para el lector de pantalla.
        if (n.mergeAllDescendantsIntoThisNode) return;
        n.visitChildren((h) {
          bajar(h, aqui);
          return true;
        });
      }

      bajar(t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!, Matrix4.identity());
      final veces = <String, int>{};
      return [
        for (final (n, r) in nodos)
          () {
            final d = n.getSemanticsData();
            final nombre = [d.label, d.tooltip, d.value].where((x) => x.isNotEmpty).join(' / ').replaceAll('\n', ' | ');
            final v = veces[nombre] = (veces[nombre] ?? 0) + 1;
            return (
              llave: '$nombre#$v',
              nombre: nombre.isEmpty ? '(SIN NOMBRE)' : nombre,
              centro: r.center,
              id: n.id,
              tapado: nodos.any((o) => o.$1 != n && o.$2.contains(r.center) && o.$2.width * o.$2.height < r.width * r.height),
            );
          }(),
      ];
    }

    int ventanas() => find.byType(ModalBarrier, skipOffstage: false).evaluate().length;
    String foto() {
      final s = StringBuffer(donde());
      void bajar(SemanticsNode n) {
        final d = n.getSemanticsData();
        s.write('${d.label}|${d.value}|${d.flagsCollection.toStrings()}|${d.hint};');
        n.visitChildren((h) {
          bajar(h);
          return true;
        });
      }

      bajar(t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
      return s.toString();
    }

    void revisar(String que) {
      for (Object? x = t.takeException(); x != null; x = t.takeException()) {
        errores.add('$x'.split('\n').first);
      }
      for (final x in errores) {
        fallas.add('$que => $x');
      }
      errores.clear();
      if (find.byType(ErrorWidget).evaluate().isNotEmpty) fallas.add('$que => pantalla de error');
      for (final w in t.widgetList<Text>(find.byType(Text))) {
        final s = w.data ?? w.textSpan?.toPlainText() ?? '';
        if (RegExp(r'\bnull\b|\bNaN\b|Infinity|Instance of|Exception|\{\d\}').hasMatch(s)) fallas.add('$que => texto raro: $s');
      }
    }

    Future<void> tocar(Boton b) async {
      toques++;
      // Lo que falle dentro del toque se anota y el recorrido sigue.
      runZonedGuarded(() {
        if (b.tapado) {
          t.binding.renderViews.first.owner!.semanticsOwner!.performAction(b.id, SemanticsAction.tap);
        } else {
          unawaited(t.tapAt(b.centro));
        }
      }, (x, _) => errores.add('$x'.split('\n').first));
      await asentar();
    }

    Future<bool> abrir(String lugar) async {
      if (persona == 4) {
        if (lugar != '/login') {
          ruta().go('/login');
          await asentar(2);
          unawaited(ruta().push(lugar));
        } else {
          ruta().go('/login');
        }
      } else if (const {'/flota', '/tareas', '/piezas', '/perfil', '/resumen'}.contains(lugar)) {
        ruta().go(lugar);
      } else {
        ruta().go('/flota');
        await asentar(2);
        unawaited(ruta().push(lugar));
      }
      await asentar();
      return donde() == lugar;
    }

    final vistas = <String, int>{}, cola = <String>[];
    void encolar(String lugar) {
      final tipo = lugar
          .replaceAll(RegExp(r'[0-9a-f]{8}-[0-9a-f-]{27}'), ':id')
          .replaceAll(RegExp(r'\?.*'), lugar.contains('?') ? '?' : '');
      if (abiertos.contains(lugar) || cola.contains(lugar)) return;
      if ((vistas[tipo] ?? 0) >= (tipo == '/vehiculo/:id' ? 5 : _porPantalla)) return;
      vistas[tipo] = (vistas[tipo] ?? 0) + 1;
      cola.add(lugar);
    }

    const valores = {
      'placa': 'ZZZ999', 'correo': 'ana@ejemplo.co', 'codigo': '123456', 'clave': 'clave-larga-1', 'nueva': 'clave-larga-1',
      'telefono': '3001234567', 'nit': '900123456', 'km-inicial': '1000', 'anio': '2020', 'km': '999000',
    };
    Future<void> llenar(String numero) async {
      for (final x in find.byType(EditableText).evaluate().toList()) {
        if (!x.mounted) continue;
        final w = x.widget as EditableText;
        if (w.readOnly) continue;
        String? llave;
        x.visitAncestorElements((a) {
          if (a.widget.key case final ValueKey<String> k when llave == null) llave = k.value;
          return llave == null && a.widget is! Scaffold;
        });
        final esNumero = w.keyboardType.index == TextInputType.number.index;
        await t.enterText(find.byWidget(w), valores[llave] ??
              (esNumero
                  ? numero
                  : w.keyboardType == TextInputType.emailAddress
                  ? 'prueba@ejemplo.co'
                  : w.keyboardType == TextInputType.phone
                  ? '3001234567'
                  : 'Prueba'));
      }
      await asentar(3);
    }

    /// Toca todo lo de una pantalla. [camino] son los toques que abrieron la ventana que se está recorriendo.
    Future<void> recorrer(String lugar, List<String> camino) async {
      final hechos = <String>{};
      while (true) {
        if (!await abrir(lugar)) {
          if (camino.isEmpty && hechos.isEmpty) fallas.add('$lugar => al abrirla llevó a ${donde()}');
          return;
        }
        var ok = true;
        for (final p in camino) {
          final b = botones().where((b) => b.llave == p).firstOrNull;
          if (b == null) {
            ok = false;
            break;
          }
          await tocar(b);
        }
        if (!ok) return;
        final b = botones().where((b) => !hechos.contains(b.llave)).firstOrNull;
        if (b == null) return;
        hechos.add(b.llave);
        // Usa las notificaciones del celular: se prueba en el Android simulado.
        if (b.nombre.startsWith('Ver un aviso de ejemplo')) continue;
        final que = [lugar, ...camino, b.nombre].join(' > ');
        if (b.nombre == '(SIN NOMBRE)') fallas.add('$que => botón sin nombre para el lector de pantalla');
        final antes = foto(), v = ventanas();
        await tocar(b);
        revisar(que);
        final ahora = donde(), igual = foto() == antes;
        informe.add('$que -> ${igual ? 'SIN EFECTO' : ahora == lugar ? (ventanas() > v ? 'ventana' : 'cambia') : ahora}');
        if (igual) sinEfecto.add(que);
        if (almacen.actual == null && persona < 4) {
          await t.runAsync(() => almacen.guardar(personasDemo[persona].$1));
          await asentar();
          continue;
        }
        if (persona == 4 && almacen.actual != null) {
          await t.runAsync(almacen.borrar);
          await asentar();
          continue;
        }
        if (ahora != lugar) {
          encolar(ahora);
        } else if (ventanas() > v && camino.length < 2 && camino.lastOrNull != b.llave && !RegExp('^(Cerrar|Volver|Atrás)').hasMatch(b.nombre)) {
          await recorrer(lugar, [...camino, b.llave]);
        }
        // Cierra ventanas que hayan quedado.
        for (var i = 0; i < 4 && find.byType(PopupMenuItem).evaluate().length + find.byType(Dialog).evaluate().length + find.byType(BottomSheet).evaluate().length > 0; i++) {
          // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
          await t.binding.handlePopRoute();
          await asentar(3);
        }
      }
    }

    /// Llena los campos y toca lo que guarda, con un número pequeño y uno grande.
    Future<void> guardarTodo(String lugar) async {
      for (final numero in ['5', '900000']) {
        await encender();
        if (!await abrir(lugar) || find.byType(EditableText).evaluate().isEmpty) return;
        final llaves = [
          for (final b in botones())
            if (RegExp('^(Guardar|Registrar|Agregar|Crear|Enviar|Generar|Cambiar|Pedir|Anotar|Continuar|Terminar|Reportar)').hasMatch(b.nombre)) b.llave,
        ];
        for (final k in llaves) {
          if (!await abrir(lugar)) break;
          await llenar(numero);
          revisar('$lugar > escribir $numero');
          final b = botones().where((b) => b.llave == k).firstOrNull;
          if (b == null) continue;
          Set<String> textos() => {for (final w in t.widgetList<Text>(find.byType(Text))) w.data ?? w.textSpan?.toPlainText() ?? ''};
          final antes = foto(), decia = textos();
          await tocar(b);
          final que = '$lugar > [llena con $numero] ${b.nombre}';
          revisar(que);
          informe.add('$que -> ${foto() == antes ? 'SIN EFECTO' : donde()} ${donde() == lugar ? 'dice: ${textos().difference(decia).join(' / ')}' : ''}');
          // Pidió elegir algo: va eligiendo opciones y vuelve a guardar hasta que lo reciba.
          final probadas = <String>{};
          while (donde() == lugar && probadas.length < 25) {
            final o = botones()
                .where((b) => !probadas.contains(b.llave) && b.llave != k && !RegExp('^(Atrás|Volver|Cancelar|Leer|Agregar uno|Quitar uno)').hasMatch(b.nombre))
                .firstOrNull;
            if (o == null) break;
            probadas.add(o.llave);
            final v = ventanas();
            await tocar(o);
            if (ventanas() > v) {
              // Los días y las opciones de la ventana; al final, lo que la confirma.
              for (final n in [RegExp(r'^\d'), RegExp('^(Aceptar|Listo|Guardar)')]) {
                final x = botones().where((b) => n.hasMatch(b.nombre)).lastOrNull;
                if (x != null && ventanas() > v) await tocar(x);
              }
              for (var i = 0; i < 3 && ventanas() > v; i++) {
                final x = botones().where((b) => !RegExp('^(Descartar|Cancelar|Lámina|Cerrar)').hasMatch(b.nombre)).firstOrNull;
                if (x == null) break;
                await tocar(x);
              }
            }
            if (donde() != lugar) break;
            await llenar(numero);
            final g = botones().where((b) => b.llave == k).firstOrNull;
            if (g != null) await tocar(g);
            revisar('$que, con ${o.nombre}');
          }
          if (probadas.isNotEmpty) informe.add('$que, tras elegir ${probadas.length} -> ${donde()} ${donde() == lugar ? 'dice: ${textos().difference(decia).join(' / ')}' : 'GUARDÓ'}');
        }
      }
    }

    await encender();
    if (persona == 4) {
      encolar('/login');
    } else {
      // PANTALLAS=/gasto-nuevo,/papel-nuevo repasa solo esas.
      final solo = Platform.environment['PANTALLAS'];
      (solo?.split(',') ?? ['/flota', '/perfil']).forEach(encolar);
      final flota = (await t.runAsync(() => e.base.flota().get()))!;
      // Uno de cada clase, si esta persona lo ve.
      if (persona != 2 && solo == null) {
        for (final c in {for (final v in flota) v.tipo: v.id}.values) {
          encolar('/vehiculo/$c');
        }
      }
    }
    final reloj = Stopwatch()..start();
    while (cola.isNotEmpty) {
      final lugar = cola.removeAt(0);
      abiertos.add(lugar);
      await encender();
      if (Platform.environment['PANTALLAS'] == null) await recorrer(lugar, const []);
      await guardarTodo(lugar);
      stdout.writeln('persona $persona ${reloj.elapsed.inSeconds} s, $toques toques, ${abiertos.length} pantallas, faltan ${cola.length}, ${fallas.length} fallas: $lugar');
    }
    final texto = [
      'PERSONA $persona: $toques toques, ${abiertos.length} pantallas, ${fallas.length} fallas, ${sinEfecto.length} sin efecto',
      '== FALLAS', ...fallas, '== SIN EFECTO', ...sinEfecto, '== TODO', ...informe,
    ].join('\n');
    final carpeta = Platform.environment['INFORME'];
    carpeta == null ? stdout.writeln(texto) : File('$carpeta/recorrido-$persona.txt').writeAsStringSync(texto);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    semantica.dispose();
    FlutterError.onError = anterior;
    expect(fallas, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 40)));
}
