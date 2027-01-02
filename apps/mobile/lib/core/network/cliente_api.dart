import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../features/auth/sesion.dart';
import '../domain/administracion.dart';
import '../legal.dart';
import '../platform/cuenta_google.dart';
import '../idioma.dart';

const urlApi = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3000');

/// El celular no pudo hablar con el servidor.
class SinConexion implements Exception {
  const SinConexion();
}

/// Hay que iniciar sesión otra vez para poder enviar.
class SesionVencida implements Exception {
  const SesionVencida();
}

/// El servidor respondió con un error.
class ErrorApi implements Exception {
  const ErrorApi(this.estado, [this.detalle]);
  final int estado;
  final String? detalle;
  @override
  String toString() => 'ErrorApi $estado: $detalle';
}

/// Lo que el motor de sincronización necesita del servidor.
abstract interface class ApiSync {
  Future<Map<String, dynamic>> push(Map<String, Object?> lote);
  Future<Map<String, dynamic>> pull(int cursor);

  /// La fila de la foto ya debe estar sincronizada. 409: ya se había subido.
  Future<void> subirFoto(String id, Uint8List jpeg);
}

class ClienteApi implements ApiSync {
  ClienteApi(String url, this._sesion)
    : _dio = Dio(
        BaseOptions(
          baseUrl: '$url/v1',
          connectTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
          validateStatus: (_) => true,
        ),
      );

  final Dio _dio;
  final AlmacenSesion _sesion;
  Future<void>? _renovando;

  Future<void> ingresar(String usuario, String clave) async {
    final dispositivo = await _sesion.dispositivoPara(usuario);
    await _abrir(
      await _pedir('POST', '/auth/login', cuerpo: {'usuario': usuario.trim(), 'clave': clave, 'dispositivo_id': dispositivo}),
      dispositivo,
    );
  }

  Future<void> ingresarConGoogle(IdentidadGoogle quien) => _google('/auth/google', quien);

  /// Crea la cuenta de quien maneja su propio camión, con su documento.
  Future<void> registrarConGoogle(IdentidadGoogle quien, Map<String, Object?> cuenta) =>
      _google('/auth/google/registro', quien, cuenta, true);

  Future<void> _google(String ruta, IdentidadGoogle quien, [Map<String, Object?> datos = const {}, bool nueva = false]) async {
    final dispositivo = await _sesion.dispositivoPara(quien.correo);
    await _abrir(
      await _pedir('POST', ruta, cuerpo: {...datos, 'id_token': quien.token, 'dispositivo_id': dispositivo}),
      dispositivo,
      conGoogle: true,
      cuentaNueva: nueva,
    );
  }

  /// Crea la cuenta y deja abierta su sesión.
  Future<void> registrar(Map<String, Object?> datos) async {
    final dispositivo = await _sesion.dispositivoPara(datos['correo']! as String);
    await _abrir(await _pedir('POST', '/auth/registro', cuerpo: {...datos, 'dispositivo_id': dispositivo}), dispositivo, cuentaNueva: true);
  }

  /// Envía un código al correo, en el idioma de la app. [motivo]: 'clave' o 'registro'. No dice si el correo tiene cuenta.
  Future<void> pedirCodigo(String correo, String motivo) =>
      _pedir('POST', '/auth/codigo', cuerpo: {'correo': correo.trim(), 'motivo': motivo, 'idioma': idiomaActual.name});

  Future<void> recuperar(String correo, String codigo, String nueva) =>
      _pedir('POST', '/auth/recuperar', cuerpo: {'correo': correo.trim(), 'codigo': codigo, 'nueva': nueva});

  /// CAM-30: el mecánico externo entra con el código de su trabajo. Aceptó el texto para terceros en la pantalla del código.
  Future<void> ingresarExterno(String codigo) async {
    final limpio = codigo.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    final dispositivo = await _sesion.dispositivoPara('externo:$limpio');
    final r = await _pedir('POST', '/auth/externo', cuerpo: {'codigo': limpio, 'dispositivo_id': dispositivo});
    await _sesion.guardar(Sesion.deRespuesta(r, dispositivo));
  }

