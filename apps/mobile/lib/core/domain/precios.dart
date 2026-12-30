/// Lo que vale una referencia: lo que cobra un proveedor, o lo que se pagó la última vez.
typedef PrecioVisto = ({
  String tipoPiezaId,
  String marca,
  String referencia,
  String? proveedorId,
  String? proveedor,
  double precio,
  DateTime? fecha,
  bool compra,
});

/// "LF 14000-NN" y "lf14000nn" son la misma referencia.
String llaveReferencia(String s) => s.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

/// Los precios de la referencia escrita, del más parecido al menos, y dentro de eso del más barato al más caro.
/// Las compras solo salen si la lista no tiene esa referencia.
List<PrecioVisto> buscarPrecios(
  String escrito, {
  required Iterable<PrecioVisto> lista,
  required Iterable<PrecioVisto> compras,
  required Set<String> tipos,
}) {
  final llave = llaveReferencia(escrito);
  if (llave.length < 2) return const [];
  bool sirve(PrecioVisto p) => tipos.contains(p.tipoPiezaId) && llaveReferencia(p.referencia).contains(llave);
  String cual(PrecioVisto p) => '${llaveReferencia(p.marca)}/${llaveReferencia(p.referencia)}';
  int parecido(PrecioVisto p) {
    final ref = llaveReferencia(p.referencia);
    if (ref == llave) return 0; // exacta
    if (ref.startsWith(llave)) return 1; // empieza por lo escrito
    return 2; // lo contiene en otra parte
  }

  final enLista = lista.where(sirve).toList();
  final conocidas = enLista.map(cual).toSet();
  final ultimas = <String, PrecioVisto>{};
  for (final c in compras.where(sirve).where((c) => !conocidas.contains(cual(c)))) {
    final otra = ultimas[cual(c)];
    if (otra == null || (c.fecha != null && (otra.fecha == null || c.fecha!.isAfter(otra.fecha!)))) ultimas[cual(c)] = c;
  }
  return [...enLista, ...ultimas.values]..sort((a, b) {
    final p = parecido(a).compareTo(parecido(b));
    if (p != 0) return p;
    return a.precio.compareTo(b.precio);
  });
}

typedef Gasto = ({String vehiculoId, String placa, String clase, String? marca, String? proveedor, double? costo});
typedef SumaGasto = ({String? nombre, String? vehiculoId, double costo, int repuestos, int sinPrecio});

enum AgruparGasto { vehiculo, clase, marca, proveedor }

/// Lo gastado por grupo, del que más costó al que menos.
List<SumaGasto> sumarGastos(Iterable<Gasto> gastos, AgruparGasto por) {
  final grupos = <String, SumaGasto>{};
  for (final g in gastos) {
    final nombre = switch (por) {
      AgruparGasto.vehiculo => g.placa,
      AgruparGasto.clase => g.clase,
      AgruparGasto.marca => g.marca,
      AgruparGasto.proveedor => g.proveedor,
    };
    final clave = nombre?.trim() ?? '';
    final s = grupos[clave];
    grupos[clave] = (
      nombre: clave.isEmpty ? null : clave, // null = "sin anotar" en la UI
      vehiculoId: por == AgruparGasto.vehiculo ? g.vehiculoId : null,
      costo: (s?.costo ?? 0) + (g.costo ?? 0),
      repuestos: (s?.repuestos ?? 0) + 1,
      sinPrecio: (s?.sinPrecio ?? 0) + (g.costo == null ? 1 : 0),
    );
  }
  return grupos.values.toList()..sort((a, b) {
    final c = b.costo.compareTo(a.costo);
    if (c != 0) return c;
    return (a.nombre ?? '').compareTo(b.nombre ?? '');
  });
}
