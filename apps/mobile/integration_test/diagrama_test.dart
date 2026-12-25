// Cuánto tarda el diagrama en aparecer (RNF-06): desde el toque en la flota hasta que queda dibujado, con sus colores y quieto.
// La lanza scripts/medir-diagrama.sh, compilada en modo profile y con la flota ficticia (DEMO=true).
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tractotag/app/proveedores.dart';
import 'package:tractotag/core/platform/boveda.dart';
import 'package:tractotag/demo/demo.dart';
import 'package:tractotag/features/vehiculo/diagrama.dart';
import 'package:tractotag/main.dart' as app;
import 'package:uuid/uuid.dart';

const _registros = 200;
const _veces = 15;
const _maximoMs = 2000;

void main() {
  final enlace = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  enlace.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive; // la app dibuja a su ritmo, como en la mano

  testWidgets('el diagrama aparece en menos de 2 segundos', (t) async {
    expect(modoDemo, isTrue, reason: 'se mide con la flota ficticia');
    expect(kDebugMode, isFalse, reason: 'en modo de depuración el tiempo no sirve');
    final cuadros = <FrameTiming>[];
    enlace.addTimingsCallback(cuadros.addAll);

    await BovedaSegura().escribir('idioma', 'es');
    await app.iniciar();
    await _esperar(t, () => find.text('Jefa de taller').evaluate().isNotEmpty);
    await t.tap(find.text('Jefa de taller'));
    await _esperar(t, () => find.text('TDM 101').evaluate().isNotEmpty);
    await _agregarRegistros(t);
    await t.pump(const Duration(seconds: 5)); // que lo recién guardado no cuente como parte de la primera apertura

    final ms = <int>[];
    for (var i = 0; i < _veces; i++) {
      await t.pump(const Duration(milliseconds: 700));
      ms.add(await _medir(t, cuadros));
      await enlace.handlePopRoute();
      await _esperar(t, () => find.byType(Diagrama).evaluate().isEmpty);
    }
    final orden = [...ms]..sort();
    // ignore: avoid_print
    print('DIAGRAMA registros=$_registros primera=${ms.first} mediana=${orden[_veces ~/ 2]} peor=${orden.last} todas=${ms.join(',')}');
    expect(orden.last, lessThan(_maximoMs));
  }, timeout: const Timeout(Duration(minutes: 5)));
}

/// 200 trabajos repartidos por las posiciones, cada uno con su lectura de kilometraje. Son anteriores a lo que ya hay: no cambian los colores.
Future<void> _agregarRegistros(WidgetTester t) async {
  final base = (await ProviderScope.containerOf(t.element(find.byType(app.AppTractotag))).read(espacioProvider.future)).base;
  final v = (await base.flota().get()).firstWhere((v) => v.placa == 'TDM101');
  final posiciones = await base.posicionesDe(v.id).get();
  Future<int> cuantos() async => (await base.select(base.intervenciones).get()).where((x) => x.vehiculoId == v.id).length;
  final antes = await cuantos();
  final hoy = DateTime.now().toUtc();
  final filas = [
    for (var i = 1; i <= _registros; i++)
      (id: const Uuid().v4(), km: v.km - 20000 - i * 500, fecha: hoy.subtract(Duration(days: 60 + i)).toIso8601String(), i: i),
  ];
  await base.aplicarPagina(
    {
      'lecturas_km': [
        for (final f in filas)
          {'id': const Uuid().v4(), 'vehiculo_id': v.id, 'km': f.km, 'fuente': 'manual', 'leido_en': f.fecha, 'por_revisar': false},
      ],
      'intervenciones': [
        for (final f in filas)
          {
            'id': f.id,
            'vehiculo_id': v.id,
            'posicion_id': posiciones[f.i % posiciones.length].id,
            'tipo': 'mantenimiento',
            'km': f.km,
            'realizado_en': f.fecha,
            'realizado_por': personasDemo.first.$1.usuarioId,
            'resultado': 'aprobado',
            'mediciones': <String, Object?>{},
            'observaciones': 'Registro ficticio ${f.i}',
          },
      ],
    },
    1,
    ultima: true,
    dispositivoId: 'demo',
  );
  expect(await cuantos(), antes + _registros);
}

/// Milisegundos entre el toque y el final del dibujo, en la pantalla, del primer cuadro que ya está completo.
Future<int> _medir(WidgetTester t, List<FrameTiming> cuadros) async {
  int? listo;
  void revisar(Duration _) {
    if (listo != null) return;
    if (_completo()) {
      listo = DateTime.now().microsecondsSinceEpoch;
    } else {
      WidgetsBinding.instance.addPostFrameCallback(revisar);
    }
  }

  cuadros.clear();
  WidgetsBinding.instance.addPostFrameCallback(revisar);
  final toque = DateTime.now().microsecondsSinceEpoch;
  await t.tap(find.text('TDM 101'));
  await _esperar(t, () => listo != null);

  // Flutter entrega los tiempos en grupos, hasta un segundo después.
  int? fin;
  await _esperar(t, () {
    for (final c in cuadros) {
      final aReloj = c.timestampInMicroseconds(FramePhase.rasterFinishWallTime) - c.timestampInMicroseconds(FramePhase.rasterFinish);
      if (c.timestampInMicroseconds(FramePhase.buildFinish) + aReloj >= listo!) {
        fin = c.timestampInMicroseconds(FramePhase.rasterFinishWallTime);
        return true;
      }
    }
    return false;
  });
  return ((fin! - toque) / 1000).round();
}

/// El diagrama está, con los colores de lo pendiente, y la pantalla terminó de entrar.
bool _completo() {
  final e = find.byType(Diagrama).evaluate().firstOrNull;
  return e != null && (e.widget as Diagrama).estados.isNotEmpty && ModalRoute.of(e)!.animation!.isCompleted;
}

Future<void> _esperar(WidgetTester t, bool Function() listo) async {
  final limite = DateTime.now().add(const Duration(seconds: 40));
  while (!listo()) {
    if (DateTime.now().isAfter(limite)) fail('se acabó la espera');
    await t.pump(const Duration(milliseconds: 50));
  }
}
