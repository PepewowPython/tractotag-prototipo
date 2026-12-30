import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sql;
import 'package:tractotag/core/db/base_local.dart';

/// Lo que agregó la versión 10.
const _diez = [
  'DROP TABLE inventarios',
  'DROP TABLE conteo',
  'ALTER TABLE empresas DROP COLUMN admin_agrega_vehiculos',
  'ALTER TABLE usuarios DROP COLUMN superusuario',
];

void main() {
  test('la base queda cifrada y solo abre con su llave', () async {
    final dir = Directory.systemTemp.createTempSync('tractotag');
    addTearDown(() => dir.deleteSync(recursive: true));
    final archivo = File('${dir.path}/a.db');
    final llave = 'ab' * 32;
    var base = BaseLocal.cifrada(archivo, llave);
    await base.aplicarPagina(
      {
        'empresas': [
          {'id': 'e1', 'nombre': 'Secretos del Norte', 'seq': 1},
        ],
      },
      1,
      ultima: true,
      dispositivoId: 'd',
    );
    await base.close();

    expect(String.fromCharCodes(archivo.readAsBytesSync()), isNot(contains('Secretos')));
    final sinLlave = sql.sqlite3.open(archivo.path);
    expect(() => sinLlave.select('SELECT * FROM sqlite_master'), throwsA(isA<sql.SqliteException>()));
    sinLlave.close();
    final otra = BaseLocal.cifrada(archivo, 'cd' * 32);
    await expectLater(otra.select(otra.empresas).get(), throwsA(anything));
    await otra.close();

    base = BaseLocal.cifrada(archivo, llave);
    expect((await base.select(base.empresas).getSingle()).nombre, 'Secretos del Norte');
    await base.close();
  });

  test('un celular con la primera versión de la base pasa a la actual sin perder la cola', () async {
    final dir = Directory.systemTemp.createTempSync('tractotag');
    addTearDown(() => dir.deleteSync(recursive: true));
    final archivo = File('${dir.path}/a.db');
    final llave = 'ab' * 32;
    var base = BaseLocal.cifrada(archivo, llave);
    await base.guardar(
      [
        const CambioLocal('lecturas_km', 'insert', 'k1', {'vehiculo_id': 'v1', 'km': 10, 'leido_en': '2026-12-20T10:00:00Z'}),
      ],
      titulo: 't',
      detalle: 'd',
    );
    for (final sql in [
      ..._diez,
      'DROP TABLE avisados',
      'DROP TABLE precios_repuesto',
      'ALTER TABLE piezas DROP COLUMN factura',
      'DROP TABLE documentos',
      'DROP TABLE solicitudes',
      'DROP TABLE gastos',
      'ALTER TABLE empresas DROP COLUMN aprobar_desde',
      'ALTER TABLE vehiculos DROP COLUMN parado_desde',
      'ALTER TABLE vehiculos DROP COLUMN parado_motivo',
      'ALTER TABLE tipos_pieza DROP COLUMN minimo_bodega',
      'ALTER TABLE usuarios DROP COLUMN jefe_id',
      'ALTER TABLE vehiculos DROP COLUMN suspension',
      'ALTER TABLE vehiculos DROP COLUMN combustible',
      'ALTER TABLE vehiculos DROP COLUMN frenos',
      'ALTER TABLE vehiculos DROP COLUMN motor',
      'ALTER TABLE plantillas_tarea DROP COLUMN aplica_a',
      'ALTER TABLE tareas_programadas DROP COLUMN motivo_cancelacion',
      'ALTER TABLE empresas DROP COLUMN comparte_desgaste',
      'ALTER TABLE intervenciones DROP COLUMN segundos_registro',
      'ALTER TABLE novedades DROP COLUMN segundos_registro',
      'ALTER TABLE vehiculos DROP COLUMN horas_actual',
      'ALTER TABLE lecturas_km DROP COLUMN horas',
      'ALTER TABLE tareas_programadas DROP COLUMN vence_horas',
      'PRAGMA user_version = 1',
    ]) {
      await base.customStatement(sql);
    }
    await base.close();

    base = BaseLocal.cifrada(archivo, llave);
    expect(await base.porEnviar().get(), hasLength(1));
    expect((await base.select(base.lecturasKm).getSingle()).horas, isNull);
    expect(await base.select(base.avisados).get(), isEmpty);
    expect(await base.flota().get(), isEmpty);
    await base.customSelect('SELECT i.segundos_registro, n.segundos_registro FROM intervenciones i, novedades n').get();
    await base.close();
  });

  // La 8 salió de dos ramas con cosas distintas: la demo publicada no tiene la lista de precios, y la otra no tiene lo del administrador.
  for (final (version, nombre, quitar) in [
    (9, 'la 0.5.1', const <String>[]),
    (8, 'la demo publicada', ['DROP TABLE precios_repuesto', 'ALTER TABLE piezas DROP COLUMN factura']),
    (
      8,
      'la rama de precios',
      [
        'DROP TABLE documentos',
        'DROP TABLE solicitudes',
        'DROP TABLE gastos',
        'ALTER TABLE empresas DROP COLUMN aprobar_desde',
        'ALTER TABLE vehiculos DROP COLUMN parado_desde',
        'ALTER TABLE vehiculos DROP COLUMN parado_motivo',
        'ALTER TABLE tipos_pieza DROP COLUMN minimo_bodega',
        'ALTER TABLE usuarios DROP COLUMN jefe_id',
      ],
    ),
  ]) {
    test('pasa de la versión $version de $nombre a la actual sin perder lo que falta enviar', () async {
      final dir = Directory.systemTemp.createTempSync('tractotag');
      addTearDown(() => dir.deleteSync(recursive: true));
      final archivo = File('${dir.path}/ocho.db');
      final llave = 'ab' * 32;
      var base = BaseLocal.cifrada(archivo, llave);
      await base.guardar(
        [
          const CambioLocal('piezas', 'insert', 'p1', {'tipo_pieza_id': 't', 'codigo': 'LL-1'}),
        ],
        titulo: 'x',
        detalle: 'y',
      );
      for (final sql in [..._diez, ...quitar, 'PRAGMA user_version = $version']) {
        await base.customStatement(sql);
      }
      await base.close();
      base = BaseLocal.cifrada(archivo, llave);
      expect(await base.porEnviar().get(), hasLength(1));
      expect((await base.select(base.piezas).getSingle()).factura, isNull);
      expect(await base.listaPrecios().get(), isEmpty);
      expect(await base.select(base.gastos).get(), isEmpty);
      expect(await base.losInventarios().get(), isEmpty);
      expect(await base.select(base.conteo).get(), isEmpty);
      expect(await base.select(base.estadoSync).get(), isEmpty, reason: 'descarga todo otra vez');
      await base
          .customSelect(
            'SELECT e.aprobar_desde, v.parado_desde, v.parado_motivo, t.minimo_bodega, u.jefe_id, u.superusuario, e.admin_agrega_vehiculos FROM empresas e, vehiculos v, tipos_pieza t, usuarios u',
          )
          .get();
      await base.close();
    });
  }

  test('una llave con otro formato no llega al SQL', () {
    expect(() => BaseLocal.cifrada(File('x'), "'; DROP"), throwsArgumentError);
  });
}
