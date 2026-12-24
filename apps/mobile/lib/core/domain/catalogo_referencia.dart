import 'dart:convert';

/// Un modelo de tractocamión conocido. [suspension] y [combustible] solo vienen si una fuente del fabricante los dice.
class ModeloConocido {
  const ModeloConocido(this.marca, this.modelo, this.suspension, this.combustible);
  final String marca;
  final String modelo;
  final String? suspension;
  final String? combustible;

  static List<ModeloConocido> deJson(String texto) => [
    for (final m in (jsonDecode(texto) as List).cast<Map<String, dynamic>>())
      ModeloConocido(m['marca'] as String, m['modelo'] as String, m['suspension'] as String?, m['combustible'] as String?),
  ];
}

/// Un repuesto de la lista predeterminada (assets/catalogo/repuestos.json). Sin [referencia] es solo una marca conocida.
class RepuestoConocido {
  const RepuestoConocido(this.tipo, this.marca, this.referencia, this.para);

  /// El tipo de posición donde va: LLA, FIA, EMB…
  final String tipo;
  final String marca;
  final String? referencia;
  final String? para;

  static List<RepuestoConocido> deJson(String texto) => [
    for (final r in (jsonDecode(texto) as List).cast<Map<String, dynamic>>())
      RepuestoConocido(r['tipo'] as String, r['marca'] as String, r['referencia'] as String?, r['para'] as String?),
  ];
}
