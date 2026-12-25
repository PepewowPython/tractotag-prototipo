/// Cómo va el pago de la cuenta (RF-44), como lo dice el servidor.
enum EstadoPago { prueba, alDia, porPagar, limitada }

typedef LineaCobro = ({String concepto, int cantidad, int precio, int valor});
typedef Cobro = ({DateTime mes, int valor, List<LineaCobro> lineas});
typedef Pago = ({DateTime recibido, int valor, String medio, String referencia});

class Cuenta {
  const Cuenta({
    required this.estado,
    this.pagarHasta,
    this.pruebaHasta,
    this.primerCobro,
    this.debe,
    this.anoHasta,
    this.cobros = const [],
    this.pagos = const [],
  });

  /// null si el servidor no cobra, o si dice algo que esta versión no conoce.
  static Cuenta? deJson(Map<String, dynamic> j) {
    final estado = const {
      'prueba': EstadoPago.prueba,
      'al_dia': EstadoPago.alDia,
      'por_pagar': EstadoPago.porPagar,
      'limitada': EstadoPago.limitada,
    }[j['estado']];
    if (j['cobra'] != true || estado == null) return null;
    int n(Object? x) => (x! as num).toInt();
    DateTime? fecha(Object? x) => x == null ? null : DateTime.parse((x as String).substring(0, 10));
    List<Map<String, dynamic>> lista(Object? x) => [for (final y in x as List? ?? const []) (y as Map).cast()];
    return Cuenta(
      estado: estado,
      pagarHasta: fecha(j['pagar_hasta']),
      pruebaHasta: fecha(j['prueba_hasta']),
      primerCobro: fecha(j['primer_cobro']),
      debe: j['debe'] == null ? null : n(j['debe']),
      anoHasta: fecha(j['ano_hasta']),
      cobros: [
        for (final c in lista(j['cobros']))
          (
            mes: fecha(c['mes'])!,
            valor: n(c['valor']),
            lineas: [
              for (final l in lista(c['lineas']))
                (concepto: l['concepto'] as String, cantidad: n(l['cantidad']), precio: n(l['precio']), valor: n(l['valor'])),
            ],
          ),
      ],
      pagos: [
        for (final p in lista(j['pagos']))
          (recibido: fecha(p['recibido_el'])!, valor: n(p['valor']), medio: p['medio'] as String, referencia: p['referencia'] as String),
      ],
    );
  }

  final EstadoPago estado;
  final DateTime? pagarHasta;

  // Lo que sigue solo lo recibe quien paga: el administrador o el dueño del plan individual.
  final DateTime? pruebaHasta;
  final DateTime? primerCobro;
  final int? debe;
  final DateTime? anoHasta;
  final List<Cobro> cobros;
  final List<Pago> pagos;

  bool get limitada => estado == EstadoPago.limitada;
  bool get veValores => debe != null;
}
