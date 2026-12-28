/// Reglas de color RN-06. Son las mismas de la vista `tt.estado_posiciones` del servidor: si cambia una, cambia la otra.
library;

import '../distancia.dart';
import '../idioma.dart';

export '../idioma.dart' show miles;

enum Estado { verde, amarillo, rojo }

Estado peor(Iterable<Estado> estados) => estados.fold(Estado.verde, (a, b) => b.index > a.index ? b : a);

class Vencimiento {
  const Vencimiento({
    this.venceKm,
    this.venceFecha,
    this.venceHoras,
    this.intervaloKm,
    this.kmTrasDisparo,
    this.intervaloDias,
    this.intervaloHoras,
    this.avisoPct = 10,
  });

  final int? venceKm;
  final DateTime? venceFecha;

  /// Horas de motor.
  final int? venceHoras;
  final int? intervaloKm;
  final int? kmTrasDisparo;
  final int? intervaloDias;
  final int? intervaloHoras;
  final int avisoPct;

  static DateTime _dia(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  int? kmRestantes(int kmActual) => venceKm == null ? null : venceKm! - kmActual;
  int? diasRestantes(DateTime hoy) => venceFecha == null ? null : _dia(venceFecha!).difference(_dia(hoy)).inDays;
  int? horasRestantes(int? horasActual) => venceHoras == null || horasActual == null ? null : venceHoras! - horasActual;

  /// Vencida por lo que ocurra primero, km, fecha u horas; próxima dentro del porcentaje de aviso del intervalo.
  Estado estado(int kmActual, DateTime hoy, {int? horas}) {
    final faltan = [
      (kmRestantes(kmActual), intervaloKm ?? kmTrasDisparo),
      (diasRestantes(hoy), intervaloDias),
      (horasRestantes(horas), intervaloHoras),
    ];
    if (faltan.any((f) => f.$1 != null && f.$1! <= 0)) return Estado.rojo;
    if (faltan.any((f) => f.$1 != null && f.$2 != null && f.$1! <= f.$2! * avisoPct ~/ 100)) return Estado.amarillo;
    return Estado.verde;
  }

  /// "Vencida hace 40 km", "En 3 días". Dice lo que esté más cerca de ocurrir o lo que ya ocurrió.
  String descripcion(int kmActual, DateTime hoy, {int? horas}) {
    final km = kmRestantes(kmActual);
    final dias = diasRestantes(hoy);
    final h = horasRestantes(horas);
    String enDias(int d) => d == 1 ? tr('1 día') : tr('{0} días', [d]);
    String enHoras(int x) => x == 1 ? tr('1 hora de motor') : tr('{0} horas de motor', [miles(x)]);
    if (km != null && km < 0) return tr('Vencida hace {0} km', [distancia(-km)]);
    if (dias != null && dias < 0) return tr('Vencida hace {0}', [enDias(-dias)]);
    if (h != null && h < 0) return tr('Vencida hace {0}', [enHoras(-h)]);
    if (dias == 0) return tr('Vence hoy');
    if (km == 0) return tr('Vence en este kilometraje');
    if (h == 0) return tr('Vence con estas horas de motor');
    // Entre unidades distintas, lo más cercano es lo que menos parte de su intervalo tiene por delante.
    final faltan = [
      if (km != null) (km, intervaloKm, conUnidad(km)),
      if (dias != null) (dias, intervaloDias, enDias(dias)),
      if (h != null) (h, intervaloHoras, enHoras(h)),
    ];
    if (faltan.isEmpty) return tr('Sin fecha');
    return tr('En {0}', [faltan.reduce((a, b) => a.$2 != null && b.$2 != null && b.$1 * a.$2! < a.$1 * b.$2! ? b : a).$3]);
  }
}

/// TTA001 → TTA 001. Se guarda sin espacio y se muestra con él.
String placa(String p) => p.replaceFirstMapped(RegExp(r'^([A-Z]+)(\d)'), (m) => '${m[1]} ${m[2]}');
