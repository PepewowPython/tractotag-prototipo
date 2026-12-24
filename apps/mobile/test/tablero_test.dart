import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/domain/tablero.dart';

void main() {
  final texto = File('assets/catalogo/tablero.json').readAsStringSync();
  final tablero = Tablero.deJson(texto);

  test('toda luz y todo código tiene fuente y no se repite', () {
    for (final MapEntry(:key, :value) in (jsonDecode(texto) as Map<String, dynamic>).entries) {
      final filas = (value as List).cast<Map<String, dynamic>>();
      for (final f in filas) {
        expect(f['fuente'], startsWith('https://'), reason: '$key: $f');
      }
      final id = {'luces': 'id', 'codigos': 'spn', 'fallas': 'fmi'}[key];
      expect({for (final f in filas) f[id]}, hasLength(filas.length));
    }
  });

  test('las luces de aceite, temperatura, aire y parar motor mandan a detenerse', () {
    expect(
      {
        for (final l in tablero.luces)
          if (l.urgencia == Urgencia.pare) l.id,
      },
      {'parar', 'aceite', 'temperatura', 'aire'},
    );
  });

  test('un código sin significado se guarda igual', () {
    expect(tablero.significado(999, 3), isNull);
    expect(tablero.resumen({}, 999, 3), 'SPN 999 FMI 3');
    expect(tablero.significado(100, 25), 'Presión de aceite del motor');
    expect(tablero.resumen({'aceite'}, null, null), 'Presión de aceite');
  });
}
