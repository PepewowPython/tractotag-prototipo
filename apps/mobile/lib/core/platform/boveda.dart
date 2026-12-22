import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Guarda secretos: tokens y llaves de las bases. En Android usa el Keystore.
abstract interface class Boveda {
  Future<String?> leer(String clave);
  Future<void> escribir(String clave, String valor);
  Future<void> borrar(String clave);
}

class BovedaSegura implements Boveda {
  static const _a = FlutterSecureStorage();

  @override
  Future<String?> leer(String clave) => _a.read(key: clave);
  @override
  Future<void> escribir(String clave, String valor) => _a.write(key: clave, value: valor);
  @override
  Future<void> borrar(String clave) => _a.delete(key: clave);
}

extension Llaves on Boveda {
  /// Llave de 256 bits de la base de un usuario. Se crea la primera vez.
  Future<String> llaveDeBase(String usuarioId) async {
    final clave = 'llave_$usuarioId';
    final actual = await leer(clave);
    if (actual != null) return actual;
    final azar = Random.secure();
    final nueva = [for (var i = 0; i < 32; i++) azar.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
    await escribir(clave, nueva);
    return nueva;
  }
}
