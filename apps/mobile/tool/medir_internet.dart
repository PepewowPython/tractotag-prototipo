// Cómo se envían los datos contra un servidor en internet (CAM-27). Lo corre scripts/probar-en-internet.sh.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/sync/motor_sync.dart';

import '../test/contra_api_test.dart' show Celular;

Future<void> _docker(String orden) async {
  final r = await Process.run('docker', [orden, Platform.environment['CONTENEDOR_API']!]);
  expect(r.exitCode, 0, reason: '${r.stderr}');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('medir', timeout: const Timeout(Duration(minutes: 3)), () async {
    final uno = await Celular.nuevo(), otro = await Celular.nuevo();
    addTearDown(uno.cerrar);
    addTearDown(otro.cerrar);
    Future<int> tomar(String que, Future<void> Function() fn) async {
      final r = Stopwatch()..start();
      await fn();
      debugPrint('MEDIDA $que: ${r.elapsedMilliseconds} ms');
      return r.elapsedMilliseconds;
    }

    await tomar('ingreso', () => uno.entrar('tecnico@demo.tractotag.test'));
    await otro.entrar('jefe@demo.tractotag.test');
    await tomar('carga inicial', uno.sincronizar);
    await otro.sincronizar();
    final v = (await uno.base.flota().get()).firstWhere((x) => x.tipo == 'tractocamion');
    Future<List<String>> enOtro() async => [for (final l in await otro.base.select(otro.base.lecturasKm).get()) l.id];

    final viajes = <int>[];
    for (var i = 1; i <= 5; i++) {
      final id = await uno.guardarKm(v.id, v.km + i);
      viajes.add(await tomar('un registro, de un celular a otro ($i)', () async {
        await uno.sincronizar();
        await otro.sincronizar();
      }));
      expect(await enOtro(), contains(id));
    }

    // Un día entero sin señal.
    final ids = [for (var i = 1; i <= 200; i++) await uno.guardarKm(v.id, v.km + 5 + i)];
    await tomar('enviar 200 registros guardados', uno.sincronizar);
    await tomar('recibirlos en el otro celular', otro.sincronizar);
    expect(await enOtro(), containsAll(ids));

    // El servidor se cae con datos por enviar: no se pierden, no se repiten y salen al volver.
    final pendiente = await uno.guardarKm(v.id, v.km + 300);
    await _docker('stop');
    await uno.motor.sincronizar();
    debugPrint('MEDIDA con el servidor caído la app dice: ${uno.motor.avance.value.problema?.name}');
    expect(uno.motor.avance.value.problema, isNotNull);
    expect(uno.sesion.actual, isNotNull, reason: 'una caída no debe cerrar la sesión');
    expect(await uno.base.porEnviar().get(), hasLength(1));
    await _docker('start');
    final r = Stopwatch()..start();
    do {
      await Future<void>.delayed(const Duration(seconds: 1));
      await uno.motor.sincronizar();
    } while (uno.motor.avance.value.problema != null && r.elapsed.inSeconds < 60);
    debugPrint('MEDIDA se recupera después de encenderlo: ${r.elapsedMilliseconds} ms');
    expect(uno.motor.avance.value.problema, isNull);
    await otro.sincronizar();
    expect((await enOtro()).where((x) => x == pendiente), hasLength(1));
    expect((await otro.base.flota().get()).firstWhere((x) => x.id == v.id).km, v.km + 300);

    // Los dos envían a la vez.
    final a = await uno.guardarKm(v.id, v.km + 301), b = await otro.guardarKm(v.id, v.km + 302);
    await Future.wait([uno.sincronizar(), otro.sincronizar()]);
    await Future.wait([uno.sincronizar(), otro.sincronizar()]);
    expect(await enOtro(), containsAll([a, b]));
    expect([for (final l in await uno.base.select(uno.base.lecturasKm).get()) l.id], containsAll([a, b]));
    expect(uno.motor.avance.value.problema, isNot(Problema.sinConexion));
  });
}
