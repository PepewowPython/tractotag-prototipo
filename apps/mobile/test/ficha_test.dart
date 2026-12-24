import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/domain/catalogo_referencia.dart';
import 'package:tractotag/core/domain/ficha_tecnica.dart';
import 'package:tractotag/core/domain/vehiculo.dart';
import 'package:tractotag/features/admin/catalogo.dart' show lugares;

String _leer(String n) => File('assets/catalogo/$n.json').readAsStringSync();
Equipo _e(String? marca, String? modelo, {String? motor, String tipo = 'tractocamion'}) =>
    (tipo: tipo, marca: marca, modelo: modelo, motor: motor);

void main() {
  final ficha = FichaTecnica.deJson(_leer('ficha'));
  final repuestos = RepuestoConocido.deJson(_leer('repuestos'));
  Set<String?> sirven(Equipo v) => {
    for (final r in repuestos)
      if (sirve(r, v) == Sirve.si) r.referencia,
  };

  test('el torque es el del modelo; si se buscó y no hay ficha, no se da el de otro', () {
    expect(ficha.torques('rueda', _e('Kenworth', 'T800')).single.rango, '610 a 680 N·m (450 a 500 lb-pie)');
    expect(ficha.torques('rueda', _e('chevrolet', 'npr', tipo: 'camion')).single.min, 490);
    expect(ficha.torques('rueda', _e('Chevrolet', 'NHR', tipo: 'camion')), isEmpty);
    expect(ficha.torques('rueda', _e('Hino', 'Dutro', tipo: 'camion')), isEmpty);
    expect(ficha.torques('rueda', _e(null, null)), hasLength(1));
    expect(ficha.torques('grapas', _e('Freightliner', 'Cascadia 126')), hasLength(5));
    expect(ficha.torques('grapas', _e('Kenworth', 'T800')), isEmpty);
  });

  test('un repuesto con motor y modelo exige los dos', () {
    expect(sirven(_e('Kenworth', 'T680', motor: 'PACCAR MX-13')), containsAll(['1948921', 'P621725', '85069']));
    expect(sirven(_e('Kenworth', 'T680', motor: 'PACCAR MX-13')), isNot(contains('LF14000NN')));
    expect(sirven(_e('Mack', 'Pinnacle', motor: 'Mack MP8')), containsAll(['LF17503', '20972295', '85066']));
    expect(sirven(_e('Freightliner', 'Cascadia', motor: 'Cummins ISX15')), contains('61013765'));
    expect(sirven(_e('Kenworth', 'T800', motor: 'Cummins ISX15')), isNot(contains('61013765')));
    // Sin el motor no se descarta: puede servirle.
    final aceite = repuestos.firstWhere((r) => r.referencia == 'LF14000NN');
    expect(sirve(aceite, _e('Kenworth', 'T800')), Sirve.sinDato);
    expect(sirve(aceite, _e('Mack', 'Granite', motor: 'Mack MP8')), Sirve.no);
  });

  test('los catálogos son coherentes: tipos que existen, rangos con sentido y fuente en todo torque', () {
    expect(repuestos.every((r) => lugares.containsKey(r.tipo)), isTrue);
    final motores = {for (final m in ficha.motores) m.nombre, 'Cummins ISX12N'};
    expect(repuestos.expand((r) => r.motores).toSet().difference(motores), isEmpty);
    for (final t in ((jsonDecode(_leer('ficha')) as Map)['torques'] as List).cast<Map<String, dynamic>>()) {
      if (t['min'] == null) continue;
      expect(t['min'] as int, inInclusiveRange(100, t['max'] as int));
      expect(t['max'] as int, lessThan(1000));
      expect(t['fuente'], startsWith('https://'));
    }
    for (final m in ModeloConocido.deJson(_leer('modelos'))) {
      expect(tiposVehiculo.keys, contains(m.tipo));
      expect(m.suspension == null || suspensiones.containsKey(m.suspension), isTrue);
    }
  });
}
