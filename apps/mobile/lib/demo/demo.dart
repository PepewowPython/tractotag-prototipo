import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random, max;

import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../app/proveedores.dart';
import '../core/domain/administracion.dart';
import '../core/domain/cuenta.dart';
import '../core/domain/externos.dart';
import '../core/domain/inventario.dart';
import '../core/db/base_local.dart';
import '../core/domain/plantilla.dart';
import '../core/domain/vehiculo.dart';
import '../core/network/cliente_api.dart';
import '../core/platform/cuenta_google.dart';
import '../features/auth/sesion.dart';
import '../features/cuenta/actualizacion.dart';

/// La versión para mostrar la app sin servidor: `--dart-define=DEMO=true`. Trae una flota ficticia y todo queda en el celular.
/// Lo que normalmente hace la base del servidor (cerrar una tarea, programar la siguiente) lo imita [ApiDemo].
const modoDemo = bool.fromEnvironment('DEMO');

/// Con quién se puede entrar. Todos ven la misma base: lo que asigna la jefa le aparece al técnico.
const personasDemo = [
  (
    Sesion(
      usuarioId: '00000000-0000-7000-8000-000000000101',
      nombre: 'Patricia Vega',
      rol: 'jefe_taller',
      dispositivoId: 'demo',
      tokenAcceso: '',
      refreshToken: '',
    ),
    'Jefa de taller',
    'Ve toda la flota, asigna tareas y registra vehículos',
  ),
  (
    Sesion(
      usuarioId: '00000000-0000-7000-8001-000000000101',
      nombre: 'Nubia Téllez',
      rol: 'tecnico',
      dispositivoId: 'demo',
      tokenAcceso: '',
      refreshToken: '',
    ),
    'Técnica',
    'Tiene tareas asignadas, cambia piezas e inspecciona',
  ),
  (
    Sesion(
      usuarioId: '00000000-0000-7000-8001-000000000103',
      nombre: 'Hernán Díaz',
      rol: 'conductor',
      dispositivoId: 'demo',
      tokenAcceso: '',
      refreshToken: '',
    ),
    'Conductor',
    'Ve solo su camión, anota el kilometraje y reporta novedades',
  ),
  (
    Sesion(
      usuarioId: '00000000-0000-7000-8000-000000000104',
      nombre: 'Laura Gil',
      rol: 'administrador',
      dispositivoId: 'demo',
      tokenAcceso: '',
      refreshToken: '',
    ),
    'Administradora',
    'Ve los repuestos y sus precios, los usuarios y el catálogo',
  ),
  (
    Sesion(
      usuarioId: '00000000-0000-7000-8002-000000000101',
      nombre: 'Taller Caja Fuerte',
      rol: 'externo',
      dispositivoId: 'demo',
      tokenAcceso: '',
      refreshToken: '',
    ),
    'Mecánico externo',
    'Lo llamaron para un trabajo: ve solo ese vehículo y manda su cotización',
  ),
];

typedef Registro = Map<String, Object?>;

/// Un id que siempre sale igual para lo mismo: si algo se procesa dos veces, no se duplica.
String _id(String de) => const Uuid().v5(Namespace.url.value, 'tractotag-demo/$de');

String _dia(DateTime d) => d.toIso8601String().substring(0, 10);

