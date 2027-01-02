import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:uuid/uuid.dart';

part 'base_local.g.dart';

const _uuid = Uuid();
String nuevoId() => _uuid.v7();

/// Una foto ya comprimida, lista para guardar con su registro.
class FotoTomada {
  const FotoTomada(this.jpeg, this.tomadaEn);
  final Uint8List jpeg;
  final DateTime tomadaEn;
}

/// Un cambio para guardar en el celular y poner en la cola de envío.
class CambioLocal {
  const CambioLocal(this.tabla, this.operacion, this.id, this.datos, {this.soloLocal = const {}});

  final String tabla;
  final String operacion;
  final String id;
  final Map<String, Object?> datos;

  /// Columnas que calcula el servidor: se muestran ya en el celular, pero no se envían.
  final Map<String, Object?> soloLocal;
}

/// La lectura que acompaña un trabajo hecho con un kilometraje mayor que el conocido.
CambioLocal lecturaKm(String vehiculo, int km, String cuando, String usuario) => CambioLocal(
  'lecturas_km',
  'insert',
  nuevoId(),
  {'vehiculo_id': vehiculo, 'km': km, 'leido_en': cuando},
  soloLocal: {'por_revisar': false, 'creado_por': usuario},
);

/// Base del celular: es lo que leen las pantallas. Hay un archivo por usuario, así la cola de uno
/// nunca se mezcla con la de otro en un celular compartido.
@DriftDatabase(include: {'esquema.drift'})
class BaseLocal extends _$BaseLocal {
  BaseLocal(super.e);

