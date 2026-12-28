import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/app/theme.dart';
import 'package:tractotag/core/ajustes.dart';
import 'package:tractotag/core/distancia.dart';
import 'package:tractotag/core/domain/vencimientos.dart';
import 'package:tractotag/core/idioma.dart';
import 'package:tractotag/core/idiomas/millas.dart';

import 'apoyo.dart';

double _contraste(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (max(x, y) + .05) / (min(x, y) + .05);
}

void main() {
  const enMi = Ajustes(distancia: Distancia.millas);
  tearDown(() {
    idiomaActual = Idioma.es;
    ajustes = const Ajustes();
    temaOscuro = false;
  });

  test('los textos y los controles se leen en los dos temas (WCAG AA)', () {
    for (final oscuro in [false, true]) {
      temaOscuro = oscuro;
      void cumple(String que, Color a, Color b, double minimo) =>
          expect(_contraste(a, b), greaterThanOrEqualTo(minimo), reason: '$que, ${oscuro ? 'oscuro' : 'claro'}');
      for (final fondo in [Colores.fondo, Colores.superficie]) {
        cumple('tinta', Colores.tinta, fondo, 7);
        cumple('texto secundario', Colores.textoSecundario, fondo, 4.5);
        cumple('marca', Colores.marca, fondo, 4.5);
        cumple('error', Colores.error, fondo, 4.5);
        cumple('borde de campo', Colores.bordeCampo, fondo, 3);
      }
      cumple('botón', Colores.sobreTinta, Colores.tinta, 7);
      cumple('selección', Colores.tinta, Colores.seleccion, 4.5);
      cumple('labrado', Colores.labrado, Colores.tinta, 3);
      for (final e in EstadoMantenimiento.values) {
        cumple(e.name, e.sobreFondo, e.fondo, 4.5);
      }
    }
  });

  test('una milla entera vuelve siempre a la misma milla', () {
    ajustes = enMi;
    for (var mi = 0; mi <= 3000000; mi++) {
      if (aUnidad(aKm(mi)) != mi) fail('$mi mi');
    }
  });

  test('en millas, sin tocar el número se guarda el kilometraje exacto', () {
    expect(leerKm('152140', antes: 152140), 152140);
    ajustes = enMi;
    // 152.139 y 152.140 km se ven como la misma milla.
    for (final km in [152139, 152140]) {
      expect(distancia(km), '94.535');
      expect(leerKm('94535', antes: km), km);
    }
    expect(leerKm('94600', antes: 152140), 152244);
    expect(leerKm(''), isNull);
  });

  test('textos, costos y recomendaciones en millas', () {
    expect(tr('Kilometraje'), 'Kilometraje');
    ajustes = enMi;
    expect(tr('Kilometraje'), 'Millaje');
    expect(tr('Va en {0} km.', [distancia(152140)]), 'Va en 94.535 mi.');
    expect(const Vencimiento(venceKm: 100000).descripcion(101609, DateTime(2026)), 'Vencida hace 1.000 mi');
    expect(cadaMil(1000).round(), 1609);
    expect([40000, 48000, 80000, 96000].map(delFabricante), ['25.000', '30.000', '50.000', '60.000']);
    idiomaActual = Idioma.de;
    expect(tr('Kilometraje'), 'Meilenstand');
  });

  test('los textos en millas están en los cuatro idiomas y no nombran kilómetros', () {
    for (final MapEntry(key: enKm, value: enMillas) in textosEnMillas.entries) {
      for (final i in Idioma.values.skip(1)) {
        expect(i.textos, contains(enKm), reason: 'llave que ya no se usa');
        expect(i.textos, contains(enMillas), reason: i.nombre);
        expect(i.textos[enMillas], isNot(matches(RegExp(r'\bkm\b|[kK]ilom|quil[oô]m'))));
      }
    }
  });

  test('lo elegido se recuerda, y lo desconocido vuelve a lo normal', () async {
    final boveda = BovedaEnMemoria();
    await const Ajustes(tema: Tema.celular, letra: Letra.grande, distancia: Distancia.millas).guardar(boveda);
    var a = await Ajustes.leer(boveda);
    expect((a.tema, a.letra, a.distancia), (Tema.celular, Letra.grande, Distancia.millas));
    boveda.datos['tema'] = 'morado';
    a = await Ajustes.leer(boveda);
    expect(a.tema, Tema.claro);
  });
}