/// La flota del paquete, con las fechas corridas para que hoy sea el día en que se sacó.
Map<String, Object?> datosDemo(Uint8List comprimido, DateTime hoy) {
  final j = jsonDecode(utf8.decode(gzip.decode(comprimido))) as Map<String, dynamic>;
  DateTime dia(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  final corrimiento = dia(hoy).difference(dia(DateTime.parse(j['capturado'] as String).toLocal()));
  final fecha = RegExp(r'^\d{4}-\d\d-\d\d(T.*)?$');
  Object? correr(Object? v) => switch (v) {
    final String s when fecha.hasMatch(s) =>
      s.length == 10
          ? _dia(DateTime.parse('${s}T12:00:00Z').add(corrimiento))
          : DateTime.parse(s).toUtc().add(corrimiento).toIso8601String(),
    _ => v,
  };
  return {
    ...administracionDemo(j['datos'] as Map<String, dynamic>, hoy),
    for (final MapEntry(key: tabla, value: filas) in (j['datos'] as Map<String, dynamic>).entries)
      tabla: [
        for (final f in filas as List)
          {
            for (final MapEntry(:key, :value) in (f as Map<String, dynamic>).entries) key: correr(value),
            // CAM-19: una clase con pocas existencias y un vehículo parado.
            if (tabla == 'tipos_pieza' && f['codigo'] == 'FIL-ACE') 'minimo_bodega': 6,
            if (tabla == 'usuarios' && f['id'] == personasDemo[3].$1.usuarioId) 'superusuario': true, // CAM-24
            if (tabla == 'vehiculos' && f['placa'] == 'BSA310') ...{
              'parado_desde': _dia(dia(hoy).subtract(const Duration(days: 4))),
              'parado_motivo': 'Espera repuesto del embrague',
            },
          },
        // CAM-29: el taller de los gastos es un proveedor, con su NIT, para que sus facturas lo tengan.
        if (tabla == 'proveedores')
          {'id': _tallerDemo, 'nombre': 'Taller El Ejemplo', 'nit': '900765432-6', 'tipo_documento': 'nit', 'dv': 6},
      ],
  };
}

final _tallerDemo = _id('proveedor/taller');

/// Papeles, compras y gastos ficticios (CAM-19), con fechas que siempre dan de qué hablar.
Map<String, Object?> administracionDemo(Map<String, dynamic> datos, DateTime hoy) {
  final placas = {for (final v in (datos['vehiculos'] as List).cast<Map<String, dynamic>>()) v['placa'] as String: v['id'] as String};
  String en(int dias) => _dia(DateTime.utc(hoy.year, hoy.month, hoy.day + dias));
  // Dentro del mes en curso, para que el resumen no salga vacío el día 1.
  String esteMes(int dia) => _dia(DateTime.utc(hoy.year, hoy.month, dia > hoy.day ? hoy.day : dia));
  final (jefa, tecnica, conductor, admin) = (
    personasDemo[0].$1.usuarioId,
    personasDemo[1].$1.usuarioId,
    personasDemo[2].$1.usuarioId,
    personasDemo[3].$1.usuarioId,
  );
  final papeles = [
    ('TFB318', 'soat', 'Aseguradora Ficticia', -3),
    ('TFB318', 'tecnomecanica', 'CDA de ejemplo', 140),
    ('TFC427', 'tecnomecanica', 'CDA de ejemplo', 12),
    ('TFC427', 'poliza', 'Aseguradora Ficticia', 200),
    ('CMA110', 'soat', 'Aseguradora Ficticia', 25),
    ('BSA310', 'tarjeta_operacion', null, 90),
  ];
  final compras = [
    ('Compresor de aire reconstruido', 1, 2400000, 'TFB318', 'pendiente', tecnica, null, null, 1),
    ('Filtros de aceite', 6, 540000, null, 'pendiente', jefa, null, null, 2),
    ('Bombillos y fusibles', 10, 80000, null, 'comprada', tecnica, admin, null, 9),
    ('Llantas de segunda', 4, 1600000, 'TFC427', 'rechazada', jefa, admin, 'Compremos nuevas: estas duran la mitad', 12),
  ];
  final gastos = [
    ('mano_de_obra', 'Cambio de embrague', 850000, 'TFB318', 'Taller El Ejemplo', 'FE-1042', esteMes(4)),
    ('grua', 'Varada en la vía', 1200000, 'TFC427', 'Grúas de ejemplo', null, esteMes(9)),
    ('tramites', 'Revisión técnico-mecánica', 420000, 'CMA110', 'CDA de ejemplo', 'A-77', _dia(DateTime.utc(hoy.year, hoy.month - 1, 15))),
    ('taller', 'Alineación y balanceo', 380000, 'BSA310', 'Taller El Ejemplo', 'FE-0988', _dia(DateTime.utc(hoy.year, hoy.month - 1, 20))),
  ];
  return {
    'documentos': [
      for (final (placa, tipo, entidad, dias) in papeles)
        if (placas[placa] case final v?)
          {'id': _id('papel/$placa/$tipo'), 'vehiculo_id': v, 'tipo': tipo, 'entidad': entidad, 'vence': en(dias), 'activo': true},
      {'id': _id('papel/licencia'), 'usuario_id': conductor, 'tipo': 'licencia', 'vence': en(18), 'activo': true},
    ],
    'solicitudes': [
      for (final (que, cuantos, valor, placa, estado, pidio, respondio, respuesta, hace) in compras)
        {
          'id': _id('compra/$que'),
          'descripcion': que,
          'cantidad': cuantos,
          'valor_cop': valor,
          'vehiculo_id': placas[placa],
          'estado': estado,
          'pedido_por': pidio,
          'respondida_por': respondio,
          'respuesta': respuesta,
          'creado_en': DateTime.utc(hoy.year, hoy.month, hoy.day - hace, 15).toIso8601String(),
        },
    ],
    'gastos': [
      for (final (categoria, que, valor, placa, proveedor, factura, fecha) in gastos)
        {
          'id': _id('gasto/$que'),
          'categoria': categoria,
          'descripcion': que,
          'valor_cop': valor,
          'vehiculo_id': placas[placa],
          'proveedor': proveedor,
          'factura': factura,
          'fecha': fecha,
          if (proveedor == 'Taller El Ejemplo') 'proveedor_id': _tallerDemo,
          if (proveedor == 'Taller El Ejemplo' && factura != null) 'factura_compra_id': _id('factura/$factura'),
        },
    ],
    // CAM-29: una factura completa y otra por completar, las del taller.
    'facturas_compra': [
      for (final (_, _, valor, _, proveedor, factura, fecha) in gastos)
        if (proveedor == 'Taller El Ejemplo' && factura != null)
          {
            'id': _id('factura/$factura'),
            'proveedor_id': _tallerDemo,
            'numero': factura,
            'fecha': fecha,
            if (factura == 'FE-1042') ...{
              'tipo_soporte': 'factura_electronica',
              'subtotal_cop': (valor / 1.19).round(),
              'iva_cop': valor - (valor / 1.19).round(),
              'total_cop': valor,
              'forma_pago': 'transferencia',
            },
          },
    ],
  };
}

/// Cómo se ve la bitácora. En la demostración no hay un servidor que la lleve.
List<Map<String, dynamic>> hechosDemo(DateTime ahora) {
  Map<String, dynamic> hecho(
    int horas,
    String quien,
    String tabla,
    String? que,
    String? placa, [
    List<(String, String?, String?)>? cambios,
  ]) => {
    'en': ahora.subtract(Duration(hours: horas)).toUtc().toIso8601String(),
    'tabla': tabla,
    'operacion': cambios == null ? 'INSERT' : 'UPDATE',
    'quien': quien,
    'placa': placa,
    'que': que,
    'cambios': [
      for (final (campo, antes, despues) in cambios ?? const <(String, String?, String?)>[])
        {'campo': campo, 'antes': antes, 'despues': despues},
    ],
  };
  return [
    hecho(2, 'Nubia Téllez', 'solicitudes', 'Compresor de aire reconstruido', 'TFB318'),
    hecho(3, 'Nubia Téllez', 'intervenciones', 'Requinteo de tuercas de rueda', 'TFC427'),
    hecho(5, 'Patricia Vega', 'tareas_programadas', 'Cambio de aceite de motor', 'TFC427', [('asignada_a', null, 'Nubia Téllez')]),
    hecho(26, 'Laura Gil', 'piezas', 'LL-901', null, [('costo_cop', '1650000', '1820000')]),
    hecho(30, 'Patricia Vega', 'vehiculos', 'CMA110', 'CMA110', [('conductor_id', null, 'Hernán Díaz')]),
    hecho(51, 'Laura Gil', 'usuarios', 'Andrés Peña', null, [('rol', 'conductor', 'tecnico')]),
  ];
}

/// Hace de servidor dentro del celular.
class ApiDemo implements ApiSync {
  ApiDemo(this._base, this._datos, {this.haySenal = _siempre});
  final BaseLocal _base;

  /// false mientras se simula que no hay señal.
  final bool Function() haySenal;
  static bool _siempre() => true;
  final Future<Map<String, Object?>> Function() _datos;

  @override
  Future<Map<String, dynamic>> pull(int cursor) async {
    if (cursor > 0 && !haySenal()) throw const SinConexion();
    return {'cambios': cursor == 0 ? await _datos() : <String, Object?>{}, 'siguiente_cursor': cursor == 0 ? 1 : cursor, 'hay_mas': false};
  }

  @override
  Future<Map<String, dynamic>> push(Map<String, Object?> lote) async {
    if (!haySenal()) throw const SinConexion();
    final efectos = <String, List<Registro>>{};
    for (final c in (lote['cambios']! as List).cast<Map<String, Object?>>()) {
      final id = c['id']! as String;
      final d = (c['datos']! as Map).cast<String, Object?>();
      switch ((c['tabla'], c['operacion'])) {
        case ('intervenciones', 'insert'):
          (efectos['tareas_programadas'] ??= []).addAll([...await _alCerrar(id, d), ...await _alCambiarPieza(id, d)]);
        case ('instalaciones', _):
          (efectos['piezas'] ??= []).add(await _estadoDePieza(id));
        case ('vehiculos', 'update') when const ['suspension', 'combustible', 'frenos', 'configuracion'].any(d.containsKey):
          for (final MapEntry(key: t, value: filas) in (await _ajustarPosiciones(id)).entries) {
            (efectos[t] ??= []).addAll(filas);
          }
        case ('solicitudes', 'insert'):
          // Como tt.validar_solicitud: una compra de poco valor se aprueba sola.
          final limite = (await _base.select(_base.empresas).getSingle()).aprobarDesde;
          final valor = d['valor_cop'] as int?;
          if (limite != null && valor != null && valor < limite) {
            await (_base.update(
              _base.solicitudes,
            )..where((x) => x.id.equals(id))).write(const SolicitudesCompanion(estado: Value('aprobada')));
          }
        case ('inventarios', 'anular'):
          // Como tt.aplicar_inventario: lo que faltaba vuelve a bodega, salvo que otro inventario también lo eche de menos.
          final todos = await _base.losInventarios().get();
          Set<String> faltan(bool Function(LosInventariosResult) de) => {
            for (final i in todos)
              if (de(i))
                for (final l in LineaContada.leer(i.lineas)) ...l.faltan,
          };
          final vuelven = faltan((i) => i.id == id).difference(faltan((i) => i.id != id && i.anuladoPor == null));
          (efectos['piezas'] ??= []).addAll([
            for (final p in await _base.select(_base.piezas).get())
              if (vuelven.contains(p.id) && p.estado == 'desechada') {'id': p.id, 'tipo_pieza_id': p.tipoPiezaId, 'estado': 'en_bodega'},
          ]);
        case ('plantillas_tarea', 'insert'):
          (efectos['tareas_programadas'] ??= []).addAll(await _enLaFlota(id));
      }
    }
    if (efectos.values.any((f) => f.isNotEmpty)) await escribir(efectos);
    return {'rechazados': <Object>[], 'conflictos': <Object>[]};
  }

  Future<void> escribir(Map<String, List<Registro>> filas) => _base.aplicarPagina(filas, 1, ultima: true, dispositivoId: 'demo');

  // En la demostración la foto se queda en el celular (ver MotorSync.subeFotos).
  @override
  Future<void> subirFoto(String id, Uint8List jpeg) async {}

  Registro _tarea(String origen, PlantillasTareaData p, String vehiculo, String? posicion, {int? km, int? horas, DateTime? fecha}) => {
    'id': _id('$origen/${p.id}/${posicion ?? ''}'),
    'vehiculo_id': vehiculo,
    'posicion_id': posicion,
    'plantilla_id': p.id,
    'vence_km': km,
    'vence_fecha': fecha == null ? null : _dia(fecha),
    'vence_horas': horas,
    'estado': 'pendiente',
    'origen_id': origen,
  };

  /// Como tt.cerrar_tarea: cierra la tarea y programa la siguiente desde lo que se registró.
  Future<List<Registro>> _alCerrar(String id, Registro d) async {
    if (d['tarea_id'] == null || d['resultado'] == 'rechazado') return const [];
    final t = await (_base.select(_base.tareasProgramadas)..where((x) => x.id.equals(d['tarea_id']! as String))).getSingleOrNull();
    if (t == null || t.estado == 'cerrada') return const [];
    final p = await (_base.select(_base.plantillasTarea)..where((x) => x.id.equals(t.plantillaId))).getSingle();
    final hecho = DateTime.parse(d['realizado_en']! as String).toLocal();
    final horas = (await _base.flota().get()).where((v) => v.id == t.vehiculoId).firstOrNull?.horas;
    return [
      {
        'id': t.id,
        'vehiculo_id': t.vehiculoId,
        'posicion_id': t.posicionId,
        'plantilla_id': t.plantillaId,
        'vence_km': t.venceKm,
        'vence_fecha': t.venceFecha,
        'vence_horas': t.venceHoras,
        'estado': 'cerrada',
        'asignada_a': t.asignadaA,
      },
      if (p.activo && (p.intervaloKm != null || p.intervaloDias != null))
        _tarea(
          id,
          p,
          t.vehiculoId,
          t.posicionId,
          km: p.intervaloKm == null ? null : (d['km']! as int) + p.intervaloKm!,
          fecha: p.intervaloDias == null ? null : hecho.add(Duration(days: p.intervaloDias!)),
          horas: p.intervaloHoras == null || horas == null ? null : horas + p.intervaloHoras!,
        ),
    ];
  }

  /// Como tt.crear_tareas_derivadas: el requinteo después de cambiar una llanta o una ballesta.
  Future<List<Registro>> _alCambiarPieza(String id, Registro d) async {
    if (d['tipo'] != 'cambio_pieza' || d['posicion_id'] == null) return const [];
    final pieza = await (_base.select(_base.piezas)..where((x) => x.id.equals(d['pieza_entra_id']! as String))).getSingle();
    final tipo = await (_base.select(_base.tiposPieza)..where((x) => x.id.equals(pieza.tipoPiezaId))).getSingle();
    final v = await (_base.select(_base.vehiculos)..where((x) => x.id.equals(d['vehiculo_id']! as String))).getSingle();
    return [
      for (final p in await _base.select(_base.plantillasTarea).get())
        if (p.activo && p.disparador == 'cambio:${tipo.tipoPosicion}' && p.kmTrasDisparo != null && aplicaA(p.aplicaA, v.tipo))
          _tarea(id, p, d['vehiculo_id']! as String, d['posicion_id']! as String, km: (d['km']! as int) + p.kmTrasDisparo!),
    ];
  }

  Future<Registro> _estadoDePieza(String instalacion) async {
    final i = await (_base.select(_base.instalaciones)..where((x) => x.id.equals(instalacion))).getSingle();
    final abierta = await (_base.select(_base.instalaciones)..where((x) => x.piezaId.equals(i.piezaId) & x.hasta.isNull())).get();
    final p = await (_base.select(_base.piezas)..where((x) => x.id.equals(i.piezaId))).getSingle();
    return {'id': p.id, 'tipo_pieza_id': p.tipoPiezaId, 'estado': abierta.isEmpty ? 'retirada' : 'instalada'};
  }

  /// Como tt.ajustar_posiciones: enciende las posiciones que le tocan al vehículo, apaga las demás y cierra lo que tenían abierto.
  Future<Map<String, List<Registro>>> _ajustarPosiciones(String vehiculo) async {
    final v = (await _base.flota().get()).firstWhere((x) => x.id == vehiculo);
    final validas = await posicionesDemo(vehiculo, v.tipo, v.configuracion, {
      'suspension': v.suspension,
      'combustible': v.combustible,
      'frenos': v.frenos,
    });
    final codigos = {for (final p in validas) p['codigo']};
    final antes = await (_base.select(_base.posiciones)..where((p) => p.vehiculoId.equals(vehiculo))).get();
    final idDe = {for (final p in antes) p.codigo: p.id};
    final ahora = DateTime.now().toUtc().toIso8601String();
    final sobran = [
      for (final p in antes)
        if (p.activo && !codigos.contains(p.codigo)) p,
    ];
    final nuevas = [
      for (final p in validas)
        {...p, 'id': idDe[p['codigo']] ?? p['id'], 'padre_id': p['padre_codigo'] == null ? null : idDe[p['padre_codigo']] ?? p['padre_id']},
    ];
    final encendidas = nuevas.where((p) => !antes.any((a) => a.codigo == p['codigo'] && a.activo)).toList();
    final apagadas = {for (final p in sobran) p.id};
    final instaladas = [
      for (final i in await _base.select(_base.instalaciones).get())
        if (i.hasta == null && apagadas.contains(i.posicionId)) i,
    ];
    return {
      'posiciones': [
        ...nuevas,
        for (final p in sobran)
          {
            'id': p.id,
            'vehiculo_id': vehiculo,
            'codigo': p.codigo,
            'nombre': p.nombre,
            'sistema': p.sistema,
            'tipo': p.tipo,
            'activo': false,
          },
      ],
      'tareas_programadas': [
        for (final t in await _base.tareasAbiertas().get())
          if (apagadas.contains(t.posicionId))
            {
              'id': t.id,
              'vehiculo_id': vehiculo,
              'posicion_id': t.posicionId,
              'plantilla_id': t.plantillaId,
              'estado': 'cancelada',
              'motivo_cancelacion': 'El vehículo cambió de equipo',
            },
        ...await primerasTareas(vehiculo, v.tipo, v.km, posiciones: encendidas),
      ],
      'instalaciones': [
        for (final i in instaladas)
          {
            'id': i.id,
            'pieza_id': i.piezaId,
            'posicion_id': i.posicionId,
            'desde': i.desde,
            'km_desde': i.kmDesde,
            'hasta': ahora,
            'km_hasta': v.km,
            'motivo_retiro': 'Cambio de equipo del vehículo',
          },
      ],
      'piezas': [
        for (final p in await _base.select(_base.piezas).get())
          if (instaladas.any((i) => i.piezaId == p.id)) {'id': p.id, 'tipo_pieza_id': p.tipoPiezaId, 'estado': 'retirada'},
      ],
    };
  }

  Future<List<Registro>> _enLaFlota(String plantilla) async => [
    for (final v in await _base.flota().get()) ...await primerasTareas(v.id, v.tipo, v.km, solo: plantilla),
  ];

  /// Como tt.programar_iniciales: las tareas que se repiten, desde el kilometraje de hoy.
  Future<List<Registro>> primerasTareas(String vehiculo, String tipo, int km, {String? solo, List<Registro>? posiciones}) async {
    final lugares =
        posiciones?.map((p) => (p['id']! as String, p['tipo']! as String)).toList() ??
        [for (final p in await _base.posicionesDe(vehiculo).get()) (p.id, p.tipo)];
    final hoy = DateTime.now();
    return [
      for (final p in await _base.select(_base.plantillasTarea).get())
        if (p.activo &&
            aplicaA(p.aplicaA, tipo) &&
            p.disparador == null &&
            (solo == null || p.id == solo) &&
            (p.intervaloKm != null || p.intervaloDias != null))
          for (final posicion
              in p.tipoPosicion == null
                  ? [null]
                  : [
                      for (final (id, tipo) in lugares)
                        if (tipo == p.tipoPosicion) id,
                    ])
            _tarea(
              vehiculo,
              p,
              vehiculo,
              posicion,
              km: p.intervaloKm == null ? null : km + p.intervaloKm!,
              fecha: p.intervaloDias == null ? null : hoy.add(Duration(days: p.intervaloDias!)),
            ),
    ];
  }
}

/// Las posiciones que le tocan a un vehículo, como tt.instanciar_posiciones: las que tienen "solo" dependen de su equipo.
Future<List<Registro>> posicionesDemo(String vehiculo, String tipo, String? configuracion, Map<String, String> equipo) async {
  final plantilla =
      jsonDecode(await rootBundle.loadString('assets/plantillas/${(configuracion ?? '3S2').toLowerCase()}.json')) as Map<String, dynamic>;
  final unidad = tipo == 'remolque' ? 'R' : 'T';
  return [
    for (final p in (plantilla['posiciones'] as List).cast<Map<String, dynamic>>())
      if (p['unidad'] == unidad && leToca(p['solo'] as Map?, equipo))
        {
          for (final c in ['codigo', 'nombre', 'sistema', 'tipo', 'eje', 'lado']) c: p[c],
          'id': _id('$vehiculo/${p['codigo']}'),
          'vehiculo_id': vehiculo,
          'padre_codigo': p['padre'],
          'padre_id': p['padre'] == null ? null : _id('$vehiculo/${p['padre']}'),
          'activo': true,
        },
  ];
}

/// Un cobro de ejemplo con los precios de CAM-03: el mes completo y, del anterior, los días de un vehículo que se agregó.
Cuenta cuentaDemo(DateTime hoy, {required int motor, required int remolques}) {
  const porMotor = 60000, porRemolque = 15000;
  Cobro cobro(DateTime mes, int motor, {int dias = 0}) {
    final delAnterior = DateTime(mes.year, mes.month, 0).day;
    final lineas = <LineaCobro>[
      (concepto: 'Vehículos con motor, mes', cantidad: motor, precio: porMotor, valor: motor * porMotor),
      if (remolques > 0) (concepto: 'Remolques, mes', cantidad: remolques, precio: porRemolque, valor: remolques * porRemolque),
      if (dias > 0)
        (
          concepto: 'Vehículos con motor, días del mes anterior',
          cantidad: dias,
          precio: porMotor,
          valor: (porMotor * dias / delAnterior).round(),
        ),
    ];
    return (mes: mes, valor: lineas.fold(0, (s, l) => s + l.valor), lineas: lineas);
  }

  final este = DateTime(hoy.year, hoy.month);
  final cobros = [cobro(este, motor, dias: 12), cobro(DateTime(hoy.year, hoy.month - 1), max(motor - 1, 0))];
  return Cuenta(
    estado: EstadoPago.alDia,
    debe: 0,
    cobros: cobros,
    pagos: [
      for (final (i, c) in cobros.indexed)
        (recibido: c.mes, valor: c.valor, medio: i == 0 ? 'pse' : 'transferencia', referencia: 'DEMO-${102 - i}'),
    ],
  );
}

/// Lo que en la app normal exige señal.
class EnLineaDemo implements EnLinea {
  EnLineaDemo(this._espacio, {this.haySenal = ApiDemo._siempre, this.administra = false});
  final Future<Espacio> Function() _espacio;
  final bool Function() haySenal;

  /// Quien entró es la administradora: ve los pagos y, al borrar su cuenta, borraría la de la empresa.
  final bool administra;

  void _exigirSenal() {
    if (!haySenal()) throw const SinConexion();
  }

  Future<void> _escribir(Map<String, List<Registro>> filas) async {
    _exigirSenal();
    await (await _espacio()).base.aplicarPagina(filas, 1, ultima: true, dispositivoId: 'demo');
  }

  @override
  Future<void> crearVehiculo(Map<String, Object?> d) async {
    final id = d['id']! as String;
    final km = d['km_inicial'] as int? ?? 0;
    final posiciones = await posicionesDemo(id, d['tipo']! as String, d['configuracion'] as String?, {
      'suspension': d['suspension'] as String? ?? 'ballesta',
      'combustible': d['combustible'] as String? ?? 'diesel',
      'frenos': d['frenos'] as String? ?? 'aire',
    });
    final tareas = await ApiDemo(
      (await _espacio()).base,
      () async => const {},
    ).primerasTareas(id, d['tipo']! as String, km, posiciones: posiciones);
    await _escribir({
      'vehiculos': [
        {
          for (final c in ['id', 'tipo', 'placa', 'configuracion', 'marca', 'modelo', 'anio', 'vin', 'motor']) c: d[c],
          'suspension': d['suspension'] ?? 'ballesta',
          'combustible': d['combustible'] ?? 'diesel',
          'frenos': d['frenos'] ?? 'aire',
          'km_actual': km,
          'activo': true,
        },
      ],
      'posiciones': posiciones,
      'tareas_programadas': tareas,
    });
  }

  @override
  Future<void> crearUsuario(Map<String, Object?> d) => _escribir({
    'usuarios': [
      {...d..remove('clave'), 'activo': true},
    ],
  });

  @override
  Future<void> editarUsuario(String id, Map<String, Object?> d) async {
    final base = (await _espacio()).base;
    final u = await (base.select(base.usuarios)..where((x) => x.id.equals(id))).getSingle();
    await _escribir({
      'usuarios': [
        {
          'id': id,
          'nombre': u.nombre,
          'rol': u.rol,
          'activo': u.activo,
          ...{...d}
            ..remove('clave')
            ..remove('tecnicos'),
        },
        // El grupo de un jefe (RF-61): entran los de la lista y salen los demás.
        if (d['tecnicos'] case final List<Object?> grupo)
          for (final t in await base.todosLosUsuarios().get())
            if (t.rol == 'tecnico' && (grupo.contains(t.id) || t.jefeId == id))
              {'id': t.id, 'nombre': t.nombre, 'rol': t.rol, 'activo': t.activo, 'jefe_id': grupo.contains(t.id) ? id : null},
      ],
    });
  }

  @override
  Future<void> aprobarDesde(int? valor) async {
    _exigirSenal();
    final base = (await _espacio()).base;
    final e = await base.select(base.empresas).getSingle();
    await _escribir({
      'empresas': [
        {'id': e.id, 'nombre': e.nombre, 'aprobar_desde': valor},
      ],
    });
  }

  @override
  Future<void> permitirVehiculos(bool si) async {
    final base = (await _espacio()).base;
    final e = await base.select(base.empresas).getSingle();
    await _escribir({
      'empresas': [
        {'id': e.id, 'nombre': e.nombre, 'admin_agrega_vehiculos': si},
      ],
    });
  }

  @override
  Future<PaginaDeHechos> bitacora({String? pagina}) async {
    _exigirSenal();
    final tecnicos = {for (final t in await (await _espacio()).base.tecnicos().get()) t.nombre};
    return (
      hechos: [
        for (final h in hechosDemo(DateTime.now()))
          // Como en el servidor: el jefe ve solo lo de sus técnicos (RN-23).
          if (administra || tecnicos.contains(h['quien'])) Hecho.deJson(h),
      ],
      siguiente: null,
    );
  }

  @override
  Future<void> suprimirUsuario(String id) =>
      editarUsuario(id, {'nombre': 'Usuario eliminado', 'correo': null, 'telefono': null, 'activo': false});

  @override
  Future<String> exportar() async => throw const ErrorApi(400, 'En la demostración no hay un servidor que arme el Excel.');

  @override
  Future<void> aceptarPolitica() async {}

  @override
  Future<void> cambiarClave(String actual, String nueva) async => throw const ErrorApi(400, 'En la demostración no hay contraseñas.');

  @override
  Future<LoQueSeBorra> loQueSeBorra() async {
    _exigirSenal();
    final base = (await _espacio()).base;
    return LoQueSeBorra(
      completa: administra,
      empresa: (await base.select(base.empresas).getSingle()).nombre,
      individual: false,
      personas: (await base.select(base.usuarios).get()).length,
      vehiculos: (await base.flota().get()).length,
    );
  }

  @override
  Future<void> borrarCuenta(LoQueSeBorra visto, {String? clave, IdentidadGoogle? google}) async =>
      throw const ErrorApi(400, 'En la demostración no se borra ninguna cuenta.');

  @override
  Future<String> reporte(String vehiculo, Map<String, Object?> opciones) async {
    _exigirSenal();
    return '/reporte/$vehiculo/muestra';
  }

  @override
  Future<String> compras(Map<String, Object?> opciones) async =>
      throw const ErrorApi(400, 'En la demostración no se descargan archivos: el PDF y el Excel los arma el servidor.');

  @override
  Future<String> inventario(String id, Map<String, Object?> opciones) => compras(opciones);

  @override
  Future<String> costos(Map<String, Object?> opciones) async =>
      throw const ErrorApi(400, 'En la demostración no se descargan archivos: el PDF y el Excel los arma el servidor.');

  @override
  Future<Cuenta?> cuenta() async {
    if (!administra || !haySenal()) return null;
    final flota = await (await _espacio()).base.flota().get();
    final remolques = flota.where((v) => v.tipo == 'remolque').length;
    return cuentaDemo(DateTime.now(), motor: flota.length - remolques, remolques: remolques);
  }

  @override
  Future<void> compartirDesgaste(bool comparte) async {
    final base = (await _espacio()).base;
    final e = await base.select(base.empresas).getSingle();
    await _escribir({
      'empresas': [
        {'id': e.id, 'nombre': e.nombre, 'comparte_desgaste': comparte},
      ],
    });
  }

  @override
  Future<Ofrece> ofrece() async => (registro: true, correo: true);

  // No envían ni cambian nada: la pantalla lo dice.
  @override
  Future<void> pedirCodigo(String correo, String motivo) async => _exigirSenal();
  @override
  Future<void> recuperar(String correo, String codigo, String nueva) async => _exigirSenal();

  @override
  Future<void> registrar(Map<String, Object?> datos) async => _exigirSenal(); // no guarda nada: la pantalla lo dice

  @override
  Future<void> registrarConGoogle(IdentidadGoogle quien, Map<String, Object?> cuenta) => registrar(cuenta);

  /// Lo único que la demostración consulta en internet, y solo si hay señal. No envía nada.
  @override
  Future<VersionPublicada?> version() async {
    try {
      final r = await Dio(
        BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)),
      ).get<String>('https://github.com/PepewowPython/tractotag-prototipo/releases/download/demo/version.json');
      return VersionPublicada.deJson(jsonDecode(r.data!) as Map<String, dynamic>);
    } on Exception {
      return null;
    }
  }

  @override
  Future<bool> abrir(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  // Mecánico externo (CAM-30). En la demostración hay un trabajo de ejemplo con una cotización por decidir, y los que se abran se
  // quedan esperando el código: nadie los va a usar. Viven en la memoria mientras la app esté abierta.
  static final _externos = <String, TrabajoExterno>{};

  Future<void> _sembrarExternos() async {
    if (_externos.isNotEmpty) return;
    final base = (await _espacio()).base;
    final v =
        await (base.select(base.vehiculos)
              ..where((x) => x.tipo.equals('tractocamion'))
              ..limit(1))
            .getSingleOrNull();
    if (v == null) return;
    final ahora = DateTime.now();
    _externos['externo-demo'] = TrabajoExterno(
      id: 'externo-demo',
      vehiculoId: v.id,
      placa: v.placa,
      tipo: v.tipo,
      marca: v.marca,
      modelo: v.modelo,
      descripcion: 'Revisar la caja: se salen los cambios',
      nombre: 'Taller Caja Fuerte',
      celular: '3000000000',
      estado: 'activo',
      dias: 3,
      creadoEn: ahora.subtract(const Duration(hours: 5)),
      llamadoPor: 'Patricia Vega',
      venceEn: ahora.add(const Duration(days: 2, hours: 19)),
      porDecidir: 1,
      cotizaciones: [
        CotizacionExterna(
          id: 'cotizacion-demo',
          manoObra: 250000,
          repuestos: 380000,
          estado: 'enviada',
          enviadaEn: ahora.subtract(const Duration(hours: 1)),
          detalle: _queIncluyeDemo,
          dias: 2,
          novedades: const ['Se sale la tercera', 'Fuga de aceite en el retén trasero'],
        ),
      ],
    );
  }

  // Lo que escribió el mecánico ficticio: es un dato, no un texto de la app.
  static const _queIncluyeDemo = 'Sincronizador de tercera y aceite de caja';

  TrabajoExterno _externo(String id) => _externos[id] ?? (throw const ErrorApi(404, 'El trabajo no existe en su empresa'));

  String _codigoDemo() {
    const letras = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return [for (var i = 0; i < 8; i++) letras[r.nextInt(letras.length)]].join();
  }

  @override
  Future<void> ingresarExterno(String codigo) async => throw const SinConexion();

  /// El mecánico de la demostración siempre es el del trabajo sembrado, el del taller Caja Fuerte.
  @override
  Future<TrabajoExterno> miTrabajoExterno() async {
    _exigirSenal();
    await _sembrarExternos();
    return _externo('externo-demo');
  }

  /// Como en el servidor: la cotización nueva reemplaza la que seguía por decidir, y mandarla dos veces no la duplica.
  @override
  Future<TrabajoExterno> cotizarExterno(Map<String, Object?> datos, List<(String, FotoTomada)> fotos) async {
    final t = await miTrabajoExterno();
    final id = datos['id']! as String;
    if (t.cotizaciones.any((c) => c.id == id)) return t;
    final nueva = CotizacionExterna(
      id: id,
      manoObra: (datos['mano_obra_cop']! as num).toDouble(),
      repuestos: (datos['repuestos_cop']! as num).toDouble(),
      estado: 'enviada',
      enviadaEn: DateTime.now(),
      detalle: datos['detalle'] as String?,
      dias: datos['dias_estimados'] as int?,
      novedades: [for (final n in datos['novedades'] as List? ?? const []) n as String],
      fotos: [for (final (f, _) in fotos) f],
    );
    return _externos[t.id] = t.copiar(
      cotizaciones: [nueva, for (final c in t.cotizaciones) c.porDecidir ? c.decidir('reemplazada', null, null) : c],
    );
  }

  @override
  Future<TrabajoExterno> avisarTermine() async {
    final t = await miTrabajoExterno();
    return _externos[t.id] = t.copiar(avisoTerminado: DateTime.now());
  }

  @override
  Future<String> urlFotoExterna(String id) async => throw const SinConexion();

  @override
  Future<List<TrabajoExterno>> trabajosExternos() async {
    _exigirSenal();
    await _sembrarExternos();
    return _externos.values.toList()..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
  }

  @override
  Future<TrabajoExterno> trabajoExterno(String id) async {
    _exigirSenal();
    await _sembrarExternos();
    return _externo(id);
  }

  @override
  Future<TrabajoExterno> crearTrabajoExterno(Map<String, Object?> d) async {
    _exigirSenal();
    await _sembrarExternos();
    final base = (await _espacio()).base;
    final v = await (base.select(base.vehiculos)..where((x) => x.id.equals(d['vehiculo_id']! as String))).getSingle();
    final ahora = DateTime.now();
    final t = TrabajoExterno(
      id: nuevoId(),
      vehiculoId: v.id,
      placa: v.placa,
      tipo: v.tipo,
      marca: v.marca,
      modelo: v.modelo,
      descripcion: d['descripcion']! as String,
      nombre: d['nombre']! as String,
      celular: d['celular']! as String,
      estado: 'invitado',
      dias: d['dias'] as int? ?? 3,
      creadoEn: ahora,
      codigoVenceEn: ahora.add(const Duration(hours: 24)),
    );
    _externos[t.id] = t;
    return t.copiar(codigo: _codigoDemo());
  }

  @override
  Future<TrabajoExterno> codigoNuevoExterno(String id) async {
    _exigirSenal();
    final t = _externo(id);
    if (!t.esperaCodigo) throw const ErrorApi(409, 'Ese trabajo ya se activó o se cerró');
    _externos[id] = t.copiar(estado: 'invitado', codigoVenceEn: DateTime.now().add(const Duration(hours: 24)));
    return _externos[id]!.copiar(codigo: _codigoDemo());
  }

  @override
  Future<TrabajoExterno> terminarTrabajoExterno(String id, String? motivo) async {
    _exigirSenal();
    final t = _externo(id);
    return _externos[id] = t.copiar(
      estado: t.esperaCodigo ? 'quitado' : 'terminado',
      cotizaciones: [for (final c in t.cotizaciones) c.porDecidir ? c.decidir('reemplazada', null, null) : c],
    );
  }

  @override
  Future<TrabajoExterno> alargarTrabajoExterno(String id, int dias) async {
    _exigirSenal();
    final t = _externo(id);
    final desde = t.venceEn != null && t.venceEn!.isAfter(DateTime.now()) ? t.venceEn! : DateTime.now();
    return _externos[id] = t.copiar(
      estado: 'activo',
      venceEn: desde.add(Duration(days: dias)),
    );
  }

  @override
  Future<TrabajoExterno> decidirCotizacion(String id, bool aprobar, String? motivo) async {
    _exigirSenal();
    final t = _externos.values.firstWhere((t) => t.cotizaciones.any((c) => c.id == id));
    return _externos[t.id] = t.copiar(
      cotizaciones: [
        for (final c in t.cotizaciones)
          c.id == id ? c.decidir(aprobar ? 'aprobada' : 'rechazada', motivo, administra ? 'Laura Gil' : 'Patricia Vega') : c,
      ],
    );
  }
}
