import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/network/cliente_api.dart';
import 'package:tractotag/core/sync/motor_sync.dart';

import 'apoyo.dart';

/// Servidor de mentira: responde lo que cada prueba le ponga.
class ApiFalsa implements ApiSync {
  final lotes = <Map<String, dynamic>>[];
  final cursores = <int>[];
  final subidas = <String>[];
  Future<void> Function(String id) alSubir = (_) async {};
  Future<Map<String, dynamic>> Function(Map<String, dynamic> lote) alEnviar = (_) async => aceptar();
  Future<Map<String, dynamic>> Function(int cursor) alTraer = (c) async => pagina({}, c);

  static Map<String, dynamic> aceptar([List<Object> rechazados = const []]) => {'rechazados': rechazados, 'conflictos': <Object>[]};
  static Map<String, dynamic> pagina(Map<String, List<Map<String, Object?>>> cambios, int cursor, {bool hayMas = false}) => {
    'cambios': cambios,
    'siguiente_cursor': cursor,
    'hay_mas': hayMas,
  };

  @override
  Future<Map<String, dynamic>> push(Map<String, Object?> lote) {
    final copia = jsonDecode(jsonEncode(lote)) as Map<String, dynamic>;
    lotes.add(copia);
    return alEnviar(copia);
  }

  @override
  Future<void> subirFoto(String id, Uint8List jpeg) {
    subidas.add(id);
    return alSubir(id);
  }

  @override
  Future<Map<String, dynamic>> pull(int cursor) {
    cursores.add(cursor);
    return alTraer(cursor);
  }
}

List<String> ids(Map<String, dynamic> lote) => [for (final c in lote['cambios'] as List) (c as Map)['id'] as String];

