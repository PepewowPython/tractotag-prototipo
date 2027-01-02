import '../db/base_local.dart';
import '../idioma.dart';

/// Facturas de compra (CAM-29). Los datos son para el contador: Tractotag no envía nada a la DIAN.

/// Los tipos de soporte, con las llaves de tt.facturas_compra.tipo_soporte.
Map<String, String> get tiposSoporte => {
  'factura_electronica': tr('Factura electrónica'),
  'pos_electronico': tr('POS electrónico'),
  'documento_soporte': tr('Documento soporte'),
  'cuenta_de_cobro': tr('Cuenta de cobro'),
  'ninguno': tr('Sin soporte'),
};

/// Cómo se pagó, con las llaves de tt.facturas_compra.forma_pago.
Map<String, String> get formasPago => {
  'efectivo': tr('Efectivo'),
  'transferencia': tr('Transferencia'),
  'tarjeta': tr('Tarjeta'),
  'cheque': tr('Cheque'),
  'credito': tr('A crédito'),
};

/// Tipo de documento del proveedor, para la exógena.
Map<String, String> get documentosDeTercero => {
  'nit': tr('NIT'),
  'cedula': tr('Cédula'),
  'cedula_extranjeria': tr('Cédula de extranjería'),
  'pasaporte': tr('Pasaporte'),
  'otro': tr('Otro'),
};

/// La UVT de cada año. Es la misma tabla tt.uvt del servidor: si se agrega un año allá, se agrega aquí.
const uvtPorAno = {2026: 52374, 2027: 55673};

/// Un pago individual en efectivo desde 100 UVT no se acepta como costo (artículo 771-5 del Estatuto Tributario).
/// Sin la UVT del año de la factura no se avisa: es mejor callar que dar un número inventado.
bool efectivoQueNoSeAcepta({required String? formaPago, required double? total, required String fecha}) {
  final uvt = uvtPorAno[DateTime.tryParse(fecha)?.year];
  return formaPago == 'efectivo' && total != null && uvt != null && total >= 100 * uvt;
}

/// La factura de un número escrito: la que ya existe del mismo proveedor con ese número, o una nueva. [cambio] es lo que hay
/// que guardar antes del repuesto o el gasto. Sin número, ninguna.
({String? id, CambioLocal? cambio}) facturaPara(
  String escrito, {
  required String? proveedorId,
  required String fecha,
  required List<LasFacturasResult> facturas,
}) {
  final numero = escrito.trim();
  if (numero.isEmpty) return (id: null, cambio: null);
  final conocida = facturas
      .where((f) => f.anuladoPor == null && f.proveedorId == proveedorId && f.numero.trim().toLowerCase() == numero.toLowerCase())
      .firstOrNull;
  if (conocida != null) return (id: conocida.id, cambio: null);
  final id = nuevoId();
  return (id: id, cambio: CambioLocal('facturas_compra', 'insert', id, {'numero': numero, 'fecha': fecha, 'proveedor_id': ?proveedorId}));
}

/// Lo que le falta a una factura para el contador: "sin tipo de soporte, sin IVA".
List<String> faltaEnFactura(LasFacturasResult f) => [
  if (f.proveedorId == null) tr('sin proveedor'),
  if (f.proveedorId != null && (f.nit ?? '').trim().isEmpty) tr('sin NIT del proveedor'),
  if (f.tipoSoporte == null) tr('sin tipo de soporte'),
  if (f.ivaCop == null) tr('sin IVA'),
  if (f.totalCop == null) tr('sin total'),
  if (f.formaPago == null) tr('sin forma de pago'),
];

/// Cuántas facturas vigentes hay, cuántas por completar y cuántas en efectivo desde 100 UVT.
class FaltaEnFacturas {
  FaltaEnFacturas(List<LasFacturasResult> todas)
    : vigentes = [
        for (final f in todas)
          if (f.anuladoPor == null) f,
      ] {
    porCompletar = vigentes.where((f) => faltaEnFactura(f).isNotEmpty).length;
    enEfectivo = vigentes.where((f) => efectivoQueNoSeAcepta(formaPago: f.formaPago, total: f.totalCop, fecha: f.fecha)).length;
  }

  final List<LasFacturasResult> vigentes;
  late final int porCompletar;
  late final int enEfectivo;
}
