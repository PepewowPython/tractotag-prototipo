import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/domain/vencimientos.dart';
import 'package:tractotag/core/idioma.dart';
import 'package:tractotag/features/vehiculo/avisos_cambios.dart';

/// CAM-31: qué se avisa sobre el dibujo cuando cambia algo del vehículo.
void main() {
  tearDown(() => idiomaActual = Idioma.es);

  CambiosDeResult cambio(String id, {String tipo = 'cambio_pieza', String? resultado, bool visto = false, String? tarea}) =>
      CambiosDeResult(
        id: id,
        tipo: tipo,
        resultado: resultado,
        realizadoEn: '2027-01-02T15:30:00Z',
        posicion: 'Grapas en U, eje 2, lado izquierdo',
        dibujada: 'T2-I-BAL',
        tarea: tarea,
        quien: 'Marta Ruiz',
        visto: visto,
      );

  test('la primera vez solo se avisa el último', () {
    final avisos = avisosDe([cambio('c3'), cambio('c2'), cambio('c1')], primeraVez: true);
    expect(avisos.map((a) => a.id), ['c3']);
  });

  test('después, solo lo nuevo, del más viejo al más nuevo', () {
    final avisos = avisosDe([cambio('c4'), cambio('c3'), cambio('c2', visto: true), cambio('c1', visto: true)], primeraVez: false);
    expect(avisos.map((a) => a.id), ['c3', 'c4']);
    expect(avisosDe([cambio('c4'), cambio('c3')], primeraVez: false, yaVistos: {'c3'}).map((a) => a.id), ['c4']);
    expect(avisosDe([cambio('c1', visto: true)], primeraVez: false), isEmpty);
  });

  test('más de cinco: los cinco más nuevos de a uno y uno que cuenta el resto', () {
    final avisos = avisosDe([for (var i = 8; i > 0; i--) cambio('c$i')], primeraVez: false);
    expect(avisos.map((a) => a.id), ['c4', 'c5', 'c6', 'c7', 'c8', 'mas:c8']);
    expect(avisos.last.texto, 'Y 3 cambios más');
    expect(avisos.last.dibujada, isNull);
    expect(avisosDe([for (var i = 6; i > 0; i--) cambio('c$i')], primeraVez: false).last.texto, 'Y 1 cambio más');
  });

  test('el texto dice qué se hizo, dónde, quién y si pasó', () {
    final grapas = AvisoCambio.de(cambio('c1'));
    expect(grapas.texto, 'Se cambió: Grapas en U, eje 2, lado izquierdo');
    expect(grapas.detalle, startsWith('Marta Ruiz, '));
    expect(grapas.dibujada, 'T2-I-BAL');
    expect(grapas.estado, Estado.verde);
    final mala = AvisoCambio.de(cambio('c2', tipo: 'inspeccion', resultado: 'rechazado'));
    expect(mala.texto, 'Revisado, no pasó: Grapas en U, eje 2, lado izquierdo');
    expect(mala.estado, Estado.rojo);
    expect(AvisoCambio.de(cambio('c3', tipo: 'inspeccion', resultado: 'observacion')).estado, Estado.amarillo);
    expect(
      AvisoCambio.de(cambio('c4', tipo: 'tarea', resultado: 'aprobado', tarea: 'Requinteo de grapas')).texto,
      'Hecho: Requinteo de grapas, Grapas en U, eje 2, lado izquierdo',
    );
    // El texto se arma al mostrarlo: si cambian el idioma con el aviso en pantalla, cambia con él.
    idiomaActual = Idioma.en;
    expect(grapas.texto, startsWith('Replaced: '));
  });

  test('la consulta trae lo del vehículo sin anulados, marca la pieza dibujada y recuerda lo visto', () async {
    final base = BaseLocal(NativeDatabase.memory());
    addTearDown(base.close);
    Map<String, Object?> hecho(String id, String posicion, String en, {String? anulado, String vehiculo = 'v1'}) => {
      'id': id,
      'vehiculo_id': vehiculo,
      'posicion_id': posicion,
      'tipo': 'cambio_pieza',
      'km': 1000,
      'realizado_en': en,
      'realizado_por': 'u1',
      'anulado_por': anulado,
    };
    Map<String, Object?> posicion(String id, String codigo, String nombre, {String? padre}) => {
      'id': id,
      'vehiculo_id': 'v1',
      'codigo': codigo,
      'nombre': nombre,
      'sistema': 'suspension',
      'tipo': 'BAL',
      'eje': 2,
      'lado': 'I',
      'padre_id': padre,
      'activo': true,
    };
    await base.aplicarPagina(
      {
        'usuarios': [
          {'id': 'u1', 'nombre': 'Marta Ruiz', 'rol': 'tecnico', 'activo': true},
        ],
        'posiciones': [
          posicion('p1', 'T2-I-BAL', 'Ballesta, eje 2, lado izquierdo'),
          posicion('p2', 'T2-I-BAL-GRA', 'Grapas en U, eje 2, lado izquierdo', padre: 'p1'),
        ],
        'intervenciones': [
          hecho('i1', 'p1', '2027-01-01T10:00:00Z'),
          hecho('i2', 'p2', '2027-01-02T10:00:00Z'),
          hecho('i3', 'p2', '2027-01-02T11:00:00Z', anulado: 'u1'),
          hecho('i4', 'p2', '2027-01-02T12:00:00Z', vehiculo: 'v2'),
        ],
      },
      1,
      ultima: true,
      dispositivoId: 'd',
    );
    final antes = await base.cambiosDe('v1').get();
    expect(antes.map((c) => (c.id, c.dibujada, c.quien, c.visto)), [
      ('i2', 'T2-I-BAL', 'Marta Ruiz', false),
      ('i1', 'T2-I-BAL', 'Marta Ruiz', false),
    ]);
    await base.marcarVistos(['i2', 'i2']);
    expect((await base.cambiosDe('v1').get()).map((c) => c.visto), [true, false]);
  });
}
