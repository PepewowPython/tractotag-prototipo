import '../idioma.dart';

/// Peso de cada cifra, de derecha a izquierda, para el dígito de verificación que define la DIAN.
const _pesos = [3, 7, 13, 17, 19, 23, 29, 37, 41, 43];

/// Qué corregir en un NIT escrito a mano; null si está bien. El servidor repite la revisión (comun/identificacion.ts).
String? errorDeNit(String escrito) {
  final m = RegExp(r'^(\d{6,10})-(\d)$').firstMatch(escrito.replaceAll(RegExp(r'[.\s]'), ''));
  if (m == null) return tr('Escriba el NIT con su dígito de verificación, por ejemplo 900123456-8.');
  final cifras = m[1]!.split('').reversed.map(int.parse).toList();
  var suma = 0;
  for (var i = 0; i < cifras.length; i++) {
    suma += cifras[i] * _pesos[i];
  }
  final resto = suma % 11;
  return int.parse(m[2]!) == (resto > 1 ? 11 - resto : resto)
      ? null
      : tr('El dígito de verificación no corresponde a ese NIT. Revíselo en el RUT.');
}

Map<String, String> get tiposDocumento => {'CC': tr('Cédula'), 'CE': tr('Cédula de extranjería'), 'PPT': 'PPT'};

/// Qué corregir en un número de documento; null si está bien. No tienen dígito de verificación: solo se revisa la forma.
String? errorDeDocumento(String escrito) => RegExp(r'^[1-9]\d{3,9}$').hasMatch(escrito.replaceAll(RegExp(r'[.\s]'), ''))
    ? null
    : tr('Escriba el número de documento, de 4 a 10 cifras.');

/// Un proveedor puede tener NIT o vender con su cédula. Con dígito de verificación, se revisa; vacío está bien.
String? errorDeNitDeProveedor(String escrito) => escrito.trim().isEmpty
    ? null
    : escrito.contains('-')
    ? errorDeNit(escrito)
    : errorDeDocumento(escrito);