  Future<Map<String, dynamic>> miTrabajoExterno() => _conSesion('GET', '/externo/trabajo');

  /// Anuncia la foto y la sube enseguida: el externo trabaja en línea.
  Future<void> subirFotoExterna(String id, Uint8List jpeg) async {
    final permiso = await _conSesion('POST', '/externo/fotos', cuerpo: {'foto_id': id, 'bytes': jpeg.length});
    await _pedir('PUT', permiso['url'] as String, cuerpo: jpeg, tipo: 'image/jpeg');
  }

  Future<Map<String, dynamic>> cotizarExterno(Map<String, Object?> datos) => _conSesion('POST', '/externo/cotizaciones', cuerpo: datos);
  Future<Map<String, dynamic>> avisarTermine() => _conSesion('POST', '/externo/termine');

  Future<List<Map<String, dynamic>>> trabajosExternos() async => [
    for (final t in (await _conSesion('GET', '/trabajos-externos'))['datos'] as List) t as Map<String, dynamic>,
  ];
  Future<Map<String, dynamic>> trabajoExterno(String id) => _conSesion('GET', '/trabajos-externos/$id');
  Future<Map<String, dynamic>> crearTrabajoExterno(Map<String, Object?> datos) => _conSesion('POST', '/trabajos-externos', cuerpo: datos);
  Future<Map<String, dynamic>> codigoNuevoExterno(String id) => _conSesion('POST', '/trabajos-externos/$id/codigo');
  Future<Map<String, dynamic>> terminarTrabajoExterno(String id, String? motivo) =>
      _conSesion('POST', '/trabajos-externos/$id/terminar', cuerpo: {'motivo': ?motivo});
  Future<Map<String, dynamic>> alargarTrabajoExterno(String id, int dias) =>
      _conSesion('POST', '/trabajos-externos/$id/alargar', cuerpo: {'dias': dias});
  Future<Map<String, dynamic>> decidirCotizacion(String id, bool aprobar, String? motivo) =>
      _conSesion('POST', '/trabajos-externos/cotizaciones/$id/decision', cuerpo: {'aprobar': aprobar, 'motivo': ?motivo});
  Future<String> urlFotoExterna(String id) async => (await _conSesion('GET', '/trabajos-externos/fotos/$id/url'))['url'] as String;

  Future<void> _abrir(Map<String, dynamic> r, String dispositivo, {bool conGoogle = false, bool cuentaNueva = false}) async {
    final nueva = Sesion.deRespuesta(r, dispositivo, conGoogle: conGoogle, politica: versionPolitica);
    // La casilla de la política es obligatoria para llegar aquí, y la de los términos para crear la cuenta. El servidor guarda qué aceptó.
    await _pedir(
      'POST',
      '/auth/politica',
      token: nueva.tokenAcceso,
      cuerpo: {'version': versionPolitica, 'terminos': ?(cuentaNueva ? versionTerminos : null)},
    );
    await _sesion.guardar(nueva);
  }

  /// Acepta el texto nuevo quien ya tenía la sesión abierta.
  Future<void> aceptarPolitica() async {
    await _conSesion('POST', '/auth/politica', cuerpo: {'version': versionPolitica});
    if (_sesion.actual case final s?) await _sesion.guardar(s.conPolitica(versionPolitica));
  }

  Future<void> cerrarSesion() => _conSesion('POST', '/auth/logout');

  @override
  Future<Map<String, dynamic>> push(Map<String, Object?> lote) async {
    try {
      return await _conSesion('POST', '/sync/push', cuerpo: lote);
    } on ErrorApi catch (e) {
      if (e.estado != 403) rethrow;
      // El servidor no reconoce este celular para este usuario. Se arregla entrando de nuevo.
      final s = _sesion.actual;
      if (s != null) await _sesion.guardar(s.comoVencida());
      throw const SesionVencida();
    }
  }

