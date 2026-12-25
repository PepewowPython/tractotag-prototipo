import 'dart:convert';

import 'catalogo_referencia.dart';
import '../idioma.dart';

/// Un vehículo visto desde los catálogos: qué es, de qué marca y con qué motor.
typedef Equipo = ({String tipo, String? marca, String? modelo, String? motor});

bool _igual(String? a, String? b) => a != null && b != null && a.trim().toLowerCase() == b.trim().toLowerCase();

/// "T680 Next Gen" es un T680; "T6800" no.
bool _esModelo(String? escrito, String conocido) {
  final e = escrito?.trim().toLowerCase() ?? '';
  final c = conocido.toLowerCase();
  return e == c || e.startsWith('$c ');
}

/// A qué vehículos aplica un dato de ficha: "Kenworth T680", o toda la marca si no trae modelo.
class ParaCual {
  const ParaCual(this.marca, this.modelo);
  final String marca;
  final String? modelo;
  int cuanto(Equipo v) => !_igual(v.marca, marca)
      ? 0
      : modelo == null
      ? 1
      : _esModelo(v.modelo, modelo!)
      ? 2
      : 0;

  static List<ParaCual> lista(Object? j) => [
    for (final x in (j as List? ?? const []).cast<Map<String, dynamic>>()) ParaCual(x['marca'] as String, x['modelo'] as String?),
  ];
}

/// Torque de una ficha técnica. Sin [min] significa que se buscó y no se encontró: es mejor decirlo que dar el de otro vehículo.
class TorqueDeFicha {
  const TorqueDeFicha(this.que, this.para, this.tipos, this.tornillo, this.min, this.max, this.nota, this.fuente);

  /// 'rueda' o 'grapas'.
  final String que;
  final List<ParaCual> para;
  final List<String> tipos;
  final String? tornillo;
  final int? min;
  final int? max;
  final String? nota;
  final String? fuente;

  /// "610 a 680 N·m (450 a 500 lb-pie)"
  String get rango {
    int lb(int nm) => (nm * 0.7376 / 5).round() * 5; // de 5 en 5, como marcan las llaves
    return min == max
        ? tr('{0} N·m ({1} lb-pie)', [min, lb(min!)])
        : tr('{0} a {1} N·m ({2} a {3} lb-pie)', [min, max, lb(min!), lb(max!)]);
  }
}

/// Lo que dice el fabricante del motor. Los kilómetros son de trabajo severo a liviano.
class MotorDeFicha {
  const MotorDeFicha(this.nombre, this.marcas, this.aceite, this.valvulas, this.nota, this.fuente);
  final String nombre;
  final List<String> marcas;
  final (int, int)? aceite;
  final String? valvulas;
  final String? nota;
  final String? fuente;
}

class FichaTecnica {
  const FichaTecnica(this._torques, this.motores);
  final List<TorqueDeFicha> _torques;
  final List<MotorDeFicha> motores;

  factory FichaTecnica.deJson(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    return FichaTecnica(
      [
        for (final t in (j['torques'] as List).cast<Map<String, dynamic>>())
          TorqueDeFicha(
            t['que'] as String,
            ParaCual.lista(t['para']),
            (t['tipos'] as List? ?? const []).cast(),
            t['tornillo'] as String?,
            t['min'] as int?,
            t['max'] as int?,
            t['nota'] as String?,
            t['fuente'] as String?,
          ),
      ],
      [
        for (final m in (j['motores'] as List).cast<Map<String, dynamic>>())
          MotorDeFicha(
            m['nombre'] as String,
            (m['marcas'] as List).cast(),
            switch (m['aceite_km']) {
              [final int a, final int b] => (a, b),
              _ => null,
            },
            m['valvulas'] as String?,
            m['nota'] as String?,
            m['fuente'] as String?,
          ),
      ],
    );
  }

  /// Los torques que le aplican, los más específicos: primero su modelo, luego su marca, luego su tipo. Varios si dependen del
  /// tornillo. Vacío si no hay ficha.
  List<TorqueDeFicha> torques(String que, Equipo v) {
    final suyos = _torques.where((t) => t.que == que);
    for (final nivel in const [2, 1]) {
      final r = suyos.where((t) => t.para.any((p) => p.cuanto(v) == nivel)).toList();
      if (r.isNotEmpty) return r.where((t) => t.min != null).toList();
    }
    return suyos.where((t) => t.para.isEmpty && t.tipos.contains(v.tipo) && t.min != null).toList();
  }

  MotorDeFicha? motor(String? nombre) => motores.where((m) => _igual(m.nombre, nombre)).firstOrNull;

  /// Los motores que se ofrecen para una marca; todos si no se conoce.
  List<String> motoresDe(String? marca) {
    final suyos = motores.where((m) => m.marcas.any((x) => _igual(x, marca)));
    return [for (final m in suyos.isEmpty ? motores : suyos) m.nombre];
  }
}

/// Qué tanto se sabe de un repuesto para un vehículo.
enum Sirve { si, sinDato, no }

Sirve sirve(RepuestoConocido r, Equipo v) {
  if (r.tipos.isNotEmpty && !r.tipos.contains(v.tipo)) return Sirve.no;
  if (r.modelos.isEmpty && r.motores.isEmpty) return Sirve.sinDato;
  // Si trae motores y modelos, tienen que coincidir los dos. Lo que no se sabe del vehículo no descarta el repuesto.
  final porMotor = r.motores.isEmpty || r.motores.any((m) => _igual(m, v.motor));
  final porModelo = r.modelos.isEmpty || r.modelos.any((p) => p.cuanto(v) == 2);
  if (porMotor && porModelo) return Sirve.si;
  if ((!porMotor && v.motor != null) || (!porModelo && v.marca != null && v.modelo != null)) return Sirve.no;
  return Sirve.sinDato;
}