  factory BaseLocal.cifrada(File archivo, String llaveHex) {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(llaveHex)) throw ArgumentError('llave no válida');
    return BaseLocal(
      NativeDatabase.createInBackground(
        archivo,
        setup: (db) {
          // Si por error se cargara un SQLite sin cifrado, PRAGMA key no haría nada: se comprueba.
          if (db.select('PRAGMA cipher_version').isEmpty) throw StateError('SQLCipher no está disponible');
          db.execute("PRAGMA key = \"x'$llaveHex'\"");
          db.execute('PRAGMA journal_mode = WAL');
          // La sincronización en segundo plano puede tener la base abierta en este mismo momento.
          db.execute('PRAGMA busy_timeout = 5000');
        },
      ),
    );
  }

  static const _propias = {'outbox', 'estado_sync', 'fotos_pendientes', 'avisados', 'conteo', 'cambios_vistos'};

  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, desde, hasta) async {
      // 2: horas de motor. Las columnas nacen vacías, igual que en el servidor, así que no hace falta otra carga inicial.
      if (desde < 2) {
        await m.addColumn(vehiculos, vehiculos.horasActual);
        await m.addColumn(lecturasKm, lecturasKm.horas);
        await m.addColumn(tareasProgramadas, tareasProgramadas.venceHoras);
      }
      if (desde < 3) await m.createTable(avisados); // 3: de qué ya se avisó
      // 4: suspensión, combustible, tareas canceladas y permiso para compartir el desgaste. Nacen con el mismo valor que en el servidor.
      if (desde < 4) {
        await m.addColumn(vehiculos, vehiculos.suspension);
        await m.addColumn(vehiculos, vehiculos.combustible);
        await m.addColumn(tareasProgramadas, tareasProgramadas.motivoCancelacion);
        await m.addColumn(empresas, empresas.comparteDesgaste);
      }
      // 5: camiones y buses.
      if (desde < 5) {
        await m.addColumn(vehiculos, vehiculos.frenos);
        await m.addColumn(vehiculos, vehiculos.motor);
        await m.addColumn(plantillasTarea, plantillasTarea.aplicaA);
      }
      // 6: cuánto se demoró cada registro (RNF-03).
      if (desde < 6) {
        await m.addColumn(intervenciones, intervenciones.segundosRegistro);
        await m.addColumn(novedades, novedades.segundosRegistro);
      }
      // 7: lista de precios (RF-50). 8: herramientas del administrador. 9: factura (RF-62). Dos ramas usaron la 8 para cosas distintas,
      // así que se agrega solo lo que falte. Al que venía de antes se le olvida por dónde iba, para descargar todo otra vez: su versión
      // dejó pasar los papeles, compras, gastos y precios que no conocía. La cola no se toca.
      if (desde < 9) {
        for (final t in <TableInfo>[preciosRepuesto, documentos, solicitudes, gastos]) {
          await m.createTable(t);
        }
        for (final (tabla, columna) in <(TableInfo, GeneratedColumn)>[
          (empresas, empresas.aprobarDesde),
          (vehiculos, vehiculos.paradoDesde),
          (vehiculos, vehiculos.paradoMotivo),
          (tiposPieza, tiposPieza.minimoBodega),
          (usuarios, usuarios.jefeId),
          (piezas, piezas.factura),
        ]) {
          final hay = await customSelect(
            'SELECT 1 FROM pragma_table_info(?) WHERE name = ?',
            variables: [Variable.withString(tabla.actualTableName), Variable.withString(columna.name)],
          ).get();
          if (hay.isEmpty) await m.addColumn(tabla, columna);
        }
        await delete(estadoSync).go();
      }
      // 10: inventarios y superusuario. También se descarga todo otra vez: la versión anterior dejó pasar esas columnas.
      if (desde < 10) {
        await m.createTable(inventarios);
        await m.createTable(conteo);
        await m.addColumn(empresas, empresas.adminAgregaVehiculos);
        await m.addColumn(usuarios, usuarios.superusuario);
        await delete(estadoSync).go();
      }
      // 11: facturas de compra (CAM-29). Se descarga todo otra vez, porque el servidor ya ligó los repuestos y gastos a sus facturas.
      if (desde < 11) {
        await m.createTable(facturasCompra);
        // Una tabla que nació en este mismo arreglo, con la definición de hoy, ya las trae.
        for (final (tabla, columna) in <(TableInfo, GeneratedColumn)>[
          for (final c in [proveedores.tipoDocumento, proveedores.dv, proveedores.direccion, proveedores.municipio, proveedores.pais])
            (proveedores, c),
          (piezas, piezas.facturaCompraId),
          (gastos, gastos.facturaCompraId),
          (gastos, gastos.proveedorId),
        ]) {
          final hay = await customSelect(
            'SELECT 1 FROM pragma_table_info(?) WHERE name = ?',
            variables: [Variable.withString(tabla.actualTableName), Variable.withString(columna.name)],
          ).get();
          if (hay.isEmpty) await m.addColumn(tabla, columna);
        }
        await delete(estadoSync).go();
      }
      if (desde < 12) await m.createTable(cambiosVistos); // 12: registros ya avisados sobre el dibujo (CAM-31)
    },
  );

  /// Anota que ya se avisó de estos registros en este celular (CAM-31).
  Future<void> marcarVistos(Iterable<String> ids) => batch(
    (b) => b.insertAll(cambiosVistos, [for (final id in ids) CambiosVistosCompanion.insert(id: id)], mode: InsertMode.insertOrIgnore),
  );

  late final Map<String, TableInfo> _tablas = {
    for (final t in allTables)
      if (!_propias.contains(t.actualTableName)) t.actualTableName: t,
  };

  /// Guarda en el celular y en la cola, todo o nada. [fotos] se adjuntan al registro [fotosDe], que va en [cambios].
  /// [soloAqui] son efectos que hará el servidor al recibir los cambios: se ven ya en el celular, pero no se envían.
  Future<void> guardar(
    List<CambioLocal> cambios, {
    required String titulo,
    required String detalle,
    List<FotoTomada> fotos = const [],
    (String, String)? fotosDe,
    List<CambioLocal> soloAqui = const [],
  }) => transaction(() async {
    for (final c in soloAqui) {
      await _cambiar(c.tabla, c.id, c.datos);
    }
    if (fotos.isNotEmpty) {
      final (columna, registro) = fotosDe!;
      cambios = [...cambios];
      for (final f in fotos) {
        final id = nuevoId();
        cambios.add(
          CambioLocal('fotos', 'insert', id, {columna: registro, 'ruta': '$id.jpg', 'tomada_en': f.tomadaEn.toUtc().toIso8601String()}),
        );
        await into(fotosPendientes).insert(FotosPendientesCompanion.insert(id: id, jpeg: f.jpeg));
      }
    }
    final grupo = nuevoId();
    final ahora = DateTime.now().toUtc().toIso8601String();
    for (final c in cambios) {
      if (c.operacion == 'insert') {
        await _poner(c.tabla, {'id': c.id, ...c.datos, ...c.soloLocal});
      } else {
        await _cambiar(c.tabla, c.id, {...c.datos, ...c.soloLocal});
      }
      await into(outbox).insert(
        OutboxCompanion.insert(
          filaId: c.id,
          tabla: c.tabla,
          operacion: c.operacion,
          datos: jsonEncode(c.datos),
          hechoEn: ahora,
          grupo: grupo,
          titulo: titulo,
          detalle: detalle,
        ),
      );
    }
  });

  /// Aplica una página del pull y mueve el cursor en la misma transacción.
  Future<void> aplicarPagina(Map<String, Object?> cambios, int cursor, {required bool ultima, required String dispositivoId}) =>
      transaction(() async {
        for (final MapEntry(key: tabla, value: filas) in cambios.entries) {
          if (!_tablas.containsKey(tabla)) continue; // una versión nueva del servidor puede traer tablas que esta no conoce
          for (final fila in filas! as List) {
            await _poner(tabla, (fila as Map).cast());
          }
        }
        await into(estadoSync).insertOnConflictUpdate(
          EstadoSyncCompanion(
            id: const Value(1),
            cursor: Value(cursor),
            dispositivoId: Value(dispositivoId),
            ultima: ultima ? Value(DateTime.now().toUtc().toIso8601String()) : const Value.absent(),
          ),
        );
      });

  /// Antes de una carga inicial: borra lo descargado y conserva la cola, con sus registros a la vista.
  Future<void> vaciarDescargado() => transaction(() async {
    for (final t in _tablas.values) {
      await delete(t).go();
    }
    await delete(estadoSync).go();
    for (final c in await porEnviar().get()) {
      if (c.operacion == 'insert') await _poner(c.tabla, {'id': c.filaId, ...(jsonDecode(c.datos) as Map).cast()});
    }
  });

  /// El servidor no aceptó estos registros: salen de la vista, pero quedan en la cola con su motivo.
  Future<void> rechazar(Map<int, String> motivos) => transaction(() async {
    for (final MapEntry(key: n, value: motivo) in motivos.entries) {
      final c = await (select(outbox)..where((o) => o.n.equals(n))).getSingle();
      await (update(outbox)..where((o) => o.n.equals(n))).write(OutboxCompanion(motivo: Value(motivo)));
      final t = _tablas[c.tabla]!;
      if (c.operacion == 'insert') {
        await customUpdate(
          'DELETE FROM ${c.tabla} WHERE id = ?',
          variables: [Variable(c.filaId)],
          updates: {t},
          updateKind: UpdateKind.delete,
        );
        // Los repuestos que ese inventario sacó de bodega siguen allá.
        if (c.tabla == 'inventarios') await delete(estadoSync).go();
      } else {
        // El celular muestra un cambio que el servidor no hizo: se descarga todo otra vez para corregirlo.
        await delete(estadoSync).go();
      }
    }
  });

  /// Quita de este celular un registro que el servidor no aceptó, con todo lo que se guardó con él.
  Future<void> descartar(String grupo) => transaction(() async {
    final filas = await (select(outbox)..where((o) => o.grupo.equals(grupo) & o.motivo.isNotNull())).get();
    await (delete(fotosPendientes)..where((f) => f.id.isIn([for (final c in filas) c.filaId]))).go();
    await (delete(outbox)..where((o) => o.n.isIn([for (final c in filas) c.n]))).go();
  });

  /// La foto llegó al servidor: el archivo sale del celular.
  Future<void> fotoSubida(String id) => transaction(() async {
    await (delete(fotosPendientes)..where((f) => f.id.equals(id))).go();
    await (update(fotos)..where((f) => f.id.equals(id))).write(const FotosCompanion(subida: Value(true)));
  });

  Future<void> _poner(String tabla, Map<String, Object?> fila) async {
    final t = _tablas[tabla]!;
    final columnas = [
      for (final c in t.$columns)
        if (fila.containsKey(c.name)) c.name,
    ];
    final valores = [for (final c in columnas) Variable(_valor(fila[c]))];
    final resto = columnas.where((c) => c != 'id').map((c) => '$c = excluded.$c').join(', ');
    await customInsert(
      'INSERT INTO $tabla (${columnas.join(', ')}) VALUES (${columnas.map((_) => '?').join(', ')}) '
      'ON CONFLICT (id) DO ${resto.isEmpty ? 'NOTHING' : 'UPDATE SET $resto'}',
      variables: valores,
      updates: {t},
    );
  }

  Future<void> _cambiar(String tabla, String id, Map<String, Object?> datos) async {
    final t = _tablas[tabla]!;
    final columnas = [
      for (final c in t.$columns)
        if (c.name != 'id' && datos.containsKey(c.name)) c.name,
    ];
    if (columnas.isEmpty) return;
    await customUpdate(
      'UPDATE $tabla SET ${columnas.map((c) => '$c = ?').join(', ')} WHERE id = ?',
      variables: [for (final c in columnas) Variable(_valor(datos[c])), Variable(id)],
      updates: {t},
      updateKind: UpdateKind.update,
    );
  }

  /// RF-62, igual que ReportesService.leerCompras: lo que sale en la lista para el contador desde un día (`AAAA-MM-DD`),
  /// para decir antes de descargarla qué le falta. Escrita a mano para no cambiar el código que genera drift.
  Selectable<CompraParaContador> comprasDesde(String desde) =>
      customSelect(
        "SELECT p.id, tp.nombre AS clase, p.marca, p.referencia, p.fecha_compra, trim(coalesce(fc.numero, p.factura, '')) AS factura, "
        "p.costo_cop, pr.nombre AS proveedor, trim(coalesce(pr.nit, '')) AS nit "
        'FROM piezas p INNER JOIN tipos_pieza tp ON tp.id = p.tipo_pieza_id '
        'LEFT JOIN facturas_compra fc ON fc.id = p.factura_compra_id AND fc.anulado_por IS NULL '
        'LEFT JOIN proveedores pr ON pr.id = coalesce(p.proveedor_id, fc.proveedor_id) '
        'WHERE p.fecha_compra IS NOT NULL AND p.fecha_compra >= ? ORDER BY p.fecha_compra DESC, p.id',
        variables: [Variable<String>(desde)],
        readsFrom: {piezas, tiposPieza, proveedores, facturasCompra},
      ).map(
        (r) => CompraParaContador(
          id: r.read<String>('id'),
          clase: r.read<String>('clase'),
          marca: r.readNullable<String>('marca'),
          referencia: r.readNullable<String>('referencia'),
          fechaCompra: r.read<String>('fecha_compra'),
          factura: r.read<String>('factura'),
          costoCop: r.readNullable<double>('costo_cop'),
          proveedor: r.readNullable<String>('proveedor'),
          nit: r.read<String>('nit'),
        ),
      );

  /// Los repuestos con precio y sin fecha de compra: no salen en la lista del contador.
  Selectable<int> sinFechaDeCompra() => customSelect(
    'SELECT count(*) AS cuantos FROM piezas WHERE fecha_compra IS NULL AND costo_cop IS NOT NULL',
    readsFrom: {piezas},
  ).map((r) => r.read<int>('cuantos'));

  static final _conHora = RegExp(r'^\d{4}-\d\d-\d\dT\d\d:');

  static Object? _valor(Object? v) => switch (v) {
    final bool b => b ? 1 : 0,
    final Map<dynamic, dynamic> m => jsonEncode(m),
    final List<dynamic> l => jsonEncode(l),
    final String s when _conHora.hasMatch(s) => DateTime.tryParse(s)?.toUtc().toIso8601String() ?? s,
    _ => v,
  };
}

/// Un repuesto comprado, como sale en la lista para el contador (RF-62). Factura y NIT vacíos si no se anotaron.
class CompraParaContador {
  const CompraParaContador({
    required this.id,
    required this.clase,
    required this.marca,
    required this.referencia,
    required this.fechaCompra,
    required this.factura,
    required this.costoCop,
    required this.proveedor,
    required this.nit,
  });

  final String id;
  final String clase;
  final String? marca;
  final String? referencia;
  final String fechaCompra;
  final String factura;
  final double? costoCop;
  final String? proveedor;
  final String nit;
}
