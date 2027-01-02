import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/db/base_local.dart' show nuevoId;
import '../../core/platform/boveda.dart';

@immutable
class Sesion {
  const Sesion({
    required this.usuarioId,
    required this.nombre,
    required this.rol,
    required this.dispositivoId,
    required this.tokenAcceso,
    required this.refreshToken,
    this.contacto = '',
    this.vencida = false,
    this.individual = false,
    this.conGoogle = false,
    this.politica,
  });

  factory Sesion.deRespuesta(Map<String, dynamic> r, String dispositivoId, {bool conGoogle = false, String? politica}) {
    final u = r['usuario'] as Map<String, dynamic>;
    return Sesion(
      usuarioId: u['id'] as String,
      nombre: u['nombre'] as String,
      rol: u['rol'] as String,
      contacto: (u['telefono'] ?? u['correo'] ?? '') as String,
      dispositivoId: dispositivoId,
      tokenAcceso: r['token_acceso'] as String,
      refreshToken: r['refresh_token'] as String,
      individual: u['plan'] == 'individual',
      conGoogle: conGoogle,
      politica: politica,
    );
  }

  factory Sesion.deJson(Map<String, dynamic> j) => Sesion(
    usuarioId: j['usuarioId'] as String,
    nombre: j['nombre'] as String,
    rol: j['rol'] as String,
    contacto: j['contacto'] as String,
    dispositivoId: j['dispositivoId'] as String,
    tokenAcceso: j['tokenAcceso'] as String,
    refreshToken: j['refreshToken'] as String,
    vencida: j['vencida'] as bool,
    individual: j['individual'] as bool? ?? false,
    // Las sesiones personales anteriores a este dato solo podían ser de Google.
    conGoogle: j['conGoogle'] as bool? ?? j['individual'] as bool? ?? false,
    politica: j['politica'] as String?,
  );

  final String usuarioId;
  final String nombre;
  final String rol;
  final String contacto;
  final String dispositivoId;
  final String tokenAcceso;
  final String refreshToken;

  /// El servidor ya no la acepta. Se puede seguir trabajando; para enviar hay que iniciar sesión otra vez.
  final bool vencida;

  /// Maneja su propio camión: es la única persona de su cuenta.
  final bool individual;

  /// Entró con Google: puede no tener una contraseña de Tractotag.
  final bool conGoogle;

  /// Qué versión de la política aceptó. null en las sesiones anteriores a este dato.
  final String? politica;

  bool get esConductor => rol == 'conductor';

  /// Mecánico externo (CAM-30): solo ve su trabajo, en línea. No sincroniza ni guarda la flota en el celular.
  bool get esExterno => rol == 'externo';

  /// Quién puede enviar intervenciones, según docs/sincronizacion.md.
  bool get registraTrabajos => rol == 'tecnico' || rol == 'jefe_taller';
  bool get editaFlota => rol == 'jefe_taller' || rol == 'administrador';

  bool get esAdministrador => rol == 'administrador';

  bool get enganchaRemolques => rol != 'conductor';

  bool get asignaTareas => rol == 'jefe_taller' && !individual;

  /// Crear tareas, cambiarles el vencimiento y cancelarlas.
  bool get gestionaTareas => editaFlota;

  bool get editaCatalogo => esAdministrador || individual;

  bool get reportaNovedades => const {'conductor', 'tecnico', 'jefe_taller'}.contains(rol);

  Sesion comoVencida() => Sesion.deJson({..._json, 'vencida': true});

  Sesion conPolitica(String version) => Sesion.deJson({..._json, 'politica': version});

  Map<String, dynamic> get _json => {
    'usuarioId': usuarioId,
    'nombre': nombre,
    'rol': rol,
    'contacto': contacto,
    'dispositivoId': dispositivoId,
    'tokenAcceso': tokenAcceso,
    'refreshToken': refreshToken,
    'vencida': vencida,
    'individual': individual,
    'conGoogle': conGoogle,
    'politica': politica,
  };
}

/// La sesión abierta en este celular. Se lee una vez al arrancar y avisa cuando cambia.
class AlmacenSesion extends ChangeNotifier {
  AlmacenSesion._(this._boveda, this._actual);

  static Future<AlmacenSesion> abrir(Boveda boveda) async {
    final j = await boveda.leer('sesion');
    return AlmacenSesion._(boveda, j == null ? null : Sesion.deJson(jsonDecode(j) as Map<String, dynamic>));
  }

  final Boveda _boveda;
  Sesion? _actual;
  Sesion? get actual => _actual;

  Future<void> guardar(Sesion s) async {
    await _boveda.escribir('sesion', jsonEncode(s._json));
    _actual = s;
    notifyListeners();
  }

  /// La sincronización en segundo plano pudo renovar la sesión y guardarla. Usar aquí el token viejo la cerraría en el servidor.
  /// Devuelve true si había una más nueva.
  Future<bool> recargar() async {
    final j = await _boveda.leer('sesion');
    if (j == null) return false;
    final s = Sesion.deJson(jsonDecode(j) as Map<String, dynamic>);
    if (s.usuarioId != _actual?.usuarioId || s.refreshToken == _actual?.refreshToken) return false;
    _actual = s;
    notifyListeners();
    return true;
  }

  Future<void> borrar() async {
    await _boveda.borrar('sesion');
    _actual = null;
    notifyListeners();
  }

  /// Identificador de este celular para un usuario. Es uno por usuario porque el servidor recuerda
  /// por celular hasta dónde llegó la carga inicial.
  Future<String> dispositivoPara(String usuario) async {
    final clave = 'dispositivo_${base64Url.encode(utf8.encode(usuario.trim().toLowerCase()))}';
    final actual = await _boveda.leer(clave);
    if (actual != null) return actual;
    final nuevo = nuevoId();
    await _boveda.escribir(clave, nuevo);
    return nuevo;
  }
}
