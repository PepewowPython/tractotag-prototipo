import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/domain/precios.dart';

PrecioVisto _p({
  String tipo = 'LLA',
  String marca = 'X',
  String referencia = 'R1',
  String? proveedorId,
  String? proveedor,
  double precio = 100,
  DateTime? fecha,
  bool compra = false,
}) => (
  tipoPiezaId: tipo,
  marca: marca,
  referencia: referencia,
  proveedorId: proveedorId,
  proveedor: proveedor,
  precio: precio,
  fecha: fecha,
  compra: compra,
);

void main() {
  group('buscarPrecios', () {
    test('prioriza referencia exacta, luego la que empieza, luego la que contiene', () {
      final r = buscarPrecios(
        'AM8300',
        lista: [
          _p(marca: 'A', referencia: 'XX-AM8300-YY', precio: 10), // contiene
          _p(marca: 'B', referencia: 'AM8300-PLUS', precio: 999), // empieza por
          _p(marca: 'C', referencia: 'AM8300', precio: 500), // exacta (más cara que la que contiene)
          _p(marca: 'D', referencia: 'NOPE', precio: 1),
        ],
        compras: const [],
        tipos: {'LLA'},
      );
      expect(r.map((x) => x.referencia).toList(), ['AM8300', 'AM8300-PLUS', 'XX-AM8300-YY']);
    });

    test('dentro del mismo nivel de parecido ordena por precio', () {
      final r = buscarPrecios(
        '8300',
        lista: [
          _p(referencia: 'AM-8300-B', precio: 300),
          _p(referencia: 'AM-8300-A', precio: 100),
        ],
        compras: const [],
        tipos: {'LLA'},
      );
      expect(r.map((x) => x.precio).toList(), [100.0, 300.0]);
    });

    test('usa compra solo cuando la lista no tiene esa marca+referencia', () {
      final r = buscarPrecios(
        '8300',
        lista: [_p(marca: 'M', referencia: 'AM8300', precio: 200)],
        compras: [
          _p(marca: 'M', referencia: 'AM8300', precio: 50, compra: true), // misma ref: se omite
          _p(marca: 'M', referencia: 'AM8300-X', precio: 90, compra: true),
        ],
        tipos: {'LLA'},
      );
      expect(r.map((x) => x.precio).toList(), [90.0, 200.0]);
    });
  });

  group('sumarGastos', () {
    test('agrupa null y vacío como sin anotar (un solo grupo)', () {
      final filas = sumarGastos([
        (vehiculoId: 'v1', placa: 'AAA111', clase: 'Llanta', marca: null, proveedor: null, costo: 100.0),
        (vehiculoId: 'v1', placa: 'AAA111', clase: 'Llanta', marca: '', proveedor: '', costo: 50.0),
        (vehiculoId: 'v1', placa: 'AAA111', clase: 'Llanta', marca: 'M', proveedor: 'P', costo: 10.0),
      ], AgruparGasto.marca);
      // "M" (10) y sin anotar (150) => ordenado por costo desc
      expect(filas.length, 2);
      expect(filas[0].nombre, isNull);
      expect(filas[0].costo, 150.0);
      expect(filas[0].repuestos, 2);
      expect(filas[1].nombre, 'M');
    });
  });
}
