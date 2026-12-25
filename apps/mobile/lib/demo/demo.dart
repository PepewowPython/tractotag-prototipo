import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../app/proveedores.dart';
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
      nombre: 'Camila Rojas',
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
    for (final MapEntry(key: tabla, value: filas) in (j['datos'] as Map<String, dynamic>).entries)
      tabla: [
        for (final f in filas as List) {for (final MapEntry(:key, :value) in (f as Map<String, dynamic>).entries) key: correr(value)},
      ],
  };
}

/// Hace de servidor dentro del celular.
class ApiDemo implements ApiSync {
  ApiDemo(this._base, this._datos);
  final BaseLocal _base;
  final Future<Map<String, Object?>> Function() _datos;

  @override
  Future<Map<String, dynamic>> pull(int cursor) async => {
    'cambios': cursor == 0 ? await _datos() : <String, Object?>{},
    'siguiente_cursor': cursor == 0 ? 1 : cursor,
    'hay_mas': false,
  };

  @override
  Future<Map<String, dynamic>> push(Map<String, Object?> lote) async {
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

/// Lo que en la app normal exige señal.
class EnLineaDemo implements EnLinea {
  EnLineaDemo(this._espacio);
  final Future<Espacio> Function() _espacio;

  Future<void> _escribir(Map<String, List<Registro>> filas) async =>
      (await _espacio()).base.aplicarPagina(filas, 1, ultima: true, dispositivoId: 'demo');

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
          ...{...d}..remove('clave'),
        },
      ],
    });
  }

  @override
  Future<void> cambiarClave(String actual, String nueva) async => throw const ErrorApi(400, 'En la demostración no hay contraseñas.');

  @override
  Future<LoQueSeBorra> loQueSeBorra() async => throw const ErrorApi(400, 'En la demostración no hay cuentas.');

  @override
  Future<void> borrarCuenta(LoQueSeBorra visto, {String? clave, IdentidadGoogle? google}) => loQueSeBorra();

  @override
  Future<String> reporte(String vehiculo, Map<String, Object?> opciones) async =>
      throw const ErrorApi(400, 'El reporte lo arma el servidor, y esta demostración funciona sin él.');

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
  Future<bool> registroAbierto() async => false;

  @override
  Future<void> registrar(Map<String, Object?> datos) async => throw const ErrorApi(400, 'En la demostración no hay cuentas.');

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
}
