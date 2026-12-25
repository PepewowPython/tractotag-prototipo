import 'dart:convert';

import 'vencimientos.dart';
import '../idioma.dart';

/// Qué tan pronto hay que atender una luz, de menos a más.
enum Urgencia {
  atento('Tenga en cuenta', null),
  pronto('Atiéndala pronto', Estado.amarillo),
  pare('No siga', Estado.rojo);

  const Urgencia(this._texto, this.estado);
  final String _texto;
  String get texto => tr(_texto);
  final Estado? estado;
}

class LuzTablero {
  const LuzTablero(this.id, this.nombre, this.urgencia, this.hacer);
  final String id;
  final String nombre;
  final Urgencia urgencia;
  final String hacer;
}

const lugarTablero = 'Luz del tablero';

/// Dónde es una novedad. Van en español al comienzo de la descripción, que es como se guarda.
const lugaresNovedad = ['Llantas', 'Suspensión', 'Frenos', 'Motor', lugarTablero, 'Luces', 'Otro'];

/// Una novedad guardada, en el idioma de la persona: el lugar y, si viene [tablero], las luces y los códigos. Lo que alguien
/// escribió queda igual.
String mostrarNovedad(String descripcion, [Tablero? tablero]) {
  final i = descripcion.indexOf(': ');
  if (idiomaActual == Idioma.es || i < 0 || !lugaresNovedad.contains(descripcion.substring(0, i))) return descripcion;
  final lugar = descripcion.substring(0, i);
  var resto = descripcion.substring(i + 2);
  if (lugar == lugarTablero && tablero != null) {
    final nombres = [for (final l in tablero.luces) l.nombre, ...tablero.codigos.values, ...tablero.fallas.values]
      ..sort((a, b) => b.length - a.length);
    resto = resto.replaceAllMapped(RegExp(nombres.map(RegExp.escape).join('|')), (m) => tr(m[0]!));
  }
  return '${tr(lugar)}: $resto';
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
  /// Para guardarlo va en español; con [mostrar], en el idioma de la persona.
  String? significado(int spn, int? fmi, {bool mostrar = false}) {
    final parte = codigos[spn];
    return parte == null
        ? null
        : [
            for (final t in [parte, ?fallas[fmi]]) mostrar ? tr(t) : t,
          ].join(': ');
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
