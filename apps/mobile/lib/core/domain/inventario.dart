import 'dart:convert';
import 'dart:math';

import '../db/base_local.dart';

/// Por qué falta un repuesto. Se guarda así, en español: es lo que sale en el reporte.
const motivosFaltante = ['Se perdió', 'Se dañó o ya no sirve', 'Se usó y no se registró', 'Otro'];

/// Lo que se cuenta junto: la misma clase, marca y referencia (RF-63).
class Renglon {
  Renglon(this.clave, this.piezas);
  final String clave;
  final List<EnBodegaResult> piezas;

  String get clase => piezas.first.clase;
  String? get marca => piezas.first.marca?.trim();
  String? get referencia => piezas.first.referencia?.trim();
  int get esperada => piezas.length;
  Iterable<EnBodegaResult> get conCodigo => piezas.where((p) => (p.codigo ?? '').trim().isNotEmpty);

  int faltantes(int contada) => max(esperada - contada, 0);

  /// Hay que decir cuáles faltan: son unos sí y otros no, y se distinguen por su código.
  bool preguntaCuales(int contada) => contada > 0 && faltantes(contada) > 0 && conCodigo.isNotEmpty;

  /// Las piezas que faltan. null si todavía no se sabe cuáles.
  List<String>? cuales(int contada, List<String> elegidas) {
    final n = faltantes(contada);
    if (n == 0) return const [];
    if (n == esperada) return [for (final p in piezas) p.id];
    final faltan = [
      for (final p in conCodigo)
        if (elegidas.contains(p.id)) p.id,
    ];
    // Las que no tienen código son iguales entre sí: salen las más viejas.
    final sinCodigo = piezas.where((p) => (p.codigo ?? '').trim().isEmpty).map((p) => p.id);
    faltan.addAll(sinCodigo.take(max(n - faltan.length, 0)));
    return faltan.length == n ? faltan : null;
  }
}

List<Renglon> renglones(Iterable<EnBodegaResult> piezas) {
  final r = <String, Renglon>{};
  for (final p in piezas) {
    final clave = [
      p.tipoPiezaId,
      for (final x in [p.marca, p.referencia]) (x ?? '').trim().toUpperCase(),
    ].join('|');
    (r[clave] ??= Renglon(clave, [])).piezas.add(p);
  }
  return r.values.toList();
}

/// Qué le falta a un renglón para poder terminar.
enum Pendiente { contar, motivo, cuales }

Pendiente? pendienteDe(Renglon r, ConteoData? c) {
  if (c == null) return Pendiente.contar;
  if (r.cuales(c.contada, leerIds(c.faltan)) == null) return Pendiente.cuales;
  return r.faltantes(c.contada) > 0 && c.motivo == null ? Pendiente.motivo : null;
}

List<String> leerIds(String json) => (jsonDecode(json) as List).cast<String>();

/// Un renglón de un inventario terminado, como queda en inventarios.lineas.
class LineaContada {
  LineaContada.deJson(Map<String, dynamic> j)
    : tipoPiezaId = j['tipo_pieza_id'] as String?,
      clase = j['clase'] as String,
      marca = j['marca'] as String?,
      referencia = j['referencia'] as String?,
      codigo = j['codigo'] as String?,
      esperada = j['esperada'] as int,
      contada = j['contada'] as int,
      valor = (j['valor'] as num?) ?? 0,
      sinPrecio = (j['sin_precio'] as int?) ?? 0,
      motivo = j['motivo'] as String?,
      faltan = ((j['faltan'] as List?) ?? const []).cast<String>();

  /// El valor es el de lo que sí está. Lo que sobra no tiene precio conocido y no suma.
  factory LineaContada.de(Renglon r, ConteoData c) {
    final faltan = r.cuales(c.contada, leerIds(c.faltan))!;
    final estan = r.piezas.where((p) => !faltan.contains(p.id));
    return LineaContada.deJson({
      'tipo_pieza_id': r.piezas.first.tipoPiezaId,
      'clase': r.clase,
      'marca': r.marca,
      'referencia': r.referencia,
      'codigo': r.conCodigo.isEmpty ? null : r.conCodigo.map((p) => p.codigo!.trim()).join(', '),
      'esperada': r.esperada,
      'contada': c.contada,
      'valor': estan.fold<double>(0, (n, p) => n + (p.costoCop ?? 0)),
      'sin_precio': estan.where((p) => p.costoCop == null).length,
      'motivo': faltan.isEmpty ? null : c.motivo,
      'faltan': faltan,
    });
  }

  static List<LineaContada> leer(String json) => [for (final l in jsonDecode(json) as List) LineaContada.deJson(l as Map<String, dynamic>)];

  final String? tipoPiezaId;
  final String clase;
  final String? marca;
  final String? referencia;
  final String? codigo;
  final int esperada;
  final int contada;
  final num valor;
  final int sinPrecio;
  final String? motivo;
  final List<String> faltan;

  int get diferencia => contada - esperada;

  Map<String, Object?> get json => {
    'tipo_pieza_id': tipoPiezaId,
    'clase': clase,
    'marca': marca,
    'referencia': referencia,
    'codigo': codigo,
    'esperada': esperada,
    'contada': contada,
    'valor': valor,
    'sin_precio': sinPrecio,
    'motivo': motivo,
    'faltan': faltan,
  };
}

/// Cuántos faltan, cuántos sobran y cuánto vale lo contado.
({int faltan, int sobran, num valor}) sumarInventario(Iterable<LineaContada> lineas) => (
  faltan: lineas.fold(0, (n, l) => n + max(-l.diferencia, 0)),
  sobran: lineas.fold(0, (n, l) => n + max(l.diferencia, 0)),
  valor: lineas.fold<num>(0, (n, l) => n + l.valor),
);
