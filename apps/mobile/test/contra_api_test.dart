// La app sin pantallas contra la API real: sesión, carga inicial, envío y permisos.
// Uso: make app-api (necesita make db y make api). Sin API_URL se omite.
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/domain/inventario.dart';
import 'package:tractotag/core/domain/vencimientos.dart';
import 'package:tractotag/core/network/cliente_api.dart';
import 'package:tractotag/core/sync/motor_sync.dart';
import 'package:tractotag/features/admin/usuarios.dart';
import 'package:tractotag/features/auth/sesion.dart';
import 'package:tractotag/features/registros/pantalla_cambio.dart';

import 'apoyo.dart';

final _url = Platform.environment['API_URL'];
final _clave = Platform.environment['CLAVE_DEV'] ?? 'tractotag-dev';

/// Un celular completo, con su propia bóveda, sesión y base.
class Celular {
  Celular._(this.sesion, this.url) : api = ClienteApi(url, sesion);
  static Future<Celular> nuevo([String? url]) async => Celular._(await AlmacenSesion.abrir(BovedaEnMemoria()), url ?? _url!);

  final String url;
  final AlmacenSesion sesion;
  final ClienteApi api;
  final base = BaseLocal(NativeDatabase.memory());
  MotorSync? _motor;
  MotorSync get motor =>
      _motor ??= MotorSync(base, api, dispositivoId: sesion.actual!.dispositivoId, primeraEspera: const Duration(hours: 1));

  Future<void> entrar(String usuario) => api.ingresar(usuario, _clave);
  Future<void> sincronizar() async {
    await motor.sincronizar();
    expect(motor.avance.value.problema, isNull);
  }

  Future<String> guardarKm(String vehiculo, int km) async {
    final id = nuevoId();
    await base.guardar(
      [
        CambioLocal('lecturas_km', 'insert', id, {'vehiculo_id': vehiculo, 'km': km, 'leido_en': DateTime.now().toUtc().toIso8601String()}),
      ],
      titulo: 'km',
      detalle: '',
    );
    return id;
  }

  Future<void> cerrar() async {
    await _motor?.detener();
    await base.close();
  }
}

