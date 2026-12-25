import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/domain/tablero.dart';
import 'package:tractotag/core/domain/vencimientos.dart';
import 'package:tractotag/core/idioma.dart';
import 'package:tractotag/core/idiomas/ingles.dart';

import 'apoyo.dart';

final _valor = RegExp(r'\{\d+\}');
final _otros = Idioma.values.skip(1);

/// 'It\'s' → It's
String _leer(String literal) => literal.replaceAllMapped(RegExp(r'\\(.)'), (m) => m[1] == 'n' ? '\n' : m[1]!);

void main() {
  tearDown(() => idiomaActual = Idioma.es);

  final fuentes = {
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
      if (f.path.endsWith('.dart') && !f.path.endsWith('.g.dart') && !f.path.contains('core/idioma')) f.path: f.readAsStringSync(),
  };

  void faltaAlguno(Iterable<String> textos) {
    for (final i in _otros) {
      expect(textos.where((t) => !i.textos.containsKey(t)).toSet(), isEmpty, reason: 'sin traducir en ${i.nombre}');
    }
  }

  test('todo lo que se muestra con tr está en los cuatro idiomas', () {
    final usados = {
      for (final s in fuentes.values)
        for (final m in RegExp(r"\btr\(\s*'((?:[^'\\]|\\.)*)'").allMatches(s))
          if (!m[1]!.contains(r'$')) _leer(m[1]!),
    };
    expect(usados.length, greaterThan(600));
    faltaAlguno(usados);
  });

  test('los cuatro idiomas tienen los mismos textos, con los mismos valores', () {
    for (final i in _otros) {
      expect(i.textos.keys.toSet(), ingles.keys.toSet(), reason: i.nombre);
      for (final MapEntry(key: es, value: t) in i.textos.entries) {
        expect(t.trim(), isNotEmpty, reason: '${i.nombre}: $es');
        expect(_valor.allMatches(t).map((m) => m[0]).toSet(), _valor.allMatches(es).map((m) => m[0]).toSet(), reason: '${i.nombre}: $es');
      }
    }
  });

  test('ninguna pantalla muestra un texto fijo sin tr', () {
    final sueltos = [
      for (final MapEntry(key: archivo, value: s) in fuentes.entries)
        for (final m in RegExp(
          r"(?:Text|Campo|labelText:|hintText:|helperText:|tooltip:|titulo:|detalle:)\(?\s*'([^'$]*[a-záéíóúñ]{3}[^'$]*)'",
        ).allMatches(s))
          '$archivo: ${m[1]}',
    ];
    // El nombre del producto no se traduce.
    expect(sueltos.where((x) => !x.endsWith(': tractotag')), isEmpty);
  });

  test('están las luces, las fallas y la ficha técnica completas', () {
    final textos = <String>{};
    void reunir(Object? x, {required bool nombres}) {
      if (x is List) {
        for (final y in x) {
          reunir(y, nombres: nombres);
        }
      } else if (x is Map) {
        for (final MapEntry(:key, :value) in x.entries) {
          if (value is String && (const {'hacer', 'nota', 'valvulas', 'para'}.contains(key) || (nombres && key == 'nombre'))) {
            textos.add(value);
          } else {
            reunir(value, nombres: nombres);
          }
        }
      }
    }

    for (final (f, nombres) in [('tablero', true), ('ficha', false), ('repuestos', false)]) {
      reunir(jsonDecode(File('assets/catalogo/$f.json').readAsStringSync()), nombres: nombres);
    }
    expect(textos.length, greaterThan(100));
    // Las siglas y las marcas se escriben igual en todos.
    faltaAlguno(textos.where((t) => !t.startsWith('Cambia por ') && RegExp('[a-z]').hasMatch(t)));
  });

  test('están las tareas, las clases de pieza y las posiciones que trae Tractotag', () {
    final d = (jsonDecode(utf8.decode(gzip.decode(File('assets/demo/datos.json.gz').readAsBytesSync()))) as Map)['datos'] as Map;
    Iterable<String> nombres(String tabla) => (d[tabla] as List).map((x) => (x as Map)['nombre'] as String);
    faltaAlguno([...nombres('plantillas_tarea'), ...nombres('tipos_pieza')]);
    for (final i in _otros) {
      idiomaActual = i;
      for (final n in nombres('posiciones')) {
        final t = trDato(n);
        expect(t, isNot(matches(RegExp(r'\b(eje|izquierdo|derecho)\b'))), reason: '${i.nombre}: $n → $t');
        expect(i.textos, contains(n.replaceAll(RegExp(r', eje \d+|, lado (izquierdo|derecho)'), '')), reason: n);
      }
    }
  });

  test('una posición se arma en el idioma, y lo que escribió la empresa queda igual', () {
    expect(trDato('Llanta exterior, eje 2, lado izquierdo'), 'Llanta exterior, eje 2, lado izquierdo');
    idiomaActual = Idioma.en;
    expect(trDato('Llanta exterior, eje 2, lado izquierdo'), 'Outer tire, axle 2, left side');
    expect(trDato('Lavado de los sábados'), 'Lavado de los sábados');
    expect(trDato('Cambia por Monroe 65494'), 'Replaces Monroe 65494');
    idiomaActual = Idioma.de;
    expect(enFrase(trDato('Llanta exterior')), 'Außenreifen');
  });

  test('números, fechas y vencimientos', () {
    const v = Vencimiento(venceKm: 100000);
    final hoy = DateTime(2026, 12, 24);
    for (final (i, numero, fecha, texto) in [
      (Idioma.es, '152.140', '24/12/2026', 'Vencida hace 1.500 km'),
      (Idioma.en, '152,140', '2026-12-24', 'Overdue by 1,500 km'),
      (Idioma.pt, '152.140', '24/12/2026', 'Vencida há 1.500 km'),
      (Idioma.de, '152.140', '24.12.2026', '1.500 km überfällig'),
      (Idioma.fr, '152\u00a0140', '24/12/2026', 'En retard de 1\u00a0500 km'),
    ]) {
      idiomaActual = i;
      expect(miles(152140), numero);
      expect(fechaCorta(hoy), fecha);
      expect(v.descripcion(101500, hoy), texto);
    }
  });

  test('una luz se guarda en español y cada quien la lee en su idioma', () {
    final tablero = Tablero.deJson(File('assets/catalogo/tablero.json').readAsStringSync());
    final luz = tablero.luces.firstWhere((l) => l.nombre == 'Presión de aceite');
    idiomaActual = Idioma.en;
    final guardado = '$lugarTablero: ${tablero.resumen({luz.id}, 110, 0)}. Sale humo';
    expect(guardado, startsWith('Luz del tablero: Presión de aceite'));
    expect(
      mostrarNovedad(guardado, tablero),
      'Dashboard light: Oil pressure. SPN 110 FMI 0, Coolant temperature: above normal, most severe level. Sale humo',
    );
    expect(mostrarNovedad('Ruido: al frenar', tablero), 'Ruido: al frenar');
  });

  test('sin elección usa el idioma del celular, y lo elegido se recuerda', () async {
    final boveda = BovedaEnMemoria();
    TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.localeTestValue = Idioma.fr.region;
    boveda.datos['idioma_del_celular'] = 'pt';
    await cargarIdioma(boveda);
    expect(idiomaActual, Idioma.pt, reason: 'en segundo plano, lo que anotó la app');
    boveda.datos['idioma'] = 'de';
    await cargarIdioma(boveda, abierta: true);
    expect(idiomaActual, Idioma.de);
    boveda.datos
      ..clear()
      ..['idioma'] = 'xx';
    await cargarIdioma(boveda);
    expect(idiomaActual, Idioma.es);
  });
}