  @override
  Future<Map<String, dynamic>> pull(int cursor) => _conSesion('GET', '/sync/pull?cursor=$cursor&limite=1000');

  @override
  Future<void> subirFoto(String id, Uint8List jpeg) async {
    final permiso = await _conSesion('POST', '/fotos/subida', cuerpo: {'foto_id': id, 'bytes': jpeg.length});
    try {
      await _pedir('PUT', permiso['url'] as String, cuerpo: jpeg, tipo: 'image/jpeg');
    } on ErrorApi catch (e) {
      // La URL dura unos minutos. Si venció a mitad de camino se pide otra en el próximo intento.
      if (e.estado == 403) throw ErrorApi(503, 'venció el permiso para subir la foto');
      rethrow;
    }
  }

  Future<void> crearVehiculo(Map<String, Object?> datos) => _conSesion('POST', '/vehiculos', cuerpo: datos);

  Future<void> compartirDesgaste(bool comparte) => _conSesion('PATCH', '/empresa', cuerpo: {'comparte_desgaste': comparte});

  /// Las compras de menos de este valor se aprueban solas. null: todas esperan al administrador.
  Future<void> aprobarDesde(int? valor) => _conSesion('PATCH', '/empresa', cuerpo: {'aprobar_desde': valor});

  /// Si los demás administradores pueden agregar vehículos. Solo lo cambia el superusuario (RF-64).
  Future<void> permitirVehiculos(bool si) => _conSesion('PATCH', '/empresa', cuerpo: {'admin_agrega_vehiculos': si});

  Future<PaginaDeHechos> bitacora({String? pagina}) async {
    final r = await _conSesion('GET', '/bitacora${pagina == null ? '' : '?pagina=$pagina'}');
    return (
      hechos: [for (final h in (r['datos'] as List).cast<Map<String, dynamic>>()) Hecho.deJson(h)],
      siguiente: r['siguiente'] as String?,
    );
  }

  Future<Map<String, dynamic>> cuenta() => _conSesion('GET', '/cuenta');

  Future<Map<String, dynamic>> version() => _pedir('GET', '/version');

  Future<void> crearUsuario(Map<String, Object?> datos) => _conSesion('POST', '/usuarios', cuerpo: datos);
  Future<void> editarUsuario(String id, Map<String, Object?> datos) => _conSesion('PATCH', '/usuarios/$id', cuerpo: datos);

  /// Quita los datos de alguien que ya no trabaja en la empresa. No se puede deshacer.
  Future<void> suprimirUsuario(String id) => _conSesion('POST', '/usuarios/$id/suprimir');

  /// Dirección temporal del Excel con todo lo de la empresa.
  Future<String> exportar() async => (await _conSesion('POST', '/empresa/exportacion'))['url'] as String;

  /// Qué se borraría si la persona borra su cuenta (RF-42).
  Future<LoQueSeBorra> loQueSeBorra() async => LoQueSeBorra.deJson(await _conSesion('GET', '/auth/borrado'));

  /// Se confirma con la contraseña o con Google, según cómo entra la persona.
  Future<void> borrarCuenta(LoQueSeBorra visto, {String? clave, IdentidadGoogle? google}) => _conSesion(
    'POST',
    '/auth/borrado',
    cuerpo: {'alcance': visto.completa ? 'cuenta' : 'persona', 'clave': ?clave, 'id_token': ?google?.token},
  );

  /// El servidor cierra todas las sesiones al cambiar la clave: se entra otra vez con la nueva.
  Future<void> cambiarClave(String actual, String nueva) async {
    final contacto = _sesion.actual!.contacto;
    await _conSesion('POST', '/auth/clave', cuerpo: {'actual': actual, 'nueva': nueva});
    await ingresar(contacto, nueva);
  }

