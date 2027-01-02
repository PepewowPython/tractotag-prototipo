import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/avisos/avisos.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/domain/administracion.dart';
import 'package:tractotag/core/domain/facturas.dart';
import 'package:tractotag/core/domain/vencimientos.dart';

void main() {
  final hoy = DateTime(2026, 12, 28, 23);

  test('un papel sirve hasta el día en que vence y avisa 30 días antes', () {
    expect(estadoPapel('2026-12-27', hoy), Estado.rojo);
    expect(estadoPapel('2026-12-28', hoy), Estado.amarillo);
    expect(estadoPapel('2027-01-27', hoy), Estado.amarillo);
    expect(estadoPapel('2027-01-28', hoy), Estado.verde);
    expect(cuandoVence('2026-12-28', hoy), 'Vence hoy');
    expect(cuandoVence('2026-12-20', hoy), 'Venció hace 8 días, el 20/12/2026');
    expect(mesAnterior(DateTime(2027)), DateTime(2026, 12));
  });

  group('con la base del celular', () {
    late BaseLocal b;
    setUp(() async {
      b = BaseLocal(NativeDatabase.memory());
      await b.aplicarPagina(
        {
          'vehiculos': [
            {'id': 'v1', 'tipo': 'tractocamion', 'placa': 'TTA001', 'activo': true},
            {'id': 'v2', 'tipo': 'camion', 'placa': 'CMA110', 'activo': true},
            {'id': 'v3', 'tipo': 'camion', 'placa': 'VIEJO1', 'activo': false},
          ],
          'posiciones': [
            for (final v in ['v1', 'v2'])
              {'id': 'p-$v', 'vehiculo_id': v, 'codigo': 'X', 'nombre': 'Llanta', 'sistema': 'ruedas', 'tipo': 'LLA', 'activo': true},
          ],
          'usuarios': [
            {'id': 'con', 'nombre': 'Hernán', 'rol': 'conductor', 'activo': true},
            {'id': 'tec', 'nombre': 'Nubia', 'rol': 'tecnico', 'activo': true},
          ],
          'tipos_pieza': [
            {'id': 't1', 'codigo': 'LLA', 'nombre': 'Llanta', 'sistema': 'ruedas', 'activo': true, 'minimo_bodega': 2},
            {'id': 't2', 'codigo': 'FIL', 'nombre': 'Filtro', 'sistema': 'motor', 'activo': true},
          ],
          'piezas': [
            {'id': 'a', 'tipo_pieza_id': 't1', 'costo_cop': 1000, 'estado': 'instalada'},
            {'id': 'b', 'tipo_pieza_id': 't1', 'estado': 'instalada'},
            {'id': 'c', 'tipo_pieza_id': 't1', 'costo_cop': 700, 'estado': 'en_bodega'},
          ],
          'instalaciones': [
            // La misma llanta pasó de un vehículo a otro: cuenta una vez, en noviembre y en el primero.
            {
              'id': 'i1',
              'pieza_id': 'a',
              'posicion_id': 'p-v1',
              'desde': '2026-11-10T15:00:00Z',
              'km_desde': 1,
              'hasta': '2026-12-05T15:00:00Z',
            },
            {'id': 'i2', 'pieza_id': 'a', 'posicion_id': 'p-v2', 'desde': '2026-12-05T15:00:00Z', 'km_desde': 1},
            {'id': 'i3', 'pieza_id': 'b', 'posicion_id': 'p-v1', 'desde': '2026-12-06T15:00:00Z', 'km_desde': 1},
          ],
          'gastos': [
            {'id': 'g1', 'vehiculo_id': 'v2', 'categoria': 'grua', 'valor_cop': 500, 'fecha': '2026-12-01'},
            {'id': 'g2', 'categoria': 'otro', 'valor_cop': 300, 'fecha': '2026-12-31'},
            {
              'id': 'g3',
              'vehiculo_id': 'v1',
              'categoria': 'otro',
              'valor_cop': 9999,
              'fecha': '2026-12-02',
              'anulado_por': 'x',
              'motivo_anulacion': 'mal',
            },
          ],
        },
        1,
        ultima: true,
        dispositivoId: 'd',
      );
    });
    tearDown(() => b.close());

    test('RN-20: el gasto del mes cuenta cada repuesto una vez y no los gastos anulados', () async {
      final (puestos, pagos) = (await b.repuestosPuestos().get(), await b.pagos().get());
      final dic = GastoDelMes(hoy, puestos, pagos);
      expect((dic.repuestos, dic.otros, dic.sinPrecio), (0, 800, 1));
      expect(dic.porVehiculo, [('CMA110', 500), (null, 300)]);
      final nov = GastoDelMes(mesAnterior(hoy), puestos, pagos);
      expect((nov.total, nov.porVehiculo.single), (1000, ('TTA001', 1000.0)));
    });

    test('la bodega muestra lo que hay y las clases con mínimo', () async {
      final i = (await b.inventario().get()).single;
      expect((i.nombre, i.hay, i.minimoBodega, i.costo), ('Llanta', 1, 2, 700));
    });

    test('RF-62: la lista para el contador dice qué le falta a cada compra, como el reporte', () async {
      await b.aplicarPagina(
        {
          'proveedores': [
            {'id': 'pr1', 'nombre': 'Llantas La Muestra', 'nit': '900123456-7'},
            {'id': 'pr2', 'nombre': 'Repuestos Sin NIT'},
          ],
          'piezas': [
            // Completa.
            {'id': 'k1', 'tipo_pieza_id': 't1', 'proveedor_id': 'pr1', 'factura': 'FE-1', 'costo_cop': 900, 'fecha_compra': '2026-12-20'},
            // Sin NIT ni precio; la factura con espacios cuenta como vacía.
            {'id': 'k2', 'tipo_pieza_id': 't2', 'proveedor_id': 'pr2', 'factura': '  ', 'fecha_compra': '2026-12-10'},
            // Antes del período: no entra.
            {'id': 'k3', 'tipo_pieza_id': 't1', 'proveedor_id': 'pr1', 'costo_cop': 100, 'fecha_compra': '2026-10-01'},
            // Con precio y sin fecha: no sale en la lista y se cuenta aparte.
            {'id': 'k4', 'tipo_pieza_id': 't1', 'costo_cop': 100},
          ],
        },
        2,
        ultima: true,
        dispositivoId: 'd',
      );
      final compras = await b.comprasDesde('2026-11-28').get();
      expect([for (final c in compras) c.id], ['k1', 'k2']);
      final falta = FaltaEnCompras(compras);
      expect((falta.total, falta.sinFactura, falta.sinNit, falta.sinPrecio, falta.completa), (2, 1, 1, 1, false));
      expect(falta.incompletas.single.id, 'k2');
      expect(FaltaEnCompras.deUna(falta.incompletas.single), 'sin factura, sin NIT del proveedor, sin precio');
      // 'a' y 'c' de la base inicial tienen precio y no fecha, igual que k4.
      expect(await b.sinFechaDeCompra().getSingle(), 3);
      expect(FaltaEnCompras(const []).completa, isTrue);
    });

    test('CAM-29: el número de factura reusa la del mismo proveedor y dice qué le falta a cada una', () async {
      await b.aplicarPagina(
        {
          'proveedores': [
            {'id': 'pr1', 'nombre': 'Llantas La Muestra', 'nit': '900123456-7'},
            {'id': 'pr2', 'nombre': 'Repuestos Sin NIT'},
          ],
          'facturas_compra': [
            {
              'id': 'f1',
              'proveedor_id': 'pr1',
              'numero': 'FE-10',
              'fecha': '2027-01-02',
              'tipo_soporte': 'factura_electronica',
              'subtotal_cop': 100000,
              'iva_cop': 19000,
              'total_cop': 119000,
              'forma_pago': 'transferencia',
            },
            {'id': 'f2', 'proveedor_id': 'pr2', 'numero': 'A-1', 'fecha': '2027-01-02', 'total_cop': 6000000, 'forma_pago': 'efectivo'},
            {
              'id': 'f3',
              'proveedor_id': 'pr1',
              'numero': 'FE-9',
              'fecha': '2027-01-01',
              'anulado_por': 'u1',
              'motivo_anulacion': 'Repetida',
            },
          ],
          'piezas': [
            {
              'id': 'k1',
              'tipo_pieza_id': 't1',
              'proveedor_id': 'pr1',
              'factura_compra_id': 'f1',
              'costo_cop': 60000,
              'fecha_compra': '2027-01-02',
            },
          ],
          'gastos': [
            {
              'id': 'g1',
              'categoria': 'mano_de_obra',
              'valor_cop': 40000,
              'fecha': '2027-01-02',
              'proveedor_id': 'pr1',
              'factura_compra_id': 'f1',
            },
          ],
        },
        3,
        ultima: true,
        dispositivoId: 'd',
      );
      final facturas = await b.lasFacturas().get();
      expect([for (final f in facturas) f.id], ['f2', 'f1', 'f3'], reason: 'la más reciente primero y las anuladas al final');
      final f1 = facturas.firstWhere((f) => f.id == 'f1');
      expect((f1.repuestos, f1.valorRepuestos, f1.gastos, f1.valorGastos, f1.proveedor), (1, 60000, 1, 40000, 'Llantas La Muestra'));
      expect([for (final l in await b.loDeLaFactura('f1').get()) (l.que, l.valor)], [('repuesto', 60000), ('gasto', 40000)]);
      expect((await b.comprasDesde('2027-01-01').get()).single.factura, 'FE-10', reason: 'el número sale de la factura');

      // El mismo número del mismo proveedor es la misma factura, sin importar mayúsculas; de otro proveedor, otra.
      expect(facturaPara(' fe-10 ', proveedorId: 'pr1', fecha: '2027-01-02', facturas: facturas), (id: 'f1', cambio: null));
      final otra = facturaPara('FE-10', proveedorId: 'pr2', fecha: '2027-01-03', facturas: facturas);
      expect((otra.cambio?.tabla, otra.cambio?.operacion), ('facturas_compra', 'insert'));
      expect(otra.cambio?.datos, {'numero': 'FE-10', 'fecha': '2027-01-03', 'proveedor_id': 'pr2'});
      expect(otra.id, otra.cambio?.id);
      // Una anulada no se reusa, y sin número no hay factura.
      expect(facturaPara('FE-9', proveedorId: 'pr1', fecha: '2027-01-02', facturas: facturas).cambio, isNotNull);
      expect(facturaPara('  ', proveedorId: 'pr1', fecha: '2027-01-02', facturas: facturas), (id: null, cambio: null));

      expect(faltaEnFactura(f1), isEmpty);
      final f2 = facturas.firstWhere((f) => f.id == 'f2');
      expect(faltaEnFactura(f2), ['sin NIT del proveedor', 'sin tipo de soporte', 'sin IVA']);
      final falta = FaltaEnFacturas(facturas);
      expect((falta.vigentes.length, falta.porCompletar, falta.enEfectivo), (2, 1, 1));
    });

    test('CAM-29: un pago en efectivo desde 100 UVT del año de la factura no se acepta como costo', () {
      bool efectivo(double total, String fecha, [String pago = 'efectivo']) =>
          efectivoQueNoSeAcepta(formaPago: pago, total: total, fecha: fecha);
      expect(efectivo(5567300, '2027-03-01'), isTrue);
      expect(efectivo(5567299, '2027-03-01'), isFalse);
      expect(efectivo(5237400, '2026-12-31'), isTrue, reason: 'con la UVT de 2026');
      expect(efectivo(9999999, '2027-03-01', 'transferencia'), isFalse);
      expect(efectivo(9999999, '2031-01-01'), isFalse, reason: 'sin la UVT de ese año no se inventa el aviso');
    });

    test('avisa una vez de cada papel y de cada compra, a quien le toca', () async {
      Future<List<String>> revisar(String rol, String yo) async => [
        for (final n in await revisarNoticias(b, usuarioId: yo, rol: rol, ahora: hoy)) '${n.titulo} | ${n.texto}',
      ];
      Future<void> llega(Map<String, Object?> x) => b.aplicarPagina(x, 2, ultima: true, dispositivoId: 'd');
      Map<String, Object?> compra(String estado, {String? respuesta}) => {
        'solicitudes': [
          {
            'id': 's1',
            'descripcion': 'Compresor',
            'estado': estado,
            'pedido_por': 'tec',
            'creado_en': '2026-12-28T10:00:00Z',
            'respuesta': respuesta,
            if (respuesta != null) 'respondida_por': 'adm',
          },
        ],
      };
      expect(await revisar('administrador', 'adm'), isEmpty);
      await llega({
        'documentos': [
          {'id': 'd1', 'vehiculo_id': 'v1', 'tipo': 'soat', 'vence': '2027-01-07', 'activo': true},
          {'id': 'd2', 'usuario_id': 'con', 'tipo': 'licencia', 'vence': '2026-12-20', 'activo': true},
          {'id': 'd3', 'vehiculo_id': 'v3', 'tipo': 'soat', 'vence': '2026-12-20', 'activo': true},
          {'id': 'd4', 'vehiculo_id': 'v2', 'tipo': 'soat', 'vence': '2028-12-20', 'activo': true},
        ],
        ...compra('pendiente'),
      });
      expect(await revisar('administrador', 'adm'), [
        'Licencia de conducción | Hernán. Venció hace 8 días, el 20/12/2026',
        'SOAT | TTA 001. Vence en 10 días, el 7/1/2027',
        'Compra por aprobar | Compresor, Nubia',
      ]);
      expect(await revisar('administrador', 'adm'), isEmpty);
      expect(await revisar('tecnico', 'tec'), isEmpty, reason: 'el técnico no recibe avisos de papeles');
      await llega(compra('rechazada', respuesta: 'Muy caro'));
      expect(await revisar('tecnico', 'tec'), ['Compra rechazada | Compresor. Muy caro']);
    });
  });
}