void main() {
  late BaseLocal base;
  late ApiFalsa api;
  late MotorSync motor;

  MotorSync nuevoMotor({String dispositivo = 'd1', Duration espera = const Duration(hours: 1)}) =>
      MotorSync(base, api, dispositivoId: dispositivo, primeraEspera: espera);

  setUp(() {
    base = BaseLocal(NativeDatabase.memory());
    api = ApiFalsa();
    motor = nuevoMotor();
  });
  tearDown(() async {
    await motor.detener();
    await base.close();
  });

  CambioLocal km(String id, [int valor = 100]) =>
      CambioLocal('lecturas_km', 'insert', id, {'vehiculo_id': 'v1', 'km': valor, 'leido_en': '2026-12-20T10:00:00-05:00'});
  Future<void> guardar(List<CambioLocal> c) => base.guardar(c, titulo: 't', detalle: 'd');
  Future<List<String>> lecturas() async => [for (final l in await base.select(base.lecturasKm).get()) l.id];
  Map<String, Object?> vehiculo(int kmActual) => {
    'id': 'v1',
    'tipo': 'tractocamion',
    'placa': 'TTA001',
    'km_actual': kmActual,
    'activo': true,
    'seq': 1,
    'columna_nueva': 1,
  };

  test('guarda, envía en orden, vacía la cola y trae', () async {
    await guardar([km('a')]);
    await guardar([km('b')]);
    api.alTraer = (_) async => ApiFalsa.pagina({
      'vehiculos': [vehiculo(100)],
      'tabla_futura': [
        {'id': 'x'},
      ],
    }, 7);
    await motor.sincronizar();
    expect(ids(api.lotes.single), ['a', 'b']);
    expect(api.lotes.single['dispositivo_id'], 'd1');
    expect(await base.cola().get(), isEmpty);
    final e = await base.leerEstado().getSingle();
    expect((e.cursor, e.ultima != null), (7, true));
    expect(motor.avance.value.problema, isNull);
  });

  test('sin red no pierde nada y reenvía el mismo lote, aunque se haya guardado más', () async {
    await guardar([km('a')]);
    api.alEnviar = (_) async => throw const SinConexion();
    await motor.sincronizar();
    expect(motor.avance.value.problema, Problema.sinConexion);
    await guardar([km('b')]);
    api.alEnviar = (_) async => ApiFalsa.aceptar();
    await motor.sincronizar();
    expect(api.lotes, hasLength(3));
    expect(api.lotes[1], api.lotes[0]);
    expect(ids(api.lotes[2]), ['b']);
    expect(api.lotes[2]['lote_id'], isNot(api.lotes[0]['lote_id']));
  });

  test('con un pago atrasado la cola espera, lo demás se sigue viendo, y al pagar sale el mismo lote', () async {
    await guardar([km('a')]);
    api.alEnviar = (_) async => throw const ErrorApi(402, 'pago pendiente');
    api.alTraer = (_) async => ApiFalsa.pagina({
      'vehiculos': [vehiculo(100)],
    }, 7);
    await motor.sincronizar();
    expect(motor.avance.value.problema, Problema.cuentaLimitada);
    final c = (await base.cola().get()).single;
    expect(c.motivo, isNull);
    expect((await base.leerEstado().getSingle()).cursor, 7);
    api.alEnviar = (_) async => ApiFalsa.aceptar();
    await motor.sincronizar();
    expect(api.lotes.last, api.lotes.first);
    expect(await base.cola().get(), isEmpty);
    expect(motor.avance.value.problema, isNull);
  });

  test('reintenta solo después de la espera', () async {
    await guardar([km('a')]);
    motor = nuevoMotor(espera: const Duration(milliseconds: 20));
    final segundo = Completer<void>();
    api.alEnviar = (_) async {
      if (api.lotes.length == 1) throw const SinConexion();
      segundo.complete();
      return ApiFalsa.aceptar();
    };
    await motor.sincronizar();
    await segundo.future.timeout(const Duration(seconds: 5));
  });

  test('un rechazo sale de la vista, conserva su motivo y no se reenvía', () async {
    await guardar([km('a')]);
    await guardar([km('b')]);
    api.alEnviar = (_) async => ApiFalsa.aceptar([
      {'id': 'a', 'motivo': 'no es tu vehículo'},
    ]);
    await motor.sincronizar();
    await motor.sincronizar();
    expect(api.lotes, hasLength(1));
    expect((await base.cola().getSingle()).motivo, 'no es tu vehículo');
    expect(await lecturas(), ['b']);
  });

  test('si falla un cambio posterior, el registro que sí entró no se marca', () async {
    await guardar([km('a')]);
    await guardar([
      const CambioLocal('lecturas_km', 'anular', 'a', {'motivo_anulacion': ''}),
    ]);
    api.alEnviar = (_) async => ApiFalsa.aceptar([
      {'indice': 1, 'id': 'a', 'motivo': 'anular requiere motivo_anulacion'},
    ]);
    await motor.sincronizar();
    final queda = await base.cola().getSingle();
    expect((queda.operacion, queda.motivo), ('anular', 'anular requiere motivo_anulacion'));
  });

  test('si rechaza una corrección, vuelve a descargar todo', () async {
    api.alTraer = (_) async => ApiFalsa.pagina({
      'vehiculos': [vehiculo(100)],
    }, 7);
    await motor.sincronizar();
    await guardar([
      const CambioLocal('vehiculos', 'update', 'v1', {'placa': 'OTRA01'}),
    ]);
    expect((await base.flota().getSingle()).placa, 'OTRA01');
    api.alEnviar = (_) async => ApiFalsa.aceptar([
      {'id': 'v1', 'motivo': 'x'},
    ]);
    await motor.sincronizar();
    expect(api.cursores, [0, 0]);
    expect((await base.flota().getSingle()).placa, 'TTA001');
  });

  test('un registro ilegible no bloquea la cola', () async {
    for (final id in ['a', 'malo', 'c']) {
      await guardar([km(id)]);
    }
    api.alEnviar = (l) async => ids(l).contains('malo') ? throw const ErrorApi(400, 'dato no válido') : ApiFalsa.aceptar();
    await motor.sincronizar();
    final queda = await base.cola().getSingle();
    expect((queda.filaId, queda.motivo), ('malo', 'dato no válido'));
    expect(motor.avance.value.problema, isNull);
  });

  test('lotes de máximo 500 sin separar lo que se guardó junto', () async {
    await guardar([for (var i = 0; i < 499; i++) km('n$i')]);
    await guardar([km('x'), km('y')]);
    await motor.sincronizar();
    expect([for (final l in api.lotes) ids(l).length], [499, 2]);
  });

  test('410 borra lo descargado, conserva la cola y empieza de cero', () async {
    api.alTraer = (_) async => ApiFalsa.pagina({
      'vehiculos': [vehiculo(100)],
    }, 7);
    await motor.sincronizar();
    api.cursores.clear();
    api.alTraer = (c) async {
      if (c == 7) {
        await guardar([km('tarde')]); // se guardó mientras se traían los cambios
        throw const ErrorApi(410);
      }
      return ApiFalsa.pagina({}, 9);
    };
    await motor.sincronizar();
    expect(api.cursores, [7, 0]);
    expect(await base.flota().get(), isEmpty);
    expect(await lecturas(), ['tarde']);
    expect(await base.porEnviar().get(), hasLength(1));
  });

  test('con otro identificador de celular hace la carga inicial', () async {
    api.alTraer = (_) async => ApiFalsa.pagina({}, 7);
    await motor.sincronizar();
    final otro = nuevoMotor(dispositivo: 'd2');
    await otro.sincronizar();
    await otro.detener();
    expect(api.cursores, [0, 0]);
  });

  test('el cursor avanza página a página y sigue donde se cortó', () async {
    api.alTraer = (c) async => c == 0
        ? ApiFalsa.pagina(
            {
              'vehiculos': [vehiculo(1)],
            },
            5,
            hayMas: true,
          )
        : throw const SinConexion();
    await motor.sincronizar();
    final e = await base.leerEstado().getSingle();
    expect((e.cursor, e.ultima), (5, null));
    api.alTraer = (c) async => ApiFalsa.pagina({}, 8);
    await motor.sincronizar();
    expect(api.cursores, [0, 5, 5]);
  });

  group('fotos', () {
    Future<List<String>> conFotos(int n) async {
      await base.guardar(
        [
          const CambioLocal('novedades', 'insert', 'nov', {
            'vehiculo_id': 'v1',
            'descripcion': 'x',
            'reportado_en': '2026-12-20T10:00:00Z',
            'reportado_por': 'u1',
          }),
        ],
        titulo: 't',
        detalle: 'd',
        fotos: [for (var i = 0; i < n; i++) FotoTomada(jpegDePrueba, DateTime.now())],
        fotosDe: ('novedad_id', 'nov'),
      );
      return [for (final f in await base.fotosPorSubir().get()) f.id];
    }

    test('la fila viaja con su registro y el archivo sube después', () async {
      final fotos = await conFotos(2);
      await motor.sincronizar();
      expect(ids(api.lotes.single), ['nov', ...fotos]);
      expect(api.subidas.toSet(), fotos.toSet());
      expect(await base.fotosPorSubir().get(), isEmpty);
      expect([for (final f in await base.fotosDe('nov').get()) (f.subida, f.jpeg)], [(true, null), (true, null)]);
    });

    test('si se cae la red al subir, el registro ya llegó y la foto espera', () async {
      await conFotos(1);
      api.alSubir = (_) async => throw const SinConexion();
      await motor.sincronizar();
      expect(motor.avance.value.problema, Problema.sinConexion);
      expect(await base.cola().get(), isEmpty);
      expect(await base.fotosPorSubir().get(), hasLength(1));
      expect((await base.fotosDe('nov').getSingle()).jpeg, isNotNull);
      api.alSubir = (_) async => throw const ErrorApi(409); // la primera sí había llegado
      await motor.sincronizar();
      expect(api.lotes, hasLength(1));
      expect(await base.fotosPorSubir().get(), isEmpty);
      expect(motor.avance.value.problema, isNull);
    });

    test('una foto que el servidor no acepta no frena a las demás ni se pierde', () async {
      final fotos = await conFotos(2);
      api.alSubir = (id) async => api.subidas.length == 1 ? throw const ErrorApi(400, 'no es una foto') : null;
      await motor.sincronizar();
      await motor.sincronizar();
      expect(api.subidas.toSet(), fotos.toSet());
      expect(api.subidas, hasLength(2));
      expect((await base.fotosPorSubir().getSingle()).error, 'no es una foto');
      expect(motor.avance.value.problema, isNull);
    });

    test('si rechazan el registro no se sube nada, y al descartarlo se borra la foto', () async {
      final fotos = await conFotos(1);
      api.alEnviar = (_) async => ApiFalsa.aceptar([
        for (final id in ['nov', ...fotos]) {'id': id, 'motivo': 'no'},
      ]);
      await motor.sincronizar();
      expect(api.subidas, isEmpty);
      expect(await base.fotosPorSubir().get(), hasLength(1));
      await base.descartar((await base.cola().get()).first.grupo);
      expect(await base.cola().get(), isEmpty);
      expect(await base.fotosPorSubir().get(), isEmpty);
    });

    test('una carga inicial no borra las fotos que faltan por subir', () async {
      await conFotos(1);
      await base.vaciarDescargado();
      expect(await base.fotosPorSubir().get(), hasLength(1));
    });
  });

  test('nunca dos a la vez; lo pedido durante una se hace al terminar', () async {
    final puerta = Completer<void>();
    var simultaneas = 0;
    api.alTraer = (c) async {
      expect(++simultaneas, 1);
      await puerta.future;
      simultaneas--;
      return ApiFalsa.pagina({}, c);
    };
    final una = motor.sincronizar();
    while (api.cursores.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    await guardar([km('a')]);
    final otra = motor.sincronizar();
    puerta.complete();
    await Future.wait([una, otra]);
    expect(ids(api.lotes.single), ['a']);
    expect(api.cursores, hasLength(2));
  });

  test('el kilometraje guardado sin señal se ve de inmediato; uno por revisar no', () async {
    await base.aplicarPagina(
      {
        'vehiculos': [vehiculo(100)],
      },
      1,
      ultima: true,
      dispositivoId: 'd1',
    );
    await guardar([km('a', 250)]);
    await guardar([
      const CambioLocal(
        'lecturas_km',
        'insert',
        'b',
        {'vehiculo_id': 'v1', 'km': 900, 'leido_en': '2026-12-20T10:00:00Z'},
        soloLocal: {'por_revisar': true},
      ),
    ]);
    expect((await base.flota().getSingle()).km, 250);
    expect((await base.cola().get()).last.datos, isNot(contains('por_revisar')));
  });
}
