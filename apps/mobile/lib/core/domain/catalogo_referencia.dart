import 'dart:convert';

import 'ficha_tecnica.dart' show ParaCual;

/// Un modelo de vehículo conocido. [suspension] y [combustible] solo vienen si una fuente del fabricante los dice.
class ModeloConocido {
  const ModeloConocido(this.tipo, this.marca, this.modelo, this.suspension, this.combustible, this.frenos);
  final String tipo;
  final String marca;
  final String modelo;
  final String? suspension;
  final String? combustible;
  final String? frenos;

  static List<ModeloConocido> deJson(String texto) => [
    for (final m in (jsonDecode(texto) as List).cast<Map<String, dynamic>>())
      ModeloConocido(
        m['tipo'] as String,
        m['marca'] as String,
        m['modelo'] as String,
        m['suspension'] as String?,
        m['combustible'] as String?,
        m['frenos'] as String?,
      ),
  ];
}

/// Un repuesto de la lista predeterminada (assets/catalogo/repuestos.json). Sin [referencia] es solo una marca conocida.
class RepuestoConocido {
  const RepuestoConocido(
    this.tipo,
    this.marca,
    this.referencia,
    this.para, {
    this.motores = const [],
    this.modelos = const [],
    this.tipos = const [],
  });

  /// El tipo de posición donde va: LLA, FIA, EMB…
  final String tipo;
  final String marca;
  final String? referencia;
  final String? para;

  /// A qué motores, modelos o tipos de vehículo les sirve. Todo vacío: la fuente no lo dice.
  final List<String> motores;
  final List<ParaCual> modelos;
  final List<String> tipos;

  static List<RepuestoConocido> deJson(String texto) => [
    for (final r in (jsonDecode(texto) as List).cast<Map<String, dynamic>>())
      RepuestoConocido(
        r['tipo'] as String,
        r['marca'] as String,
        r['referencia'] as String?,
        r['para'] as String?,
        motores: (r['motores'] as List? ?? const []).cast(),
        modelos: ParaCual.lista(r['modelos']),
        tipos: (r['tipos'] as List? ?? const []).cast(),
      ),
  ];
}
