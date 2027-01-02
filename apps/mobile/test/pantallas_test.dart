import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tractotag/app/piezas_ui.dart';
import 'package:tractotag/app/proveedores.dart';
import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/domain/administracion.dart';
import 'package:tractotag/core/domain/cuenta.dart';
import 'package:tractotag/core/domain/externos.dart';
import 'package:tractotag/core/domain/plantilla.dart';
import 'package:tractotag/core/domain/vehiculo.dart';
import 'package:tractotag/app/theme.dart';
import 'package:tractotag/features/cuenta/pantalla_configuracion.dart';
import 'package:tractotag/demo/pantalla_reporte_demo.dart';
import 'package:tractotag/features/vehiculo/pantalla_reporte.dart';
import 'package:tractotag/features/vehiculo/avisos_cambios.dart';
import 'package:tractotag/features/vehiculo/diagrama.dart';
import 'package:tractotag/features/cuenta/pantalla_datos_desgaste.dart';
import 'package:tractotag/features/cuenta/pantalla_por_enviar.dart';
import 'package:tractotag/core/ajustes.dart';
import 'package:tractotag/core/idioma.dart';
import 'package:tractotag/core/legal.dart';
import 'package:tractotag/core/network/cliente_api.dart';
import 'package:tractotag/core/sync/motor_sync.dart';
import 'package:tractotag/features/auth/sesion.dart';
import 'package:tractotag/features/cuenta/pantalla_plan.dart';
import 'package:tractotag/features/cuenta/actualizacion.dart';
import 'package:tractotag/main.dart';
import 'package:tractotag/core/platform/cuenta_google.dart';

import 'apoyo.dart';

class _SinSenal implements ApiSync {
  @override
  Future<Map<String, dynamic>> push(Map<String, Object?> lote) async => throw const SinConexion();
  @override
  Future<Map<String, dynamic>> pull(int cursor) async => throw const SinConexion();
  @override
  Future<void> subirFoto(String id, Uint8List jpeg) async => throw const SinConexion();
}

/// El servidor para lo que se hace en línea. Anota lo que recibe; sin [responder], no hay señal.
class _Linea implements EnLinea {
  _Linea([this.responder]);
  final Future<void> Function(Map<String, Object?>)? responder;
  final pedidos = <(String, Map<String, Object?>)>[];
  final abiertos = <String>[];

  Future<void> _pedir(String que, Map<String, Object?> datos) async {
    pedidos.add((que, datos));
    if (responder == null) throw const SinConexion();
    await responder!(datos);
  }

  @override
  Future<void> crearVehiculo(Map<String, Object?> datos) => _pedir('vehiculo', datos);
  @override
  Future<void> crearUsuario(Map<String, Object?> datos) => _pedir('usuario', datos);
  @override
  Future<void> editarUsuario(String id, Map<String, Object?> datos) => _pedir('usuario $id', datos);
  @override
  Future<void> suprimirUsuario(String id) => _pedir('suprimir $id', const {});
  @override
  Future<String> exportar() async {
    await _pedir('exportar', const {});
    return 'https://ejemplo/datos';
  }

  @override
  Future<void> aceptarPolitica() => _pedir('politica', const {});
  @override
  Future<void> cambiarClave(String actual, String nueva) => _pedir('clave', {'actual': actual, 'nueva': nueva});
  @override
  Future<String> reporte(String vehiculo, Map<String, Object?> opciones) async {
    await _pedir('reporte $vehiculo', opciones);
    return 'https://ejemplo/reporte';
  }

  @override
  Future<String> costos(Map<String, Object?> opciones) async {
    await _pedir('costos', opciones);
    return 'https://ejemplo/costos';
  }

  @override
  Future<String> compras(Map<String, Object?> opciones) async {
    await _pedir('compras', opciones);
    return 'https://ejemplo/compras';
  }

  LoQueSeBorra? seBorra;
  @override
  Future<LoQueSeBorra> loQueSeBorra() async => seBorra ?? (throw const SinConexion());
  @override
  Future<void> borrarCuenta(LoQueSeBorra visto, {String? clave, IdentidadGoogle? google}) =>
      _pedir('borrar', {'completa': visto.completa, 'clave': ?clave, 'google': ?google?.token});

  VersionPublicada? publicada;
  @override
  Future<VersionPublicada?> version() async => publicada;
  @override
  Future<void> compartirDesgaste(bool comparte) => _pedir('desgaste', {'comparte': comparte});

  @override
  Future<void> aprobarDesde(int? valor) => _pedir('aprobar desde', {'valor': valor});

  @override
  Future<void> permitirVehiculos(bool si) => _pedir('vehiculos', {'si': si});
  @override
  Future<String> inventario(String id, Map<String, Object?> opciones) async {
    await _pedir('inventario', opciones);
    return 'https://ejemplo/inventario';
  }

  List<PaginaDeHechos> hechos = const [];
  @override
  Future<PaginaDeHechos> bitacora({String? pagina}) async {
    await _pedir('bitacora', {'pagina': pagina});
    return hechos[pagina == null ? 0 : int.parse(pagina)];
  }

  Cuenta? pago;
  @override
  Future<Cuenta?> cuenta() async => pago;

  bool registro = false;
  bool correo = false;
  @override
  Future<Ofrece> ofrece() async => (registro: registro, correo: correo);
  @override
  Future<void> pedirCodigo(String correo, String motivo) => _pedir('codigo $motivo', {'correo': correo});
  @override
  Future<void> recuperar(String correo, String codigo, String nueva) =>
      _pedir('recuperar', {'correo': correo, 'codigo': codigo, 'nueva': nueva});
  @override
  Future<void> registrar(Map<String, Object?> datos) => _pedir('cuenta', datos);
  @override
  Future<void> registrarConGoogle(IdentidadGoogle quien, Map<String, Object?> cuenta) => _pedir('google ${quien.token}', cuenta);

  @override
  Future<bool> abrir(String url) async {
    abiertos.add(url);
    return true;
  }

  // Mecánico externo (CAM-30)
  final externos = <String, Map<String, dynamic>>{'x1': _trabajoJson()};
  Map<String, dynamic> miTrabajo = _trabajoJson(cotizaciones: const []);
  TrabajoExterno _de(String id, [Map<String, dynamic> cambios = const {}]) =>
      TrabajoExterno.deJson(externos[id] = {...externos[id]!, ...cambios});

  @override
  Future<void> ingresarExterno(String codigo) => _pedir('ingresar externo', {'codigo': codigo});
  @override
  Future<TrabajoExterno> miTrabajoExterno() async {
    await _pedir('mi trabajo', const {});
    return TrabajoExterno.deJson(miTrabajo);
  }

  @override
  Future<TrabajoExterno> cotizarExterno(Map<String, Object?> datos, List<(String, FotoTomada)> fotos) async {
    await _pedir('cotizar', {...datos, 'fotos': fotos.length});
    miTrabajo = {
      ...miTrabajo,
      'cotizaciones': [_cotizacionJson(id: datos['id']! as String)],
    };
    return TrabajoExterno.deJson(miTrabajo);
  }

  @override
  Future<TrabajoExterno> avisarTermine() async {
    await _pedir('termine', const {});
    return TrabajoExterno.deJson(miTrabajo = {...miTrabajo, 'aviso_terminado': DateTime.now().toIso8601String()});
  }

  @override
  Future<List<TrabajoExterno>> trabajosExternos() async {
    await _pedir('externos', const {});
    return [for (final t in externos.values) TrabajoExterno.deJson(t)];
  }

  @override
  Future<TrabajoExterno> trabajoExterno(String id) async {
    await _pedir('externo $id', const {});
    return _de(id);
  }

  @override
  Future<TrabajoExterno> crearTrabajoExterno(Map<String, Object?> datos) async {
    await _pedir('crear externo', datos);
    externos['x2'] = _trabajoJson(
      id: 'x2',
      estado: 'invitado',
      nombre: datos['nombre']! as String,
      descripcion: datos['descripcion']! as String,
      cotizaciones: const [],
    );
    return _de('x2', {'codigo': 'ABCD2345'});
  }

  @override
  Future<TrabajoExterno> codigoNuevoExterno(String id) async {
    await _pedir('codigo externo $id', const {});
    return _de(id, {'codigo': 'WXYZ6789'});
  }

  @override
  Future<TrabajoExterno> terminarTrabajoExterno(String id, String? motivo) async {
    await _pedir('terminar $id', {'motivo': motivo});
    return _de(id, {'estado': 'terminado', 'codigo': null});
  }

  @override
  Future<TrabajoExterno> alargarTrabajoExterno(String id, int dias) async {
    await _pedir('alargar $id', {'dias': dias});
    return _de(id, {'codigo': null});
  }

  @override
  Future<TrabajoExterno> decidirCotizacion(String id, bool aprobar, String? motivo) async {
    await _pedir('decidir $id', {'aprobar': aprobar, 'motivo': motivo});
    return _de('x1', {
      'codigo': null,
      'por_decidir': 0,
      'cotizaciones': [_cotizacionJson(id: id, estado: aprobar ? 'aprobada' : 'rechazada', motivo: motivo, decididaPor: 'Ana Gómez')],
    });
  }

  @override
  Future<String> urlFotoExterna(String id) async => throw const SinConexion();
}

Map<String, dynamic> _cotizacionJson({String id = 'c1', String estado = 'enviada', String? motivo, String? decididaPor}) => {
  'id': id,
  'mano_obra_cop': 250000,
  'repuestos_cop': 380000,
  'detalle': 'Sincronizador de tercera y aceite de caja',
  'dias_estimados': 2,
  'estado': estado,
  'enviada_en': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
  'motivo': motivo,
  'decidida_por': decididaPor,
  'novedades': ['Se sale la tercera', 'Fuga de aceite en el retén trasero'],
  'fotos': ['f1'],
};

Map<String, dynamic> _trabajoJson({
  String id = 'x1',
  String estado = 'activo',
  String nombre = 'Taller Caja Fuerte',
  String descripcion = 'Revisar caja, se salen los cambios',
  List<Map<String, dynamic>>? cotizaciones,
}) {
  final ahora = DateTime.now();
  final cots = cotizaciones ?? [_cotizacionJson()];
  return {
    'id': id,
    'vehiculo_id': 'v1',
    'placa': 'TTA001',
    'tipo': 'tractocamion',
    'marca': 'Kenworth',
    'modelo': 'T800',
    'descripcion': descripcion,
    'nombre': nombre,
    'celular': '3001234567',
    'estado': estado,
    'dias': 3,
    'creado_en': ahora.subtract(const Duration(hours: 5)).toIso8601String(),
    'codigo_vence_en': ahora.add(const Duration(hours: 24)).toIso8601String(),
    'vence_en': estado == 'invitado' ? null : ahora.add(const Duration(days: 2, hours: 19)).toIso8601String(),
    'llamado_por': 'Ana Gómez',
    'por_decidir': cots.where((c) => c['estado'] == 'enviada').length,
    'cotizaciones': cots,
    'novedades': [
      {
        'id': 'n1',
        'descripcion': 'Ruido en la caja al subir de tercera',
        'reportado_en': ahora.subtract(const Duration(days: 1)).toIso8601String(),
        'mia': false,
      },
    ],
  };
}

const _admin = Sesion(
  usuarioId: 'u9',
  nombre: 'Pilar Administradora',
  rol: 'administrador',
  contacto: 'pilar@demo.co',
  dispositivoId: 'd1',
  tokenAcceso: 't',
  refreshToken: 'r',
  politica: versionPolitica,
);

const _sesion = Sesion(
  usuarioId: 'u1',
  nombre: 'Juan Pérez',
  rol: 'tecnico',
  contacto: '3000000002',
  dispositivoId: 'd1',
  tokenAcceso: 't',
  refreshToken: 'r',
  politica: versionPolitica,
);

const _dueno = Sesion(
  usuarioId: 'u3',
  nombre: 'Pedro Dueño',
  rol: 'jefe_taller',
  contacto: 'pedro@gmail.com',
  dispositivoId: 'd1',
  tokenAcceso: 't',
  refreshToken: 'r',
  individual: true,
  conGoogle: true,
  politica: versionPolitica,
);

const _jefa = Sesion(
  usuarioId: 'u3',
  nombre: 'Ana Gómez',
  rol: 'jefe_taller',
  contacto: 'ana@demo.co',
  dispositivoId: 'd1',
  tokenAcceso: 't',
  refreshToken: 'r',
  politica: versionPolitica,
);

const _externo = Sesion(
  usuarioId: 'u7',
  nombre: 'Taller Caja Fuerte',
  rol: 'externo',
  dispositivoId: 'd1',
  tokenAcceso: 't',
  refreshToken: 'r',
);

const _conductor = Sesion(
  usuarioId: 'u1',
  nombre: 'Juan Pérez',
  rol: 'conductor',
  contacto: '3000000001',
  dispositivoId: 'd1',
  tokenAcceso: 't',
  refreshToken: 'r',
  politica: versionPolitica,
);

Map<String, Object?> _v(String id, String placa, int km, {String tipo = 'tractocamion'}) => {
  'id': id,
  'tipo': tipo,
  'placa': placa,
  'km_actual': km,
  'activo': true,
  'configuracion': '3S2',
};
Map<String, Object?> _t(String id, String v, int vence, [String? posicion]) => {
  'id': id,
  'vehiculo_id': v,
  'posicion_id': ?posicion,
  'plantilla_id': 'p1',
  'vence_km': vence,
  'estado': 'pendiente',
};

/// Las posiciones de un vehículo, como las crea el servidor desde la plantilla.
List<Map<String, Object?>> _posiciones(
  String vehiculo,
  String unidad, {
  String suspension = 'ballesta',
  String ejes = '3s2',
  String frenos = 'aire',
}) {
  final j = jsonDecode(File('../../plantillas/$ejes.json').readAsStringSync()) as Map;
  return [
    for (final p in (j['posiciones'] as List).cast<Map<String, Object?>>())
      if (p['unidad'] == unidad && leToca(p['solo'] as Map?, {'suspension': suspension, 'combustible': 'diesel', 'frenos': frenos}))
        {
          for (final c in ['codigo', 'nombre', 'sistema', 'tipo', 'eje', 'lado']) c: p[c],
          'id': '$vehiculo-${p['codigo']}',
          'vehiculo_id': vehiculo,
          'padre_id': p['padre'] == null ? null : '$vehiculo-${p['padre']}',
          'activo': true,
        },
  ];
}

late Espacio _espacio;

/// Lo que se demoró en llenarse el formulario del último registro de [tabla] (RNF-03), como va en la cola y como quedó en el celular.
Future<int> _segundos(WidgetTester t, BaseLocal base, String tabla) async {
  final c = (await t.runAsync(() => base.cola().get()))!.lastWhere((c) => c.tabla == tabla);
  final enviado = (jsonDecode(c.datos) as Map)['segundos_registro'];
  final guardado = await t.runAsync(
    () => base.customSelect('SELECT segundos_registro AS s FROM $tabla WHERE id = ?', variables: [Variable(c.filaId)]).getSingle(),
  );
  expect(guardado!.data['s'], enviado);
  return enviado as int;
}

/// Deja pasar tiempo de verdad con el formulario abierto.
Future<void> _demorarse(WidgetTester t) => t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1100)));

/// testWidgets que quita la app y cierra la base al final, dentro de la prueba: drift cierra sus consultas con un Timer.
void probar(String nombre, Future<void> Function(WidgetTester) cuerpo) => testWidgets(nombre, (t) async {
  await cuerpo(t);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
  await t.runAsync(_espacio.cerrar);
}, timeout: const Timeout(Duration(seconds: 60)));

/// Toca algo que puede estar más allá del borde de una fila que se desliza.
Future<void> tocarFuera(WidgetTester t, String texto) async {
  await t.ensureVisible(find.text(texto));
  await t.pump();
  await t.tap(find.text(texto));
}

