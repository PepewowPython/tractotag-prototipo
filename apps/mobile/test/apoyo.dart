import 'dart:convert';
import 'dart:typed_data';

import 'package:tractotag/core/db/base_local.dart';
import 'package:tractotag/core/platform/boveda.dart';
import 'package:tractotag/core/platform/camara.dart';

/// JPEG gris de 8 × 8, válido.
final jpegDePrueba = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDABQODxIPDRQSEBIXFRQYHjIhHhwcHj0sLiQySUBMS0dARkVQWnNiUFVtVkVGZIhlbXd7gYKBTmCNl4'
  'x9lnN+gXz/wAALCAAIAAgBAREA/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIh'
  'MUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhI'
  'WGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/9oACAEBAAA/AGV/'
  '/9k=',
);

class CamaraFalsa implements Camara {
  bool seDevuelve = false;
  @override
  Future<FotoTomada?> tomar() async => seDevuelve ? null : FotoTomada(Uint8List.fromList(jpegDePrueba), DateTime.now());
}

class BovedaEnMemoria implements Boveda {
  final datos = <String, String>{};
  @override
  Future<String?> leer(String clave) async => datos[clave];
  @override
  Future<void> escribir(String clave, String valor) async => datos[clave] = valor;
  @override
  Future<void> borrar(String clave) async => datos.remove(clave);
}
