import '../db/base_local.dart';
import '../idioma.dart';
import 'vencimientos.dart';

/// Con cuántos días de anticipación se avisa que un papel va a vencer.
const diasAvisoPapel = 30;

Map<String, String> get tiposPapel => {
  'soat': tr('SOAT'),
  'tecnomecanica': tr('Revisión técnico-mecánica'),
  'poliza': tr('Póliza'),
  'tarjeta_operacion': tr('Tarjeta de operación'),
  'otro': tr('Otro'),
};

String nombrePapel(PapelesResult p) => switch (p.tipo) {
  'licencia' => tr('Licencia de conducción'),
  'otro' => p.nombre!,
  _ => tiposPapel[p.tipo] ?? p.tipo,
};

int diasPara(String vence, DateTime hoy) {
  final f = DateTime.parse(vence);
  return DateTime.utc(f.year, f.month, f.day).difference(DateTime.utc(hoy.year, hoy.month, hoy.day)).inDays;
}

/// Sirve hasta el día en que vence, inclusive.
Estado estadoPapel(String vence, DateTime hoy) => switch (diasPara(vence, hoy)) {
  < 0 => Estado.rojo,
  <= diasAvisoPapel => Estado.amarillo,
  _ => Estado.verde,
};

String cuandoVence(String vence, DateTime hoy) {
  final f = fechaCorta(DateTime.parse(vence));
  return switch (diasPara(vence, hoy)) {
    0 => tr('Vence hoy'),
    1 => tr('Vence mañana'),
    -1 => tr('Venció ayer'),
    final d when d < 0 => tr('Venció hace {0} días, el {1}', [-d, f]),
    final d when d <= diasAvisoPapel => tr('Vence en {0} días, el {1}', [d, f]),
    _ => tr('Vence el {0}', [f]),
  };
}

Map<String, String> get categoriasGasto => {
  'mano_de_obra': tr('Mano de obra'),
  'taller': tr('Taller externo'),
  'grua': tr('Grúa'),
  'tramites': tr('Trámites'),
  'otro': tr('Otro'),
};

Map<String, String> get estadosCompra => {
  'pendiente': tr('Por aprobar'),
  'aprobada': tr('Aprobada'),
  'rechazada': tr('Rechazada'),
  'comprada': tr('Comprada'),
};

/// Lo que se gastó en un mes (RN-20): los repuestos que se pusieron, a su precio, más los gastos que no se anularon.
class GastoDelMes {
  GastoDelMes(DateTime mes, Iterable<RepuestosPuestosResult> puestos, Iterable<PagosResult> pagos) {
    bool es(DateTime f) => f.year == mes.year && f.month == mes.month;
    void sumar(String? placa, num valor) => _porVehiculo[placa] = (_porVehiculo[placa] ?? 0) + valor;
    for (final p in puestos) {
      if (p.desde == null || !es(DateTime.parse(p.desde!).toLocal())) continue;
      if (p.costoCop == null) {
        sinPrecio++;
      } else {
        repuestos += p.costoCop!;
        sumar(p.placa, p.costoCop!);
      }
    }
    for (final g in pagos) {
      if (g.anuladoPor != null || !es(DateTime.parse(g.fecha))) continue;
      otros += g.valorCop;
      sumar(g.placa, g.valorCop);
    }
  }

  num repuestos = 0;
  num otros = 0;

  /// Cuántos repuestos no entraron en la cuenta porque nadie les puso precio.
  int sinPrecio = 0;
  final _porVehiculo = <String?, num>{};

  num get total => repuestos + otros;

  /// De mayor a menor. La placa null es lo que no es de un vehículo.
  List<(String?, num)> get porVehiculo =>
      [for (final MapEntry(:key, :value) in _porVehiculo.entries) (key, value)]..sort((a, b) => b.$2.compareTo(a.$2));
}

DateTime mesAnterior(DateTime f) => DateTime(f.year, f.month - 1);

/// Un cambio de la bitácora, como lo entrega el servidor (RF-60).
class Hecho {
  Hecho.deJson(Map<String, dynamic> j)
    : en = DateTime.parse(j['en'] as String).toLocal(),
      tabla = j['tabla'] as String,
      nuevo = j['operacion'] == 'INSERT',
      quien = j['quien'] as String?,
      placa = j['placa'] as String?,
      que = j['que'] as String?,
      cambios = [
        for (final c in (j['cambios'] as List).cast<Map<String, dynamic>>())
          (campo: c['campo'] as String, antes: c['antes'] as String?, despues: c['despues'] as String?),
      ];

  final DateTime en;
  final String tabla;
  final bool nuevo;
  final String? quien;
  final String? placa;
  final String? que;
  final List<({String campo, String? antes, String? despues})> cambios;
}

typedef PaginaDeHechos = ({List<Hecho> hechos, String? siguiente});

/// Lo que le falta a la lista de compras para el contador (RF-62), contado como en el reporte del servidor.
class FaltaEnCompras {
  FaltaEnCompras(List<CompraParaContador> compras)
    : total = compras.length,
      sinFactura = compras.where((c) => c.factura.isEmpty).length,
      sinNit = compras.where((c) => c.nit.isEmpty).length,
      sinPrecio = compras.where((c) => c.costoCop == null).length,
      incompletas = [
        for (final c in compras)
          if (c.factura.isEmpty || c.nit.isEmpty || c.costoCop == null) c,
      ];

  final int total;
  final int sinFactura;
  final int sinNit;
  final int sinPrecio;

  /// Las que tienen algo por completar, la más reciente primero.
  final List<CompraParaContador> incompletas;

  bool get completa => incompletas.isEmpty;

  /// "sin factura, sin NIT": lo que le falta a una compra.
  static String deUna(CompraParaContador c) => [
    if (c.factura.isEmpty) tr('sin factura'),
    if (c.nit.isEmpty) tr('sin NIT del proveedor'),
    if (c.costoCop == null) tr('sin precio'),
  ].join(', ');
}