Sesion _conToken(Sesion s, String acceso, [String? refresh]) => Sesion(
  usuarioId: s.usuarioId,
  nombre: s.nombre,
  rol: s.rol,
  contacto: s.contacto,
  dispositivoId: s.dispositivoId,
  tokenAcceso: acceso,
  refreshToken: refresh ?? s.refreshToken,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true; // cada celular de prueba tiene su propia base
  Future<Celular> celular([String? usuario]) async {
    final c = await Celular.nuevo();
    addTearDown(c.cerrar);
    if (usuario != null) await c.entrar(usuario);
    return c;
  }

  group('contra la API', skip: _url == null ? 'falta API_URL' : false, () {
    test('una clave equivocada da un mensaje y no abre sesión', () async {
      final c = await celular();
      await expectLater(
        c.api.ingresar('jefe@demo.tractotag.test', 'no-es'),
        throwsA(isA<ErrorApi>().having((e) => e.estado, 'estado', 401).having((e) => e.detalle, 'detalle', isNotEmpty)),
      );
      expect(c.sesion.actual, isNull);
    });

    test('la carga inicial pinta las posiciones igual que el servidor (RN-06)', () async {
      final c = await celular('jefe@demo.tractotag.test');
      await c.sincronizar();
      final flota = await c.base.flota().get();
      final tareas = await c.base.tareasAbiertas().get();
      final inspecciones = await c.base.ultimasInspecciones().get();
      final http = Dio(BaseOptions(baseUrl: '$_url/v1', headers: {'authorization': 'Bearer ${c.sesion.actual!.tokenAcceso}'}));
      final hoy = DateTime.now().toUtc();
      final vistos = <String>{};
      for (final v in flota) {
        final ficha = (await http.get<Map<String, dynamic>>('/vehiculos/${v.id}')).data!;
        expect(v.km, ficha['km_actual'], reason: v.placa);
        for (final p in ficha['posiciones'] as List) {
          final id = (p as Map)['id'];
          final local = peor([
            for (final t in tareas)
              if (t.posicionId == id)
                Vencimiento(
                  venceKm: t.venceKm,
                  venceFecha: DateTime.tryParse(t.venceFecha ?? ''),
                  venceHoras: t.venceHoras,
                  intervaloKm: t.intervaloKm,
                  kmTrasDisparo: t.kmTrasDisparo,
                  intervaloDias: t.intervaloDias,
                  intervaloHoras: t.intervaloHoras,
                  avisoPct: t.avisoPct,
                ).estado(v.km, hoy, horas: v.horas),
            for (final i in inspecciones)
              if (i.posicionId == id) i.resultado == 'rechazado' ? Estado.rojo : Estado.amarillo,
          ]);
          expect(local.name, p['estado'], reason: '${v.placa} ${p['codigo']}');
          vistos.add(local.name);
        }
      }
      expect(vistos, {'verde', 'amarillo', 'rojo'});
    });

    test('lo guardado sin señal llega a otro celular cuando vuelve', () async {
      final uno = await celular('tecnico@demo.tractotag.test');
      final otro = await celular('jefe@demo.tractotag.test');
      await uno.sincronizar();
      await otro.sincronizar();
      final v = (await uno.base.flota().get()).firstWhere((x) => x.tipo == 'tractocamion');

      final caido = Celular._(uno.sesion, 'http://127.0.0.1:9');
      final motorCaido = MotorSync(
        uno.base,
        caido.api,
        dispositivoId: uno.sesion.actual!.dispositivoId,
        primeraEspera: const Duration(hours: 1),
      );
      final id = await uno.guardarKm(v.id, v.km + 1);
      await motorCaido.sincronizar();
      expect(motorCaido.avance.value.problema, Problema.sinConexion);
      await motorCaido.detener();
      await caido.base.close();
      expect(await uno.base.porEnviar().get(), hasLength(1));

      await uno.sincronizar();
      expect(await uno.base.cola().get(), isEmpty);
      await otro.sincronizar();
      expect([for (final l in await otro.base.select(otro.base.lecturasKm).get()) l.id], contains(id));
      expect((await otro.base.flota().get()).firstWhere((x) => x.id == v.id).km, v.km + 1);
    });

    test('con el token vencido renueva una sola vez y sigue', () async {
      final c = await celular('jefe@demo.tractotag.test');
      final antes = c.sesion.actual!;
      await c.sesion.guardar(_conToken(antes, 'vencido'));
      await Future.wait([c.api.pull(0), c.api.pull(0), c.api.pull(0)]);
      expect(c.sesion.actual!.refreshToken, isNot(antes.refreshToken));
      expect(c.sesion.actual!.vencida, isFalse);
    });

    test('si la sesión se cierra, conserva la cola y la envía al volver a entrar', () async {
      final c = await celular('jefe@demo.tractotag.test');
      await c.sincronizar();
      final v = (await c.base.flota().get()).first;
      await c.guardarKm(v.id, v.km);
      await c.sesion.guardar(_conToken(c.sesion.actual!, 'vencido', 'tampoco'));
      await c.motor.sincronizar();
      expect(c.motor.avance.value.problema, Problema.sesionVencida);
      expect(c.sesion.actual!.vencida, isTrue);
      expect(await c.base.porEnviar().get(), hasLength(1));
      final dispositivo = c.sesion.actual!.dispositivoId;
      await c.entrar('jefe@demo.tractotag.test');
      expect(c.sesion.actual!.dispositivoId, dispositivo);
      await c.sincronizar();
      expect(await c.base.cola().get(), isEmpty);
    });

    test('un rechazo de permisos queda a la vista con su motivo', () async {
      final c = await celular('tecnico@demo.tractotag.test');
      await c.sincronizar();
      final tipo = (await c.base.select(c.base.tiposPieza).get()).first;
      await c.base.guardar(
        [
          CambioLocal('piezas', 'insert', nuevoId(), {'tipo_pieza_id': tipo.id}),
        ],
        titulo: 'Pieza',
        detalle: '',
      );
      await c.sincronizar();
      expect((await c.base.cola().getSingle()).motivo, isNotEmpty);
    });

    test('la novedad del conductor llega con su foto y el jefe la puede ver', () async {
      final c = await celular('3000000001');
      await c.sincronizar();
      final v = (await c.base.flota().get()).firstWhere((x) => x.tipo == 'tractocamion');
      final id = nuevoId();
      await c.base.guardar(
        [
          CambioLocal('novedades', 'insert', id, {
            'vehiculo_id': v.id,
            'descripcion': 'Frenos: prueba',
            'reportado_en': DateTime.now().toUtc().toIso8601String(),
            'reportado_por': c.sesion.actual!.usuarioId,
            'segundos_registro': 45,
          }),
        ],
        titulo: 'Novedad',
        detalle: '',
        fotos: [FotoTomada(jpegDePrueba, DateTime.now())],
        fotosDe: ('novedad_id', id),
      );
      await c.sincronizar();
      expect(await c.base.cola().get(), isEmpty);
      expect(await c.base.fotosPorSubir().get(), isEmpty);

      final jefe = await celular('jefe@demo.tractotag.test');
      await jefe.sincronizar();
      expect([for (final n in await jefe.base.novedadesDe(v.id).get()) n.id], contains(id));
      expect((await (jefe.base.select(jefe.base.novedades)..where((n) => n.id.equals(id))).getSingle()).segundosRegistro, 45);
      final f = await jefe.base.fotosDe(id).getSingle();
      expect((f.subida, f.jpeg), (true, null));
      final r = await Dio().get<List<int>>(await jefe.api.urlFoto(f.id), options: Options(responseType: ResponseType.bytes));
      expect(r.data, jpegDePrueba);
      await expectLater(jefe.api.subirFoto(f.id, jpegDePrueba), throwsA(isA<ErrorApi>().having((e) => e.estado, 'estado', 409)));
    });

    test('el técnico cambia una llanta por una nueva y el servidor programa el requinteo', () async {
      final c = await celular('tecnico@demo.tractotag.test');
      await c.sincronizar();
      final v = (await c.base.flota().get()).firstWhere((x) => x.tipo == 'tractocamion');
      final p = (await c.base.posicionesDe(v.id).get()).firstWhere((x) => x.tipo == 'LLA' && x.eje == 3);
      final tipo = (await c.base.tiposPara('LLA').get()).firstWhere((x) => x.codigo == 'LLA');
      final ahora = DateTime.now().toUtc().toIso8601String();
      Future<String> cambiar(PiezaInstaladaResult? sale) async {
        final pieza = nuevoId();
        await c.base.guardar(
          [
            CambioLocal('piezas', 'insert', pieza, {'tipo_pieza_id': tipo.id, 'codigo': codigoInterno()}),
            if (sale != null)
              CambioLocal('instalaciones', 'cerrar', sale.instalacion, {'hasta': ahora, 'km_hasta': v.km, 'motivo_retiro': 'Desgaste'}),
            CambioLocal('instalaciones', 'insert', nuevoId(), {'pieza_id': pieza, 'posicion_id': p.id, 'desde': ahora, 'km_desde': v.km}),
            CambioLocal('intervenciones', 'insert', nuevoId(), {
              'vehiculo_id': v.id,
              'posicion_id': p.id,
              'tipo': 'cambio_pieza',
              'pieza_sale_id': ?sale?.piezaId,
              'pieza_entra_id': pieza,
              'km': v.km,
              'realizado_en': ahora,
              'realizado_por': c.sesion.actual!.usuarioId,
            }),
          ],
          titulo: 'Cambio',
          detalle: '',
        );
        await c.sincronizar();
        expect([for (final x in await c.base.cola().get()) x.motivo], isEmpty);
        return pieza;
      }

      final una = await cambiar(await c.base.piezaInstalada(p.id).getSingleOrNull());
      final otra = await cambiar(await c.base.piezaInstalada(p.id).getSingle());
      final estados = {for (final x in await c.base.select(c.base.piezas).get()) x.id: x.estado};
      expect((estados[una], estados[otra]), ('retirada', 'instalada'));
      final requinteo = (await c.base.tareasAbiertas().get()).where((t) => t.posicionId == p.id && t.kmTrasDisparo != null);
      expect(requinteo.map((t) => t.venceKm), contains(v.km + requinteo.first.kmTrasDisparo!));
    });

    test('el jefe asigna sin señal y la tarea le llega al técnico; si ya la cerró, no se reabre', () async {
      final jefe = await celular('jefe@demo.tractotag.test');
      final tecnico = await celular('tecnico@demo.tractotag.test');
      await jefe.sincronizar();
      final tarea = (await jefe.base.tareasAbiertas().get()).firstWhere((t) => t.asignadaA == null);
      Future<void> asignar(String? a) async {
        await jefe.base.guardar(
          [
            CambioLocal(
              'tareas_programadas',
              'update',
              tarea.id,
              {'asignada_a': a},
              soloLocal: {'estado': a == null ? 'pendiente' : 'asignada'},
            ),
          ],
          titulo: 'Asignar',
          detalle: '',
        );
        await jefe.sincronizar();
      }

      final yo = tecnico.sesion.actual!.usuarioId;
      await asignar(yo);
      expect(await jefe.base.cola().get(), isEmpty);
      await tecnico.sincronizar();
      expect((await tecnico.base.tareasAbiertas().get()).firstWhere((t) => t.id == tarea.id).asignadaA, yo);
      await tecnico.base.guardar(
        [
          CambioLocal('intervenciones', 'insert', nuevoId(), {
            'vehiculo_id': tarea.vehiculoId,
            'posicion_id': ?tarea.posicionId,
            'tarea_id': tarea.id,
            'tipo': 'tarea',
            'km': 412300,
            'realizado_en': DateTime.now().toUtc().toIso8601String(),
            'realizado_por': yo,
            'resultado': 'aprobado',
          }),
        ],
        titulo: 't',
        detalle: '',
      );
      await tecnico.sincronizar();
      await asignar(null);
      expect((await jefe.base.cola().getSingle()).motivo, 'la tarea ya está cerrada');
      expect([for (final t in await jefe.base.tareasAbiertas().get()) t.id], isNot(contains(tarea.id)));
    });

    test('un vehículo nuevo llega con sus posiciones y tareas; se edita, se engancha y se da de baja', () async {
      final jefe = await celular('jefe@demo.tractotag.test');
      await jefe.sincronizar();
      final sufijo = '${DateTime.now().millisecondsSinceEpoch % 100000}'.padLeft(5, '0');
      final (tracto, remolque) = (nuevoId(), nuevoId());
      await jefe.api.crearVehiculo({
        'id': tracto,
        'tipo': 'tractocamion',
        'placa': 'T$sufijo',
        'configuracion': '3S2',
        'km_inicial': 400000,
      });
      await jefe.api.crearVehiculo({'id': remolque, 'tipo': 'remolque', 'placa': 'R$sufijo', 'configuracion': '3S2'});
      await expectLater(
        jefe.api.crearVehiculo({'id': tracto, 'tipo': 'tractocamion', 'placa': 'T$sufijo', 'configuracion': '3S2'}),
        throwsA(isA<ErrorApi>().having((e) => e.estado, 'estado', 409)),
      );
      await jefe.sincronizar();
      expect(await jefe.base.posicionesDe(tracto).get(), hasLength(77));
      expect(await jefe.base.posicionesDe(remolque).get(), hasLength(37));
      final tareas = (await jefe.base.tareasAbiertas().get()).where((t) => t.vehiculoId == tracto && t.venceKm != null);
      expect(tareas, isNotEmpty);
      expect(tareas.every((t) => t.venceKm! > 400000), isTrue);

      final ahora = DateTime.now().toUtc();
      final acople = nuevoId();
      Future<void> enviar(List<CambioLocal> cambios) async {
        await jefe.base.guardar(cambios, titulo: 't', detalle: '');
        await jefe.sincronizar();
        expect([for (final c in await jefe.base.cola().get()) c.motivo], isEmpty);
      }

      // RF-26 y RF-27: cancelar una tarea y cambiar la suspensión sin señal; el servidor ajusta las posiciones.
      final bal = (await jefe.base.posicionesDe(tracto).get()).firstWhere((p) => p.codigo == 'T2-I-BAL');
      final tarea = tareas.firstWhere((t) => t.posicionId != bal.id);
      await enviar([
        CambioLocal('tareas_programadas', 'update', tarea.id, const {'estado': 'cancelada', 'motivo_cancelacion': 'Repetida'}),
        CambioLocal('vehiculos', 'update', tracto, const {'suspension': 'neumatica'}),
      ]);
      expect({for (final p in await jefe.base.posicionesDe(tracto).get()) p.codigo}, allOf(hasLength(70), contains('T2-I-BOL')));
      final quedan = (await jefe.base.tareasAbiertas().get()).where((t) => t.vehiculoId == tracto);
      expect(quedan.where((t) => t.id == tarea.id || t.posicionId == bal.id), isEmpty);
      expect((await jefe.api.version())['ultima'], isA<int>());

      await enviar([
        CambioLocal('vehiculos', 'update', tracto, const {'marca': 'Kenworth', 'anio': 2020}),
        CambioLocal('acoples', 'insert', acople, {'tracto_id': tracto, 'remolque_id': remolque, 'desde': ahora.toIso8601String()}),
      ]);
      final v = (await jefe.base.flota().get()).firstWhere((x) => x.id == tracto);
      expect((v.marca, v.anio, v.remolque, v.km), ('Kenworth', 2020, 'R$sufijo', 400000));
      await enviar([
        CambioLocal('acoples', 'cerrar', acople, {'hasta': ahora.add(const Duration(seconds: 1)).toIso8601String()}),
        CambioLocal('vehiculos', 'update', tracto, const {'activo': false}),
        CambioLocal('vehiculos', 'update', remolque, const {'activo': false}),
      ]);
      final otro = await celular('tecnico@demo.tractotag.test');
      await otro.sincronizar();
      expect([for (final x in await otro.base.flota().get()) x.id], isNot(contains(tracto)));
    });

    test('la administradora crea un usuario, que entra, cambia su clave y sigue con la misma sesión', () async {
      final admin = await celular('admin@demo.tractotag.test');
      final correo = 'u${DateTime.now().microsecondsSinceEpoch}@demo.tractotag.test';
      final id = nuevoId();
      final clave = claveInicial();
      await admin.api.crearUsuario({'id': id, 'nombre': 'Persona de Prueba', 'correo': correo, 'rol': 'tecnico', 'clave': clave});
      final nuevo = await celular();
      await nuevo.api.ingresar(correo, clave);
      await nuevo.sincronizar();
      await nuevo.api.cambiarClave(clave, 'otra-clave-larga');
      await nuevo.sincronizar();
      expect(nuevo.sesion.actual!.vencida, isFalse);
      await admin.api.editarUsuario(id, {'activo': false});
      // El permiso de acceso dura 15 minutos; al vencer, ya no se puede renovar.
      await nuevo.sesion.guardar(_conToken(nuevo.sesion.actual!, 'vencido'));
      await nuevo.motor.sincronizar();
      expect(nuevo.sesion.actual!.vencida, isTrue);
    });

    test('una persona borra su cuenta: no vuelve a entrar y su empresa sigue (RF-42)', () async {
      final admin = await celular('admin@demo.tractotag.test');
      final correo = 'b${DateTime.now().microsecondsSinceEpoch}@demo.tractotag.test';
      final id = nuevoId();
      final clave = claveInicial();
      await admin.api.crearUsuario({'id': id, 'nombre': 'Persona que se va', 'correo': correo, 'rol': 'tecnico', 'clave': clave});
      final suyo = await celular();
      await suyo.api.ingresar(correo, clave);
      final que = await suyo.api.loQueSeBorra();
      expect((que.completa, que.individual), (false, false));
      await expectLater(suyo.api.borrarCuenta(que, clave: 'otra-clave-larga'), throwsA(isA<ErrorApi>()));
      await suyo.api.borrarCuenta(que, clave: clave);
      await expectLater(suyo.api.ingresar(correo, clave), throwsA(isA<ErrorApi>()));
      await admin.sincronizar();
      final u = (await admin.base.todosLosUsuarios().get()).firstWhere((x) => x.id == id);
      expect((u.nombre, u.correo, u.activo), ('Usuario eliminado', null, false));
    });

    test('un cambio del catálogo, una novedad atendida y el reporte', () async {
      final admin = await celular('admin@demo.tractotag.test');
      final jefe = await celular('jefe@demo.tractotag.test');
      await admin.sincronizar();
      final antes = (await admin.base.tareasAbiertas().get()).length;
      final id = nuevoId();
      Future<void> enviar(Celular c, CambioLocal cambio) async {
        await c.base.guardar([cambio], titulo: 't', detalle: '');
        await c.sincronizar();
        expect([for (final x in await c.base.cola().get()) x.motivo], isEmpty);
      }

      await enviar(
        admin,
        CambioLocal('plantillas_tarea', 'insert', id, {
          'codigo': id.substring(20),
          'nombre': 'Prueba',
          'sistema': 'acople',
          'tipo_posicion': 'QUI',
          'intervalo_dias': 15,
          'aviso_pct': 10,
        }),
      );
      expect((await admin.base.tareasAbiertas().get()).length, greaterThan(antes));
      await enviar(admin, CambioLocal('plantillas_tarea', 'update', id, const {'activo': false}));

      await jefe.sincronizar();
      final v = (await jefe.base.flota().get()).firstWhere((x) => x.tipo == 'tractocamion');
      final n = nuevoId();
      await enviar(
        jefe,
        CambioLocal('novedades', 'insert', n, {
          'vehiculo_id': v.id,
          'descripcion': 'Otro: prueba',
          'reportado_en': DateTime.now().toUtc().toIso8601String(),
          'reportado_por': jefe.sesion.actual!.usuarioId,
        }),
      );
      await enviar(jefe, CambioLocal('novedades', 'update', n, const {'estado': 'cerrada'}));
      expect([for (final x in await jefe.base.novedadesDe(v.id).get()) x.id], isNot(contains(n)));

      final url = await jefe.api.reporte('vehiculo/${v.id}', {'formato': 'pdf'}, pausa: const Duration(milliseconds: 200));
      final costos = await jefe.api.reporte('costos', {'formato': 'pdf'}, pausa: const Duration(milliseconds: 200));
      for (final u in [url, costos]) {
        final r = await Dio().get<List<int>>(u, options: Options(responseType: ResponseType.bytes));
        expect(String.fromCharCodes(r.data!.take(5)), '%PDF-');
      }
    });

    test('pieza en bodega con proveedor; se instala, se mueve y se inspecciona', () async {
      final jefe = await celular('jefe@demo.tractotag.test');
      await jefe.sincronizar();
      final v = (await jefe.base.flota().get()).firstWhere((x) => x.tipo == 'tractocamion');
      final libres = <Posicione>[
        for (final p in await jefe.base.posicionesDe(v.id).get())
          if (p.tipo == 'LLA' && await jefe.base.piezaInstalada(p.id).getSingleOrNull() == null) p,
      ];
      final tipo = (await jefe.base.tiposPara('LLA').get()).first;
      final (pieza, proveedor, una) = (nuevoId(), nuevoId(), nuevoId());
      final nombre = 'Llantas del Sur ${codigoInterno()}'; // así la prueba se puede repetir sobre la misma base
      final ahora = DateTime.now().toUtc();
      Future<void> enviar(List<CambioLocal> cambios) async {
        await jefe.base.guardar(cambios, titulo: 't', detalle: '');
        await jefe.sincronizar();
        expect([for (final x in await jefe.base.cola().get()) x.motivo], isEmpty);
      }

      await enviar([
        CambioLocal('proveedores', 'insert', proveedor, {'nombre': nombre}),
        CambioLocal('piezas', 'insert', pieza, {
          'tipo_pieza_id': tipo.id,
          'codigo': codigoInterno(),
          'proveedor_id': proveedor,
          'lote': 'L1',
          'costo_cop': 1850000,
          'fecha_compra': '2026-12-01',
        }),
      ]);
      final ficha = await jefe.base.fichaDePieza(pieza).getSingle();
      expect((ficha.proveedor, ficha.costoCop, ficha.fechaCompra, ficha.estado), (nombre, 1850000, '2026-12-01', 'en_bodega'));
      CambioLocal poner(String id, String posicion) => CambioLocal('instalaciones', 'insert', id, {
        'pieza_id': pieza,
        'posicion_id': posicion,
        'desde': ahora.toIso8601String(),
        'km_desde': v.km,
      });
      await enviar([poner(una, libres[0].id)]);
      await enviar([
        CambioLocal('instalaciones', 'cerrar', una, {'hasta': ahora.toIso8601String(), 'km_hasta': v.km, 'motivo_retiro': 'Rotación'}),
        poner(nuevoId(), libres[1].id),
      ]);
      expect(await jefe.base.instalacionesDe(pieza).get(), hasLength(2));
      expect((await jefe.base.piezaInstalada(libres[1].id).getSingle()).piezaId, pieza);
      await enviar([
        CambioLocal('intervenciones', 'insert', nuevoId(), {
          'vehiculo_id': v.id,
          'posicion_id': libres[1].id,
          'tipo': 'inspeccion',
          'km': v.km,
          'realizado_en': ahora.toIso8601String(),
          'realizado_por': jefe.sesion.actual!.usuarioId,
          'resultado': 'aprobado',
        }),
      ]);
    });

    test('un trabajo rechazado con foto se acepta y no cierra la tarea', () async {
      final c = await celular('tecnico@demo.tractotag.test');
      await c.sincronizar();
      final tarea = (await c.base.tareasAbiertas().get()).first;
      final id = nuevoId();
      await c.base.guardar(
        [
          CambioLocal('intervenciones', 'insert', id, {
            'vehiculo_id': tarea.vehiculoId,
            'posicion_id': ?tarea.posicionId,
            'tarea_id': tarea.id,
            'tipo': 'tarea',
            'km': 1,
            'realizado_en': DateTime.now().toUtc().toIso8601String(),
            'realizado_por': c.sesion.actual!.usuarioId,
            'resultado': 'rechazado',
            'mediciones': {'torque_nm': 90.5},
            'observaciones': 'no pasó',
          }),
        ],
        titulo: tarea.tarea,
        detalle: '',
        fotos: [FotoTomada(jpegDePrueba, DateTime.now())],
        fotosDe: ('intervencion_id', id),
      );
      await c.sincronizar();
      expect(await c.base.cola().get(), isEmpty);
      expect(await c.base.fotosPorSubir().get(), isEmpty);
      expect([for (final t in await c.base.tareasAbiertas().get()) t.id], contains(tarea.id));
    });

    test('administración: el técnico pide, la administradora responde, y cada quien recibe lo suyo', () async {
      final tec = await celular('tecnico@demo.tractotag.test');
      final adm = await celular('admin@demo.tractotag.test');
      await tec.sincronizar();
      await adm.sincronizar();
      final v = (await adm.base.flota().get()).firstWhere((x) => x.tipo != 'remolque').id;
      final (compra, papel, gasto) = (nuevoId(), nuevoId(), nuevoId());
      Future<void> guardar(Celular c, List<CambioLocal> cambios) async {
        await c.base.guardar(cambios, titulo: 't', detalle: '');
        await c.sincronizar();
        expect([for (final x in await c.base.cola().get()) x.motivo], isEmpty);
      }

      await guardar(tec, [
        CambioLocal(
          'solicitudes',
          'insert',
          compra,
          {'descripcion': 'Compresor', 'cantidad': 1, 'valor_cop': 900000, 'vehiculo_id': v},
          soloLocal: {'pedido_por': tec.sesion.actual!.usuarioId, 'creado_en': '2026-12-28T10:00:00Z'},
        ),
      ]);
      await adm.sincronizar();
      expect((await adm.base.compras().get()).singleWhere((c) => c.id == compra).estado, 'pendiente');
      await guardar(adm, [
        CambioLocal('solicitudes', 'update', compra, {'estado': 'rechazada', 'respuesta': 'Hay uno en bodega'}),
        CambioLocal('documentos', 'insert', papel, {'vehiculo_id': v, 'tipo': 'soat', 'vence': '2027-05-01'}),
        CambioLocal('gastos', 'insert', gasto, {'vehiculo_id': v, 'categoria': 'grua', 'valor_cop': 500000, 'fecha': '2026-12-20'}),
      ]);
      await guardar(adm, [
        CambioLocal('gastos', 'anular', gasto, {'motivo_anulacion': 'Repetido'}),
      ]);
      await tec.sincronizar();
      final suya = (await tec.base.compras().get()).singleWhere((c) => c.id == compra);
      expect((suya.estado, suya.respuesta, suya.respondio), ('rechazada', 'Hay uno en bodega', adm.sesion.actual!.nombre));
      expect([for (final p in await tec.base.papeles().get()) p.id], contains(papel));
      expect(await tec.base.pagos().get(), isEmpty, reason: 'los gastos no son del técnico');
      expect((await adm.base.pagos().get()).singleWhere((g) => g.id == gasto).motivoAnulacion, 'Repetido');

      final hechos = (await adm.api.bitacora()).hechos;
      expect(hechos.any((h) => h.tabla == 'gastos' && !h.nuevo && h.cambios.any((c) => c.despues == 'Repetido')), isTrue);
      await expectLater(tec.api.bitacora(), throwsA(isA<ErrorApi>().having((e) => e.estado, 'estado', 403)));
      await adm.api.aprobarDesde(100000);
      await adm.sincronizar();
      expect((await adm.base.select(adm.base.empresas).getSingle()).aprobarDesde, 100000);
      await adm.api.aprobarDesde(null);
    });

    test('inventario: lo que falta sale de bodega en los demás celulares, y al anularlo vuelve (RF-63)', () async {
      final adm = await celular('admin@demo.tractotag.test');
      final jefe = await celular('jefe@demo.tractotag.test');
      final tec = await celular('tecnico@demo.tractotag.test');
      await adm.sincronizar();
      final tipo = (await adm.base.select(adm.base.tiposPieza).get()).first;
      final marca = 'Conteo ${nuevoId().substring(24)}';
      final piezas = [nuevoId(), nuevoId()];
      Future<void> guardar(List<CambioLocal> cambios, {List<CambioLocal> soloAqui = const []}) async {
        await adm.base.guardar(cambios, titulo: 't', detalle: '', soloAqui: soloAqui);
        await adm.sincronizar();
        expect([for (final x in await adm.base.cola().get()) x.motivo], isEmpty);
      }

      await guardar([
        for (final p in piezas)
          CambioLocal('piezas', 'insert', p, {
            'tipo_pieza_id': tipo.id,
            'codigo': 'CT-${p.substring(24)}',
            'marca': marca,
            'costo_cop': 50000,
          }),
      ]);
      Future<Set<String>> enBodega(Celular c) async => {
        for (final p in await c.base.enBodega().get())
          if (piezas.contains(p.id)) p.id,
      };
      expect(await enBodega(adm), piezas.toSet());
      final r = renglones(await adm.base.enBodega().get()).singleWhere((r) => r.marca == marca);
      final linea = LineaContada.de(
        r,
        ConteoData(linea: r.clave, contada: 1, motivo: motivosFaltante.first, faltan: jsonEncode([piezas.last])),
      );
      final id = nuevoId();
      await guardar(
        [
          CambioLocal('inventarios', 'insert', id, {
            'contado_en': DateTime.now().toUtc().toIso8601String(),
            'lineas': [linea.json],
          }),
        ],
        soloAqui: [
          CambioLocal('piezas', 'update', piezas.last, const {'estado': 'desechada'}),
        ],
      );
      await jefe.sincronizar();
      expect(await enBodega(jefe), {piezas.first});
      final suyo = (await jefe.base.losInventarios().get()).singleWhere((i) => i.id == id);
      expect(suyo.quien, adm.sesion.actual!.nombre);
      expect(LineaContada.leer(suyo.lineas).single.valor, 50000);
      await tec.sincronizar();
      expect(await tec.base.losInventarios().get(), isEmpty, reason: 'el técnico no recibe los inventarios');
      expect(await jefe.api.reporte('inventario/$id', {'formato': 'pdf'}), startsWith('http'));

      await guardar([
        CambioLocal('inventarios', 'anular', id, {'motivo_anulacion': 'Mal contado'}),
      ]);
      await jefe.sincronizar();
      expect(await enBodega(adm), piezas.toSet());
      expect(await enBodega(jefe), piezas.toSet());
    });

    test('el superusuario cambia el permiso de agregar vehículos y llega al celular (RF-64)', () async {
      final adm = await celular('admin@demo.tractotag.test');
      Future<bool> permite() async {
        await adm.sincronizar();
        return (await adm.base.select(adm.base.empresas).getSingle()).adminAgregaVehiculos;
      }

      expect(await permite(), isTrue);
      final yo = adm.sesion.actual!.usuarioId;
      expect((await adm.base.select(adm.base.usuarios).get()).singleWhere((u) => u.id == yo).superusuario, isTrue);
      addTearDown(() => adm.api.permitirVehiculos(true));
      await adm.api.permitirVehiculos(false);
      expect(await permite(), isFalse);
      final jefe = await celular('jefe@demo.tractotag.test');
      await expectLater(jefe.api.permitirVehiculos(true), throwsA(isA<ErrorApi>().having((e) => e.estado, 'estado', 403)));
    });

    test('el conductor no recibe costos, proveedores ni contactos', () async {
      final c = await celular('3000000001');
      await c.sincronizar();
      expect(await c.base.select(c.base.proveedores).get(), isEmpty);
      expect([for (final p in await c.base.select(c.base.piezas).get()) ?p.costoCop], isEmpty);
      expect([for (final u in await c.base.select(c.base.usuarios).get()) ?u.telefono], isEmpty);
    });
  });
}
