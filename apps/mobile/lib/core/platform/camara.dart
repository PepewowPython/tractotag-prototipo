import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

import '../db/base_local.dart';

/// Toma una foto. Solo cámara, sin galería: la foto es evidencia del trabajo que se registra.
abstract interface class Camara {
  /// null si la persona se devolvió sin tomarla.
  Future<FotoTomada?> tomar();
}

class CamaraDelCelular implements Camara {
  @override
  Future<FotoTomada?> tomar() async {
    final x = await ImagePicker().pickImage(source: ImageSource.camera);
    if (x == null) return null;
    final archivo = File(x.path);
    try {
      return FotoTomada(await comprimir(await archivo.readAsBytes()), DateTime.now());
    } finally {
      // La copia sin cifrar no se queda en el celular.
      if (archivo.existsSync()) await archivo.delete();
    }
  }
}

const maximoFoto = 500 * 1000; // RNF-07

/// JPEG derecho, de 1200 px por el lado corto como mucho y menos de 500 KB. No conserva los datos EXIF, que pueden traer la ubicación.
Future<Uint8List> comprimir(Uint8List original) async {
  for (final (lado, calidad) in const [(1200, 80), (1200, 60), (900, 60), (700, 50)]) {
    // A pesar del nombre, minWidth y minHeight son el tamaño del resultado, sin deformar ni ampliar.
    final r = await FlutterImageCompress.compressWithList(original, minWidth: lado, minHeight: lado, quality: calidad);
    if (r.length < maximoFoto) return r;
  }
  throw const FormatException('la foto no se pudo reducir');
}
