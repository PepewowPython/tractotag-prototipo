import 'dart:convert';
import 'dart:ui';

import 'vencimientos.dart';

/// Una pieza del dibujo. Las que no tienen [forma] se ven dentro de su padre (las grapas, en su ballesta).
class PiezaDibujo {
  const PiezaDibujo(this.codigo, this.unidad, this.tipo, this.eje, this.padre, this.forma, [this.solo = const {}]);
  final String codigo;
  final String unidad;
  final String tipo;
  final int? eje;
  final String? padre;
  final Rect? forma;

  /// Qué vehículos la tienen: {'suspension': 'neumatica'}. Vacío, todos.
  final Map<String, String> solo;
}

/// Plantilla de ejes (plantillas/3s2.json). Unidad T: tractocamión. Unidad R: remolque.
class Plantilla {
  const Plantilla(this.ancho, this.piezas);
  final double ancho;
  final List<PiezaDibujo> piezas;

  factory Plantilla.deJson(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    return Plantilla(((j['lienzo'] as Map)['ancho'] as num).toDouble(), [
      for (final p in (j['posiciones'] as List).cast<Map<String, dynamic>>())
        PiezaDibujo(
          p['codigo'] as String,
          p['unidad'] as String,
          p['tipo'] as String,
          p['eje'] as int?,
          p['padre'] as String?,
          switch (p['forma']) {
            final Map<String, dynamic> f => Rect.fromLTWH(
              (f['x'] as num).toDouble(),
              (f['y'] as num).toDouble(),
              (f['w'] as num).toDouble(),
              (f['h'] as num).toDouble(),
            ),
            _ => null,
          },
          ((p['solo'] as Map?) ?? const {}).cast<String, String>(),
        ),
    ]);
  }

  /// Solo las piezas de un vehículo con ese equipo, como tt.instanciar_posiciones.
  Plantilla para({required String suspension, required String combustible}) {
    final equipo = {'suspension': suspension, 'combustible': combustible};
    return Plantilla(ancho, [
      for (final p in piezas)
        if (p.solo.entries.every((s) => equipo[s.key] == s.value)) p,
    ]);
  }

  Iterable<PiezaDibujo> visibles(String unidad) => piezas.where((p) => p.unidad == unidad && p.forma != null);

  /// Cada pieza visible toma el peor estado entre el suyo y el de las piezas que contiene.
  Map<String, Estado> estadosVisibles(String unidad, Map<String, Estado> porCodigo) {
    final r = {for (final p in visibles(unidad)) p.codigo: porCodigo[p.codigo] ?? Estado.verde};
    for (final p in piezas) {
      if (p.padre case final padre? when r.containsKey(padre)) {
        r[padre] = peor([r[padre]!, porCodigo[p.codigo] ?? Estado.verde]);
      }
    }
    return r;
  }

  /// Franja que se toca para abrir cada eje. Los ejes vecinos se reparten el espacio entre los dos.
  Map<int, Rect> franjas(String unidad) {
    final altos = <int, (double, double)>{};
    for (final p in visibles(unidad)) {
      if (p.eje case final e?) {
        final (a, b) = altos[e] ?? (double.infinity, 0.0);
        altos[e] = (p.forma!.top < a ? p.forma!.top : a, p.forma!.bottom > b ? p.forma!.bottom : b);
      }
    }
    final ejes = altos.keys.toList()..sort();
    double borde(int i, int vecino, double propio, double lejos) {
      if (vecino < 0 || vecino >= ejes.length) return propio + lejos;
      final (a, b) = altos[ejes[vecino]]!;
      final otro = vecino < i ? b : a;
      return (otro - propio).abs() < 40 ? (propio + otro) / 2 : propio + lejos;
    }

    return {
      for (final (i, e) in ejes.indexed) e: Rect.fromLTRB(0, borde(i, i - 1, altos[e]!.$1, -9), ancho, borde(i, i + 1, altos[e]!.$2, 9)),
    };
  }
}