  /// Pide el reporte y espera a que esté listo. Devuelve la dirección temporal para descargarlo.
  Future<String> reporte(String cual, Map<String, Object?> opciones, {Duration pausa = const Duration(seconds: 1)}) async {
    final trabajo = (await _conSesion('POST', '/reportes/$cual', cuerpo: opciones))['trabajo_id'] as String;
    for (var i = 0; i < 120; i++) {
      final r = await _conSesion('GET', '/reportes/trabajos/$trabajo');
      if (r['estado'] == 'listo') return r['url'] as String;
      if (r['estado'] == 'fallido') throw ErrorApi(500, tr('No se pudo generar el reporte. Pruebe con un período más corto.'));
      await Future<void>.delayed(pausa);
    }
    throw ErrorApi(504, tr('El reporte se está demorando. Intente de nuevo en unos minutos.'));
  }

  /// Dirección temporal para ver una foto que ya está en el servidor.
  Future<String> urlFoto(String id) async => (await _conSesion('GET', '/fotos/$id/url'))['url'] as String;

  Future<Map<String, dynamic>> _conSesion(String metodo, String ruta, {Object? cuerpo}) async {
    final s = _sesion.actual;
    if (s == null || s.vencida) throw const SesionVencida();
    try {
      return await _pedir(metodo, ruta, cuerpo: cuerpo, token: s.tokenAcceso);
    } on ErrorApi catch (e) {
      if (e.estado != 401) rethrow;
    }
    // Una sola renovación a la vez: usar dos veces el mismo refresh token cierra la sesión.
    await (_renovando ??= _renovar().whenComplete(() => _renovando = null));
    final renovada = _sesion.actual;
    if (renovada == null) throw const SesionVencida();
    return _pedir(metodo, ruta, cuerpo: cuerpo, token: renovada.tokenAcceso);
  }

  Future<void> _renovar() async {
    if (await _sesion.recargar()) return;
    final s = _sesion.actual;
    if (s == null) throw const SesionVencida();
    bool sigueAbierta() => identical(_sesion.actual, s);
    try {
      final r = await _pedir('POST', '/auth/refresh', cuerpo: {'refresh_token': s.refreshToken});
      if (sigueAbierta()) await _sesion.guardar(Sesion.deRespuesta(r, s.dispositivoId, conGoogle: s.conGoogle, politica: s.politica));
    } on ErrorApi catch (e) {
      if (e.estado != 401) rethrow;
      if (sigueAbierta()) await _sesion.guardar(s.comoVencida());
      throw const SesionVencida();
    }
  }

  Future<Map<String, dynamic>> _pedir(String metodo, String ruta, {Object? cuerpo, String? token, String? tipo}) async {
    final Response<dynamic> r;
    try {
      r = await _dio.request<dynamic>(
        ruta,
        data: cuerpo,
        options: Options(method: metodo, contentType: tipo, headers: {if (token != null) 'authorization': 'Bearer $token'}),
      );
    } on DioException {
      throw const SinConexion();
    }
    final estado = r.statusCode ?? 0;
    final datos = r.data;
    if (estado >= 200 && estado < 300) return datos is Map<String, dynamic> ? datos : const {};
    throw ErrorApi(estado, datos is Map ? datos['detail'] as String? : null);
  }
}

/// Lo que el servidor borraría: solo los datos de la persona o la cuenta completa.
class LoQueSeBorra {
  const LoQueSeBorra({
    required this.completa,
    required this.empresa,
    required this.individual,
    required this.personas,
    required this.vehiculos,
  });
  LoQueSeBorra.deJson(Map<String, dynamic> j)
    : completa = j['alcance'] != 'persona',
      empresa = j['empresa'] as String,
      individual = j['plan'] == 'individual',
      personas = j['personas'] as int,
      vehiculos = j['vehiculos'] as int;
  final bool completa;
  final String empresa;
  final bool individual;
  final int personas;
  final int vehiculos;
}
