// La versión de demostración: sin servidor, con la flota del paquete y los efectos que normalmente hace la base.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tractotag/app/proveedores.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/domain/externos.dart';
import 'package:tractotag/core/domain/inventario.dart';
import 'package:tractotag/core/domain/vencimientos.dart';
import 'package:tractotag/core/sync/motor_sync.dart';
import 'package:tractotag/demo/demo.dart';
import 'package:tractotag/features/auth/sesion.dart';
import 'package:tractotag/features/flota/resumen.dart';
import 'package:tractotag/main.dart';

import 'apoyo.dart';

Future<Map<String, Object?>> _datos() async => datosDemo(File('assets/demo/datos.json.gz').readAsBytesSync(), DateTime.now());

Espacio _espacio({bool Function()? haySenal}) {
  final base = BaseLocal(NativeDatabase.memory());
  return Espacio(base, MotorSync(base, ApiDemo(base, _datos, haySenal: haySenal ?? () => true), dispositivoId: 'demo', subeFotos: false));
}

Future<List<VehiculoConEstado>> _flota(BaseLocal b) async =>
    resumirFlota(await b.flota().get(), await b.tareasAbiertas().get(), await b.ultimasInspecciones().get(), DateTime.now());

Future<String> _id(WidgetTester t, Espacio e, String placa) async =>
    (await t.runAsync(() async => (await e.base.flota().get()).firstWhere((v) => v.placa == placa).id))!;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  TestWidgetsFlutterBinding.ensureInitialized();

  group('sin servidor', () {
    late Espacio e;
    setUp(() async {
      e = _espacio();
      await e.motor.sincronizar();
      expect(e.motor.avance.value.problema, isNull);
    });
    tearDown(() => e.cerrar());

    CambioLocal trabajo(String id, Map<String, Object?> d) => CambioLocal('intervenciones', 'insert', id, {
      'realizado_en': DateTime.now().toUtc().toIso8601String(),
      'realizado_por': personasDemo[1].$1.usuarioId,
      ...d,
    });
    Future<void> guardar(List<CambioLocal> c, {List<FotoTomada> fotos = const [], (String, String)? de}) async {
      await e.base.guardar(c, titulo: 't', detalle: '', fotos: fotos, fotosDe: de);
      await e.motor.sincronizar();
      expect(await e.base.cola().get(), isEmpty);
    }

    test('inventario: lo que falta sale de bodega y vuelve al anularlo', () async {
      final r = renglones(await e.base.enBodega().get()).firstWhere((r) => r.conCodigo.isNotEmpty);
      final falta = r.conCodigo.first.id;
      final linea = LineaContada.de(r, ConteoData(linea: r.clave, contada: r.esperada - 1, motivo: 'Otro', faltan: jsonEncode([falta])));
      final id = nuevoId();
      await e.base.guardar(
        [
          CambioLocal('inventarios', 'insert', id, {
            'contado_en': DateTime.now().toUtc().toIso8601String(),
            'lineas': [linea.json],
          }),
        ],
        titulo: 't',
        detalle: '',
        soloAqui: [
          CambioLocal('piezas', 'update', falta, const {'estado': 'desechada'}),
        ],
      );
      await e.motor.sincronizar();
      Future<bool> esta() async => (await e.base.enBodega().get()).any((p) => p.id == falta);
      expect(await esta(), isFalse);
      await guardar([
        CambioLocal('inventarios', 'anular', id, {'motivo_anulacion': 'Mal contado'}),
      ]);
      expect(await esta(), isTrue);
      expect((await e.base.losInventarios().get()).single.motivoAnulacion, 'Mal contado');
    });

    test('la flota trae vencidas, próximas y al día, sin importar en qué fecha se abra', () async {
      for (final dias in [0, 400]) {
        final hoy = DateTime.now().add(Duration(days: dias));
        final base = BaseLocal(NativeDatabase.memory());
        await base.aplicarPagina(
          datosDemo(File('assets/demo/datos.json.gz').readAsBytesSync(), hoy),
          1,
          ultima: true,
          dispositivoId: 'demo',
        );
        final f = resumirFlota(await base.flota().get(), await base.tareasAbiertas().get(), await base.ultimasInspecciones().get(), hoy);
        expect(f, hasLength(21));
        expect({for (final v in f) v.estado}, {Estado.rojo, Estado.amarillo, Estado.verde}, reason: 'a los $dias días');
        await base.close();
      }
    });

    test('el grupo de un jefe: entran unos y salen otros', () async {
      final linea = EnLineaDemo(() async => e, haySenal: () => true, administra: true);
      final jefa = personasDemo[0].$1.usuarioId;
      final tecnicos = [for (final t in await e.base.tecnicos().get()) t.id];
      Future<Set<String>> grupo() async => {
        for (final u in await e.base.todosLosUsuarios().get())
          if (u.jefeId == jefa) u.id,
      };
      await linea.editarUsuario(jefa, {'tecnicos': tecnicos});
      expect(await grupo(), tecnicos.toSet());
      await linea.editarUsuario(jefa, {
        'tecnicos': [tecnicos.first],
      });
      expect(await grupo(), {tecnicos.first});
    });

    test('todas las personas existen y tienen con qué trabajar', () async {
      final usuarios = {for (final u in await e.base.select(e.base.usuarios).get()) u.id: u};
      // El mecánico externo no es de la empresa: no está entre sus usuarios, tiene un trabajo.
      for (final (s, _, _) in personasDemo.where((p) => p.$1.rol != 'externo')) {
        expect((usuarios[s.usuarioId]?.nombre, usuarios[s.usuarioId]?.rol), (s.nombre, s.rol));
      }
      expect(await EnLineaDemo(() async => e).miTrabajoExterno(), isA<TrabajoExterno>());
      final tareas = await e.base.tareasAbiertas().get();
      expect(tareas.where((t) => t.asignadaA == personasDemo[1].$1.usuarioId), isNotEmpty);
      expect((await e.base.flota().get()).where((v) => v.conductorId == personasDemo[2].$1.usuarioId), hasLength(1));
    });

    test('cerrar una tarea que se repite programa la siguiente; un rechazo no', () async {
      final antes = await e.base.tareasAbiertas().get();
      final t = antes.firstWhere((x) => x.intervaloKm != null && x.venceKm != null);
      final datos = {'vehiculo_id': t.vehiculoId, 'posicion_id': ?t.posicionId, 'tarea_id': t.id, 'tipo': 'tarea', 'km': 900000};
      await guardar([
        trabajo('r1', {...datos, 'resultado': 'rechazado', 'observaciones': 'x'}),
      ]);
      expect([for (final x in await e.base.tareasAbiertas().get()) x.id], contains(t.id));
      await guardar([
        trabajo('r2', {...datos, 'resultado': 'aprobado'}),
      ]);
      final despues = await e.base.tareasAbiertas().get();
      expect([for (final x in despues) x.id], isNot(contains(t.id)));
      final siguiente = despues.where((x) => !antes.any((a) => a.id == x.id)).single;
      expect((siguiente.venceKm, siguiente.posicionId, siguiente.tarea), (900000 + t.intervaloKm!, t.posicionId, t.tarea));
    });

    test('cambiar una llanta crea el requinteo y mueve los estados de las piezas', () async {
      final v = (await e.base.flota().get()).firstWhere((x) => x.placa == 'TFC427');
      final p = (await e.base.posicionesDe(v.id).get()).firstWhere((x) => x.codigo == 'T2-I-LLA-EXT');
      final sale = await e.base.piezaInstalada(p.id).getSingle();
      final entra = (await e.base.buscarPiezas('LL-90', 'en_bodega', false).get()).first;
      final ahora = DateTime.now().toUtc().toIso8601String();
      await guardar([
        CambioLocal('instalaciones', 'cerrar', sale.instalacion, {'hasta': ahora, 'km_hasta': v.km, 'motivo_retiro': 'Desgaste'}),
        CambioLocal('instalaciones', 'insert', 'i-nueva', {'pieza_id': entra.id, 'posicion_id': p.id, 'desde': ahora, 'km_desde': v.km}),
        trabajo('c1', {
          'vehiculo_id': v.id,
          'posicion_id': p.id,
          'tipo': 'cambio_pieza',
          'pieza_sale_id': sale.piezaId,
          'pieza_entra_id': entra.id,
          'km': v.km,
        }),
      ]);
      final requinteo = (await e.base.tareasAbiertas().get()).where((t) => t.posicionId == p.id && t.kmTrasDisparo != null);
      expect(requinteo.single.venceKm, v.km + 100);
      final estados = {for (final x in await e.base.select(e.base.piezas).get()) x.id: x.estado};
      expect((estados[sale.piezaId], estados[entra.id]), ('retirada', 'instalada'));
    });

    test('las fotos se quedan en el celular y se pueden ver', () async {
      final v = (await e.base.flota().get()).first;
      await guardar(
        [
          CambioLocal('novedades', 'insert', 'n1', {
            'vehiculo_id': v.id,
            'descripcion': 'Luces: x',
            'reportado_en': '2026-12-20T10:00:00Z',
            'reportado_por': 'u',
          }),
        ],
        fotos: [FotoTomada(jpegDePrueba, DateTime.now())],
        de: ('novedad_id', 'n1'),
      );
      expect((await e.base.fotosDe('n1').getSingle()).jpeg, jpegDePrueba);
    });

    test('registrar un vehículo crea sus posiciones y sus tareas; también usuarios y tareas del catálogo', () async {
      final linea = EnLineaDemo(() async => e);
      await linea.crearVehiculo({'id': 'nuevo', 'tipo': 'tractocamion', 'placa': 'NUE001', 'configuracion': '3S2', 'km_inicial': 1000});
      expect(await e.base.posicionesDe('nuevo').get(), hasLength(77));
      final suyas = (await e.base.tareasAbiertas().get()).where((t) => t.vehiculoId == 'nuevo').toList();
      expect(suyas, isNotEmpty);
      expect((await _flota(e.base)).firstWhere((x) => x.datos.id == 'nuevo').estado, Estado.verde);

      await linea.crearUsuario({'id': 'u-nuevo', 'nombre': 'Ana', 'rol': 'tecnico', 'clave': 'x', 'telefono': '300'});
      await linea.editarUsuario('u-nuevo', {'activo': false});
      final u = (await e.base.select(e.base.usuarios).get()).firstWhere((x) => x.id == 'u-nuevo');
      expect((u.nombre, u.activo, u.telefono), ('Ana', false, '300'));

      await guardar([
        const CambioLocal('plantillas_tarea', 'insert', 'pt', {
          'codigo': 'Q',
          'nombre': 'Engrase',
          'sistema': 'acople',
          'tipo_posicion': 'QUI',
          'intervalo_dias': 15,
        }),
      ]);
      final tractos = (await e.base.flota().get()).where((x) => x.tipo == 'tractocamion').length;
      expect((await e.base.tareasAbiertas().get()).where((t) => t.tarea == 'Engrase'), hasLength(tractos));
    });

    test('pasar a suspensión de aire cambia las posiciones, cancela lo abierto y retira las ballestas', () async {
      final v = (await e.base.flota().get()).firstWhere((x) => x.placa == 'TFD536');
      expect(v.suspension, 'ballesta');
      final antes = await e.base.posicionesDe(v.id).get();
      final bal = antes.firstWhere((p) => p.codigo == 'T2-I-BAL');
      final pieza = await e.base.piezaInstalada(bal.id).getSingle();
      await guardar([
        CambioLocal('vehiculos', 'update', v.id, const {'suspension': 'neumatica'}),
      ]);
      final codigos = {for (final p in await e.base.posicionesDe(v.id).get()) p.codigo};
      expect(codigos, hasLength(70));
      expect(codigos, contains('T2-I-BOL'));
      expect(codigos, isNot(contains('T2-I-BAL-GRA')));
      final tareas = (await e.base.tareasAbiertas().get()).where((t) => t.vehiculoId == v.id);
      expect(tareas.where((t) => t.posicionId == bal.id), isEmpty);
      expect(tareas.map((t) => t.tarea), contains('Inspección de bolsas de aire (fugas, roces, altura)'));
      expect((await e.base.select(e.base.piezas).get()).firstWhere((x) => x.id == pieza.piezaId).estado, 'retirada');
      // Y de vuelta: son las mismas posiciones, no otras repetidas.
      await guardar([
        CambioLocal('vehiculos', 'update', v.id, const {'suspension': 'ballesta'}),
      ]);
      expect({for (final p in await e.base.posicionesDe(v.id).get()) p.id}, {for (final p in antes) p.id});
    });

    test('un bus y un camión nuevos nacen con lo suyo', () async {
      final linea = EnLineaDemo(() async => e);
      await linea.crearVehiculo({
        'id': 'b',
        'tipo': 'bus',
        'placa': 'BUS001',
        'configuracion': 'B3',
        'suspension': 'neumatica',
        'km_inicial': 10,
      });
      await linea.crearVehiculo({
        'id': 'c',
        'tipo': 'camion',
        'placa': 'CAM001',
        'configuracion': 'C2S',
        'frenos': 'hidraulico',
        'km_inicial': 10,
      });
      Future<Set<String>> codigos(String id) async => {for (final p in await e.base.posicionesDe(id).get()) p.codigo};
      expect(await codigos('b'), containsAll(['T-PUE', 'T1-I-BOL', 'T-SAL-EQU', 'T-AIR']));
      expect(await codigos('c'), allOf(contains('T-HID'), contains('T2-I-LLA'), isNot(contains('T-AIR')), isNot(contains('T-QUI'))));
      final tareas = (await e.base.tareasAbiertas().get()).where((t) => t.vehiculoId == 'c').map((t) => t.tarea);
      expect(tareas, contains('Cambio de aceite de motor y filtro, camión o bus'));
      expect(tareas, isNot(contains('Cambio de aceite de motor y filtro')));
    });

    test('el mecánico externo manda su cotización y el jefe la ve en el mismo trabajo', () async {
      final linea = EnLineaDemo(() async => e);
      final antes = await linea.miTrabajoExterno();
      expect(antes.porDecidir, 1);
      final datos = {
        'id': 'cot-nueva',
        'mano_obra_cop': 100000,
        'repuestos_cop': 50000,
        'novedades': ['Se sale la quinta'],
      };
      await linea.cotizarExterno(datos, const []);
      final despues = await linea.cotizarExterno(datos, const []);
      expect([for (final c in despues.cotizaciones) (c.id, c.estado)], [('cot-nueva', 'enviada'), ('cotizacion-demo', 'reemplazada')]);
      expect(despues.porDecidir, 1, reason: 'mandarla dos veces no la duplica');
      final jefe = await linea.trabajoExterno(antes.id);
      expect(jefe.cotizaciones.first.total, 150000);
      expect((await linea.avisarTermine()).avisoTerminado, isNotNull);
    });

    test('la flota trae precios, marcas para comparar y suspensiones distintas', () async {
      expect({for (final v in await e.base.flota().get()) (v.suspension, v.combustible)}, hasLength(4));
      expect((await e.base.listaPrecios().get()).length, greaterThan(8), reason: 'la lista de precios (RF-50)');
      final gastos = await e.base.gastosDesde(DateTime.now().subtract(const Duration(days: 90)).toUtc().toIso8601String()).get();
      expect(gastos.length, inInclusiveRange(15, 80), reason: 'el informe de costos (RF-51)');
      final resumen = {for (final r in await e.base.resumenRepuestos().get()) r.lugar: r};
      expect(resumen['instalada']!.costo, greaterThan(100000000));
      expect(resumen['instalada']!.sinPrecio, greaterThan(0));
      final duracion = await e.base.duracionPorMarca().get();
      expect(duracion.where((d) => d.tipo == 'Llanta'), hasLength(3));
      expect(duracion.every((d) => d.km! > 40000 && d.costoMilKm! > 0), isTrue);
    });
  });

  test('el cobro de ejemplo suma lo que dicen sus renglones, con los precios vigentes', () {
    final c = cuentaDemo(DateTime(2027, 1, 15), motor: 14, remolques: 7);
    final este = c.cobros.first;
    // 14 x 60.000 + 7 x 15.000 + 12 de los 31 días de diciembre de un vehículo agregado.
    expect((este.mes, este.valor), (DateTime(2027), 840000 + 105000 + 23226));
    expect(c.cobros.last.mes, DateTime(2026, 12));
    for (final x in c.cobros) {
      expect(x.valor, x.lineas.fold(0, (s, l) => s + l.valor));
    }
    expect(c.pagos.map((p) => p.valor), c.cobros.map((x) => x.valor));
  });

  testWidgets('se elige persona y cada una ve lo suyo', (t) async {
    t.view
      ..devicePixelRatio = 2
      ..physicalSize = const Size(720, 1480);
    addTearDown(t.view.reset);
    for (final (familia, archivo) in [('Inter', 'Inter'), ('SpaceGrotesk', 'SpaceGrotesk')]) {
      await (FontLoader(familia)..addFont(rootBundle.load('assets/fonts/$archivo.ttf'))).load();
    }
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    late AlmacenSesion almacen;
    late Espacio e;
    var senal = () => true;
    await t.runAsync(() async {
      almacen = await AlmacenSesion.abrir(BovedaEnMemoria());
      e = _espacio(haySenal: () => senal());
      await e.motor.sincronizar();
    });
    Future<void> asentar() async {
      for (var i = 0; i < 14; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 8)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    final capturas = Platform.environment['CAPTURAS'];
    Future<void> captura(String nombre) async {
      expect(t.takeException(), isNull);
      if (capturas != null) await expectLater(find.byType(AppTractotag), matchesGoldenFile('$capturas/$nombre.png'));
    }

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoProvider.overrideWithValue(true),
          almacenSesionProvider.overrideWithValue(almacen),
          bovedaProvider.overrideWithValue(BovedaEnMemoria()),
          espacioProvider.overrideWith((ref) {
            senal = () => ref.read(senalDemoProvider);
            return e;
          }),
        ],
        child: const AppTractotag(),
      ),
    );
    await asentar();
    expect(find.text('Jefa de taller'), findsOneWidget);
    await captura('demo-elegir');
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await t.tap(find.text('Jefa de taller'));
    await asentar();
    expect(find.text('Demostración, datos ficticios'), findsOneWidget);
    expect(find.text('Todos 21'), findsOneWidget);
    await captura('demo-flota');
    await t.tap(find.text('TFA 210'));
    await asentar();
    expect(find.text('Actualizar kilometraje'), findsOneWidget);
    await captura('demo-vehiculo');
    await t.tap(find.byTooltip('Volver'));
    await asentar();
    await t.tap(find.text('Tareas'));
    await asentar();
    expect(find.text('Asignar técnico'), findsWidgets);
    await captura('demo-tareas');
    await t.tap(find.text('Perfil'));
    await asentar();
    expect(find.text('Por enviar'), findsNothing);
    expect(find.text('Plan y pagos'), findsNothing); // solo la administradora
    await captura('demo-perfil');

    // Sin señal: lo registrado espera en el celular y sale al volver.
    await t.tap(find.byKey(const Key('sin-senal')));
    await asentar();
    expect(find.text('Por enviar'), findsOneWidget);
    await t.runAsync(() async {
      final v = (await e.base.flota().get()).first;
      await e.base.guardar(
        [lecturaKm(v.id, v.km + 200, DateTime.now().toUtc().toIso8601String(), personasDemo[0].$1.usuarioId)],
        titulo: 'Kilometraje',
        detalle: v.placa,
      );
      unawaited(e.motor.sincronizar());
    });
    await asentar();
    expect(find.text('1 por enviar'), findsOneWidget);
    await captura('demo-sin-senal');
    await t.tap(find.byKey(const Key('sin-senal')));
    await asentar();
    expect(await t.runAsync(() => e.base.cola().get()), isEmpty);

    // El reporte se ve en pantalla.
    await t.tap(find.text('Flota'));
    await asentar();
    await t.tap(find.text('TFA 210'));
    await asentar();
    unawaited(GoRouter.of(t.element(find.text('Actualizar kilometraje'))).push('/reporte/${await _id(t, e, 'TFA210')}'));
    await asentar();
    await t.tap(find.text('Generar reporte'));
    await asentar();
    expect(find.text('Historial de mantenimiento TFA 210'), findsOneWidget);
    expect(find.textContaining('Trabajos ('), findsOneWidget);
    await captura('demo-reporte');

    // La administradora ve un cobro de ejemplo y qué se borraría, sin borrar nada.
    await t.runAsync(() => almacen.guardar(personasDemo[3].$1));
    await asentar();
    final ruta = GoRouter.of(t.element(find.byType(Scaffold).last));
    ruta.go('/perfil');
    await asentar();
    await captura('demo-perfil-administradora');
    unawaited(ruta.push('/plan'));
    await asentar();
    expect(find.text('Está al día.'), findsOneWidget);
    expect(find.text('Pagos recibidos'), findsOneWidget);
    await captura('demo-plan');
    ruta.pop();
    unawaited(ruta.push('/borrar-cuenta'));
    await asentar();
    expect(find.textContaining('Vehículos: 21'), findsOneWidget);
    await captura('demo-borrar');
    ruta.pop();
    await asentar();

    // El mecánico externo ve solo su trabajo.
    await t.runAsync(() => almacen.guardar(personasDemo.last.$1));
    await asentar();
    expect(find.text('Su trabajo'), findsOneWidget);
    expect(find.text('Revisar la caja: se salen los cambios'), findsOneWidget);
    expect(find.text('Flota'), findsNothing);
    await captura('demo-mecanico-externo');

    // Crear una cuenta revisa los datos y no guarda nada.
    await t.runAsync(almacen.borrar);
    await asentar();
    expect(find.text('Mecánico externo'), findsOneWidget, reason: 'al salir vuelve a elegir persona');
    await t.scrollUntilVisible(find.text('Ver cómo se crea una cuenta'), 100, scrollable: find.byType(Scrollable).first);
    await asentar();
    await t.tap(find.text('Ver cómo se crea una cuenta'));
    await asentar();
    expect(find.text('Una empresa'), findsOneWidget);
    await captura('demo-registro');
    ruta.pop();
    await asentar();

    // Y recuperar la contraseña se recorre completa, sin guardar nada.
    await t.ensureVisible(find.text('Ver cómo se recupera la contraseña'));
    await asentar();
    await t.tap(find.text('Ver cómo se recupera la contraseña'));
    await asentar();
    await t.enterText(find.byKey(const Key('correo')), 'ana@ejemplo.co');
    await t.tap(find.text('Enviarme el código'));
    await asentar();
    expect(find.textContaining('escriba 123456'), findsOneWidget);
    await captura('demo-recuperar');
    await t.enterText(find.byKey(const Key('codigo')), '123456');
    await t.enterText(find.byKey(const Key('nueva')), 'clave-nueva-1');
    await t.tap(find.text('Cambiar contraseña'));
    await asentar();
    expect(find.textContaining('no guardó nada'), findsOneWidget);

    await t.runAsync(() => almacen.guardar(personasDemo[1].$1));
    await asentar();
    await t.tap(find.text('Tareas').last);
    await asentar();
    expect(find.text('Mías 0'), findsNothing);
    await captura('demo-tecnica');

    await t.runAsync(() => almacen.guardar(personasDemo[2].$1));
    await asentar();
    await t.tap(find.text('Flota'));
    await asentar();
    expect(find.text('TFA 210'), findsOneWidget);
    expect(find.text('R 91001'), findsOneWidget);
    expect(find.text('TFD 536'), findsNothing);
    await captura('demo-conductor');

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(e.cerrar);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
