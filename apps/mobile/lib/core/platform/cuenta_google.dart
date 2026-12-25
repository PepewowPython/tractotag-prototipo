import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// ID de cliente OAuth de tipo web: el mismo GOOGLE_CLIENT_ID del servidor. Vacío: no se muestra el botón.
const clienteGoogle = String.fromEnvironment('GOOGLE_CLIENT_ID');

typedef IdentidadGoogle = ({String correo, String token});

/// Pide a Google quién es la persona. Las pruebas la reemplazan.
abstract interface class CuentaGoogle {
  bool get activa;

  /// null si la persona cerró la ventana sin elegir una cuenta.
  Future<IdentidadGoogle?> elegir();
}

class CuentaGoogleDelCelular implements CuentaGoogle {
  Future<void>? _lista;

  @override
  // En iPhone falta el cliente de Google para iOS, y Apple pide ofrecer al lado otro ingreso que proteja el correo (regla 4.8).
  bool get activa => clienteGoogle.isNotEmpty && defaultTargetPlatform != TargetPlatform.iOS;

  @override
  Future<IdentidadGoogle?> elegir() async {
    final google = GoogleSignIn.instance;
    try {
      await (_lista ??= google.initialize(serverClientId: clienteGoogle));
      final cuenta = await google.authenticate();
      final token = cuenta.authentication.idToken;
      if (token == null) throw const FalloGoogle();
      return (correo: cuenta.email, token: token);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw const FalloGoogle();
    }
  }
}

/// El celular no pudo obtener la identidad: sin servicios de Google, sin señal o mal configurado.
class FalloGoogle implements Exception {
  const FalloGoogle();
}
