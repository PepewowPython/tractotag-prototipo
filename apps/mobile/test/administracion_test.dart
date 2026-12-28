import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/avisos/avisos.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/domain/administracion.dart';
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
            {'id': 'tec', 'nombre': 'Camila', 'rol': 'tecnico', 'activo': true},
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
        'Compra por aprobar | Compresor, Camila',
      ]);
      expect(await revisar('administrador', 'adm'), isEmpty);
      expect(await revisar('tecnico', 'tec'), isEmpty, reason: 'el técnico no recibe avisos de papeles');
      await llega(compra('rechazada', respuesta: 'Muy caro'));
      expect(await revisar('tecnico', 'tec'), ['Compra rechazada | Compresor. Muy caro']);
    });
  });
}
