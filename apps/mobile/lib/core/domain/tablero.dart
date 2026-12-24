import 'dart:convert';

import 'vencimientos.dart';

/// Qué tan pronto hay que atender una luz, de menos a más.
enum Urgencia {
  atento('Tenga en cuenta', null),
  pronto('Atiéndala pronto', Estado.amarillo),
  pare('No siga', Estado.rojo);

  const Urgencia(this.texto, this.estado);
  final String texto;
  final Estado? estado;
}

class LuzTablero {
  const LuzTablero(this.id, this.nombre, this.urgencia, this.hacer);
  final String id;
  final String nombre;
  final Urgencia urgencia;
  final String hacer;
}

/// Las luces del tablero y los códigos de falla del motor (RF-39). Cada dato trae su fuente en el catálogo, como los torques (ADR 023).
class Tablero {
  const Tablero(this.luces, this.codigos, this.fallas);

  factory Tablero.deJson(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    List<Map<String, dynamic>> lista(String n) => (j[n] as List).cast<Map<String, dynamic>>();
    return Tablero(
      [
        for (final l in lista('luces'))
          LuzTablero(l['id'] as String, l['nombre'] as String, Urgencia.values.byName(l['urgencia'] as String), l['hacer'] as String),
      ],
      {for (final c in lista('codigos')) c['spn'] as int: c['nombre'] as String},
      {for (final f in lista('fallas')) f['fmi'] as int: f['nombre'] as String},
    );
  }

  final List<LuzTablero> luces;

  /// SPN: qué parte del motor. FMI: qué le pasa.
  final Map<int, String> codigos;
  final Map<int, String> fallas;

  /// "Temperatura del refrigerante: por encima de lo normal, nivel más grave". null si el SPN no está en la lista.
  String? significado(int spn, int? fmi) {
    final parte = codigos[spn];
    return parte == null ? null : [parte, ?fallas[fmi]].join(': ');
  }

  /// Lo que se guarda en la novedad, para que el taller lo lea sin abrir la lista.
  String resumen(Set<String> elegidas, int? spn, int? fmi) => [
    if (elegidas.isNotEmpty)
      [
        for (final l in luces)
          if (elegidas.contains(l.id)) l.nombre,
      ].join(', '),
    if (spn != null) ['SPN $spn${fmi == null ? '' : ' FMI $fmi'}', ?significado(spn, fmi)].join(', '),
  ].join('. ');
}
