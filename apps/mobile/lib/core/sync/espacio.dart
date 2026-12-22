import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../db/base_local.dart';
import 'motor_sync.dart';

/// La base de un usuario y el motor que la sincroniza. Se abren y se cierran juntos.
class Espacio {
  Espacio(this.base, this.motor);
  final BaseLocal base;
  final MotorSync motor;
  Future<void>? _cierre;

  Future<void> cerrar() => _cierre ??= () async {
    await motor.detener();
    await base.close();
  }();
}

Future<File> archivoDeBase(String usuarioId) async =>
    File(p.join((await getApplicationSupportDirectory()).path, 'tractotag_$usuarioId.db'));