void main() {
  final carpetaCapturas = Platform.environment['CAPTURAS'];

  tearDown(() {
    idiomaActual = Idioma.es;
    ajustes = const Ajustes();
    temaOscuro = false;
  });
  setUpAll(() async {
    for (final (familia, archivo) in [('Inter', 'Inter'), ('SpaceGrotesk', 'SpaceGrotesk')]) {
      await (FontLoader(familia)..addFont(rootBundle.load('assets/fonts/$archivo.ttf'))).load();
    }
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  /// La app completa en un celular de 360 × 740, sin señal y con la flota ya descargada.
  Future<BaseLocal> abrir(
    WidgetTester t, {
    Sesion? sesion = _sesion,
    double letra = 1,
    Future<void> Function(BaseLocal)? antes,
    EnLinea? linea,
    CuentaGoogle? google,
    ClienteApi? api,
    int construida = 0,
  }) async {
    t.view
      ..devicePixelRatio = 2
      ..physicalSize = const Size(720, 1480);
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    late BaseLocal base;
    late AlmacenSesion almacen;
    late Espacio espacio;
    await t.runAsync(() async {
      base = BaseLocal(NativeDatabase.memory());
      await base.aplicarPagina(
        {
          'empresas': [
            {'id': 'e', 'nombre': 'Transportes Demo'},
          ],
          'vehiculos': [
            _v('v1', 'TTA001', 152140),
            _v('v2', 'TTC118', 301250),
            _v('v3', 'TTD330', 97410),
            _v('r1', 'R11111', 60000, tipo: 'remolque'),
          ],
          'posiciones': [..._posiciones('v1', 'T'), ..._posiciones('r1', 'R')],
          'usuarios': [
            {'id': 'u1', 'nombre': 'Juan Pérez', 'rol': 'tecnico', 'activo': true},
            {'id': 'u2', 'nombre': 'Marta Ruiz', 'rol': 'tecnico', 'activo': true},
            {'id': 'u3', 'nombre': 'Ana Gómez', 'rol': 'jefe_taller', 'activo': true},
          ],
          'acoples': [
            {'id': 'a', 'tracto_id': 'v1', 'remolque_id': 'r1', 'desde': '2026-12-01T10:00:00Z'},
          ],
          'tipos_pieza': [
            {
              'id': 'tl',
              'codigo': 'LLA',
              'nombre': 'Llanta',
              'sistema': 'ruedas',
              'tipo_posicion': 'LLA',
              'vida_util_km': 240000,
              'activo': true,
            },
            for (final f in ['aceite', 'aire'])
              {'id': 'f-$f', 'codigo': f, 'nombre': 'Filtro de $f', 'sistema': 'motor', 'tipo_posicion': 'MOT', 'activo': true},
          ],
          'piezas': [
            {'id': 'll1', 'tipo_pieza_id': 'tl', 'codigo': 'LL-087', 'marca': 'Marca A', 'estado': 'instalada'},
            {'id': 'll2', 'tipo_pieza_id': 'tl', 'codigo': 'LL-090', 'marca': 'Marca B', 'estado': 'en_bodega'},
            {'id': 'll3', 'tipo_pieza_id': 'tl', 'codigo': 'LL-091', 'estado': 'instalada'},
          ],
          'instalaciones': [
            for (final (n, pos) in [(1, 'v1-T2-I-LLA-EXT'), (3, 'v1-T3-I-LLA-EXT')])
              {'id': 'i$n', 'pieza_id': 'll$n', 'posicion_id': pos, 'desde': '2026-10-01T10:00:00Z', 'km_desde': 140000},
          ],
          'plantillas_tarea': [
            {
              'id': 'p1',
              'codigo': 'T',
              'nombre': 'Requinteo de tuercas de rueda',
              'sistema': 'ruedas',
              'intervalo_km': 10000,
              'disparador': 'cambio:LLA',
              'km_tras_disparo': 100,
              'activo': true,
              'datos_requeridos': [
                {'clave': 'torque_nm', 'tipo': 'numero', 'min': 400},
              ],
            },
          ],
          'tareas_programadas': [
            _t('t1', 'v1', 152040, 'v1-T2-I-LLA-EXT'),
            _t('t2', 'v1', 152900, 'v1-T1-D-BAL-GRA'),
            _t('t3', 'v2', 301850),
            _t('t4', 'v3', 107000),
            _t('t5', 'r1', 60500, 'r1-R2-D-LLA-INT'),
          ],
        },
        5,
        ultima: true,
        dispositivoId: 'd1',
      );
      await antes?.call(base);
      almacen = await AlmacenSesion.abrir(BovedaEnMemoria());
      if (sesion != null) await almacen.guardar(sesion);
      espacio = Espacio(base, MotorSync(base, _SinSenal(), dispositivoId: 'd1'));
      await espacio.motor.sincronizar();
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          almacenSesionProvider.overrideWithValue(almacen),
          bovedaProvider.overrideWithValue(BovedaEnMemoria()),
          espacioProvider.overrideWith((ref) => espacio),
          camaraProvider.overrideWithValue(CamaraFalsa()),
          enLineaProvider.overrideWithValue(linea ?? _Linea()),
          construccionProvider.overrideWithValue(construida),
          if (google != null) cuentaGoogleProvider.overrideWithValue(google),
          if (api != null) apiProvider.overrideWithValue(api),
        ],
        child: const AppTractotag(),
      ),
    );
    _espacio = espacio;
    await _asentar(t);
    return base;
  }

  Future<void> captura(WidgetTester t, String nombre) async {
    expect(t.takeException(), isNull);
    Future<void> foto(String archivo) async {
      if (carpetaCapturas == null) return;
      await expectLater(find.byType(AppTractotag), matchesGoldenFile('$carpetaCapturas/$archivo.png'));
    }

    await foto(nombre);
    // RF-41: la misma pantalla en los demás idiomas, sin textos cortados ni en español, y de vuelta donde estaba.
    final idiomas = ProviderScope.containerOf(t.element(find.byType(AppTractotag))).read(idiomaProvider.notifier);
    for (final i in [...Idioma.values.skip(1), Idioma.es]) {
      await idiomas.elegir(i);
      await _asentar(t);
      expect(t.takeException(), isNull, reason: '$nombre en ${i.nombre}');
      if (i == Idioma.es) break;
      // Un error o un aviso breve que ya estaba en pantalla se queda en el idioma en que salió.
      final yaDichos = find.byWidgetPredicate((w) => w is SnackBar || w is AlertDialog || (w is Aviso && w.estado != null));
      final dichos = {
        for (final x in t.widgetList<RichText>(find.descendant(of: yaDichos, matching: find.byType(RichText)))) x.text.toPlainText(),
      };
      final politica = [
        for (final f in ['politica', 'terminos']) File('assets/legal/$f.txt').readAsStringSync(),
      ].join(); // se traduce cuando un abogado la apruebe
      final sinTraducir = {
        for (final x in t.widgetList<RichText>(find.byType(RichText)))
          if (x.text.toPlainText() case final texto
              when !i.textos.containsValue(texto) && !dichos.contains(texto) && !politica.contains(texto))
            // Entero, o metido dentro de otra frase.
            for (final MapEntry(key: es, value: suyo) in i.textos.entries)
              if (es != suyo && (texto == es || (es.length > 12 && es.contains(' ') && texto.contains(es) && !texto.contains(suyo))))
                '$es, en: $texto',
      };
      expect(sinTraducir, isEmpty, reason: '$nombre en ${i.nombre}');
      await foto('$nombre-${i.name}');
    }
    // RF-48 y RF-49: oscura, con la letra más grande y en millas, sin nada cortado ni un kilómetro a la vista.
    final elegidos = ProviderScope.containerOf(t.element(find.byType(AppTractotag))).read(ajustesProvider.notifier);
    final antes = ajustes;
    await elegidos.cambiar(const Ajustes(tema: Tema.oscuro, letra: Letra.muyGrande, distancia: Distancia.millas));
    await _asentar(t);
    expect(t.takeException(), isNull, reason: '$nombre con otros ajustes');
    // Lo que dice "kilómetros" porque de verdad van en kilómetros: los reportes, los datos que se comparten y lo ya guardado.
    final quietos = find.byWidgetPredicate(
      (w) => switch (w) {
        SnackBar() ||
        AlertDialog() ||
        PantallaConfiguracion() ||
        PantallaReporte() ||
        PantallaReporteDemo() ||
        PantallaDatosDesgaste() ||
        PantallaPorEnviar() => true,
        Aviso(:final estado) => estado != null,
        _ => false,
      },
    );
    final deAntes = {
      for (final x in t.widgetList<RichText>(find.descendant(of: quietos, matching: find.byType(RichText)))) x.text.toPlainText(),
    };
    final enKm = [
      for (final x in t.widgetList<RichText>(find.byType(RichText)))
        if (x.text.toPlainText() case final texto
            when RegExp(r'\bkm\b|kil[oó]m', caseSensitive: false).hasMatch(texto) && !deAntes.contains(texto))
          texto,
    ];
    expect(enKm, isEmpty, reason: '$nombre en millas');
    await foto('$nombre-oscuro');
    await elegidos.cambiar(antes);
    await _asentar(t);
  }

  probar('ingreso: no entra sin aceptar la política', (t) async {
    await abrir(t, sesion: null);
    expect(t.widget<CheckboxListTile>(find.byKey(const Key('politica'))).value, isFalse);
    await t.enterText(find.byKey(const Key('usuario')), 'a@b.co');
    await t.enterText(find.byKey(const Key('clave')), 'x');
    await t.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
    await t.pump();
    expect(find.textContaining('debe aceptar la política'), findsOneWidget);
    await captura(t, 'ingreso');
  });

  probar('política: se lee antes de iniciar sesión y avisa que es un borrador', (t) async {
    await abrir(t, sesion: null);
    await t.ensureVisible(find.text('Leer la política'));
    await t.tap(find.text('Leer la política'));
    await _asentar(t);
    expect(find.textContaining('Borrador sin revisar'), findsOneWidget);
    expect(find.text('Quién responde por sus datos'), findsOneWidget);
    await t.scrollUntilVisible(find.textContaining('15 días hábiles'), 300, scrollable: find.byType(Scrollable).last);
    await captura(t, 'politica');
    await t.tap(find.byType(BackButton));
    await _asentar(t);
    expect(find.byKey(const Key('politica')), findsOneWidget);
  });

  probar('política nueva: la avisa a quien ya había entrado y no estorba para trabajar', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _sesion.conPolitica('vieja'), linea: linea);
    expect(find.textContaining('Cambió la política'), findsOneWidget);
    expect(find.text('TTA 001'), findsOneWidget);
    await captura(t, 'politica-nueva-aviso');
    await t.tap(find.text('Leer la política'));
    await _asentar(t);
    await captura(t, 'politica-nueva');
    await t.tap(find.text('Aceptar la política'));
    await _asentar(t);
    expect(linea.pedidos.single.$1, 'politica');
  });

  probar('términos: se leen desde Perfil; la administradora descarga los datos y borra los de quien se fue', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _admin, linea: linea);
    expect(find.textContaining('Cambió la política'), findsNothing);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    await t.scrollUntilVisible(find.text('Descargar los datos'), 200, scrollable: find.byType(Scrollable).last);
    await _asentar(t);
    await t.tap(find.text('Descargar los datos'));
    await _asentar(t);
    expect(linea.abiertos, ['https://ejemplo/datos']);
    await t.tap(find.text('Términos de uso'));
    await _asentar(t);
    expect(find.text('Con quién es el acuerdo'), findsOneWidget);
    await captura(t, 'terminos');
    await t.tap(find.byType(BackButton));
    await _asentar(t);
    await t.scrollUntilVisible(find.text('Usuarios'), -200, scrollable: find.byType(Scrollable).last);
    await _asentar(t);
    await t.tap(find.text('Usuarios'));
    await _asentar(t);
    await t.tap(find.text('Marta Ruiz'));
    await _asentar(t);
    await t.ensureVisible(find.text('Borrar sus datos'));
    await _asentar(t);
    await t.tap(find.text('Borrar sus datos'));
    await _asentar(t);
    expect(linea.pedidos.last.$1, 'exportar', reason: 'primero pregunta');
    await captura(t, 'suprimir');
    await t.tap(find.text('Borrar sus datos').last);
    await _asentar(t);
    expect(linea.pedidos.last.$1, 'suprimir u2');
  });

  probar('registro: no se ofrece si el servidor no lo tiene encendido', (t) async {
    await abrir(t, sesion: null);
    expect(find.text('Crear una cuenta'), findsNothing);
  });

  probar('registro: revisa el NIT, exige la política y envía los datos', (t) async {
    final linea = _Linea((_) async => throw const ErrorApi(409, 'Ese NIT ya tiene una cuenta.'))..registro = true;
    await abrir(t, sesion: null, linea: linea);
    await t.ensureVisible(find.text('Crear una cuenta'));
    await captura(t, 'ingreso-con-registro');
    await t.tap(find.text('Crear una cuenta'));
    await _asentar(t);
    for (final (campo, texto) in [
      ('empresa', 'Transportes Prueba S.A.S. '),
      ('nit', '900.123.456-7'),
      ('nombre', 'Pilar Prueba'),
      ('correo', 'pilar@prueba.co'),
      ('clave', 'clave-de-prueba'),
    ]) {
      await t.ensureVisible(find.byKey(Key(campo)));
      await t.enterText(find.byKey(Key(campo)), texto);
    }
    Future<void> guardar() async {
      await t.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
      await _asentar(t);
    }

    await guardar();
    expect(find.textContaining('dígito de verificación no corresponde'), findsOneWidget);
    await t.enterText(find.byKey(const Key('nit')), '900.123.456-8');
    await guardar();
    expect(find.textContaining('debe aceptar los términos'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('terminos')));
    await t.pump();
    await t.tap(find.byKey(const Key('terminos')));
    await guardar();
    expect(find.textContaining('debe aceptar la política'), findsOneWidget);
    expect(linea.pedidos, isEmpty);
    await t.ensureVisible(find.byKey(const Key('politica')));
    await t.tap(find.byKey(const Key('politica')));
    await guardar();
    expect(linea.pedidos.single.$2, {
      'empresa': 'Transportes Prueba S.A.S.',
      'nit': '900.123.456-8',
      'nombre': 'Pilar Prueba',
      'correo': 'pilar@prueba.co',
      'clave': 'clave-de-prueba',
    });
    expect(find.text('Ese NIT ya tiene una cuenta.'), findsOneWidget);
    await captura(t, 'registro');
  });

  probar('registro con correo: pide el código, y otro si cambia la dirección', (t) async {
    final linea = _Linea((_) async {})
      ..registro = true
      ..correo = true;
    await abrir(t, sesion: null, linea: linea);
    await t.ensureVisible(find.text('Crear una cuenta'));
    await t.tap(find.text('Crear una cuenta'));
    await _asentar(t);
    Future<void> escribir(String campo, String texto) async {
      await t.ensureVisible(find.byKey(Key(campo)));
      await t.enterText(find.byKey(Key(campo)), texto);
      await t.pump();
    }

    Future<void> tocar(String boton) async {
      await t.tap(find.widgetWithText(FilledButton, boton));
      await _asentar(t);
    }

    for (final (campo, texto) in [
      ('empresa', 'Transportes Prueba'),
      ('nit', '900.123.456-8'),
      ('nombre', 'Pilar Prueba'),
      ('correo', 'pilar@prueba.co'),
      ('clave', 'clave-de-prueba'),
    ]) {
      await escribir(campo, texto);
    }
    await t.ensureVisible(find.byKey(const Key('terminos')));
    await t.pump();
    await t.tap(find.byKey(const Key('terminos')));
    await tocar('Enviarme el código');
    expect(find.textContaining('debe aceptar la política'), findsOneWidget);
    expect(linea.pedidos, isEmpty, reason: 'no se gasta un código si falta algo');
    await t.ensureVisible(find.byKey(const Key('politica')));
    await t.pump();
    await t.tap(find.byKey(const Key('politica')));
    await tocar('Enviarme el código');
    expect(linea.pedidos.single.$1, 'codigo registro');
    expect(linea.pedidos.single.$2, {'correo': 'pilar@prueba.co'});
    expect(find.byKey(const Key('codigo')), findsOneWidget);
    await captura(t, 'registro-codigo');
    await tocar('Crear cuenta');
    expect(find.textContaining('los 6 números'), findsOneWidget);
    await escribir('correo', 'pilar@otra.co');
    expect(find.byKey(const Key('codigo')), findsNothing);
    await tocar('Enviarme el código');
    await escribir('codigo', '12 34 567');
    await tocar('Crear cuenta');
    expect(linea.pedidos.map((p) => p.$1), ['codigo registro', 'codigo registro', 'cuenta']);
    expect(linea.pedidos.last.$2, containsPair('codigo', '123456'));
    expect(linea.pedidos.last.$2, containsPair('correo', 'pilar@otra.co'));
  });

  probar('recuperar la contraseña: solo si el servidor envía correos', (t) async {
    await abrir(t, sesion: null);
    expect(find.text('Olvidé mi contraseña'), findsNothing);
    expect(find.textContaining('pida una nueva al administrador'), findsOneWidget);
  });

  probar('recuperar la contraseña: pide el código, pone la nueva y vuelve al ingreso', (t) async {
    var falla = false;
    final linea = _Linea((_) async {
      if (falla) throw const ErrorApi(400, 'El código no es correcto o ya venció. Revíselo o pida otro.');
    })..correo = true;
    await abrir(t, sesion: null, linea: linea);
    Future<void> tocar(String boton) async {
      await t.tap(find.widgetWithText(FilledButton, boton));
      await _asentar(t);
    }

    await t.ensureVisible(find.text('Olvidé mi contraseña'));
    await t.tap(find.text('Olvidé mi contraseña'));
    await _asentar(t);
    await tocar('Enviarme el código');
    expect(find.text('Revise el correo.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('correo')), ' ana@demo.co ');
    await tocar('Enviarme el código');
    expect(linea.pedidos.single.$1, 'codigo clave');
    expect(linea.pedidos.single.$2, {'correo': 'ana@demo.co'});
    await t.enterText(find.byKey(const Key('codigo')), '123456');
    await t.enterText(find.byKey(const Key('nueva')), 'corta');
    await tocar('Cambiar contraseña');
    expect(find.textContaining('al menos 10 caracteres'), findsOneWidget);
    await t.enterText(find.byKey(const Key('nueva')), 'clave-nueva-1');
    falla = true;
    await tocar('Cambiar contraseña');
    expect(find.textContaining('ya venció'), findsOneWidget);
    await captura(t, 'recuperar');
    falla = false;
    await tocar('Cambiar contraseña');
    expect(linea.pedidos.last.$2, {'correo': 'ana@demo.co', 'codigo': '123456', 'nueva': 'clave-nueva-1'});
    expect(find.text('Contraseña cambiada. Entre con la nueva.'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'ana@demo.co'), findsOneWidget);
  });

  probar('ingreso con Google: solo si está configurado', (t) async {
    await abrir(t, sesion: null);
    expect(find.text('Continuar con Google'), findsNothing);
  });

  probar('ingreso con Google: exige la política, permite cancelar y envía la identidad', (t) async {
    final google = _Google();
    final api = _ApiGoogle(await AlmacenSesion.abrir(BovedaEnMemoria()));
    final linea = _Linea((_) async {});
    await abrir(t, sesion: null, google: google, api: api, linea: linea);
    final boton = find.text('Continuar con Google');
    Future<void> tocar() async {
      await t.ensureVisible(boton);
      await t.tap(boton);
      await _asentar(t);
    }

    await tocar();
    expect(find.textContaining('debe aceptar la política'), findsOneWidget);
    expect(google.veces, 0);

    await t.ensureVisible(find.byKey(const Key('politica')));
    await t.tap(find.byKey(const Key('politica')));
    await tocar();
    expect((google.veces, api.recibido), (1, null));
    expect(find.byIcon(Icons.error_outline), findsNothing);

    google.quien = (correo: 'ana@gmail.com', token: 'x.y.z');
    await tocar();
    expect(api.recibido, 'x.y.z');
    expect(find.text('¿Maneja su propio camión?'), findsOneWidget);
    await captura(t, 'ingreso-google');
    await t.tap(find.text('Volver'));
    await _asentar(t);
    expect(linea.pedidos, isEmpty, reason: 'nunca crea la cuenta sin que la persona lo confirme');

    await tocar();
    await t.tap(find.text('Crear mi cuenta'));
    await _asentar(t);
    expect(find.text('ana@gmail.com'), findsOneWidget);
    expect(find.byKey(const Key('clave')), findsNothing);
    await t.enterText(find.byKey(const Key('documento')), '1000000001');
    for (final casilla in ['terminos', 'politica']) {
      await t.ensureVisible(find.byKey(Key(casilla)));
      await t.pump();
      await t.tap(find.byKey(Key(casilla)));
    }
    await t.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await _asentar(t);
    expect(linea.pedidos.single.$1, 'google x.y.z');
    expect(linea.pedidos.single.$2, {
      'documento': {'tipo': 'CC', 'numero': '1000000001'},
    });
  });

  probar('plan individual: su camión, su catálogo y nada de otras personas', (t) async {
    await abrir(t, sesion: _dueno);
    expect(find.text('Mi camión'), findsOneWidget);
    expect(find.text('Sumar ruta'), findsWidgets);
    await captura(t, 'individual');
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    expect(find.text('Dueño, plan individual'), findsOneWidget);
    expect(find.text('Catálogo'), findsOneWidget);
    expect(find.text('Usuarios'), findsNothing);
    expect(find.text('Contraseña'), findsNothing);
    expect((_dueno.registraTrabajos, _dueno.editaFlota, _dueno.asignaTareas), (true, true, false));
  });

  probar('flota: lo urgente primero y con texto, no solo color', (t) async {
    await abrir(t);
    expect(find.text('Sin señal'), findsOneWidget);
    expect(find.text('Vencida hace 100 km'), findsOneWidget);
    final y = [
      for (final p in ['TTA 001', 'TTC 118', 'TTD 330']) t.getTopLeft(find.text(p)).dy,
    ];
    expect(y, [...y]..sort());
    await captura(t, 'flota');
    await t.tap(find.text('Con vencidas 1'));
    await t.pump();
    expect(find.text('TTA 001'), findsOneWidget);
    expect(find.text('TTC 118'), findsNothing);
  });

  probar('diagrama: del eje a la pieza, y atrás paso a paso', (t) async {
    await abrir(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.byKey(const Key('zona-2')));
    await _asentar(t);
    expect(find.text('Eje 2'), findsOneWidget);
    expect(find.text('Llanta exterior'), findsNWidgets(2));
    await captura(t, 'eje');
    await t.tap(find.text('Llanta exterior').first);
    await _asentar(t);
    expect(find.text('Llanta exterior, eje 2, lado izquierdo'), findsOneWidget);
    expect(find.text('Repuesto instalado'), findsOneWidget);
    await captura(t, 'pieza');
    await t.binding.handlePopRoute();
    await _asentar(t);
    expect(find.text('Eje 2'), findsOneWidget);
    await t.binding.handlePopRoute();
    await _asentar(t);
    expect(find.text('Actualizar kilometraje'), findsOneWidget);
    await t.tap(find.text('Remolque'));
    await _asentar(t);
    expect(find.text('R 11111'), findsOneWidget);
    await captura(t, 'remolque');
  });

  probar('diagrama: las franjas de los ejes miden 48 o más y no se pisan', (t) async {
    await abrir(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    for (final ejes in [
      [1, 2, 3],
      [1, 2],
    ]) {
      final zonas = [for (final e in ejes) t.getRect(find.byKey(Key('zona-$e')))];
      for (final (i, z) in zonas.indexed) {
        expect(z.height, greaterThanOrEqualTo(48), reason: 'eje ${ejes[i]} de ${ejes.length}');
        if (i > 0) expect(z.top, greaterThanOrEqualTo(zonas[i - 1].bottom - .01));
      }
      await t.tap(find.text('Remolque'));
      await _asentar(t);
    }
  });

  probar('requinteo sin señal: exige el torque, cierra la tarea y queda por enviar', (t) async {
    final base = await abrir(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.text('Vencida hace 100 km').last);
    await _asentar(t);
    await t.enterText(find.byKey(const Key('dato-torque_nm')), '90');
    await t.tap(find.text('Guardar requinteo'));
    await t.pump();
    expect(find.textContaining('el mínimo es 400 N·m'), findsOneWidget);
    await captura(t, 'requinteo');
    await t.enterText(find.byKey(const Key('dato-torque_nm')), '610,5');
    await t.enterText(find.byKey(const Key('km-tarea')), '152150');
    await _demorarse(t);
    await t.pump();
    await t.tap(find.text('Guardar requinteo'));
    await _asentar(t);
    expect(find.text('Vencida hace 100 km'), findsNothing);
    expect(find.text('152.150 km'), findsOneWidget);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola) c.tabla], ['lecturas_km', 'intervenciones']);
    expect({for (final c in cola) c.grupo}, hasLength(1));
    final datos = jsonDecode(cola.last.datos) as Map;
    expect(datos['mediciones'], {'torque_nm': 610.5});
    expect((datos['tarea_id'], datos['posicion_id'], datos['resultado'], datos['km']), ('t1', 'v1-T2-I-LLA-EXT', 'aprobado', 152150));
    expect(await _segundos(t, base, 'intervenciones'), greaterThanOrEqualTo(1));
    // Si el servidor no lo acepta, la tarea vuelve a estar pendiente.
    await t.runAsync(() => base.rechazar({cola.last.n: 'no'}));
    await _asentar(t);
    expect(find.text('Vencida hace 110 km'), findsOneWidget);
  });

  /// Abre la llanta exterior izquierda del eje 2 y toca "Cambiar pieza".
  Future<void> irACambio(WidgetTester t) async {
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.byKey(const Key('zona-2')));
    await _asentar(t);
    await t.tap(find.text('Llanta exterior').first);
    await _asentar(t);
    await t.scrollUntilVisible(find.text('Cambiar repuesto'), 100, scrollable: find.byType(Scrollable).last);
    await t.ensureVisible(find.text('Cambiar repuesto'));
    await _asentar(t);
    await t.tap(find.text('Cambiar repuesto'));
    await _asentar(t);
  }

  probar('cambio de pieza sin señal: registra la nueva y retira la que sale, en orden', (t) async {
    final base = await abrir(t);
    await irACambio(t);
    expect(find.text('LL-087, Marca A, desde los 140.000 km'), findsOneWidget);
    await t.tap(find.text('Guardar cambio'));
    await _asentar(t);
    expect(find.text('Elija por qué se retira la pieza que sale.'), findsOneWidget);
    await t.tap(find.text('Desgaste'));
    await t.enterText(find.byKey(const Key('codigo')), 'll-200');
    await _asentar(t);
    expect(find.text('Es una pieza nueva.'), findsOneWidget);
    await captura(t, 'cambio');
    await t.ensureVisible(find.byKey(const Key('km-cambio')));
    await t.enterText(find.byKey(const Key('km-cambio')), '139000');
    await t.tap(find.text('Guardar cambio'));
    await _asentar(t);
    expect(find.textContaining('se instaló a los 140.000 km'), findsOneWidget);
    await t.enterText(find.byKey(const Key('km-cambio')), '152140');
    await _asentar(t);
    expect(find.textContaining('a los 152.240 km', skipOffstage: false), findsOneWidget);
    await _demorarse(t);
    await t.tap(find.text('Guardar cambio'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect(
      [for (final c in cola) (c.tabla, c.operacion)],
      [('piezas', 'insert'), ('instalaciones', 'cerrar'), ('instalaciones', 'insert'), ('intervenciones', 'insert')],
    );
    expect({for (final c in cola) c.grupo}, hasLength(1));
    final hecho = jsonDecode(cola.last.datos) as Map;
    expect((hecho['pieza_sale_id'], hecho['pieza_entra_id']), ('ll1', cola.first.filaId));
    expect(await _segundos(t, base, 'intervenciones'), greaterThanOrEqualTo(1));
    expect((jsonDecode(cola.first.datos) as Map)['codigo'], 'LL-200');
    final puesta = await t.runAsync(() => base.piezaInstalada('v1-T2-I-LLA-EXT').getSingle());
    expect(puesta!.codigo, 'LL-200');
  });

  // CAM-31: un aviso pequeño sobre el dibujo por cada cosa que cambió en el vehículo.
  String? marcada(WidgetTester t) => t.widget<Diagrama>(find.byType(Diagrama)).avisada;
  Future<void> esperarAviso(WidgetTester t) async {
    await t.pump(duracionAviso);
    await _asentar(t);
  }

  probar('avisos de cambios: la primera vez solo el último, y lo que llega sale de a uno con la pieza marcada (CAM-31)', (t) async {
    String hace(int horas) => DateTime.now().subtract(Duration(hours: horas)).toUtc().toIso8601String();
    Map<String, Object?> hecho(String id, String posicion, String tipo, int horas, {String? resultado, String? anulado}) => {
      'id': id,
      'vehiculo_id': 'v1',
      'posicion_id': 'v1-$posicion',
      'tipo': tipo,
      'km': 150000,
      'realizado_en': hace(horas),
      'realizado_por': 'u2',
      'resultado': resultado,
      'anulado_por': anulado,
    };
    final base = await abrir(
      t,
      antes: (b) => b.aplicarPagina(
        {
          'intervenciones': [hecho('a1', 'T1-I-LLA', 'cambio_pieza', 50), hecho('a2', 'T2-D-FRE', 'inspeccion', 30, resultado: 'aprobado')],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    // Es la primera vez que se abre en este celular: solo lo último, no todo el historial.
    expect(find.text('Revisado, está bien: Freno (bandas, campana, racha), eje 2, lado derecho'), findsOneWidget);
    expect(find.textContaining('Se cambió'), findsNothing);
    expect(marcada(t), 'T2-D-FRE');
    await esperarAviso(t);
    expect(find.byKey(const Key('aviso-cambio')), findsNothing);
    expect(marcada(t), isNull);

    // Llegan al sincronizar: tres de a uno, del más viejo al más nuevo. El anulado no se avisa.
    await t.runAsync(
      () => base.aplicarPagina(
        {
          'intervenciones': [
            hecho('b1', 'T2-I-BAL-GRA', 'cambio_pieza', 2),
            hecho('b2', 'T2-D-BAL-GRA', 'cambio_pieza', 1),
            hecho('b3', 'T3-I-LLA-EXT', 'inspeccion', 0, resultado: 'rechazado'),
            hecho('b4', 'T1-D-LLA', 'cambio_pieza', 0, anulado: 'u3'),
          ],
        },
        7,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await _asentar(t);
    expect(find.text('Se cambió: Grapas en U, eje 2, lado izquierdo'), findsOneWidget);
    expect(find.textContaining('Marta Ruiz, '), findsOneWidget);
    expect(find.text('+2'), findsOneWidget);
    // Las grapas no se dibujan: se marca su ballesta.
    expect(marcada(t), 'T2-I-BAL');
    // Tocarlo pasa al siguiente.
    await t.tap(find.byKey(const Key('aviso-cambio')));
    await _asentar(t);
    expect(find.text('Se cambió: Grapas en U, eje 2, lado derecho'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
    expect(marcada(t), 'T2-D-BAL');
    await esperarAviso(t);
    expect(find.text('Revisado, no pasó: Llanta exterior, eje 3, lado izquierdo'), findsOneWidget);
    expect(find.textContaining('+'), findsNothing);
    await esperarAviso(t);
    expect(find.byKey(const Key('aviso-cambio')), findsNothing);
    expect(find.textContaining('eje 1, lado derecho'), findsNothing);

    // Lo que ya se avisó en este celular no se repite.
    await t.binding.handlePopRoute();
    await _asentar(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    expect(find.byKey(const Key('aviso-cambio')), findsNothing);

    // La captura, con otros dos por delante. Va al final: mientras se toma, el aviso sigue su curso.
    await t.runAsync(
      () => base.aplicarPagina(
        {
          'intervenciones': [
            hecho('c1', 'T2-I-BAL-GRA', 'cambio_pieza', 0),
            hecho('c2', 'T2-D-BAL-GRA', 'cambio_pieza', 0),
            hecho('c3', 'T2-I-FRE', 'inspeccion', 0, resultado: 'observacion'),
          ],
        },
        8,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await _asentar(t);
    expect(find.text('+2'), findsOneWidget);
    await captura(t, 'aviso-de-cambio');
  });

  probar('avisos de cambios: el cambio que se guarda se avisa al volver al dibujo (CAM-31)', (t) async {
    await abrir(t);
    await irACambio(t);
    await t.tap(find.text('Desgaste'));
    await t.enterText(find.byKey(const Key('codigo')), 'll-300');
    await _asentar(t);
    await t.tap(find.text('Guardar cambio'));
    await _asentar(t);
    expect(find.text('Guardar cambio'), findsNothing);
    expect(find.text('Se cambió: Llanta exterior, eje 2, lado izquierdo'), findsOneWidget);
    expect(find.textContaining('Juan Pérez, '), findsOneWidget);
    expect(marcada(t), 'T2-I-LLA-EXT');
    await captura(t, 'aviso-al-guardar');
    await esperarAviso(t);
    expect(find.byKey(const Key('aviso-cambio')), findsNothing);
  });

  probar('cambio de pieza: usa la de bodega sin volver a crearla', (t) async {
    final base = await abrir(t);
    await irACambio(t);
    await t.tap(find.text('Daño'));
    await t.enterText(find.byKey(const Key('codigo')), 'LL-087');
    await _asentar(t);
    await t.tap(find.text('Guardar cambio'));
    await _asentar(t);
    expect(find.textContaining('Esa es la pieza que sale'), findsOneWidget);
    await t.enterText(find.byKey(const Key('codigo')), 'LL-09');
    await _asentar(t);
    expect(find.textContaining('LL-091'), findsNothing); // instalada en otro lado: no se sugiere
    await t.tap(find.text('LL-090, Marca B'));
    await _asentar(t);
    expect(find.byKey(const Key('marca')), findsNothing);
    await t.tap(find.text('Guardar cambio'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola) c.tabla], ['instalaciones', 'instalaciones', 'intervenciones']);
    expect((jsonDecode(cola.last.datos) as Map)['pieza_entra_id'], 'll2');
  });

  probar('mover una pieza instalada en otro lado: avisa, la retira de allí y suma sus kilómetros', (t) async {
    final base = await abrir(t);
    await irACambio(t);
    await t.tap(find.text('Rotación'));
    await t.enterText(find.byKey(const Key('codigo')), 'LL-091');
    await _asentar(t);
    expect(find.textContaining('Al guardar se retira de allí'), findsOneWidget);
    await t.tap(find.text('Guardar cambio'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect(
      [for (final c in cola) (c.operacion, c.filaId.length < 5 ? c.filaId : 'nuevo')],
      [('cerrar', 'i1'), ('cerrar', 'i3'), ('insert', 'nuevo'), ('insert', 'nuevo')],
    );
    expect(jsonDecode(cola[1].datos), containsPair('km_hasta', 152140));
    await t.ensureVisible(find.text('Ver ficha e historial'));
    await _asentar(t);
    await t.tap(find.text('Ver ficha e historial'));
    await _asentar(t);
    expect(find.text('LL-091'), findsOneWidget);
    expect(find.textContaining('Ha rodado 12.140 km'), findsOneWidget);
    expect(find.textContaining('sigue instalada'), findsOneWidget);
    expect(find.textContaining('se retiró por rotación'), findsOneWidget);
    await captura(t, 'ficha-pieza');
  });

  probar('inspección rechazada pone la pieza en rojo; otra aprobada la limpia', (t) async {
    final base = await abrir(t);
    await t.tap(find.text('TTD 330'));
    await _asentar(t);
    // Este vehículo no tiene posiciones en la prueba: se usa el TTA 001.
    await t.tap(find.byTooltip('Volver'));
    await _asentar(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.byKey(const Key('zona-3')));
    await _asentar(t);
    await t.tap(find.text('Llanta interior').first);
    await _asentar(t);
    Future<void> inspeccionar(String resultado) async {
      await t.scrollUntilVisible(find.text('Inspeccionar'), 100, scrollable: find.byType(Scrollable).last);
      await _asentar(t);
      await t.tap(find.text('Inspeccionar'));
      await _asentar(t);
      await t.tap(find.text(resultado));
      await t.pump();
      if (resultado != 'Aprobado') {
        await t.enterText(find.byKey(const Key('notas')), 'Corte en el flanco');
        await t.pump();
        await t.ensureVisible(find.byKey(const Key('tomar-foto')));
        await _asentar(t);
        await t.tap(find.byKey(const Key('tomar-foto')));
        await _asentar(t);
      }
      await _demorarse(t);
      await t.tap(find.text('Guardar inspección'));
      await _asentar(t);
      expect(await _segundos(t, base, 'intervenciones'), greaterThanOrEqualTo(1));
    }

    await inspeccionar('Rechazado');
    expect(find.text('La última inspección no pasó'), findsOneWidget);
    await inspeccionar('Aprobado');
    expect(find.text('La última inspección no pasó'), findsNothing);
  });

  probar('la jefa busca y registra piezas en bodega con proveedor nuevo', (t) async {
    final base = await abrir(t, sesion: _jefa);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    expect(find.text('LL-090'), findsOneWidget);
    await t.tap(find.text('Instaladas'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('buscar-pieza')), 'll-08');
    await _asentar(t);
    expect(find.text('LL-087'), findsOneWidget);
    expect(find.text('LL-091'), findsNothing);
    await captura(t, 'piezas');
    await t.tap(find.text('Registrar repuesto'));
    await _asentar(t);
    await t.tap(find.text('Llanta'));
    await t.enterText(find.byKey(const Key('codigo')), 'll-090');
    await t.tap(find.text('Guardar repuesto'));
    await _asentar(t);
    expect(find.text('El código LL-090 ya existe.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('codigo')), 'll-300');
    await t.ensureVisible(find.byKey(const Key('costo')));
    await t.enterText(find.byKey(const Key('proveedor')), 'Llantas del Sur');
    await t.enterText(find.byKey(const Key('costo')), '1850000');
    await t.pump();
    await t.tap(find.text('Guardar repuesto'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola) c.tabla], ['proveedores', 'piezas']);
    final pieza = jsonDecode(cola.last.datos) as Map;
    expect((pieza['codigo'], pieza['costo_cop'], pieza['proveedor_id']), ('LL-300', 1850000, cola.first.filaId));
  });

  probar('cambio de pieza: con dos clases de llanta propone la de la que sale y deja elegir', (t) async {
    final base = await abrir(
      t,
      antes: (b) => b.aplicarPagina(
        {
          'tipos_pieza': [
            {'id': 'tt', 'codigo': 'LLA-T', 'nombre': 'Llanta de tracción', 'sistema': 'ruedas', 'tipo_posicion': 'LLA', 'activo': true},
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await irACambio(t);
    await t.tap(find.text('Otro'));
    await t.ensureVisible(find.text('Llanta de tracción'));
    await _asentar(t);
    await t.tap(find.text('Llanta de tracción'));
    await _asentar(t);
    await t.tap(find.text('Guardar cambio'));
    await _asentar(t);
    final pieza = jsonDecode((await t.runAsync(() => base.cola().get()))!.first.datos) as Map;
    expect(pieza['tipo_pieza_id'], 'tt');
    expect(pieza['codigo'], matches(RegExp(r'^INT-[2-9A-Z]{6}$')));
  });

  probar('el motor no ofrece cambio: allí caben varias piezas', (t) async {
    await abrir(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tapAt(t.getTopLeft(find.byKey(const Key('zona-1'))) + const Offset(180, -10));
    await _asentar(t);
    await t.tap(find.text('Motor'));
    await _asentar(t);
    expect(find.text('Repuesto instalado'), findsOneWidget);
    expect(find.text('Registrar repuesto'), findsNothing);
  });

  probar('rechazado: exige motivo y foto, y la tarea sigue pendiente', (t) async {
    final base = await abrir(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.text('Vencida hace 100 km').last);
    await _asentar(t);
    await t.enterText(find.byKey(const Key('dato-torque_nm')), '90');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pump();
    await t.ensureVisible(find.text('Rechazado'));
    await t.pump();
    await t.tap(find.text('Rechazado'));
    await t.pump();
    await t.tap(find.text('Guardar requinteo'));
    await t.pump();
    expect(find.text('Escriba por qué no pasó.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('notas')), 'Espárrago partido');
    await t.pump();
    await t.tap(find.text('Guardar requinteo'));
    await t.pump();
    expect(find.text('Tome al menos una foto de lo que no pasó.'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('tomar-foto')));
    await t.pump();
    await t.tap(find.byKey(const Key('tomar-foto')));
    await _asentar(t);
    await captura(t, 'rechazado');
    await t.tap(find.text('Guardar requinteo'));
    await _asentar(t);
    expect(find.text('Vencida hace 100 km'), findsOneWidget);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola) c.tabla], ['intervenciones', 'fotos']);
    expect({for (final c in cola) c.grupo}, hasLength(1));
    expect((jsonDecode(cola.first.datos) as Map)['mediciones'], {'torque_nm': 90});
    expect((jsonDecode(cola.last.datos) as Map)['intervencion_id'], cola.first.filaId);
  });

  probar('novedad del conductor con foto: se ve en el vehículo y no deja salir', (t) async {
    final base = await abrir(t, sesion: _conductor);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.text('Reportar novedad'));
    await _asentar(t);
    await t.tap(find.text('Guardar novedad'));
    await t.pump();
    expect(find.text('Elija dónde es.'), findsOneWidget);
    await t.tap(find.byKey(const Key('tomar-foto')));
    await _asentar(t);
    await t.tap(find.text('Suspensión'));
    await t.enterText(find.byKey(const Key('descripcion')), 'Grapa floja atrás a la derecha');
    await _asentar(t);
    await captura(t, 'novedad');
    await _demorarse(t);
    await t.tap(find.text('Guardar novedad'));
    await _asentar(t);
    expect(await _segundos(t, base, 'novedades'), greaterThanOrEqualTo(1));
    await t.drag(find.text('Pendientes'), const Offset(0, -500));
    await _asentar(t);
    await t.scrollUntilVisible(find.text('Suspensión: Grapa floja atrás a la derecha'), 100, scrollable: find.byType(Scrollable).last);
    await _asentar(t);
    await captura(t, 'novedad-en-vehiculo');
    await t.tap(find.text('Suspensión: Grapa floja atrás a la derecha'));
    await _asentar(t);
    expect(find.bySemanticsLabel('Foto del registro'), findsOneWidget);
    // El registro llega, pero la foto no: todavía no se puede borrar la base.
    await t.runAsync(() => base.delete(base.outbox).go());
    await t.binding.handlePopRoute();
    await _asentar(t);
    await t.tap(find.byTooltip('Volver'));
    await _asentar(t);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    expect(find.text('1 foto por subir'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Cerrar sesión'), 200, scrollable: find.byType(Scrollable).last);
    expect(t.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Cerrar sesión')).onPressed, isNull);
  });

  probar('la jefa asigna sin señal, cambia y quita; solo envía a quién', (t) async {
    final base = await abrir(t, sesion: _jefa);
    await t.tap(find.text('Tareas').last);
    await _asentar(t);
    expect(find.text('Vencidas 1'), findsOneWidget);
    expect(find.text('Sin asignar 4'), findsOneWidget);
    await t.tap(find.text('Asignar técnico'));
    await _asentar(t);
    expect(find.text('Ana Gómez'), findsNothing); // solo técnicos
    await captura(t, 'asignar');
    await t.tap(find.text('Marta Ruiz'));
    await _asentar(t);
    expect(find.text('Marta Ruiz, cambiar'), findsOneWidget);
    expect(find.text('Sin asignar 3'), findsOneWidget);
    await captura(t, 'vencimientos');
    await t.tap(find.text('Marta Ruiz, cambiar'));
    await _asentar(t);
    await t.tap(find.text('Quitar asignación'));
    await _asentar(t);
    expect(find.text('Sin asignar 4'), findsOneWidget);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect(
      [for (final c in cola) (c.tabla, c.operacion, c.filaId, c.datos)],
      [('tareas_programadas', 'update', 't1', '{"asignada_a":"u2"}'), ('tareas_programadas', 'update', 't1', '{"asignada_a":null}')],
    );
  });

  probar('el técnico ve lo suyo y, al hacerlo, sale de su lista', (t) async {
    await abrir(
      t,
      antes: (b) => b.aplicarPagina(
        {
          'tareas_programadas': [
            {..._t('t1', 'v1', 152040, 'v1-T2-I-LLA-EXT'), 'estado': 'asignada', 'asignada_a': 'u1'},
            {..._t('t3', 'v2', 301850), 'estado': 'asignada', 'asignada_a': 'u2'},
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('Tareas').last);
    await _asentar(t);
    expect(find.text('Mías 1'), findsOneWidget);
    expect(find.textContaining('TTC 118'), findsNothing);
    expect(find.text('Asignar técnico'), findsNothing);
    await captura(t, 'mis-tareas');
    await t.tap(find.text('Vencida hace 100 km'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('dato-torque_nm')), '600');
    await t.tap(find.text('Guardar requinteo'));
    await _asentar(t);
    expect(find.text('Mías 0'), findsOneWidget);
    expect(find.textContaining('No tiene tareas asignadas'), findsOneWidget);
  });

  probar('la lista de tareas aguanta la letra al doble y se toca bien', (t) async {
    await abrir(t, sesion: _jefa, letra: 2);
    await t.tap(find.text('Tareas').last);
    await _asentar(t);
    await captura(t, 'vencimientos-letra-doble');
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(textContrastGuideline));
  });

  probar('registrar vehículo: revisa la placa, explica que necesita señal y conserva lo escrito', (t) async {
    final enviados = <Map<String, Object?>>[];
    late BaseLocal base;
    base = await abrir(
      t,
      sesion: _jefa,
      linea: _Linea((d) async {
        enviados.add(d);
        if (enviados.length == 1) throw const SinConexion();
        // La respuesta se pierde, pero el servidor sí lo creó.
        await base.aplicarPagina(
          {
            'vehiculos': [
              {..._v(d['id']! as String, 'XYZ987', 412000)},
            ],
          },
          9,
          ultima: true,
          dispositivoId: 'd1',
        );
        throw const ErrorApi(409, 'Ya existe un registro con ese dato');
      }),
    );
    await t.tap(find.byTooltip('Registrar vehículo'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('placa')), 'tta 001');
    await t.enterText(find.byKey(const Key('km-inicial')), '412000');
    await t.tap(find.widgetWithText(FilledButton, 'Registrar vehículo'));
    await _asentar(t);
    expect(find.textContaining('Elija la suspensión trasera'), findsOneWidget);
    // Elegir un modelo conocido trae la suspensión que dice su fabricante.
    for (final n in ['Kenworth', 'T680']) {
      await t.ensureVisible(find.text(n));
      await _asentar(t);
      await t.tap(find.text(n));
      await _asentar(t);
    }
    await captura(t, 'registrar-suspension');
    await t.tap(find.widgetWithText(FilledButton, 'Registrar vehículo'));
    await _asentar(t);
    expect(find.text('TTA 001 ya está en la flota.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('placa')), 'xyz-987');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Registrar vehículo'));
    await _asentar(t);
    expect(find.textContaining('necesita señal. Lo que escribió sigue aquí'), findsOneWidget);
    await captura(t, 'registrar-vehiculo');
    await t.tap(find.widgetWithText(FilledButton, 'Registrar vehículo'));
    await _asentar(t);
    expect(enviados.map((d) => d['id']).toSet(), hasLength(1));
    expect(enviados.last, containsPair('placa', 'XYZ987'));
    expect(enviados.last, containsPair('km_inicial', 412000));
    expect((enviados.last['marca'], enviados.last['modelo'], enviados.last['suspension']), ('Kenworth', 'T680', 'neumatica'));
    expect(find.text('XYZ 987'), findsOneWidget); // abrió el vehículo
    expect(find.textContaining('No hay nada vencido ni próximo'), findsOneWidget);
  });

  /// Baja en el panel del vehículo hasta un dato.
  Future<void> bajarHasta(WidgetTester t, String texto) async {
    await t.scrollUntilVisible(find.text(texto), 150, scrollable: find.byType(Scrollable).last);
    await _asentar(t);
    await t.ensureVisible(find.text(texto));
    await _asentar(t);
  }

  probar('editar sin señal envía solo lo que cambió, y dar de baja suelta el remolque', (t) async {
    final base = await abrir(
      t,
      sesion: _jefa,
      antes: (b) => b.aplicarPagina(
        {
          'usuarios': [
            {'id': 'u4', 'nombre': 'Luis Mora', 'rol': 'conductor', 'activo': true},
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await bajarHasta(t, 'Datos del vehículo');
    await captura(t, 'datos-vehiculo');
    await t.tap(find.text('Datos del vehículo'));
    await _asentar(t);
    await t.tap(find.text('Luis Mora'));
    await t.enterText(find.byKey(const Key('marca')), 'Kenworth');
    await t.tap(find.text('Guardar datos'));
    await _asentar(t);
    var cola = (await t.runAsync(() => base.cola().get()))!;
    expect(jsonDecode(cola.single.datos), {'marca': 'Kenworth', 'conductor_id': 'u4'});
    await bajarHasta(t, 'Datos del vehículo');
    // El conductor está más arriba: con más filas abajo, el panel sube más.
    await t.scrollUntilVisible(find.text('Luis Mora'), -100, scrollable: find.byType(Scrollable).last);
    expect(find.text('Luis Mora'), findsOneWidget);
    await bajarHasta(t, 'Datos del vehículo');
    await t.tap(find.text('Datos del vehículo'));
    await _asentar(t);
    await t.ensureVisible(find.text('Dar de baja'));
    await _asentar(t);
    await t.tap(find.text('Dar de baja'));
    await _asentar(t);
    await t.tap(find.text('Dar de baja').last);
    await _asentar(t);
    expect(find.text('TTA 001'), findsNothing);
    cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola.skip(1)) (c.tabla, c.operacion)], [('acoples', 'cerrar'), ('vehiculos', 'update')]);
    // La misma placa se puede volver a activar.
    await t.tap(find.byTooltip('Registrar vehículo'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('placa')), 'TTA001');
    await t.enterText(find.byKey(const Key('km-inicial')), '1');
    await t.ensureVisible(find.text('Ballestas'));
    await _asentar(t);
    await t.tap(find.text('Ballestas'));
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Registrar vehículo'));
    await _asentar(t);
    await t.ensureVisible(find.text('Volver a activarlo'));
    await _asentar(t);
    await t.tap(find.text('Volver a activarlo'));
    await _asentar(t);
    expect(find.text('TTA 001'), findsOneWidget);
  });

  probar('remolque: al engancharlo en otro tracto se suelta del primero', (t) async {
    final base = await abrir(t); // un técnico también puede
    expect(find.byTooltip('Registrar vehículo'), findsNothing);
    await t.tap(find.text('TTC 118'));
    await _asentar(t);
    await bajarHasta(t, 'Sin remolque');
    await t.tap(find.text('Sin remolque'));
    await _asentar(t);
    expect(find.textContaining('Hoy va con TTA 001'), findsOneWidget);
    await captura(t, 'remolque-elegir');
    await t.tap(find.text('R 11111'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola) (c.tabla, c.operacion)], [('acoples', 'cerrar'), ('acoples', 'insert')]);
    final flota = (await t.runAsync(() => base.flota().get()))!;
    expect({for (final v in flota) v.placa: v.remolque}, {'TTA001': null, 'TTC118': 'R11111', 'TTD330': null, 'R11111': null});
  });

  probar('las tareas al día no tapan lo urgente: se ven al pedirlas', (t) async {
    await abrir(t);
    await t.tap(find.text('TTD 330'));
    await _asentar(t);
    expect(find.text('En 9.590 km'), findsNothing);
    await bajarHasta(t, 'Ver 1 tarea al día');
    await t.tap(find.text('Ver 1 tarea al día'));
    await _asentar(t);
    expect(find.text('En 9.590 km'), findsOneWidget);
  });

  probar('la jefa pide el reporte del último año y se abre', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _jefa, linea: linea);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await bajarHasta(t, 'Reporte para auditoría');
    await t.tap(find.text('Reporte para auditoría'));
    await _asentar(t);
    await captura(t, 'reporte');
    await t.tap(find.text('Generar reporte'));
    await _asentar(t);
    final (que, opciones) = linea.pedidos.single;
    expect(que, 'reporte v1');
    expect((opciones['formato'], opciones['incluir_fotos']), ('pdf', true));
    expect(opciones['desde'], startsWith('${DateTime.now().year - 1}-'));
    expect(linea.abiertos, ['https://ejemplo/reporte']);
  });

  probar('el taller marca una novedad como atendida; el conductor no puede', (t) async {
    Future<void> conNovedad(BaseLocal b) => b.aplicarPagina(
      {
        'novedades': [
          {
            'id': 'n1',
            'vehiculo_id': 'v1',
            'descripcion': 'Luces: stop fundido',
            'reportado_en': '2026-12-20T10:00:00Z',
            'reportado_por': 'u1',
            'estado': 'abierta',
          },
        ],
      },
      6,
      ultima: true,
      dispositivoId: 'd1',
    );
    final base = await abrir(t, antes: conNovedad);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await bajarHasta(t, 'Marcar atendida');
    await t.tap(find.text('Marcar atendida'));
    await _asentar(t);
    await t.tap(find.text('Marcar atendida').last);
    await _asentar(t);
    expect(find.text('Luces: stop fundido'), findsNothing);
    final c = (await t.runAsync(() => base.cola().get()))!.single;
    expect((c.tabla, c.operacion, c.datos), ('novedades', 'update', '{"estado":"cerrada"}'));
  });

  Future<void> irABorrar(WidgetTester t) async {
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    await bajarHasta(t, 'Borrar mi cuenta');
    await t.tap(find.text('Borrar mi cuenta'));
    await _asentar(t);
  }

  probar('borrar la cuenta: dice qué se borra, pide la contraseña y confirma (RF-42)', (t) async {
    final linea = _Linea((d) async => d['clave'] == 'mala' ? throw const ErrorApi(403, 'La contraseña no es correcta') : null);
    await abrir(t, linea: linea);
    await irABorrar(t);
    final boton = find.widgetWithText(FilledButton, 'Borrar mi cuenta');
    expect(find.textContaining('necesita señal'), findsOneWidget);
    expect(t.widget<FilledButton>(boton).onPressed, isNull);
    linea.seBorra = const LoQueSeBorra(completa: false, empresa: 'Transportes Demo', individual: false, personas: 3, vehiculos: 4);
    await t.tap(find.text('Reintentar'));
    await _asentar(t);
    expect(find.textContaining('En Transportes Demo se borran'), findsOneWidget);
    expect(find.textContaining('único administrador'), findsNothing);
    await captura(t, 'borrar-persona');
    await t.tap(boton);
    await _asentar(t);
    expect(find.text('Escriba su contraseña.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('clave')), 'mala');
    await t.tap(boton);
    await _asentar(t);
    await t.tap(find.text('Volver'));
    await _asentar(t);
    expect(linea.pedidos, isEmpty, reason: 'sin confirmar no se borra nada');
    await t.tap(boton);
    await _asentar(t);
    await t.tap(find.text('Borrar para siempre'));
    await _asentar(t);
    expect(find.text('La contraseña no es correcta'), findsOneWidget);
    expect(linea.pedidos.single.$2, {'completa': false, 'clave': 'mala'});
  });

  probar('borrar la cuenta: el único administrador ve que se borra la empresa', (t) async {
    final linea = _Linea((_) async {})
      ..seBorra = const LoQueSeBorra(completa: true, empresa: 'Transportes Demo', individual: false, personas: 3, vehiculos: 4);
    await abrir(t, sesion: _admin, linea: linea);
    await irABorrar(t);
    expect(find.textContaining('Vehículos: 4. Personas: 3.'), findsOneWidget);
    expect(find.textContaining('único administrador'), findsOneWidget);
    await captura(t, 'borrar-empresa');
  });

  probar('borrar la cuenta: quien entra con Google confirma con Google', (t) async {
    final google = _Google();
    final linea = _Linea((_) async => throw const ErrorApi(409, 'Cambió'))
      ..seBorra = const LoQueSeBorra(completa: true, empresa: 'Pedro Dueño', individual: true, personas: 1, vehiculos: 1);
    await abrir(t, sesion: _dueno, linea: linea, google: google);
    await irABorrar(t);
    expect(find.byKey(const Key('clave')), findsNothing);
    await captura(t, 'borrar-personal');
    Future<void> borrar() async {
      await t.tap(find.text('Confirmar con Google y borrar'));
      await _asentar(t);
      await t.tap(find.text('Borrar para siempre'));
      await _asentar(t);
    }

    await borrar();
    expect((google.veces, linea.pedidos.length), (1, 0), reason: 'canceló en Google');
    google.quien = (correo: 'pedro@gmail.com', token: 'x.y.z');
    await borrar();
    expect(linea.pedidos.single.$2, {'completa': true, 'google': 'x.y.z'});
    expect(find.text('Cambió'), findsOneWidget);
  });

  probar('contraseña: revisa antes de enviar y dice lo que respondió el servidor', (t) async {
    final linea = _Linea((d) async => d['actual'] == 'mala' ? throw const ErrorApi(400, 'La clave actual no es correcta') : null);
    await abrir(t, linea: linea);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    expect(find.text('Usuarios'), findsNothing);
    await t.tap(find.text('Contraseña'));
    await _asentar(t);
    final boton = find.widgetWithText(FilledButton, 'Cambiar contraseña');
    await t.enterText(find.byKey(const Key('actual')), 'mala');
    await t.enterText(find.byKey(const Key('nueva')), 'corta');
    await t.tap(boton);
    await _asentar(t);
    expect(find.textContaining('al menos 10'), findsOneWidget);
    await t.enterText(find.byKey(const Key('nueva')), 'una-clave-larga');
    await t.enterText(find.byKey(const Key('otra')), 'una-clave-larga');
    await t.tap(boton);
    await _asentar(t);
    expect(find.text('La clave actual no es correcta'), findsOneWidget);
    await t.enterText(find.byKey(const Key('actual')), 'buena');
    await t.tap(boton);
    await _asentar(t);
    expect(find.text('Contraseña cambiada'), findsOneWidget);
  });

  probar('la administradora crea un usuario y ve su contraseña una sola vez; desactiva a otro', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _admin, linea: linea);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    await captura(t, 'perfil-administrador');
    await t.tap(find.text('Usuarios'));
    await _asentar(t);
    await captura(t, 'usuarios');
    await t.tap(find.text('Crear usuario'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('nombre')), 'Luis Mora');
    await t.enterText(find.byKey(const Key('contacto')), '300 123');
    await t.tap(find.widgetWithText(FilledButton, 'Crear usuario'));
    await _asentar(t);
    expect(find.textContaining('correo o un teléfono válido'), findsOneWidget);
    await t.enterText(find.byKey(const Key('contacto')), '300 123 4567');
    await _asentar(t);
    await captura(t, 'crear-usuario');
    await t.tap(find.widgetWithText(FilledButton, 'Crear usuario'));
    await _asentar(t);
    final (_, datos) = linea.pedidos.single;
    expect((datos['nombre'], datos['rol'], datos['telefono']), ('Luis Mora', 'conductor', '300 123 4567'));
    expect(datos['clave'], matches(RegExp(r'^[a-z2-9]{4}-[a-z2-9]{4}-[a-z2-9]{4}$')));
    expect(find.text('${datos['clave']}'), findsOneWidget);
    await t.tap(find.text('Ya la anoté'));
    await _asentar(t);
    await t.tap(find.text('Marta Ruiz'));
    await _asentar(t);
    await t.ensureVisible(find.text('Desactivar'));
    await _asentar(t);
    await t.tap(find.text('Desactivar'));
    await _asentar(t);
    await t.tap(find.text('Desactivar').last);
    await _asentar(t);
    expect(linea.pedidos.last.$1, 'usuario u2');
    expect(linea.pedidos.last.$2, {'activo': false});
  });

  /// Lo que se necesita para administrar: papeles, compras, gastos y un mínimo en bodega.
  Future<void> paraAdministrar(BaseLocal b) {
    String en(int dias) => DateTime.now().add(Duration(days: dias)).toIso8601String().substring(0, 10);
    return b.aplicarPagina(
      {
        'usuarios': [
          {'id': 'c1', 'nombre': 'Hernán Díaz', 'rol': 'conductor', 'activo': true},
        ],
        'documentos': [
          {'id': 'd1', 'vehiculo_id': 'v1', 'tipo': 'soat', 'numero': 'P-88', 'entidad': 'Aseguradora X', 'vence': en(-3), 'activo': true},
          {'id': 'd2', 'usuario_id': 'c1', 'tipo': 'licencia', 'vence': en(12), 'activo': true},
        ],
        'solicitudes': [
          {
            'id': 's1',
            'descripcion': 'Compresor de aire',
            'valor_cop': 900000,
            'vehiculo_id': 'v1',
            'pedido_por': 'u1',
            'creado_en': '${en(-1)}T10:00:00Z',
          },
          {'id': 's2', 'descripcion': 'Filtros', 'cantidad': 6, 'pedido_por': 'u3', 'creado_en': '${en(-2)}T10:00:00Z'},
        ],
        'gastos': [
          {'id': 'g1', 'vehiculo_id': 'v1', 'categoria': 'grua', 'valor_cop': 500000, 'fecha': en(0), 'factura': 'FE-1'},
          {'id': 'g2', 'categoria': 'tramites', 'descripcion': 'Peritaje', 'valor_cop': 120000, 'fecha': en(0)},
        ],
        'tipos_pieza': [
          {
            'id': 'tl',
            'codigo': 'LLA',
            'nombre': 'Llanta',
            'sistema': 'ruedas',
            'tipo_posicion': 'LLA',
            'activo': true,
            'minimo_bodega': 4,
          },
        ],
      },
      9,
      ultima: true,
      dispositivoId: 'd1',
    );
  }

  Future<List<OutboxData>> cola(WidgetTester t, BaseLocal b) async => (await t.runAsync(() => b.cola().get()))!;

  probar('resumen: gasto del mes, papeles, compras, bodega y vehículos parados; el técnico no lo ve', (t) async {
    await abrir(t, sesion: _admin, antes: paraAdministrar);
    await t.tap(find.text('Resumen'));
    await _asentar(t);
    expect(find.text('\$ 620.000'), findsOneWidget);
    await captura(t, 'resumen');
    await bajarHasta(t, 'Ningún vehículo está parado.');
    expect(find.text('1 vencido, 1 por vencer'), findsOneWidget);
    expect(find.text('2 por aprobar'), findsOneWidget);
    expect(find.text('Quedan pocos de 1 clase'), findsOneWidget);
    await captura(t, 'resumen-abajo');
  });

  probar('resumen: solo para quien administra la flota', (t) async {
    await abrir(t);
    expect(find.text('Resumen'), findsNothing);
  });

  probar('papeles: lo que vence primero, renovar uno y agregar una licencia sin número', (t) async {
    final base = await abrir(t, sesion: _admin, antes: paraAdministrar);
    await t.tap(find.text('Resumen'));
    await _asentar(t);
    await bajarHasta(t, 'Papeles');
    await t.tap(find.text('Papeles'));
    await _asentar(t);
    expect(find.textContaining('Venció hace 3 días'), findsOneWidget);
    await captura(t, 'papeles');
    await t.tap(find.text('SOAT'));
    await _asentar(t);
    await captura(t, 'papel-editar');
    await t.enterText(find.byKey(const Key('numero')), 'P-99');
    await t.tap(find.text('Guardar papel'));
    await _asentar(t);
    var c = (await cola(t, base)).single;
    expect((c.tabla, c.operacion, c.filaId, c.datos), ('documentos', 'update', 'd1', '{"numero":"P-99"}'));
    await t.tap(find.text('Agregar un papel'));
    await _asentar(t);
    await t.tap(find.text('Guardar papel'));
    await _asentar(t);
    expect(find.text('Elija el vehículo.'), findsOneWidget);
    await t.tap(find.text('De un conductor'));
    await _asentar(t);
    await t.tap(find.text('Hernán Díaz'));
    await _asentar(t);
    expect(find.byKey(const Key('numero')), findsNothing, reason: 'RN-22');
    await captura(t, 'papel-licencia');
    await t.ensureVisible(find.text('Elegir fecha'));
    await t.tap(find.text('Elegir fecha'));
    await _asentar(t);
    await t.tap(find.textContaining(RegExp(r'^(OK|Aceptar|ACEPTAR)$')));
    await _asentar(t);
    await t.tap(find.text('Guardar papel'));
    await _asentar(t);
    c = (await cola(t, base)).last;
    expect((jsonDecode(c.datos) as Map).keys, unorderedEquals(['tipo', 'usuario_id', 'vence']));
  });

  probar('compras: la administradora aprueba una y rechaza otra con el motivo', (t) async {
    final linea = _Linea((_) async {});
    final base = await abrir(t, sesion: _admin, antes: paraAdministrar, linea: linea);
    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    await tocarFuera(t, 'Pedidos de compra');
    await _asentar(t);
    await captura(t, 'compras');
    await t.tap(find.text('Aprobar').first);
    await _asentar(t);
    await t.tap(find.text('Aprobar').last);
    await _asentar(t);
    await t.tap(find.text('Rechazar'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('texto')), 'Hay en bodega');
    await _asentar(t);
    await captura(t, 'compra-rechazar');
    await t.tap(find.text('Rechazar').last);
    await _asentar(t);
    expect(find.text('Rechazada: Hay en bodega'), findsOneWidget);
    expect(
      [for (final c in await cola(t, base)) (c.filaId, c.datos)],
      [('s1', '{"estado":"aprobada"}'), ('s2', '{"estado":"rechazada","respuesta":"Hay en bodega"}')],
    );
    await t.tap(find.text('Cambiar desde qué valor se aprueban'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('limite')), '100000');
    await captura(t, 'compras-limite');
    await t.tap(find.text('Guardar'));
    await _asentar(t);
    expect(linea.pedidos.single.$2, {'valor': 100000});
  });

  probar('compras: el técnico pide, pero no aprueba', (t) async {
    final base = await abrir(t, antes: paraAdministrar);
    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    await tocarFuera(t, 'Pedir una compra o ver las pedidas');
    await _asentar(t);
    expect(find.text('Aprobar'), findsNothing);
    await t.tap(find.text('Pedir una compra'));
    await _asentar(t);
    await t.tap(find.text('Pedir la compra'));
    await _asentar(t);
    expect(find.text('Escriba qué hay que comprar.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('que')), 'Bombillos');
    await t.enterText(find.byKey(const Key('cantidad')), '4');
    await _asentar(t);
    await captura(t, 'compra-nueva');
    await t.tap(find.text('Pedir la compra'));
    await _asentar(t);
    expect((await cola(t, base)).single.datos, '{"descripcion":"Bombillos","cantidad":4}');
    expect(find.text('4 × Bombillos'), findsOneWidget);
  });

  probar('gastos: anota uno y anula otro con su motivo', (t) async {
    final base = await abrir(t, sesion: _admin, antes: paraAdministrar);
    await t.tap(find.text('Resumen'));
    await _asentar(t);
    await t.tap(find.text('Ver y anotar gastos'));
    await _asentar(t);
    await captura(t, 'gastos');
    await t.tap(find.text('Peritaje'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('texto')), 'Repetido');
    await _asentar(t);
    await t.tap(find.text('Anular'));
    await _asentar(t);
    expect(find.text('Anulado: Repetido'), findsOneWidget);
    await t.tap(find.text('Anotar un gasto'));
    await _asentar(t);
    await t.tap(find.text('Mano de obra'));
    await t.enterText(find.byKey(const Key('valor')), '350000');
    await _asentar(t);
    // CAM-29: quien cobró queda como proveedor, con su NIT, y el número crea su factura.
    for (final (clave, texto) in [('proveedor', 'Taller El Ejemplo'), ('nit', '900123456-8'), ('factura', 'T-77')]) {
      await t.ensureVisible(find.byKey(Key(clave)));
      await t.enterText(find.byKey(Key(clave)), texto);
      await _asentar(t);
    }
    await captura(t, 'gasto-nuevo');
    await t.tap(find.text('Guardar gasto'));
    await _asentar(t);
    final c = await cola(t, base);
    expect((c.first.operacion, c.first.datos), ('anular', '{"motivo_anulacion":"Repetido"}'));
    expect(
      [for (final x in c.skip(1)) (x.tabla, x.operacion)],
      [('proveedores', 'insert'), ('facturas_compra', 'insert'), ('gastos', 'insert')],
    );
    expect(jsonDecode(c[1].datos), {'nombre': 'Taller El Ejemplo', 'nit': '900123456-8'});
    expect(jsonDecode(c[2].datos), allOf(containsPair('numero', 'T-77'), containsPair('proveedor_id', c[1].filaId)));
    expect(
      jsonDecode(c.last.datos),
      allOf(
        containsPair('categoria', 'mano_de_obra'),
        containsPair('valor_cop', 350000),
        containsPair('proveedor_id', c[1].filaId),
        containsPair('factura_compra_id', c[2].filaId),
      ),
    );
  });

  probar('facturas de compra: se completan desde Para el contador, y avisa el pago en efectivo que no se acepta', (t) async {
    final hoy = DateTime.now().toIso8601String().substring(0, 10);
    final base = await abrir(
      t,
      sesion: _admin,
      antes: (b) => b.aplicarPagina(
        {
          'proveedores': [
            {'id': 'pr1', 'nombre': 'Llantas La Muestra', 'nit': '900123456-8'},
            {'id': 'pr2', 'nombre': 'Taller El Ejemplo', 'nit': '800123456-1', 'tipo_documento': 'nit', 'dv': 1},
          ],
          'facturas_compra': [
            {'id': 'f1', 'proveedor_id': 'pr1', 'numero': 'FE-2031', 'fecha': hoy},
            {
              'id': 'f2',
              'proveedor_id': 'pr2',
              'numero': 'T-77',
              'fecha': hoy,
              'tipo_soporte': 'factura_electronica',
              'subtotal_cop': 300000,
              'iva_cop': 57000,
              'total_cop': 357000,
              'forma_pago': 'transferencia',
            },
          ],
          'piezas': [
            for (final (id, costo) in [('k1', 2500000), ('k2', 2500000)])
              {'id': id, 'tipo_pieza_id': 'tl', 'proveedor_id': 'pr1', 'factura_compra_id': 'f1', 'costo_cop': costo, 'fecha_compra': hoy},
          ],
          'gastos': [
            {'id': 'g1', 'categoria': 'mano_de_obra', 'valor_cop': 357000, 'fecha': hoy, 'proveedor_id': 'pr2', 'factura_compra_id': 'f2'},
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('Resumen'));
    await _asentar(t);
    await bajarHasta(t, 'Para el contador');
    await t.tap(find.text('Para el contador'));
    await _asentar(t);
    await bajarHasta(t, 'Ver y completar facturas');
    expect(find.text('1 de 2 facturas por completar'), findsOneWidget);
    await captura(t, 'contador-facturas');
    await t.tap(find.text('Ver y completar facturas'));
    await _asentar(t);
    expect(find.text('2 repuestos: \$ 5.000.000'), findsOneWidget);
    expect(find.text('sin tipo de soporte, sin IVA, sin total, sin forma de pago'), findsOneWidget);
    await captura(t, 'facturas');
    await t.tap(find.text('FE-2031 · Llantas La Muestra'));
    await _asentar(t);
    expect(find.text('900123456-8'), findsOneWidget, reason: 'el NIT sale del proveedor');
    await captura(t, 'factura-arriba');
    Future<void> tocar(String texto) async {
      await t.ensureVisible(find.text(texto).first);
      await _asentar(t);
      await t.tap(find.text(texto).first);
      await _asentar(t);
    }

    Future<void> escribir(String clave, String texto) async {
      await t.ensureVisible(find.byKey(Key(clave)));
      await t.enterText(find.byKey(Key(clave)), texto);
      await _asentar(t);
    }

    await tocar('Factura electrónica');
    await escribir('subtotal', '5000000');
    await escribir('iva', '950000');
    expect(find.text('5950000'), findsOneWidget, reason: 'el total es subtotal más IVA');
    await tocar('Efectivo');
    expect(find.textContaining('Un pago en efectivo desde 100 UVT no se acepta como costo'), findsOneWidget);
    await captura(t, 'factura-completar');
    await tocar('Transferencia');
    expect(find.textContaining('Un pago en efectivo desde 100 UVT'), findsNothing);
    await escribir('total', '5950001');
    await t.tap(find.text('Guardar factura'));
    await _asentar(t);
    expect(find.text('El subtotal más el IVA no da el total. Revise los tres.'), findsOneWidget);
    await escribir('total', '5950000');
    await t.tap(find.text('Guardar factura'));
    await _asentar(t);
    final c = await cola(t, base);
    // El tipo de documento y el dígito de verificación, para la exógena, quedan en el proveedor.
    expect([for (final x in c) (x.tabla, x.operacion, x.filaId)], [('proveedores', 'update', 'pr1'), ('facturas_compra', 'update', 'f1')]);
    expect(jsonDecode(c.first.datos), {'tipo_documento': 'nit', 'dv': 8});
    expect(jsonDecode(c.last.datos), {
      'tipo_soporte': 'factura_electronica',
      'subtotal_cop': 5000000,
      'iva_cop': 950000,
      'total_cop': 5950000,
      'forma_pago': 'transferencia',
    });
  });

  probar('repuestos: en un celular pequeño la lista se ve sin bajar', (t) async {
    await abrir(t, sesion: _admin, antes: paraAdministrar);
    t.view.physicalSize = const Size(720, 1280);
    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    await captura(t, 'repuestos-pequeno');
    final primero = find.textContaining('Llanta, ').first;
    expect(primero.hitTestable(), findsOneWidget);
    for (final b in ['Costos', 'Lista de precios', 'En bodega']) {
      expect(find.text(b).hitTestable(), findsOneWidget, reason: b);
    }
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
  });

  probar('bodega: pone un mínimo, y se registran varios repuestos iguales de una vez', (t) async {
    final base = await abrir(t, sesion: _admin, antes: paraAdministrar);
    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    await tocarFuera(t, 'Bodega y mínimos');
    await _asentar(t);
    expect(find.text('Quedan pocos: el mínimo es 4'), findsOneWidget);
    await captura(t, 'inventario');
    await t.tap(find.text('Llanta'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('minimo')), '1');
    await captura(t, 'inventario-minimo');
    await t.tap(find.text('Guardar'));
    await _asentar(t);
    expect((await cola(t, base)).single.datos, '{"minimo_bodega":1}');
    await t.tap(find.text('Registrar repuesto'));
    await _asentar(t);
    await t.tap(find.text('Llanta'));
    await t.ensureVisible(find.byKey(const Key('cantidad')));
    await t.enterText(find.byKey(const Key('cantidad')), '3');
    await _asentar(t);
    await t.tap(find.text('Guardar repuesto'));
    await _asentar(t);
    final piezas = (await cola(t, base)).where((c) => c.tabla == 'piezas').toList();
    expect({for (final p in piezas) (jsonDecode(p.datos) as Map)['codigo']}, hasLength(3));
    expect({for (final p in piezas) p.grupo}, hasLength(1));
  });

  probar('inventario: se cuenta sin señal, lo que falta sale de bodega, se descarga y se anula', (t) async {
    final linea = _Linea((_) async {});
    final base = await abrir(
      t,
      sesion: _admin,
      linea: linea,
      antes: (b) => b.aplicarPagina(
        {
          'piezas': [
            for (final (n, costo) in [(1, 900000), (2, 1000000), (3, 1100000)])
              {
                'id': 'b$n',
                'tipo_pieza_id': 'tl',
                'codigo': 'BO-$n',
                'marca': 'Marca C',
                'estado': 'en_bodega',
                'costo_cop': costo,
                'fecha_compra': '2026-11-0$n',
              },
          ],
        },
        9,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    Finder en(String clave, Finder f) => find.descendant(of: find.byKey(Key('conteo-$clave')), matching: f);
    const b = 'tl|MARCA B|';
    const c = 'tl|MARCA C|';
    Future<void> tocar(Finder f) async {
      await t.ensureVisible(f);
      await _asentar(t);
      await t.tap(f);
      await _asentar(t);
    }

    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    await tocarFuera(t, 'Bodega y mínimos');
    await _asentar(t);
    await tocar(find.text('Hacer inventario'));
    expect(find.text('0 de 2 contados'), findsOneWidget);
    await tocar(find.text('Terminar inventario'));
    expect(find.text('Falta contarlo'), findsNWidgets(2));
    await tocar(en(b, find.text('Están todos')));

    await tocar(en(c, find.text('Contar')));
    await t.enterText(find.byKey(const Key('cuantos')), '2');
    await _asentar(t);
    await tocar(find.text('Guardar'));
    expect(en(c, find.text('Falta 1')), findsOneWidget);
    expect(en(c, find.text('Marque cuáles faltan')), findsOneWidget);
    await tocar(en(c, find.text('BO-1')));
    await tocar(en(c, find.text('BO-2'))); // solo falta uno: queda el último que se marcó
    expect(en(c, find.text('Elija qué pasó')), findsOneWidget);
    await tocar(en(c, find.text('Se perdió')));
    expect(find.text('Elija qué pasó'), findsNothing);
    await t.drag(find.byType(ListView).last, const Offset(0, 1500));
    await _asentar(t);
    expect(find.text('2 de 2 contados'), findsOneWidget);
    await captura(t, 'inventario-contar');
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));

    // A la mitad se puede salir: lo contado sigue ahí.
    await t.tap(find.byType(BackButton).last);
    await _asentar(t);
    await tocar(find.text('Hacer inventario'));
    expect(find.text('2 de 2 contados'), findsOneWidget);
    await tocar(find.text('Terminar inventario'));
    await tocar(find.text('Terminar'));

    final enviado = (await cola(t, base)).single;
    expect((enviado.tabla, enviado.operacion), ('inventarios', 'insert'));
    final lineas = (jsonDecode(enviado.datos) as Map)['lineas'] as List;
    expect(lineas, hasLength(2));
    expect(
      lineas.last,
      allOf(
        containsPair('esperada', 3),
        containsPair('contada', 2),
        containsPair('valor', 2000000),
        containsPair('motivo', 'Se perdió'),
        containsPair('faltan', ['b2']),
      ),
    );
    final quedan = (await t.runAsync(() => base.enBodega().get()))!;
    expect({for (final p in quedan) p.id}, {'ll2', 'b1', 'b3'});
    expect((await t.runAsync(() => base.select(base.conteo).get())), isEmpty);
    expect(find.text('Debía haber 3 y había 2'), findsOneWidget);
    await captura(t, 'inventario-hecho');

    await tocar(find.text('PDF'));
    expect(linea.pedidos.last.$1, 'inventario');
    expect(linea.abiertos, ['https://ejemplo/inventario']);
    await tocar(find.text('Anular inventario'));
    await t.enterText(find.byKey(const Key('texto')), 'Estaba en otro estante');
    await _asentar(t);
    await tocar(find.text('Anular').last);
    expect((await cola(t, base)).last.datos, '{"motivo_anulacion":"Estaba en otro estante"}');
    expect(find.text('Anulado: Estaba en otro estante'), findsOneWidget);
    await t.tap(find.byType(BackButton).last);
    await _asentar(t);
    await tocar(find.text('Inventarios anteriores'));
    await captura(t, 'inventarios');
    expect(find.text('Anulado: Estaba en otro estante'), findsOneWidget);
  });

  // RF-64
  Future<void> Function(BaseLocal) empresa({required String superusuario, required bool permite}) =>
      (b) => b.aplicarPagina(
        {
          'empresas': [
            {'id': 'e', 'nombre': 'Transportes Demo', 'admin_agrega_vehiculos': permite},
          ],
          'usuarios': [
            {
              'id': _admin.usuarioId,
              'nombre': _admin.nombre,
              'rol': 'administrador',
              'activo': true,
              'superusuario': superusuario == _admin.usuarioId,
            },
            {'id': 'otra', 'nombre': 'Luz Marina', 'rol': 'administrador', 'activo': true, 'superusuario': superusuario == 'otra'},
          ],
        },
        9,
        ultima: true,
        dispositivoId: 'd1',
      );

  probar('superusuario: decide si los administradores agregan vehículos, y a él nada se lo impide', (t) async {
    final linea = _Linea((_) async {});
    await abrir(
      t,
      sesion: _admin,
      linea: linea,
      antes: empresa(superusuario: _admin.usuarioId, permite: false),
    );
    expect(find.byTooltip('Registrar vehículo'), findsOneWidget);
    await _ir(t, '/usuarios');
    await captura(t, 'superusuario');
    expect(t.widget<SwitchListTile>(find.byKey(const Key('admin-agrega'))).value, isFalse);
    await t.tap(find.byKey(const Key('admin-agrega')));
    await _asentar(t);
    expect(linea.pedidos.single.$1, 'vehiculos');
    expect(linea.pedidos.single.$2, {'si': true});
  });

  probar('superusuario: el administrador sin permiso no ve cómo agregar vehículos ni le edita la cuenta', (t) async {
    await abrir(
      t,
      sesion: _admin,
      antes: empresa(superusuario: 'otra', permite: false),
    );
    expect(find.byTooltip('Registrar vehículo'), findsNothing);
    await _ir(t, '/usuarios');
    expect(find.byKey(const Key('admin-agrega')), findsNothing);
    await t.tap(find.text('Luz Marina'));
    await _asentar(t);
    expect(find.text('Editar usuario'), findsNothing);
  });

  probar('fuera de servicio: se marca con el motivo, se ve en Flota y vuelve', (t) async {
    final base = await abrir(t, sesion: _admin, antes: paraAdministrar);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await bajarHasta(t, 'En servicio');
    await captura(t, 'vehiculo-papeles');
    await t.tap(find.text('En servicio'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('texto')), 'Motor fundido');
    await _asentar(t);
    await captura(t, 'parar');
    await t.tap(find.text('Sacar de servicio').last);
    await _asentar(t);
    await t.tap(find.byTooltip('Volver').first);
    await _asentar(t);
    expect(find.text('Fuera de servicio desde hoy: Motor fundido'), findsOneWidget);
    await captura(t, 'flota-parado');
    expect(jsonDecode((await cola(t, base)).single.datos), containsPair('parado_motivo', 'Motor fundido'));
  });

  probar('bitácora: quién cambió qué, y sigue en la página siguiente', (t) async {
    Hecho h(String tabla, String op, String que, List<Map<String, Object?>> cambios) => Hecho.deJson({
      'en': '2026-12-20T10:00:00Z',
      'tabla': tabla,
      'operacion': op,
      'quien': 'Ana Gómez',
      'placa': 'TTA001',
      'que': que,
      'cambios': cambios,
    });
    final linea = _Linea((_) async {})
      ..hechos = [
        (
          hechos: [
            h('documentos', 'UPDATE', 'X-1', [
              {'campo': 'vence', 'antes': '2026-12-20', 'despues': '2027-12-20'},
              {'campo': 'numero', 'antes': null, 'despues': 'P-9'},
              {'campo': 'costo_cop', 'antes': '1650000', 'despues': '1820000'},
              {'campo': 'rol', 'antes': 'conductor', 'despues': 'tecnico'},
              {'campo': 'vence', 'antes': '2027-01-05', 'despues': '2028-01-05'},
            ]),
          ],
          siguiente: '1',
        ),
        (hechos: [h('lecturas_km', 'INSERT', 'Y-2', const [])], siguiente: null),
      ];
    await abrir(t, sesion: _admin, linea: linea);
    await t.tap(find.text('Resumen'));
    await _asentar(t);
    await bajarHasta(t, 'Quién cambió qué');
    await t.tap(find.text('Quién cambió qué'));
    await _asentar(t);
    expect(find.text('Número: vacío → P-9'), findsOneWidget);
    expect(find.text('Precio: \$ 1.650.000 → \$ 1.820.000'), findsOneWidget);
    expect(find.text('Rol: Conductor → Técnico'), findsOneWidget);
    expect(find.text('Vence: 5/1/2027 → 5/1/2028'), findsOneWidget);
    await t.tap(find.text('Ver más'));
    await _asentar(t);
    expect(find.text('Anotó el kilometraje'), findsOneWidget);
    expect(find.text('No hay más cambios.'), findsOneWidget);
    await captura(t, 'bitacora');
  });

  probar('bitácora: el jefe la abre y sabe que solo ve a su grupo', (t) async {
    final linea = _Linea((_) async {})..hechos = [(hechos: const [], siguiente: null)];
    await abrir(t, sesion: _jefa, linea: linea);
    await t.tap(find.text('Resumen'));
    await _asentar(t);
    await bajarHasta(t, 'Quién cambió qué');
    expect(find.text('Los últimos cambios de su grupo'), findsOneWidget);
    await t.tap(find.text('Quién cambió qué'));
    await _asentar(t);
    expect(find.textContaining('Solo lo que cambia su grupo'), findsOneWidget);
    await captura(t, 'bitacora-jefe');
  });

  probar('grupos: la administradora le asigna técnicos a una jefa', (t) async {
    final linea = _Linea((_) async {});
    await abrir(
      t,
      sesion: _admin,
      linea: linea,
      antes: (b) => b.aplicarPagina(
        {
          'usuarios': [
            {'id': 'u4', 'nombre': 'Óscar Lara', 'rol': 'jefe_taller', 'activo': true, 'correo': 'o@x.co'},
            {'id': 'u3', 'nombre': 'Ana Gómez', 'rol': 'jefe_taller', 'activo': true, 'correo': 'a@x.co'},
            {'id': 'u1', 'nombre': 'Juan Pérez', 'rol': 'tecnico', 'activo': true, 'jefe_id': 'u3'},
            {'id': 'u2', 'nombre': 'Marta Ruiz', 'rol': 'tecnico', 'activo': true, 'jefe_id': 'u4'},
          ],
        },
        9,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    await t.tap(find.text('Usuarios'));
    await _asentar(t);
    expect(find.textContaining('grupo de Óscar Lara'), findsOneWidget);
    await captura(t, 'usuarios-grupos');
    await t.tap(find.text('Ana Gómez'));
    await _asentar(t);
    await t.ensureVisible(find.byKey(const Key('grupo-u2')));
    await _asentar(t);
    expect(find.text('Ahora está con Óscar Lara'), findsOneWidget);
    await captura(t, 'grupo');
    await t.tap(find.byKey(const Key('grupo-u2')));
    await _asentar(t);
    await t.tap(find.text('Guardar datos'));
    await _asentar(t);
    expect(linea.pedidos.single.$1, 'usuario u3');
    expect(linea.pedidos.single.$2['tecnicos'], unorderedEquals(['u1', 'u2']));
  });

  probar('catálogo sin señal: cambia un intervalo, agrega una tarea y una clase de pieza', (t) async {
    final base = await abrir(t, sesion: _admin);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    await t.tap(find.text('Catálogo'));
    await _asentar(t);
    expect(find.text('A los 100 km de cambiar: llanta'), findsOneWidget);
    await captura(t, 'catalogo');
    await t.tap(find.text('Requinteo de tuercas de rueda'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('intervalo-km')), '80');
    await t.tap(find.text('Guardar tarea'));
    await _asentar(t);
    expect(find.text('A los 80 km de cambiar: llanta'), findsOneWidget);
    await t.tap(find.text('Agregar tarea'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('nombre')), 'Engrase de quinta rueda');
    FocusManager.instance.primaryFocus?.unfocus();
    await _asentar(t);
    await t.ensureVisible(find.text('Quinta rueda'));
    await _asentar(t);
    await t.tap(find.text('Quinta rueda'));
    await t.pump();
    await t.tap(find.text('Guardar tarea'));
    await _asentar(t);
    expect(find.textContaining('cada cuántos kilómetros, días u horas se hace'), findsOneWidget);
    await t.enterText(find.byKey(const Key('intervalo-dias')), '15');
    await t.tap(find.text('Guardar tarea'));
    await _asentar(t);
    expect(find.text('Cada 15 días'), findsOneWidget);
    await t.tap(find.text('Piezas'));
    await _asentar(t);
    await t.tap(find.text('Agregar clase de pieza'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('nombre')), 'Llanta de tracción');
    await t.tap(find.text('Llanta'));
    await t.pump();
    await t.tap(find.text('Guardar clase'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect(
      [for (final c in cola) (c.tabla, c.operacion)],
      [('plantillas_tarea', 'update'), ('plantillas_tarea', 'insert'), ('tipos_pieza', 'insert')],
    );
    expect(jsonDecode(cola[0].datos), {'km_tras_disparo': 80});
    final tarea = jsonDecode(cola[1].datos) as Map;
    expect((tarea['sistema'], tarea['tipo_posicion'], tarea['intervalo_dias']), ('acople', 'QUI', 15));
    expect(tarea['codigo'], matches(RegExp(r'^ENGRASE-DE-QUINTA-RUEDA-[0-9A-F]{4}$')));
  });

  probar('horas de motor: se leen con el kilometraje, avisan si bajan y mueven el vencimiento', (t) async {
    final base = await abrir(
      t,
      antes: (b) => b.aplicarPagina(
        {
          'plantillas_tarea': [
            {'id': 'ph', 'codigo': 'PH', 'nombre': 'Valvulina', 'sistema': 'motor', 'intervalo_horas': 250, 'activo': true},
          ],
          'vehiculos': [
            {..._v('v1', 'TTA001', 152140), 'horas_actual': 5000},
          ],
          'tareas_programadas': [
            {'id': 'th', 'vehiculo_id': 'v1', 'plantilla_id': 'ph', 'vence_horas': 5250, 'estado': 'pendiente'},
          ],
        },
        9,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.text('Actualizar kilometraje'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('km')), '152200');
    await t.enterText(find.byKey(const Key('horas')), '4000');
    await t.pump();
    await t.tap(find.text('Guardar'));
    await t.pump();
    expect(find.textContaining('Es menor que el actual, 5.000 horas de motor'), findsOneWidget);
    await t.enterText(find.byKey(const Key('horas')), '5260');
    await t.pump();
    await t.tap(find.text('Guardar'));
    await _asentar(t);
    expect(find.textContaining('5.260 horas de motor'), findsOneWidget);
    final lectura = (await t.runAsync(() => base.cola().get()))!.single;
    final datos = jsonDecode(lectura.datos) as Map;
    expect((datos['km'], datos['horas']), (152200, 5260));
    final tareas = (await t.runAsync(() => base.tareasAbiertas().get()))!;
    expect(tareas.firstWhere((x) => x.id == 'th').venceHoras, 5250);
  });

  probar('un conductor ve la pieza, pero no registra trabajos', (t) async {
    await abrir(t, sesion: _conductor);
    expect(find.text('Tareas'), findsNothing);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.text('Vencida hace 100 km').last);
    await _asentar(t);
    expect(find.text('Repuesto instalado'), findsOneWidget);
    expect(find.textContaining('Guardar'), findsNothing);
    expect(find.text('Cambiar repuesto'), findsNothing);
  });

  probar('kilometraje: pide confirmar uno menor y guarda sin señal', (t) async {
    final base = await abrir(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await captura(t, 'vehiculo');
    await t.tap(find.text('Actualizar kilometraje'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('km')), '15300');
    await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await t.pump();
    expect(find.textContaining('Es menor que el actual'), findsOneWidget);
    await captura(t, 'kilometraje');
    await t.enterText(find.byKey(const Key('km')), '153000');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await _asentar(t);
    expect(find.text('153.000 km'), findsOneWidget);
    final c = (await t.runAsync(() => base.cola().get()))!.single;
    expect((c.tabla, c.titulo, c.motivo), ('lecturas_km', 'Kilometraje 153.000 km', null));
  });

  probar('configuración: tema, letra y millas cambian al tocarlos y se recuerdan (CAM-13, CAM-14)', (t) async {
    final base = await abrir(t);
    double letra() => MediaQuery.textScalerOf(t.element(find.byType(Scaffold).last)).scale(10);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    await t.ensureVisible(find.text('Configuración'));
    await t.pump();
    await t.tap(find.text('Configuración'));
    await _asentar(t);
    await captura(t, 'configuracion');
    for (final x in ['Oscuro', 'Muy grande', 'Millas']) {
      await t.ensureVisible(find.text(x));
      await t.pump();
      await t.tap(find.text(x));
      await _asentar(t);
    }
    expect(Theme.of(t.element(find.byType(PantallaConfiguracion))).colorScheme.brightness, Brightness.dark);
    expect(letra(), closeTo(13, .01));
    final boveda = ProviderScope.containerOf(t.element(find.byType(AppTractotag))).read(bovedaProvider);
    final leidos = await Ajustes.leer(boveda);
    expect((leidos.tema, leidos.letra, leidos.distancia), (Tema.oscuro, Letra.muyGrande, Distancia.millas));

    await t.tap(find.byType(BackButton));
    await _asentar(t);
    await t.tap(find.text('Flota').last);
    await _asentar(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    expect(find.text('94.535 mi'), findsOneWidget);
    await t.ensureVisible(find.text('Actualizar millaje'));
    await t.pump();
    await t.tap(find.text('Actualizar millaje'));
    await _asentar(t);
    await t.tap(find.text('Solo lo recorrido'));
    await t.enterText(find.byKey(const Key('km')), '200');
    await t.pump();
    expect(find.text('Queda en 94.735 mi.'), findsOneWidget);
    await t.ensureVisible(find.widgetWithText(FilledButton, 'Guardar'));
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await _asentar(t);
    expect(find.text('94.735 mi'), findsOneWidget);
    final c = (await t.runAsync(() => base.cola().get()))!.single;
    expect((jsonDecode(c.datos) as Map)['km'], 152461);
  });

  probar('kilometraje por recorrido: suma al último y avisa si parece el total (CAM-04)', (t) async {
    final base = await abrir(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    // Con los tres botones de Android, "Guardar" queda por encima de ellos.
    t.view.padding = t.view.viewPadding = const FakeViewPadding(bottom: 96);
    await t.tap(find.text('Actualizar kilometraje'));
    await _asentar(t);
    expect(t.getRect(find.widgetWithText(FilledButton, 'Guardar')).bottom, lessThanOrEqualTo(740 - 48));
    final campo = find.byKey(const Key('km'));
    String total() => t.widget<Text>(find.byKey(const Key('total'))).data!;
    await t.enterText(campo, '152400');
    await t.tap(find.byKey(const Key('horas')));
    await t.pump();
    await t.tap(find.text('Solo lo recorrido'));
    await t.pump();
    expect(t.widget<TextField>(find.byKey(const Key('km'))).focusNode!.hasFocus, isTrue); // listo para escribir
    await t.pump();
    expect(t.widget<TextField>(campo).controller!.text, isEmpty, reason: 'un total no se suma por error');
    await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await t.pump();
    expect(find.text('Escriba los kilómetros que recorrió.'), findsOneWidget);
    await t.enterText(campo, '152340');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await t.pump();
    expect(find.textContaining('Son muchos kilómetros'), findsOneWidget);
    expect((await t.runAsync(() => base.cola().get()))!, isEmpty);
    await t.enterText(campo, '200');
    await t.pump();
    expect(total(), 'Queda en 152.340 km.');
    expect(find.textContaining('Son muchos kilómetros'), findsNothing);
    await captura(t, 'kilometraje-recorrido');
    await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await _asentar(t);
    expect(find.text('152.340 km'), findsOneWidget);
    // La siguiente suma parte de la anterior, aunque no se haya enviado.
    await t.tap(find.text('Actualizar kilometraje'));
    await _asentar(t);
    await t.tap(find.text('Solo lo recorrido'));
    await t.enterText(campo, '6000');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola) (jsonDecode(c.datos) as Map)['km']], [152340, 158340]);
  });

  probar('el conductor suma la ruta o marca el tablero desde la pantalla principal (CAM-17)', (t) async {
    final base = await abrir(t, sesion: _conductor);
    await captura(t, 'inicio-conductor');
    Future<void> escribir(String boton, String km) async {
      await t.tap(find.text(boton).first);
      await _asentar(t);
      expect(find.text('Kilometraje de TTA 001'), findsOneWidget);
      expect(t.widget<TextField>(find.byKey(const Key('km'))).focusNode!.hasFocus, isTrue);
      await t.enterText(find.byKey(const Key('km')), km);
      await t.pump();
      expect(find.byKey(const Key('total')), boton == 'Sumar ruta' ? findsOneWidget : findsNothing);
      await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await _asentar(t);
    }

    await escribir('Sumar ruta', '200');
    expect(find.text('152.340 km'), findsOneWidget); // se ve ahí mismo, sin entrar al vehículo
    await escribir('Marcar tablero', '152500');
    expect(find.text('152.500 km'), findsOneWidget);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola) (jsonDecode(c.datos) as Map)['km']], [152340, 152500]);
    // El remolque no tiene tablero.
    t.view.physicalSize = const Size(720, 4000);
    await _asentar(t);
    expect(find.text('R 11111'), findsOneWidget);
    expect(find.text('Marcar tablero'), findsNWidgets(3));
  });

  probar('los botones de kilometraje de la pantalla principal son de quien maneja', (t) async {
    await abrir(t, sesion: _jefa);
    expect(find.text('TTA 001'), findsOneWidget);
    expect(find.text('Sumar ruta'), findsNothing);
  });

  probar('perfil y por enviar: no deja salir con registros sin enviar', (t) async {
    await abrir(
      t,
      antes: (base) async {
        for (final n in [1, 2]) {
          await base.guardar(
            [
              CambioLocal('lecturas_km', 'insert', 'k$n', {'vehiculo_id': 'v1', 'km': 152200 + n, 'leido_en': '2026-12-20T10:00:00Z'}),
            ],
            titulo: 'Kilometraje 152.20$n',
            detalle: 'TTA 001',
          );
        }
        await base.rechazar({2: 'el vehículo está inactivo'});
      },
    );
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    expect(find.text('1 por enviar, 1 por corregir'), findsOneWidget);
    await captura(t, 'perfil');
    await t.scrollUntilVisible(find.text('Cerrar sesión'), 200, scrollable: find.byType(Scrollable).last);
    expect(t.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Cerrar sesión')).onPressed, isNull);
    await t.scrollUntilVisible(find.text('Por enviar'), -200, scrollable: find.byType(Scrollable).last);
    await _asentar(t);
    await t.tap(find.text('Por enviar'));
    await _asentar(t);
    expect(find.text('El servidor no lo aceptó: el vehículo está inactivo'), findsOneWidget);
    await captura(t, 'por-enviar');
  });

  Map<String, dynamic> cuenta(String estado, {int debe = 0, bool valores = true}) => {
    'cobra': true,
    'estado': estado,
    'pagar_hasta': debe > 0 ? '2027-02-10' : null,
    if (valores) ...{
      'prueba_hasta': '2027-01-09',
      'primer_cobro': '2027-02-01',
      'debe': debe,
      'ano_hasta': null,
      'cobros': [
        {
          'mes': '2027-02-01',
          'valor': 178549,
          'lineas': [
            {'concepto': 'Vehículos con motor, mes', 'cantidad': 2, 'precio': 60000, 'valor': 120000},
            {'concepto': 'Vehículos con motor, días del mes anterior', 'cantidad': 20, 'precio': 60000, 'valor': 38710},
          ],
        },
      ],
      'pagos': [
        {'recibido_el': '2027-02-03', 'valor': 100000, 'medio': 'transferencia', 'referencia': 'A-1'},
      ],
    },
  };

  probar('plan y pagos: quien paga ve cuánto debe, por qué y lo que ya pagó', (t) async {
    final linea = _Linea()..pago = Cuenta.deJson(cuenta('por_pagar', debe: 78549));
    await abrir(t, sesion: _admin, linea: linea);
    expect(find.textContaining('Puede hacerlo hasta el 10/2/2027'), findsOneWidget);
    await captura(t, 'flota-por-pagar');
    await t.tap(find.text('Ver plan y pagos'));
    await _asentar(t);
    expect(find.text('Debe \$ 78.549, más IVA, si aplica. Puede pagar hasta el 10/2/2027.'), findsOneWidget);
    expect(find.text('2 x \$ 60.000'), findsOneWidget);
    expect(find.text('Días: 20, a \$ 60.000 el mes'), findsOneWidget);
    await captura(t, 'plan');
    await t.scrollUntilVisible(find.text('Transferencia, referencia A-1'), 200, scrollable: find.byType(Scrollable).last);
    await captura(t, 'plan-pagos');
  });

  probar('cuenta limitada: avisa a todos y no abre nada para registrar', (t) async {
    final linea = _Linea()..pago = Cuenta.deJson(cuenta('limitada', debe: 1, valores: false));
    await abrir(t, sesion: _jefa, linea: linea);
    expect(find.textContaining('Avísele al administrador.'), findsOneWidget);
    expect(find.text('Ver plan y pagos'), findsNothing, reason: 'los valores son de quien paga');
    await captura(t, 'flota-limitada');
    await t.tap(find.byTooltip('Registrar vehículo'));
    await _asentar(t);
    expect(find.byType(PantallaLimitada), findsOneWidget);
    await captura(t, 'limitada');
    await t.tap(find.byType(BackButton).last);
    await _asentar(t);
    await t.ensureVisible(find.text('TTA 001'));
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    expect(find.byType(PantallaLimitada), findsNothing, reason: 'ver sigue abierto');
    final contexto = t.element(find.byType(Scaffold).last);
    for (final ruta in [
      '/tarea/t1',
      '/tarea-nueva',
      '/cambio/v1-T2-I-LLA-EXT',
      '/inspeccion/v1-T2-I-LLA-EXT',
      '/novedad/v1',
      '/vehiculo/v1/editar',
      '/pieza-nueva',
      '/precios/nuevo',
      '/precios/p1',
      '/pieza/ll1/editar',
      '/catalogo/tarea/nueva',
      '/usuarios/nuevo',
    ]) {
      unawaited(GoRouter.of(contexto).push(ruta));
      await _asentar(t);
      expect(find.byType(PantallaLimitada), findsOneWidget, reason: ruta);
      await t.tap(find.byType(BackButton).last);
      await _asentar(t);
    }
    expect(puedeRegistrar(contexto), isFalse, reason: 'tampoco las hojas: kilometraje, remolque y tareas');
    await _asentar(t);
    expect(find.byType(PantallaLimitada), findsOneWidget);
    await t.tap(find.byType(BackButton).last);
    await _asentar(t);
    for (final ruta in ['/pieza/ll1', '/usuarios/u1', '/reporte/v1', '/por-enviar']) {
      unawaited(GoRouter.of(contexto).push(ruta));
      await _asentar(t);
      expect(find.byType(PantallaLimitada), findsNothing, reason: ruta);
      GoRouter.of(contexto).pop();
      await _asentar(t);
    }
  });

  probar('sin cobros en el servidor no se habla de pagos', (t) async {
    await abrir(t, sesion: _admin);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    expect(find.text('Plan y pagos'), findsNothing);
  });

  probar('con la letra al doble nada se desborda', (t) async {
    await abrir(t, letra: 2);
    await captura(t, 'flota-letra-doble');
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await captura(t, 'vehiculo-letra-doble');
    await t.tap(find.byKey(const Key('zona-2')));
    await _asentar(t);
    await captura(t, 'eje-letra-doble');
  });

  probar('la jefa asigna, crea, reprograma y cancela tareas desde el camión', (t) async {
    final base = await abrir(t, sesion: _jefa);
    Future<Map<String, Object?>> ultimo() async => (jsonDecode((await t.runAsync(() => base.cola().get()))!.last.datos) as Map).cast();
    Future<void> tocar(Finder f) async {
      await t.ensureVisible(f);
      await _asentar(t);
      await t.tap(f);
      await _asentar(t);
    }

    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await tocar(find.text('Asignar técnico').first);
    await captura(t, 'camion-asignar');
    await t.tap(find.text('Juan Pérez'));
    await _asentar(t);
    expect(await ultimo(), {'asignada_a': 'u1'});
    expect(find.text('Juan Pérez, cambiar'), findsOneWidget);
    await captura(t, 'camion-tareas');

    final opciones = find.byTooltip('Más opciones de Requinteo de tuercas de rueda');
    await tocar(opciones.first);
    await captura(t, 'camion-opciones');
    await t.tap(find.text('Cambiar el vencimiento'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('vence-km')), '160000');
    await captura(t, 'tarea-vencimiento');
    await t.tap(find.text('Guardar vencimiento'));
    await _asentar(t);
    expect(await ultimo(), {'vence_km': 160000});

    // Cancelar exige el motivo y la tarea sale de la lista.
    await tocar(opciones.first);
    await t.tap(find.text('Cancelar la tarea'));
    await _asentar(t);
    await captura(t, 'tarea-cancelar');
    await t.tap(find.widgetWithText(FilledButton, 'Cancelar la tarea'));
    await _asentar(t);
    expect(find.text('¿Por qué se cancela?'), findsOneWidget);
    await t.tap(find.text('Está repetida'));
    await _asentar(t);
    await t.tap(find.widgetWithText(FilledButton, 'Cancelar la tarea'));
    await _asentar(t);
    expect(await ultimo(), {'estado': 'cancelada', 'motivo_cancelacion': 'Repetida'});
    expect((await t.runAsync(() => base.tareasAbiertas().get()))!.where((x) => x.vehiculoId == 'v1'), hasLength(1));
  });

  probar('crear una tarea desde una pieza del camión: propone el vencimiento y no la repite', (t) async {
    final base = await abrir(
      t,
      sesion: _jefa,
      antes: (b) => b.aplicarPagina(
        {
          'plantillas_tarea': [
            {
              'id': 'pe',
              'codigo': 'E',
              'nombre': 'Revisión de embrague',
              'sistema': 'transmision',
              'tipo_posicion': 'EMB',
              'intervalo_km': 30000,
              'activo': true,
            },
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tapAt(t.getTopLeft(find.byKey(const Key('zona-1'))) + const Offset(180, -10));
    await _asentar(t);
    await t.ensureVisible(find.text('Embrague'));
    await _asentar(t);
    await captura(t, 'zona-motor');
    await t.tap(find.text('Embrague'));
    await _asentar(t);
    Future<void> crear() async {
      await t.ensureVisible(find.text('Crear tarea aquí'));
      await _asentar(t);
      await t.tap(find.text('Crear tarea aquí'));
      await _asentar(t);
      await t.tap(find.text('Revisión de embrague'));
      await _asentar(t);
    }

    await crear();
    await t.tap(find.text('Marta Ruiz'));
    await t.pump();
    await captura(t, 'tarea-nueva');
    await t.tap(find.widgetWithText(FilledButton, 'Crear tarea'));
    await _asentar(t);
    final c = (await t.runAsync(() => base.cola().get()))!.single;
    expect((c.tabla, c.operacion), ('tareas_programadas', 'insert'));
    expect(jsonDecode(c.datos), {
      'vehiculo_id': 'v1',
      'plantilla_id': 'pe',
      'posicion_id': 'v1-T-EMB',
      'vence_km': 182140,
      'asignada_a': 'u2',
    });
    await t.pump(const Duration(seconds: 5));
    await _asentar(t);
    await crear();
    await t.tap(find.widgetWithText(FilledButton, 'Crear tarea'));
    await _asentar(t);
    expect(find.textContaining('ya está abierta en esa pieza'), findsOneWidget);
  });

  probar('la administradora ve cuánto valen los repuestos y cuáles no tienen precio', (t) async {
    await abrir(
      t,
      sesion: _admin,
      antes: (b) => b.aplicarPagina(
        {
          'piezas': [
            {'id': 'll1', 'tipo_pieza_id': 'tl', 'codigo': 'LL-087', 'marca': 'Marca A', 'estado': 'instalada', 'costo_cop': 1800000},
            {'id': 'll4', 'tipo_pieza_id': 'tl', 'codigo': 'LL-092', 'marca': 'Marca B', 'estado': 'en_bodega', 'costo_cop': 1500000},
            {'id': 'll5', 'tipo_pieza_id': 'tl', 'codigo': 'LL-050', 'marca': 'marca a', 'estado': 'retirada', 'costo_cop': 1600000},
          ],
          'instalaciones': [
            {
              'id': 'i5',
              'pieza_id': 'll5',
              'posicion_id': 'v1-T1-I-LLA',
              'desde': '2026-01-01T10:00:00Z',
              'km_desde': 20000,
              'hasta': '2026-11-01T10:00:00Z',
              'km_hasta': 100000,
              'motivo_retiro': 'Desgaste',
            },
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    expect(find.text('\$ 1.500.000'), findsNWidgets(2)); // el total y el único con precio
    expect(find.text('2 repuestos'), findsOneWidget);
    await captura(t, 'repuestos');
    await tocarFuera(t, 'Sin precio 1');
    await _asentar(t);
    expect(find.text('LL-092'), findsNothing);
    expect(find.text('LL-090'), findsOneWidget);
    await tocarFuera(t, 'Cuánto duran');
    await _asentar(t);
    expect(find.text('80.000 km'), findsOneWidget);
    expect(find.text('\$ 20.000 cada 1.000 km'), findsOneWidget);
    await captura(t, 'duracion');
    await t.tap(find.byType(BackButton));
    await _asentar(t);
    await t.tap(find.text('Flota'));
    await _asentar(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await bajarHasta(t, 'Repuestos instalados');
    await t.tap(find.text('Repuestos instalados'));
    await _asentar(t);
    expect(find.text('2 repuestos instalados, 1 sin precio'), findsOneWidget);
    await captura(t, 'repuestos-camion');
  });

  Map<String, Object?> precio(String id, String marca, int valor, {String referencia = '295/80 R22.5', String? prov}) => {
    'id': id,
    'tipo_pieza_id': 'tl',
    'marca': marca,
    'referencia': referencia,
    'proveedor_id': prov,
    'precio_cop': valor,
    'fecha': '2026-12-20',
    'activo': true,
  };

  probar('el técnico escribe la referencia y ve los precios, del más barato al más caro', (t) async {
    final base = await abrir(
      t,
      antes: (b) => b.aplicarPagina(
        {
          'proveedores': [
            {'id': 'pr1', 'nombre': 'Llantas La Muestra'},
          ],
          'precios_repuesto': [
            precio('p1', 'Marca Sur', 1840000, prov: 'pr1'),
            precio('p2', 'Marca Norte', 1690000, prov: 'pr1'),
            {...precio('p3', 'Marca Vieja', 900000), 'activo': false},
            {...precio('p4', 'Otra clase', 100000), 'tipo_pieza_id': 'f-aire'},
          ],
          'piezas': [
            {
              'id': 'c1',
              'tipo_pieza_id': 'tl',
              'codigo': 'C1',
              'marca': 'Marca Andes',
              'referencia': '295/80R22.5',
              'costo_cop': 1770000,
              'fecha_compra': '2026-10-02',
              'estado': 'retirada',
            },
            {
              'id': 'c2',
              'tipo_pieza_id': 'tl',
              'codigo': 'C2',
              'marca': 'Marca Andes',
              'referencia': '295/80R22.5',
              'costo_cop': 1500000,
              'fecha_compra': '2026-03-02',
              'estado': 'retirada',
            },
            {
              'id': 'c3',
              'tipo_pieza_id': 'tl',
              'codigo': 'C3',
              'marca': 'marca norte',
              'referencia': '295-80-R22.5',
              'costo_cop': 1,
              'estado': 'retirada',
            },
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.byKey(const Key('zona-3')));
    await _asentar(t);
    await t.tap(find.text('Llanta interior').first);
    await _asentar(t);
    await t.scrollUntilVisible(find.text('Registrar repuesto'), 100, scrollable: find.byType(Scrollable).last);
    await _asentar(t);
    await t.tap(find.text('Registrar repuesto'));
    await _asentar(t);
    await t.ensureVisible(find.byKey(const Key('referencia')));
    await _asentar(t);
    expect(find.text('Precios de esta referencia'), findsNothing);
    await t.enterText(find.byKey(const Key('referencia')), '29580r');
    await _asentar(t);
    final vistos = [for (final e in find.textContaining(RegExp(r'^\$ ')).evaluate()) (e.widget as Text).data];
    expect(vistos, ['\$ 1.690.000', '\$ 1.770.000', '\$ 1.840.000']);
    expect(find.textContaining('Última compra, '), findsOneWidget);
    await t.ensureVisible(find.text('Marca Sur 295/80 R22.5'));
    await _asentar(t);
    await captura(t, 'cambio-precios');
    await t.ensureVisible(find.text('Marca Norte 295/80 R22.5'));
    await _asentar(t);
    await t.tap(find.text('Marca Norte 295/80 R22.5'));
    await _asentar(t);
    expect(find.byKey(const Key('precio')), findsNothing); // el técnico elige precios, no los escribe
    await t.tap(find.widgetWithText(FilledButton, 'Guardar cambio'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    final pieza = jsonDecode(cola.firstWhere((c) => c.tabla == 'piezas').datos) as Map;
    expect(
      (pieza['marca'], pieza['referencia'], pieza['costo_cop'], pieza['proveedor_id']),
      ('Marca Norte', '295/80 R22.5', 1690000, 'pr1'),
    );
  });

  probar('la administradora arma la lista de precios', (t) async {
    final base = await abrir(
      t,
      sesion: _admin,
      antes: (b) => b.aplicarPagina(
        {
          'proveedores': [
            {'id': 'pr1', 'nombre': 'Llantas La Muestra'},
          ],
          'precios_repuesto': [
            precio('p1', 'Marca Sur', 1840000, prov: 'pr1'),
            {...precio('p3', 'Marca Vieja', 900000), 'activo': false},
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    await tocarFuera(t, 'Lista de precios');
    await _asentar(t);
    await captura(t, 'precios');
    await t.enterText(find.byKey(const Key('buscar-precio')), 'muestra');
    await _asentar(t);
    expect(find.text('Marca Vieja 295/80 R22.5'), findsNothing);
    await t.tap(find.text('Marca Sur 295/80 R22.5'));
    await _asentar(t);
    await t.ensureVisible(find.byKey(const Key('precio')));
    await t.enterText(find.byKey(const Key('precio')), '1800000');
    await t.tap(find.text('Guardar precio'));
    await _asentar(t);
    await t.tap(find.text('Agregar precio'));
    await _asentar(t);
    await t.tap(find.text('Guardar precio'));
    await _asentar(t);
    expect(find.text('Elija qué clase de repuesto es.'), findsOneWidget);
    await t.tap(find.text('Llanta'));
    await t.enterText(find.byKey(const Key('marca')), 'Marca Norte');
    await t.enterText(find.byKey(const Key('referencia')), '11R22.5');
    await t.ensureVisible(find.byKey(const Key('proveedor')));
    await t.enterText(find.byKey(const Key('proveedor')), 'Nuevo Proveedor');
    await t.ensureVisible(find.byKey(const Key('precio')));
    await t.enterText(find.byKey(const Key('precio')), '1610000');
    await _asentar(t);
    await captura(t, 'precio-nuevo');
    await t.tap(find.text('Guardar precio'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect(
      [for (final c in cola) (c.tabla, c.operacion)],
      [('precios_repuesto', 'update'), ('proveedores', 'insert'), ('precios_repuesto', 'insert')],
    );
    final hoy = DateTime.now().toIso8601String().substring(0, 10);
    expect(jsonDecode(cola.first.datos), {'precio_cop': 1800000, 'fecha': hoy});
    expect((jsonDecode(cola.last.datos) as Map)['proveedor_id'], cola[1].filaId);
  });

  probar('costos en repuestos: qué cuenta, por qué se agrupa y la descarga', (t) async {
    String hace(int dias) => DateTime.now().toUtc().subtract(Duration(days: dias)).toIso8601String();
    Map<String, Object?> cambio(String id, String pieza, String vehiculo, int dias, {String? anulado}) => {
      'id': id,
      'vehiculo_id': vehiculo,
      'tipo': 'cambio_pieza',
      'pieza_entra_id': pieza,
      'km': 1000,
      'realizado_en': hace(dias),
      'realizado_por': 'u1',
      'anulado_por': anulado,
    };
    Map<String, Object?> pieza(String id, int? costo, {String marca = 'Marca Norte', String? prov}) => {
      'id': id,
      'tipo_pieza_id': 'tl',
      'codigo': id,
      'marca': marca,
      'proveedor_id': prov,
      'costo_cop': costo,
      'estado': 'instalada',
    };
    final linea = _Linea((_) async {});
    await abrir(
      t,
      sesion: _admin,
      linea: linea,
      antes: (b) => b.aplicarPagina(
        {
          'proveedores': [
            {'id': 'pr1', 'nombre': 'Llantas La Muestra'},
          ],
          'piezas': [
            pieza('g1', 1500000, prov: 'pr1'),
            pieza('g2', 500000, marca: 'Marca Sur'),
            pieza('g3', null),
            pieza('g4', 9000000), // ya estaba puesta y después se movió
            pieza('g5', 8000000), // cambio anulado
            pieza('g6', 700000), // hace 200 días
          ],
          'instalaciones': [
            {
              'id': 'ig4',
              'pieza_id': 'g4',
              'posicion_id': 'v1-T1-I-LLA',
              'desde': hace(300),
              'km_desde': 1,
              'hasta': hace(20),
              'km_hasta': 2,
            },
          ],
          'intervenciones': [
            cambio('x1', 'g1', 'v1', 10),
            cambio('x1b', 'g1', 'v2', 5), // la misma pieza, movida
            cambio('x2', 'g2', 'v2', 50),
            cambio('x3', 'g3', 'v2', 50),
            cambio('x4', 'g4', 'v1', 20),
            cambio('x5', 'g5', 'v1', 20, anulado: 'u3'),
            cambio('x6', 'g6', 'v1', 200),
          ],
          'lecturas_km': [
            for (final (n, km, dias) in [(1, 100000, 100), (2, 110000, 40), (3, 130000, 1)])
              {'id': 'l$n', 'vehiculo_id': 'v1', 'km': km, 'leido_en': hace(dias)},
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    await t.tap(find.text('Costos'));
    await _asentar(t);
    expect(find.text('\$ 2.000.000'), findsOneWidget);
    expect(find.text('3 repuestos instalados, 1 sin precio'), findsOneWidget);
    expect(find.text('1 repuesto, \$ 50.000 cada 1.000 km'), findsOneWidget); // 1.500.000 en 30.000 km
    await captura(t, 'costos');
    await t.tap(find.text('Proveedor'));
    await _asentar(t);
    expect(find.text('Sin anotar'), findsOneWidget);
    await t.tap(find.text('Último mes'));
    await _asentar(t);
    expect(find.text('Sin anotar'), findsNothing);
    await t.tap(find.text('Último año'));
    await _asentar(t);
    expect(find.text('\$ 2.700.000'), findsOneWidget);
    Finder boton(String cual, String texto) => find.descendant(of: find.byKey(Key('descargar-$cual')), matching: find.text(texto));
    await t.ensureVisible(boton('costos', 'PDF'));
    await _asentar(t);
    await t.tap(boton('costos', 'PDF'));
    await _asentar(t);
    expect(linea.pedidos.single.$1, 'costos');
    expect(linea.pedidos.single.$2['formato'], 'pdf');
    expect(linea.abiertos, ['https://ejemplo/costos']);
    // Las compras para el contador ya no están aquí: hay un enlace a su pantalla.
    expect(find.byKey(const Key('descargar-compras')), findsNothing);
    await bajarHasta(t, 'Compras con factura y NIT: Para el contador');
    await t.tap(find.text('Compras con factura y NIT: Para el contador'));
    await _asentar(t);
    expect(find.text('Repuestos comprados'), findsOneWidget);
  });

  probar('para el contador: qué trae cada lista, qué le falta y la descarga', (t) async {
    String hace(int dias) => DateTime.now().subtract(Duration(days: dias)).toIso8601String().substring(0, 10);
    final linea = _Linea((_) async {});
    await abrir(
      t,
      sesion: _admin,
      linea: linea,
      antes: (b) => b.aplicarPagina(
        {
          'proveedores': [
            {'id': 'pr1', 'nombre': 'Llantas La Muestra', 'nit': '900123456-7'},
            {'id': 'pr2', 'nombre': 'Repuestos Sin NIT'},
          ],
          'piezas': [
            {'id': 'k1', 'tipo_pieza_id': 'tl', 'proveedor_id': 'pr1', 'factura': 'FE-1', 'costo_cop': 900000, 'fecha_compra': hace(5)},
            {'id': 'k2', 'tipo_pieza_id': 'tl', 'marca': 'Marca Sur', 'proveedor_id': 'pr2', 'costo_cop': 500000, 'fecha_compra': hace(10)},
            {'id': 'k3', 'tipo_pieza_id': 'tl', 'proveedor_id': 'pr1', 'factura': 'FE-2', 'costo_cop': 100000, 'fecha_compra': hace(60)},
            {'id': 'k4', 'tipo_pieza_id': 'tl', 'costo_cop': 100000},
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('Resumen'));
    await _asentar(t);
    await bajarHasta(t, 'Para el contador');
    expect(find.text('1 compra sin factura, NIT o precio'), findsOneWidget);
    await t.tap(find.text('Para el contador'));
    await _asentar(t);
    expect(find.textContaining('Tractotag no envía nada a la DIAN'), findsOneWidget);
    expect(find.text('1 de 2 compras por completar'), findsOneWidget);
    expect(find.text('sin factura, sin NIT del proveedor'), findsOneWidget);
    expect(find.text('1 repuesto con precio no tiene fecha de compra y no sale en la lista.'), findsOneWidget);
    await captura(t, 'contador');
    await t.tap(find.text('3 meses'));
    await _asentar(t);
    expect(find.text('1 de 3 compras por completar'), findsOneWidget);
    Finder boton(String texto) => find.descendant(of: find.byKey(const Key('descargar-compras')), matching: find.text(texto));
    await t.ensureVisible(boton('Excel'));
    await _asentar(t);
    await t.tap(boton('Excel'));
    await _asentar(t);
    expect(linea.pedidos.single.$1, 'compras');
    expect(linea.pedidos.single.$2['formato'], 'xlsx');
    expect(linea.pedidos.single.$2['desde'], isA<String>());
    expect(linea.abiertos, ['https://ejemplo/compras']);
    await bajarHasta(t, 'Ver y anotar gastos');
    expect(find.text('Inventario de la bodega'), findsOneWidget);
    await captura(t, 'contador-abajo');
  });

  probar('factura y NIT: el NIT queda en el proveedor y sale solo en el siguiente repuesto', (t) async {
    final base = await abrir(t, sesion: _jefa);
    Future<void> escribir(String clave, String texto) async {
      await t.ensureVisible(find.byKey(Key(clave)));
      await t.enterText(find.byKey(Key(clave)), texto);
      await _asentar(t);
    }

    Future<void> nuevo() async {
      GoRouter.of(t.element(find.byType(Scaffold).last)).push('/pieza-nueva').ignore();
      await _asentar(t);
      await t.tap(find.text('Llanta').first);
      await _asentar(t);
    }

    await nuevo();
    await escribir('nit', '900123456-1');
    await t.tap(find.text('Guardar repuesto'));
    await _asentar(t);
    expect(find.text('Escriba de qué proveedor es ese NIT.'), findsOneWidget);
    await escribir('proveedor', 'Llantas del Norte');
    await escribir('nit', '900123456-1');
    await escribir('factura', 'FE-2031');
    await t.tap(find.text('Guardar repuesto'));
    await _asentar(t);
    expect(find.textContaining('El dígito de verificación no corresponde'), findsOneWidget);
    await escribir('nit', '900123456-8');
    await captura(t, 'repuesto-factura');
    await t.tap(find.text('Guardar repuesto'));
    await _asentar(t);
    var cola = (await t.runAsync(() => base.cola().get()))!;
    // CAM-29: el número de factura crea la factura de ese proveedor, antes del repuesto.
    expect([for (final c in cola) c.tabla], ['proveedores', 'facturas_compra', 'piezas']);
    expect(jsonDecode(cola.first.datos), {'nombre': 'Llantas del Norte', 'nit': '900123456-8'});
    final factura = jsonDecode(cola[1].datos) as Map;
    expect(factura['numero'], 'FE-2031');
    expect(factura['proveedor_id'], cola.first.filaId);
    expect((jsonDecode(cola.last.datos) as Map)['factura'], 'FE-2031');
    expect((jsonDecode(cola.last.datos) as Map)['factura_compra_id'], cola[1].filaId);

    await nuevo();
    await escribir('proveedor', 'llantas del norte');
    expect(find.text('900123456-8'), findsOneWidget);
    await escribir('proveedor', 'Otro');
    expect(find.text('900123456-8'), findsNothing);
    await escribir('proveedor', 'Llantas del Norte');
    await escribir('nit', '79123456');
    await t.tap(find.text('Guardar repuesto'));
    await _asentar(t);
    cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola.skip(3)) (c.tabla, c.operacion)], [('proveedores', 'update'), ('piezas', 'insert')]);
    expect(jsonDecode(cola[3].datos), {'nit': '79123456'});
  });

  probar('repuesto que ya estaba puesto: se elige de la lista y no programa requinteo', (t) async {
    final base = await abrir(t);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.byKey(const Key('zona-3')));
    await _asentar(t);
    await t.tap(find.text('Llanta interior').first);
    await _asentar(t);
    await t.scrollUntilVisible(find.text('Registrar repuesto'), 100, scrollable: find.byType(Scrollable).last);
    await _asentar(t);
    await t.tap(find.text('Registrar repuesto'));
    await _asentar(t);
    await t.tap(find.text('Ya estaba puesto'));
    await _asentar(t);
    await t.ensureVisible(find.text('Kumho KRS03 295/80R22.5'));
    await _asentar(t);
    await captura(t, 'repuesto-lista');
    await t.tap(find.text('Kumho KRS03 295/80R22.5'));
    await _asentar(t);
    expect(find.byKey(const Key('precio')), findsNothing); // el técnico no maneja precios
    await t.ensureVisible(find.byKey(const Key('km-cambio')));
    await t.enterText(find.byKey(const Key('km-cambio')), '999999');
    await t.tap(find.text('Guardar repuesto'));
    await _asentar(t);
    expect(find.textContaining('se instaló antes de ese kilometraje'), findsOneWidget);
    await t.enterText(find.byKey(const Key('km-cambio')), '120000');
    await t.tap(find.text('Guardar repuesto'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect([for (final c in cola) c.tabla], ['piezas', 'instalaciones']);
    expect((jsonDecode(cola.first.datos) as Map)['referencia'], 'KRS03 295/80R22.5');
    expect((jsonDecode(cola.last.datos) as Map)['km_desde'], 120000);
  });

  probar('suspensión de aire: el diagrama muestra bolsas de aire y no ballestas', (t) async {
    await abrir(
      t,
      antes: (b) => b.aplicarPagina(
        {
          'vehiculos': [
            {..._v('v3', 'TTD330', 97410), 'suspension': 'neumatica'},
          ],
          'posiciones': _posiciones('v3', 'T', suspension: 'neumatica'),
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('TTD 330'));
    await _asentar(t);
    await captura(t, 'neumatica');
    await t.tap(find.byKey(const Key('zona-2')));
    await _asentar(t);
    await t.drag(find.byType(ListView).last, const Offset(0, -260));
    await _asentar(t);
    expect(find.text('Bolsa de aire'), findsNWidgets(2));
    expect(find.text('Amortiguador'), findsNWidgets(2));
    expect(find.text('Ballesta'), findsNothing);
    await captura(t, 'neumatica-eje');
  });

  probar('camiones y buses: cada uno en su grupo y con su diagrama', (t) async {
    await abrir(
      t,
      sesion: _jefa,
      antes: (b) => b.aplicarPagina(
        {
          'vehiculos': [
            {
              ..._v('c1', 'CMA110', 1000, tipo: 'camion'),
              'configuracion': 'C2S',
              'frenos': 'hidraulico',
              'marca': 'Chevrolet',
              'modelo': 'NHR',
            },
            {..._v('c3', 'CMB220', 1000, tipo: 'camion'), 'configuracion': 'C3'},
            {..._v('b1', 'BSA310', 1000, tipo: 'bus'), 'configuracion': 'B2', 'suspension': 'neumatica'},
          ],
          'posiciones': [
            ..._posiciones('c1', 'T', ejes: 'c2s', frenos: 'hidraulico'),
            ..._posiciones('c3', 'T', ejes: 'c3'),
            ..._posiciones('b1', 'T', ejes: 'b2', suspension: 'neumatica'),
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    Future<void> ver(String placa, String nombre) async {
      await t.scrollUntilVisible(find.text(placa), 120, scrollable: find.byType(Scrollable).first);
      await _asentar(t);
      if (nombre == 'camion') await captura(t, 'flota-mixta');
      await t.tap(find.text(placa));
      await _asentar(t);
      await captura(t, nombre);
    }

    await ver('CMA 110', 'camion');
    expect(find.text('Chevrolet NHR, 2 ejes, llantas sencillas atrás'), findsOneWidget);
    await bajarHasta(t, 'Frenos');
    expect(find.text('Hidráulicos'), findsOneWidget);
    expect(find.text('Sin remolque'), findsNothing);
    await t.tap(find.byTooltip('Volver'));
    await _asentar(t);
    await ver('CMB 220', 'camion-3-ejes');
    await t.tap(find.byTooltip('Volver'));
    await _asentar(t);
    await ver('BSA 310', 'bus');
    await t.tapAt(t.getTopLeft(find.byKey(const Key('zona-1'))) + const Offset(180, -10));
    await _asentar(t);
    expect(find.text('Motor y carrocería'), findsOneWidget);
    expect(find.text('Puertas'), findsOneWidget);
    await captura(t, 'bus-zona');
  });

  probar('remolque de 3 ejes: se pregunta al registrarlo y se dibujan los tres', (t) async {
    final linea = _Linea((_) async {});
    await abrir(
      t,
      sesion: _jefa,
      linea: linea,
      antes: (b) => b.aplicarPagina(
        {
          'vehiculos': [
            {..._v('r3', 'R33333', 0, tipo: 'remolque'), 'configuracion': 'S3'},
          ],
          'posiciones': _posiciones('r3', 'R', ejes: 's3'),
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.scrollUntilVisible(find.text('R 33333'), 120, scrollable: find.byType(Scrollable).first);
    await _asentar(t);
    await captura(t, 'flota-remolque-3-ejes');
    await t.tap(find.text('R 33333'));
    await _asentar(t);
    expect(find.text('3 ejes'), findsOneWidget);
    await captura(t, 'remolque-3-ejes');
    for (final e in [1, 2, 3]) {
      expect(t.getSize(find.byKey(Key('zona-$e'))).height, greaterThanOrEqualTo(48), reason: 'eje $e');
    }
    await t.tap(find.byKey(const Key('zona-3')));
    await _asentar(t);
    expect(find.text('Eje 3'), findsOneWidget);
    await t.binding.handlePopRoute();
    await _asentar(t);
    await t.tap(find.byTooltip('Volver'));
    await _asentar(t);

    await t.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await _asentar(t);
    await t.tap(find.byTooltip('Registrar vehículo'));
    await _asentar(t);
    await t.tap(find.text('Remolque'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('placa')), 'R44444');
    await t.tap(find.widgetWithText(FilledButton, 'Registrar vehículo'));
    await _asentar(t);
    expect(find.textContaining('Elija cuántos ejes tiene'), findsOneWidget);
    for (final opcion in ['3 ejes', 'Ballestas']) {
      FocusManager.instance.primaryFocus?.unfocus();
      await _asentar(t);
      await t.ensureVisible(find.text(opcion));
      await _asentar(t);
      await t.tap(find.text(opcion));
      await _asentar(t);
    }
    expect(find.text('2 ejes'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Registrar vehículo'));
    await _asentar(t);
    final d = linea.pedidos.single.$2;
    expect((d['tipo'], d['configuracion'], d['suspension']), ('remolque', 'S3', 'ballesta'));
  });

  probar('registrar un camión: pregunta ejes, suspensión y frenos', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _jefa, linea: linea);
    await t.tap(find.byTooltip('Registrar vehículo'));
    await _asentar(t);
    await t.tap(find.text('Camión'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('placa')), 'CMA111');
    await t.enterText(find.byKey(const Key('km-inicial')), '500');
    Future<void> guardarYEsperar(String error) async {
      await t.tap(find.widgetWithText(FilledButton, 'Registrar vehículo'));
      await _asentar(t);
      expect(find.textContaining(error), findsOneWidget);
    }

    Future<void> elegir(String opcion) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await _asentar(t);
      await t.ensureVisible(find.text(opcion));
      await _asentar(t);
      await t.tap(find.text(opcion));
      await _asentar(t);
    }

    await guardarYEsperar('Elija cuántos ejes tiene');
    await elegir('2 ejes, llantas sencillas atrás');
    await guardarYEsperar('Elija la suspensión trasera');
    await elegir('Ballestas');
    await guardarYEsperar('Elija cómo son los frenos');
    await elegir('Hidráulicos');
    await captura(t, 'registrar-camion');
    await elegir('Gasolina');
    await t.tap(find.widgetWithText(FilledButton, 'Registrar vehículo'));
    await _asentar(t);
    final d = linea.pedidos.single.$2;
    expect(
      (d['tipo'], d['configuracion'], d['suspension'], d['frenos'], d['combustible']),
      ('camion', 'C2S', 'ballesta', 'hidraulico', 'gasolina'),
    );
  });

  probar('requinteo: muestra el torque de la ficha y avisa si se sale', (t) async {
    await abrir(
      t,
      antes: (b) => b.aplicarPagina(
        {
          'vehiculos': [
            {..._v('v1', 'TTA001', 152140), 'marca': 'Kenworth', 'modelo': 'T680', 'motor': 'PACCAR MX-13'},
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.text('Requinteo de tuercas de rueda').first);
    await _asentar(t);
    expect(find.textContaining('Recomendado: 610 a 680 N·m (450 a 500 lb-pie).'), findsOneWidget);
    await captura(t, 'torque');
    await t.enterText(find.byKey(const Key('dato-torque_nm')), '500');
    await _asentar(t);
    expect(find.textContaining('Fuera de lo recomendado'), findsOneWidget);
    await captura(t, 'torque-fuera');
    await t.tap(find.byTooltip('Cancelar'));
    await _asentar(t);
    await bajarHasta(t, 'Ficha técnica');
    await t.tap(find.text('Ficha técnica'));
    await _asentar(t);
    expect(find.text('Sin ficha'), findsOneWidget); // las grapas de Kenworth
    await captura(t, 'ficha');
    await t.scrollUntilVisible(find.text('PACCAR 1948921'), 200, scrollable: find.byType(Scrollable).last);
    await _asentar(t);
    await captura(t, 'ficha-repuestos');
  });

  probar('avisa que hay una versión nueva y la abre', (t) async {
    final linea = _Linea()..publicada = const VersionPublicada(minima: 1, ultima: 9, url: 'https://ejemplo/app.apk');
    await abrir(t, linea: linea, construida: 5);
    expect(find.textContaining('Hay una versión nueva'), findsOneWidget);
    await captura(t, 'actualizacion');
    await t.tap(find.text('Actualizar'));
    await _asentar(t);
    expect(linea.abiertos, ['https://ejemplo/app.apk']);
    expect(VersionPublicada.deJson({'ultima': 9, 'url': 'http://inseguro/app.apk'}), isNull);
  });

  probar('en iPhone no ofrece el APK de Android', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      final linea = _Linea()..publicada = const VersionPublicada(minima: 1, ultima: 9, url: 'https://ejemplo/app.apk');
      await abrir(t, linea: linea, construida: 5);
      expect(find.text('Perfil'), findsOneWidget);
      expect(find.textContaining('Hay una versión nueva'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  probar('la administradora decide si comparte el desgaste', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _admin, linea: linea);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    await bajarHasta(t, 'Datos de desgaste');
    await t.tap(find.text('Datos de desgaste'));
    await _asentar(t);
    expect(find.text('Su empresa no comparte nada.'), findsOneWidget);
    await captura(t, 'desgaste');
    await t.tap(find.text('Compartir promedios'));
    await _asentar(t);
    expect(linea.pedidos.single.$2, {'comparte': true});
  });

  probar('luces del tablero y código de falla: dice qué hacer y queda en la novedad', (t) async {
    final base = await abrir(t, sesion: _conductor);
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await t.tap(find.text('Reportar novedad'));
    await _asentar(t);
    await t.tap(find.text('Luz del tablero'));
    await _asentar(t);
    await t.tap(find.text('Guardar novedad'));
    await _asentar(t);
    expect(find.text('Elija la luz, escriba el código o cuente qué pasa.'), findsOneWidget);
    for (final l in ['Revisar motor (ámbar)', 'Temperatura del motor', 'Escape caliente']) {
      await t.ensureVisible(find.text(l));
      await t.tap(find.text(l));
      await _asentar(t);
    }
    await t.tap(find.text('Escape caliente')); // se quita
    await _asentar(t);
    expect(find.textContaining('Tenga en cuenta.'), findsNothing);
    // Lo más urgente va primero.
    expect(t.getTopLeft(find.textContaining('No siga. Temp')).dy, lessThan(t.getTopLeft(find.textContaining('Atiéndala pronto. Rev')).dy));
    await captura(t, 'novedad-tablero');
    await t.ensureVisible(find.byKey(const Key('fmi')));
    await t.enterText(find.byKey(const Key('fmi')), '0');
    await t.tap(find.text('Guardar novedad'));
    await _asentar(t);
    expect(find.textContaining('Escriba también el SPN'), findsOneWidget);
    await t.enterText(find.byKey(const Key('spn')), '999999');
    await _asentar(t);
    expect(find.textContaining('no está en la lista'), findsOneWidget);
    await t.enterText(find.byKey(const Key('spn')), '110');
    await _asentar(t);
    expect(find.text('Temperatura del refrigerante: por encima de lo normal, nivel más grave'), findsOneWidget);
    await captura(t, 'novedad-codigo');
    await t.tap(find.text('Guardar novedad'));
    await _asentar(t);
    final cola = (await t.runAsync(() => base.cola().get()))!;
    expect(
      (jsonDecode(cola.single.datos) as Map)['descripcion'],
      'Luz del tablero: Temperatura del motor, Revisar motor (ámbar). '
      'SPN 110 FMI 0, Temperatura del refrigerante: por encima de lo normal, nivel más grave',
    );
  });

  probar('luces del tablero: con la letra al doble nada se desborda', (t) async {
    await abrir(t, sesion: _conductor, letra: 2);
    GoRouter.of(t.element(find.text('TTA 001'))).push('/novedad/v1').ignore();
    await _asentar(t);
    await t.ensureVisible(find.text('Luz del tablero'));
    await t.tap(find.text('Luz del tablero'));
    await _asentar(t);
    await t.ensureVisible(find.text('Parar motor (roja)'));
    await t.tap(find.text('Parar motor (roja)'));
    await _asentar(t);
    expect(t.takeException(), isNull);
    for (final p in find.byType(Pildora).evaluate()) {
      expect(p.size!.height, greaterThanOrEqualTo(48));
    }
    await expectLater(t, meetsGuideline(textContrastGuideline));
  });

  test('el período del reporte no se corre en los meses cortos', () {
    expect(haceMeses(DateTime(2027, 3, 31), 1), DateTime(2027, 2, 28));
    expect(haceMeses(DateTime(2027, 1, 15), 3), DateTime(2026, 10, 15));
  });

  probar('dos toques seguidos en guardar registran una sola vez', (t) async {
    final base = await abrir(t, sesion: _jefa);
    await t.tap(find.text('Repuestos'));
    await _asentar(t);
    await t.tap(find.text('Registrar repuesto'));
    await _asentar(t);
    await t.tap(find.text('Llanta'));
    await t.enterText(find.byKey(const Key('codigo')), 'll-300');
    await _asentar(t);
    // El segundo toque llega mientras se revisa el código en la base.
    t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar repuesto')).onPressed!
      ..call()
      ..call();
    await _asentar(t);
    expect([for (final c in (await t.runAsync(() => base.cola().get()))!) c.tabla], ['piezas']);
  });

  probar('cambio de pieza: dos toques seguidos no lo guardan dos veces', (t) async {
    final base = await abrir(t);
    await irACambio(t);
    await t.tap(find.text('Desgaste'));
    await t.enterText(find.byKey(const Key('codigo')), 'll-200');
    await _asentar(t);
    // El segundo toque llega mientras se revisa el código en la base.
    t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar cambio')).onPressed!
      ..call()
      ..call();
    await _asentar(t);
    expect((await t.runAsync(() => base.cola().get()))!, hasLength(4));
  });

  probar('remolque: dos toques seguidos lo enganchan una sola vez', (t) async {
    final base = await abrir(t);
    await t.tap(find.text('TTC 118'));
    await _asentar(t);
    await bajarHasta(t, 'Sin remolque');
    await t.tap(find.text('Sin remolque'));
    await _asentar(t);
    t.widget<InkWell>(find.ancestor(of: find.text('R 11111'), matching: find.byType(InkWell)).first).onTap!
      ..call()
      ..call();
    await _asentar(t);
    expect((await t.runAsync(() => base.cola().get()))!, hasLength(2));
  });

  probar('flota: un filtro que se queda sin vehículos no deja la lista vacía', (t) async {
    final base = await abrir(t);
    await t.tap(find.text('Con vencidas 1'));
    await _asentar(t);
    expect(find.text('TTC 118'), findsNothing);
    await t.runAsync(
      () => base.aplicarPagina(
        {
          'tareas_programadas': [
            {..._t('t1', 'v1', 152040, 'v1-T2-I-LLA-EXT'), 'estado': 'cancelada'},
          ],
        },
        6,
        ultima: true,
        dispositivoId: 'd1',
      ),
    );
    await _asentar(t);
    expect(find.text('TTC 118'), findsOneWidget);
  });

  probar('editar un vehículo que ya no está: lo dice en vez de quedarse cargando', (t) async {
    await abrir(t, sesion: _jefa);
    GoRouter.of(t.element(find.text('TTA 001'))).push('/vehiculo/no-existe/editar').ignore();
    await _asentar(t);
    expect(find.text('Este vehículo ya no está en la flota.'), findsOneWidget);
  });

  probar('lo que se toca mide al menos 48 y el texto contrasta', (t) async {
    await abrir(t);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(textContrastGuideline));
    await t.tap(find.text('TTA 001'));
    await _asentar(t);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(textContrastGuideline));
  });

  test('la plantilla de la app es la misma del servidor', () {
    for (final c in configuraciones.keys.map((c) => c.toLowerCase())) {
      expect(File('assets/plantillas/$c.json').readAsStringSync(), File('../../plantillas/$c.json').readAsStringSync());
    }
  });
  // Mecánico externo por trabajo (CAM-30).
  probar('externo: el jefe llama a un mecánico desde el vehículo y recibe el código para WhatsApp', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _jefa, linea: linea);
    await _ir(t, '/vehiculo/v1');
    await t.scrollUntilVisible(find.text('Mecánico externo'), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.text('Mecánico externo'));
    await _asentar(t);
    await t.tap(find.text('Crear el código'));
    await t.pump();
    expect(find.text('Escriba el nombre del mecánico o de su taller.'), findsOneWidget, reason: 'sin datos no crea nada');
    await t.enterText(find.byKey(const Key('externo-nombre')), 'Taller Caja Fuerte');
    await t.pump();
    expect(find.text('Escriba el nombre del mecánico o de su taller.'), findsNothing, reason: 'al escribir se quita el aviso');
    await t.enterText(find.byKey(const Key('externo-celular')), '300 123 4567');
    await t.enterText(find.byKey(const Key('externo-que')), 'Revisar caja, se salen los cambios');
    await t.ensureVisible(find.text('7 días'));
    await t.tap(find.text('7 días'));
    await _asentar(t);
    await captura(t, 'externo-nuevo');
    await t.tap(find.text('Crear el código'));
    await _asentar(t);
    final (_, datos) = linea.pedidos.firstWhere((p) => p.$1 == 'crear externo');
    expect(datos, {
      'vehiculo_id': 'v1',
      'nombre': 'Taller Caja Fuerte',
      'celular': '3001234567',
      'descripcion': 'Revisar caja, se salen los cambios',
      'dias': 7,
    });
    expect(find.text('ABCD-2345'), findsOneWidget);
    await captura(t, 'externo-codigo');
    await t.tap(find.text('Mandar por WhatsApp'));
    await _asentar(t);
    expect(linea.abiertos.single, startsWith('https://wa.me/573001234567?text='));
    expect(Uri.decodeFull(linea.abiertos.single), contains('ABCD-2345'));
  });

  probar('externo: el jefe ve la cotización con sus novedades y la rechaza con motivo', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _jefa, linea: linea);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    await t.scrollUntilVisible(find.text('Mecánicos externos'), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.text('Mecánicos externos'));
    await _asentar(t);
    expect(find.text('Tiene una cotización por decidir'), findsOneWidget);
    await captura(t, 'externos-lista');
    await t.tap(find.text('Taller Caja Fuerte'));
    await _asentar(t);
    await t.ensureVisible(find.text('• Fuga de aceite en el retén trasero'));
    await t.pump();
    expect(find.text('\$ 630.000'), findsOneWidget);
    await captura(t, 'externo-cotizacion');
    await t.ensureVisible(find.byKey(const Key('rechazar-c1')));
    await t.tap(find.byKey(const Key('rechazar-c1')));
    await _asentar(t);
    await t.tap(find.widgetWithText(TextButton, 'Rechazar'));
    await _asentar(t);
    expect(linea.pedidos.where((p) => p.$1.startsWith('decidir')), isEmpty, reason: 'sin motivo no rechaza');
    expect(find.text('Escriba por qué la rechaza: el mecánico lo ve.'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await _asentar(t);
    await t.ensureVisible(find.byKey(const Key('rechazar-c1')));
    await t.tap(find.byKey(const Key('rechazar-c1')));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('motivo-rechazo')), 'La mano de obra está alta');
    await t.tap(find.widgetWithText(TextButton, 'Rechazar'));
    await _asentar(t);
    expect(linea.pedidos.last.$1, 'decidir c1');
    expect(linea.pedidos.last.$2, {'aprobar': false, 'motivo': 'La mano de obra está alta'});
    expect(find.text('Motivo: La mano de obra está alta'), findsOneWidget);
  });

  probar('externo: el jefe aprueba la cotización y termina el trabajo', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _jefa, linea: linea);
    await _ir(t, '/externos/x1');
    await t.ensureVisible(find.byKey(const Key('aprobar-c1')));
    await t.pump();
    await t.tap(find.byKey(const Key('aprobar-c1')));
    await _asentar(t);
    expect(find.textContaining('usted aprobó \$ 630.000'), findsOneWidget);
    await t.tap(find.widgetWithText(TextButton, 'Aprobar'));
    await _asentar(t);
    expect(linea.pedidos.last.$1, 'decidir c1');
    expect(linea.pedidos.last.$2, {'aprobar': true, 'motivo': null});
    expect(find.text('Aprobada'), findsOneWidget);
    await t.tap(find.byKey(const Key('terminar-externo')));
    await _asentar(t);
    await t.tap(find.widgetWithText(TextButton, 'Terminar'));
    await _asentar(t);
    expect(linea.pedidos.last.$1, 'terminar x1');
    expect(find.byKey(const Key('terminar-externo')), findsNothing, reason: 'terminado, ya no hay qué cerrar');
  });

  probar('externo: el técnico no llama mecánicos externos', (t) async {
    await abrir(t);
    await t.tap(find.text('Perfil'));
    await _asentar(t);
    expect(find.text('Mecánicos externos'), findsNothing);
    await _ir(t, '/vehiculo/v1');
    expect(find.text('Mecánico externo'), findsNothing);
  });

  probar('externo: entra con el código después de leer el texto para terceros', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: null, linea: linea);
    await t.ensureVisible(find.byKey(const Key('tengo-codigo')));
    await t.tap(find.byKey(const Key('tengo-codigo')));
    await _asentar(t);
    expect(find.textContaining('Esa empresa es la responsable de sus datos'), findsOneWidget);
    await t.enterText(find.byKey(const Key('codigo-trabajo')), 'abc');
    await t.tap(find.text('Aceptar y entrar'));
    await t.pump();
    expect(find.text('Escriba las 8 letras y números del código.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('codigo-trabajo')), 'abcd-2345');
    await captura(t, 'externo-entrar');
    await t.tap(find.text('Aceptar y entrar'));
    await _asentar(t);
    expect(linea.pedidos.last.$1, 'ingresar externo');
    expect(linea.pedidos.last.$2, {'codigo': 'ABCD2345'});
  });

  probar('externo: solo ve su trabajo y manda la cotización con fotos y novedades', (t) async {
    final linea = _Linea((_) async {});
    await abrir(t, sesion: _externo, linea: linea);
    expect(find.text('Su trabajo'), findsOneWidget);
    expect(find.textContaining('Lo llamó Ana Gómez.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing, reason: 'sin flota, tareas ni repuestos');
    await captura(t, 'externo-su-trabajo');
    // Cualquier otra pantalla lo devuelve a su trabajo.
    GoRouter.of(t.element(find.text('Su trabajo'))).go('/piezas');
    await _asentar(t);
    expect(find.text('Su trabajo'), findsOneWidget);
    await t.tap(find.byKey(const Key('mandar-cotizacion')));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('mano-obra')), '250.000');
    await t.enterText(find.byKey(const Key('repuestos')), '380000');
    await t.enterText(find.byKey(const Key('detalle-cotizacion')), 'Sincronizador de tercera y aceite de caja');
    await t.enterText(find.byKey(const Key('dias-cotizacion')), '2');
    await t.enterText(find.byKey(const Key('novedad-0')), 'Se sale la tercera');
    await t.ensureVisible(find.text('Agregar otra novedad'));
    await t.tap(find.text('Agregar otra novedad'));
    await _asentar(t);
    await t.enterText(find.byKey(const Key('novedad-1')), 'Fuga de aceite en el retén trasero');
    await t.ensureVisible(find.byKey(const Key('tomar-foto-externa')));
    await t.tap(find.byKey(const Key('tomar-foto-externa')));
    await _asentar(t);
    await captura(t, 'externo-cotizar');
    await t.tap(find.widgetWithText(FilledButton, 'Mandar cotización'));
    await _asentar(t);
    final (_, datos) = linea.pedidos.firstWhere((p) => p.$1 == 'cotizar');
    expect({...datos}..remove('id'), {
      'mano_obra_cop': 250000,
      'repuestos_cop': 380000,
      'detalle': 'Sincronizador de tercera y aceite de caja',
      'dias_estimados': 2,
      'novedades': ['Se sale la tercera', 'Fuga de aceite en el retén trasero'],
      'fotos': 1,
    });
    expect(find.text('Por decidir'), findsOneWidget);
  });

  probar('externo: con el trabajo terminado solo puede salir', (t) async {
    final linea = _Linea((_) async => throw const ErrorApi(401, 'Su trabajo ya terminó'));
    await abrir(t, sesion: _externo, linea: linea);
    expect(find.textContaining('Su trabajo terminó o se venció el plazo'), findsOneWidget);
    expect(find.byKey(const Key('mandar-cotizacion')), findsNothing);
  });
}

/// Deja correr la base (fuera del reloj de la prueba) y las animaciones.
Future<void> _asentar(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

class _Google implements CuentaGoogle {
  IdentidadGoogle? quien;
  int veces = 0;

  @override
  bool get activa => true;

  @override
  Future<IdentidadGoogle?> elegir() async {
    veces++;
    return quien;
  }
}

class _ApiGoogle extends ClienteApi {
  _ApiGoogle(AlmacenSesion sesion) : super('http://127.0.0.1:1', sesion);
  String? recibido;

  @override
  Future<void> ingresarConGoogle(IdentidadGoogle quien) async {
    recibido = quien.token;
    throw const ErrorApi(404, 'ana@gmail.com no está registrado.');
  }
}

/// Abre una pantalla por su dirección, sin recorrer el menú.
Future<void> _ir(WidgetTester t, String ruta) async {
  GoRouter.of(t.element(find.byType(Scaffold).first)).push(ruta).ignore();
  await _asentar(t);
}
