// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'base_local.dart';

// ignore_for_file: type=lint
class Empresas extends Table with TableInfo<Empresas, Empresa> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Empresas(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _comparteDesgasteMeta = const VerificationMeta(
    'comparteDesgaste',
  );
  late final GeneratedColumn<bool> comparteDesgaste = GeneratedColumn<bool>(
    'comparte_desgaste',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _aprobarDesdeMeta = const VerificationMeta(
    'aprobarDesde',
  );
  late final GeneratedColumn<int> aprobarDesde = GeneratedColumn<int>(
    'aprobar_desde',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _adminAgregaVehiculosMeta =
      const VerificationMeta('adminAgregaVehiculos');
  late final GeneratedColumn<bool> adminAgregaVehiculos = GeneratedColumn<bool>(
    'admin_agrega_vehiculos',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nombre,
    comparteDesgaste,
    aprobarDesde,
    adminAgregaVehiculos,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'empresas';
  @override
  VerificationContext validateIntegrity(
    Insertable<Empresa> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('comparte_desgaste')) {
      context.handle(
        _comparteDesgasteMeta,
        comparteDesgaste.isAcceptableOrUnknown(
          data['comparte_desgaste']!,
          _comparteDesgasteMeta,
        ),
      );
    }
    if (data.containsKey('aprobar_desde')) {
      context.handle(
        _aprobarDesdeMeta,
        aprobarDesde.isAcceptableOrUnknown(
          data['aprobar_desde']!,
          _aprobarDesdeMeta,
        ),
      );
    }
    if (data.containsKey('admin_agrega_vehiculos')) {
      context.handle(
        _adminAgregaVehiculosMeta,
        adminAgregaVehiculos.isAcceptableOrUnknown(
          data['admin_agrega_vehiculos']!,
          _adminAgregaVehiculosMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Empresa map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Empresa(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      comparteDesgaste: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}comparte_desgaste'],
      )!,
      aprobarDesde: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}aprobar_desde'],
      ),
      adminAgregaVehiculos: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}admin_agrega_vehiculos'],
      )!,
    );
  }

  @override
  Empresas createAlias(String alias) {
    return Empresas(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Empresa extends DataClass implements Insertable<Empresa> {
  final String id;
  final String nombre;
  final bool comparteDesgaste;
  final int? aprobarDesde;
  final bool adminAgregaVehiculos;
  const Empresa({
    required this.id,
    required this.nombre,
    required this.comparteDesgaste,
    this.aprobarDesde,
    required this.adminAgregaVehiculos,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nombre'] = Variable<String>(nombre);
    map['comparte_desgaste'] = Variable<bool>(comparteDesgaste);
    if (!nullToAbsent || aprobarDesde != null) {
      map['aprobar_desde'] = Variable<int>(aprobarDesde);
    }
    map['admin_agrega_vehiculos'] = Variable<bool>(adminAgregaVehiculos);
    return map;
  }

  EmpresasCompanion toCompanion(bool nullToAbsent) {
    return EmpresasCompanion(
      id: Value(id),
      nombre: Value(nombre),
      comparteDesgaste: Value(comparteDesgaste),
      aprobarDesde: aprobarDesde == null && nullToAbsent
          ? const Value.absent()
          : Value(aprobarDesde),
      adminAgregaVehiculos: Value(adminAgregaVehiculos),
    );
  }

  factory Empresa.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Empresa(
      id: serializer.fromJson<String>(json['id']),
      nombre: serializer.fromJson<String>(json['nombre']),
      comparteDesgaste: serializer.fromJson<bool>(json['comparte_desgaste']),
      aprobarDesde: serializer.fromJson<int?>(json['aprobar_desde']),
      adminAgregaVehiculos: serializer.fromJson<bool>(
        json['admin_agrega_vehiculos'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nombre': serializer.toJson<String>(nombre),
      'comparte_desgaste': serializer.toJson<bool>(comparteDesgaste),
      'aprobar_desde': serializer.toJson<int?>(aprobarDesde),
      'admin_agrega_vehiculos': serializer.toJson<bool>(adminAgregaVehiculos),
    };
  }

  Empresa copyWith({
    String? id,
    String? nombre,
    bool? comparteDesgaste,
    Value<int?> aprobarDesde = const Value.absent(),
    bool? adminAgregaVehiculos,
  }) => Empresa(
    id: id ?? this.id,
    nombre: nombre ?? this.nombre,
    comparteDesgaste: comparteDesgaste ?? this.comparteDesgaste,
    aprobarDesde: aprobarDesde.present ? aprobarDesde.value : this.aprobarDesde,
    adminAgregaVehiculos: adminAgregaVehiculos ?? this.adminAgregaVehiculos,
  );
  Empresa copyWithCompanion(EmpresasCompanion data) {
    return Empresa(
      id: data.id.present ? data.id.value : this.id,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      comparteDesgaste: data.comparteDesgaste.present
          ? data.comparteDesgaste.value
          : this.comparteDesgaste,
      aprobarDesde: data.aprobarDesde.present
          ? data.aprobarDesde.value
          : this.aprobarDesde,
      adminAgregaVehiculos: data.adminAgregaVehiculos.present
          ? data.adminAgregaVehiculos.value
          : this.adminAgregaVehiculos,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Empresa(')
          ..write('id: $id, ')
          ..write('nombre: $nombre, ')
          ..write('comparteDesgaste: $comparteDesgaste, ')
          ..write('aprobarDesde: $aprobarDesde, ')
          ..write('adminAgregaVehiculos: $adminAgregaVehiculos')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    nombre,
    comparteDesgaste,
    aprobarDesde,
    adminAgregaVehiculos,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Empresa &&
          other.id == this.id &&
          other.nombre == this.nombre &&
          other.comparteDesgaste == this.comparteDesgaste &&
          other.aprobarDesde == this.aprobarDesde &&
          other.adminAgregaVehiculos == this.adminAgregaVehiculos);
}

class EmpresasCompanion extends UpdateCompanion<Empresa> {
  final Value<String> id;
  final Value<String> nombre;
  final Value<bool> comparteDesgaste;
  final Value<int?> aprobarDesde;
  final Value<bool> adminAgregaVehiculos;
  final Value<int> rowid;
  const EmpresasCompanion({
    this.id = const Value.absent(),
    this.nombre = const Value.absent(),
    this.comparteDesgaste = const Value.absent(),
    this.aprobarDesde = const Value.absent(),
    this.adminAgregaVehiculos = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EmpresasCompanion.insert({
    required String id,
    required String nombre,
    this.comparteDesgaste = const Value.absent(),
    this.aprobarDesde = const Value.absent(),
    this.adminAgregaVehiculos = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nombre = Value(nombre);
  static Insertable<Empresa> custom({
    Expression<String>? id,
    Expression<String>? nombre,
    Expression<bool>? comparteDesgaste,
    Expression<int>? aprobarDesde,
    Expression<bool>? adminAgregaVehiculos,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nombre != null) 'nombre': nombre,
      if (comparteDesgaste != null) 'comparte_desgaste': comparteDesgaste,
      if (aprobarDesde != null) 'aprobar_desde': aprobarDesde,
      if (adminAgregaVehiculos != null)
        'admin_agrega_vehiculos': adminAgregaVehiculos,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EmpresasCompanion copyWith({
    Value<String>? id,
    Value<String>? nombre,
    Value<bool>? comparteDesgaste,
    Value<int?>? aprobarDesde,
    Value<bool>? adminAgregaVehiculos,
    Value<int>? rowid,
  }) {
    return EmpresasCompanion(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      comparteDesgaste: comparteDesgaste ?? this.comparteDesgaste,
      aprobarDesde: aprobarDesde ?? this.aprobarDesde,
      adminAgregaVehiculos: adminAgregaVehiculos ?? this.adminAgregaVehiculos,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (comparteDesgaste.present) {
      map['comparte_desgaste'] = Variable<bool>(comparteDesgaste.value);
    }
    if (aprobarDesde.present) {
      map['aprobar_desde'] = Variable<int>(aprobarDesde.value);
    }
    if (adminAgregaVehiculos.present) {
      map['admin_agrega_vehiculos'] = Variable<bool>(
        adminAgregaVehiculos.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EmpresasCompanion(')
          ..write('id: $id, ')
          ..write('nombre: $nombre, ')
          ..write('comparteDesgaste: $comparteDesgaste, ')
          ..write('aprobarDesde: $aprobarDesde, ')
          ..write('adminAgregaVehiculos: $adminAgregaVehiculos, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Usuarios extends Table with TableInfo<Usuarios, Usuario> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Usuarios(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _rolMeta = const VerificationMeta('rol');
  late final GeneratedColumn<String> rol = GeneratedColumn<String>(
    'rol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _activoMeta = const VerificationMeta('activo');
  late final GeneratedColumn<bool> activo = GeneratedColumn<bool>(
    'activo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _correoMeta = const VerificationMeta('correo');
  late final GeneratedColumn<String> correo = GeneratedColumn<String>(
    'correo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _telefonoMeta = const VerificationMeta(
    'telefono',
  );
  late final GeneratedColumn<String> telefono = GeneratedColumn<String>(
    'telefono',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _jefeIdMeta = const VerificationMeta('jefeId');
  late final GeneratedColumn<String> jefeId = GeneratedColumn<String>(
    'jefe_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _superusuarioMeta = const VerificationMeta(
    'superusuario',
  );
  late final GeneratedColumn<bool> superusuario = GeneratedColumn<bool>(
    'superusuario',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nombre,
    rol,
    activo,
    correo,
    telefono,
    jefeId,
    superusuario,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usuarios';
  @override
  VerificationContext validateIntegrity(
    Insertable<Usuario> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('rol')) {
      context.handle(
        _rolMeta,
        rol.isAcceptableOrUnknown(data['rol']!, _rolMeta),
      );
    } else if (isInserting) {
      context.missing(_rolMeta);
    }
    if (data.containsKey('activo')) {
      context.handle(
        _activoMeta,
        activo.isAcceptableOrUnknown(data['activo']!, _activoMeta),
      );
    }
    if (data.containsKey('correo')) {
      context.handle(
        _correoMeta,
        correo.isAcceptableOrUnknown(data['correo']!, _correoMeta),
      );
    }
    if (data.containsKey('telefono')) {
      context.handle(
        _telefonoMeta,
        telefono.isAcceptableOrUnknown(data['telefono']!, _telefonoMeta),
      );
    }
    if (data.containsKey('jefe_id')) {
      context.handle(
        _jefeIdMeta,
        jefeId.isAcceptableOrUnknown(data['jefe_id']!, _jefeIdMeta),
      );
    }
    if (data.containsKey('superusuario')) {
      context.handle(
        _superusuarioMeta,
        superusuario.isAcceptableOrUnknown(
          data['superusuario']!,
          _superusuarioMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Usuario map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Usuario(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      rol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rol'],
      )!,
      activo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}activo'],
      )!,
      correo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}correo'],
      ),
      telefono: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}telefono'],
      ),
      jefeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jefe_id'],
      ),
      superusuario: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}superusuario'],
      )!,
    );
  }

  @override
  Usuarios createAlias(String alias) {
    return Usuarios(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Usuario extends DataClass implements Insertable<Usuario> {
  final String id;
  final String nombre;
  final String rol;
  final bool activo;
  final String? correo;
  final String? telefono;
  final String? jefeId;
  final bool superusuario;
  const Usuario({
    required this.id,
    required this.nombre,
    required this.rol,
    required this.activo,
    this.correo,
    this.telefono,
    this.jefeId,
    required this.superusuario,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nombre'] = Variable<String>(nombre);
    map['rol'] = Variable<String>(rol);
    map['activo'] = Variable<bool>(activo);
    if (!nullToAbsent || correo != null) {
      map['correo'] = Variable<String>(correo);
    }
    if (!nullToAbsent || telefono != null) {
      map['telefono'] = Variable<String>(telefono);
    }
    if (!nullToAbsent || jefeId != null) {
      map['jefe_id'] = Variable<String>(jefeId);
    }
    map['superusuario'] = Variable<bool>(superusuario);
    return map;
  }

  UsuariosCompanion toCompanion(bool nullToAbsent) {
    return UsuariosCompanion(
      id: Value(id),
      nombre: Value(nombre),
      rol: Value(rol),
      activo: Value(activo),
      correo: correo == null && nullToAbsent
          ? const Value.absent()
          : Value(correo),
      telefono: telefono == null && nullToAbsent
          ? const Value.absent()
          : Value(telefono),
      jefeId: jefeId == null && nullToAbsent
          ? const Value.absent()
          : Value(jefeId),
      superusuario: Value(superusuario),
    );
  }

  factory Usuario.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Usuario(
      id: serializer.fromJson<String>(json['id']),
      nombre: serializer.fromJson<String>(json['nombre']),
      rol: serializer.fromJson<String>(json['rol']),
      activo: serializer.fromJson<bool>(json['activo']),
      correo: serializer.fromJson<String?>(json['correo']),
      telefono: serializer.fromJson<String?>(json['telefono']),
      jefeId: serializer.fromJson<String?>(json['jefe_id']),
      superusuario: serializer.fromJson<bool>(json['superusuario']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nombre': serializer.toJson<String>(nombre),
      'rol': serializer.toJson<String>(rol),
      'activo': serializer.toJson<bool>(activo),
      'correo': serializer.toJson<String?>(correo),
      'telefono': serializer.toJson<String?>(telefono),
      'jefe_id': serializer.toJson<String?>(jefeId),
      'superusuario': serializer.toJson<bool>(superusuario),
    };
  }

  Usuario copyWith({
    String? id,
    String? nombre,
    String? rol,
    bool? activo,
    Value<String?> correo = const Value.absent(),
    Value<String?> telefono = const Value.absent(),
    Value<String?> jefeId = const Value.absent(),
    bool? superusuario,
  }) => Usuario(
    id: id ?? this.id,
    nombre: nombre ?? this.nombre,
    rol: rol ?? this.rol,
    activo: activo ?? this.activo,
    correo: correo.present ? correo.value : this.correo,
    telefono: telefono.present ? telefono.value : this.telefono,
    jefeId: jefeId.present ? jefeId.value : this.jefeId,
    superusuario: superusuario ?? this.superusuario,
  );
  Usuario copyWithCompanion(UsuariosCompanion data) {
    return Usuario(
      id: data.id.present ? data.id.value : this.id,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      rol: data.rol.present ? data.rol.value : this.rol,
      activo: data.activo.present ? data.activo.value : this.activo,
      correo: data.correo.present ? data.correo.value : this.correo,
      telefono: data.telefono.present ? data.telefono.value : this.telefono,
      jefeId: data.jefeId.present ? data.jefeId.value : this.jefeId,
      superusuario: data.superusuario.present
          ? data.superusuario.value
          : this.superusuario,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Usuario(')
          ..write('id: $id, ')
          ..write('nombre: $nombre, ')
          ..write('rol: $rol, ')
          ..write('activo: $activo, ')
          ..write('correo: $correo, ')
          ..write('telefono: $telefono, ')
          ..write('jefeId: $jefeId, ')
          ..write('superusuario: $superusuario')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    nombre,
    rol,
    activo,
    correo,
    telefono,
    jefeId,
    superusuario,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Usuario &&
          other.id == this.id &&
          other.nombre == this.nombre &&
          other.rol == this.rol &&
          other.activo == this.activo &&
          other.correo == this.correo &&
          other.telefono == this.telefono &&
          other.jefeId == this.jefeId &&
          other.superusuario == this.superusuario);
}

class UsuariosCompanion extends UpdateCompanion<Usuario> {
  final Value<String> id;
  final Value<String> nombre;
  final Value<String> rol;
  final Value<bool> activo;
  final Value<String?> correo;
  final Value<String?> telefono;
  final Value<String?> jefeId;
  final Value<bool> superusuario;
  final Value<int> rowid;
  const UsuariosCompanion({
    this.id = const Value.absent(),
    this.nombre = const Value.absent(),
    this.rol = const Value.absent(),
    this.activo = const Value.absent(),
    this.correo = const Value.absent(),
    this.telefono = const Value.absent(),
    this.jefeId = const Value.absent(),
    this.superusuario = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsuariosCompanion.insert({
    required String id,
    required String nombre,
    required String rol,
    this.activo = const Value.absent(),
    this.correo = const Value.absent(),
    this.telefono = const Value.absent(),
    this.jefeId = const Value.absent(),
    this.superusuario = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nombre = Value(nombre),
       rol = Value(rol);
  static Insertable<Usuario> custom({
    Expression<String>? id,
    Expression<String>? nombre,
    Expression<String>? rol,
    Expression<bool>? activo,
    Expression<String>? correo,
    Expression<String>? telefono,
    Expression<String>? jefeId,
    Expression<bool>? superusuario,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nombre != null) 'nombre': nombre,
      if (rol != null) 'rol': rol,
      if (activo != null) 'activo': activo,
      if (correo != null) 'correo': correo,
      if (telefono != null) 'telefono': telefono,
      if (jefeId != null) 'jefe_id': jefeId,
      if (superusuario != null) 'superusuario': superusuario,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsuariosCompanion copyWith({
    Value<String>? id,
    Value<String>? nombre,
    Value<String>? rol,
    Value<bool>? activo,
    Value<String?>? correo,
    Value<String?>? telefono,
    Value<String?>? jefeId,
    Value<bool>? superusuario,
    Value<int>? rowid,
  }) {
    return UsuariosCompanion(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      rol: rol ?? this.rol,
      activo: activo ?? this.activo,
      correo: correo ?? this.correo,
      telefono: telefono ?? this.telefono,
      jefeId: jefeId ?? this.jefeId,
      superusuario: superusuario ?? this.superusuario,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (rol.present) {
      map['rol'] = Variable<String>(rol.value);
    }
    if (activo.present) {
      map['activo'] = Variable<bool>(activo.value);
    }
    if (correo.present) {
      map['correo'] = Variable<String>(correo.value);
    }
    if (telefono.present) {
      map['telefono'] = Variable<String>(telefono.value);
    }
    if (jefeId.present) {
      map['jefe_id'] = Variable<String>(jefeId.value);
    }
    if (superusuario.present) {
      map['superusuario'] = Variable<bool>(superusuario.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsuariosCompanion(')
          ..write('id: $id, ')
          ..write('nombre: $nombre, ')
          ..write('rol: $rol, ')
          ..write('activo: $activo, ')
          ..write('correo: $correo, ')
          ..write('telefono: $telefono, ')
          ..write('jefeId: $jefeId, ')
          ..write('superusuario: $superusuario, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Vehiculos extends Table with TableInfo<Vehiculos, Vehiculo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Vehiculos(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _placaMeta = const VerificationMeta('placa');
  late final GeneratedColumn<String> placa = GeneratedColumn<String>(
    'placa',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _marcaMeta = const VerificationMeta('marca');
  late final GeneratedColumn<String> marca = GeneratedColumn<String>(
    'marca',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _modeloMeta = const VerificationMeta('modelo');
  late final GeneratedColumn<String> modelo = GeneratedColumn<String>(
    'modelo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _anioMeta = const VerificationMeta('anio');
  late final GeneratedColumn<int> anio = GeneratedColumn<int>(
    'anio',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _vinMeta = const VerificationMeta('vin');
  late final GeneratedColumn<String> vin = GeneratedColumn<String>(
    'vin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _configuracionMeta = const VerificationMeta(
    'configuracion',
  );
  late final GeneratedColumn<String> configuracion = GeneratedColumn<String>(
    'configuracion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _kmActualMeta = const VerificationMeta(
    'kmActual',
  );
  late final GeneratedColumn<int> kmActual = GeneratedColumn<int>(
    'km_actual',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _activoMeta = const VerificationMeta('activo');
  late final GeneratedColumn<bool> activo = GeneratedColumn<bool>(
    'activo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _conductorIdMeta = const VerificationMeta(
    'conductorId',
  );
  late final GeneratedColumn<String> conductorId = GeneratedColumn<String>(
    'conductor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _horasActualMeta = const VerificationMeta(
    'horasActual',
  );
  late final GeneratedColumn<int> horasActual = GeneratedColumn<int>(
    'horas_actual',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _suspensionMeta = const VerificationMeta(
    'suspension',
  );
  late final GeneratedColumn<String> suspension = GeneratedColumn<String>(
    'suspension',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'ballesta\'',
    defaultValue: const CustomExpression('\'ballesta\''),
  );
  static const VerificationMeta _combustibleMeta = const VerificationMeta(
    'combustible',
  );
  late final GeneratedColumn<String> combustible = GeneratedColumn<String>(
    'combustible',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'diesel\'',
    defaultValue: const CustomExpression('\'diesel\''),
  );
  static const VerificationMeta _frenosMeta = const VerificationMeta('frenos');
  late final GeneratedColumn<String> frenos = GeneratedColumn<String>(
    'frenos',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'aire\'',
    defaultValue: const CustomExpression('\'aire\''),
  );
  static const VerificationMeta _motorMeta = const VerificationMeta('motor');
  late final GeneratedColumn<String> motor = GeneratedColumn<String>(
    'motor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _paradoDesdeMeta = const VerificationMeta(
    'paradoDesde',
  );
  late final GeneratedColumn<String> paradoDesde = GeneratedColumn<String>(
    'parado_desde',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _paradoMotivoMeta = const VerificationMeta(
    'paradoMotivo',
  );
  late final GeneratedColumn<String> paradoMotivo = GeneratedColumn<String>(
    'parado_motivo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tipo,
    placa,
    marca,
    modelo,
    anio,
    vin,
    configuracion,
    kmActual,
    activo,
    conductorId,
    horasActual,
    suspension,
    combustible,
    frenos,
    motor,
    paradoDesde,
    paradoMotivo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vehiculos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Vehiculo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('placa')) {
      context.handle(
        _placaMeta,
        placa.isAcceptableOrUnknown(data['placa']!, _placaMeta),
      );
    } else if (isInserting) {
      context.missing(_placaMeta);
    }
    if (data.containsKey('marca')) {
      context.handle(
        _marcaMeta,
        marca.isAcceptableOrUnknown(data['marca']!, _marcaMeta),
      );
    }
    if (data.containsKey('modelo')) {
      context.handle(
        _modeloMeta,
        modelo.isAcceptableOrUnknown(data['modelo']!, _modeloMeta),
      );
    }
    if (data.containsKey('anio')) {
      context.handle(
        _anioMeta,
        anio.isAcceptableOrUnknown(data['anio']!, _anioMeta),
      );
    }
    if (data.containsKey('vin')) {
      context.handle(
        _vinMeta,
        vin.isAcceptableOrUnknown(data['vin']!, _vinMeta),
      );
    }
    if (data.containsKey('configuracion')) {
      context.handle(
        _configuracionMeta,
        configuracion.isAcceptableOrUnknown(
          data['configuracion']!,
          _configuracionMeta,
        ),
      );
    }
    if (data.containsKey('km_actual')) {
      context.handle(
        _kmActualMeta,
        kmActual.isAcceptableOrUnknown(data['km_actual']!, _kmActualMeta),
      );
    }
    if (data.containsKey('activo')) {
      context.handle(
        _activoMeta,
        activo.isAcceptableOrUnknown(data['activo']!, _activoMeta),
      );
    }
    if (data.containsKey('conductor_id')) {
      context.handle(
        _conductorIdMeta,
        conductorId.isAcceptableOrUnknown(
          data['conductor_id']!,
          _conductorIdMeta,
        ),
      );
    }
    if (data.containsKey('horas_actual')) {
      context.handle(
        _horasActualMeta,
        horasActual.isAcceptableOrUnknown(
          data['horas_actual']!,
          _horasActualMeta,
        ),
      );
    }
    if (data.containsKey('suspension')) {
      context.handle(
        _suspensionMeta,
        suspension.isAcceptableOrUnknown(data['suspension']!, _suspensionMeta),
      );
    }
    if (data.containsKey('combustible')) {
      context.handle(
        _combustibleMeta,
        combustible.isAcceptableOrUnknown(
          data['combustible']!,
          _combustibleMeta,
        ),
      );
    }
    if (data.containsKey('frenos')) {
      context.handle(
        _frenosMeta,
        frenos.isAcceptableOrUnknown(data['frenos']!, _frenosMeta),
      );
    }
    if (data.containsKey('motor')) {
      context.handle(
        _motorMeta,
        motor.isAcceptableOrUnknown(data['motor']!, _motorMeta),
      );
    }
    if (data.containsKey('parado_desde')) {
      context.handle(
        _paradoDesdeMeta,
        paradoDesde.isAcceptableOrUnknown(
          data['parado_desde']!,
          _paradoDesdeMeta,
        ),
      );
    }
    if (data.containsKey('parado_motivo')) {
      context.handle(
        _paradoMotivoMeta,
        paradoMotivo.isAcceptableOrUnknown(
          data['parado_motivo']!,
          _paradoMotivoMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Vehiculo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Vehiculo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      placa: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}placa'],
      )!,
      marca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}marca'],
      ),
      modelo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}modelo'],
      ),
      anio: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}anio'],
      ),
      vin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vin'],
      ),
      configuracion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}configuracion'],
      ),
      kmActual: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}km_actual'],
      )!,
      activo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}activo'],
      )!,
      conductorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conductor_id'],
      ),
      horasActual: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}horas_actual'],
      ),
      suspension: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}suspension'],
      )!,
      combustible: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}combustible'],
      )!,
      frenos: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frenos'],
      )!,
      motor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motor'],
      ),
      paradoDesde: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parado_desde'],
      ),
      paradoMotivo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parado_motivo'],
      ),
    );
  }

  @override
  Vehiculos createAlias(String alias) {
    return Vehiculos(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Vehiculo extends DataClass implements Insertable<Vehiculo> {
  final String id;
  final String tipo;
  final String placa;
  final String? marca;
  final String? modelo;
  final int? anio;
  final String? vin;
  final String? configuracion;
  final int kmActual;
  final bool activo;
  final String? conductorId;
  final int? horasActual;
  final String suspension;
  final String combustible;
  final String frenos;
  final String? motor;
  final String? paradoDesde;
  final String? paradoMotivo;
  const Vehiculo({
    required this.id,
    required this.tipo,
    required this.placa,
    this.marca,
    this.modelo,
    this.anio,
    this.vin,
    this.configuracion,
    required this.kmActual,
    required this.activo,
    this.conductorId,
    this.horasActual,
    required this.suspension,
    required this.combustible,
    required this.frenos,
    this.motor,
    this.paradoDesde,
    this.paradoMotivo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['tipo'] = Variable<String>(tipo);
    map['placa'] = Variable<String>(placa);
    if (!nullToAbsent || marca != null) {
      map['marca'] = Variable<String>(marca);
    }
    if (!nullToAbsent || modelo != null) {
      map['modelo'] = Variable<String>(modelo);
    }
    if (!nullToAbsent || anio != null) {
      map['anio'] = Variable<int>(anio);
    }
    if (!nullToAbsent || vin != null) {
      map['vin'] = Variable<String>(vin);
    }
    if (!nullToAbsent || configuracion != null) {
      map['configuracion'] = Variable<String>(configuracion);
    }
    map['km_actual'] = Variable<int>(kmActual);
    map['activo'] = Variable<bool>(activo);
    if (!nullToAbsent || conductorId != null) {
      map['conductor_id'] = Variable<String>(conductorId);
    }
    if (!nullToAbsent || horasActual != null) {
      map['horas_actual'] = Variable<int>(horasActual);
    }
    map['suspension'] = Variable<String>(suspension);
    map['combustible'] = Variable<String>(combustible);
    map['frenos'] = Variable<String>(frenos);
    if (!nullToAbsent || motor != null) {
      map['motor'] = Variable<String>(motor);
    }
    if (!nullToAbsent || paradoDesde != null) {
      map['parado_desde'] = Variable<String>(paradoDesde);
    }
    if (!nullToAbsent || paradoMotivo != null) {
      map['parado_motivo'] = Variable<String>(paradoMotivo);
    }
    return map;
  }

  VehiculosCompanion toCompanion(bool nullToAbsent) {
    return VehiculosCompanion(
      id: Value(id),
      tipo: Value(tipo),
      placa: Value(placa),
      marca: marca == null && nullToAbsent
          ? const Value.absent()
          : Value(marca),
      modelo: modelo == null && nullToAbsent
          ? const Value.absent()
          : Value(modelo),
      anio: anio == null && nullToAbsent ? const Value.absent() : Value(anio),
      vin: vin == null && nullToAbsent ? const Value.absent() : Value(vin),
      configuracion: configuracion == null && nullToAbsent
          ? const Value.absent()
          : Value(configuracion),
      kmActual: Value(kmActual),
      activo: Value(activo),
      conductorId: conductorId == null && nullToAbsent
          ? const Value.absent()
          : Value(conductorId),
      horasActual: horasActual == null && nullToAbsent
          ? const Value.absent()
          : Value(horasActual),
      suspension: Value(suspension),
      combustible: Value(combustible),
      frenos: Value(frenos),
      motor: motor == null && nullToAbsent
          ? const Value.absent()
          : Value(motor),
      paradoDesde: paradoDesde == null && nullToAbsent
          ? const Value.absent()
          : Value(paradoDesde),
      paradoMotivo: paradoMotivo == null && nullToAbsent
          ? const Value.absent()
          : Value(paradoMotivo),
    );
  }

  factory Vehiculo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Vehiculo(
      id: serializer.fromJson<String>(json['id']),
      tipo: serializer.fromJson<String>(json['tipo']),
      placa: serializer.fromJson<String>(json['placa']),
      marca: serializer.fromJson<String?>(json['marca']),
      modelo: serializer.fromJson<String?>(json['modelo']),
      anio: serializer.fromJson<int?>(json['anio']),
      vin: serializer.fromJson<String?>(json['vin']),
      configuracion: serializer.fromJson<String?>(json['configuracion']),
      kmActual: serializer.fromJson<int>(json['km_actual']),
      activo: serializer.fromJson<bool>(json['activo']),
      conductorId: serializer.fromJson<String?>(json['conductor_id']),
      horasActual: serializer.fromJson<int?>(json['horas_actual']),
      suspension: serializer.fromJson<String>(json['suspension']),
      combustible: serializer.fromJson<String>(json['combustible']),
      frenos: serializer.fromJson<String>(json['frenos']),
      motor: serializer.fromJson<String?>(json['motor']),
      paradoDesde: serializer.fromJson<String?>(json['parado_desde']),
      paradoMotivo: serializer.fromJson<String?>(json['parado_motivo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tipo': serializer.toJson<String>(tipo),
      'placa': serializer.toJson<String>(placa),
      'marca': serializer.toJson<String?>(marca),
      'modelo': serializer.toJson<String?>(modelo),
      'anio': serializer.toJson<int?>(anio),
      'vin': serializer.toJson<String?>(vin),
      'configuracion': serializer.toJson<String?>(configuracion),
      'km_actual': serializer.toJson<int>(kmActual),
      'activo': serializer.toJson<bool>(activo),
      'conductor_id': serializer.toJson<String?>(conductorId),
      'horas_actual': serializer.toJson<int?>(horasActual),
      'suspension': serializer.toJson<String>(suspension),
      'combustible': serializer.toJson<String>(combustible),
      'frenos': serializer.toJson<String>(frenos),
      'motor': serializer.toJson<String?>(motor),
      'parado_desde': serializer.toJson<String?>(paradoDesde),
      'parado_motivo': serializer.toJson<String?>(paradoMotivo),
    };
  }

  Vehiculo copyWith({
    String? id,
    String? tipo,
    String? placa,
    Value<String?> marca = const Value.absent(),
    Value<String?> modelo = const Value.absent(),
    Value<int?> anio = const Value.absent(),
    Value<String?> vin = const Value.absent(),
    Value<String?> configuracion = const Value.absent(),
    int? kmActual,
    bool? activo,
    Value<String?> conductorId = const Value.absent(),
    Value<int?> horasActual = const Value.absent(),
    String? suspension,
    String? combustible,
    String? frenos,
    Value<String?> motor = const Value.absent(),
    Value<String?> paradoDesde = const Value.absent(),
    Value<String?> paradoMotivo = const Value.absent(),
  }) => Vehiculo(
    id: id ?? this.id,
    tipo: tipo ?? this.tipo,
    placa: placa ?? this.placa,
    marca: marca.present ? marca.value : this.marca,
    modelo: modelo.present ? modelo.value : this.modelo,
    anio: anio.present ? anio.value : this.anio,
    vin: vin.present ? vin.value : this.vin,
    configuracion: configuracion.present
        ? configuracion.value
        : this.configuracion,
    kmActual: kmActual ?? this.kmActual,
    activo: activo ?? this.activo,
    conductorId: conductorId.present ? conductorId.value : this.conductorId,
    horasActual: horasActual.present ? horasActual.value : this.horasActual,
    suspension: suspension ?? this.suspension,
    combustible: combustible ?? this.combustible,
    frenos: frenos ?? this.frenos,
    motor: motor.present ? motor.value : this.motor,
    paradoDesde: paradoDesde.present ? paradoDesde.value : this.paradoDesde,
    paradoMotivo: paradoMotivo.present ? paradoMotivo.value : this.paradoMotivo,
  );
  Vehiculo copyWithCompanion(VehiculosCompanion data) {
    return Vehiculo(
      id: data.id.present ? data.id.value : this.id,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      placa: data.placa.present ? data.placa.value : this.placa,
      marca: data.marca.present ? data.marca.value : this.marca,
      modelo: data.modelo.present ? data.modelo.value : this.modelo,
      anio: data.anio.present ? data.anio.value : this.anio,
      vin: data.vin.present ? data.vin.value : this.vin,
      configuracion: data.configuracion.present
          ? data.configuracion.value
          : this.configuracion,
      kmActual: data.kmActual.present ? data.kmActual.value : this.kmActual,
      activo: data.activo.present ? data.activo.value : this.activo,
      conductorId: data.conductorId.present
          ? data.conductorId.value
          : this.conductorId,
      horasActual: data.horasActual.present
          ? data.horasActual.value
          : this.horasActual,
      suspension: data.suspension.present
          ? data.suspension.value
          : this.suspension,
      combustible: data.combustible.present
          ? data.combustible.value
          : this.combustible,
      frenos: data.frenos.present ? data.frenos.value : this.frenos,
      motor: data.motor.present ? data.motor.value : this.motor,
      paradoDesde: data.paradoDesde.present
          ? data.paradoDesde.value
          : this.paradoDesde,
      paradoMotivo: data.paradoMotivo.present
          ? data.paradoMotivo.value
          : this.paradoMotivo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Vehiculo(')
          ..write('id: $id, ')
          ..write('tipo: $tipo, ')
          ..write('placa: $placa, ')
          ..write('marca: $marca, ')
          ..write('modelo: $modelo, ')
          ..write('anio: $anio, ')
          ..write('vin: $vin, ')
          ..write('configuracion: $configuracion, ')
          ..write('kmActual: $kmActual, ')
          ..write('activo: $activo, ')
          ..write('conductorId: $conductorId, ')
          ..write('horasActual: $horasActual, ')
          ..write('suspension: $suspension, ')
          ..write('combustible: $combustible, ')
          ..write('frenos: $frenos, ')
          ..write('motor: $motor, ')
          ..write('paradoDesde: $paradoDesde, ')
          ..write('paradoMotivo: $paradoMotivo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    tipo,
    placa,
    marca,
    modelo,
    anio,
    vin,
    configuracion,
    kmActual,
    activo,
    conductorId,
    horasActual,
    suspension,
    combustible,
    frenos,
    motor,
    paradoDesde,
    paradoMotivo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Vehiculo &&
          other.id == this.id &&
          other.tipo == this.tipo &&
          other.placa == this.placa &&
          other.marca == this.marca &&
          other.modelo == this.modelo &&
          other.anio == this.anio &&
          other.vin == this.vin &&
          other.configuracion == this.configuracion &&
          other.kmActual == this.kmActual &&
          other.activo == this.activo &&
          other.conductorId == this.conductorId &&
          other.horasActual == this.horasActual &&
          other.suspension == this.suspension &&
          other.combustible == this.combustible &&
          other.frenos == this.frenos &&
          other.motor == this.motor &&
          other.paradoDesde == this.paradoDesde &&
          other.paradoMotivo == this.paradoMotivo);
}

class VehiculosCompanion extends UpdateCompanion<Vehiculo> {
  final Value<String> id;
  final Value<String> tipo;
  final Value<String> placa;
  final Value<String?> marca;
  final Value<String?> modelo;
  final Value<int?> anio;
  final Value<String?> vin;
  final Value<String?> configuracion;
  final Value<int> kmActual;
  final Value<bool> activo;
  final Value<String?> conductorId;
  final Value<int?> horasActual;
  final Value<String> suspension;
  final Value<String> combustible;
  final Value<String> frenos;
  final Value<String?> motor;
  final Value<String?> paradoDesde;
  final Value<String?> paradoMotivo;
  final Value<int> rowid;
  const VehiculosCompanion({
    this.id = const Value.absent(),
    this.tipo = const Value.absent(),
    this.placa = const Value.absent(),
    this.marca = const Value.absent(),
    this.modelo = const Value.absent(),
    this.anio = const Value.absent(),
    this.vin = const Value.absent(),
    this.configuracion = const Value.absent(),
    this.kmActual = const Value.absent(),
    this.activo = const Value.absent(),
    this.conductorId = const Value.absent(),
    this.horasActual = const Value.absent(),
    this.suspension = const Value.absent(),
    this.combustible = const Value.absent(),
    this.frenos = const Value.absent(),
    this.motor = const Value.absent(),
    this.paradoDesde = const Value.absent(),
    this.paradoMotivo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VehiculosCompanion.insert({
    required String id,
    required String tipo,
    required String placa,
    this.marca = const Value.absent(),
    this.modelo = const Value.absent(),
    this.anio = const Value.absent(),
    this.vin = const Value.absent(),
    this.configuracion = const Value.absent(),
    this.kmActual = const Value.absent(),
    this.activo = const Value.absent(),
    this.conductorId = const Value.absent(),
    this.horasActual = const Value.absent(),
    this.suspension = const Value.absent(),
    this.combustible = const Value.absent(),
    this.frenos = const Value.absent(),
    this.motor = const Value.absent(),
    this.paradoDesde = const Value.absent(),
    this.paradoMotivo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipo = Value(tipo),
       placa = Value(placa);
  static Insertable<Vehiculo> custom({
    Expression<String>? id,
    Expression<String>? tipo,
    Expression<String>? placa,
    Expression<String>? marca,
    Expression<String>? modelo,
    Expression<int>? anio,
    Expression<String>? vin,
    Expression<String>? configuracion,
    Expression<int>? kmActual,
    Expression<bool>? activo,
    Expression<String>? conductorId,
    Expression<int>? horasActual,
    Expression<String>? suspension,
    Expression<String>? combustible,
    Expression<String>? frenos,
    Expression<String>? motor,
    Expression<String>? paradoDesde,
    Expression<String>? paradoMotivo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tipo != null) 'tipo': tipo,
      if (placa != null) 'placa': placa,
      if (marca != null) 'marca': marca,
      if (modelo != null) 'modelo': modelo,
      if (anio != null) 'anio': anio,
      if (vin != null) 'vin': vin,
      if (configuracion != null) 'configuracion': configuracion,
      if (kmActual != null) 'km_actual': kmActual,
      if (activo != null) 'activo': activo,
      if (conductorId != null) 'conductor_id': conductorId,
      if (horasActual != null) 'horas_actual': horasActual,
      if (suspension != null) 'suspension': suspension,
      if (combustible != null) 'combustible': combustible,
      if (frenos != null) 'frenos': frenos,
      if (motor != null) 'motor': motor,
      if (paradoDesde != null) 'parado_desde': paradoDesde,
      if (paradoMotivo != null) 'parado_motivo': paradoMotivo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VehiculosCompanion copyWith({
    Value<String>? id,
    Value<String>? tipo,
    Value<String>? placa,
    Value<String?>? marca,
    Value<String?>? modelo,
    Value<int?>? anio,
    Value<String?>? vin,
    Value<String?>? configuracion,
    Value<int>? kmActual,
    Value<bool>? activo,
    Value<String?>? conductorId,
    Value<int?>? horasActual,
    Value<String>? suspension,
    Value<String>? combustible,
    Value<String>? frenos,
    Value<String?>? motor,
    Value<String?>? paradoDesde,
    Value<String?>? paradoMotivo,
    Value<int>? rowid,
  }) {
    return VehiculosCompanion(
      id: id ?? this.id,
      tipo: tipo ?? this.tipo,
      placa: placa ?? this.placa,
      marca: marca ?? this.marca,
      modelo: modelo ?? this.modelo,
      anio: anio ?? this.anio,
      vin: vin ?? this.vin,
      configuracion: configuracion ?? this.configuracion,
      kmActual: kmActual ?? this.kmActual,
      activo: activo ?? this.activo,
      conductorId: conductorId ?? this.conductorId,
      horasActual: horasActual ?? this.horasActual,
      suspension: suspension ?? this.suspension,
      combustible: combustible ?? this.combustible,
      frenos: frenos ?? this.frenos,
      motor: motor ?? this.motor,
      paradoDesde: paradoDesde ?? this.paradoDesde,
      paradoMotivo: paradoMotivo ?? this.paradoMotivo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (placa.present) {
      map['placa'] = Variable<String>(placa.value);
    }
    if (marca.present) {
      map['marca'] = Variable<String>(marca.value);
    }
    if (modelo.present) {
      map['modelo'] = Variable<String>(modelo.value);
    }
    if (anio.present) {
      map['anio'] = Variable<int>(anio.value);
    }
    if (vin.present) {
      map['vin'] = Variable<String>(vin.value);
    }
    if (configuracion.present) {
      map['configuracion'] = Variable<String>(configuracion.value);
    }
    if (kmActual.present) {
      map['km_actual'] = Variable<int>(kmActual.value);
    }
    if (activo.present) {
      map['activo'] = Variable<bool>(activo.value);
    }
    if (conductorId.present) {
      map['conductor_id'] = Variable<String>(conductorId.value);
    }
    if (horasActual.present) {
      map['horas_actual'] = Variable<int>(horasActual.value);
    }
    if (suspension.present) {
      map['suspension'] = Variable<String>(suspension.value);
    }
    if (combustible.present) {
      map['combustible'] = Variable<String>(combustible.value);
    }
    if (frenos.present) {
      map['frenos'] = Variable<String>(frenos.value);
    }
    if (motor.present) {
      map['motor'] = Variable<String>(motor.value);
    }
    if (paradoDesde.present) {
      map['parado_desde'] = Variable<String>(paradoDesde.value);
    }
    if (paradoMotivo.present) {
      map['parado_motivo'] = Variable<String>(paradoMotivo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VehiculosCompanion(')
          ..write('id: $id, ')
          ..write('tipo: $tipo, ')
          ..write('placa: $placa, ')
          ..write('marca: $marca, ')
          ..write('modelo: $modelo, ')
          ..write('anio: $anio, ')
          ..write('vin: $vin, ')
          ..write('configuracion: $configuracion, ')
          ..write('kmActual: $kmActual, ')
          ..write('activo: $activo, ')
          ..write('conductorId: $conductorId, ')
          ..write('horasActual: $horasActual, ')
          ..write('suspension: $suspension, ')
          ..write('combustible: $combustible, ')
          ..write('frenos: $frenos, ')
          ..write('motor: $motor, ')
          ..write('paradoDesde: $paradoDesde, ')
          ..write('paradoMotivo: $paradoMotivo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Acoples extends Table with TableInfo<Acoples, Acople> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Acoples(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _tractoIdMeta = const VerificationMeta(
    'tractoId',
  );
  late final GeneratedColumn<String> tractoId = GeneratedColumn<String>(
    'tracto_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _remolqueIdMeta = const VerificationMeta(
    'remolqueId',
  );
  late final GeneratedColumn<String> remolqueId = GeneratedColumn<String>(
    'remolque_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _desdeMeta = const VerificationMeta('desde');
  late final GeneratedColumn<String> desde = GeneratedColumn<String>(
    'desde',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _hastaMeta = const VerificationMeta('hasta');
  late final GeneratedColumn<String> hasta = GeneratedColumn<String>(
    'hasta',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tractoId,
    remolqueId,
    desde,
    hasta,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'acoples';
  @override
  VerificationContext validateIntegrity(
    Insertable<Acople> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tracto_id')) {
      context.handle(
        _tractoIdMeta,
        tractoId.isAcceptableOrUnknown(data['tracto_id']!, _tractoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tractoIdMeta);
    }
    if (data.containsKey('remolque_id')) {
      context.handle(
        _remolqueIdMeta,
        remolqueId.isAcceptableOrUnknown(data['remolque_id']!, _remolqueIdMeta),
      );
    } else if (isInserting) {
      context.missing(_remolqueIdMeta);
    }
    if (data.containsKey('desde')) {
      context.handle(
        _desdeMeta,
        desde.isAcceptableOrUnknown(data['desde']!, _desdeMeta),
      );
    } else if (isInserting) {
      context.missing(_desdeMeta);
    }
    if (data.containsKey('hasta')) {
      context.handle(
        _hastaMeta,
        hasta.isAcceptableOrUnknown(data['hasta']!, _hastaMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Acople map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Acople(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tractoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracto_id'],
      )!,
      remolqueId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remolque_id'],
      )!,
      desde: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}desde'],
      )!,
      hasta: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hasta'],
      ),
    );
  }

  @override
  Acoples createAlias(String alias) {
    return Acoples(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Acople extends DataClass implements Insertable<Acople> {
  final String id;
  final String tractoId;
  final String remolqueId;
  final String desde;
  final String? hasta;
  const Acople({
    required this.id,
    required this.tractoId,
    required this.remolqueId,
    required this.desde,
    this.hasta,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['tracto_id'] = Variable<String>(tractoId);
    map['remolque_id'] = Variable<String>(remolqueId);
    map['desde'] = Variable<String>(desde);
    if (!nullToAbsent || hasta != null) {
      map['hasta'] = Variable<String>(hasta);
    }
    return map;
  }

  AcoplesCompanion toCompanion(bool nullToAbsent) {
    return AcoplesCompanion(
      id: Value(id),
      tractoId: Value(tractoId),
      remolqueId: Value(remolqueId),
      desde: Value(desde),
      hasta: hasta == null && nullToAbsent
          ? const Value.absent()
          : Value(hasta),
    );
  }

  factory Acople.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Acople(
      id: serializer.fromJson<String>(json['id']),
      tractoId: serializer.fromJson<String>(json['tracto_id']),
      remolqueId: serializer.fromJson<String>(json['remolque_id']),
      desde: serializer.fromJson<String>(json['desde']),
      hasta: serializer.fromJson<String?>(json['hasta']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tracto_id': serializer.toJson<String>(tractoId),
      'remolque_id': serializer.toJson<String>(remolqueId),
      'desde': serializer.toJson<String>(desde),
      'hasta': serializer.toJson<String?>(hasta),
    };
  }

  Acople copyWith({
    String? id,
    String? tractoId,
    String? remolqueId,
    String? desde,
    Value<String?> hasta = const Value.absent(),
  }) => Acople(
    id: id ?? this.id,
    tractoId: tractoId ?? this.tractoId,
    remolqueId: remolqueId ?? this.remolqueId,
    desde: desde ?? this.desde,
    hasta: hasta.present ? hasta.value : this.hasta,
  );
  Acople copyWithCompanion(AcoplesCompanion data) {
    return Acople(
      id: data.id.present ? data.id.value : this.id,
      tractoId: data.tractoId.present ? data.tractoId.value : this.tractoId,
      remolqueId: data.remolqueId.present
          ? data.remolqueId.value
          : this.remolqueId,
      desde: data.desde.present ? data.desde.value : this.desde,
      hasta: data.hasta.present ? data.hasta.value : this.hasta,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Acople(')
          ..write('id: $id, ')
          ..write('tractoId: $tractoId, ')
          ..write('remolqueId: $remolqueId, ')
          ..write('desde: $desde, ')
          ..write('hasta: $hasta')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, tractoId, remolqueId, desde, hasta);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Acople &&
          other.id == this.id &&
          other.tractoId == this.tractoId &&
          other.remolqueId == this.remolqueId &&
          other.desde == this.desde &&
          other.hasta == this.hasta);
}

class AcoplesCompanion extends UpdateCompanion<Acople> {
  final Value<String> id;
  final Value<String> tractoId;
  final Value<String> remolqueId;
  final Value<String> desde;
  final Value<String?> hasta;
  final Value<int> rowid;
  const AcoplesCompanion({
    this.id = const Value.absent(),
    this.tractoId = const Value.absent(),
    this.remolqueId = const Value.absent(),
    this.desde = const Value.absent(),
    this.hasta = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AcoplesCompanion.insert({
    required String id,
    required String tractoId,
    required String remolqueId,
    required String desde,
    this.hasta = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tractoId = Value(tractoId),
       remolqueId = Value(remolqueId),
       desde = Value(desde);
  static Insertable<Acople> custom({
    Expression<String>? id,
    Expression<String>? tractoId,
    Expression<String>? remolqueId,
    Expression<String>? desde,
    Expression<String>? hasta,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tractoId != null) 'tracto_id': tractoId,
      if (remolqueId != null) 'remolque_id': remolqueId,
      if (desde != null) 'desde': desde,
      if (hasta != null) 'hasta': hasta,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AcoplesCompanion copyWith({
    Value<String>? id,
    Value<String>? tractoId,
    Value<String>? remolqueId,
    Value<String>? desde,
    Value<String?>? hasta,
    Value<int>? rowid,
  }) {
    return AcoplesCompanion(
      id: id ?? this.id,
      tractoId: tractoId ?? this.tractoId,
      remolqueId: remolqueId ?? this.remolqueId,
      desde: desde ?? this.desde,
      hasta: hasta ?? this.hasta,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tractoId.present) {
      map['tracto_id'] = Variable<String>(tractoId.value);
    }
    if (remolqueId.present) {
      map['remolque_id'] = Variable<String>(remolqueId.value);
    }
    if (desde.present) {
      map['desde'] = Variable<String>(desde.value);
    }
    if (hasta.present) {
      map['hasta'] = Variable<String>(hasta.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AcoplesCompanion(')
          ..write('id: $id, ')
          ..write('tractoId: $tractoId, ')
          ..write('remolqueId: $remolqueId, ')
          ..write('desde: $desde, ')
          ..write('hasta: $hasta, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Posiciones extends Table with TableInfo<Posiciones, Posicione> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Posiciones(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _vehiculoIdMeta = const VerificationMeta(
    'vehiculoId',
  );
  late final GeneratedColumn<String> vehiculoId = GeneratedColumn<String>(
    'vehiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _codigoMeta = const VerificationMeta('codigo');
  late final GeneratedColumn<String> codigo = GeneratedColumn<String>(
    'codigo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sistemaMeta = const VerificationMeta(
    'sistema',
  );
  late final GeneratedColumn<String> sistema = GeneratedColumn<String>(
    'sistema',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ejeMeta = const VerificationMeta('eje');
  late final GeneratedColumn<int> eje = GeneratedColumn<int>(
    'eje',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _ladoMeta = const VerificationMeta('lado');
  late final GeneratedColumn<String> lado = GeneratedColumn<String>(
    'lado',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _padreIdMeta = const VerificationMeta(
    'padreId',
  );
  late final GeneratedColumn<String> padreId = GeneratedColumn<String>(
    'padre_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _activoMeta = const VerificationMeta('activo');
  late final GeneratedColumn<bool> activo = GeneratedColumn<bool>(
    'activo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehiculoId,
    codigo,
    nombre,
    sistema,
    tipo,
    eje,
    lado,
    padreId,
    activo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'posiciones';
  @override
  VerificationContext validateIntegrity(
    Insertable<Posicione> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('vehiculo_id')) {
      context.handle(
        _vehiculoIdMeta,
        vehiculoId.isAcceptableOrUnknown(data['vehiculo_id']!, _vehiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehiculoIdMeta);
    }
    if (data.containsKey('codigo')) {
      context.handle(
        _codigoMeta,
        codigo.isAcceptableOrUnknown(data['codigo']!, _codigoMeta),
      );
    } else if (isInserting) {
      context.missing(_codigoMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('sistema')) {
      context.handle(
        _sistemaMeta,
        sistema.isAcceptableOrUnknown(data['sistema']!, _sistemaMeta),
      );
    } else if (isInserting) {
      context.missing(_sistemaMeta);
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('eje')) {
      context.handle(
        _ejeMeta,
        eje.isAcceptableOrUnknown(data['eje']!, _ejeMeta),
      );
    }
    if (data.containsKey('lado')) {
      context.handle(
        _ladoMeta,
        lado.isAcceptableOrUnknown(data['lado']!, _ladoMeta),
      );
    }
    if (data.containsKey('padre_id')) {
      context.handle(
        _padreIdMeta,
        padreId.isAcceptableOrUnknown(data['padre_id']!, _padreIdMeta),
      );
    }
    if (data.containsKey('activo')) {
      context.handle(
        _activoMeta,
        activo.isAcceptableOrUnknown(data['activo']!, _activoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Posicione map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Posicione(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      vehiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vehiculo_id'],
      )!,
      codigo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codigo'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      sistema: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sistema'],
      )!,
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      eje: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}eje'],
      ),
      lado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lado'],
      ),
      padreId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}padre_id'],
      ),
      activo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}activo'],
      )!,
    );
  }

  @override
  Posiciones createAlias(String alias) {
    return Posiciones(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Posicione extends DataClass implements Insertable<Posicione> {
  final String id;
  final String vehiculoId;
  final String codigo;
  final String nombre;
  final String sistema;
  final String tipo;
  final int? eje;
  final String? lado;
  final String? padreId;
  final bool activo;
  const Posicione({
    required this.id,
    required this.vehiculoId,
    required this.codigo,
    required this.nombre,
    required this.sistema,
    required this.tipo,
    this.eje,
    this.lado,
    this.padreId,
    required this.activo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['vehiculo_id'] = Variable<String>(vehiculoId);
    map['codigo'] = Variable<String>(codigo);
    map['nombre'] = Variable<String>(nombre);
    map['sistema'] = Variable<String>(sistema);
    map['tipo'] = Variable<String>(tipo);
    if (!nullToAbsent || eje != null) {
      map['eje'] = Variable<int>(eje);
    }
    if (!nullToAbsent || lado != null) {
      map['lado'] = Variable<String>(lado);
    }
    if (!nullToAbsent || padreId != null) {
      map['padre_id'] = Variable<String>(padreId);
    }
    map['activo'] = Variable<bool>(activo);
    return map;
  }

  PosicionesCompanion toCompanion(bool nullToAbsent) {
    return PosicionesCompanion(
      id: Value(id),
      vehiculoId: Value(vehiculoId),
      codigo: Value(codigo),
      nombre: Value(nombre),
      sistema: Value(sistema),
      tipo: Value(tipo),
      eje: eje == null && nullToAbsent ? const Value.absent() : Value(eje),
      lado: lado == null && nullToAbsent ? const Value.absent() : Value(lado),
      padreId: padreId == null && nullToAbsent
          ? const Value.absent()
          : Value(padreId),
      activo: Value(activo),
    );
  }

  factory Posicione.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Posicione(
      id: serializer.fromJson<String>(json['id']),
      vehiculoId: serializer.fromJson<String>(json['vehiculo_id']),
      codigo: serializer.fromJson<String>(json['codigo']),
      nombre: serializer.fromJson<String>(json['nombre']),
      sistema: serializer.fromJson<String>(json['sistema']),
      tipo: serializer.fromJson<String>(json['tipo']),
      eje: serializer.fromJson<int?>(json['eje']),
      lado: serializer.fromJson<String?>(json['lado']),
      padreId: serializer.fromJson<String?>(json['padre_id']),
      activo: serializer.fromJson<bool>(json['activo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'vehiculo_id': serializer.toJson<String>(vehiculoId),
      'codigo': serializer.toJson<String>(codigo),
      'nombre': serializer.toJson<String>(nombre),
      'sistema': serializer.toJson<String>(sistema),
      'tipo': serializer.toJson<String>(tipo),
      'eje': serializer.toJson<int?>(eje),
      'lado': serializer.toJson<String?>(lado),
      'padre_id': serializer.toJson<String?>(padreId),
      'activo': serializer.toJson<bool>(activo),
    };
  }

  Posicione copyWith({
    String? id,
    String? vehiculoId,
    String? codigo,
    String? nombre,
    String? sistema,
    String? tipo,
    Value<int?> eje = const Value.absent(),
    Value<String?> lado = const Value.absent(),
    Value<String?> padreId = const Value.absent(),
    bool? activo,
  }) => Posicione(
    id: id ?? this.id,
    vehiculoId: vehiculoId ?? this.vehiculoId,
    codigo: codigo ?? this.codigo,
    nombre: nombre ?? this.nombre,
    sistema: sistema ?? this.sistema,
    tipo: tipo ?? this.tipo,
    eje: eje.present ? eje.value : this.eje,
    lado: lado.present ? lado.value : this.lado,
    padreId: padreId.present ? padreId.value : this.padreId,
    activo: activo ?? this.activo,
  );
  Posicione copyWithCompanion(PosicionesCompanion data) {
    return Posicione(
      id: data.id.present ? data.id.value : this.id,
      vehiculoId: data.vehiculoId.present
          ? data.vehiculoId.value
          : this.vehiculoId,
      codigo: data.codigo.present ? data.codigo.value : this.codigo,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      sistema: data.sistema.present ? data.sistema.value : this.sistema,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      eje: data.eje.present ? data.eje.value : this.eje,
      lado: data.lado.present ? data.lado.value : this.lado,
      padreId: data.padreId.present ? data.padreId.value : this.padreId,
      activo: data.activo.present ? data.activo.value : this.activo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Posicione(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('codigo: $codigo, ')
          ..write('nombre: $nombre, ')
          ..write('sistema: $sistema, ')
          ..write('tipo: $tipo, ')
          ..write('eje: $eje, ')
          ..write('lado: $lado, ')
          ..write('padreId: $padreId, ')
          ..write('activo: $activo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehiculoId,
    codigo,
    nombre,
    sistema,
    tipo,
    eje,
    lado,
    padreId,
    activo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Posicione &&
          other.id == this.id &&
          other.vehiculoId == this.vehiculoId &&
          other.codigo == this.codigo &&
          other.nombre == this.nombre &&
          other.sistema == this.sistema &&
          other.tipo == this.tipo &&
          other.eje == this.eje &&
          other.lado == this.lado &&
          other.padreId == this.padreId &&
          other.activo == this.activo);
}

class PosicionesCompanion extends UpdateCompanion<Posicione> {
  final Value<String> id;
  final Value<String> vehiculoId;
  final Value<String> codigo;
  final Value<String> nombre;
  final Value<String> sistema;
  final Value<String> tipo;
  final Value<int?> eje;
  final Value<String?> lado;
  final Value<String?> padreId;
  final Value<bool> activo;
  final Value<int> rowid;
  const PosicionesCompanion({
    this.id = const Value.absent(),
    this.vehiculoId = const Value.absent(),
    this.codigo = const Value.absent(),
    this.nombre = const Value.absent(),
    this.sistema = const Value.absent(),
    this.tipo = const Value.absent(),
    this.eje = const Value.absent(),
    this.lado = const Value.absent(),
    this.padreId = const Value.absent(),
    this.activo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PosicionesCompanion.insert({
    required String id,
    required String vehiculoId,
    required String codigo,
    required String nombre,
    required String sistema,
    required String tipo,
    this.eje = const Value.absent(),
    this.lado = const Value.absent(),
    this.padreId = const Value.absent(),
    this.activo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       vehiculoId = Value(vehiculoId),
       codigo = Value(codigo),
       nombre = Value(nombre),
       sistema = Value(sistema),
       tipo = Value(tipo);
  static Insertable<Posicione> custom({
    Expression<String>? id,
    Expression<String>? vehiculoId,
    Expression<String>? codigo,
    Expression<String>? nombre,
    Expression<String>? sistema,
    Expression<String>? tipo,
    Expression<int>? eje,
    Expression<String>? lado,
    Expression<String>? padreId,
    Expression<bool>? activo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehiculoId != null) 'vehiculo_id': vehiculoId,
      if (codigo != null) 'codigo': codigo,
      if (nombre != null) 'nombre': nombre,
      if (sistema != null) 'sistema': sistema,
      if (tipo != null) 'tipo': tipo,
      if (eje != null) 'eje': eje,
      if (lado != null) 'lado': lado,
      if (padreId != null) 'padre_id': padreId,
      if (activo != null) 'activo': activo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PosicionesCompanion copyWith({
    Value<String>? id,
    Value<String>? vehiculoId,
    Value<String>? codigo,
    Value<String>? nombre,
    Value<String>? sistema,
    Value<String>? tipo,
    Value<int?>? eje,
    Value<String?>? lado,
    Value<String?>? padreId,
    Value<bool>? activo,
    Value<int>? rowid,
  }) {
    return PosicionesCompanion(
      id: id ?? this.id,
      vehiculoId: vehiculoId ?? this.vehiculoId,
      codigo: codigo ?? this.codigo,
      nombre: nombre ?? this.nombre,
      sistema: sistema ?? this.sistema,
      tipo: tipo ?? this.tipo,
      eje: eje ?? this.eje,
      lado: lado ?? this.lado,
      padreId: padreId ?? this.padreId,
      activo: activo ?? this.activo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (vehiculoId.present) {
      map['vehiculo_id'] = Variable<String>(vehiculoId.value);
    }
    if (codigo.present) {
      map['codigo'] = Variable<String>(codigo.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (sistema.present) {
      map['sistema'] = Variable<String>(sistema.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (eje.present) {
      map['eje'] = Variable<int>(eje.value);
    }
    if (lado.present) {
      map['lado'] = Variable<String>(lado.value);
    }
    if (padreId.present) {
      map['padre_id'] = Variable<String>(padreId.value);
    }
    if (activo.present) {
      map['activo'] = Variable<bool>(activo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PosicionesCompanion(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('codigo: $codigo, ')
          ..write('nombre: $nombre, ')
          ..write('sistema: $sistema, ')
          ..write('tipo: $tipo, ')
          ..write('eje: $eje, ')
          ..write('lado: $lado, ')
          ..write('padreId: $padreId, ')
          ..write('activo: $activo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LecturasKm extends Table with TableInfo<LecturasKm, LecturasKmData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LecturasKm(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _vehiculoIdMeta = const VerificationMeta(
    'vehiculoId',
  );
  late final GeneratedColumn<String> vehiculoId = GeneratedColumn<String>(
    'vehiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _kmMeta = const VerificationMeta('km');
  late final GeneratedColumn<int> km = GeneratedColumn<int>(
    'km',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _fuenteMeta = const VerificationMeta('fuente');
  late final GeneratedColumn<String> fuente = GeneratedColumn<String>(
    'fuente',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'manual\'',
    defaultValue: const CustomExpression('\'manual\''),
  );
  static const VerificationMeta _leidoEnMeta = const VerificationMeta(
    'leidoEn',
  );
  late final GeneratedColumn<String> leidoEn = GeneratedColumn<String>(
    'leido_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _porRevisarMeta = const VerificationMeta(
    'porRevisar',
  );
  late final GeneratedColumn<bool> porRevisar = GeneratedColumn<bool>(
    'por_revisar',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _anuladoPorMeta = const VerificationMeta(
    'anuladoPor',
  );
  late final GeneratedColumn<String> anuladoPor = GeneratedColumn<String>(
    'anulado_por',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _motivoAnulacionMeta = const VerificationMeta(
    'motivoAnulacion',
  );
  late final GeneratedColumn<String> motivoAnulacion = GeneratedColumn<String>(
    'motivo_anulacion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _creadoPorMeta = const VerificationMeta(
    'creadoPor',
  );
  late final GeneratedColumn<String> creadoPor = GeneratedColumn<String>(
    'creado_por',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _horasMeta = const VerificationMeta('horas');
  late final GeneratedColumn<int> horas = GeneratedColumn<int>(
    'horas',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehiculoId,
    km,
    fuente,
    leidoEn,
    porRevisar,
    anuladoPor,
    motivoAnulacion,
    creadoPor,
    horas,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lecturas_km';
  @override
  VerificationContext validateIntegrity(
    Insertable<LecturasKmData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('vehiculo_id')) {
      context.handle(
        _vehiculoIdMeta,
        vehiculoId.isAcceptableOrUnknown(data['vehiculo_id']!, _vehiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehiculoIdMeta);
    }
    if (data.containsKey('km')) {
      context.handle(_kmMeta, km.isAcceptableOrUnknown(data['km']!, _kmMeta));
    } else if (isInserting) {
      context.missing(_kmMeta);
    }
    if (data.containsKey('fuente')) {
      context.handle(
        _fuenteMeta,
        fuente.isAcceptableOrUnknown(data['fuente']!, _fuenteMeta),
      );
    }
    if (data.containsKey('leido_en')) {
      context.handle(
        _leidoEnMeta,
        leidoEn.isAcceptableOrUnknown(data['leido_en']!, _leidoEnMeta),
      );
    } else if (isInserting) {
      context.missing(_leidoEnMeta);
    }
    if (data.containsKey('por_revisar')) {
      context.handle(
        _porRevisarMeta,
        porRevisar.isAcceptableOrUnknown(data['por_revisar']!, _porRevisarMeta),
      );
    }
    if (data.containsKey('anulado_por')) {
      context.handle(
        _anuladoPorMeta,
        anuladoPor.isAcceptableOrUnknown(data['anulado_por']!, _anuladoPorMeta),
      );
    }
    if (data.containsKey('motivo_anulacion')) {
      context.handle(
        _motivoAnulacionMeta,
        motivoAnulacion.isAcceptableOrUnknown(
          data['motivo_anulacion']!,
          _motivoAnulacionMeta,
        ),
      );
    }
    if (data.containsKey('creado_por')) {
      context.handle(
        _creadoPorMeta,
        creadoPor.isAcceptableOrUnknown(data['creado_por']!, _creadoPorMeta),
      );
    }
    if (data.containsKey('horas')) {
      context.handle(
        _horasMeta,
        horas.isAcceptableOrUnknown(data['horas']!, _horasMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LecturasKmData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LecturasKmData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      vehiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vehiculo_id'],
      )!,
      km: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}km'],
      )!,
      fuente: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fuente'],
      )!,
      leidoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}leido_en'],
      )!,
      porRevisar: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}por_revisar'],
      )!,
      anuladoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anulado_por'],
      ),
      motivoAnulacion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo_anulacion'],
      ),
      creadoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creado_por'],
      ),
      horas: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}horas'],
      ),
    );
  }

  @override
  LecturasKm createAlias(String alias) {
    return LecturasKm(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LecturasKmData extends DataClass implements Insertable<LecturasKmData> {
  final String id;
  final String vehiculoId;
  final int km;
  final String fuente;
  final String leidoEn;
  final bool porRevisar;
  final String? anuladoPor;
  final String? motivoAnulacion;
  final String? creadoPor;
  final int? horas;
  const LecturasKmData({
    required this.id,
    required this.vehiculoId,
    required this.km,
    required this.fuente,
    required this.leidoEn,
    required this.porRevisar,
    this.anuladoPor,
    this.motivoAnulacion,
    this.creadoPor,
    this.horas,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['vehiculo_id'] = Variable<String>(vehiculoId);
    map['km'] = Variable<int>(km);
    map['fuente'] = Variable<String>(fuente);
    map['leido_en'] = Variable<String>(leidoEn);
    map['por_revisar'] = Variable<bool>(porRevisar);
    if (!nullToAbsent || anuladoPor != null) {
      map['anulado_por'] = Variable<String>(anuladoPor);
    }
    if (!nullToAbsent || motivoAnulacion != null) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion);
    }
    if (!nullToAbsent || creadoPor != null) {
      map['creado_por'] = Variable<String>(creadoPor);
    }
    if (!nullToAbsent || horas != null) {
      map['horas'] = Variable<int>(horas);
    }
    return map;
  }

  LecturasKmCompanion toCompanion(bool nullToAbsent) {
    return LecturasKmCompanion(
      id: Value(id),
      vehiculoId: Value(vehiculoId),
      km: Value(km),
      fuente: Value(fuente),
      leidoEn: Value(leidoEn),
      porRevisar: Value(porRevisar),
      anuladoPor: anuladoPor == null && nullToAbsent
          ? const Value.absent()
          : Value(anuladoPor),
      motivoAnulacion: motivoAnulacion == null && nullToAbsent
          ? const Value.absent()
          : Value(motivoAnulacion),
      creadoPor: creadoPor == null && nullToAbsent
          ? const Value.absent()
          : Value(creadoPor),
      horas: horas == null && nullToAbsent
          ? const Value.absent()
          : Value(horas),
    );
  }

  factory LecturasKmData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LecturasKmData(
      id: serializer.fromJson<String>(json['id']),
      vehiculoId: serializer.fromJson<String>(json['vehiculo_id']),
      km: serializer.fromJson<int>(json['km']),
      fuente: serializer.fromJson<String>(json['fuente']),
      leidoEn: serializer.fromJson<String>(json['leido_en']),
      porRevisar: serializer.fromJson<bool>(json['por_revisar']),
      anuladoPor: serializer.fromJson<String?>(json['anulado_por']),
      motivoAnulacion: serializer.fromJson<String?>(json['motivo_anulacion']),
      creadoPor: serializer.fromJson<String?>(json['creado_por']),
      horas: serializer.fromJson<int?>(json['horas']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'vehiculo_id': serializer.toJson<String>(vehiculoId),
      'km': serializer.toJson<int>(km),
      'fuente': serializer.toJson<String>(fuente),
      'leido_en': serializer.toJson<String>(leidoEn),
      'por_revisar': serializer.toJson<bool>(porRevisar),
      'anulado_por': serializer.toJson<String?>(anuladoPor),
      'motivo_anulacion': serializer.toJson<String?>(motivoAnulacion),
      'creado_por': serializer.toJson<String?>(creadoPor),
      'horas': serializer.toJson<int?>(horas),
    };
  }

  LecturasKmData copyWith({
    String? id,
    String? vehiculoId,
    int? km,
    String? fuente,
    String? leidoEn,
    bool? porRevisar,
    Value<String?> anuladoPor = const Value.absent(),
    Value<String?> motivoAnulacion = const Value.absent(),
    Value<String?> creadoPor = const Value.absent(),
    Value<int?> horas = const Value.absent(),
  }) => LecturasKmData(
    id: id ?? this.id,
    vehiculoId: vehiculoId ?? this.vehiculoId,
    km: km ?? this.km,
    fuente: fuente ?? this.fuente,
    leidoEn: leidoEn ?? this.leidoEn,
    porRevisar: porRevisar ?? this.porRevisar,
    anuladoPor: anuladoPor.present ? anuladoPor.value : this.anuladoPor,
    motivoAnulacion: motivoAnulacion.present
        ? motivoAnulacion.value
        : this.motivoAnulacion,
    creadoPor: creadoPor.present ? creadoPor.value : this.creadoPor,
    horas: horas.present ? horas.value : this.horas,
  );
  LecturasKmData copyWithCompanion(LecturasKmCompanion data) {
    return LecturasKmData(
      id: data.id.present ? data.id.value : this.id,
      vehiculoId: data.vehiculoId.present
          ? data.vehiculoId.value
          : this.vehiculoId,
      km: data.km.present ? data.km.value : this.km,
      fuente: data.fuente.present ? data.fuente.value : this.fuente,
      leidoEn: data.leidoEn.present ? data.leidoEn.value : this.leidoEn,
      porRevisar: data.porRevisar.present
          ? data.porRevisar.value
          : this.porRevisar,
      anuladoPor: data.anuladoPor.present
          ? data.anuladoPor.value
          : this.anuladoPor,
      motivoAnulacion: data.motivoAnulacion.present
          ? data.motivoAnulacion.value
          : this.motivoAnulacion,
      creadoPor: data.creadoPor.present ? data.creadoPor.value : this.creadoPor,
      horas: data.horas.present ? data.horas.value : this.horas,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LecturasKmData(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('km: $km, ')
          ..write('fuente: $fuente, ')
          ..write('leidoEn: $leidoEn, ')
          ..write('porRevisar: $porRevisar, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion, ')
          ..write('creadoPor: $creadoPor, ')
          ..write('horas: $horas')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehiculoId,
    km,
    fuente,
    leidoEn,
    porRevisar,
    anuladoPor,
    motivoAnulacion,
    creadoPor,
    horas,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LecturasKmData &&
          other.id == this.id &&
          other.vehiculoId == this.vehiculoId &&
          other.km == this.km &&
          other.fuente == this.fuente &&
          other.leidoEn == this.leidoEn &&
          other.porRevisar == this.porRevisar &&
          other.anuladoPor == this.anuladoPor &&
          other.motivoAnulacion == this.motivoAnulacion &&
          other.creadoPor == this.creadoPor &&
          other.horas == this.horas);
}

class LecturasKmCompanion extends UpdateCompanion<LecturasKmData> {
  final Value<String> id;
  final Value<String> vehiculoId;
  final Value<int> km;
  final Value<String> fuente;
  final Value<String> leidoEn;
  final Value<bool> porRevisar;
  final Value<String?> anuladoPor;
  final Value<String?> motivoAnulacion;
  final Value<String?> creadoPor;
  final Value<int?> horas;
  final Value<int> rowid;
  const LecturasKmCompanion({
    this.id = const Value.absent(),
    this.vehiculoId = const Value.absent(),
    this.km = const Value.absent(),
    this.fuente = const Value.absent(),
    this.leidoEn = const Value.absent(),
    this.porRevisar = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.creadoPor = const Value.absent(),
    this.horas = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LecturasKmCompanion.insert({
    required String id,
    required String vehiculoId,
    required int km,
    this.fuente = const Value.absent(),
    required String leidoEn,
    this.porRevisar = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.creadoPor = const Value.absent(),
    this.horas = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       vehiculoId = Value(vehiculoId),
       km = Value(km),
       leidoEn = Value(leidoEn);
  static Insertable<LecturasKmData> custom({
    Expression<String>? id,
    Expression<String>? vehiculoId,
    Expression<int>? km,
    Expression<String>? fuente,
    Expression<String>? leidoEn,
    Expression<bool>? porRevisar,
    Expression<String>? anuladoPor,
    Expression<String>? motivoAnulacion,
    Expression<String>? creadoPor,
    Expression<int>? horas,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehiculoId != null) 'vehiculo_id': vehiculoId,
      if (km != null) 'km': km,
      if (fuente != null) 'fuente': fuente,
      if (leidoEn != null) 'leido_en': leidoEn,
      if (porRevisar != null) 'por_revisar': porRevisar,
      if (anuladoPor != null) 'anulado_por': anuladoPor,
      if (motivoAnulacion != null) 'motivo_anulacion': motivoAnulacion,
      if (creadoPor != null) 'creado_por': creadoPor,
      if (horas != null) 'horas': horas,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LecturasKmCompanion copyWith({
    Value<String>? id,
    Value<String>? vehiculoId,
    Value<int>? km,
    Value<String>? fuente,
    Value<String>? leidoEn,
    Value<bool>? porRevisar,
    Value<String?>? anuladoPor,
    Value<String?>? motivoAnulacion,
    Value<String?>? creadoPor,
    Value<int?>? horas,
    Value<int>? rowid,
  }) {
    return LecturasKmCompanion(
      id: id ?? this.id,
      vehiculoId: vehiculoId ?? this.vehiculoId,
      km: km ?? this.km,
      fuente: fuente ?? this.fuente,
      leidoEn: leidoEn ?? this.leidoEn,
      porRevisar: porRevisar ?? this.porRevisar,
      anuladoPor: anuladoPor ?? this.anuladoPor,
      motivoAnulacion: motivoAnulacion ?? this.motivoAnulacion,
      creadoPor: creadoPor ?? this.creadoPor,
      horas: horas ?? this.horas,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (vehiculoId.present) {
      map['vehiculo_id'] = Variable<String>(vehiculoId.value);
    }
    if (km.present) {
      map['km'] = Variable<int>(km.value);
    }
    if (fuente.present) {
      map['fuente'] = Variable<String>(fuente.value);
    }
    if (leidoEn.present) {
      map['leido_en'] = Variable<String>(leidoEn.value);
    }
    if (porRevisar.present) {
      map['por_revisar'] = Variable<bool>(porRevisar.value);
    }
    if (anuladoPor.present) {
      map['anulado_por'] = Variable<String>(anuladoPor.value);
    }
    if (motivoAnulacion.present) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion.value);
    }
    if (creadoPor.present) {
      map['creado_por'] = Variable<String>(creadoPor.value);
    }
    if (horas.present) {
      map['horas'] = Variable<int>(horas.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LecturasKmCompanion(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('km: $km, ')
          ..write('fuente: $fuente, ')
          ..write('leidoEn: $leidoEn, ')
          ..write('porRevisar: $porRevisar, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion, ')
          ..write('creadoPor: $creadoPor, ')
          ..write('horas: $horas, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TiposPieza extends Table with TableInfo<TiposPieza, TiposPiezaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TiposPieza(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _codigoMeta = const VerificationMeta('codigo');
  late final GeneratedColumn<String> codigo = GeneratedColumn<String>(
    'codigo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sistemaMeta = const VerificationMeta(
    'sistema',
  );
  late final GeneratedColumn<String> sistema = GeneratedColumn<String>(
    'sistema',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tipoPosicionMeta = const VerificationMeta(
    'tipoPosicion',
  );
  late final GeneratedColumn<String> tipoPosicion = GeneratedColumn<String>(
    'tipo_posicion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _vidaUtilKmMeta = const VerificationMeta(
    'vidaUtilKm',
  );
  late final GeneratedColumn<int> vidaUtilKm = GeneratedColumn<int>(
    'vida_util_km',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _vidaUtilDiasMeta = const VerificationMeta(
    'vidaUtilDias',
  );
  late final GeneratedColumn<int> vidaUtilDias = GeneratedColumn<int>(
    'vida_util_dias',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _activoMeta = const VerificationMeta('activo');
  late final GeneratedColumn<bool> activo = GeneratedColumn<bool>(
    'activo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _minimoBodegaMeta = const VerificationMeta(
    'minimoBodega',
  );
  late final GeneratedColumn<int> minimoBodega = GeneratedColumn<int>(
    'minimo_bodega',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    codigo,
    nombre,
    sistema,
    tipoPosicion,
    vidaUtilKm,
    vidaUtilDias,
    activo,
    minimoBodega,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tipos_pieza';
  @override
  VerificationContext validateIntegrity(
    Insertable<TiposPiezaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('codigo')) {
      context.handle(
        _codigoMeta,
        codigo.isAcceptableOrUnknown(data['codigo']!, _codigoMeta),
      );
    } else if (isInserting) {
      context.missing(_codigoMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('sistema')) {
      context.handle(
        _sistemaMeta,
        sistema.isAcceptableOrUnknown(data['sistema']!, _sistemaMeta),
      );
    } else if (isInserting) {
      context.missing(_sistemaMeta);
    }
    if (data.containsKey('tipo_posicion')) {
      context.handle(
        _tipoPosicionMeta,
        tipoPosicion.isAcceptableOrUnknown(
          data['tipo_posicion']!,
          _tipoPosicionMeta,
        ),
      );
    }
    if (data.containsKey('vida_util_km')) {
      context.handle(
        _vidaUtilKmMeta,
        vidaUtilKm.isAcceptableOrUnknown(
          data['vida_util_km']!,
          _vidaUtilKmMeta,
        ),
      );
    }
    if (data.containsKey('vida_util_dias')) {
      context.handle(
        _vidaUtilDiasMeta,
        vidaUtilDias.isAcceptableOrUnknown(
          data['vida_util_dias']!,
          _vidaUtilDiasMeta,
        ),
      );
    }
    if (data.containsKey('activo')) {
      context.handle(
        _activoMeta,
        activo.isAcceptableOrUnknown(data['activo']!, _activoMeta),
      );
    }
    if (data.containsKey('minimo_bodega')) {
      context.handle(
        _minimoBodegaMeta,
        minimoBodega.isAcceptableOrUnknown(
          data['minimo_bodega']!,
          _minimoBodegaMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TiposPiezaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TiposPiezaData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      codigo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codigo'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      sistema: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sistema'],
      )!,
      tipoPosicion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo_posicion'],
      ),
      vidaUtilKm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vida_util_km'],
      ),
      vidaUtilDias: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vida_util_dias'],
      ),
      activo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}activo'],
      )!,
      minimoBodega: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minimo_bodega'],
      ),
    );
  }

  @override
  TiposPieza createAlias(String alias) {
    return TiposPieza(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class TiposPiezaData extends DataClass implements Insertable<TiposPiezaData> {
  final String id;
  final String codigo;
  final String nombre;
  final String sistema;
  final String? tipoPosicion;
  final int? vidaUtilKm;
  final int? vidaUtilDias;
  final bool activo;
  final int? minimoBodega;
  const TiposPiezaData({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.sistema,
    this.tipoPosicion,
    this.vidaUtilKm,
    this.vidaUtilDias,
    required this.activo,
    this.minimoBodega,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['codigo'] = Variable<String>(codigo);
    map['nombre'] = Variable<String>(nombre);
    map['sistema'] = Variable<String>(sistema);
    if (!nullToAbsent || tipoPosicion != null) {
      map['tipo_posicion'] = Variable<String>(tipoPosicion);
    }
    if (!nullToAbsent || vidaUtilKm != null) {
      map['vida_util_km'] = Variable<int>(vidaUtilKm);
    }
    if (!nullToAbsent || vidaUtilDias != null) {
      map['vida_util_dias'] = Variable<int>(vidaUtilDias);
    }
    map['activo'] = Variable<bool>(activo);
    if (!nullToAbsent || minimoBodega != null) {
      map['minimo_bodega'] = Variable<int>(minimoBodega);
    }
    return map;
  }

  TiposPiezaCompanion toCompanion(bool nullToAbsent) {
    return TiposPiezaCompanion(
      id: Value(id),
      codigo: Value(codigo),
      nombre: Value(nombre),
      sistema: Value(sistema),
      tipoPosicion: tipoPosicion == null && nullToAbsent
          ? const Value.absent()
          : Value(tipoPosicion),
      vidaUtilKm: vidaUtilKm == null && nullToAbsent
          ? const Value.absent()
          : Value(vidaUtilKm),
      vidaUtilDias: vidaUtilDias == null && nullToAbsent
          ? const Value.absent()
          : Value(vidaUtilDias),
      activo: Value(activo),
      minimoBodega: minimoBodega == null && nullToAbsent
          ? const Value.absent()
          : Value(minimoBodega),
    );
  }

  factory TiposPiezaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TiposPiezaData(
      id: serializer.fromJson<String>(json['id']),
      codigo: serializer.fromJson<String>(json['codigo']),
      nombre: serializer.fromJson<String>(json['nombre']),
      sistema: serializer.fromJson<String>(json['sistema']),
      tipoPosicion: serializer.fromJson<String?>(json['tipo_posicion']),
      vidaUtilKm: serializer.fromJson<int?>(json['vida_util_km']),
      vidaUtilDias: serializer.fromJson<int?>(json['vida_util_dias']),
      activo: serializer.fromJson<bool>(json['activo']),
      minimoBodega: serializer.fromJson<int?>(json['minimo_bodega']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'codigo': serializer.toJson<String>(codigo),
      'nombre': serializer.toJson<String>(nombre),
      'sistema': serializer.toJson<String>(sistema),
      'tipo_posicion': serializer.toJson<String?>(tipoPosicion),
      'vida_util_km': serializer.toJson<int?>(vidaUtilKm),
      'vida_util_dias': serializer.toJson<int?>(vidaUtilDias),
      'activo': serializer.toJson<bool>(activo),
      'minimo_bodega': serializer.toJson<int?>(minimoBodega),
    };
  }

  TiposPiezaData copyWith({
    String? id,
    String? codigo,
    String? nombre,
    String? sistema,
    Value<String?> tipoPosicion = const Value.absent(),
    Value<int?> vidaUtilKm = const Value.absent(),
    Value<int?> vidaUtilDias = const Value.absent(),
    bool? activo,
    Value<int?> minimoBodega = const Value.absent(),
  }) => TiposPiezaData(
    id: id ?? this.id,
    codigo: codigo ?? this.codigo,
    nombre: nombre ?? this.nombre,
    sistema: sistema ?? this.sistema,
    tipoPosicion: tipoPosicion.present ? tipoPosicion.value : this.tipoPosicion,
    vidaUtilKm: vidaUtilKm.present ? vidaUtilKm.value : this.vidaUtilKm,
    vidaUtilDias: vidaUtilDias.present ? vidaUtilDias.value : this.vidaUtilDias,
    activo: activo ?? this.activo,
    minimoBodega: minimoBodega.present ? minimoBodega.value : this.minimoBodega,
  );
  TiposPiezaData copyWithCompanion(TiposPiezaCompanion data) {
    return TiposPiezaData(
      id: data.id.present ? data.id.value : this.id,
      codigo: data.codigo.present ? data.codigo.value : this.codigo,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      sistema: data.sistema.present ? data.sistema.value : this.sistema,
      tipoPosicion: data.tipoPosicion.present
          ? data.tipoPosicion.value
          : this.tipoPosicion,
      vidaUtilKm: data.vidaUtilKm.present
          ? data.vidaUtilKm.value
          : this.vidaUtilKm,
      vidaUtilDias: data.vidaUtilDias.present
          ? data.vidaUtilDias.value
          : this.vidaUtilDias,
      activo: data.activo.present ? data.activo.value : this.activo,
      minimoBodega: data.minimoBodega.present
          ? data.minimoBodega.value
          : this.minimoBodega,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TiposPiezaData(')
          ..write('id: $id, ')
          ..write('codigo: $codigo, ')
          ..write('nombre: $nombre, ')
          ..write('sistema: $sistema, ')
          ..write('tipoPosicion: $tipoPosicion, ')
          ..write('vidaUtilKm: $vidaUtilKm, ')
          ..write('vidaUtilDias: $vidaUtilDias, ')
          ..write('activo: $activo, ')
          ..write('minimoBodega: $minimoBodega')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    codigo,
    nombre,
    sistema,
    tipoPosicion,
    vidaUtilKm,
    vidaUtilDias,
    activo,
    minimoBodega,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TiposPiezaData &&
          other.id == this.id &&
          other.codigo == this.codigo &&
          other.nombre == this.nombre &&
          other.sistema == this.sistema &&
          other.tipoPosicion == this.tipoPosicion &&
          other.vidaUtilKm == this.vidaUtilKm &&
          other.vidaUtilDias == this.vidaUtilDias &&
          other.activo == this.activo &&
          other.minimoBodega == this.minimoBodega);
}

class TiposPiezaCompanion extends UpdateCompanion<TiposPiezaData> {
  final Value<String> id;
  final Value<String> codigo;
  final Value<String> nombre;
  final Value<String> sistema;
  final Value<String?> tipoPosicion;
  final Value<int?> vidaUtilKm;
  final Value<int?> vidaUtilDias;
  final Value<bool> activo;
  final Value<int?> minimoBodega;
  final Value<int> rowid;
  const TiposPiezaCompanion({
    this.id = const Value.absent(),
    this.codigo = const Value.absent(),
    this.nombre = const Value.absent(),
    this.sistema = const Value.absent(),
    this.tipoPosicion = const Value.absent(),
    this.vidaUtilKm = const Value.absent(),
    this.vidaUtilDias = const Value.absent(),
    this.activo = const Value.absent(),
    this.minimoBodega = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TiposPiezaCompanion.insert({
    required String id,
    required String codigo,
    required String nombre,
    required String sistema,
    this.tipoPosicion = const Value.absent(),
    this.vidaUtilKm = const Value.absent(),
    this.vidaUtilDias = const Value.absent(),
    this.activo = const Value.absent(),
    this.minimoBodega = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       codigo = Value(codigo),
       nombre = Value(nombre),
       sistema = Value(sistema);
  static Insertable<TiposPiezaData> custom({
    Expression<String>? id,
    Expression<String>? codigo,
    Expression<String>? nombre,
    Expression<String>? sistema,
    Expression<String>? tipoPosicion,
    Expression<int>? vidaUtilKm,
    Expression<int>? vidaUtilDias,
    Expression<bool>? activo,
    Expression<int>? minimoBodega,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (codigo != null) 'codigo': codigo,
      if (nombre != null) 'nombre': nombre,
      if (sistema != null) 'sistema': sistema,
      if (tipoPosicion != null) 'tipo_posicion': tipoPosicion,
      if (vidaUtilKm != null) 'vida_util_km': vidaUtilKm,
      if (vidaUtilDias != null) 'vida_util_dias': vidaUtilDias,
      if (activo != null) 'activo': activo,
      if (minimoBodega != null) 'minimo_bodega': minimoBodega,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TiposPiezaCompanion copyWith({
    Value<String>? id,
    Value<String>? codigo,
    Value<String>? nombre,
    Value<String>? sistema,
    Value<String?>? tipoPosicion,
    Value<int?>? vidaUtilKm,
    Value<int?>? vidaUtilDias,
    Value<bool>? activo,
    Value<int?>? minimoBodega,
    Value<int>? rowid,
  }) {
    return TiposPiezaCompanion(
      id: id ?? this.id,
      codigo: codigo ?? this.codigo,
      nombre: nombre ?? this.nombre,
      sistema: sistema ?? this.sistema,
      tipoPosicion: tipoPosicion ?? this.tipoPosicion,
      vidaUtilKm: vidaUtilKm ?? this.vidaUtilKm,
      vidaUtilDias: vidaUtilDias ?? this.vidaUtilDias,
      activo: activo ?? this.activo,
      minimoBodega: minimoBodega ?? this.minimoBodega,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (codigo.present) {
      map['codigo'] = Variable<String>(codigo.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (sistema.present) {
      map['sistema'] = Variable<String>(sistema.value);
    }
    if (tipoPosicion.present) {
      map['tipo_posicion'] = Variable<String>(tipoPosicion.value);
    }
    if (vidaUtilKm.present) {
      map['vida_util_km'] = Variable<int>(vidaUtilKm.value);
    }
    if (vidaUtilDias.present) {
      map['vida_util_dias'] = Variable<int>(vidaUtilDias.value);
    }
    if (activo.present) {
      map['activo'] = Variable<bool>(activo.value);
    }
    if (minimoBodega.present) {
      map['minimo_bodega'] = Variable<int>(minimoBodega.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TiposPiezaCompanion(')
          ..write('id: $id, ')
          ..write('codigo: $codigo, ')
          ..write('nombre: $nombre, ')
          ..write('sistema: $sistema, ')
          ..write('tipoPosicion: $tipoPosicion, ')
          ..write('vidaUtilKm: $vidaUtilKm, ')
          ..write('vidaUtilDias: $vidaUtilDias, ')
          ..write('activo: $activo, ')
          ..write('minimoBodega: $minimoBodega, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class PlantillasTarea extends Table
    with TableInfo<PlantillasTarea, PlantillasTareaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PlantillasTarea(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _codigoMeta = const VerificationMeta('codigo');
  late final GeneratedColumn<String> codigo = GeneratedColumn<String>(
    'codigo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sistemaMeta = const VerificationMeta(
    'sistema',
  );
  late final GeneratedColumn<String> sistema = GeneratedColumn<String>(
    'sistema',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tipoPosicionMeta = const VerificationMeta(
    'tipoPosicion',
  );
  late final GeneratedColumn<String> tipoPosicion = GeneratedColumn<String>(
    'tipo_posicion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _intervaloKmMeta = const VerificationMeta(
    'intervaloKm',
  );
  late final GeneratedColumn<int> intervaloKm = GeneratedColumn<int>(
    'intervalo_km',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _intervaloDiasMeta = const VerificationMeta(
    'intervaloDias',
  );
  late final GeneratedColumn<int> intervaloDias = GeneratedColumn<int>(
    'intervalo_dias',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _intervaloHorasMeta = const VerificationMeta(
    'intervaloHoras',
  );
  late final GeneratedColumn<int> intervaloHoras = GeneratedColumn<int>(
    'intervalo_horas',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _avisoPctMeta = const VerificationMeta(
    'avisoPct',
  );
  late final GeneratedColumn<int> avisoPct = GeneratedColumn<int>(
    'aviso_pct',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 10',
    defaultValue: const CustomExpression('10'),
  );
  static const VerificationMeta _disparadorMeta = const VerificationMeta(
    'disparador',
  );
  late final GeneratedColumn<String> disparador = GeneratedColumn<String>(
    'disparador',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _kmTrasDisparoMeta = const VerificationMeta(
    'kmTrasDisparo',
  );
  late final GeneratedColumn<int> kmTrasDisparo = GeneratedColumn<int>(
    'km_tras_disparo',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _datosRequeridosMeta = const VerificationMeta(
    'datosRequeridos',
  );
  late final GeneratedColumn<String> datosRequeridos = GeneratedColumn<String>(
    'datos_requeridos',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _activoMeta = const VerificationMeta('activo');
  late final GeneratedColumn<bool> activo = GeneratedColumn<bool>(
    'activo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _aplicaAMeta = const VerificationMeta(
    'aplicaA',
  );
  late final GeneratedColumn<String> aplicaA = GeneratedColumn<String>(
    'aplica_a',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    codigo,
    nombre,
    sistema,
    tipoPosicion,
    intervaloKm,
    intervaloDias,
    intervaloHoras,
    avisoPct,
    disparador,
    kmTrasDisparo,
    datosRequeridos,
    activo,
    aplicaA,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plantillas_tarea';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlantillasTareaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('codigo')) {
      context.handle(
        _codigoMeta,
        codigo.isAcceptableOrUnknown(data['codigo']!, _codigoMeta),
      );
    } else if (isInserting) {
      context.missing(_codigoMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('sistema')) {
      context.handle(
        _sistemaMeta,
        sistema.isAcceptableOrUnknown(data['sistema']!, _sistemaMeta),
      );
    } else if (isInserting) {
      context.missing(_sistemaMeta);
    }
    if (data.containsKey('tipo_posicion')) {
      context.handle(
        _tipoPosicionMeta,
        tipoPosicion.isAcceptableOrUnknown(
          data['tipo_posicion']!,
          _tipoPosicionMeta,
        ),
      );
    }
    if (data.containsKey('intervalo_km')) {
      context.handle(
        _intervaloKmMeta,
        intervaloKm.isAcceptableOrUnknown(
          data['intervalo_km']!,
          _intervaloKmMeta,
        ),
      );
    }
    if (data.containsKey('intervalo_dias')) {
      context.handle(
        _intervaloDiasMeta,
        intervaloDias.isAcceptableOrUnknown(
          data['intervalo_dias']!,
          _intervaloDiasMeta,
        ),
      );
    }
    if (data.containsKey('intervalo_horas')) {
      context.handle(
        _intervaloHorasMeta,
        intervaloHoras.isAcceptableOrUnknown(
          data['intervalo_horas']!,
          _intervaloHorasMeta,
        ),
      );
    }
    if (data.containsKey('aviso_pct')) {
      context.handle(
        _avisoPctMeta,
        avisoPct.isAcceptableOrUnknown(data['aviso_pct']!, _avisoPctMeta),
      );
    }
    if (data.containsKey('disparador')) {
      context.handle(
        _disparadorMeta,
        disparador.isAcceptableOrUnknown(data['disparador']!, _disparadorMeta),
      );
    }
    if (data.containsKey('km_tras_disparo')) {
      context.handle(
        _kmTrasDisparoMeta,
        kmTrasDisparo.isAcceptableOrUnknown(
          data['km_tras_disparo']!,
          _kmTrasDisparoMeta,
        ),
      );
    }
    if (data.containsKey('datos_requeridos')) {
      context.handle(
        _datosRequeridosMeta,
        datosRequeridos.isAcceptableOrUnknown(
          data['datos_requeridos']!,
          _datosRequeridosMeta,
        ),
      );
    }
    if (data.containsKey('activo')) {
      context.handle(
        _activoMeta,
        activo.isAcceptableOrUnknown(data['activo']!, _activoMeta),
      );
    }
    if (data.containsKey('aplica_a')) {
      context.handle(
        _aplicaAMeta,
        aplicaA.isAcceptableOrUnknown(data['aplica_a']!, _aplicaAMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlantillasTareaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlantillasTareaData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      codigo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codigo'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      sistema: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sistema'],
      )!,
      tipoPosicion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo_posicion'],
      ),
      intervaloKm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}intervalo_km'],
      ),
      intervaloDias: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}intervalo_dias'],
      ),
      intervaloHoras: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}intervalo_horas'],
      ),
      avisoPct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}aviso_pct'],
      )!,
      disparador: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}disparador'],
      ),
      kmTrasDisparo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}km_tras_disparo'],
      ),
      datosRequeridos: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}datos_requeridos'],
      )!,
      activo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}activo'],
      )!,
      aplicaA: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aplica_a'],
      ),
    );
  }

  @override
  PlantillasTarea createAlias(String alias) {
    return PlantillasTarea(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class PlantillasTareaData extends DataClass
    implements Insertable<PlantillasTareaData> {
  final String id;
  final String codigo;
  final String nombre;
  final String sistema;
  final String? tipoPosicion;
  final int? intervaloKm;
  final int? intervaloDias;
  final int? intervaloHoras;
  final int avisoPct;
  final String? disparador;
  final int? kmTrasDisparo;
  final String datosRequeridos;
  final bool activo;
  final String? aplicaA;
  const PlantillasTareaData({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.sistema,
    this.tipoPosicion,
    this.intervaloKm,
    this.intervaloDias,
    this.intervaloHoras,
    required this.avisoPct,
    this.disparador,
    this.kmTrasDisparo,
    required this.datosRequeridos,
    required this.activo,
    this.aplicaA,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['codigo'] = Variable<String>(codigo);
    map['nombre'] = Variable<String>(nombre);
    map['sistema'] = Variable<String>(sistema);
    if (!nullToAbsent || tipoPosicion != null) {
      map['tipo_posicion'] = Variable<String>(tipoPosicion);
    }
    if (!nullToAbsent || intervaloKm != null) {
      map['intervalo_km'] = Variable<int>(intervaloKm);
    }
    if (!nullToAbsent || intervaloDias != null) {
      map['intervalo_dias'] = Variable<int>(intervaloDias);
    }
    if (!nullToAbsent || intervaloHoras != null) {
      map['intervalo_horas'] = Variable<int>(intervaloHoras);
    }
    map['aviso_pct'] = Variable<int>(avisoPct);
    if (!nullToAbsent || disparador != null) {
      map['disparador'] = Variable<String>(disparador);
    }
    if (!nullToAbsent || kmTrasDisparo != null) {
      map['km_tras_disparo'] = Variable<int>(kmTrasDisparo);
    }
    map['datos_requeridos'] = Variable<String>(datosRequeridos);
    map['activo'] = Variable<bool>(activo);
    if (!nullToAbsent || aplicaA != null) {
      map['aplica_a'] = Variable<String>(aplicaA);
    }
    return map;
  }

  PlantillasTareaCompanion toCompanion(bool nullToAbsent) {
    return PlantillasTareaCompanion(
      id: Value(id),
      codigo: Value(codigo),
      nombre: Value(nombre),
      sistema: Value(sistema),
      tipoPosicion: tipoPosicion == null && nullToAbsent
          ? const Value.absent()
          : Value(tipoPosicion),
      intervaloKm: intervaloKm == null && nullToAbsent
          ? const Value.absent()
          : Value(intervaloKm),
      intervaloDias: intervaloDias == null && nullToAbsent
          ? const Value.absent()
          : Value(intervaloDias),
      intervaloHoras: intervaloHoras == null && nullToAbsent
          ? const Value.absent()
          : Value(intervaloHoras),
      avisoPct: Value(avisoPct),
      disparador: disparador == null && nullToAbsent
          ? const Value.absent()
          : Value(disparador),
      kmTrasDisparo: kmTrasDisparo == null && nullToAbsent
          ? const Value.absent()
          : Value(kmTrasDisparo),
      datosRequeridos: Value(datosRequeridos),
      activo: Value(activo),
      aplicaA: aplicaA == null && nullToAbsent
          ? const Value.absent()
          : Value(aplicaA),
    );
  }

  factory PlantillasTareaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlantillasTareaData(
      id: serializer.fromJson<String>(json['id']),
      codigo: serializer.fromJson<String>(json['codigo']),
      nombre: serializer.fromJson<String>(json['nombre']),
      sistema: serializer.fromJson<String>(json['sistema']),
      tipoPosicion: serializer.fromJson<String?>(json['tipo_posicion']),
      intervaloKm: serializer.fromJson<int?>(json['intervalo_km']),
      intervaloDias: serializer.fromJson<int?>(json['intervalo_dias']),
      intervaloHoras: serializer.fromJson<int?>(json['intervalo_horas']),
      avisoPct: serializer.fromJson<int>(json['aviso_pct']),
      disparador: serializer.fromJson<String?>(json['disparador']),
      kmTrasDisparo: serializer.fromJson<int?>(json['km_tras_disparo']),
      datosRequeridos: serializer.fromJson<String>(json['datos_requeridos']),
      activo: serializer.fromJson<bool>(json['activo']),
      aplicaA: serializer.fromJson<String?>(json['aplica_a']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'codigo': serializer.toJson<String>(codigo),
      'nombre': serializer.toJson<String>(nombre),
      'sistema': serializer.toJson<String>(sistema),
      'tipo_posicion': serializer.toJson<String?>(tipoPosicion),
      'intervalo_km': serializer.toJson<int?>(intervaloKm),
      'intervalo_dias': serializer.toJson<int?>(intervaloDias),
      'intervalo_horas': serializer.toJson<int?>(intervaloHoras),
      'aviso_pct': serializer.toJson<int>(avisoPct),
      'disparador': serializer.toJson<String?>(disparador),
      'km_tras_disparo': serializer.toJson<int?>(kmTrasDisparo),
      'datos_requeridos': serializer.toJson<String>(datosRequeridos),
      'activo': serializer.toJson<bool>(activo),
      'aplica_a': serializer.toJson<String?>(aplicaA),
    };
  }

  PlantillasTareaData copyWith({
    String? id,
    String? codigo,
    String? nombre,
    String? sistema,
    Value<String?> tipoPosicion = const Value.absent(),
    Value<int?> intervaloKm = const Value.absent(),
    Value<int?> intervaloDias = const Value.absent(),
    Value<int?> intervaloHoras = const Value.absent(),
    int? avisoPct,
    Value<String?> disparador = const Value.absent(),
    Value<int?> kmTrasDisparo = const Value.absent(),
    String? datosRequeridos,
    bool? activo,
    Value<String?> aplicaA = const Value.absent(),
  }) => PlantillasTareaData(
    id: id ?? this.id,
    codigo: codigo ?? this.codigo,
    nombre: nombre ?? this.nombre,
    sistema: sistema ?? this.sistema,
    tipoPosicion: tipoPosicion.present ? tipoPosicion.value : this.tipoPosicion,
    intervaloKm: intervaloKm.present ? intervaloKm.value : this.intervaloKm,
    intervaloDias: intervaloDias.present
        ? intervaloDias.value
        : this.intervaloDias,
    intervaloHoras: intervaloHoras.present
        ? intervaloHoras.value
        : this.intervaloHoras,
    avisoPct: avisoPct ?? this.avisoPct,
    disparador: disparador.present ? disparador.value : this.disparador,
    kmTrasDisparo: kmTrasDisparo.present
        ? kmTrasDisparo.value
        : this.kmTrasDisparo,
    datosRequeridos: datosRequeridos ?? this.datosRequeridos,
    activo: activo ?? this.activo,
    aplicaA: aplicaA.present ? aplicaA.value : this.aplicaA,
  );
  PlantillasTareaData copyWithCompanion(PlantillasTareaCompanion data) {
    return PlantillasTareaData(
      id: data.id.present ? data.id.value : this.id,
      codigo: data.codigo.present ? data.codigo.value : this.codigo,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      sistema: data.sistema.present ? data.sistema.value : this.sistema,
      tipoPosicion: data.tipoPosicion.present
          ? data.tipoPosicion.value
          : this.tipoPosicion,
      intervaloKm: data.intervaloKm.present
          ? data.intervaloKm.value
          : this.intervaloKm,
      intervaloDias: data.intervaloDias.present
          ? data.intervaloDias.value
          : this.intervaloDias,
      intervaloHoras: data.intervaloHoras.present
          ? data.intervaloHoras.value
          : this.intervaloHoras,
      avisoPct: data.avisoPct.present ? data.avisoPct.value : this.avisoPct,
      disparador: data.disparador.present
          ? data.disparador.value
          : this.disparador,
      kmTrasDisparo: data.kmTrasDisparo.present
          ? data.kmTrasDisparo.value
          : this.kmTrasDisparo,
      datosRequeridos: data.datosRequeridos.present
          ? data.datosRequeridos.value
          : this.datosRequeridos,
      activo: data.activo.present ? data.activo.value : this.activo,
      aplicaA: data.aplicaA.present ? data.aplicaA.value : this.aplicaA,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlantillasTareaData(')
          ..write('id: $id, ')
          ..write('codigo: $codigo, ')
          ..write('nombre: $nombre, ')
          ..write('sistema: $sistema, ')
          ..write('tipoPosicion: $tipoPosicion, ')
          ..write('intervaloKm: $intervaloKm, ')
          ..write('intervaloDias: $intervaloDias, ')
          ..write('intervaloHoras: $intervaloHoras, ')
          ..write('avisoPct: $avisoPct, ')
          ..write('disparador: $disparador, ')
          ..write('kmTrasDisparo: $kmTrasDisparo, ')
          ..write('datosRequeridos: $datosRequeridos, ')
          ..write('activo: $activo, ')
          ..write('aplicaA: $aplicaA')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    codigo,
    nombre,
    sistema,
    tipoPosicion,
    intervaloKm,
    intervaloDias,
    intervaloHoras,
    avisoPct,
    disparador,
    kmTrasDisparo,
    datosRequeridos,
    activo,
    aplicaA,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlantillasTareaData &&
          other.id == this.id &&
          other.codigo == this.codigo &&
          other.nombre == this.nombre &&
          other.sistema == this.sistema &&
          other.tipoPosicion == this.tipoPosicion &&
          other.intervaloKm == this.intervaloKm &&
          other.intervaloDias == this.intervaloDias &&
          other.intervaloHoras == this.intervaloHoras &&
          other.avisoPct == this.avisoPct &&
          other.disparador == this.disparador &&
          other.kmTrasDisparo == this.kmTrasDisparo &&
          other.datosRequeridos == this.datosRequeridos &&
          other.activo == this.activo &&
          other.aplicaA == this.aplicaA);
}

class PlantillasTareaCompanion extends UpdateCompanion<PlantillasTareaData> {
  final Value<String> id;
  final Value<String> codigo;
  final Value<String> nombre;
  final Value<String> sistema;
  final Value<String?> tipoPosicion;
  final Value<int?> intervaloKm;
  final Value<int?> intervaloDias;
  final Value<int?> intervaloHoras;
  final Value<int> avisoPct;
  final Value<String?> disparador;
  final Value<int?> kmTrasDisparo;
  final Value<String> datosRequeridos;
  final Value<bool> activo;
  final Value<String?> aplicaA;
  final Value<int> rowid;
  const PlantillasTareaCompanion({
    this.id = const Value.absent(),
    this.codigo = const Value.absent(),
    this.nombre = const Value.absent(),
    this.sistema = const Value.absent(),
    this.tipoPosicion = const Value.absent(),
    this.intervaloKm = const Value.absent(),
    this.intervaloDias = const Value.absent(),
    this.intervaloHoras = const Value.absent(),
    this.avisoPct = const Value.absent(),
    this.disparador = const Value.absent(),
    this.kmTrasDisparo = const Value.absent(),
    this.datosRequeridos = const Value.absent(),
    this.activo = const Value.absent(),
    this.aplicaA = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlantillasTareaCompanion.insert({
    required String id,
    required String codigo,
    required String nombre,
    required String sistema,
    this.tipoPosicion = const Value.absent(),
    this.intervaloKm = const Value.absent(),
    this.intervaloDias = const Value.absent(),
    this.intervaloHoras = const Value.absent(),
    this.avisoPct = const Value.absent(),
    this.disparador = const Value.absent(),
    this.kmTrasDisparo = const Value.absent(),
    this.datosRequeridos = const Value.absent(),
    this.activo = const Value.absent(),
    this.aplicaA = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       codigo = Value(codigo),
       nombre = Value(nombre),
       sistema = Value(sistema);
  static Insertable<PlantillasTareaData> custom({
    Expression<String>? id,
    Expression<String>? codigo,
    Expression<String>? nombre,
    Expression<String>? sistema,
    Expression<String>? tipoPosicion,
    Expression<int>? intervaloKm,
    Expression<int>? intervaloDias,
    Expression<int>? intervaloHoras,
    Expression<int>? avisoPct,
    Expression<String>? disparador,
    Expression<int>? kmTrasDisparo,
    Expression<String>? datosRequeridos,
    Expression<bool>? activo,
    Expression<String>? aplicaA,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (codigo != null) 'codigo': codigo,
      if (nombre != null) 'nombre': nombre,
      if (sistema != null) 'sistema': sistema,
      if (tipoPosicion != null) 'tipo_posicion': tipoPosicion,
      if (intervaloKm != null) 'intervalo_km': intervaloKm,
      if (intervaloDias != null) 'intervalo_dias': intervaloDias,
      if (intervaloHoras != null) 'intervalo_horas': intervaloHoras,
      if (avisoPct != null) 'aviso_pct': avisoPct,
      if (disparador != null) 'disparador': disparador,
      if (kmTrasDisparo != null) 'km_tras_disparo': kmTrasDisparo,
      if (datosRequeridos != null) 'datos_requeridos': datosRequeridos,
      if (activo != null) 'activo': activo,
      if (aplicaA != null) 'aplica_a': aplicaA,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlantillasTareaCompanion copyWith({
    Value<String>? id,
    Value<String>? codigo,
    Value<String>? nombre,
    Value<String>? sistema,
    Value<String?>? tipoPosicion,
    Value<int?>? intervaloKm,
    Value<int?>? intervaloDias,
    Value<int?>? intervaloHoras,
    Value<int>? avisoPct,
    Value<String?>? disparador,
    Value<int?>? kmTrasDisparo,
    Value<String>? datosRequeridos,
    Value<bool>? activo,
    Value<String?>? aplicaA,
    Value<int>? rowid,
  }) {
    return PlantillasTareaCompanion(
      id: id ?? this.id,
      codigo: codigo ?? this.codigo,
      nombre: nombre ?? this.nombre,
      sistema: sistema ?? this.sistema,
      tipoPosicion: tipoPosicion ?? this.tipoPosicion,
      intervaloKm: intervaloKm ?? this.intervaloKm,
      intervaloDias: intervaloDias ?? this.intervaloDias,
      intervaloHoras: intervaloHoras ?? this.intervaloHoras,
      avisoPct: avisoPct ?? this.avisoPct,
      disparador: disparador ?? this.disparador,
      kmTrasDisparo: kmTrasDisparo ?? this.kmTrasDisparo,
      datosRequeridos: datosRequeridos ?? this.datosRequeridos,
      activo: activo ?? this.activo,
      aplicaA: aplicaA ?? this.aplicaA,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (codigo.present) {
      map['codigo'] = Variable<String>(codigo.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (sistema.present) {
      map['sistema'] = Variable<String>(sistema.value);
    }
    if (tipoPosicion.present) {
      map['tipo_posicion'] = Variable<String>(tipoPosicion.value);
    }
    if (intervaloKm.present) {
      map['intervalo_km'] = Variable<int>(intervaloKm.value);
    }
    if (intervaloDias.present) {
      map['intervalo_dias'] = Variable<int>(intervaloDias.value);
    }
    if (intervaloHoras.present) {
      map['intervalo_horas'] = Variable<int>(intervaloHoras.value);
    }
    if (avisoPct.present) {
      map['aviso_pct'] = Variable<int>(avisoPct.value);
    }
    if (disparador.present) {
      map['disparador'] = Variable<String>(disparador.value);
    }
    if (kmTrasDisparo.present) {
      map['km_tras_disparo'] = Variable<int>(kmTrasDisparo.value);
    }
    if (datosRequeridos.present) {
      map['datos_requeridos'] = Variable<String>(datosRequeridos.value);
    }
    if (activo.present) {
      map['activo'] = Variable<bool>(activo.value);
    }
    if (aplicaA.present) {
      map['aplica_a'] = Variable<String>(aplicaA.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlantillasTareaCompanion(')
          ..write('id: $id, ')
          ..write('codigo: $codigo, ')
          ..write('nombre: $nombre, ')
          ..write('sistema: $sistema, ')
          ..write('tipoPosicion: $tipoPosicion, ')
          ..write('intervaloKm: $intervaloKm, ')
          ..write('intervaloDias: $intervaloDias, ')
          ..write('intervaloHoras: $intervaloHoras, ')
          ..write('avisoPct: $avisoPct, ')
          ..write('disparador: $disparador, ')
          ..write('kmTrasDisparo: $kmTrasDisparo, ')
          ..write('datosRequeridos: $datosRequeridos, ')
          ..write('activo: $activo, ')
          ..write('aplicaA: $aplicaA, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Proveedores extends Table with TableInfo<Proveedores, Proveedore> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Proveedores(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nitMeta = const VerificationMeta('nit');
  late final GeneratedColumn<String> nit = GeneratedColumn<String>(
    'nit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _tipoDocumentoMeta = const VerificationMeta(
    'tipoDocumento',
  );
  late final GeneratedColumn<String> tipoDocumento = GeneratedColumn<String>(
    'tipo_documento',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _dvMeta = const VerificationMeta('dv');
  late final GeneratedColumn<int> dv = GeneratedColumn<int>(
    'dv',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _direccionMeta = const VerificationMeta(
    'direccion',
  );
  late final GeneratedColumn<String> direccion = GeneratedColumn<String>(
    'direccion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _municipioMeta = const VerificationMeta(
    'municipio',
  );
  late final GeneratedColumn<String> municipio = GeneratedColumn<String>(
    'municipio',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _paisMeta = const VerificationMeta('pais');
  late final GeneratedColumn<String> pais = GeneratedColumn<String>(
    'pais',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nombre,
    nit,
    tipoDocumento,
    dv,
    direccion,
    municipio,
    pais,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'proveedores';
  @override
  VerificationContext validateIntegrity(
    Insertable<Proveedore> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('nit')) {
      context.handle(
        _nitMeta,
        nit.isAcceptableOrUnknown(data['nit']!, _nitMeta),
      );
    }
    if (data.containsKey('tipo_documento')) {
      context.handle(
        _tipoDocumentoMeta,
        tipoDocumento.isAcceptableOrUnknown(
          data['tipo_documento']!,
          _tipoDocumentoMeta,
        ),
      );
    }
    if (data.containsKey('dv')) {
      context.handle(_dvMeta, dv.isAcceptableOrUnknown(data['dv']!, _dvMeta));
    }
    if (data.containsKey('direccion')) {
      context.handle(
        _direccionMeta,
        direccion.isAcceptableOrUnknown(data['direccion']!, _direccionMeta),
      );
    }
    if (data.containsKey('municipio')) {
      context.handle(
        _municipioMeta,
        municipio.isAcceptableOrUnknown(data['municipio']!, _municipioMeta),
      );
    }
    if (data.containsKey('pais')) {
      context.handle(
        _paisMeta,
        pais.isAcceptableOrUnknown(data['pais']!, _paisMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Proveedore map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Proveedore(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      nit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nit'],
      ),
      tipoDocumento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo_documento'],
      ),
      dv: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dv'],
      ),
      direccion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direccion'],
      ),
      municipio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}municipio'],
      ),
      pais: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pais'],
      ),
    );
  }

  @override
  Proveedores createAlias(String alias) {
    return Proveedores(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Proveedore extends DataClass implements Insertable<Proveedore> {
  final String id;
  final String nombre;
  final String? nit;
  final String? tipoDocumento;
  final int? dv;
  final String? direccion;
  final String? municipio;
  final String? pais;
  const Proveedore({
    required this.id,
    required this.nombre,
    this.nit,
    this.tipoDocumento,
    this.dv,
    this.direccion,
    this.municipio,
    this.pais,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nombre'] = Variable<String>(nombre);
    if (!nullToAbsent || nit != null) {
      map['nit'] = Variable<String>(nit);
    }
    if (!nullToAbsent || tipoDocumento != null) {
      map['tipo_documento'] = Variable<String>(tipoDocumento);
    }
    if (!nullToAbsent || dv != null) {
      map['dv'] = Variable<int>(dv);
    }
    if (!nullToAbsent || direccion != null) {
      map['direccion'] = Variable<String>(direccion);
    }
    if (!nullToAbsent || municipio != null) {
      map['municipio'] = Variable<String>(municipio);
    }
    if (!nullToAbsent || pais != null) {
      map['pais'] = Variable<String>(pais);
    }
    return map;
  }

  ProveedoresCompanion toCompanion(bool nullToAbsent) {
    return ProveedoresCompanion(
      id: Value(id),
      nombre: Value(nombre),
      nit: nit == null && nullToAbsent ? const Value.absent() : Value(nit),
      tipoDocumento: tipoDocumento == null && nullToAbsent
          ? const Value.absent()
          : Value(tipoDocumento),
      dv: dv == null && nullToAbsent ? const Value.absent() : Value(dv),
      direccion: direccion == null && nullToAbsent
          ? const Value.absent()
          : Value(direccion),
      municipio: municipio == null && nullToAbsent
          ? const Value.absent()
          : Value(municipio),
      pais: pais == null && nullToAbsent ? const Value.absent() : Value(pais),
    );
  }

  factory Proveedore.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Proveedore(
      id: serializer.fromJson<String>(json['id']),
      nombre: serializer.fromJson<String>(json['nombre']),
      nit: serializer.fromJson<String?>(json['nit']),
      tipoDocumento: serializer.fromJson<String?>(json['tipo_documento']),
      dv: serializer.fromJson<int?>(json['dv']),
      direccion: serializer.fromJson<String?>(json['direccion']),
      municipio: serializer.fromJson<String?>(json['municipio']),
      pais: serializer.fromJson<String?>(json['pais']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nombre': serializer.toJson<String>(nombre),
      'nit': serializer.toJson<String?>(nit),
      'tipo_documento': serializer.toJson<String?>(tipoDocumento),
      'dv': serializer.toJson<int?>(dv),
      'direccion': serializer.toJson<String?>(direccion),
      'municipio': serializer.toJson<String?>(municipio),
      'pais': serializer.toJson<String?>(pais),
    };
  }

  Proveedore copyWith({
    String? id,
    String? nombre,
    Value<String?> nit = const Value.absent(),
    Value<String?> tipoDocumento = const Value.absent(),
    Value<int?> dv = const Value.absent(),
    Value<String?> direccion = const Value.absent(),
    Value<String?> municipio = const Value.absent(),
    Value<String?> pais = const Value.absent(),
  }) => Proveedore(
    id: id ?? this.id,
    nombre: nombre ?? this.nombre,
    nit: nit.present ? nit.value : this.nit,
    tipoDocumento: tipoDocumento.present
        ? tipoDocumento.value
        : this.tipoDocumento,
    dv: dv.present ? dv.value : this.dv,
    direccion: direccion.present ? direccion.value : this.direccion,
    municipio: municipio.present ? municipio.value : this.municipio,
    pais: pais.present ? pais.value : this.pais,
  );
  Proveedore copyWithCompanion(ProveedoresCompanion data) {
    return Proveedore(
      id: data.id.present ? data.id.value : this.id,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      nit: data.nit.present ? data.nit.value : this.nit,
      tipoDocumento: data.tipoDocumento.present
          ? data.tipoDocumento.value
          : this.tipoDocumento,
      dv: data.dv.present ? data.dv.value : this.dv,
      direccion: data.direccion.present ? data.direccion.value : this.direccion,
      municipio: data.municipio.present ? data.municipio.value : this.municipio,
      pais: data.pais.present ? data.pais.value : this.pais,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Proveedore(')
          ..write('id: $id, ')
          ..write('nombre: $nombre, ')
          ..write('nit: $nit, ')
          ..write('tipoDocumento: $tipoDocumento, ')
          ..write('dv: $dv, ')
          ..write('direccion: $direccion, ')
          ..write('municipio: $municipio, ')
          ..write('pais: $pais')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    nombre,
    nit,
    tipoDocumento,
    dv,
    direccion,
    municipio,
    pais,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Proveedore &&
          other.id == this.id &&
          other.nombre == this.nombre &&
          other.nit == this.nit &&
          other.tipoDocumento == this.tipoDocumento &&
          other.dv == this.dv &&
          other.direccion == this.direccion &&
          other.municipio == this.municipio &&
          other.pais == this.pais);
}

class ProveedoresCompanion extends UpdateCompanion<Proveedore> {
  final Value<String> id;
  final Value<String> nombre;
  final Value<String?> nit;
  final Value<String?> tipoDocumento;
  final Value<int?> dv;
  final Value<String?> direccion;
  final Value<String?> municipio;
  final Value<String?> pais;
  final Value<int> rowid;
  const ProveedoresCompanion({
    this.id = const Value.absent(),
    this.nombre = const Value.absent(),
    this.nit = const Value.absent(),
    this.tipoDocumento = const Value.absent(),
    this.dv = const Value.absent(),
    this.direccion = const Value.absent(),
    this.municipio = const Value.absent(),
    this.pais = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProveedoresCompanion.insert({
    required String id,
    required String nombre,
    this.nit = const Value.absent(),
    this.tipoDocumento = const Value.absent(),
    this.dv = const Value.absent(),
    this.direccion = const Value.absent(),
    this.municipio = const Value.absent(),
    this.pais = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nombre = Value(nombre);
  static Insertable<Proveedore> custom({
    Expression<String>? id,
    Expression<String>? nombre,
    Expression<String>? nit,
    Expression<String>? tipoDocumento,
    Expression<int>? dv,
    Expression<String>? direccion,
    Expression<String>? municipio,
    Expression<String>? pais,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nombre != null) 'nombre': nombre,
      if (nit != null) 'nit': nit,
      if (tipoDocumento != null) 'tipo_documento': tipoDocumento,
      if (dv != null) 'dv': dv,
      if (direccion != null) 'direccion': direccion,
      if (municipio != null) 'municipio': municipio,
      if (pais != null) 'pais': pais,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProveedoresCompanion copyWith({
    Value<String>? id,
    Value<String>? nombre,
    Value<String?>? nit,
    Value<String?>? tipoDocumento,
    Value<int?>? dv,
    Value<String?>? direccion,
    Value<String?>? municipio,
    Value<String?>? pais,
    Value<int>? rowid,
  }) {
    return ProveedoresCompanion(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      nit: nit ?? this.nit,
      tipoDocumento: tipoDocumento ?? this.tipoDocumento,
      dv: dv ?? this.dv,
      direccion: direccion ?? this.direccion,
      municipio: municipio ?? this.municipio,
      pais: pais ?? this.pais,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (nit.present) {
      map['nit'] = Variable<String>(nit.value);
    }
    if (tipoDocumento.present) {
      map['tipo_documento'] = Variable<String>(tipoDocumento.value);
    }
    if (dv.present) {
      map['dv'] = Variable<int>(dv.value);
    }
    if (direccion.present) {
      map['direccion'] = Variable<String>(direccion.value);
    }
    if (municipio.present) {
      map['municipio'] = Variable<String>(municipio.value);
    }
    if (pais.present) {
      map['pais'] = Variable<String>(pais.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProveedoresCompanion(')
          ..write('id: $id, ')
          ..write('nombre: $nombre, ')
          ..write('nit: $nit, ')
          ..write('tipoDocumento: $tipoDocumento, ')
          ..write('dv: $dv, ')
          ..write('direccion: $direccion, ')
          ..write('municipio: $municipio, ')
          ..write('pais: $pais, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class PreciosRepuesto extends Table
    with TableInfo<PreciosRepuesto, PreciosRepuestoData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PreciosRepuesto(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _tipoPiezaIdMeta = const VerificationMeta(
    'tipoPiezaId',
  );
  late final GeneratedColumn<String> tipoPiezaId = GeneratedColumn<String>(
    'tipo_pieza_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _marcaMeta = const VerificationMeta('marca');
  late final GeneratedColumn<String> marca = GeneratedColumn<String>(
    'marca',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _referenciaMeta = const VerificationMeta(
    'referencia',
  );
  late final GeneratedColumn<String> referencia = GeneratedColumn<String>(
    'referencia',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _proveedorIdMeta = const VerificationMeta(
    'proveedorId',
  );
  late final GeneratedColumn<String> proveedorId = GeneratedColumn<String>(
    'proveedor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _precioCopMeta = const VerificationMeta(
    'precioCop',
  );
  late final GeneratedColumn<double> precioCop = GeneratedColumn<double>(
    'precio_cop',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  late final GeneratedColumn<String> fecha = GeneratedColumn<String>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _activoMeta = const VerificationMeta('activo');
  late final GeneratedColumn<bool> activo = GeneratedColumn<bool>(
    'activo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tipoPiezaId,
    marca,
    referencia,
    proveedorId,
    precioCop,
    fecha,
    activo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'precios_repuesto';
  @override
  VerificationContext validateIntegrity(
    Insertable<PreciosRepuestoData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tipo_pieza_id')) {
      context.handle(
        _tipoPiezaIdMeta,
        tipoPiezaId.isAcceptableOrUnknown(
          data['tipo_pieza_id']!,
          _tipoPiezaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tipoPiezaIdMeta);
    }
    if (data.containsKey('marca')) {
      context.handle(
        _marcaMeta,
        marca.isAcceptableOrUnknown(data['marca']!, _marcaMeta),
      );
    } else if (isInserting) {
      context.missing(_marcaMeta);
    }
    if (data.containsKey('referencia')) {
      context.handle(
        _referenciaMeta,
        referencia.isAcceptableOrUnknown(data['referencia']!, _referenciaMeta),
      );
    } else if (isInserting) {
      context.missing(_referenciaMeta);
    }
    if (data.containsKey('proveedor_id')) {
      context.handle(
        _proveedorIdMeta,
        proveedorId.isAcceptableOrUnknown(
          data['proveedor_id']!,
          _proveedorIdMeta,
        ),
      );
    }
    if (data.containsKey('precio_cop')) {
      context.handle(
        _precioCopMeta,
        precioCop.isAcceptableOrUnknown(data['precio_cop']!, _precioCopMeta),
      );
    } else if (isInserting) {
      context.missing(_precioCopMeta);
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    if (data.containsKey('activo')) {
      context.handle(
        _activoMeta,
        activo.isAcceptableOrUnknown(data['activo']!, _activoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PreciosRepuestoData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PreciosRepuestoData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tipoPiezaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo_pieza_id'],
      )!,
      marca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}marca'],
      )!,
      referencia: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}referencia'],
      )!,
      proveedorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}proveedor_id'],
      ),
      precioCop: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}precio_cop'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fecha'],
      )!,
      activo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}activo'],
      )!,
    );
  }

  @override
  PreciosRepuesto createAlias(String alias) {
    return PreciosRepuesto(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class PreciosRepuestoData extends DataClass
    implements Insertable<PreciosRepuestoData> {
  final String id;
  final String tipoPiezaId;
  final String marca;
  final String referencia;
  final String? proveedorId;
  final double precioCop;
  final String fecha;
  final bool activo;
  const PreciosRepuestoData({
    required this.id,
    required this.tipoPiezaId,
    required this.marca,
    required this.referencia,
    this.proveedorId,
    required this.precioCop,
    required this.fecha,
    required this.activo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['tipo_pieza_id'] = Variable<String>(tipoPiezaId);
    map['marca'] = Variable<String>(marca);
    map['referencia'] = Variable<String>(referencia);
    if (!nullToAbsent || proveedorId != null) {
      map['proveedor_id'] = Variable<String>(proveedorId);
    }
    map['precio_cop'] = Variable<double>(precioCop);
    map['fecha'] = Variable<String>(fecha);
    map['activo'] = Variable<bool>(activo);
    return map;
  }

  PreciosRepuestoCompanion toCompanion(bool nullToAbsent) {
    return PreciosRepuestoCompanion(
      id: Value(id),
      tipoPiezaId: Value(tipoPiezaId),
      marca: Value(marca),
      referencia: Value(referencia),
      proveedorId: proveedorId == null && nullToAbsent
          ? const Value.absent()
          : Value(proveedorId),
      precioCop: Value(precioCop),
      fecha: Value(fecha),
      activo: Value(activo),
    );
  }

  factory PreciosRepuestoData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PreciosRepuestoData(
      id: serializer.fromJson<String>(json['id']),
      tipoPiezaId: serializer.fromJson<String>(json['tipo_pieza_id']),
      marca: serializer.fromJson<String>(json['marca']),
      referencia: serializer.fromJson<String>(json['referencia']),
      proveedorId: serializer.fromJson<String?>(json['proveedor_id']),
      precioCop: serializer.fromJson<double>(json['precio_cop']),
      fecha: serializer.fromJson<String>(json['fecha']),
      activo: serializer.fromJson<bool>(json['activo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tipo_pieza_id': serializer.toJson<String>(tipoPiezaId),
      'marca': serializer.toJson<String>(marca),
      'referencia': serializer.toJson<String>(referencia),
      'proveedor_id': serializer.toJson<String?>(proveedorId),
      'precio_cop': serializer.toJson<double>(precioCop),
      'fecha': serializer.toJson<String>(fecha),
      'activo': serializer.toJson<bool>(activo),
    };
  }

  PreciosRepuestoData copyWith({
    String? id,
    String? tipoPiezaId,
    String? marca,
    String? referencia,
    Value<String?> proveedorId = const Value.absent(),
    double? precioCop,
    String? fecha,
    bool? activo,
  }) => PreciosRepuestoData(
    id: id ?? this.id,
    tipoPiezaId: tipoPiezaId ?? this.tipoPiezaId,
    marca: marca ?? this.marca,
    referencia: referencia ?? this.referencia,
    proveedorId: proveedorId.present ? proveedorId.value : this.proveedorId,
    precioCop: precioCop ?? this.precioCop,
    fecha: fecha ?? this.fecha,
    activo: activo ?? this.activo,
  );
  PreciosRepuestoData copyWithCompanion(PreciosRepuestoCompanion data) {
    return PreciosRepuestoData(
      id: data.id.present ? data.id.value : this.id,
      tipoPiezaId: data.tipoPiezaId.present
          ? data.tipoPiezaId.value
          : this.tipoPiezaId,
      marca: data.marca.present ? data.marca.value : this.marca,
      referencia: data.referencia.present
          ? data.referencia.value
          : this.referencia,
      proveedorId: data.proveedorId.present
          ? data.proveedorId.value
          : this.proveedorId,
      precioCop: data.precioCop.present ? data.precioCop.value : this.precioCop,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
      activo: data.activo.present ? data.activo.value : this.activo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PreciosRepuestoData(')
          ..write('id: $id, ')
          ..write('tipoPiezaId: $tipoPiezaId, ')
          ..write('marca: $marca, ')
          ..write('referencia: $referencia, ')
          ..write('proveedorId: $proveedorId, ')
          ..write('precioCop: $precioCop, ')
          ..write('fecha: $fecha, ')
          ..write('activo: $activo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    tipoPiezaId,
    marca,
    referencia,
    proveedorId,
    precioCop,
    fecha,
    activo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PreciosRepuestoData &&
          other.id == this.id &&
          other.tipoPiezaId == this.tipoPiezaId &&
          other.marca == this.marca &&
          other.referencia == this.referencia &&
          other.proveedorId == this.proveedorId &&
          other.precioCop == this.precioCop &&
          other.fecha == this.fecha &&
          other.activo == this.activo);
}

class PreciosRepuestoCompanion extends UpdateCompanion<PreciosRepuestoData> {
  final Value<String> id;
  final Value<String> tipoPiezaId;
  final Value<String> marca;
  final Value<String> referencia;
  final Value<String?> proveedorId;
  final Value<double> precioCop;
  final Value<String> fecha;
  final Value<bool> activo;
  final Value<int> rowid;
  const PreciosRepuestoCompanion({
    this.id = const Value.absent(),
    this.tipoPiezaId = const Value.absent(),
    this.marca = const Value.absent(),
    this.referencia = const Value.absent(),
    this.proveedorId = const Value.absent(),
    this.precioCop = const Value.absent(),
    this.fecha = const Value.absent(),
    this.activo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PreciosRepuestoCompanion.insert({
    required String id,
    required String tipoPiezaId,
    required String marca,
    required String referencia,
    this.proveedorId = const Value.absent(),
    required double precioCop,
    required String fecha,
    this.activo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipoPiezaId = Value(tipoPiezaId),
       marca = Value(marca),
       referencia = Value(referencia),
       precioCop = Value(precioCop),
       fecha = Value(fecha);
  static Insertable<PreciosRepuestoData> custom({
    Expression<String>? id,
    Expression<String>? tipoPiezaId,
    Expression<String>? marca,
    Expression<String>? referencia,
    Expression<String>? proveedorId,
    Expression<double>? precioCop,
    Expression<String>? fecha,
    Expression<bool>? activo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tipoPiezaId != null) 'tipo_pieza_id': tipoPiezaId,
      if (marca != null) 'marca': marca,
      if (referencia != null) 'referencia': referencia,
      if (proveedorId != null) 'proveedor_id': proveedorId,
      if (precioCop != null) 'precio_cop': precioCop,
      if (fecha != null) 'fecha': fecha,
      if (activo != null) 'activo': activo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PreciosRepuestoCompanion copyWith({
    Value<String>? id,
    Value<String>? tipoPiezaId,
    Value<String>? marca,
    Value<String>? referencia,
    Value<String?>? proveedorId,
    Value<double>? precioCop,
    Value<String>? fecha,
    Value<bool>? activo,
    Value<int>? rowid,
  }) {
    return PreciosRepuestoCompanion(
      id: id ?? this.id,
      tipoPiezaId: tipoPiezaId ?? this.tipoPiezaId,
      marca: marca ?? this.marca,
      referencia: referencia ?? this.referencia,
      proveedorId: proveedorId ?? this.proveedorId,
      precioCop: precioCop ?? this.precioCop,
      fecha: fecha ?? this.fecha,
      activo: activo ?? this.activo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tipoPiezaId.present) {
      map['tipo_pieza_id'] = Variable<String>(tipoPiezaId.value);
    }
    if (marca.present) {
      map['marca'] = Variable<String>(marca.value);
    }
    if (referencia.present) {
      map['referencia'] = Variable<String>(referencia.value);
    }
    if (proveedorId.present) {
      map['proveedor_id'] = Variable<String>(proveedorId.value);
    }
    if (precioCop.present) {
      map['precio_cop'] = Variable<double>(precioCop.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<String>(fecha.value);
    }
    if (activo.present) {
      map['activo'] = Variable<bool>(activo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PreciosRepuestoCompanion(')
          ..write('id: $id, ')
          ..write('tipoPiezaId: $tipoPiezaId, ')
          ..write('marca: $marca, ')
          ..write('referencia: $referencia, ')
          ..write('proveedorId: $proveedorId, ')
          ..write('precioCop: $precioCop, ')
          ..write('fecha: $fecha, ')
          ..write('activo: $activo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Piezas extends Table with TableInfo<Piezas, Pieza> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Piezas(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _tipoPiezaIdMeta = const VerificationMeta(
    'tipoPiezaId',
  );
  late final GeneratedColumn<String> tipoPiezaId = GeneratedColumn<String>(
    'tipo_pieza_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _codigoMeta = const VerificationMeta('codigo');
  late final GeneratedColumn<String> codigo = GeneratedColumn<String>(
    'codigo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _marcaMeta = const VerificationMeta('marca');
  late final GeneratedColumn<String> marca = GeneratedColumn<String>(
    'marca',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _referenciaMeta = const VerificationMeta(
    'referencia',
  );
  late final GeneratedColumn<String> referencia = GeneratedColumn<String>(
    'referencia',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _proveedorIdMeta = const VerificationMeta(
    'proveedorId',
  );
  late final GeneratedColumn<String> proveedorId = GeneratedColumn<String>(
    'proveedor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _loteMeta = const VerificationMeta('lote');
  late final GeneratedColumn<String> lote = GeneratedColumn<String>(
    'lote',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _costoCopMeta = const VerificationMeta(
    'costoCop',
  );
  late final GeneratedColumn<double> costoCop = GeneratedColumn<double>(
    'costo_cop',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _fechaCompraMeta = const VerificationMeta(
    'fechaCompra',
  );
  late final GeneratedColumn<String> fechaCompra = GeneratedColumn<String>(
    'fecha_compra',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _facturaMeta = const VerificationMeta(
    'factura',
  );
  late final GeneratedColumn<String> factura = GeneratedColumn<String>(
    'factura',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'en_bodega\'',
    defaultValue: const CustomExpression('\'en_bodega\''),
  );
  static const VerificationMeta _facturaCompraIdMeta = const VerificationMeta(
    'facturaCompraId',
  );
  late final GeneratedColumn<String> facturaCompraId = GeneratedColumn<String>(
    'factura_compra_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tipoPiezaId,
    codigo,
    marca,
    referencia,
    proveedorId,
    lote,
    costoCop,
    fechaCompra,
    factura,
    estado,
    facturaCompraId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'piezas';
  @override
  VerificationContext validateIntegrity(
    Insertable<Pieza> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tipo_pieza_id')) {
      context.handle(
        _tipoPiezaIdMeta,
        tipoPiezaId.isAcceptableOrUnknown(
          data['tipo_pieza_id']!,
          _tipoPiezaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tipoPiezaIdMeta);
    }
    if (data.containsKey('codigo')) {
      context.handle(
        _codigoMeta,
        codigo.isAcceptableOrUnknown(data['codigo']!, _codigoMeta),
      );
    }
    if (data.containsKey('marca')) {
      context.handle(
        _marcaMeta,
        marca.isAcceptableOrUnknown(data['marca']!, _marcaMeta),
      );
    }
    if (data.containsKey('referencia')) {
      context.handle(
        _referenciaMeta,
        referencia.isAcceptableOrUnknown(data['referencia']!, _referenciaMeta),
      );
    }
    if (data.containsKey('proveedor_id')) {
      context.handle(
        _proveedorIdMeta,
        proveedorId.isAcceptableOrUnknown(
          data['proveedor_id']!,
          _proveedorIdMeta,
        ),
      );
    }
    if (data.containsKey('lote')) {
      context.handle(
        _loteMeta,
        lote.isAcceptableOrUnknown(data['lote']!, _loteMeta),
      );
    }
    if (data.containsKey('costo_cop')) {
      context.handle(
        _costoCopMeta,
        costoCop.isAcceptableOrUnknown(data['costo_cop']!, _costoCopMeta),
      );
    }
    if (data.containsKey('fecha_compra')) {
      context.handle(
        _fechaCompraMeta,
        fechaCompra.isAcceptableOrUnknown(
          data['fecha_compra']!,
          _fechaCompraMeta,
        ),
      );
    }
    if (data.containsKey('factura')) {
      context.handle(
        _facturaMeta,
        factura.isAcceptableOrUnknown(data['factura']!, _facturaMeta),
      );
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    }
    if (data.containsKey('factura_compra_id')) {
      context.handle(
        _facturaCompraIdMeta,
        facturaCompraId.isAcceptableOrUnknown(
          data['factura_compra_id']!,
          _facturaCompraIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Pieza map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Pieza(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tipoPiezaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo_pieza_id'],
      )!,
      codigo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codigo'],
      ),
      marca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}marca'],
      ),
      referencia: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}referencia'],
      ),
      proveedorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}proveedor_id'],
      ),
      lote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lote'],
      ),
      costoCop: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}costo_cop'],
      ),
      fechaCompra: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fecha_compra'],
      ),
      factura: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}factura'],
      ),
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
      facturaCompraId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}factura_compra_id'],
      ),
    );
  }

  @override
  Piezas createAlias(String alias) {
    return Piezas(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Pieza extends DataClass implements Insertable<Pieza> {
  final String id;
  final String tipoPiezaId;
  final String? codigo;
  final String? marca;
  final String? referencia;
  final String? proveedorId;
  final String? lote;
  final double? costoCop;
  final String? fechaCompra;
  final String? factura;
  final String estado;
  final String? facturaCompraId;
  const Pieza({
    required this.id,
    required this.tipoPiezaId,
    this.codigo,
    this.marca,
    this.referencia,
    this.proveedorId,
    this.lote,
    this.costoCop,
    this.fechaCompra,
    this.factura,
    required this.estado,
    this.facturaCompraId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['tipo_pieza_id'] = Variable<String>(tipoPiezaId);
    if (!nullToAbsent || codigo != null) {
      map['codigo'] = Variable<String>(codigo);
    }
    if (!nullToAbsent || marca != null) {
      map['marca'] = Variable<String>(marca);
    }
    if (!nullToAbsent || referencia != null) {
      map['referencia'] = Variable<String>(referencia);
    }
    if (!nullToAbsent || proveedorId != null) {
      map['proveedor_id'] = Variable<String>(proveedorId);
    }
    if (!nullToAbsent || lote != null) {
      map['lote'] = Variable<String>(lote);
    }
    if (!nullToAbsent || costoCop != null) {
      map['costo_cop'] = Variable<double>(costoCop);
    }
    if (!nullToAbsent || fechaCompra != null) {
      map['fecha_compra'] = Variable<String>(fechaCompra);
    }
    if (!nullToAbsent || factura != null) {
      map['factura'] = Variable<String>(factura);
    }
    map['estado'] = Variable<String>(estado);
    if (!nullToAbsent || facturaCompraId != null) {
      map['factura_compra_id'] = Variable<String>(facturaCompraId);
    }
    return map;
  }

  PiezasCompanion toCompanion(bool nullToAbsent) {
    return PiezasCompanion(
      id: Value(id),
      tipoPiezaId: Value(tipoPiezaId),
      codigo: codigo == null && nullToAbsent
          ? const Value.absent()
          : Value(codigo),
      marca: marca == null && nullToAbsent
          ? const Value.absent()
          : Value(marca),
      referencia: referencia == null && nullToAbsent
          ? const Value.absent()
          : Value(referencia),
      proveedorId: proveedorId == null && nullToAbsent
          ? const Value.absent()
          : Value(proveedorId),
      lote: lote == null && nullToAbsent ? const Value.absent() : Value(lote),
      costoCop: costoCop == null && nullToAbsent
          ? const Value.absent()
          : Value(costoCop),
      fechaCompra: fechaCompra == null && nullToAbsent
          ? const Value.absent()
          : Value(fechaCompra),
      factura: factura == null && nullToAbsent
          ? const Value.absent()
          : Value(factura),
      estado: Value(estado),
      facturaCompraId: facturaCompraId == null && nullToAbsent
          ? const Value.absent()
          : Value(facturaCompraId),
    );
  }

  factory Pieza.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Pieza(
      id: serializer.fromJson<String>(json['id']),
      tipoPiezaId: serializer.fromJson<String>(json['tipo_pieza_id']),
      codigo: serializer.fromJson<String?>(json['codigo']),
      marca: serializer.fromJson<String?>(json['marca']),
      referencia: serializer.fromJson<String?>(json['referencia']),
      proveedorId: serializer.fromJson<String?>(json['proveedor_id']),
      lote: serializer.fromJson<String?>(json['lote']),
      costoCop: serializer.fromJson<double?>(json['costo_cop']),
      fechaCompra: serializer.fromJson<String?>(json['fecha_compra']),
      factura: serializer.fromJson<String?>(json['factura']),
      estado: serializer.fromJson<String>(json['estado']),
      facturaCompraId: serializer.fromJson<String?>(json['factura_compra_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tipo_pieza_id': serializer.toJson<String>(tipoPiezaId),
      'codigo': serializer.toJson<String?>(codigo),
      'marca': serializer.toJson<String?>(marca),
      'referencia': serializer.toJson<String?>(referencia),
      'proveedor_id': serializer.toJson<String?>(proveedorId),
      'lote': serializer.toJson<String?>(lote),
      'costo_cop': serializer.toJson<double?>(costoCop),
      'fecha_compra': serializer.toJson<String?>(fechaCompra),
      'factura': serializer.toJson<String?>(factura),
      'estado': serializer.toJson<String>(estado),
      'factura_compra_id': serializer.toJson<String?>(facturaCompraId),
    };
  }

  Pieza copyWith({
    String? id,
    String? tipoPiezaId,
    Value<String?> codigo = const Value.absent(),
    Value<String?> marca = const Value.absent(),
    Value<String?> referencia = const Value.absent(),
    Value<String?> proveedorId = const Value.absent(),
    Value<String?> lote = const Value.absent(),
    Value<double?> costoCop = const Value.absent(),
    Value<String?> fechaCompra = const Value.absent(),
    Value<String?> factura = const Value.absent(),
    String? estado,
    Value<String?> facturaCompraId = const Value.absent(),
  }) => Pieza(
    id: id ?? this.id,
    tipoPiezaId: tipoPiezaId ?? this.tipoPiezaId,
    codigo: codigo.present ? codigo.value : this.codigo,
    marca: marca.present ? marca.value : this.marca,
    referencia: referencia.present ? referencia.value : this.referencia,
    proveedorId: proveedorId.present ? proveedorId.value : this.proveedorId,
    lote: lote.present ? lote.value : this.lote,
    costoCop: costoCop.present ? costoCop.value : this.costoCop,
    fechaCompra: fechaCompra.present ? fechaCompra.value : this.fechaCompra,
    factura: factura.present ? factura.value : this.factura,
    estado: estado ?? this.estado,
    facturaCompraId: facturaCompraId.present
        ? facturaCompraId.value
        : this.facturaCompraId,
  );
  Pieza copyWithCompanion(PiezasCompanion data) {
    return Pieza(
      id: data.id.present ? data.id.value : this.id,
      tipoPiezaId: data.tipoPiezaId.present
          ? data.tipoPiezaId.value
          : this.tipoPiezaId,
      codigo: data.codigo.present ? data.codigo.value : this.codigo,
      marca: data.marca.present ? data.marca.value : this.marca,
      referencia: data.referencia.present
          ? data.referencia.value
          : this.referencia,
      proveedorId: data.proveedorId.present
          ? data.proveedorId.value
          : this.proveedorId,
      lote: data.lote.present ? data.lote.value : this.lote,
      costoCop: data.costoCop.present ? data.costoCop.value : this.costoCop,
      fechaCompra: data.fechaCompra.present
          ? data.fechaCompra.value
          : this.fechaCompra,
      factura: data.factura.present ? data.factura.value : this.factura,
      estado: data.estado.present ? data.estado.value : this.estado,
      facturaCompraId: data.facturaCompraId.present
          ? data.facturaCompraId.value
          : this.facturaCompraId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Pieza(')
          ..write('id: $id, ')
          ..write('tipoPiezaId: $tipoPiezaId, ')
          ..write('codigo: $codigo, ')
          ..write('marca: $marca, ')
          ..write('referencia: $referencia, ')
          ..write('proveedorId: $proveedorId, ')
          ..write('lote: $lote, ')
          ..write('costoCop: $costoCop, ')
          ..write('fechaCompra: $fechaCompra, ')
          ..write('factura: $factura, ')
          ..write('estado: $estado, ')
          ..write('facturaCompraId: $facturaCompraId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    tipoPiezaId,
    codigo,
    marca,
    referencia,
    proveedorId,
    lote,
    costoCop,
    fechaCompra,
    factura,
    estado,
    facturaCompraId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Pieza &&
          other.id == this.id &&
          other.tipoPiezaId == this.tipoPiezaId &&
          other.codigo == this.codigo &&
          other.marca == this.marca &&
          other.referencia == this.referencia &&
          other.proveedorId == this.proveedorId &&
          other.lote == this.lote &&
          other.costoCop == this.costoCop &&
          other.fechaCompra == this.fechaCompra &&
          other.factura == this.factura &&
          other.estado == this.estado &&
          other.facturaCompraId == this.facturaCompraId);
}

class PiezasCompanion extends UpdateCompanion<Pieza> {
  final Value<String> id;
  final Value<String> tipoPiezaId;
  final Value<String?> codigo;
  final Value<String?> marca;
  final Value<String?> referencia;
  final Value<String?> proveedorId;
  final Value<String?> lote;
  final Value<double?> costoCop;
  final Value<String?> fechaCompra;
  final Value<String?> factura;
  final Value<String> estado;
  final Value<String?> facturaCompraId;
  final Value<int> rowid;
  const PiezasCompanion({
    this.id = const Value.absent(),
    this.tipoPiezaId = const Value.absent(),
    this.codigo = const Value.absent(),
    this.marca = const Value.absent(),
    this.referencia = const Value.absent(),
    this.proveedorId = const Value.absent(),
    this.lote = const Value.absent(),
    this.costoCop = const Value.absent(),
    this.fechaCompra = const Value.absent(),
    this.factura = const Value.absent(),
    this.estado = const Value.absent(),
    this.facturaCompraId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PiezasCompanion.insert({
    required String id,
    required String tipoPiezaId,
    this.codigo = const Value.absent(),
    this.marca = const Value.absent(),
    this.referencia = const Value.absent(),
    this.proveedorId = const Value.absent(),
    this.lote = const Value.absent(),
    this.costoCop = const Value.absent(),
    this.fechaCompra = const Value.absent(),
    this.factura = const Value.absent(),
    this.estado = const Value.absent(),
    this.facturaCompraId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipoPiezaId = Value(tipoPiezaId);
  static Insertable<Pieza> custom({
    Expression<String>? id,
    Expression<String>? tipoPiezaId,
    Expression<String>? codigo,
    Expression<String>? marca,
    Expression<String>? referencia,
    Expression<String>? proveedorId,
    Expression<String>? lote,
    Expression<double>? costoCop,
    Expression<String>? fechaCompra,
    Expression<String>? factura,
    Expression<String>? estado,
    Expression<String>? facturaCompraId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tipoPiezaId != null) 'tipo_pieza_id': tipoPiezaId,
      if (codigo != null) 'codigo': codigo,
      if (marca != null) 'marca': marca,
      if (referencia != null) 'referencia': referencia,
      if (proveedorId != null) 'proveedor_id': proveedorId,
      if (lote != null) 'lote': lote,
      if (costoCop != null) 'costo_cop': costoCop,
      if (fechaCompra != null) 'fecha_compra': fechaCompra,
      if (factura != null) 'factura': factura,
      if (estado != null) 'estado': estado,
      if (facturaCompraId != null) 'factura_compra_id': facturaCompraId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PiezasCompanion copyWith({
    Value<String>? id,
    Value<String>? tipoPiezaId,
    Value<String?>? codigo,
    Value<String?>? marca,
    Value<String?>? referencia,
    Value<String?>? proveedorId,
    Value<String?>? lote,
    Value<double?>? costoCop,
    Value<String?>? fechaCompra,
    Value<String?>? factura,
    Value<String>? estado,
    Value<String?>? facturaCompraId,
    Value<int>? rowid,
  }) {
    return PiezasCompanion(
      id: id ?? this.id,
      tipoPiezaId: tipoPiezaId ?? this.tipoPiezaId,
      codigo: codigo ?? this.codigo,
      marca: marca ?? this.marca,
      referencia: referencia ?? this.referencia,
      proveedorId: proveedorId ?? this.proveedorId,
      lote: lote ?? this.lote,
      costoCop: costoCop ?? this.costoCop,
      fechaCompra: fechaCompra ?? this.fechaCompra,
      factura: factura ?? this.factura,
      estado: estado ?? this.estado,
      facturaCompraId: facturaCompraId ?? this.facturaCompraId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tipoPiezaId.present) {
      map['tipo_pieza_id'] = Variable<String>(tipoPiezaId.value);
    }
    if (codigo.present) {
      map['codigo'] = Variable<String>(codigo.value);
    }
    if (marca.present) {
      map['marca'] = Variable<String>(marca.value);
    }
    if (referencia.present) {
      map['referencia'] = Variable<String>(referencia.value);
    }
    if (proveedorId.present) {
      map['proveedor_id'] = Variable<String>(proveedorId.value);
    }
    if (lote.present) {
      map['lote'] = Variable<String>(lote.value);
    }
    if (costoCop.present) {
      map['costo_cop'] = Variable<double>(costoCop.value);
    }
    if (fechaCompra.present) {
      map['fecha_compra'] = Variable<String>(fechaCompra.value);
    }
    if (factura.present) {
      map['factura'] = Variable<String>(factura.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (facturaCompraId.present) {
      map['factura_compra_id'] = Variable<String>(facturaCompraId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PiezasCompanion(')
          ..write('id: $id, ')
          ..write('tipoPiezaId: $tipoPiezaId, ')
          ..write('codigo: $codigo, ')
          ..write('marca: $marca, ')
          ..write('referencia: $referencia, ')
          ..write('proveedorId: $proveedorId, ')
          ..write('lote: $lote, ')
          ..write('costoCop: $costoCop, ')
          ..write('fechaCompra: $fechaCompra, ')
          ..write('factura: $factura, ')
          ..write('estado: $estado, ')
          ..write('facturaCompraId: $facturaCompraId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Instalaciones extends Table with TableInfo<Instalaciones, Instalacione> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Instalaciones(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _piezaIdMeta = const VerificationMeta(
    'piezaId',
  );
  late final GeneratedColumn<String> piezaId = GeneratedColumn<String>(
    'pieza_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _posicionIdMeta = const VerificationMeta(
    'posicionId',
  );
  late final GeneratedColumn<String> posicionId = GeneratedColumn<String>(
    'posicion_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _desdeMeta = const VerificationMeta('desde');
  late final GeneratedColumn<String> desde = GeneratedColumn<String>(
    'desde',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _kmDesdeMeta = const VerificationMeta(
    'kmDesde',
  );
  late final GeneratedColumn<int> kmDesde = GeneratedColumn<int>(
    'km_desde',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _hastaMeta = const VerificationMeta('hasta');
  late final GeneratedColumn<String> hasta = GeneratedColumn<String>(
    'hasta',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _kmHastaMeta = const VerificationMeta(
    'kmHasta',
  );
  late final GeneratedColumn<int> kmHasta = GeneratedColumn<int>(
    'km_hasta',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _motivoRetiroMeta = const VerificationMeta(
    'motivoRetiro',
  );
  late final GeneratedColumn<String> motivoRetiro = GeneratedColumn<String>(
    'motivo_retiro',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _porRevisarMeta = const VerificationMeta(
    'porRevisar',
  );
  late final GeneratedColumn<bool> porRevisar = GeneratedColumn<bool>(
    'por_revisar',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    piezaId,
    posicionId,
    desde,
    kmDesde,
    hasta,
    kmHasta,
    motivoRetiro,
    porRevisar,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'instalaciones';
  @override
  VerificationContext validateIntegrity(
    Insertable<Instalacione> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('pieza_id')) {
      context.handle(
        _piezaIdMeta,
        piezaId.isAcceptableOrUnknown(data['pieza_id']!, _piezaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_piezaIdMeta);
    }
    if (data.containsKey('posicion_id')) {
      context.handle(
        _posicionIdMeta,
        posicionId.isAcceptableOrUnknown(data['posicion_id']!, _posicionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_posicionIdMeta);
    }
    if (data.containsKey('desde')) {
      context.handle(
        _desdeMeta,
        desde.isAcceptableOrUnknown(data['desde']!, _desdeMeta),
      );
    } else if (isInserting) {
      context.missing(_desdeMeta);
    }
    if (data.containsKey('km_desde')) {
      context.handle(
        _kmDesdeMeta,
        kmDesde.isAcceptableOrUnknown(data['km_desde']!, _kmDesdeMeta),
      );
    } else if (isInserting) {
      context.missing(_kmDesdeMeta);
    }
    if (data.containsKey('hasta')) {
      context.handle(
        _hastaMeta,
        hasta.isAcceptableOrUnknown(data['hasta']!, _hastaMeta),
      );
    }
    if (data.containsKey('km_hasta')) {
      context.handle(
        _kmHastaMeta,
        kmHasta.isAcceptableOrUnknown(data['km_hasta']!, _kmHastaMeta),
      );
    }
    if (data.containsKey('motivo_retiro')) {
      context.handle(
        _motivoRetiroMeta,
        motivoRetiro.isAcceptableOrUnknown(
          data['motivo_retiro']!,
          _motivoRetiroMeta,
        ),
      );
    }
    if (data.containsKey('por_revisar')) {
      context.handle(
        _porRevisarMeta,
        porRevisar.isAcceptableOrUnknown(data['por_revisar']!, _porRevisarMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Instalacione map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Instalacione(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      piezaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pieza_id'],
      )!,
      posicionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}posicion_id'],
      )!,
      desde: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}desde'],
      )!,
      kmDesde: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}km_desde'],
      )!,
      hasta: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hasta'],
      ),
      kmHasta: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}km_hasta'],
      ),
      motivoRetiro: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo_retiro'],
      ),
      porRevisar: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}por_revisar'],
      )!,
    );
  }

  @override
  Instalaciones createAlias(String alias) {
    return Instalaciones(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Instalacione extends DataClass implements Insertable<Instalacione> {
  final String id;
  final String piezaId;
  final String posicionId;
  final String desde;
  final int kmDesde;
  final String? hasta;
  final int? kmHasta;
  final String? motivoRetiro;
  final bool porRevisar;
  const Instalacione({
    required this.id,
    required this.piezaId,
    required this.posicionId,
    required this.desde,
    required this.kmDesde,
    this.hasta,
    this.kmHasta,
    this.motivoRetiro,
    required this.porRevisar,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['pieza_id'] = Variable<String>(piezaId);
    map['posicion_id'] = Variable<String>(posicionId);
    map['desde'] = Variable<String>(desde);
    map['km_desde'] = Variable<int>(kmDesde);
    if (!nullToAbsent || hasta != null) {
      map['hasta'] = Variable<String>(hasta);
    }
    if (!nullToAbsent || kmHasta != null) {
      map['km_hasta'] = Variable<int>(kmHasta);
    }
    if (!nullToAbsent || motivoRetiro != null) {
      map['motivo_retiro'] = Variable<String>(motivoRetiro);
    }
    map['por_revisar'] = Variable<bool>(porRevisar);
    return map;
  }

  InstalacionesCompanion toCompanion(bool nullToAbsent) {
    return InstalacionesCompanion(
      id: Value(id),
      piezaId: Value(piezaId),
      posicionId: Value(posicionId),
      desde: Value(desde),
      kmDesde: Value(kmDesde),
      hasta: hasta == null && nullToAbsent
          ? const Value.absent()
          : Value(hasta),
      kmHasta: kmHasta == null && nullToAbsent
          ? const Value.absent()
          : Value(kmHasta),
      motivoRetiro: motivoRetiro == null && nullToAbsent
          ? const Value.absent()
          : Value(motivoRetiro),
      porRevisar: Value(porRevisar),
    );
  }

  factory Instalacione.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Instalacione(
      id: serializer.fromJson<String>(json['id']),
      piezaId: serializer.fromJson<String>(json['pieza_id']),
      posicionId: serializer.fromJson<String>(json['posicion_id']),
      desde: serializer.fromJson<String>(json['desde']),
      kmDesde: serializer.fromJson<int>(json['km_desde']),
      hasta: serializer.fromJson<String?>(json['hasta']),
      kmHasta: serializer.fromJson<int?>(json['km_hasta']),
      motivoRetiro: serializer.fromJson<String?>(json['motivo_retiro']),
      porRevisar: serializer.fromJson<bool>(json['por_revisar']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pieza_id': serializer.toJson<String>(piezaId),
      'posicion_id': serializer.toJson<String>(posicionId),
      'desde': serializer.toJson<String>(desde),
      'km_desde': serializer.toJson<int>(kmDesde),
      'hasta': serializer.toJson<String?>(hasta),
      'km_hasta': serializer.toJson<int?>(kmHasta),
      'motivo_retiro': serializer.toJson<String?>(motivoRetiro),
      'por_revisar': serializer.toJson<bool>(porRevisar),
    };
  }

  Instalacione copyWith({
    String? id,
    String? piezaId,
    String? posicionId,
    String? desde,
    int? kmDesde,
    Value<String?> hasta = const Value.absent(),
    Value<int?> kmHasta = const Value.absent(),
    Value<String?> motivoRetiro = const Value.absent(),
    bool? porRevisar,
  }) => Instalacione(
    id: id ?? this.id,
    piezaId: piezaId ?? this.piezaId,
    posicionId: posicionId ?? this.posicionId,
    desde: desde ?? this.desde,
    kmDesde: kmDesde ?? this.kmDesde,
    hasta: hasta.present ? hasta.value : this.hasta,
    kmHasta: kmHasta.present ? kmHasta.value : this.kmHasta,
    motivoRetiro: motivoRetiro.present ? motivoRetiro.value : this.motivoRetiro,
    porRevisar: porRevisar ?? this.porRevisar,
  );
  Instalacione copyWithCompanion(InstalacionesCompanion data) {
    return Instalacione(
      id: data.id.present ? data.id.value : this.id,
      piezaId: data.piezaId.present ? data.piezaId.value : this.piezaId,
      posicionId: data.posicionId.present
          ? data.posicionId.value
          : this.posicionId,
      desde: data.desde.present ? data.desde.value : this.desde,
      kmDesde: data.kmDesde.present ? data.kmDesde.value : this.kmDesde,
      hasta: data.hasta.present ? data.hasta.value : this.hasta,
      kmHasta: data.kmHasta.present ? data.kmHasta.value : this.kmHasta,
      motivoRetiro: data.motivoRetiro.present
          ? data.motivoRetiro.value
          : this.motivoRetiro,
      porRevisar: data.porRevisar.present
          ? data.porRevisar.value
          : this.porRevisar,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Instalacione(')
          ..write('id: $id, ')
          ..write('piezaId: $piezaId, ')
          ..write('posicionId: $posicionId, ')
          ..write('desde: $desde, ')
          ..write('kmDesde: $kmDesde, ')
          ..write('hasta: $hasta, ')
          ..write('kmHasta: $kmHasta, ')
          ..write('motivoRetiro: $motivoRetiro, ')
          ..write('porRevisar: $porRevisar')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    piezaId,
    posicionId,
    desde,
    kmDesde,
    hasta,
    kmHasta,
    motivoRetiro,
    porRevisar,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Instalacione &&
          other.id == this.id &&
          other.piezaId == this.piezaId &&
          other.posicionId == this.posicionId &&
          other.desde == this.desde &&
          other.kmDesde == this.kmDesde &&
          other.hasta == this.hasta &&
          other.kmHasta == this.kmHasta &&
          other.motivoRetiro == this.motivoRetiro &&
          other.porRevisar == this.porRevisar);
}

class InstalacionesCompanion extends UpdateCompanion<Instalacione> {
  final Value<String> id;
  final Value<String> piezaId;
  final Value<String> posicionId;
  final Value<String> desde;
  final Value<int> kmDesde;
  final Value<String?> hasta;
  final Value<int?> kmHasta;
  final Value<String?> motivoRetiro;
  final Value<bool> porRevisar;
  final Value<int> rowid;
  const InstalacionesCompanion({
    this.id = const Value.absent(),
    this.piezaId = const Value.absent(),
    this.posicionId = const Value.absent(),
    this.desde = const Value.absent(),
    this.kmDesde = const Value.absent(),
    this.hasta = const Value.absent(),
    this.kmHasta = const Value.absent(),
    this.motivoRetiro = const Value.absent(),
    this.porRevisar = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InstalacionesCompanion.insert({
    required String id,
    required String piezaId,
    required String posicionId,
    required String desde,
    required int kmDesde,
    this.hasta = const Value.absent(),
    this.kmHasta = const Value.absent(),
    this.motivoRetiro = const Value.absent(),
    this.porRevisar = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       piezaId = Value(piezaId),
       posicionId = Value(posicionId),
       desde = Value(desde),
       kmDesde = Value(kmDesde);
  static Insertable<Instalacione> custom({
    Expression<String>? id,
    Expression<String>? piezaId,
    Expression<String>? posicionId,
    Expression<String>? desde,
    Expression<int>? kmDesde,
    Expression<String>? hasta,
    Expression<int>? kmHasta,
    Expression<String>? motivoRetiro,
    Expression<bool>? porRevisar,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (piezaId != null) 'pieza_id': piezaId,
      if (posicionId != null) 'posicion_id': posicionId,
      if (desde != null) 'desde': desde,
      if (kmDesde != null) 'km_desde': kmDesde,
      if (hasta != null) 'hasta': hasta,
      if (kmHasta != null) 'km_hasta': kmHasta,
      if (motivoRetiro != null) 'motivo_retiro': motivoRetiro,
      if (porRevisar != null) 'por_revisar': porRevisar,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InstalacionesCompanion copyWith({
    Value<String>? id,
    Value<String>? piezaId,
    Value<String>? posicionId,
    Value<String>? desde,
    Value<int>? kmDesde,
    Value<String?>? hasta,
    Value<int?>? kmHasta,
    Value<String?>? motivoRetiro,
    Value<bool>? porRevisar,
    Value<int>? rowid,
  }) {
    return InstalacionesCompanion(
      id: id ?? this.id,
      piezaId: piezaId ?? this.piezaId,
      posicionId: posicionId ?? this.posicionId,
      desde: desde ?? this.desde,
      kmDesde: kmDesde ?? this.kmDesde,
      hasta: hasta ?? this.hasta,
      kmHasta: kmHasta ?? this.kmHasta,
      motivoRetiro: motivoRetiro ?? this.motivoRetiro,
      porRevisar: porRevisar ?? this.porRevisar,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (piezaId.present) {
      map['pieza_id'] = Variable<String>(piezaId.value);
    }
    if (posicionId.present) {
      map['posicion_id'] = Variable<String>(posicionId.value);
    }
    if (desde.present) {
      map['desde'] = Variable<String>(desde.value);
    }
    if (kmDesde.present) {
      map['km_desde'] = Variable<int>(kmDesde.value);
    }
    if (hasta.present) {
      map['hasta'] = Variable<String>(hasta.value);
    }
    if (kmHasta.present) {
      map['km_hasta'] = Variable<int>(kmHasta.value);
    }
    if (motivoRetiro.present) {
      map['motivo_retiro'] = Variable<String>(motivoRetiro.value);
    }
    if (porRevisar.present) {
      map['por_revisar'] = Variable<bool>(porRevisar.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstalacionesCompanion(')
          ..write('id: $id, ')
          ..write('piezaId: $piezaId, ')
          ..write('posicionId: $posicionId, ')
          ..write('desde: $desde, ')
          ..write('kmDesde: $kmDesde, ')
          ..write('hasta: $hasta, ')
          ..write('kmHasta: $kmHasta, ')
          ..write('motivoRetiro: $motivoRetiro, ')
          ..write('porRevisar: $porRevisar, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class TareasProgramadas extends Table
    with TableInfo<TareasProgramadas, TareasProgramada> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  TareasProgramadas(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _vehiculoIdMeta = const VerificationMeta(
    'vehiculoId',
  );
  late final GeneratedColumn<String> vehiculoId = GeneratedColumn<String>(
    'vehiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _posicionIdMeta = const VerificationMeta(
    'posicionId',
  );
  late final GeneratedColumn<String> posicionId = GeneratedColumn<String>(
    'posicion_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _plantillaIdMeta = const VerificationMeta(
    'plantillaId',
  );
  late final GeneratedColumn<String> plantillaId = GeneratedColumn<String>(
    'plantilla_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _venceKmMeta = const VerificationMeta(
    'venceKm',
  );
  late final GeneratedColumn<int> venceKm = GeneratedColumn<int>(
    'vence_km',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _venceFechaMeta = const VerificationMeta(
    'venceFecha',
  );
  late final GeneratedColumn<String> venceFecha = GeneratedColumn<String>(
    'vence_fecha',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'pendiente\'',
    defaultValue: const CustomExpression('\'pendiente\''),
  );
  static const VerificationMeta _asignadaAMeta = const VerificationMeta(
    'asignadaA',
  );
  late final GeneratedColumn<String> asignadaA = GeneratedColumn<String>(
    'asignada_a',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _origenIdMeta = const VerificationMeta(
    'origenId',
  );
  late final GeneratedColumn<String> origenId = GeneratedColumn<String>(
    'origen_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _venceHorasMeta = const VerificationMeta(
    'venceHoras',
  );
  late final GeneratedColumn<int> venceHoras = GeneratedColumn<int>(
    'vence_horas',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _motivoCancelacionMeta = const VerificationMeta(
    'motivoCancelacion',
  );
  late final GeneratedColumn<String> motivoCancelacion =
      GeneratedColumn<String>(
        'motivo_cancelacion',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehiculoId,
    posicionId,
    plantillaId,
    venceKm,
    venceFecha,
    estado,
    asignadaA,
    origenId,
    venceHoras,
    motivoCancelacion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tareas_programadas';
  @override
  VerificationContext validateIntegrity(
    Insertable<TareasProgramada> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('vehiculo_id')) {
      context.handle(
        _vehiculoIdMeta,
        vehiculoId.isAcceptableOrUnknown(data['vehiculo_id']!, _vehiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehiculoIdMeta);
    }
    if (data.containsKey('posicion_id')) {
      context.handle(
        _posicionIdMeta,
        posicionId.isAcceptableOrUnknown(data['posicion_id']!, _posicionIdMeta),
      );
    }
    if (data.containsKey('plantilla_id')) {
      context.handle(
        _plantillaIdMeta,
        plantillaId.isAcceptableOrUnknown(
          data['plantilla_id']!,
          _plantillaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_plantillaIdMeta);
    }
    if (data.containsKey('vence_km')) {
      context.handle(
        _venceKmMeta,
        venceKm.isAcceptableOrUnknown(data['vence_km']!, _venceKmMeta),
      );
    }
    if (data.containsKey('vence_fecha')) {
      context.handle(
        _venceFechaMeta,
        venceFecha.isAcceptableOrUnknown(data['vence_fecha']!, _venceFechaMeta),
      );
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    }
    if (data.containsKey('asignada_a')) {
      context.handle(
        _asignadaAMeta,
        asignadaA.isAcceptableOrUnknown(data['asignada_a']!, _asignadaAMeta),
      );
    }
    if (data.containsKey('origen_id')) {
      context.handle(
        _origenIdMeta,
        origenId.isAcceptableOrUnknown(data['origen_id']!, _origenIdMeta),
      );
    }
    if (data.containsKey('vence_horas')) {
      context.handle(
        _venceHorasMeta,
        venceHoras.isAcceptableOrUnknown(data['vence_horas']!, _venceHorasMeta),
      );
    }
    if (data.containsKey('motivo_cancelacion')) {
      context.handle(
        _motivoCancelacionMeta,
        motivoCancelacion.isAcceptableOrUnknown(
          data['motivo_cancelacion']!,
          _motivoCancelacionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TareasProgramada map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TareasProgramada(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      vehiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vehiculo_id'],
      )!,
      posicionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}posicion_id'],
      ),
      plantillaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plantilla_id'],
      )!,
      venceKm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vence_km'],
      ),
      venceFecha: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vence_fecha'],
      ),
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
      asignadaA: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asignada_a'],
      ),
      origenId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origen_id'],
      ),
      venceHoras: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vence_horas'],
      ),
      motivoCancelacion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo_cancelacion'],
      ),
    );
  }

  @override
  TareasProgramadas createAlias(String alias) {
    return TareasProgramadas(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class TareasProgramada extends DataClass
    implements Insertable<TareasProgramada> {
  final String id;
  final String vehiculoId;
  final String? posicionId;
  final String plantillaId;
  final int? venceKm;
  final String? venceFecha;
  final String estado;
  final String? asignadaA;
  final String? origenId;
  final int? venceHoras;
  final String? motivoCancelacion;
  const TareasProgramada({
    required this.id,
    required this.vehiculoId,
    this.posicionId,
    required this.plantillaId,
    this.venceKm,
    this.venceFecha,
    required this.estado,
    this.asignadaA,
    this.origenId,
    this.venceHoras,
    this.motivoCancelacion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['vehiculo_id'] = Variable<String>(vehiculoId);
    if (!nullToAbsent || posicionId != null) {
      map['posicion_id'] = Variable<String>(posicionId);
    }
    map['plantilla_id'] = Variable<String>(plantillaId);
    if (!nullToAbsent || venceKm != null) {
      map['vence_km'] = Variable<int>(venceKm);
    }
    if (!nullToAbsent || venceFecha != null) {
      map['vence_fecha'] = Variable<String>(venceFecha);
    }
    map['estado'] = Variable<String>(estado);
    if (!nullToAbsent || asignadaA != null) {
      map['asignada_a'] = Variable<String>(asignadaA);
    }
    if (!nullToAbsent || origenId != null) {
      map['origen_id'] = Variable<String>(origenId);
    }
    if (!nullToAbsent || venceHoras != null) {
      map['vence_horas'] = Variable<int>(venceHoras);
    }
    if (!nullToAbsent || motivoCancelacion != null) {
      map['motivo_cancelacion'] = Variable<String>(motivoCancelacion);
    }
    return map;
  }

  TareasProgramadasCompanion toCompanion(bool nullToAbsent) {
    return TareasProgramadasCompanion(
      id: Value(id),
      vehiculoId: Value(vehiculoId),
      posicionId: posicionId == null && nullToAbsent
          ? const Value.absent()
          : Value(posicionId),
      plantillaId: Value(plantillaId),
      venceKm: venceKm == null && nullToAbsent
          ? const Value.absent()
          : Value(venceKm),
      venceFecha: venceFecha == null && nullToAbsent
          ? const Value.absent()
          : Value(venceFecha),
      estado: Value(estado),
      asignadaA: asignadaA == null && nullToAbsent
          ? const Value.absent()
          : Value(asignadaA),
      origenId: origenId == null && nullToAbsent
          ? const Value.absent()
          : Value(origenId),
      venceHoras: venceHoras == null && nullToAbsent
          ? const Value.absent()
          : Value(venceHoras),
      motivoCancelacion: motivoCancelacion == null && nullToAbsent
          ? const Value.absent()
          : Value(motivoCancelacion),
    );
  }

  factory TareasProgramada.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TareasProgramada(
      id: serializer.fromJson<String>(json['id']),
      vehiculoId: serializer.fromJson<String>(json['vehiculo_id']),
      posicionId: serializer.fromJson<String?>(json['posicion_id']),
      plantillaId: serializer.fromJson<String>(json['plantilla_id']),
      venceKm: serializer.fromJson<int?>(json['vence_km']),
      venceFecha: serializer.fromJson<String?>(json['vence_fecha']),
      estado: serializer.fromJson<String>(json['estado']),
      asignadaA: serializer.fromJson<String?>(json['asignada_a']),
      origenId: serializer.fromJson<String?>(json['origen_id']),
      venceHoras: serializer.fromJson<int?>(json['vence_horas']),
      motivoCancelacion: serializer.fromJson<String?>(
        json['motivo_cancelacion'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'vehiculo_id': serializer.toJson<String>(vehiculoId),
      'posicion_id': serializer.toJson<String?>(posicionId),
      'plantilla_id': serializer.toJson<String>(plantillaId),
      'vence_km': serializer.toJson<int?>(venceKm),
      'vence_fecha': serializer.toJson<String?>(venceFecha),
      'estado': serializer.toJson<String>(estado),
      'asignada_a': serializer.toJson<String?>(asignadaA),
      'origen_id': serializer.toJson<String?>(origenId),
      'vence_horas': serializer.toJson<int?>(venceHoras),
      'motivo_cancelacion': serializer.toJson<String?>(motivoCancelacion),
    };
  }

  TareasProgramada copyWith({
    String? id,
    String? vehiculoId,
    Value<String?> posicionId = const Value.absent(),
    String? plantillaId,
    Value<int?> venceKm = const Value.absent(),
    Value<String?> venceFecha = const Value.absent(),
    String? estado,
    Value<String?> asignadaA = const Value.absent(),
    Value<String?> origenId = const Value.absent(),
    Value<int?> venceHoras = const Value.absent(),
    Value<String?> motivoCancelacion = const Value.absent(),
  }) => TareasProgramada(
    id: id ?? this.id,
    vehiculoId: vehiculoId ?? this.vehiculoId,
    posicionId: posicionId.present ? posicionId.value : this.posicionId,
    plantillaId: plantillaId ?? this.plantillaId,
    venceKm: venceKm.present ? venceKm.value : this.venceKm,
    venceFecha: venceFecha.present ? venceFecha.value : this.venceFecha,
    estado: estado ?? this.estado,
    asignadaA: asignadaA.present ? asignadaA.value : this.asignadaA,
    origenId: origenId.present ? origenId.value : this.origenId,
    venceHoras: venceHoras.present ? venceHoras.value : this.venceHoras,
    motivoCancelacion: motivoCancelacion.present
        ? motivoCancelacion.value
        : this.motivoCancelacion,
  );
  TareasProgramada copyWithCompanion(TareasProgramadasCompanion data) {
    return TareasProgramada(
      id: data.id.present ? data.id.value : this.id,
      vehiculoId: data.vehiculoId.present
          ? data.vehiculoId.value
          : this.vehiculoId,
      posicionId: data.posicionId.present
          ? data.posicionId.value
          : this.posicionId,
      plantillaId: data.plantillaId.present
          ? data.plantillaId.value
          : this.plantillaId,
      venceKm: data.venceKm.present ? data.venceKm.value : this.venceKm,
      venceFecha: data.venceFecha.present
          ? data.venceFecha.value
          : this.venceFecha,
      estado: data.estado.present ? data.estado.value : this.estado,
      asignadaA: data.asignadaA.present ? data.asignadaA.value : this.asignadaA,
      origenId: data.origenId.present ? data.origenId.value : this.origenId,
      venceHoras: data.venceHoras.present
          ? data.venceHoras.value
          : this.venceHoras,
      motivoCancelacion: data.motivoCancelacion.present
          ? data.motivoCancelacion.value
          : this.motivoCancelacion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TareasProgramada(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('posicionId: $posicionId, ')
          ..write('plantillaId: $plantillaId, ')
          ..write('venceKm: $venceKm, ')
          ..write('venceFecha: $venceFecha, ')
          ..write('estado: $estado, ')
          ..write('asignadaA: $asignadaA, ')
          ..write('origenId: $origenId, ')
          ..write('venceHoras: $venceHoras, ')
          ..write('motivoCancelacion: $motivoCancelacion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehiculoId,
    posicionId,
    plantillaId,
    venceKm,
    venceFecha,
    estado,
    asignadaA,
    origenId,
    venceHoras,
    motivoCancelacion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TareasProgramada &&
          other.id == this.id &&
          other.vehiculoId == this.vehiculoId &&
          other.posicionId == this.posicionId &&
          other.plantillaId == this.plantillaId &&
          other.venceKm == this.venceKm &&
          other.venceFecha == this.venceFecha &&
          other.estado == this.estado &&
          other.asignadaA == this.asignadaA &&
          other.origenId == this.origenId &&
          other.venceHoras == this.venceHoras &&
          other.motivoCancelacion == this.motivoCancelacion);
}

class TareasProgramadasCompanion extends UpdateCompanion<TareasProgramada> {
  final Value<String> id;
  final Value<String> vehiculoId;
  final Value<String?> posicionId;
  final Value<String> plantillaId;
  final Value<int?> venceKm;
  final Value<String?> venceFecha;
  final Value<String> estado;
  final Value<String?> asignadaA;
  final Value<String?> origenId;
  final Value<int?> venceHoras;
  final Value<String?> motivoCancelacion;
  final Value<int> rowid;
  const TareasProgramadasCompanion({
    this.id = const Value.absent(),
    this.vehiculoId = const Value.absent(),
    this.posicionId = const Value.absent(),
    this.plantillaId = const Value.absent(),
    this.venceKm = const Value.absent(),
    this.venceFecha = const Value.absent(),
    this.estado = const Value.absent(),
    this.asignadaA = const Value.absent(),
    this.origenId = const Value.absent(),
    this.venceHoras = const Value.absent(),
    this.motivoCancelacion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TareasProgramadasCompanion.insert({
    required String id,
    required String vehiculoId,
    this.posicionId = const Value.absent(),
    required String plantillaId,
    this.venceKm = const Value.absent(),
    this.venceFecha = const Value.absent(),
    this.estado = const Value.absent(),
    this.asignadaA = const Value.absent(),
    this.origenId = const Value.absent(),
    this.venceHoras = const Value.absent(),
    this.motivoCancelacion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       vehiculoId = Value(vehiculoId),
       plantillaId = Value(plantillaId);
  static Insertable<TareasProgramada> custom({
    Expression<String>? id,
    Expression<String>? vehiculoId,
    Expression<String>? posicionId,
    Expression<String>? plantillaId,
    Expression<int>? venceKm,
    Expression<String>? venceFecha,
    Expression<String>? estado,
    Expression<String>? asignadaA,
    Expression<String>? origenId,
    Expression<int>? venceHoras,
    Expression<String>? motivoCancelacion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehiculoId != null) 'vehiculo_id': vehiculoId,
      if (posicionId != null) 'posicion_id': posicionId,
      if (plantillaId != null) 'plantilla_id': plantillaId,
      if (venceKm != null) 'vence_km': venceKm,
      if (venceFecha != null) 'vence_fecha': venceFecha,
      if (estado != null) 'estado': estado,
      if (asignadaA != null) 'asignada_a': asignadaA,
      if (origenId != null) 'origen_id': origenId,
      if (venceHoras != null) 'vence_horas': venceHoras,
      if (motivoCancelacion != null) 'motivo_cancelacion': motivoCancelacion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TareasProgramadasCompanion copyWith({
    Value<String>? id,
    Value<String>? vehiculoId,
    Value<String?>? posicionId,
    Value<String>? plantillaId,
    Value<int?>? venceKm,
    Value<String?>? venceFecha,
    Value<String>? estado,
    Value<String?>? asignadaA,
    Value<String?>? origenId,
    Value<int?>? venceHoras,
    Value<String?>? motivoCancelacion,
    Value<int>? rowid,
  }) {
    return TareasProgramadasCompanion(
      id: id ?? this.id,
      vehiculoId: vehiculoId ?? this.vehiculoId,
      posicionId: posicionId ?? this.posicionId,
      plantillaId: plantillaId ?? this.plantillaId,
      venceKm: venceKm ?? this.venceKm,
      venceFecha: venceFecha ?? this.venceFecha,
      estado: estado ?? this.estado,
      asignadaA: asignadaA ?? this.asignadaA,
      origenId: origenId ?? this.origenId,
      venceHoras: venceHoras ?? this.venceHoras,
      motivoCancelacion: motivoCancelacion ?? this.motivoCancelacion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (vehiculoId.present) {
      map['vehiculo_id'] = Variable<String>(vehiculoId.value);
    }
    if (posicionId.present) {
      map['posicion_id'] = Variable<String>(posicionId.value);
    }
    if (plantillaId.present) {
      map['plantilla_id'] = Variable<String>(plantillaId.value);
    }
    if (venceKm.present) {
      map['vence_km'] = Variable<int>(venceKm.value);
    }
    if (venceFecha.present) {
      map['vence_fecha'] = Variable<String>(venceFecha.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (asignadaA.present) {
      map['asignada_a'] = Variable<String>(asignadaA.value);
    }
    if (origenId.present) {
      map['origen_id'] = Variable<String>(origenId.value);
    }
    if (venceHoras.present) {
      map['vence_horas'] = Variable<int>(venceHoras.value);
    }
    if (motivoCancelacion.present) {
      map['motivo_cancelacion'] = Variable<String>(motivoCancelacion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TareasProgramadasCompanion(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('posicionId: $posicionId, ')
          ..write('plantillaId: $plantillaId, ')
          ..write('venceKm: $venceKm, ')
          ..write('venceFecha: $venceFecha, ')
          ..write('estado: $estado, ')
          ..write('asignadaA: $asignadaA, ')
          ..write('origenId: $origenId, ')
          ..write('venceHoras: $venceHoras, ')
          ..write('motivoCancelacion: $motivoCancelacion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Intervenciones extends Table
    with TableInfo<Intervenciones, Intervencione> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Intervenciones(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _vehiculoIdMeta = const VerificationMeta(
    'vehiculoId',
  );
  late final GeneratedColumn<String> vehiculoId = GeneratedColumn<String>(
    'vehiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _posicionIdMeta = const VerificationMeta(
    'posicionId',
  );
  late final GeneratedColumn<String> posicionId = GeneratedColumn<String>(
    'posicion_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _tareaIdMeta = const VerificationMeta(
    'tareaId',
  );
  late final GeneratedColumn<String> tareaId = GeneratedColumn<String>(
    'tarea_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _piezaSaleIdMeta = const VerificationMeta(
    'piezaSaleId',
  );
  late final GeneratedColumn<String> piezaSaleId = GeneratedColumn<String>(
    'pieza_sale_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _piezaEntraIdMeta = const VerificationMeta(
    'piezaEntraId',
  );
  late final GeneratedColumn<String> piezaEntraId = GeneratedColumn<String>(
    'pieza_entra_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _kmMeta = const VerificationMeta('km');
  late final GeneratedColumn<int> km = GeneratedColumn<int>(
    'km',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _realizadoEnMeta = const VerificationMeta(
    'realizadoEn',
  );
  late final GeneratedColumn<String> realizadoEn = GeneratedColumn<String>(
    'realizado_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _realizadoPorMeta = const VerificationMeta(
    'realizadoPor',
  );
  late final GeneratedColumn<String> realizadoPor = GeneratedColumn<String>(
    'realizado_por',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _resultadoMeta = const VerificationMeta(
    'resultado',
  );
  late final GeneratedColumn<String> resultado = GeneratedColumn<String>(
    'resultado',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _medicionesMeta = const VerificationMeta(
    'mediciones',
  );
  late final GeneratedColumn<String> mediciones = GeneratedColumn<String>(
    'mediciones',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'{}\'',
    defaultValue: const CustomExpression('\'{}\''),
  );
  static const VerificationMeta _observacionesMeta = const VerificationMeta(
    'observaciones',
  );
  late final GeneratedColumn<String> observaciones = GeneratedColumn<String>(
    'observaciones',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _anuladoPorMeta = const VerificationMeta(
    'anuladoPor',
  );
  late final GeneratedColumn<String> anuladoPor = GeneratedColumn<String>(
    'anulado_por',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _motivoAnulacionMeta = const VerificationMeta(
    'motivoAnulacion',
  );
  late final GeneratedColumn<String> motivoAnulacion = GeneratedColumn<String>(
    'motivo_anulacion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _segundosRegistroMeta = const VerificationMeta(
    'segundosRegistro',
  );
  late final GeneratedColumn<int> segundosRegistro = GeneratedColumn<int>(
    'segundos_registro',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehiculoId,
    posicionId,
    tareaId,
    tipo,
    piezaSaleId,
    piezaEntraId,
    km,
    realizadoEn,
    realizadoPor,
    resultado,
    mediciones,
    observaciones,
    anuladoPor,
    motivoAnulacion,
    segundosRegistro,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'intervenciones';
  @override
  VerificationContext validateIntegrity(
    Insertable<Intervencione> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('vehiculo_id')) {
      context.handle(
        _vehiculoIdMeta,
        vehiculoId.isAcceptableOrUnknown(data['vehiculo_id']!, _vehiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehiculoIdMeta);
    }
    if (data.containsKey('posicion_id')) {
      context.handle(
        _posicionIdMeta,
        posicionId.isAcceptableOrUnknown(data['posicion_id']!, _posicionIdMeta),
      );
    }
    if (data.containsKey('tarea_id')) {
      context.handle(
        _tareaIdMeta,
        tareaId.isAcceptableOrUnknown(data['tarea_id']!, _tareaIdMeta),
      );
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('pieza_sale_id')) {
      context.handle(
        _piezaSaleIdMeta,
        piezaSaleId.isAcceptableOrUnknown(
          data['pieza_sale_id']!,
          _piezaSaleIdMeta,
        ),
      );
    }
    if (data.containsKey('pieza_entra_id')) {
      context.handle(
        _piezaEntraIdMeta,
        piezaEntraId.isAcceptableOrUnknown(
          data['pieza_entra_id']!,
          _piezaEntraIdMeta,
        ),
      );
    }
    if (data.containsKey('km')) {
      context.handle(_kmMeta, km.isAcceptableOrUnknown(data['km']!, _kmMeta));
    } else if (isInserting) {
      context.missing(_kmMeta);
    }
    if (data.containsKey('realizado_en')) {
      context.handle(
        _realizadoEnMeta,
        realizadoEn.isAcceptableOrUnknown(
          data['realizado_en']!,
          _realizadoEnMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_realizadoEnMeta);
    }
    if (data.containsKey('realizado_por')) {
      context.handle(
        _realizadoPorMeta,
        realizadoPor.isAcceptableOrUnknown(
          data['realizado_por']!,
          _realizadoPorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_realizadoPorMeta);
    }
    if (data.containsKey('resultado')) {
      context.handle(
        _resultadoMeta,
        resultado.isAcceptableOrUnknown(data['resultado']!, _resultadoMeta),
      );
    }
    if (data.containsKey('mediciones')) {
      context.handle(
        _medicionesMeta,
        mediciones.isAcceptableOrUnknown(data['mediciones']!, _medicionesMeta),
      );
    }
    if (data.containsKey('observaciones')) {
      context.handle(
        _observacionesMeta,
        observaciones.isAcceptableOrUnknown(
          data['observaciones']!,
          _observacionesMeta,
        ),
      );
    }
    if (data.containsKey('anulado_por')) {
      context.handle(
        _anuladoPorMeta,
        anuladoPor.isAcceptableOrUnknown(data['anulado_por']!, _anuladoPorMeta),
      );
    }
    if (data.containsKey('motivo_anulacion')) {
      context.handle(
        _motivoAnulacionMeta,
        motivoAnulacion.isAcceptableOrUnknown(
          data['motivo_anulacion']!,
          _motivoAnulacionMeta,
        ),
      );
    }
    if (data.containsKey('segundos_registro')) {
      context.handle(
        _segundosRegistroMeta,
        segundosRegistro.isAcceptableOrUnknown(
          data['segundos_registro']!,
          _segundosRegistroMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Intervencione map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Intervencione(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      vehiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vehiculo_id'],
      )!,
      posicionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}posicion_id'],
      ),
      tareaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tarea_id'],
      ),
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      piezaSaleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pieza_sale_id'],
      ),
      piezaEntraId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pieza_entra_id'],
      ),
      km: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}km'],
      )!,
      realizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}realizado_en'],
      )!,
      realizadoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}realizado_por'],
      )!,
      resultado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resultado'],
      ),
      mediciones: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mediciones'],
      )!,
      observaciones: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observaciones'],
      ),
      anuladoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anulado_por'],
      ),
      motivoAnulacion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo_anulacion'],
      ),
      segundosRegistro: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}segundos_registro'],
      ),
    );
  }

  @override
  Intervenciones createAlias(String alias) {
    return Intervenciones(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Intervencione extends DataClass implements Insertable<Intervencione> {
  final String id;
  final String vehiculoId;
  final String? posicionId;
  final String? tareaId;
  final String tipo;
  final String? piezaSaleId;
  final String? piezaEntraId;
  final int km;
  final String realizadoEn;
  final String realizadoPor;
  final String? resultado;
  final String mediciones;
  final String? observaciones;
  final String? anuladoPor;
  final String? motivoAnulacion;
  final int? segundosRegistro;
  const Intervencione({
    required this.id,
    required this.vehiculoId,
    this.posicionId,
    this.tareaId,
    required this.tipo,
    this.piezaSaleId,
    this.piezaEntraId,
    required this.km,
    required this.realizadoEn,
    required this.realizadoPor,
    this.resultado,
    required this.mediciones,
    this.observaciones,
    this.anuladoPor,
    this.motivoAnulacion,
    this.segundosRegistro,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['vehiculo_id'] = Variable<String>(vehiculoId);
    if (!nullToAbsent || posicionId != null) {
      map['posicion_id'] = Variable<String>(posicionId);
    }
    if (!nullToAbsent || tareaId != null) {
      map['tarea_id'] = Variable<String>(tareaId);
    }
    map['tipo'] = Variable<String>(tipo);
    if (!nullToAbsent || piezaSaleId != null) {
      map['pieza_sale_id'] = Variable<String>(piezaSaleId);
    }
    if (!nullToAbsent || piezaEntraId != null) {
      map['pieza_entra_id'] = Variable<String>(piezaEntraId);
    }
    map['km'] = Variable<int>(km);
    map['realizado_en'] = Variable<String>(realizadoEn);
    map['realizado_por'] = Variable<String>(realizadoPor);
    if (!nullToAbsent || resultado != null) {
      map['resultado'] = Variable<String>(resultado);
    }
    map['mediciones'] = Variable<String>(mediciones);
    if (!nullToAbsent || observaciones != null) {
      map['observaciones'] = Variable<String>(observaciones);
    }
    if (!nullToAbsent || anuladoPor != null) {
      map['anulado_por'] = Variable<String>(anuladoPor);
    }
    if (!nullToAbsent || motivoAnulacion != null) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion);
    }
    if (!nullToAbsent || segundosRegistro != null) {
      map['segundos_registro'] = Variable<int>(segundosRegistro);
    }
    return map;
  }

  IntervencionesCompanion toCompanion(bool nullToAbsent) {
    return IntervencionesCompanion(
      id: Value(id),
      vehiculoId: Value(vehiculoId),
      posicionId: posicionId == null && nullToAbsent
          ? const Value.absent()
          : Value(posicionId),
      tareaId: tareaId == null && nullToAbsent
          ? const Value.absent()
          : Value(tareaId),
      tipo: Value(tipo),
      piezaSaleId: piezaSaleId == null && nullToAbsent
          ? const Value.absent()
          : Value(piezaSaleId),
      piezaEntraId: piezaEntraId == null && nullToAbsent
          ? const Value.absent()
          : Value(piezaEntraId),
      km: Value(km),
      realizadoEn: Value(realizadoEn),
      realizadoPor: Value(realizadoPor),
      resultado: resultado == null && nullToAbsent
          ? const Value.absent()
          : Value(resultado),
      mediciones: Value(mediciones),
      observaciones: observaciones == null && nullToAbsent
          ? const Value.absent()
          : Value(observaciones),
      anuladoPor: anuladoPor == null && nullToAbsent
          ? const Value.absent()
          : Value(anuladoPor),
      motivoAnulacion: motivoAnulacion == null && nullToAbsent
          ? const Value.absent()
          : Value(motivoAnulacion),
      segundosRegistro: segundosRegistro == null && nullToAbsent
          ? const Value.absent()
          : Value(segundosRegistro),
    );
  }

  factory Intervencione.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Intervencione(
      id: serializer.fromJson<String>(json['id']),
      vehiculoId: serializer.fromJson<String>(json['vehiculo_id']),
      posicionId: serializer.fromJson<String?>(json['posicion_id']),
      tareaId: serializer.fromJson<String?>(json['tarea_id']),
      tipo: serializer.fromJson<String>(json['tipo']),
      piezaSaleId: serializer.fromJson<String?>(json['pieza_sale_id']),
      piezaEntraId: serializer.fromJson<String?>(json['pieza_entra_id']),
      km: serializer.fromJson<int>(json['km']),
      realizadoEn: serializer.fromJson<String>(json['realizado_en']),
      realizadoPor: serializer.fromJson<String>(json['realizado_por']),
      resultado: serializer.fromJson<String?>(json['resultado']),
      mediciones: serializer.fromJson<String>(json['mediciones']),
      observaciones: serializer.fromJson<String?>(json['observaciones']),
      anuladoPor: serializer.fromJson<String?>(json['anulado_por']),
      motivoAnulacion: serializer.fromJson<String?>(json['motivo_anulacion']),
      segundosRegistro: serializer.fromJson<int?>(json['segundos_registro']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'vehiculo_id': serializer.toJson<String>(vehiculoId),
      'posicion_id': serializer.toJson<String?>(posicionId),
      'tarea_id': serializer.toJson<String?>(tareaId),
      'tipo': serializer.toJson<String>(tipo),
      'pieza_sale_id': serializer.toJson<String?>(piezaSaleId),
      'pieza_entra_id': serializer.toJson<String?>(piezaEntraId),
      'km': serializer.toJson<int>(km),
      'realizado_en': serializer.toJson<String>(realizadoEn),
      'realizado_por': serializer.toJson<String>(realizadoPor),
      'resultado': serializer.toJson<String?>(resultado),
      'mediciones': serializer.toJson<String>(mediciones),
      'observaciones': serializer.toJson<String?>(observaciones),
      'anulado_por': serializer.toJson<String?>(anuladoPor),
      'motivo_anulacion': serializer.toJson<String?>(motivoAnulacion),
      'segundos_registro': serializer.toJson<int?>(segundosRegistro),
    };
  }

  Intervencione copyWith({
    String? id,
    String? vehiculoId,
    Value<String?> posicionId = const Value.absent(),
    Value<String?> tareaId = const Value.absent(),
    String? tipo,
    Value<String?> piezaSaleId = const Value.absent(),
    Value<String?> piezaEntraId = const Value.absent(),
    int? km,
    String? realizadoEn,
    String? realizadoPor,
    Value<String?> resultado = const Value.absent(),
    String? mediciones,
    Value<String?> observaciones = const Value.absent(),
    Value<String?> anuladoPor = const Value.absent(),
    Value<String?> motivoAnulacion = const Value.absent(),
    Value<int?> segundosRegistro = const Value.absent(),
  }) => Intervencione(
    id: id ?? this.id,
    vehiculoId: vehiculoId ?? this.vehiculoId,
    posicionId: posicionId.present ? posicionId.value : this.posicionId,
    tareaId: tareaId.present ? tareaId.value : this.tareaId,
    tipo: tipo ?? this.tipo,
    piezaSaleId: piezaSaleId.present ? piezaSaleId.value : this.piezaSaleId,
    piezaEntraId: piezaEntraId.present ? piezaEntraId.value : this.piezaEntraId,
    km: km ?? this.km,
    realizadoEn: realizadoEn ?? this.realizadoEn,
    realizadoPor: realizadoPor ?? this.realizadoPor,
    resultado: resultado.present ? resultado.value : this.resultado,
    mediciones: mediciones ?? this.mediciones,
    observaciones: observaciones.present
        ? observaciones.value
        : this.observaciones,
    anuladoPor: anuladoPor.present ? anuladoPor.value : this.anuladoPor,
    motivoAnulacion: motivoAnulacion.present
        ? motivoAnulacion.value
        : this.motivoAnulacion,
    segundosRegistro: segundosRegistro.present
        ? segundosRegistro.value
        : this.segundosRegistro,
  );
  Intervencione copyWithCompanion(IntervencionesCompanion data) {
    return Intervencione(
      id: data.id.present ? data.id.value : this.id,
      vehiculoId: data.vehiculoId.present
          ? data.vehiculoId.value
          : this.vehiculoId,
      posicionId: data.posicionId.present
          ? data.posicionId.value
          : this.posicionId,
      tareaId: data.tareaId.present ? data.tareaId.value : this.tareaId,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      piezaSaleId: data.piezaSaleId.present
          ? data.piezaSaleId.value
          : this.piezaSaleId,
      piezaEntraId: data.piezaEntraId.present
          ? data.piezaEntraId.value
          : this.piezaEntraId,
      km: data.km.present ? data.km.value : this.km,
      realizadoEn: data.realizadoEn.present
          ? data.realizadoEn.value
          : this.realizadoEn,
      realizadoPor: data.realizadoPor.present
          ? data.realizadoPor.value
          : this.realizadoPor,
      resultado: data.resultado.present ? data.resultado.value : this.resultado,
      mediciones: data.mediciones.present
          ? data.mediciones.value
          : this.mediciones,
      observaciones: data.observaciones.present
          ? data.observaciones.value
          : this.observaciones,
      anuladoPor: data.anuladoPor.present
          ? data.anuladoPor.value
          : this.anuladoPor,
      motivoAnulacion: data.motivoAnulacion.present
          ? data.motivoAnulacion.value
          : this.motivoAnulacion,
      segundosRegistro: data.segundosRegistro.present
          ? data.segundosRegistro.value
          : this.segundosRegistro,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Intervencione(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('posicionId: $posicionId, ')
          ..write('tareaId: $tareaId, ')
          ..write('tipo: $tipo, ')
          ..write('piezaSaleId: $piezaSaleId, ')
          ..write('piezaEntraId: $piezaEntraId, ')
          ..write('km: $km, ')
          ..write('realizadoEn: $realizadoEn, ')
          ..write('realizadoPor: $realizadoPor, ')
          ..write('resultado: $resultado, ')
          ..write('mediciones: $mediciones, ')
          ..write('observaciones: $observaciones, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion, ')
          ..write('segundosRegistro: $segundosRegistro')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehiculoId,
    posicionId,
    tareaId,
    tipo,
    piezaSaleId,
    piezaEntraId,
    km,
    realizadoEn,
    realizadoPor,
    resultado,
    mediciones,
    observaciones,
    anuladoPor,
    motivoAnulacion,
    segundosRegistro,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Intervencione &&
          other.id == this.id &&
          other.vehiculoId == this.vehiculoId &&
          other.posicionId == this.posicionId &&
          other.tareaId == this.tareaId &&
          other.tipo == this.tipo &&
          other.piezaSaleId == this.piezaSaleId &&
          other.piezaEntraId == this.piezaEntraId &&
          other.km == this.km &&
          other.realizadoEn == this.realizadoEn &&
          other.realizadoPor == this.realizadoPor &&
          other.resultado == this.resultado &&
          other.mediciones == this.mediciones &&
          other.observaciones == this.observaciones &&
          other.anuladoPor == this.anuladoPor &&
          other.motivoAnulacion == this.motivoAnulacion &&
          other.segundosRegistro == this.segundosRegistro);
}

class IntervencionesCompanion extends UpdateCompanion<Intervencione> {
  final Value<String> id;
  final Value<String> vehiculoId;
  final Value<String?> posicionId;
  final Value<String?> tareaId;
  final Value<String> tipo;
  final Value<String?> piezaSaleId;
  final Value<String?> piezaEntraId;
  final Value<int> km;
  final Value<String> realizadoEn;
  final Value<String> realizadoPor;
  final Value<String?> resultado;
  final Value<String> mediciones;
  final Value<String?> observaciones;
  final Value<String?> anuladoPor;
  final Value<String?> motivoAnulacion;
  final Value<int?> segundosRegistro;
  final Value<int> rowid;
  const IntervencionesCompanion({
    this.id = const Value.absent(),
    this.vehiculoId = const Value.absent(),
    this.posicionId = const Value.absent(),
    this.tareaId = const Value.absent(),
    this.tipo = const Value.absent(),
    this.piezaSaleId = const Value.absent(),
    this.piezaEntraId = const Value.absent(),
    this.km = const Value.absent(),
    this.realizadoEn = const Value.absent(),
    this.realizadoPor = const Value.absent(),
    this.resultado = const Value.absent(),
    this.mediciones = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.segundosRegistro = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IntervencionesCompanion.insert({
    required String id,
    required String vehiculoId,
    this.posicionId = const Value.absent(),
    this.tareaId = const Value.absent(),
    required String tipo,
    this.piezaSaleId = const Value.absent(),
    this.piezaEntraId = const Value.absent(),
    required int km,
    required String realizadoEn,
    required String realizadoPor,
    this.resultado = const Value.absent(),
    this.mediciones = const Value.absent(),
    this.observaciones = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.segundosRegistro = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       vehiculoId = Value(vehiculoId),
       tipo = Value(tipo),
       km = Value(km),
       realizadoEn = Value(realizadoEn),
       realizadoPor = Value(realizadoPor);
  static Insertable<Intervencione> custom({
    Expression<String>? id,
    Expression<String>? vehiculoId,
    Expression<String>? posicionId,
    Expression<String>? tareaId,
    Expression<String>? tipo,
    Expression<String>? piezaSaleId,
    Expression<String>? piezaEntraId,
    Expression<int>? km,
    Expression<String>? realizadoEn,
    Expression<String>? realizadoPor,
    Expression<String>? resultado,
    Expression<String>? mediciones,
    Expression<String>? observaciones,
    Expression<String>? anuladoPor,
    Expression<String>? motivoAnulacion,
    Expression<int>? segundosRegistro,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehiculoId != null) 'vehiculo_id': vehiculoId,
      if (posicionId != null) 'posicion_id': posicionId,
      if (tareaId != null) 'tarea_id': tareaId,
      if (tipo != null) 'tipo': tipo,
      if (piezaSaleId != null) 'pieza_sale_id': piezaSaleId,
      if (piezaEntraId != null) 'pieza_entra_id': piezaEntraId,
      if (km != null) 'km': km,
      if (realizadoEn != null) 'realizado_en': realizadoEn,
      if (realizadoPor != null) 'realizado_por': realizadoPor,
      if (resultado != null) 'resultado': resultado,
      if (mediciones != null) 'mediciones': mediciones,
      if (observaciones != null) 'observaciones': observaciones,
      if (anuladoPor != null) 'anulado_por': anuladoPor,
      if (motivoAnulacion != null) 'motivo_anulacion': motivoAnulacion,
      if (segundosRegistro != null) 'segundos_registro': segundosRegistro,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IntervencionesCompanion copyWith({
    Value<String>? id,
    Value<String>? vehiculoId,
    Value<String?>? posicionId,
    Value<String?>? tareaId,
    Value<String>? tipo,
    Value<String?>? piezaSaleId,
    Value<String?>? piezaEntraId,
    Value<int>? km,
    Value<String>? realizadoEn,
    Value<String>? realizadoPor,
    Value<String?>? resultado,
    Value<String>? mediciones,
    Value<String?>? observaciones,
    Value<String?>? anuladoPor,
    Value<String?>? motivoAnulacion,
    Value<int?>? segundosRegistro,
    Value<int>? rowid,
  }) {
    return IntervencionesCompanion(
      id: id ?? this.id,
      vehiculoId: vehiculoId ?? this.vehiculoId,
      posicionId: posicionId ?? this.posicionId,
      tareaId: tareaId ?? this.tareaId,
      tipo: tipo ?? this.tipo,
      piezaSaleId: piezaSaleId ?? this.piezaSaleId,
      piezaEntraId: piezaEntraId ?? this.piezaEntraId,
      km: km ?? this.km,
      realizadoEn: realizadoEn ?? this.realizadoEn,
      realizadoPor: realizadoPor ?? this.realizadoPor,
      resultado: resultado ?? this.resultado,
      mediciones: mediciones ?? this.mediciones,
      observaciones: observaciones ?? this.observaciones,
      anuladoPor: anuladoPor ?? this.anuladoPor,
      motivoAnulacion: motivoAnulacion ?? this.motivoAnulacion,
      segundosRegistro: segundosRegistro ?? this.segundosRegistro,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (vehiculoId.present) {
      map['vehiculo_id'] = Variable<String>(vehiculoId.value);
    }
    if (posicionId.present) {
      map['posicion_id'] = Variable<String>(posicionId.value);
    }
    if (tareaId.present) {
      map['tarea_id'] = Variable<String>(tareaId.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (piezaSaleId.present) {
      map['pieza_sale_id'] = Variable<String>(piezaSaleId.value);
    }
    if (piezaEntraId.present) {
      map['pieza_entra_id'] = Variable<String>(piezaEntraId.value);
    }
    if (km.present) {
      map['km'] = Variable<int>(km.value);
    }
    if (realizadoEn.present) {
      map['realizado_en'] = Variable<String>(realizadoEn.value);
    }
    if (realizadoPor.present) {
      map['realizado_por'] = Variable<String>(realizadoPor.value);
    }
    if (resultado.present) {
      map['resultado'] = Variable<String>(resultado.value);
    }
    if (mediciones.present) {
      map['mediciones'] = Variable<String>(mediciones.value);
    }
    if (observaciones.present) {
      map['observaciones'] = Variable<String>(observaciones.value);
    }
    if (anuladoPor.present) {
      map['anulado_por'] = Variable<String>(anuladoPor.value);
    }
    if (motivoAnulacion.present) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion.value);
    }
    if (segundosRegistro.present) {
      map['segundos_registro'] = Variable<int>(segundosRegistro.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IntervencionesCompanion(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('posicionId: $posicionId, ')
          ..write('tareaId: $tareaId, ')
          ..write('tipo: $tipo, ')
          ..write('piezaSaleId: $piezaSaleId, ')
          ..write('piezaEntraId: $piezaEntraId, ')
          ..write('km: $km, ')
          ..write('realizadoEn: $realizadoEn, ')
          ..write('realizadoPor: $realizadoPor, ')
          ..write('resultado: $resultado, ')
          ..write('mediciones: $mediciones, ')
          ..write('observaciones: $observaciones, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion, ')
          ..write('segundosRegistro: $segundosRegistro, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Novedades extends Table with TableInfo<Novedades, Novedade> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Novedades(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _vehiculoIdMeta = const VerificationMeta(
    'vehiculoId',
  );
  late final GeneratedColumn<String> vehiculoId = GeneratedColumn<String>(
    'vehiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _posicionIdMeta = const VerificationMeta(
    'posicionId',
  );
  late final GeneratedColumn<String> posicionId = GeneratedColumn<String>(
    'posicion_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _descripcionMeta = const VerificationMeta(
    'descripcion',
  );
  late final GeneratedColumn<String> descripcion = GeneratedColumn<String>(
    'descripcion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _kmMeta = const VerificationMeta('km');
  late final GeneratedColumn<int> km = GeneratedColumn<int>(
    'km',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _reportadoEnMeta = const VerificationMeta(
    'reportadoEn',
  );
  late final GeneratedColumn<String> reportadoEn = GeneratedColumn<String>(
    'reportado_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _reportadoPorMeta = const VerificationMeta(
    'reportadoPor',
  );
  late final GeneratedColumn<String> reportadoPor = GeneratedColumn<String>(
    'reportado_por',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'abierta\'',
    defaultValue: const CustomExpression('\'abierta\''),
  );
  static const VerificationMeta _cerradaPorIntervencionMeta =
      const VerificationMeta('cerradaPorIntervencion');
  late final GeneratedColumn<String> cerradaPorIntervencion =
      GeneratedColumn<String>(
        'cerrada_por_intervencion',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _segundosRegistroMeta = const VerificationMeta(
    'segundosRegistro',
  );
  late final GeneratedColumn<int> segundosRegistro = GeneratedColumn<int>(
    'segundos_registro',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehiculoId,
    posicionId,
    descripcion,
    km,
    reportadoEn,
    reportadoPor,
    estado,
    cerradaPorIntervencion,
    segundosRegistro,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'novedades';
  @override
  VerificationContext validateIntegrity(
    Insertable<Novedade> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('vehiculo_id')) {
      context.handle(
        _vehiculoIdMeta,
        vehiculoId.isAcceptableOrUnknown(data['vehiculo_id']!, _vehiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehiculoIdMeta);
    }
    if (data.containsKey('posicion_id')) {
      context.handle(
        _posicionIdMeta,
        posicionId.isAcceptableOrUnknown(data['posicion_id']!, _posicionIdMeta),
      );
    }
    if (data.containsKey('descripcion')) {
      context.handle(
        _descripcionMeta,
        descripcion.isAcceptableOrUnknown(
          data['descripcion']!,
          _descripcionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descripcionMeta);
    }
    if (data.containsKey('km')) {
      context.handle(_kmMeta, km.isAcceptableOrUnknown(data['km']!, _kmMeta));
    }
    if (data.containsKey('reportado_en')) {
      context.handle(
        _reportadoEnMeta,
        reportadoEn.isAcceptableOrUnknown(
          data['reportado_en']!,
          _reportadoEnMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reportadoEnMeta);
    }
    if (data.containsKey('reportado_por')) {
      context.handle(
        _reportadoPorMeta,
        reportadoPor.isAcceptableOrUnknown(
          data['reportado_por']!,
          _reportadoPorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reportadoPorMeta);
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    }
    if (data.containsKey('cerrada_por_intervencion')) {
      context.handle(
        _cerradaPorIntervencionMeta,
        cerradaPorIntervencion.isAcceptableOrUnknown(
          data['cerrada_por_intervencion']!,
          _cerradaPorIntervencionMeta,
        ),
      );
    }
    if (data.containsKey('segundos_registro')) {
      context.handle(
        _segundosRegistroMeta,
        segundosRegistro.isAcceptableOrUnknown(
          data['segundos_registro']!,
          _segundosRegistroMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Novedade map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Novedade(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      vehiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vehiculo_id'],
      )!,
      posicionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}posicion_id'],
      ),
      descripcion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descripcion'],
      )!,
      km: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}km'],
      ),
      reportadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reportado_en'],
      )!,
      reportadoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reportado_por'],
      )!,
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
      cerradaPorIntervencion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cerrada_por_intervencion'],
      ),
      segundosRegistro: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}segundos_registro'],
      ),
    );
  }

  @override
  Novedades createAlias(String alias) {
    return Novedades(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Novedade extends DataClass implements Insertable<Novedade> {
  final String id;
  final String vehiculoId;
  final String? posicionId;
  final String descripcion;
  final int? km;
  final String reportadoEn;
  final String reportadoPor;
  final String estado;
  final String? cerradaPorIntervencion;
  final int? segundosRegistro;
  const Novedade({
    required this.id,
    required this.vehiculoId,
    this.posicionId,
    required this.descripcion,
    this.km,
    required this.reportadoEn,
    required this.reportadoPor,
    required this.estado,
    this.cerradaPorIntervencion,
    this.segundosRegistro,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['vehiculo_id'] = Variable<String>(vehiculoId);
    if (!nullToAbsent || posicionId != null) {
      map['posicion_id'] = Variable<String>(posicionId);
    }
    map['descripcion'] = Variable<String>(descripcion);
    if (!nullToAbsent || km != null) {
      map['km'] = Variable<int>(km);
    }
    map['reportado_en'] = Variable<String>(reportadoEn);
    map['reportado_por'] = Variable<String>(reportadoPor);
    map['estado'] = Variable<String>(estado);
    if (!nullToAbsent || cerradaPorIntervencion != null) {
      map['cerrada_por_intervencion'] = Variable<String>(
        cerradaPorIntervencion,
      );
    }
    if (!nullToAbsent || segundosRegistro != null) {
      map['segundos_registro'] = Variable<int>(segundosRegistro);
    }
    return map;
  }

  NovedadesCompanion toCompanion(bool nullToAbsent) {
    return NovedadesCompanion(
      id: Value(id),
      vehiculoId: Value(vehiculoId),
      posicionId: posicionId == null && nullToAbsent
          ? const Value.absent()
          : Value(posicionId),
      descripcion: Value(descripcion),
      km: km == null && nullToAbsent ? const Value.absent() : Value(km),
      reportadoEn: Value(reportadoEn),
      reportadoPor: Value(reportadoPor),
      estado: Value(estado),
      cerradaPorIntervencion: cerradaPorIntervencion == null && nullToAbsent
          ? const Value.absent()
          : Value(cerradaPorIntervencion),
      segundosRegistro: segundosRegistro == null && nullToAbsent
          ? const Value.absent()
          : Value(segundosRegistro),
    );
  }

  factory Novedade.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Novedade(
      id: serializer.fromJson<String>(json['id']),
      vehiculoId: serializer.fromJson<String>(json['vehiculo_id']),
      posicionId: serializer.fromJson<String?>(json['posicion_id']),
      descripcion: serializer.fromJson<String>(json['descripcion']),
      km: serializer.fromJson<int?>(json['km']),
      reportadoEn: serializer.fromJson<String>(json['reportado_en']),
      reportadoPor: serializer.fromJson<String>(json['reportado_por']),
      estado: serializer.fromJson<String>(json['estado']),
      cerradaPorIntervencion: serializer.fromJson<String?>(
        json['cerrada_por_intervencion'],
      ),
      segundosRegistro: serializer.fromJson<int?>(json['segundos_registro']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'vehiculo_id': serializer.toJson<String>(vehiculoId),
      'posicion_id': serializer.toJson<String?>(posicionId),
      'descripcion': serializer.toJson<String>(descripcion),
      'km': serializer.toJson<int?>(km),
      'reportado_en': serializer.toJson<String>(reportadoEn),
      'reportado_por': serializer.toJson<String>(reportadoPor),
      'estado': serializer.toJson<String>(estado),
      'cerrada_por_intervencion': serializer.toJson<String?>(
        cerradaPorIntervencion,
      ),
      'segundos_registro': serializer.toJson<int?>(segundosRegistro),
    };
  }

  Novedade copyWith({
    String? id,
    String? vehiculoId,
    Value<String?> posicionId = const Value.absent(),
    String? descripcion,
    Value<int?> km = const Value.absent(),
    String? reportadoEn,
    String? reportadoPor,
    String? estado,
    Value<String?> cerradaPorIntervencion = const Value.absent(),
    Value<int?> segundosRegistro = const Value.absent(),
  }) => Novedade(
    id: id ?? this.id,
    vehiculoId: vehiculoId ?? this.vehiculoId,
    posicionId: posicionId.present ? posicionId.value : this.posicionId,
    descripcion: descripcion ?? this.descripcion,
    km: km.present ? km.value : this.km,
    reportadoEn: reportadoEn ?? this.reportadoEn,
    reportadoPor: reportadoPor ?? this.reportadoPor,
    estado: estado ?? this.estado,
    cerradaPorIntervencion: cerradaPorIntervencion.present
        ? cerradaPorIntervencion.value
        : this.cerradaPorIntervencion,
    segundosRegistro: segundosRegistro.present
        ? segundosRegistro.value
        : this.segundosRegistro,
  );
  Novedade copyWithCompanion(NovedadesCompanion data) {
    return Novedade(
      id: data.id.present ? data.id.value : this.id,
      vehiculoId: data.vehiculoId.present
          ? data.vehiculoId.value
          : this.vehiculoId,
      posicionId: data.posicionId.present
          ? data.posicionId.value
          : this.posicionId,
      descripcion: data.descripcion.present
          ? data.descripcion.value
          : this.descripcion,
      km: data.km.present ? data.km.value : this.km,
      reportadoEn: data.reportadoEn.present
          ? data.reportadoEn.value
          : this.reportadoEn,
      reportadoPor: data.reportadoPor.present
          ? data.reportadoPor.value
          : this.reportadoPor,
      estado: data.estado.present ? data.estado.value : this.estado,
      cerradaPorIntervencion: data.cerradaPorIntervencion.present
          ? data.cerradaPorIntervencion.value
          : this.cerradaPorIntervencion,
      segundosRegistro: data.segundosRegistro.present
          ? data.segundosRegistro.value
          : this.segundosRegistro,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Novedade(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('posicionId: $posicionId, ')
          ..write('descripcion: $descripcion, ')
          ..write('km: $km, ')
          ..write('reportadoEn: $reportadoEn, ')
          ..write('reportadoPor: $reportadoPor, ')
          ..write('estado: $estado, ')
          ..write('cerradaPorIntervencion: $cerradaPorIntervencion, ')
          ..write('segundosRegistro: $segundosRegistro')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehiculoId,
    posicionId,
    descripcion,
    km,
    reportadoEn,
    reportadoPor,
    estado,
    cerradaPorIntervencion,
    segundosRegistro,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Novedade &&
          other.id == this.id &&
          other.vehiculoId == this.vehiculoId &&
          other.posicionId == this.posicionId &&
          other.descripcion == this.descripcion &&
          other.km == this.km &&
          other.reportadoEn == this.reportadoEn &&
          other.reportadoPor == this.reportadoPor &&
          other.estado == this.estado &&
          other.cerradaPorIntervencion == this.cerradaPorIntervencion &&
          other.segundosRegistro == this.segundosRegistro);
}

class NovedadesCompanion extends UpdateCompanion<Novedade> {
  final Value<String> id;
  final Value<String> vehiculoId;
  final Value<String?> posicionId;
  final Value<String> descripcion;
  final Value<int?> km;
  final Value<String> reportadoEn;
  final Value<String> reportadoPor;
  final Value<String> estado;
  final Value<String?> cerradaPorIntervencion;
  final Value<int?> segundosRegistro;
  final Value<int> rowid;
  const NovedadesCompanion({
    this.id = const Value.absent(),
    this.vehiculoId = const Value.absent(),
    this.posicionId = const Value.absent(),
    this.descripcion = const Value.absent(),
    this.km = const Value.absent(),
    this.reportadoEn = const Value.absent(),
    this.reportadoPor = const Value.absent(),
    this.estado = const Value.absent(),
    this.cerradaPorIntervencion = const Value.absent(),
    this.segundosRegistro = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NovedadesCompanion.insert({
    required String id,
    required String vehiculoId,
    this.posicionId = const Value.absent(),
    required String descripcion,
    this.km = const Value.absent(),
    required String reportadoEn,
    required String reportadoPor,
    this.estado = const Value.absent(),
    this.cerradaPorIntervencion = const Value.absent(),
    this.segundosRegistro = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       vehiculoId = Value(vehiculoId),
       descripcion = Value(descripcion),
       reportadoEn = Value(reportadoEn),
       reportadoPor = Value(reportadoPor);
  static Insertable<Novedade> custom({
    Expression<String>? id,
    Expression<String>? vehiculoId,
    Expression<String>? posicionId,
    Expression<String>? descripcion,
    Expression<int>? km,
    Expression<String>? reportadoEn,
    Expression<String>? reportadoPor,
    Expression<String>? estado,
    Expression<String>? cerradaPorIntervencion,
    Expression<int>? segundosRegistro,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehiculoId != null) 'vehiculo_id': vehiculoId,
      if (posicionId != null) 'posicion_id': posicionId,
      if (descripcion != null) 'descripcion': descripcion,
      if (km != null) 'km': km,
      if (reportadoEn != null) 'reportado_en': reportadoEn,
      if (reportadoPor != null) 'reportado_por': reportadoPor,
      if (estado != null) 'estado': estado,
      if (cerradaPorIntervencion != null)
        'cerrada_por_intervencion': cerradaPorIntervencion,
      if (segundosRegistro != null) 'segundos_registro': segundosRegistro,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NovedadesCompanion copyWith({
    Value<String>? id,
    Value<String>? vehiculoId,
    Value<String?>? posicionId,
    Value<String>? descripcion,
    Value<int?>? km,
    Value<String>? reportadoEn,
    Value<String>? reportadoPor,
    Value<String>? estado,
    Value<String?>? cerradaPorIntervencion,
    Value<int?>? segundosRegistro,
    Value<int>? rowid,
  }) {
    return NovedadesCompanion(
      id: id ?? this.id,
      vehiculoId: vehiculoId ?? this.vehiculoId,
      posicionId: posicionId ?? this.posicionId,
      descripcion: descripcion ?? this.descripcion,
      km: km ?? this.km,
      reportadoEn: reportadoEn ?? this.reportadoEn,
      reportadoPor: reportadoPor ?? this.reportadoPor,
      estado: estado ?? this.estado,
      cerradaPorIntervencion:
          cerradaPorIntervencion ?? this.cerradaPorIntervencion,
      segundosRegistro: segundosRegistro ?? this.segundosRegistro,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (vehiculoId.present) {
      map['vehiculo_id'] = Variable<String>(vehiculoId.value);
    }
    if (posicionId.present) {
      map['posicion_id'] = Variable<String>(posicionId.value);
    }
    if (descripcion.present) {
      map['descripcion'] = Variable<String>(descripcion.value);
    }
    if (km.present) {
      map['km'] = Variable<int>(km.value);
    }
    if (reportadoEn.present) {
      map['reportado_en'] = Variable<String>(reportadoEn.value);
    }
    if (reportadoPor.present) {
      map['reportado_por'] = Variable<String>(reportadoPor.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (cerradaPorIntervencion.present) {
      map['cerrada_por_intervencion'] = Variable<String>(
        cerradaPorIntervencion.value,
      );
    }
    if (segundosRegistro.present) {
      map['segundos_registro'] = Variable<int>(segundosRegistro.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NovedadesCompanion(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('posicionId: $posicionId, ')
          ..write('descripcion: $descripcion, ')
          ..write('km: $km, ')
          ..write('reportadoEn: $reportadoEn, ')
          ..write('reportadoPor: $reportadoPor, ')
          ..write('estado: $estado, ')
          ..write('cerradaPorIntervencion: $cerradaPorIntervencion, ')
          ..write('segundosRegistro: $segundosRegistro, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Fotos extends Table with TableInfo<Fotos, Foto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Fotos(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _intervencionIdMeta = const VerificationMeta(
    'intervencionId',
  );
  late final GeneratedColumn<String> intervencionId = GeneratedColumn<String>(
    'intervencion_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _novedadIdMeta = const VerificationMeta(
    'novedadId',
  );
  late final GeneratedColumn<String> novedadId = GeneratedColumn<String>(
    'novedad_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _rutaMeta = const VerificationMeta('ruta');
  late final GeneratedColumn<String> ruta = GeneratedColumn<String>(
    'ruta',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  late final GeneratedColumn<int> bytes = GeneratedColumn<int>(
    'bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _subidaMeta = const VerificationMeta('subida');
  late final GeneratedColumn<bool> subida = GeneratedColumn<bool>(
    'subida',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _tomadaEnMeta = const VerificationMeta(
    'tomadaEn',
  );
  late final GeneratedColumn<String> tomadaEn = GeneratedColumn<String>(
    'tomada_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    intervencionId,
    novedadId,
    ruta,
    bytes,
    subida,
    tomadaEn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fotos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Foto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('intervencion_id')) {
      context.handle(
        _intervencionIdMeta,
        intervencionId.isAcceptableOrUnknown(
          data['intervencion_id']!,
          _intervencionIdMeta,
        ),
      );
    }
    if (data.containsKey('novedad_id')) {
      context.handle(
        _novedadIdMeta,
        novedadId.isAcceptableOrUnknown(data['novedad_id']!, _novedadIdMeta),
      );
    }
    if (data.containsKey('ruta')) {
      context.handle(
        _rutaMeta,
        ruta.isAcceptableOrUnknown(data['ruta']!, _rutaMeta),
      );
    } else if (isInserting) {
      context.missing(_rutaMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    }
    if (data.containsKey('subida')) {
      context.handle(
        _subidaMeta,
        subida.isAcceptableOrUnknown(data['subida']!, _subidaMeta),
      );
    }
    if (data.containsKey('tomada_en')) {
      context.handle(
        _tomadaEnMeta,
        tomadaEn.isAcceptableOrUnknown(data['tomada_en']!, _tomadaEnMeta),
      );
    } else if (isInserting) {
      context.missing(_tomadaEnMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Foto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Foto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      intervencionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}intervencion_id'],
      ),
      novedadId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}novedad_id'],
      ),
      ruta: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ruta'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes'],
      ),
      subida: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}subida'],
      )!,
      tomadaEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tomada_en'],
      )!,
    );
  }

  @override
  Fotos createAlias(String alias) {
    return Fotos(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Foto extends DataClass implements Insertable<Foto> {
  final String id;
  final String? intervencionId;
  final String? novedadId;
  final String ruta;
  final int? bytes;
  final bool subida;
  final String tomadaEn;
  const Foto({
    required this.id,
    this.intervencionId,
    this.novedadId,
    required this.ruta,
    this.bytes,
    required this.subida,
    required this.tomadaEn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || intervencionId != null) {
      map['intervencion_id'] = Variable<String>(intervencionId);
    }
    if (!nullToAbsent || novedadId != null) {
      map['novedad_id'] = Variable<String>(novedadId);
    }
    map['ruta'] = Variable<String>(ruta);
    if (!nullToAbsent || bytes != null) {
      map['bytes'] = Variable<int>(bytes);
    }
    map['subida'] = Variable<bool>(subida);
    map['tomada_en'] = Variable<String>(tomadaEn);
    return map;
  }

  FotosCompanion toCompanion(bool nullToAbsent) {
    return FotosCompanion(
      id: Value(id),
      intervencionId: intervencionId == null && nullToAbsent
          ? const Value.absent()
          : Value(intervencionId),
      novedadId: novedadId == null && nullToAbsent
          ? const Value.absent()
          : Value(novedadId),
      ruta: Value(ruta),
      bytes: bytes == null && nullToAbsent
          ? const Value.absent()
          : Value(bytes),
      subida: Value(subida),
      tomadaEn: Value(tomadaEn),
    );
  }

  factory Foto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Foto(
      id: serializer.fromJson<String>(json['id']),
      intervencionId: serializer.fromJson<String?>(json['intervencion_id']),
      novedadId: serializer.fromJson<String?>(json['novedad_id']),
      ruta: serializer.fromJson<String>(json['ruta']),
      bytes: serializer.fromJson<int?>(json['bytes']),
      subida: serializer.fromJson<bool>(json['subida']),
      tomadaEn: serializer.fromJson<String>(json['tomada_en']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'intervencion_id': serializer.toJson<String?>(intervencionId),
      'novedad_id': serializer.toJson<String?>(novedadId),
      'ruta': serializer.toJson<String>(ruta),
      'bytes': serializer.toJson<int?>(bytes),
      'subida': serializer.toJson<bool>(subida),
      'tomada_en': serializer.toJson<String>(tomadaEn),
    };
  }

  Foto copyWith({
    String? id,
    Value<String?> intervencionId = const Value.absent(),
    Value<String?> novedadId = const Value.absent(),
    String? ruta,
    Value<int?> bytes = const Value.absent(),
    bool? subida,
    String? tomadaEn,
  }) => Foto(
    id: id ?? this.id,
    intervencionId: intervencionId.present
        ? intervencionId.value
        : this.intervencionId,
    novedadId: novedadId.present ? novedadId.value : this.novedadId,
    ruta: ruta ?? this.ruta,
    bytes: bytes.present ? bytes.value : this.bytes,
    subida: subida ?? this.subida,
    tomadaEn: tomadaEn ?? this.tomadaEn,
  );
  Foto copyWithCompanion(FotosCompanion data) {
    return Foto(
      id: data.id.present ? data.id.value : this.id,
      intervencionId: data.intervencionId.present
          ? data.intervencionId.value
          : this.intervencionId,
      novedadId: data.novedadId.present ? data.novedadId.value : this.novedadId,
      ruta: data.ruta.present ? data.ruta.value : this.ruta,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      subida: data.subida.present ? data.subida.value : this.subida,
      tomadaEn: data.tomadaEn.present ? data.tomadaEn.value : this.tomadaEn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Foto(')
          ..write('id: $id, ')
          ..write('intervencionId: $intervencionId, ')
          ..write('novedadId: $novedadId, ')
          ..write('ruta: $ruta, ')
          ..write('bytes: $bytes, ')
          ..write('subida: $subida, ')
          ..write('tomadaEn: $tomadaEn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, intervencionId, novedadId, ruta, bytes, subida, tomadaEn);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Foto &&
          other.id == this.id &&
          other.intervencionId == this.intervencionId &&
          other.novedadId == this.novedadId &&
          other.ruta == this.ruta &&
          other.bytes == this.bytes &&
          other.subida == this.subida &&
          other.tomadaEn == this.tomadaEn);
}

class FotosCompanion extends UpdateCompanion<Foto> {
  final Value<String> id;
  final Value<String?> intervencionId;
  final Value<String?> novedadId;
  final Value<String> ruta;
  final Value<int?> bytes;
  final Value<bool> subida;
  final Value<String> tomadaEn;
  final Value<int> rowid;
  const FotosCompanion({
    this.id = const Value.absent(),
    this.intervencionId = const Value.absent(),
    this.novedadId = const Value.absent(),
    this.ruta = const Value.absent(),
    this.bytes = const Value.absent(),
    this.subida = const Value.absent(),
    this.tomadaEn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FotosCompanion.insert({
    required String id,
    this.intervencionId = const Value.absent(),
    this.novedadId = const Value.absent(),
    required String ruta,
    this.bytes = const Value.absent(),
    this.subida = const Value.absent(),
    required String tomadaEn,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ruta = Value(ruta),
       tomadaEn = Value(tomadaEn);
  static Insertable<Foto> custom({
    Expression<String>? id,
    Expression<String>? intervencionId,
    Expression<String>? novedadId,
    Expression<String>? ruta,
    Expression<int>? bytes,
    Expression<bool>? subida,
    Expression<String>? tomadaEn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (intervencionId != null) 'intervencion_id': intervencionId,
      if (novedadId != null) 'novedad_id': novedadId,
      if (ruta != null) 'ruta': ruta,
      if (bytes != null) 'bytes': bytes,
      if (subida != null) 'subida': subida,
      if (tomadaEn != null) 'tomada_en': tomadaEn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FotosCompanion copyWith({
    Value<String>? id,
    Value<String?>? intervencionId,
    Value<String?>? novedadId,
    Value<String>? ruta,
    Value<int?>? bytes,
    Value<bool>? subida,
    Value<String>? tomadaEn,
    Value<int>? rowid,
  }) {
    return FotosCompanion(
      id: id ?? this.id,
      intervencionId: intervencionId ?? this.intervencionId,
      novedadId: novedadId ?? this.novedadId,
      ruta: ruta ?? this.ruta,
      bytes: bytes ?? this.bytes,
      subida: subida ?? this.subida,
      tomadaEn: tomadaEn ?? this.tomadaEn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (intervencionId.present) {
      map['intervencion_id'] = Variable<String>(intervencionId.value);
    }
    if (novedadId.present) {
      map['novedad_id'] = Variable<String>(novedadId.value);
    }
    if (ruta.present) {
      map['ruta'] = Variable<String>(ruta.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<int>(bytes.value);
    }
    if (subida.present) {
      map['subida'] = Variable<bool>(subida.value);
    }
    if (tomadaEn.present) {
      map['tomada_en'] = Variable<String>(tomadaEn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FotosCompanion(')
          ..write('id: $id, ')
          ..write('intervencionId: $intervencionId, ')
          ..write('novedadId: $novedadId, ')
          ..write('ruta: $ruta, ')
          ..write('bytes: $bytes, ')
          ..write('subida: $subida, ')
          ..write('tomadaEn: $tomadaEn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Documentos extends Table with TableInfo<Documentos, Documento> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Documentos(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _vehiculoIdMeta = const VerificationMeta(
    'vehiculoId',
  );
  late final GeneratedColumn<String> vehiculoId = GeneratedColumn<String>(
    'vehiculo_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _usuarioIdMeta = const VerificationMeta(
    'usuarioId',
  );
  late final GeneratedColumn<String> usuarioId = GeneratedColumn<String>(
    'usuario_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _numeroMeta = const VerificationMeta('numero');
  late final GeneratedColumn<String> numero = GeneratedColumn<String>(
    'numero',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _entidadMeta = const VerificationMeta(
    'entidad',
  );
  late final GeneratedColumn<String> entidad = GeneratedColumn<String>(
    'entidad',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _venceMeta = const VerificationMeta('vence');
  late final GeneratedColumn<String> vence = GeneratedColumn<String>(
    'vence',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _activoMeta = const VerificationMeta('activo');
  late final GeneratedColumn<bool> activo = GeneratedColumn<bool>(
    'activo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehiculoId,
    usuarioId,
    tipo,
    nombre,
    numero,
    entidad,
    vence,
    activo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'documentos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Documento> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('vehiculo_id')) {
      context.handle(
        _vehiculoIdMeta,
        vehiculoId.isAcceptableOrUnknown(data['vehiculo_id']!, _vehiculoIdMeta),
      );
    }
    if (data.containsKey('usuario_id')) {
      context.handle(
        _usuarioIdMeta,
        usuarioId.isAcceptableOrUnknown(data['usuario_id']!, _usuarioIdMeta),
      );
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    }
    if (data.containsKey('numero')) {
      context.handle(
        _numeroMeta,
        numero.isAcceptableOrUnknown(data['numero']!, _numeroMeta),
      );
    }
    if (data.containsKey('entidad')) {
      context.handle(
        _entidadMeta,
        entidad.isAcceptableOrUnknown(data['entidad']!, _entidadMeta),
      );
    }
    if (data.containsKey('vence')) {
      context.handle(
        _venceMeta,
        vence.isAcceptableOrUnknown(data['vence']!, _venceMeta),
      );
    } else if (isInserting) {
      context.missing(_venceMeta);
    }
    if (data.containsKey('activo')) {
      context.handle(
        _activoMeta,
        activo.isAcceptableOrUnknown(data['activo']!, _activoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Documento map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Documento(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      vehiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vehiculo_id'],
      ),
      usuarioId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}usuario_id'],
      ),
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      ),
      numero: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numero'],
      ),
      entidad: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entidad'],
      ),
      vence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vence'],
      )!,
      activo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}activo'],
      )!,
    );
  }

  @override
  Documentos createAlias(String alias) {
    return Documentos(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Documento extends DataClass implements Insertable<Documento> {
  final String id;
  final String? vehiculoId;
  final String? usuarioId;
  final String tipo;
  final String? nombre;
  final String? numero;
  final String? entidad;
  final String vence;
  final bool activo;
  const Documento({
    required this.id,
    this.vehiculoId,
    this.usuarioId,
    required this.tipo,
    this.nombre,
    this.numero,
    this.entidad,
    required this.vence,
    required this.activo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || vehiculoId != null) {
      map['vehiculo_id'] = Variable<String>(vehiculoId);
    }
    if (!nullToAbsent || usuarioId != null) {
      map['usuario_id'] = Variable<String>(usuarioId);
    }
    map['tipo'] = Variable<String>(tipo);
    if (!nullToAbsent || nombre != null) {
      map['nombre'] = Variable<String>(nombre);
    }
    if (!nullToAbsent || numero != null) {
      map['numero'] = Variable<String>(numero);
    }
    if (!nullToAbsent || entidad != null) {
      map['entidad'] = Variable<String>(entidad);
    }
    map['vence'] = Variable<String>(vence);
    map['activo'] = Variable<bool>(activo);
    return map;
  }

  DocumentosCompanion toCompanion(bool nullToAbsent) {
    return DocumentosCompanion(
      id: Value(id),
      vehiculoId: vehiculoId == null && nullToAbsent
          ? const Value.absent()
          : Value(vehiculoId),
      usuarioId: usuarioId == null && nullToAbsent
          ? const Value.absent()
          : Value(usuarioId),
      tipo: Value(tipo),
      nombre: nombre == null && nullToAbsent
          ? const Value.absent()
          : Value(nombre),
      numero: numero == null && nullToAbsent
          ? const Value.absent()
          : Value(numero),
      entidad: entidad == null && nullToAbsent
          ? const Value.absent()
          : Value(entidad),
      vence: Value(vence),
      activo: Value(activo),
    );
  }

  factory Documento.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Documento(
      id: serializer.fromJson<String>(json['id']),
      vehiculoId: serializer.fromJson<String?>(json['vehiculo_id']),
      usuarioId: serializer.fromJson<String?>(json['usuario_id']),
      tipo: serializer.fromJson<String>(json['tipo']),
      nombre: serializer.fromJson<String?>(json['nombre']),
      numero: serializer.fromJson<String?>(json['numero']),
      entidad: serializer.fromJson<String?>(json['entidad']),
      vence: serializer.fromJson<String>(json['vence']),
      activo: serializer.fromJson<bool>(json['activo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'vehiculo_id': serializer.toJson<String?>(vehiculoId),
      'usuario_id': serializer.toJson<String?>(usuarioId),
      'tipo': serializer.toJson<String>(tipo),
      'nombre': serializer.toJson<String?>(nombre),
      'numero': serializer.toJson<String?>(numero),
      'entidad': serializer.toJson<String?>(entidad),
      'vence': serializer.toJson<String>(vence),
      'activo': serializer.toJson<bool>(activo),
    };
  }

  Documento copyWith({
    String? id,
    Value<String?> vehiculoId = const Value.absent(),
    Value<String?> usuarioId = const Value.absent(),
    String? tipo,
    Value<String?> nombre = const Value.absent(),
    Value<String?> numero = const Value.absent(),
    Value<String?> entidad = const Value.absent(),
    String? vence,
    bool? activo,
  }) => Documento(
    id: id ?? this.id,
    vehiculoId: vehiculoId.present ? vehiculoId.value : this.vehiculoId,
    usuarioId: usuarioId.present ? usuarioId.value : this.usuarioId,
    tipo: tipo ?? this.tipo,
    nombre: nombre.present ? nombre.value : this.nombre,
    numero: numero.present ? numero.value : this.numero,
    entidad: entidad.present ? entidad.value : this.entidad,
    vence: vence ?? this.vence,
    activo: activo ?? this.activo,
  );
  Documento copyWithCompanion(DocumentosCompanion data) {
    return Documento(
      id: data.id.present ? data.id.value : this.id,
      vehiculoId: data.vehiculoId.present
          ? data.vehiculoId.value
          : this.vehiculoId,
      usuarioId: data.usuarioId.present ? data.usuarioId.value : this.usuarioId,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      numero: data.numero.present ? data.numero.value : this.numero,
      entidad: data.entidad.present ? data.entidad.value : this.entidad,
      vence: data.vence.present ? data.vence.value : this.vence,
      activo: data.activo.present ? data.activo.value : this.activo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Documento(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('usuarioId: $usuarioId, ')
          ..write('tipo: $tipo, ')
          ..write('nombre: $nombre, ')
          ..write('numero: $numero, ')
          ..write('entidad: $entidad, ')
          ..write('vence: $vence, ')
          ..write('activo: $activo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehiculoId,
    usuarioId,
    tipo,
    nombre,
    numero,
    entidad,
    vence,
    activo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Documento &&
          other.id == this.id &&
          other.vehiculoId == this.vehiculoId &&
          other.usuarioId == this.usuarioId &&
          other.tipo == this.tipo &&
          other.nombre == this.nombre &&
          other.numero == this.numero &&
          other.entidad == this.entidad &&
          other.vence == this.vence &&
          other.activo == this.activo);
}

class DocumentosCompanion extends UpdateCompanion<Documento> {
  final Value<String> id;
  final Value<String?> vehiculoId;
  final Value<String?> usuarioId;
  final Value<String> tipo;
  final Value<String?> nombre;
  final Value<String?> numero;
  final Value<String?> entidad;
  final Value<String> vence;
  final Value<bool> activo;
  final Value<int> rowid;
  const DocumentosCompanion({
    this.id = const Value.absent(),
    this.vehiculoId = const Value.absent(),
    this.usuarioId = const Value.absent(),
    this.tipo = const Value.absent(),
    this.nombre = const Value.absent(),
    this.numero = const Value.absent(),
    this.entidad = const Value.absent(),
    this.vence = const Value.absent(),
    this.activo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DocumentosCompanion.insert({
    required String id,
    this.vehiculoId = const Value.absent(),
    this.usuarioId = const Value.absent(),
    required String tipo,
    this.nombre = const Value.absent(),
    this.numero = const Value.absent(),
    this.entidad = const Value.absent(),
    required String vence,
    this.activo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipo = Value(tipo),
       vence = Value(vence);
  static Insertable<Documento> custom({
    Expression<String>? id,
    Expression<String>? vehiculoId,
    Expression<String>? usuarioId,
    Expression<String>? tipo,
    Expression<String>? nombre,
    Expression<String>? numero,
    Expression<String>? entidad,
    Expression<String>? vence,
    Expression<bool>? activo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehiculoId != null) 'vehiculo_id': vehiculoId,
      if (usuarioId != null) 'usuario_id': usuarioId,
      if (tipo != null) 'tipo': tipo,
      if (nombre != null) 'nombre': nombre,
      if (numero != null) 'numero': numero,
      if (entidad != null) 'entidad': entidad,
      if (vence != null) 'vence': vence,
      if (activo != null) 'activo': activo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DocumentosCompanion copyWith({
    Value<String>? id,
    Value<String?>? vehiculoId,
    Value<String?>? usuarioId,
    Value<String>? tipo,
    Value<String?>? nombre,
    Value<String?>? numero,
    Value<String?>? entidad,
    Value<String>? vence,
    Value<bool>? activo,
    Value<int>? rowid,
  }) {
    return DocumentosCompanion(
      id: id ?? this.id,
      vehiculoId: vehiculoId ?? this.vehiculoId,
      usuarioId: usuarioId ?? this.usuarioId,
      tipo: tipo ?? this.tipo,
      nombre: nombre ?? this.nombre,
      numero: numero ?? this.numero,
      entidad: entidad ?? this.entidad,
      vence: vence ?? this.vence,
      activo: activo ?? this.activo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (vehiculoId.present) {
      map['vehiculo_id'] = Variable<String>(vehiculoId.value);
    }
    if (usuarioId.present) {
      map['usuario_id'] = Variable<String>(usuarioId.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (numero.present) {
      map['numero'] = Variable<String>(numero.value);
    }
    if (entidad.present) {
      map['entidad'] = Variable<String>(entidad.value);
    }
    if (vence.present) {
      map['vence'] = Variable<String>(vence.value);
    }
    if (activo.present) {
      map['activo'] = Variable<bool>(activo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DocumentosCompanion(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('usuarioId: $usuarioId, ')
          ..write('tipo: $tipo, ')
          ..write('nombre: $nombre, ')
          ..write('numero: $numero, ')
          ..write('entidad: $entidad, ')
          ..write('vence: $vence, ')
          ..write('activo: $activo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Solicitudes extends Table with TableInfo<Solicitudes, Solicitude> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Solicitudes(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _vehiculoIdMeta = const VerificationMeta(
    'vehiculoId',
  );
  late final GeneratedColumn<String> vehiculoId = GeneratedColumn<String>(
    'vehiculo_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _descripcionMeta = const VerificationMeta(
    'descripcion',
  );
  late final GeneratedColumn<String> descripcion = GeneratedColumn<String>(
    'descripcion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _cantidadMeta = const VerificationMeta(
    'cantidad',
  );
  late final GeneratedColumn<int> cantidad = GeneratedColumn<int>(
    'cantidad',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _valorCopMeta = const VerificationMeta(
    'valorCop',
  );
  late final GeneratedColumn<int> valorCop = GeneratedColumn<int>(
    'valor_cop',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'pendiente\'',
    defaultValue: const CustomExpression('\'pendiente\''),
  );
  static const VerificationMeta _pedidoPorMeta = const VerificationMeta(
    'pedidoPor',
  );
  late final GeneratedColumn<String> pedidoPor = GeneratedColumn<String>(
    'pedido_por',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _respondidaPorMeta = const VerificationMeta(
    'respondidaPor',
  );
  late final GeneratedColumn<String> respondidaPor = GeneratedColumn<String>(
    'respondida_por',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _respondidaEnMeta = const VerificationMeta(
    'respondidaEn',
  );
  late final GeneratedColumn<String> respondidaEn = GeneratedColumn<String>(
    'respondida_en',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _respuestaMeta = const VerificationMeta(
    'respuesta',
  );
  late final GeneratedColumn<String> respuesta = GeneratedColumn<String>(
    'respuesta',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _creadoEnMeta = const VerificationMeta(
    'creadoEn',
  );
  late final GeneratedColumn<String> creadoEn = GeneratedColumn<String>(
    'creado_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehiculoId,
    descripcion,
    cantidad,
    valorCop,
    estado,
    pedidoPor,
    respondidaPor,
    respondidaEn,
    respuesta,
    creadoEn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'solicitudes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Solicitude> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('vehiculo_id')) {
      context.handle(
        _vehiculoIdMeta,
        vehiculoId.isAcceptableOrUnknown(data['vehiculo_id']!, _vehiculoIdMeta),
      );
    }
    if (data.containsKey('descripcion')) {
      context.handle(
        _descripcionMeta,
        descripcion.isAcceptableOrUnknown(
          data['descripcion']!,
          _descripcionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descripcionMeta);
    }
    if (data.containsKey('cantidad')) {
      context.handle(
        _cantidadMeta,
        cantidad.isAcceptableOrUnknown(data['cantidad']!, _cantidadMeta),
      );
    }
    if (data.containsKey('valor_cop')) {
      context.handle(
        _valorCopMeta,
        valorCop.isAcceptableOrUnknown(data['valor_cop']!, _valorCopMeta),
      );
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    }
    if (data.containsKey('pedido_por')) {
      context.handle(
        _pedidoPorMeta,
        pedidoPor.isAcceptableOrUnknown(data['pedido_por']!, _pedidoPorMeta),
      );
    } else if (isInserting) {
      context.missing(_pedidoPorMeta);
    }
    if (data.containsKey('respondida_por')) {
      context.handle(
        _respondidaPorMeta,
        respondidaPor.isAcceptableOrUnknown(
          data['respondida_por']!,
          _respondidaPorMeta,
        ),
      );
    }
    if (data.containsKey('respondida_en')) {
      context.handle(
        _respondidaEnMeta,
        respondidaEn.isAcceptableOrUnknown(
          data['respondida_en']!,
          _respondidaEnMeta,
        ),
      );
    }
    if (data.containsKey('respuesta')) {
      context.handle(
        _respuestaMeta,
        respuesta.isAcceptableOrUnknown(data['respuesta']!, _respuestaMeta),
      );
    }
    if (data.containsKey('creado_en')) {
      context.handle(
        _creadoEnMeta,
        creadoEn.isAcceptableOrUnknown(data['creado_en']!, _creadoEnMeta),
      );
    } else if (isInserting) {
      context.missing(_creadoEnMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Solicitude map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Solicitude(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      vehiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vehiculo_id'],
      ),
      descripcion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descripcion'],
      )!,
      cantidad: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cantidad'],
      )!,
      valorCop: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valor_cop'],
      ),
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
      pedidoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pedido_por'],
      )!,
      respondidaPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}respondida_por'],
      ),
      respondidaEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}respondida_en'],
      ),
      respuesta: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}respuesta'],
      ),
      creadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creado_en'],
      )!,
    );
  }

  @override
  Solicitudes createAlias(String alias) {
    return Solicitudes(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Solicitude extends DataClass implements Insertable<Solicitude> {
  final String id;
  final String? vehiculoId;
  final String descripcion;
  final int cantidad;
  final int? valorCop;
  final String estado;
  final String pedidoPor;
  final String? respondidaPor;
  final String? respondidaEn;
  final String? respuesta;
  final String creadoEn;
  const Solicitude({
    required this.id,
    this.vehiculoId,
    required this.descripcion,
    required this.cantidad,
    this.valorCop,
    required this.estado,
    required this.pedidoPor,
    this.respondidaPor,
    this.respondidaEn,
    this.respuesta,
    required this.creadoEn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || vehiculoId != null) {
      map['vehiculo_id'] = Variable<String>(vehiculoId);
    }
    map['descripcion'] = Variable<String>(descripcion);
    map['cantidad'] = Variable<int>(cantidad);
    if (!nullToAbsent || valorCop != null) {
      map['valor_cop'] = Variable<int>(valorCop);
    }
    map['estado'] = Variable<String>(estado);
    map['pedido_por'] = Variable<String>(pedidoPor);
    if (!nullToAbsent || respondidaPor != null) {
      map['respondida_por'] = Variable<String>(respondidaPor);
    }
    if (!nullToAbsent || respondidaEn != null) {
      map['respondida_en'] = Variable<String>(respondidaEn);
    }
    if (!nullToAbsent || respuesta != null) {
      map['respuesta'] = Variable<String>(respuesta);
    }
    map['creado_en'] = Variable<String>(creadoEn);
    return map;
  }

  SolicitudesCompanion toCompanion(bool nullToAbsent) {
    return SolicitudesCompanion(
      id: Value(id),
      vehiculoId: vehiculoId == null && nullToAbsent
          ? const Value.absent()
          : Value(vehiculoId),
      descripcion: Value(descripcion),
      cantidad: Value(cantidad),
      valorCop: valorCop == null && nullToAbsent
          ? const Value.absent()
          : Value(valorCop),
      estado: Value(estado),
      pedidoPor: Value(pedidoPor),
      respondidaPor: respondidaPor == null && nullToAbsent
          ? const Value.absent()
          : Value(respondidaPor),
      respondidaEn: respondidaEn == null && nullToAbsent
          ? const Value.absent()
          : Value(respondidaEn),
      respuesta: respuesta == null && nullToAbsent
          ? const Value.absent()
          : Value(respuesta),
      creadoEn: Value(creadoEn),
    );
  }

  factory Solicitude.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Solicitude(
      id: serializer.fromJson<String>(json['id']),
      vehiculoId: serializer.fromJson<String?>(json['vehiculo_id']),
      descripcion: serializer.fromJson<String>(json['descripcion']),
      cantidad: serializer.fromJson<int>(json['cantidad']),
      valorCop: serializer.fromJson<int?>(json['valor_cop']),
      estado: serializer.fromJson<String>(json['estado']),
      pedidoPor: serializer.fromJson<String>(json['pedido_por']),
      respondidaPor: serializer.fromJson<String?>(json['respondida_por']),
      respondidaEn: serializer.fromJson<String?>(json['respondida_en']),
      respuesta: serializer.fromJson<String?>(json['respuesta']),
      creadoEn: serializer.fromJson<String>(json['creado_en']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'vehiculo_id': serializer.toJson<String?>(vehiculoId),
      'descripcion': serializer.toJson<String>(descripcion),
      'cantidad': serializer.toJson<int>(cantidad),
      'valor_cop': serializer.toJson<int?>(valorCop),
      'estado': serializer.toJson<String>(estado),
      'pedido_por': serializer.toJson<String>(pedidoPor),
      'respondida_por': serializer.toJson<String?>(respondidaPor),
      'respondida_en': serializer.toJson<String?>(respondidaEn),
      'respuesta': serializer.toJson<String?>(respuesta),
      'creado_en': serializer.toJson<String>(creadoEn),
    };
  }

  Solicitude copyWith({
    String? id,
    Value<String?> vehiculoId = const Value.absent(),
    String? descripcion,
    int? cantidad,
    Value<int?> valorCop = const Value.absent(),
    String? estado,
    String? pedidoPor,
    Value<String?> respondidaPor = const Value.absent(),
    Value<String?> respondidaEn = const Value.absent(),
    Value<String?> respuesta = const Value.absent(),
    String? creadoEn,
  }) => Solicitude(
    id: id ?? this.id,
    vehiculoId: vehiculoId.present ? vehiculoId.value : this.vehiculoId,
    descripcion: descripcion ?? this.descripcion,
    cantidad: cantidad ?? this.cantidad,
    valorCop: valorCop.present ? valorCop.value : this.valorCop,
    estado: estado ?? this.estado,
    pedidoPor: pedidoPor ?? this.pedidoPor,
    respondidaPor: respondidaPor.present
        ? respondidaPor.value
        : this.respondidaPor,
    respondidaEn: respondidaEn.present ? respondidaEn.value : this.respondidaEn,
    respuesta: respuesta.present ? respuesta.value : this.respuesta,
    creadoEn: creadoEn ?? this.creadoEn,
  );
  Solicitude copyWithCompanion(SolicitudesCompanion data) {
    return Solicitude(
      id: data.id.present ? data.id.value : this.id,
      vehiculoId: data.vehiculoId.present
          ? data.vehiculoId.value
          : this.vehiculoId,
      descripcion: data.descripcion.present
          ? data.descripcion.value
          : this.descripcion,
      cantidad: data.cantidad.present ? data.cantidad.value : this.cantidad,
      valorCop: data.valorCop.present ? data.valorCop.value : this.valorCop,
      estado: data.estado.present ? data.estado.value : this.estado,
      pedidoPor: data.pedidoPor.present ? data.pedidoPor.value : this.pedidoPor,
      respondidaPor: data.respondidaPor.present
          ? data.respondidaPor.value
          : this.respondidaPor,
      respondidaEn: data.respondidaEn.present
          ? data.respondidaEn.value
          : this.respondidaEn,
      respuesta: data.respuesta.present ? data.respuesta.value : this.respuesta,
      creadoEn: data.creadoEn.present ? data.creadoEn.value : this.creadoEn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Solicitude(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('descripcion: $descripcion, ')
          ..write('cantidad: $cantidad, ')
          ..write('valorCop: $valorCop, ')
          ..write('estado: $estado, ')
          ..write('pedidoPor: $pedidoPor, ')
          ..write('respondidaPor: $respondidaPor, ')
          ..write('respondidaEn: $respondidaEn, ')
          ..write('respuesta: $respuesta, ')
          ..write('creadoEn: $creadoEn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehiculoId,
    descripcion,
    cantidad,
    valorCop,
    estado,
    pedidoPor,
    respondidaPor,
    respondidaEn,
    respuesta,
    creadoEn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Solicitude &&
          other.id == this.id &&
          other.vehiculoId == this.vehiculoId &&
          other.descripcion == this.descripcion &&
          other.cantidad == this.cantidad &&
          other.valorCop == this.valorCop &&
          other.estado == this.estado &&
          other.pedidoPor == this.pedidoPor &&
          other.respondidaPor == this.respondidaPor &&
          other.respondidaEn == this.respondidaEn &&
          other.respuesta == this.respuesta &&
          other.creadoEn == this.creadoEn);
}

class SolicitudesCompanion extends UpdateCompanion<Solicitude> {
  final Value<String> id;
  final Value<String?> vehiculoId;
  final Value<String> descripcion;
  final Value<int> cantidad;
  final Value<int?> valorCop;
  final Value<String> estado;
  final Value<String> pedidoPor;
  final Value<String?> respondidaPor;
  final Value<String?> respondidaEn;
  final Value<String?> respuesta;
  final Value<String> creadoEn;
  final Value<int> rowid;
  const SolicitudesCompanion({
    this.id = const Value.absent(),
    this.vehiculoId = const Value.absent(),
    this.descripcion = const Value.absent(),
    this.cantidad = const Value.absent(),
    this.valorCop = const Value.absent(),
    this.estado = const Value.absent(),
    this.pedidoPor = const Value.absent(),
    this.respondidaPor = const Value.absent(),
    this.respondidaEn = const Value.absent(),
    this.respuesta = const Value.absent(),
    this.creadoEn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SolicitudesCompanion.insert({
    required String id,
    this.vehiculoId = const Value.absent(),
    required String descripcion,
    this.cantidad = const Value.absent(),
    this.valorCop = const Value.absent(),
    this.estado = const Value.absent(),
    required String pedidoPor,
    this.respondidaPor = const Value.absent(),
    this.respondidaEn = const Value.absent(),
    this.respuesta = const Value.absent(),
    required String creadoEn,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       descripcion = Value(descripcion),
       pedidoPor = Value(pedidoPor),
       creadoEn = Value(creadoEn);
  static Insertable<Solicitude> custom({
    Expression<String>? id,
    Expression<String>? vehiculoId,
    Expression<String>? descripcion,
    Expression<int>? cantidad,
    Expression<int>? valorCop,
    Expression<String>? estado,
    Expression<String>? pedidoPor,
    Expression<String>? respondidaPor,
    Expression<String>? respondidaEn,
    Expression<String>? respuesta,
    Expression<String>? creadoEn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehiculoId != null) 'vehiculo_id': vehiculoId,
      if (descripcion != null) 'descripcion': descripcion,
      if (cantidad != null) 'cantidad': cantidad,
      if (valorCop != null) 'valor_cop': valorCop,
      if (estado != null) 'estado': estado,
      if (pedidoPor != null) 'pedido_por': pedidoPor,
      if (respondidaPor != null) 'respondida_por': respondidaPor,
      if (respondidaEn != null) 'respondida_en': respondidaEn,
      if (respuesta != null) 'respuesta': respuesta,
      if (creadoEn != null) 'creado_en': creadoEn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SolicitudesCompanion copyWith({
    Value<String>? id,
    Value<String?>? vehiculoId,
    Value<String>? descripcion,
    Value<int>? cantidad,
    Value<int?>? valorCop,
    Value<String>? estado,
    Value<String>? pedidoPor,
    Value<String?>? respondidaPor,
    Value<String?>? respondidaEn,
    Value<String?>? respuesta,
    Value<String>? creadoEn,
    Value<int>? rowid,
  }) {
    return SolicitudesCompanion(
      id: id ?? this.id,
      vehiculoId: vehiculoId ?? this.vehiculoId,
      descripcion: descripcion ?? this.descripcion,
      cantidad: cantidad ?? this.cantidad,
      valorCop: valorCop ?? this.valorCop,
      estado: estado ?? this.estado,
      pedidoPor: pedidoPor ?? this.pedidoPor,
      respondidaPor: respondidaPor ?? this.respondidaPor,
      respondidaEn: respondidaEn ?? this.respondidaEn,
      respuesta: respuesta ?? this.respuesta,
      creadoEn: creadoEn ?? this.creadoEn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (vehiculoId.present) {
      map['vehiculo_id'] = Variable<String>(vehiculoId.value);
    }
    if (descripcion.present) {
      map['descripcion'] = Variable<String>(descripcion.value);
    }
    if (cantidad.present) {
      map['cantidad'] = Variable<int>(cantidad.value);
    }
    if (valorCop.present) {
      map['valor_cop'] = Variable<int>(valorCop.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (pedidoPor.present) {
      map['pedido_por'] = Variable<String>(pedidoPor.value);
    }
    if (respondidaPor.present) {
      map['respondida_por'] = Variable<String>(respondidaPor.value);
    }
    if (respondidaEn.present) {
      map['respondida_en'] = Variable<String>(respondidaEn.value);
    }
    if (respuesta.present) {
      map['respuesta'] = Variable<String>(respuesta.value);
    }
    if (creadoEn.present) {
      map['creado_en'] = Variable<String>(creadoEn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SolicitudesCompanion(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('descripcion: $descripcion, ')
          ..write('cantidad: $cantidad, ')
          ..write('valorCop: $valorCop, ')
          ..write('estado: $estado, ')
          ..write('pedidoPor: $pedidoPor, ')
          ..write('respondidaPor: $respondidaPor, ')
          ..write('respondidaEn: $respondidaEn, ')
          ..write('respuesta: $respuesta, ')
          ..write('creadoEn: $creadoEn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Gastos extends Table with TableInfo<Gastos, Gasto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Gastos(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _vehiculoIdMeta = const VerificationMeta(
    'vehiculoId',
  );
  late final GeneratedColumn<String> vehiculoId = GeneratedColumn<String>(
    'vehiculo_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _categoriaMeta = const VerificationMeta(
    'categoria',
  );
  late final GeneratedColumn<String> categoria = GeneratedColumn<String>(
    'categoria',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _descripcionMeta = const VerificationMeta(
    'descripcion',
  );
  late final GeneratedColumn<String> descripcion = GeneratedColumn<String>(
    'descripcion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _valorCopMeta = const VerificationMeta(
    'valorCop',
  );
  late final GeneratedColumn<int> valorCop = GeneratedColumn<int>(
    'valor_cop',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  late final GeneratedColumn<String> fecha = GeneratedColumn<String>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _proveedorMeta = const VerificationMeta(
    'proveedor',
  );
  late final GeneratedColumn<String> proveedor = GeneratedColumn<String>(
    'proveedor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _facturaMeta = const VerificationMeta(
    'factura',
  );
  late final GeneratedColumn<String> factura = GeneratedColumn<String>(
    'factura',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _anuladoPorMeta = const VerificationMeta(
    'anuladoPor',
  );
  late final GeneratedColumn<String> anuladoPor = GeneratedColumn<String>(
    'anulado_por',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _motivoAnulacionMeta = const VerificationMeta(
    'motivoAnulacion',
  );
  late final GeneratedColumn<String> motivoAnulacion = GeneratedColumn<String>(
    'motivo_anulacion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _facturaCompraIdMeta = const VerificationMeta(
    'facturaCompraId',
  );
  late final GeneratedColumn<String> facturaCompraId = GeneratedColumn<String>(
    'factura_compra_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _proveedorIdMeta = const VerificationMeta(
    'proveedorId',
  );
  late final GeneratedColumn<String> proveedorId = GeneratedColumn<String>(
    'proveedor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehiculoId,
    categoria,
    descripcion,
    valorCop,
    fecha,
    proveedor,
    factura,
    anuladoPor,
    motivoAnulacion,
    facturaCompraId,
    proveedorId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gastos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Gasto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('vehiculo_id')) {
      context.handle(
        _vehiculoIdMeta,
        vehiculoId.isAcceptableOrUnknown(data['vehiculo_id']!, _vehiculoIdMeta),
      );
    }
    if (data.containsKey('categoria')) {
      context.handle(
        _categoriaMeta,
        categoria.isAcceptableOrUnknown(data['categoria']!, _categoriaMeta),
      );
    } else if (isInserting) {
      context.missing(_categoriaMeta);
    }
    if (data.containsKey('descripcion')) {
      context.handle(
        _descripcionMeta,
        descripcion.isAcceptableOrUnknown(
          data['descripcion']!,
          _descripcionMeta,
        ),
      );
    }
    if (data.containsKey('valor_cop')) {
      context.handle(
        _valorCopMeta,
        valorCop.isAcceptableOrUnknown(data['valor_cop']!, _valorCopMeta),
      );
    } else if (isInserting) {
      context.missing(_valorCopMeta);
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    if (data.containsKey('proveedor')) {
      context.handle(
        _proveedorMeta,
        proveedor.isAcceptableOrUnknown(data['proveedor']!, _proveedorMeta),
      );
    }
    if (data.containsKey('factura')) {
      context.handle(
        _facturaMeta,
        factura.isAcceptableOrUnknown(data['factura']!, _facturaMeta),
      );
    }
    if (data.containsKey('anulado_por')) {
      context.handle(
        _anuladoPorMeta,
        anuladoPor.isAcceptableOrUnknown(data['anulado_por']!, _anuladoPorMeta),
      );
    }
    if (data.containsKey('motivo_anulacion')) {
      context.handle(
        _motivoAnulacionMeta,
        motivoAnulacion.isAcceptableOrUnknown(
          data['motivo_anulacion']!,
          _motivoAnulacionMeta,
        ),
      );
    }
    if (data.containsKey('factura_compra_id')) {
      context.handle(
        _facturaCompraIdMeta,
        facturaCompraId.isAcceptableOrUnknown(
          data['factura_compra_id']!,
          _facturaCompraIdMeta,
        ),
      );
    }
    if (data.containsKey('proveedor_id')) {
      context.handle(
        _proveedorIdMeta,
        proveedorId.isAcceptableOrUnknown(
          data['proveedor_id']!,
          _proveedorIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Gasto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Gasto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      vehiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vehiculo_id'],
      ),
      categoria: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria'],
      )!,
      descripcion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descripcion'],
      ),
      valorCop: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valor_cop'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fecha'],
      )!,
      proveedor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}proveedor'],
      ),
      factura: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}factura'],
      ),
      anuladoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anulado_por'],
      ),
      motivoAnulacion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo_anulacion'],
      ),
      facturaCompraId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}factura_compra_id'],
      ),
      proveedorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}proveedor_id'],
      ),
    );
  }

  @override
  Gastos createAlias(String alias) {
    return Gastos(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Gasto extends DataClass implements Insertable<Gasto> {
  final String id;
  final String? vehiculoId;
  final String categoria;
  final String? descripcion;
  final int valorCop;
  final String fecha;
  final String? proveedor;
  final String? factura;
  final String? anuladoPor;
  final String? motivoAnulacion;
  final String? facturaCompraId;
  final String? proveedorId;
  const Gasto({
    required this.id,
    this.vehiculoId,
    required this.categoria,
    this.descripcion,
    required this.valorCop,
    required this.fecha,
    this.proveedor,
    this.factura,
    this.anuladoPor,
    this.motivoAnulacion,
    this.facturaCompraId,
    this.proveedorId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || vehiculoId != null) {
      map['vehiculo_id'] = Variable<String>(vehiculoId);
    }
    map['categoria'] = Variable<String>(categoria);
    if (!nullToAbsent || descripcion != null) {
      map['descripcion'] = Variable<String>(descripcion);
    }
    map['valor_cop'] = Variable<int>(valorCop);
    map['fecha'] = Variable<String>(fecha);
    if (!nullToAbsent || proveedor != null) {
      map['proveedor'] = Variable<String>(proveedor);
    }
    if (!nullToAbsent || factura != null) {
      map['factura'] = Variable<String>(factura);
    }
    if (!nullToAbsent || anuladoPor != null) {
      map['anulado_por'] = Variable<String>(anuladoPor);
    }
    if (!nullToAbsent || motivoAnulacion != null) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion);
    }
    if (!nullToAbsent || facturaCompraId != null) {
      map['factura_compra_id'] = Variable<String>(facturaCompraId);
    }
    if (!nullToAbsent || proveedorId != null) {
      map['proveedor_id'] = Variable<String>(proveedorId);
    }
    return map;
  }

  GastosCompanion toCompanion(bool nullToAbsent) {
    return GastosCompanion(
      id: Value(id),
      vehiculoId: vehiculoId == null && nullToAbsent
          ? const Value.absent()
          : Value(vehiculoId),
      categoria: Value(categoria),
      descripcion: descripcion == null && nullToAbsent
          ? const Value.absent()
          : Value(descripcion),
      valorCop: Value(valorCop),
      fecha: Value(fecha),
      proveedor: proveedor == null && nullToAbsent
          ? const Value.absent()
          : Value(proveedor),
      factura: factura == null && nullToAbsent
          ? const Value.absent()
          : Value(factura),
      anuladoPor: anuladoPor == null && nullToAbsent
          ? const Value.absent()
          : Value(anuladoPor),
      motivoAnulacion: motivoAnulacion == null && nullToAbsent
          ? const Value.absent()
          : Value(motivoAnulacion),
      facturaCompraId: facturaCompraId == null && nullToAbsent
          ? const Value.absent()
          : Value(facturaCompraId),
      proveedorId: proveedorId == null && nullToAbsent
          ? const Value.absent()
          : Value(proveedorId),
    );
  }

  factory Gasto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Gasto(
      id: serializer.fromJson<String>(json['id']),
      vehiculoId: serializer.fromJson<String?>(json['vehiculo_id']),
      categoria: serializer.fromJson<String>(json['categoria']),
      descripcion: serializer.fromJson<String?>(json['descripcion']),
      valorCop: serializer.fromJson<int>(json['valor_cop']),
      fecha: serializer.fromJson<String>(json['fecha']),
      proveedor: serializer.fromJson<String?>(json['proveedor']),
      factura: serializer.fromJson<String?>(json['factura']),
      anuladoPor: serializer.fromJson<String?>(json['anulado_por']),
      motivoAnulacion: serializer.fromJson<String?>(json['motivo_anulacion']),
      facturaCompraId: serializer.fromJson<String?>(json['factura_compra_id']),
      proveedorId: serializer.fromJson<String?>(json['proveedor_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'vehiculo_id': serializer.toJson<String?>(vehiculoId),
      'categoria': serializer.toJson<String>(categoria),
      'descripcion': serializer.toJson<String?>(descripcion),
      'valor_cop': serializer.toJson<int>(valorCop),
      'fecha': serializer.toJson<String>(fecha),
      'proveedor': serializer.toJson<String?>(proveedor),
      'factura': serializer.toJson<String?>(factura),
      'anulado_por': serializer.toJson<String?>(anuladoPor),
      'motivo_anulacion': serializer.toJson<String?>(motivoAnulacion),
      'factura_compra_id': serializer.toJson<String?>(facturaCompraId),
      'proveedor_id': serializer.toJson<String?>(proveedorId),
    };
  }

  Gasto copyWith({
    String? id,
    Value<String?> vehiculoId = const Value.absent(),
    String? categoria,
    Value<String?> descripcion = const Value.absent(),
    int? valorCop,
    String? fecha,
    Value<String?> proveedor = const Value.absent(),
    Value<String?> factura = const Value.absent(),
    Value<String?> anuladoPor = const Value.absent(),
    Value<String?> motivoAnulacion = const Value.absent(),
    Value<String?> facturaCompraId = const Value.absent(),
    Value<String?> proveedorId = const Value.absent(),
  }) => Gasto(
    id: id ?? this.id,
    vehiculoId: vehiculoId.present ? vehiculoId.value : this.vehiculoId,
    categoria: categoria ?? this.categoria,
    descripcion: descripcion.present ? descripcion.value : this.descripcion,
    valorCop: valorCop ?? this.valorCop,
    fecha: fecha ?? this.fecha,
    proveedor: proveedor.present ? proveedor.value : this.proveedor,
    factura: factura.present ? factura.value : this.factura,
    anuladoPor: anuladoPor.present ? anuladoPor.value : this.anuladoPor,
    motivoAnulacion: motivoAnulacion.present
        ? motivoAnulacion.value
        : this.motivoAnulacion,
    facturaCompraId: facturaCompraId.present
        ? facturaCompraId.value
        : this.facturaCompraId,
    proveedorId: proveedorId.present ? proveedorId.value : this.proveedorId,
  );
  Gasto copyWithCompanion(GastosCompanion data) {
    return Gasto(
      id: data.id.present ? data.id.value : this.id,
      vehiculoId: data.vehiculoId.present
          ? data.vehiculoId.value
          : this.vehiculoId,
      categoria: data.categoria.present ? data.categoria.value : this.categoria,
      descripcion: data.descripcion.present
          ? data.descripcion.value
          : this.descripcion,
      valorCop: data.valorCop.present ? data.valorCop.value : this.valorCop,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
      proveedor: data.proveedor.present ? data.proveedor.value : this.proveedor,
      factura: data.factura.present ? data.factura.value : this.factura,
      anuladoPor: data.anuladoPor.present
          ? data.anuladoPor.value
          : this.anuladoPor,
      motivoAnulacion: data.motivoAnulacion.present
          ? data.motivoAnulacion.value
          : this.motivoAnulacion,
      facturaCompraId: data.facturaCompraId.present
          ? data.facturaCompraId.value
          : this.facturaCompraId,
      proveedorId: data.proveedorId.present
          ? data.proveedorId.value
          : this.proveedorId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Gasto(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('categoria: $categoria, ')
          ..write('descripcion: $descripcion, ')
          ..write('valorCop: $valorCop, ')
          ..write('fecha: $fecha, ')
          ..write('proveedor: $proveedor, ')
          ..write('factura: $factura, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion, ')
          ..write('facturaCompraId: $facturaCompraId, ')
          ..write('proveedorId: $proveedorId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehiculoId,
    categoria,
    descripcion,
    valorCop,
    fecha,
    proveedor,
    factura,
    anuladoPor,
    motivoAnulacion,
    facturaCompraId,
    proveedorId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Gasto &&
          other.id == this.id &&
          other.vehiculoId == this.vehiculoId &&
          other.categoria == this.categoria &&
          other.descripcion == this.descripcion &&
          other.valorCop == this.valorCop &&
          other.fecha == this.fecha &&
          other.proveedor == this.proveedor &&
          other.factura == this.factura &&
          other.anuladoPor == this.anuladoPor &&
          other.motivoAnulacion == this.motivoAnulacion &&
          other.facturaCompraId == this.facturaCompraId &&
          other.proveedorId == this.proveedorId);
}

class GastosCompanion extends UpdateCompanion<Gasto> {
  final Value<String> id;
  final Value<String?> vehiculoId;
  final Value<String> categoria;
  final Value<String?> descripcion;
  final Value<int> valorCop;
  final Value<String> fecha;
  final Value<String?> proveedor;
  final Value<String?> factura;
  final Value<String?> anuladoPor;
  final Value<String?> motivoAnulacion;
  final Value<String?> facturaCompraId;
  final Value<String?> proveedorId;
  final Value<int> rowid;
  const GastosCompanion({
    this.id = const Value.absent(),
    this.vehiculoId = const Value.absent(),
    this.categoria = const Value.absent(),
    this.descripcion = const Value.absent(),
    this.valorCop = const Value.absent(),
    this.fecha = const Value.absent(),
    this.proveedor = const Value.absent(),
    this.factura = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.facturaCompraId = const Value.absent(),
    this.proveedorId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GastosCompanion.insert({
    required String id,
    this.vehiculoId = const Value.absent(),
    required String categoria,
    this.descripcion = const Value.absent(),
    required int valorCop,
    required String fecha,
    this.proveedor = const Value.absent(),
    this.factura = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.facturaCompraId = const Value.absent(),
    this.proveedorId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       categoria = Value(categoria),
       valorCop = Value(valorCop),
       fecha = Value(fecha);
  static Insertable<Gasto> custom({
    Expression<String>? id,
    Expression<String>? vehiculoId,
    Expression<String>? categoria,
    Expression<String>? descripcion,
    Expression<int>? valorCop,
    Expression<String>? fecha,
    Expression<String>? proveedor,
    Expression<String>? factura,
    Expression<String>? anuladoPor,
    Expression<String>? motivoAnulacion,
    Expression<String>? facturaCompraId,
    Expression<String>? proveedorId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehiculoId != null) 'vehiculo_id': vehiculoId,
      if (categoria != null) 'categoria': categoria,
      if (descripcion != null) 'descripcion': descripcion,
      if (valorCop != null) 'valor_cop': valorCop,
      if (fecha != null) 'fecha': fecha,
      if (proveedor != null) 'proveedor': proveedor,
      if (factura != null) 'factura': factura,
      if (anuladoPor != null) 'anulado_por': anuladoPor,
      if (motivoAnulacion != null) 'motivo_anulacion': motivoAnulacion,
      if (facturaCompraId != null) 'factura_compra_id': facturaCompraId,
      if (proveedorId != null) 'proveedor_id': proveedorId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GastosCompanion copyWith({
    Value<String>? id,
    Value<String?>? vehiculoId,
    Value<String>? categoria,
    Value<String?>? descripcion,
    Value<int>? valorCop,
    Value<String>? fecha,
    Value<String?>? proveedor,
    Value<String?>? factura,
    Value<String?>? anuladoPor,
    Value<String?>? motivoAnulacion,
    Value<String?>? facturaCompraId,
    Value<String?>? proveedorId,
    Value<int>? rowid,
  }) {
    return GastosCompanion(
      id: id ?? this.id,
      vehiculoId: vehiculoId ?? this.vehiculoId,
      categoria: categoria ?? this.categoria,
      descripcion: descripcion ?? this.descripcion,
      valorCop: valorCop ?? this.valorCop,
      fecha: fecha ?? this.fecha,
      proveedor: proveedor ?? this.proveedor,
      factura: factura ?? this.factura,
      anuladoPor: anuladoPor ?? this.anuladoPor,
      motivoAnulacion: motivoAnulacion ?? this.motivoAnulacion,
      facturaCompraId: facturaCompraId ?? this.facturaCompraId,
      proveedorId: proveedorId ?? this.proveedorId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (vehiculoId.present) {
      map['vehiculo_id'] = Variable<String>(vehiculoId.value);
    }
    if (categoria.present) {
      map['categoria'] = Variable<String>(categoria.value);
    }
    if (descripcion.present) {
      map['descripcion'] = Variable<String>(descripcion.value);
    }
    if (valorCop.present) {
      map['valor_cop'] = Variable<int>(valorCop.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<String>(fecha.value);
    }
    if (proveedor.present) {
      map['proveedor'] = Variable<String>(proveedor.value);
    }
    if (factura.present) {
      map['factura'] = Variable<String>(factura.value);
    }
    if (anuladoPor.present) {
      map['anulado_por'] = Variable<String>(anuladoPor.value);
    }
    if (motivoAnulacion.present) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion.value);
    }
    if (facturaCompraId.present) {
      map['factura_compra_id'] = Variable<String>(facturaCompraId.value);
    }
    if (proveedorId.present) {
      map['proveedor_id'] = Variable<String>(proveedorId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GastosCompanion(')
          ..write('id: $id, ')
          ..write('vehiculoId: $vehiculoId, ')
          ..write('categoria: $categoria, ')
          ..write('descripcion: $descripcion, ')
          ..write('valorCop: $valorCop, ')
          ..write('fecha: $fecha, ')
          ..write('proveedor: $proveedor, ')
          ..write('factura: $factura, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion, ')
          ..write('facturaCompraId: $facturaCompraId, ')
          ..write('proveedorId: $proveedorId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class FacturasCompra extends Table
    with TableInfo<FacturasCompra, FacturasCompraData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  FacturasCompra(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _proveedorIdMeta = const VerificationMeta(
    'proveedorId',
  );
  late final GeneratedColumn<String> proveedorId = GeneratedColumn<String>(
    'proveedor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _numeroMeta = const VerificationMeta('numero');
  late final GeneratedColumn<String> numero = GeneratedColumn<String>(
    'numero',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  late final GeneratedColumn<String> fecha = GeneratedColumn<String>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tipoSoporteMeta = const VerificationMeta(
    'tipoSoporte',
  );
  late final GeneratedColumn<String> tipoSoporte = GeneratedColumn<String>(
    'tipo_soporte',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _codigoUnicoMeta = const VerificationMeta(
    'codigoUnico',
  );
  late final GeneratedColumn<String> codigoUnico = GeneratedColumn<String>(
    'codigo_unico',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _subtotalCopMeta = const VerificationMeta(
    'subtotalCop',
  );
  late final GeneratedColumn<double> subtotalCop = GeneratedColumn<double>(
    'subtotal_cop',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _ivaCopMeta = const VerificationMeta('ivaCop');
  late final GeneratedColumn<double> ivaCop = GeneratedColumn<double>(
    'iva_cop',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _totalCopMeta = const VerificationMeta(
    'totalCop',
  );
  late final GeneratedColumn<double> totalCop = GeneratedColumn<double>(
    'total_cop',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _formaPagoMeta = const VerificationMeta(
    'formaPago',
  );
  late final GeneratedColumn<String> formaPago = GeneratedColumn<String>(
    'forma_pago',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _retencionCopMeta = const VerificationMeta(
    'retencionCop',
  );
  late final GeneratedColumn<double> retencionCop = GeneratedColumn<double>(
    'retencion_cop',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _anuladoPorMeta = const VerificationMeta(
    'anuladoPor',
  );
  late final GeneratedColumn<String> anuladoPor = GeneratedColumn<String>(
    'anulado_por',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _motivoAnulacionMeta = const VerificationMeta(
    'motivoAnulacion',
  );
  late final GeneratedColumn<String> motivoAnulacion = GeneratedColumn<String>(
    'motivo_anulacion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _creadoPorMeta = const VerificationMeta(
    'creadoPor',
  );
  late final GeneratedColumn<String> creadoPor = GeneratedColumn<String>(
    'creado_por',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    proveedorId,
    numero,
    fecha,
    tipoSoporte,
    codigoUnico,
    subtotalCop,
    ivaCop,
    totalCop,
    formaPago,
    retencionCop,
    anuladoPor,
    motivoAnulacion,
    creadoPor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'facturas_compra';
  @override
  VerificationContext validateIntegrity(
    Insertable<FacturasCompraData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('proveedor_id')) {
      context.handle(
        _proveedorIdMeta,
        proveedorId.isAcceptableOrUnknown(
          data['proveedor_id']!,
          _proveedorIdMeta,
        ),
      );
    }
    if (data.containsKey('numero')) {
      context.handle(
        _numeroMeta,
        numero.isAcceptableOrUnknown(data['numero']!, _numeroMeta),
      );
    } else if (isInserting) {
      context.missing(_numeroMeta);
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    if (data.containsKey('tipo_soporte')) {
      context.handle(
        _tipoSoporteMeta,
        tipoSoporte.isAcceptableOrUnknown(
          data['tipo_soporte']!,
          _tipoSoporteMeta,
        ),
      );
    }
    if (data.containsKey('codigo_unico')) {
      context.handle(
        _codigoUnicoMeta,
        codigoUnico.isAcceptableOrUnknown(
          data['codigo_unico']!,
          _codigoUnicoMeta,
        ),
      );
    }
    if (data.containsKey('subtotal_cop')) {
      context.handle(
        _subtotalCopMeta,
        subtotalCop.isAcceptableOrUnknown(
          data['subtotal_cop']!,
          _subtotalCopMeta,
        ),
      );
    }
    if (data.containsKey('iva_cop')) {
      context.handle(
        _ivaCopMeta,
        ivaCop.isAcceptableOrUnknown(data['iva_cop']!, _ivaCopMeta),
      );
    }
    if (data.containsKey('total_cop')) {
      context.handle(
        _totalCopMeta,
        totalCop.isAcceptableOrUnknown(data['total_cop']!, _totalCopMeta),
      );
    }
    if (data.containsKey('forma_pago')) {
      context.handle(
        _formaPagoMeta,
        formaPago.isAcceptableOrUnknown(data['forma_pago']!, _formaPagoMeta),
      );
    }
    if (data.containsKey('retencion_cop')) {
      context.handle(
        _retencionCopMeta,
        retencionCop.isAcceptableOrUnknown(
          data['retencion_cop']!,
          _retencionCopMeta,
        ),
      );
    }
    if (data.containsKey('anulado_por')) {
      context.handle(
        _anuladoPorMeta,
        anuladoPor.isAcceptableOrUnknown(data['anulado_por']!, _anuladoPorMeta),
      );
    }
    if (data.containsKey('motivo_anulacion')) {
      context.handle(
        _motivoAnulacionMeta,
        motivoAnulacion.isAcceptableOrUnknown(
          data['motivo_anulacion']!,
          _motivoAnulacionMeta,
        ),
      );
    }
    if (data.containsKey('creado_por')) {
      context.handle(
        _creadoPorMeta,
        creadoPor.isAcceptableOrUnknown(data['creado_por']!, _creadoPorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FacturasCompraData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FacturasCompraData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      proveedorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}proveedor_id'],
      ),
      numero: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numero'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fecha'],
      )!,
      tipoSoporte: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo_soporte'],
      ),
      codigoUnico: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codigo_unico'],
      ),
      subtotalCop: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}subtotal_cop'],
      ),
      ivaCop: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}iva_cop'],
      ),
      totalCop: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_cop'],
      ),
      formaPago: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}forma_pago'],
      ),
      retencionCop: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}retencion_cop'],
      ),
      anuladoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anulado_por'],
      ),
      motivoAnulacion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo_anulacion'],
      ),
      creadoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creado_por'],
      ),
    );
  }

  @override
  FacturasCompra createAlias(String alias) {
    return FacturasCompra(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class FacturasCompraData extends DataClass
    implements Insertable<FacturasCompraData> {
  final String id;
  final String? proveedorId;
  final String numero;
  final String fecha;
  final String? tipoSoporte;
  final String? codigoUnico;
  final double? subtotalCop;
  final double? ivaCop;
  final double? totalCop;
  final String? formaPago;
  final double? retencionCop;
  final String? anuladoPor;
  final String? motivoAnulacion;
  final String? creadoPor;
  const FacturasCompraData({
    required this.id,
    this.proveedorId,
    required this.numero,
    required this.fecha,
    this.tipoSoporte,
    this.codigoUnico,
    this.subtotalCop,
    this.ivaCop,
    this.totalCop,
    this.formaPago,
    this.retencionCop,
    this.anuladoPor,
    this.motivoAnulacion,
    this.creadoPor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || proveedorId != null) {
      map['proveedor_id'] = Variable<String>(proveedorId);
    }
    map['numero'] = Variable<String>(numero);
    map['fecha'] = Variable<String>(fecha);
    if (!nullToAbsent || tipoSoporte != null) {
      map['tipo_soporte'] = Variable<String>(tipoSoporte);
    }
    if (!nullToAbsent || codigoUnico != null) {
      map['codigo_unico'] = Variable<String>(codigoUnico);
    }
    if (!nullToAbsent || subtotalCop != null) {
      map['subtotal_cop'] = Variable<double>(subtotalCop);
    }
    if (!nullToAbsent || ivaCop != null) {
      map['iva_cop'] = Variable<double>(ivaCop);
    }
    if (!nullToAbsent || totalCop != null) {
      map['total_cop'] = Variable<double>(totalCop);
    }
    if (!nullToAbsent || formaPago != null) {
      map['forma_pago'] = Variable<String>(formaPago);
    }
    if (!nullToAbsent || retencionCop != null) {
      map['retencion_cop'] = Variable<double>(retencionCop);
    }
    if (!nullToAbsent || anuladoPor != null) {
      map['anulado_por'] = Variable<String>(anuladoPor);
    }
    if (!nullToAbsent || motivoAnulacion != null) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion);
    }
    if (!nullToAbsent || creadoPor != null) {
      map['creado_por'] = Variable<String>(creadoPor);
    }
    return map;
  }

  FacturasCompraCompanion toCompanion(bool nullToAbsent) {
    return FacturasCompraCompanion(
      id: Value(id),
      proveedorId: proveedorId == null && nullToAbsent
          ? const Value.absent()
          : Value(proveedorId),
      numero: Value(numero),
      fecha: Value(fecha),
      tipoSoporte: tipoSoporte == null && nullToAbsent
          ? const Value.absent()
          : Value(tipoSoporte),
      codigoUnico: codigoUnico == null && nullToAbsent
          ? const Value.absent()
          : Value(codigoUnico),
      subtotalCop: subtotalCop == null && nullToAbsent
          ? const Value.absent()
          : Value(subtotalCop),
      ivaCop: ivaCop == null && nullToAbsent
          ? const Value.absent()
          : Value(ivaCop),
      totalCop: totalCop == null && nullToAbsent
          ? const Value.absent()
          : Value(totalCop),
      formaPago: formaPago == null && nullToAbsent
          ? const Value.absent()
          : Value(formaPago),
      retencionCop: retencionCop == null && nullToAbsent
          ? const Value.absent()
          : Value(retencionCop),
      anuladoPor: anuladoPor == null && nullToAbsent
          ? const Value.absent()
          : Value(anuladoPor),
      motivoAnulacion: motivoAnulacion == null && nullToAbsent
          ? const Value.absent()
          : Value(motivoAnulacion),
      creadoPor: creadoPor == null && nullToAbsent
          ? const Value.absent()
          : Value(creadoPor),
    );
  }

  factory FacturasCompraData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FacturasCompraData(
      id: serializer.fromJson<String>(json['id']),
      proveedorId: serializer.fromJson<String?>(json['proveedor_id']),
      numero: serializer.fromJson<String>(json['numero']),
      fecha: serializer.fromJson<String>(json['fecha']),
      tipoSoporte: serializer.fromJson<String?>(json['tipo_soporte']),
      codigoUnico: serializer.fromJson<String?>(json['codigo_unico']),
      subtotalCop: serializer.fromJson<double?>(json['subtotal_cop']),
      ivaCop: serializer.fromJson<double?>(json['iva_cop']),
      totalCop: serializer.fromJson<double?>(json['total_cop']),
      formaPago: serializer.fromJson<String?>(json['forma_pago']),
      retencionCop: serializer.fromJson<double?>(json['retencion_cop']),
      anuladoPor: serializer.fromJson<String?>(json['anulado_por']),
      motivoAnulacion: serializer.fromJson<String?>(json['motivo_anulacion']),
      creadoPor: serializer.fromJson<String?>(json['creado_por']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'proveedor_id': serializer.toJson<String?>(proveedorId),
      'numero': serializer.toJson<String>(numero),
      'fecha': serializer.toJson<String>(fecha),
      'tipo_soporte': serializer.toJson<String?>(tipoSoporte),
      'codigo_unico': serializer.toJson<String?>(codigoUnico),
      'subtotal_cop': serializer.toJson<double?>(subtotalCop),
      'iva_cop': serializer.toJson<double?>(ivaCop),
      'total_cop': serializer.toJson<double?>(totalCop),
      'forma_pago': serializer.toJson<String?>(formaPago),
      'retencion_cop': serializer.toJson<double?>(retencionCop),
      'anulado_por': serializer.toJson<String?>(anuladoPor),
      'motivo_anulacion': serializer.toJson<String?>(motivoAnulacion),
      'creado_por': serializer.toJson<String?>(creadoPor),
    };
  }

  FacturasCompraData copyWith({
    String? id,
    Value<String?> proveedorId = const Value.absent(),
    String? numero,
    String? fecha,
    Value<String?> tipoSoporte = const Value.absent(),
    Value<String?> codigoUnico = const Value.absent(),
    Value<double?> subtotalCop = const Value.absent(),
    Value<double?> ivaCop = const Value.absent(),
    Value<double?> totalCop = const Value.absent(),
    Value<String?> formaPago = const Value.absent(),
    Value<double?> retencionCop = const Value.absent(),
    Value<String?> anuladoPor = const Value.absent(),
    Value<String?> motivoAnulacion = const Value.absent(),
    Value<String?> creadoPor = const Value.absent(),
  }) => FacturasCompraData(
    id: id ?? this.id,
    proveedorId: proveedorId.present ? proveedorId.value : this.proveedorId,
    numero: numero ?? this.numero,
    fecha: fecha ?? this.fecha,
    tipoSoporte: tipoSoporte.present ? tipoSoporte.value : this.tipoSoporte,
    codigoUnico: codigoUnico.present ? codigoUnico.value : this.codigoUnico,
    subtotalCop: subtotalCop.present ? subtotalCop.value : this.subtotalCop,
    ivaCop: ivaCop.present ? ivaCop.value : this.ivaCop,
    totalCop: totalCop.present ? totalCop.value : this.totalCop,
    formaPago: formaPago.present ? formaPago.value : this.formaPago,
    retencionCop: retencionCop.present ? retencionCop.value : this.retencionCop,
    anuladoPor: anuladoPor.present ? anuladoPor.value : this.anuladoPor,
    motivoAnulacion: motivoAnulacion.present
        ? motivoAnulacion.value
        : this.motivoAnulacion,
    creadoPor: creadoPor.present ? creadoPor.value : this.creadoPor,
  );
  FacturasCompraData copyWithCompanion(FacturasCompraCompanion data) {
    return FacturasCompraData(
      id: data.id.present ? data.id.value : this.id,
      proveedorId: data.proveedorId.present
          ? data.proveedorId.value
          : this.proveedorId,
      numero: data.numero.present ? data.numero.value : this.numero,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
      tipoSoporte: data.tipoSoporte.present
          ? data.tipoSoporte.value
          : this.tipoSoporte,
      codigoUnico: data.codigoUnico.present
          ? data.codigoUnico.value
          : this.codigoUnico,
      subtotalCop: data.subtotalCop.present
          ? data.subtotalCop.value
          : this.subtotalCop,
      ivaCop: data.ivaCop.present ? data.ivaCop.value : this.ivaCop,
      totalCop: data.totalCop.present ? data.totalCop.value : this.totalCop,
      formaPago: data.formaPago.present ? data.formaPago.value : this.formaPago,
      retencionCop: data.retencionCop.present
          ? data.retencionCop.value
          : this.retencionCop,
      anuladoPor: data.anuladoPor.present
          ? data.anuladoPor.value
          : this.anuladoPor,
      motivoAnulacion: data.motivoAnulacion.present
          ? data.motivoAnulacion.value
          : this.motivoAnulacion,
      creadoPor: data.creadoPor.present ? data.creadoPor.value : this.creadoPor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FacturasCompraData(')
          ..write('id: $id, ')
          ..write('proveedorId: $proveedorId, ')
          ..write('numero: $numero, ')
          ..write('fecha: $fecha, ')
          ..write('tipoSoporte: $tipoSoporte, ')
          ..write('codigoUnico: $codigoUnico, ')
          ..write('subtotalCop: $subtotalCop, ')
          ..write('ivaCop: $ivaCop, ')
          ..write('totalCop: $totalCop, ')
          ..write('formaPago: $formaPago, ')
          ..write('retencionCop: $retencionCop, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion, ')
          ..write('creadoPor: $creadoPor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    proveedorId,
    numero,
    fecha,
    tipoSoporte,
    codigoUnico,
    subtotalCop,
    ivaCop,
    totalCop,
    formaPago,
    retencionCop,
    anuladoPor,
    motivoAnulacion,
    creadoPor,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FacturasCompraData &&
          other.id == this.id &&
          other.proveedorId == this.proveedorId &&
          other.numero == this.numero &&
          other.fecha == this.fecha &&
          other.tipoSoporte == this.tipoSoporte &&
          other.codigoUnico == this.codigoUnico &&
          other.subtotalCop == this.subtotalCop &&
          other.ivaCop == this.ivaCop &&
          other.totalCop == this.totalCop &&
          other.formaPago == this.formaPago &&
          other.retencionCop == this.retencionCop &&
          other.anuladoPor == this.anuladoPor &&
          other.motivoAnulacion == this.motivoAnulacion &&
          other.creadoPor == this.creadoPor);
}

class FacturasCompraCompanion extends UpdateCompanion<FacturasCompraData> {
  final Value<String> id;
  final Value<String?> proveedorId;
  final Value<String> numero;
  final Value<String> fecha;
  final Value<String?> tipoSoporte;
  final Value<String?> codigoUnico;
  final Value<double?> subtotalCop;
  final Value<double?> ivaCop;
  final Value<double?> totalCop;
  final Value<String?> formaPago;
  final Value<double?> retencionCop;
  final Value<String?> anuladoPor;
  final Value<String?> motivoAnulacion;
  final Value<String?> creadoPor;
  final Value<int> rowid;
  const FacturasCompraCompanion({
    this.id = const Value.absent(),
    this.proveedorId = const Value.absent(),
    this.numero = const Value.absent(),
    this.fecha = const Value.absent(),
    this.tipoSoporte = const Value.absent(),
    this.codigoUnico = const Value.absent(),
    this.subtotalCop = const Value.absent(),
    this.ivaCop = const Value.absent(),
    this.totalCop = const Value.absent(),
    this.formaPago = const Value.absent(),
    this.retencionCop = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.creadoPor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FacturasCompraCompanion.insert({
    required String id,
    this.proveedorId = const Value.absent(),
    required String numero,
    required String fecha,
    this.tipoSoporte = const Value.absent(),
    this.codigoUnico = const Value.absent(),
    this.subtotalCop = const Value.absent(),
    this.ivaCop = const Value.absent(),
    this.totalCop = const Value.absent(),
    this.formaPago = const Value.absent(),
    this.retencionCop = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.creadoPor = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       numero = Value(numero),
       fecha = Value(fecha);
  static Insertable<FacturasCompraData> custom({
    Expression<String>? id,
    Expression<String>? proveedorId,
    Expression<String>? numero,
    Expression<String>? fecha,
    Expression<String>? tipoSoporte,
    Expression<String>? codigoUnico,
    Expression<double>? subtotalCop,
    Expression<double>? ivaCop,
    Expression<double>? totalCop,
    Expression<String>? formaPago,
    Expression<double>? retencionCop,
    Expression<String>? anuladoPor,
    Expression<String>? motivoAnulacion,
    Expression<String>? creadoPor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (proveedorId != null) 'proveedor_id': proveedorId,
      if (numero != null) 'numero': numero,
      if (fecha != null) 'fecha': fecha,
      if (tipoSoporte != null) 'tipo_soporte': tipoSoporte,
      if (codigoUnico != null) 'codigo_unico': codigoUnico,
      if (subtotalCop != null) 'subtotal_cop': subtotalCop,
      if (ivaCop != null) 'iva_cop': ivaCop,
      if (totalCop != null) 'total_cop': totalCop,
      if (formaPago != null) 'forma_pago': formaPago,
      if (retencionCop != null) 'retencion_cop': retencionCop,
      if (anuladoPor != null) 'anulado_por': anuladoPor,
      if (motivoAnulacion != null) 'motivo_anulacion': motivoAnulacion,
      if (creadoPor != null) 'creado_por': creadoPor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FacturasCompraCompanion copyWith({
    Value<String>? id,
    Value<String?>? proveedorId,
    Value<String>? numero,
    Value<String>? fecha,
    Value<String?>? tipoSoporte,
    Value<String?>? codigoUnico,
    Value<double?>? subtotalCop,
    Value<double?>? ivaCop,
    Value<double?>? totalCop,
    Value<String?>? formaPago,
    Value<double?>? retencionCop,
    Value<String?>? anuladoPor,
    Value<String?>? motivoAnulacion,
    Value<String?>? creadoPor,
    Value<int>? rowid,
  }) {
    return FacturasCompraCompanion(
      id: id ?? this.id,
      proveedorId: proveedorId ?? this.proveedorId,
      numero: numero ?? this.numero,
      fecha: fecha ?? this.fecha,
      tipoSoporte: tipoSoporte ?? this.tipoSoporte,
      codigoUnico: codigoUnico ?? this.codigoUnico,
      subtotalCop: subtotalCop ?? this.subtotalCop,
      ivaCop: ivaCop ?? this.ivaCop,
      totalCop: totalCop ?? this.totalCop,
      formaPago: formaPago ?? this.formaPago,
      retencionCop: retencionCop ?? this.retencionCop,
      anuladoPor: anuladoPor ?? this.anuladoPor,
      motivoAnulacion: motivoAnulacion ?? this.motivoAnulacion,
      creadoPor: creadoPor ?? this.creadoPor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (proveedorId.present) {
      map['proveedor_id'] = Variable<String>(proveedorId.value);
    }
    if (numero.present) {
      map['numero'] = Variable<String>(numero.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<String>(fecha.value);
    }
    if (tipoSoporte.present) {
      map['tipo_soporte'] = Variable<String>(tipoSoporte.value);
    }
    if (codigoUnico.present) {
      map['codigo_unico'] = Variable<String>(codigoUnico.value);
    }
    if (subtotalCop.present) {
      map['subtotal_cop'] = Variable<double>(subtotalCop.value);
    }
    if (ivaCop.present) {
      map['iva_cop'] = Variable<double>(ivaCop.value);
    }
    if (totalCop.present) {
      map['total_cop'] = Variable<double>(totalCop.value);
    }
    if (formaPago.present) {
      map['forma_pago'] = Variable<String>(formaPago.value);
    }
    if (retencionCop.present) {
      map['retencion_cop'] = Variable<double>(retencionCop.value);
    }
    if (anuladoPor.present) {
      map['anulado_por'] = Variable<String>(anuladoPor.value);
    }
    if (motivoAnulacion.present) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion.value);
    }
    if (creadoPor.present) {
      map['creado_por'] = Variable<String>(creadoPor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FacturasCompraCompanion(')
          ..write('id: $id, ')
          ..write('proveedorId: $proveedorId, ')
          ..write('numero: $numero, ')
          ..write('fecha: $fecha, ')
          ..write('tipoSoporte: $tipoSoporte, ')
          ..write('codigoUnico: $codigoUnico, ')
          ..write('subtotalCop: $subtotalCop, ')
          ..write('ivaCop: $ivaCop, ')
          ..write('totalCop: $totalCop, ')
          ..write('formaPago: $formaPago, ')
          ..write('retencionCop: $retencionCop, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion, ')
          ..write('creadoPor: $creadoPor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Inventarios extends Table with TableInfo<Inventarios, Inventario> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Inventarios(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _contadoEnMeta = const VerificationMeta(
    'contadoEn',
  );
  late final GeneratedColumn<String> contadoEn = GeneratedColumn<String>(
    'contado_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _lineasMeta = const VerificationMeta('lineas');
  late final GeneratedColumn<String> lineas = GeneratedColumn<String>(
    'lineas',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _notaMeta = const VerificationMeta('nota');
  late final GeneratedColumn<String> nota = GeneratedColumn<String>(
    'nota',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _creadoPorMeta = const VerificationMeta(
    'creadoPor',
  );
  late final GeneratedColumn<String> creadoPor = GeneratedColumn<String>(
    'creado_por',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _anuladoPorMeta = const VerificationMeta(
    'anuladoPor',
  );
  late final GeneratedColumn<String> anuladoPor = GeneratedColumn<String>(
    'anulado_por',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _motivoAnulacionMeta = const VerificationMeta(
    'motivoAnulacion',
  );
  late final GeneratedColumn<String> motivoAnulacion = GeneratedColumn<String>(
    'motivo_anulacion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    contadoEn,
    lineas,
    nota,
    creadoPor,
    anuladoPor,
    motivoAnulacion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventarios';
  @override
  VerificationContext validateIntegrity(
    Insertable<Inventario> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('contado_en')) {
      context.handle(
        _contadoEnMeta,
        contadoEn.isAcceptableOrUnknown(data['contado_en']!, _contadoEnMeta),
      );
    } else if (isInserting) {
      context.missing(_contadoEnMeta);
    }
    if (data.containsKey('lineas')) {
      context.handle(
        _lineasMeta,
        lineas.isAcceptableOrUnknown(data['lineas']!, _lineasMeta),
      );
    }
    if (data.containsKey('nota')) {
      context.handle(
        _notaMeta,
        nota.isAcceptableOrUnknown(data['nota']!, _notaMeta),
      );
    }
    if (data.containsKey('creado_por')) {
      context.handle(
        _creadoPorMeta,
        creadoPor.isAcceptableOrUnknown(data['creado_por']!, _creadoPorMeta),
      );
    }
    if (data.containsKey('anulado_por')) {
      context.handle(
        _anuladoPorMeta,
        anuladoPor.isAcceptableOrUnknown(data['anulado_por']!, _anuladoPorMeta),
      );
    }
    if (data.containsKey('motivo_anulacion')) {
      context.handle(
        _motivoAnulacionMeta,
        motivoAnulacion.isAcceptableOrUnknown(
          data['motivo_anulacion']!,
          _motivoAnulacionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Inventario map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Inventario(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      contadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contado_en'],
      )!,
      lineas: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lineas'],
      )!,
      nota: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nota'],
      ),
      creadoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creado_por'],
      ),
      anuladoPor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anulado_por'],
      ),
      motivoAnulacion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo_anulacion'],
      ),
    );
  }

  @override
  Inventarios createAlias(String alias) {
    return Inventarios(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Inventario extends DataClass implements Insertable<Inventario> {
  final String id;
  final String contadoEn;
  final String lineas;
  final String? nota;
  final String? creadoPor;
  final String? anuladoPor;
  final String? motivoAnulacion;
  const Inventario({
    required this.id,
    required this.contadoEn,
    required this.lineas,
    this.nota,
    this.creadoPor,
    this.anuladoPor,
    this.motivoAnulacion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['contado_en'] = Variable<String>(contadoEn);
    map['lineas'] = Variable<String>(lineas);
    if (!nullToAbsent || nota != null) {
      map['nota'] = Variable<String>(nota);
    }
    if (!nullToAbsent || creadoPor != null) {
      map['creado_por'] = Variable<String>(creadoPor);
    }
    if (!nullToAbsent || anuladoPor != null) {
      map['anulado_por'] = Variable<String>(anuladoPor);
    }
    if (!nullToAbsent || motivoAnulacion != null) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion);
    }
    return map;
  }

  InventariosCompanion toCompanion(bool nullToAbsent) {
    return InventariosCompanion(
      id: Value(id),
      contadoEn: Value(contadoEn),
      lineas: Value(lineas),
      nota: nota == null && nullToAbsent ? const Value.absent() : Value(nota),
      creadoPor: creadoPor == null && nullToAbsent
          ? const Value.absent()
          : Value(creadoPor),
      anuladoPor: anuladoPor == null && nullToAbsent
          ? const Value.absent()
          : Value(anuladoPor),
      motivoAnulacion: motivoAnulacion == null && nullToAbsent
          ? const Value.absent()
          : Value(motivoAnulacion),
    );
  }

  factory Inventario.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Inventario(
      id: serializer.fromJson<String>(json['id']),
      contadoEn: serializer.fromJson<String>(json['contado_en']),
      lineas: serializer.fromJson<String>(json['lineas']),
      nota: serializer.fromJson<String?>(json['nota']),
      creadoPor: serializer.fromJson<String?>(json['creado_por']),
      anuladoPor: serializer.fromJson<String?>(json['anulado_por']),
      motivoAnulacion: serializer.fromJson<String?>(json['motivo_anulacion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'contado_en': serializer.toJson<String>(contadoEn),
      'lineas': serializer.toJson<String>(lineas),
      'nota': serializer.toJson<String?>(nota),
      'creado_por': serializer.toJson<String?>(creadoPor),
      'anulado_por': serializer.toJson<String?>(anuladoPor),
      'motivo_anulacion': serializer.toJson<String?>(motivoAnulacion),
    };
  }

  Inventario copyWith({
    String? id,
    String? contadoEn,
    String? lineas,
    Value<String?> nota = const Value.absent(),
    Value<String?> creadoPor = const Value.absent(),
    Value<String?> anuladoPor = const Value.absent(),
    Value<String?> motivoAnulacion = const Value.absent(),
  }) => Inventario(
    id: id ?? this.id,
    contadoEn: contadoEn ?? this.contadoEn,
    lineas: lineas ?? this.lineas,
    nota: nota.present ? nota.value : this.nota,
    creadoPor: creadoPor.present ? creadoPor.value : this.creadoPor,
    anuladoPor: anuladoPor.present ? anuladoPor.value : this.anuladoPor,
    motivoAnulacion: motivoAnulacion.present
        ? motivoAnulacion.value
        : this.motivoAnulacion,
  );
  Inventario copyWithCompanion(InventariosCompanion data) {
    return Inventario(
      id: data.id.present ? data.id.value : this.id,
      contadoEn: data.contadoEn.present ? data.contadoEn.value : this.contadoEn,
      lineas: data.lineas.present ? data.lineas.value : this.lineas,
      nota: data.nota.present ? data.nota.value : this.nota,
      creadoPor: data.creadoPor.present ? data.creadoPor.value : this.creadoPor,
      anuladoPor: data.anuladoPor.present
          ? data.anuladoPor.value
          : this.anuladoPor,
      motivoAnulacion: data.motivoAnulacion.present
          ? data.motivoAnulacion.value
          : this.motivoAnulacion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Inventario(')
          ..write('id: $id, ')
          ..write('contadoEn: $contadoEn, ')
          ..write('lineas: $lineas, ')
          ..write('nota: $nota, ')
          ..write('creadoPor: $creadoPor, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    contadoEn,
    lineas,
    nota,
    creadoPor,
    anuladoPor,
    motivoAnulacion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Inventario &&
          other.id == this.id &&
          other.contadoEn == this.contadoEn &&
          other.lineas == this.lineas &&
          other.nota == this.nota &&
          other.creadoPor == this.creadoPor &&
          other.anuladoPor == this.anuladoPor &&
          other.motivoAnulacion == this.motivoAnulacion);
}

class InventariosCompanion extends UpdateCompanion<Inventario> {
  final Value<String> id;
  final Value<String> contadoEn;
  final Value<String> lineas;
  final Value<String?> nota;
  final Value<String?> creadoPor;
  final Value<String?> anuladoPor;
  final Value<String?> motivoAnulacion;
  final Value<int> rowid;
  const InventariosCompanion({
    this.id = const Value.absent(),
    this.contadoEn = const Value.absent(),
    this.lineas = const Value.absent(),
    this.nota = const Value.absent(),
    this.creadoPor = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventariosCompanion.insert({
    required String id,
    required String contadoEn,
    this.lineas = const Value.absent(),
    this.nota = const Value.absent(),
    this.creadoPor = const Value.absent(),
    this.anuladoPor = const Value.absent(),
    this.motivoAnulacion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       contadoEn = Value(contadoEn);
  static Insertable<Inventario> custom({
    Expression<String>? id,
    Expression<String>? contadoEn,
    Expression<String>? lineas,
    Expression<String>? nota,
    Expression<String>? creadoPor,
    Expression<String>? anuladoPor,
    Expression<String>? motivoAnulacion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contadoEn != null) 'contado_en': contadoEn,
      if (lineas != null) 'lineas': lineas,
      if (nota != null) 'nota': nota,
      if (creadoPor != null) 'creado_por': creadoPor,
      if (anuladoPor != null) 'anulado_por': anuladoPor,
      if (motivoAnulacion != null) 'motivo_anulacion': motivoAnulacion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventariosCompanion copyWith({
    Value<String>? id,
    Value<String>? contadoEn,
    Value<String>? lineas,
    Value<String?>? nota,
    Value<String?>? creadoPor,
    Value<String?>? anuladoPor,
    Value<String?>? motivoAnulacion,
    Value<int>? rowid,
  }) {
    return InventariosCompanion(
      id: id ?? this.id,
      contadoEn: contadoEn ?? this.contadoEn,
      lineas: lineas ?? this.lineas,
      nota: nota ?? this.nota,
      creadoPor: creadoPor ?? this.creadoPor,
      anuladoPor: anuladoPor ?? this.anuladoPor,
      motivoAnulacion: motivoAnulacion ?? this.motivoAnulacion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (contadoEn.present) {
      map['contado_en'] = Variable<String>(contadoEn.value);
    }
    if (lineas.present) {
      map['lineas'] = Variable<String>(lineas.value);
    }
    if (nota.present) {
      map['nota'] = Variable<String>(nota.value);
    }
    if (creadoPor.present) {
      map['creado_por'] = Variable<String>(creadoPor.value);
    }
    if (anuladoPor.present) {
      map['anulado_por'] = Variable<String>(anuladoPor.value);
    }
    if (motivoAnulacion.present) {
      map['motivo_anulacion'] = Variable<String>(motivoAnulacion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventariosCompanion(')
          ..write('id: $id, ')
          ..write('contadoEn: $contadoEn, ')
          ..write('lineas: $lineas, ')
          ..write('nota: $nota, ')
          ..write('creadoPor: $creadoPor, ')
          ..write('anuladoPor: $anuladoPor, ')
          ..write('motivoAnulacion: $motivoAnulacion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Conteo extends Table with TableInfo<Conteo, ConteoData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Conteo(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _lineaMeta = const VerificationMeta('linea');
  late final GeneratedColumn<String> linea = GeneratedColumn<String>(
    'linea',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _contadaMeta = const VerificationMeta(
    'contada',
  );
  late final GeneratedColumn<int> contada = GeneratedColumn<int>(
    'contada',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _motivoMeta = const VerificationMeta('motivo');
  late final GeneratedColumn<String> motivo = GeneratedColumn<String>(
    'motivo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _faltanMeta = const VerificationMeta('faltan');
  late final GeneratedColumn<String> faltan = GeneratedColumn<String>(
    'faltan',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  @override
  List<GeneratedColumn> get $columns => [linea, contada, motivo, faltan];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conteo';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConteoData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('linea')) {
      context.handle(
        _lineaMeta,
        linea.isAcceptableOrUnknown(data['linea']!, _lineaMeta),
      );
    } else if (isInserting) {
      context.missing(_lineaMeta);
    }
    if (data.containsKey('contada')) {
      context.handle(
        _contadaMeta,
        contada.isAcceptableOrUnknown(data['contada']!, _contadaMeta),
      );
    } else if (isInserting) {
      context.missing(_contadaMeta);
    }
    if (data.containsKey('motivo')) {
      context.handle(
        _motivoMeta,
        motivo.isAcceptableOrUnknown(data['motivo']!, _motivoMeta),
      );
    }
    if (data.containsKey('faltan')) {
      context.handle(
        _faltanMeta,
        faltan.isAcceptableOrUnknown(data['faltan']!, _faltanMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {linea};
  @override
  ConteoData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConteoData(
      linea: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linea'],
      )!,
      contada: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}contada'],
      )!,
      motivo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo'],
      ),
      faltan: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}faltan'],
      )!,
    );
  }

  @override
  Conteo createAlias(String alias) {
    return Conteo(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ConteoData extends DataClass implements Insertable<ConteoData> {
  final String linea;
  final int contada;
  final String? motivo;
  final String faltan;
  const ConteoData({
    required this.linea,
    required this.contada,
    this.motivo,
    required this.faltan,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['linea'] = Variable<String>(linea);
    map['contada'] = Variable<int>(contada);
    if (!nullToAbsent || motivo != null) {
      map['motivo'] = Variable<String>(motivo);
    }
    map['faltan'] = Variable<String>(faltan);
    return map;
  }

  ConteoCompanion toCompanion(bool nullToAbsent) {
    return ConteoCompanion(
      linea: Value(linea),
      contada: Value(contada),
      motivo: motivo == null && nullToAbsent
          ? const Value.absent()
          : Value(motivo),
      faltan: Value(faltan),
    );
  }

  factory ConteoData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConteoData(
      linea: serializer.fromJson<String>(json['linea']),
      contada: serializer.fromJson<int>(json['contada']),
      motivo: serializer.fromJson<String?>(json['motivo']),
      faltan: serializer.fromJson<String>(json['faltan']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'linea': serializer.toJson<String>(linea),
      'contada': serializer.toJson<int>(contada),
      'motivo': serializer.toJson<String?>(motivo),
      'faltan': serializer.toJson<String>(faltan),
    };
  }

  ConteoData copyWith({
    String? linea,
    int? contada,
    Value<String?> motivo = const Value.absent(),
    String? faltan,
  }) => ConteoData(
    linea: linea ?? this.linea,
    contada: contada ?? this.contada,
    motivo: motivo.present ? motivo.value : this.motivo,
    faltan: faltan ?? this.faltan,
  );
  ConteoData copyWithCompanion(ConteoCompanion data) {
    return ConteoData(
      linea: data.linea.present ? data.linea.value : this.linea,
      contada: data.contada.present ? data.contada.value : this.contada,
      motivo: data.motivo.present ? data.motivo.value : this.motivo,
      faltan: data.faltan.present ? data.faltan.value : this.faltan,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConteoData(')
          ..write('linea: $linea, ')
          ..write('contada: $contada, ')
          ..write('motivo: $motivo, ')
          ..write('faltan: $faltan')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(linea, contada, motivo, faltan);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConteoData &&
          other.linea == this.linea &&
          other.contada == this.contada &&
          other.motivo == this.motivo &&
          other.faltan == this.faltan);
}

class ConteoCompanion extends UpdateCompanion<ConteoData> {
  final Value<String> linea;
  final Value<int> contada;
  final Value<String?> motivo;
  final Value<String> faltan;
  final Value<int> rowid;
  const ConteoCompanion({
    this.linea = const Value.absent(),
    this.contada = const Value.absent(),
    this.motivo = const Value.absent(),
    this.faltan = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConteoCompanion.insert({
    required String linea,
    required int contada,
    this.motivo = const Value.absent(),
    this.faltan = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : linea = Value(linea),
       contada = Value(contada);
  static Insertable<ConteoData> custom({
    Expression<String>? linea,
    Expression<int>? contada,
    Expression<String>? motivo,
    Expression<String>? faltan,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (linea != null) 'linea': linea,
      if (contada != null) 'contada': contada,
      if (motivo != null) 'motivo': motivo,
      if (faltan != null) 'faltan': faltan,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConteoCompanion copyWith({
    Value<String>? linea,
    Value<int>? contada,
    Value<String?>? motivo,
    Value<String>? faltan,
    Value<int>? rowid,
  }) {
    return ConteoCompanion(
      linea: linea ?? this.linea,
      contada: contada ?? this.contada,
      motivo: motivo ?? this.motivo,
      faltan: faltan ?? this.faltan,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (linea.present) {
      map['linea'] = Variable<String>(linea.value);
    }
    if (contada.present) {
      map['contada'] = Variable<int>(contada.value);
    }
    if (motivo.present) {
      map['motivo'] = Variable<String>(motivo.value);
    }
    if (faltan.present) {
      map['faltan'] = Variable<String>(faltan.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConteoCompanion(')
          ..write('linea: $linea, ')
          ..write('contada: $contada, ')
          ..write('motivo: $motivo, ')
          ..write('faltan: $faltan, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Outbox extends Table with TableInfo<Outbox, OutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Outbox(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nMeta = const VerificationMeta('n');
  late final GeneratedColumn<int> n = GeneratedColumn<int>(
    'n',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _filaIdMeta = const VerificationMeta('filaId');
  late final GeneratedColumn<String> filaId = GeneratedColumn<String>(
    'fila_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tablaMeta = const VerificationMeta('tabla');
  late final GeneratedColumn<String> tabla = GeneratedColumn<String>(
    'tabla',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _operacionMeta = const VerificationMeta(
    'operacion',
  );
  late final GeneratedColumn<String> operacion = GeneratedColumn<String>(
    'operacion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _datosMeta = const VerificationMeta('datos');
  late final GeneratedColumn<String> datos = GeneratedColumn<String>(
    'datos',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _hechoEnMeta = const VerificationMeta(
    'hechoEn',
  );
  late final GeneratedColumn<String> hechoEn = GeneratedColumn<String>(
    'hecho_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _grupoMeta = const VerificationMeta('grupo');
  late final GeneratedColumn<String> grupo = GeneratedColumn<String>(
    'grupo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tituloMeta = const VerificationMeta('titulo');
  late final GeneratedColumn<String> titulo = GeneratedColumn<String>(
    'titulo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _detalleMeta = const VerificationMeta(
    'detalle',
  );
  late final GeneratedColumn<String> detalle = GeneratedColumn<String>(
    'detalle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _loteIdMeta = const VerificationMeta('loteId');
  late final GeneratedColumn<String> loteId = GeneratedColumn<String>(
    'lote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _motivoMeta = const VerificationMeta('motivo');
  late final GeneratedColumn<String> motivo = GeneratedColumn<String>(
    'motivo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    n,
    filaId,
    tabla,
    operacion,
    datos,
    hechoEn,
    grupo,
    titulo,
    detalle,
    loteId,
    motivo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('n')) {
      context.handle(_nMeta, n.isAcceptableOrUnknown(data['n']!, _nMeta));
    }
    if (data.containsKey('fila_id')) {
      context.handle(
        _filaIdMeta,
        filaId.isAcceptableOrUnknown(data['fila_id']!, _filaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_filaIdMeta);
    }
    if (data.containsKey('tabla')) {
      context.handle(
        _tablaMeta,
        tabla.isAcceptableOrUnknown(data['tabla']!, _tablaMeta),
      );
    } else if (isInserting) {
      context.missing(_tablaMeta);
    }
    if (data.containsKey('operacion')) {
      context.handle(
        _operacionMeta,
        operacion.isAcceptableOrUnknown(data['operacion']!, _operacionMeta),
      );
    } else if (isInserting) {
      context.missing(_operacionMeta);
    }
    if (data.containsKey('datos')) {
      context.handle(
        _datosMeta,
        datos.isAcceptableOrUnknown(data['datos']!, _datosMeta),
      );
    } else if (isInserting) {
      context.missing(_datosMeta);
    }
    if (data.containsKey('hecho_en')) {
      context.handle(
        _hechoEnMeta,
        hechoEn.isAcceptableOrUnknown(data['hecho_en']!, _hechoEnMeta),
      );
    } else if (isInserting) {
      context.missing(_hechoEnMeta);
    }
    if (data.containsKey('grupo')) {
      context.handle(
        _grupoMeta,
        grupo.isAcceptableOrUnknown(data['grupo']!, _grupoMeta),
      );
    } else if (isInserting) {
      context.missing(_grupoMeta);
    }
    if (data.containsKey('titulo')) {
      context.handle(
        _tituloMeta,
        titulo.isAcceptableOrUnknown(data['titulo']!, _tituloMeta),
      );
    } else if (isInserting) {
      context.missing(_tituloMeta);
    }
    if (data.containsKey('detalle')) {
      context.handle(
        _detalleMeta,
        detalle.isAcceptableOrUnknown(data['detalle']!, _detalleMeta),
      );
    } else if (isInserting) {
      context.missing(_detalleMeta);
    }
    if (data.containsKey('lote_id')) {
      context.handle(
        _loteIdMeta,
        loteId.isAcceptableOrUnknown(data['lote_id']!, _loteIdMeta),
      );
    }
    if (data.containsKey('motivo')) {
      context.handle(
        _motivoMeta,
        motivo.isAcceptableOrUnknown(data['motivo']!, _motivoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {n};
  @override
  OutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxData(
      n: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}n'],
      )!,
      filaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fila_id'],
      )!,
      tabla: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tabla'],
      )!,
      operacion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operacion'],
      )!,
      datos: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}datos'],
      )!,
      hechoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hecho_en'],
      )!,
      grupo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grupo'],
      )!,
      titulo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}titulo'],
      )!,
      detalle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detalle'],
      )!,
      loteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lote_id'],
      ),
      motivo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo'],
      ),
    );
  }

  @override
  Outbox createAlias(String alias) {
    return Outbox(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class OutboxData extends DataClass implements Insertable<OutboxData> {
  final int n;
  final String filaId;
  final String tabla;
  final String operacion;
  final String datos;
  final String hechoEn;
  final String grupo;
  final String titulo;
  final String detalle;
  final String? loteId;
  final String? motivo;
  const OutboxData({
    required this.n,
    required this.filaId,
    required this.tabla,
    required this.operacion,
    required this.datos,
    required this.hechoEn,
    required this.grupo,
    required this.titulo,
    required this.detalle,
    this.loteId,
    this.motivo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['n'] = Variable<int>(n);
    map['fila_id'] = Variable<String>(filaId);
    map['tabla'] = Variable<String>(tabla);
    map['operacion'] = Variable<String>(operacion);
    map['datos'] = Variable<String>(datos);
    map['hecho_en'] = Variable<String>(hechoEn);
    map['grupo'] = Variable<String>(grupo);
    map['titulo'] = Variable<String>(titulo);
    map['detalle'] = Variable<String>(detalle);
    if (!nullToAbsent || loteId != null) {
      map['lote_id'] = Variable<String>(loteId);
    }
    if (!nullToAbsent || motivo != null) {
      map['motivo'] = Variable<String>(motivo);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      n: Value(n),
      filaId: Value(filaId),
      tabla: Value(tabla),
      operacion: Value(operacion),
      datos: Value(datos),
      hechoEn: Value(hechoEn),
      grupo: Value(grupo),
      titulo: Value(titulo),
      detalle: Value(detalle),
      loteId: loteId == null && nullToAbsent
          ? const Value.absent()
          : Value(loteId),
      motivo: motivo == null && nullToAbsent
          ? const Value.absent()
          : Value(motivo),
    );
  }

  factory OutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxData(
      n: serializer.fromJson<int>(json['n']),
      filaId: serializer.fromJson<String>(json['fila_id']),
      tabla: serializer.fromJson<String>(json['tabla']),
      operacion: serializer.fromJson<String>(json['operacion']),
      datos: serializer.fromJson<String>(json['datos']),
      hechoEn: serializer.fromJson<String>(json['hecho_en']),
      grupo: serializer.fromJson<String>(json['grupo']),
      titulo: serializer.fromJson<String>(json['titulo']),
      detalle: serializer.fromJson<String>(json['detalle']),
      loteId: serializer.fromJson<String?>(json['lote_id']),
      motivo: serializer.fromJson<String?>(json['motivo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'n': serializer.toJson<int>(n),
      'fila_id': serializer.toJson<String>(filaId),
      'tabla': serializer.toJson<String>(tabla),
      'operacion': serializer.toJson<String>(operacion),
      'datos': serializer.toJson<String>(datos),
      'hecho_en': serializer.toJson<String>(hechoEn),
      'grupo': serializer.toJson<String>(grupo),
      'titulo': serializer.toJson<String>(titulo),
      'detalle': serializer.toJson<String>(detalle),
      'lote_id': serializer.toJson<String?>(loteId),
      'motivo': serializer.toJson<String?>(motivo),
    };
  }

  OutboxData copyWith({
    int? n,
    String? filaId,
    String? tabla,
    String? operacion,
    String? datos,
    String? hechoEn,
    String? grupo,
    String? titulo,
    String? detalle,
    Value<String?> loteId = const Value.absent(),
    Value<String?> motivo = const Value.absent(),
  }) => OutboxData(
    n: n ?? this.n,
    filaId: filaId ?? this.filaId,
    tabla: tabla ?? this.tabla,
    operacion: operacion ?? this.operacion,
    datos: datos ?? this.datos,
    hechoEn: hechoEn ?? this.hechoEn,
    grupo: grupo ?? this.grupo,
    titulo: titulo ?? this.titulo,
    detalle: detalle ?? this.detalle,
    loteId: loteId.present ? loteId.value : this.loteId,
    motivo: motivo.present ? motivo.value : this.motivo,
  );
  OutboxData copyWithCompanion(OutboxCompanion data) {
    return OutboxData(
      n: data.n.present ? data.n.value : this.n,
      filaId: data.filaId.present ? data.filaId.value : this.filaId,
      tabla: data.tabla.present ? data.tabla.value : this.tabla,
      operacion: data.operacion.present ? data.operacion.value : this.operacion,
      datos: data.datos.present ? data.datos.value : this.datos,
      hechoEn: data.hechoEn.present ? data.hechoEn.value : this.hechoEn,
      grupo: data.grupo.present ? data.grupo.value : this.grupo,
      titulo: data.titulo.present ? data.titulo.value : this.titulo,
      detalle: data.detalle.present ? data.detalle.value : this.detalle,
      loteId: data.loteId.present ? data.loteId.value : this.loteId,
      motivo: data.motivo.present ? data.motivo.value : this.motivo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxData(')
          ..write('n: $n, ')
          ..write('filaId: $filaId, ')
          ..write('tabla: $tabla, ')
          ..write('operacion: $operacion, ')
          ..write('datos: $datos, ')
          ..write('hechoEn: $hechoEn, ')
          ..write('grupo: $grupo, ')
          ..write('titulo: $titulo, ')
          ..write('detalle: $detalle, ')
          ..write('loteId: $loteId, ')
          ..write('motivo: $motivo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    n,
    filaId,
    tabla,
    operacion,
    datos,
    hechoEn,
    grupo,
    titulo,
    detalle,
    loteId,
    motivo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxData &&
          other.n == this.n &&
          other.filaId == this.filaId &&
          other.tabla == this.tabla &&
          other.operacion == this.operacion &&
          other.datos == this.datos &&
          other.hechoEn == this.hechoEn &&
          other.grupo == this.grupo &&
          other.titulo == this.titulo &&
          other.detalle == this.detalle &&
          other.loteId == this.loteId &&
          other.motivo == this.motivo);
}

class OutboxCompanion extends UpdateCompanion<OutboxData> {
  final Value<int> n;
  final Value<String> filaId;
  final Value<String> tabla;
  final Value<String> operacion;
  final Value<String> datos;
  final Value<String> hechoEn;
  final Value<String> grupo;
  final Value<String> titulo;
  final Value<String> detalle;
  final Value<String?> loteId;
  final Value<String?> motivo;
  const OutboxCompanion({
    this.n = const Value.absent(),
    this.filaId = const Value.absent(),
    this.tabla = const Value.absent(),
    this.operacion = const Value.absent(),
    this.datos = const Value.absent(),
    this.hechoEn = const Value.absent(),
    this.grupo = const Value.absent(),
    this.titulo = const Value.absent(),
    this.detalle = const Value.absent(),
    this.loteId = const Value.absent(),
    this.motivo = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.n = const Value.absent(),
    required String filaId,
    required String tabla,
    required String operacion,
    required String datos,
    required String hechoEn,
    required String grupo,
    required String titulo,
    required String detalle,
    this.loteId = const Value.absent(),
    this.motivo = const Value.absent(),
  }) : filaId = Value(filaId),
       tabla = Value(tabla),
       operacion = Value(operacion),
       datos = Value(datos),
       hechoEn = Value(hechoEn),
       grupo = Value(grupo),
       titulo = Value(titulo),
       detalle = Value(detalle);
  static Insertable<OutboxData> custom({
    Expression<int>? n,
    Expression<String>? filaId,
    Expression<String>? tabla,
    Expression<String>? operacion,
    Expression<String>? datos,
    Expression<String>? hechoEn,
    Expression<String>? grupo,
    Expression<String>? titulo,
    Expression<String>? detalle,
    Expression<String>? loteId,
    Expression<String>? motivo,
  }) {
    return RawValuesInsertable({
      if (n != null) 'n': n,
      if (filaId != null) 'fila_id': filaId,
      if (tabla != null) 'tabla': tabla,
      if (operacion != null) 'operacion': operacion,
      if (datos != null) 'datos': datos,
      if (hechoEn != null) 'hecho_en': hechoEn,
      if (grupo != null) 'grupo': grupo,
      if (titulo != null) 'titulo': titulo,
      if (detalle != null) 'detalle': detalle,
      if (loteId != null) 'lote_id': loteId,
      if (motivo != null) 'motivo': motivo,
    });
  }

  OutboxCompanion copyWith({
    Value<int>? n,
    Value<String>? filaId,
    Value<String>? tabla,
    Value<String>? operacion,
    Value<String>? datos,
    Value<String>? hechoEn,
    Value<String>? grupo,
    Value<String>? titulo,
    Value<String>? detalle,
    Value<String?>? loteId,
    Value<String?>? motivo,
  }) {
    return OutboxCompanion(
      n: n ?? this.n,
      filaId: filaId ?? this.filaId,
      tabla: tabla ?? this.tabla,
      operacion: operacion ?? this.operacion,
      datos: datos ?? this.datos,
      hechoEn: hechoEn ?? this.hechoEn,
      grupo: grupo ?? this.grupo,
      titulo: titulo ?? this.titulo,
      detalle: detalle ?? this.detalle,
      loteId: loteId ?? this.loteId,
      motivo: motivo ?? this.motivo,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (n.present) {
      map['n'] = Variable<int>(n.value);
    }
    if (filaId.present) {
      map['fila_id'] = Variable<String>(filaId.value);
    }
    if (tabla.present) {
      map['tabla'] = Variable<String>(tabla.value);
    }
    if (operacion.present) {
      map['operacion'] = Variable<String>(operacion.value);
    }
    if (datos.present) {
      map['datos'] = Variable<String>(datos.value);
    }
    if (hechoEn.present) {
      map['hecho_en'] = Variable<String>(hechoEn.value);
    }
    if (grupo.present) {
      map['grupo'] = Variable<String>(grupo.value);
    }
    if (titulo.present) {
      map['titulo'] = Variable<String>(titulo.value);
    }
    if (detalle.present) {
      map['detalle'] = Variable<String>(detalle.value);
    }
    if (loteId.present) {
      map['lote_id'] = Variable<String>(loteId.value);
    }
    if (motivo.present) {
      map['motivo'] = Variable<String>(motivo.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('n: $n, ')
          ..write('filaId: $filaId, ')
          ..write('tabla: $tabla, ')
          ..write('operacion: $operacion, ')
          ..write('datos: $datos, ')
          ..write('hechoEn: $hechoEn, ')
          ..write('grupo: $grupo, ')
          ..write('titulo: $titulo, ')
          ..write('detalle: $detalle, ')
          ..write('loteId: $loteId, ')
          ..write('motivo: $motivo')
          ..write(')'))
        .toString();
  }
}

class FotosPendientes extends Table
    with TableInfo<FotosPendientes, FotosPendiente> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  FotosPendientes(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _jpegMeta = const VerificationMeta('jpeg');
  late final GeneratedColumn<Uint8List> jpeg = GeneratedColumn<Uint8List>(
    'jpeg',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [id, jpeg, error];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fotos_pendientes';
  @override
  VerificationContext validateIntegrity(
    Insertable<FotosPendiente> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('jpeg')) {
      context.handle(
        _jpegMeta,
        jpeg.isAcceptableOrUnknown(data['jpeg']!, _jpegMeta),
      );
    } else if (isInserting) {
      context.missing(_jpegMeta);
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FotosPendiente map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FotosPendiente(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      jpeg: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}jpeg'],
      )!,
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
    );
  }

  @override
  FotosPendientes createAlias(String alias) {
    return FotosPendientes(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class FotosPendiente extends DataClass implements Insertable<FotosPendiente> {
  final String id;
  final Uint8List jpeg;
  final String? error;
  const FotosPendiente({required this.id, required this.jpeg, this.error});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['jpeg'] = Variable<Uint8List>(jpeg);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    return map;
  }

  FotosPendientesCompanion toCompanion(bool nullToAbsent) {
    return FotosPendientesCompanion(
      id: Value(id),
      jpeg: Value(jpeg),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
    );
  }

  factory FotosPendiente.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FotosPendiente(
      id: serializer.fromJson<String>(json['id']),
      jpeg: serializer.fromJson<Uint8List>(json['jpeg']),
      error: serializer.fromJson<String?>(json['error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'jpeg': serializer.toJson<Uint8List>(jpeg),
      'error': serializer.toJson<String?>(error),
    };
  }

  FotosPendiente copyWith({
    String? id,
    Uint8List? jpeg,
    Value<String?> error = const Value.absent(),
  }) => FotosPendiente(
    id: id ?? this.id,
    jpeg: jpeg ?? this.jpeg,
    error: error.present ? error.value : this.error,
  );
  FotosPendiente copyWithCompanion(FotosPendientesCompanion data) {
    return FotosPendiente(
      id: data.id.present ? data.id.value : this.id,
      jpeg: data.jpeg.present ? data.jpeg.value : this.jpeg,
      error: data.error.present ? data.error.value : this.error,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FotosPendiente(')
          ..write('id: $id, ')
          ..write('jpeg: $jpeg, ')
          ..write('error: $error')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, $driftBlobEquality.hash(jpeg), error);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FotosPendiente &&
          other.id == this.id &&
          $driftBlobEquality.equals(other.jpeg, this.jpeg) &&
          other.error == this.error);
}

class FotosPendientesCompanion extends UpdateCompanion<FotosPendiente> {
  final Value<String> id;
  final Value<Uint8List> jpeg;
  final Value<String?> error;
  final Value<int> rowid;
  const FotosPendientesCompanion({
    this.id = const Value.absent(),
    this.jpeg = const Value.absent(),
    this.error = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FotosPendientesCompanion.insert({
    required String id,
    required Uint8List jpeg,
    this.error = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       jpeg = Value(jpeg);
  static Insertable<FotosPendiente> custom({
    Expression<String>? id,
    Expression<Uint8List>? jpeg,
    Expression<String>? error,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jpeg != null) 'jpeg': jpeg,
      if (error != null) 'error': error,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FotosPendientesCompanion copyWith({
    Value<String>? id,
    Value<Uint8List>? jpeg,
    Value<String?>? error,
    Value<int>? rowid,
  }) {
    return FotosPendientesCompanion(
      id: id ?? this.id,
      jpeg: jpeg ?? this.jpeg,
      error: error ?? this.error,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (jpeg.present) {
      map['jpeg'] = Variable<Uint8List>(jpeg.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FotosPendientesCompanion(')
          ..write('id: $id, ')
          ..write('jpeg: $jpeg, ')
          ..write('error: $error, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Avisados extends Table with TableInfo<Avisados, Avisado> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Avisados(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, estado];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'avisados';
  @override
  VerificationContext validateIntegrity(
    Insertable<Avisado> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    } else if (isInserting) {
      context.missing(_estadoMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Avisado map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Avisado(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
    );
  }

  @override
  Avisados createAlias(String alias) {
    return Avisados(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Avisado extends DataClass implements Insertable<Avisado> {
  final String id;
  final String estado;
  const Avisado({required this.id, required this.estado});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['estado'] = Variable<String>(estado);
    return map;
  }

  AvisadosCompanion toCompanion(bool nullToAbsent) {
    return AvisadosCompanion(id: Value(id), estado: Value(estado));
  }

  factory Avisado.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Avisado(
      id: serializer.fromJson<String>(json['id']),
      estado: serializer.fromJson<String>(json['estado']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'estado': serializer.toJson<String>(estado),
    };
  }

  Avisado copyWith({String? id, String? estado}) =>
      Avisado(id: id ?? this.id, estado: estado ?? this.estado);
  Avisado copyWithCompanion(AvisadosCompanion data) {
    return Avisado(
      id: data.id.present ? data.id.value : this.id,
      estado: data.estado.present ? data.estado.value : this.estado,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Avisado(')
          ..write('id: $id, ')
          ..write('estado: $estado')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, estado);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Avisado && other.id == this.id && other.estado == this.estado);
}

class AvisadosCompanion extends UpdateCompanion<Avisado> {
  final Value<String> id;
  final Value<String> estado;
  final Value<int> rowid;
  const AvisadosCompanion({
    this.id = const Value.absent(),
    this.estado = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AvisadosCompanion.insert({
    required String id,
    required String estado,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       estado = Value(estado);
  static Insertable<Avisado> custom({
    Expression<String>? id,
    Expression<String>? estado,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (estado != null) 'estado': estado,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AvisadosCompanion copyWith({
    Value<String>? id,
    Value<String>? estado,
    Value<int>? rowid,
  }) {
    return AvisadosCompanion(
      id: id ?? this.id,
      estado: estado ?? this.estado,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AvisadosCompanion(')
          ..write('id: $id, ')
          ..write('estado: $estado, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CambiosVistos extends Table with TableInfo<CambiosVistos, CambiosVisto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CambiosVistos(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  @override
  List<GeneratedColumn> get $columns => [id];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cambios_vistos';
  @override
  VerificationContext validateIntegrity(
    Insertable<CambiosVisto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CambiosVisto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CambiosVisto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
    );
  }

  @override
  CambiosVistos createAlias(String alias) {
    return CambiosVistos(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CambiosVisto extends DataClass implements Insertable<CambiosVisto> {
  final String id;
  const CambiosVisto({required this.id});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    return map;
  }

  CambiosVistosCompanion toCompanion(bool nullToAbsent) {
    return CambiosVistosCompanion(id: Value(id));
  }

  factory CambiosVisto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CambiosVisto(id: serializer.fromJson<String>(json['id']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'id': serializer.toJson<String>(id)};
  }

  CambiosVisto copyWith({String? id}) => CambiosVisto(id: id ?? this.id);
  CambiosVisto copyWithCompanion(CambiosVistosCompanion data) {
    return CambiosVisto(id: data.id.present ? data.id.value : this.id);
  }

  @override
  String toString() {
    return (StringBuffer('CambiosVisto(')
          ..write('id: $id')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => id.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is CambiosVisto && other.id == this.id);
}

class CambiosVistosCompanion extends UpdateCompanion<CambiosVisto> {
  final Value<String> id;
  final Value<int> rowid;
  const CambiosVistosCompanion({
    this.id = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CambiosVistosCompanion.insert({
    required String id,
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<CambiosVisto> custom({
    Expression<String>? id,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CambiosVistosCompanion copyWith({Value<String>? id, Value<int>? rowid}) {
    return CambiosVistosCompanion(
      id: id ?? this.id,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CambiosVistosCompanion(')
          ..write('id: $id, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class EstadoSync extends Table with TableInfo<EstadoSync, EstadoSyncData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  EstadoSync(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (id = 1)',
  );
  static const VerificationMeta _cursorMeta = const VerificationMeta('cursor');
  late final GeneratedColumn<int> cursor = GeneratedColumn<int>(
    'cursor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _dispositivoIdMeta = const VerificationMeta(
    'dispositivoId',
  );
  late final GeneratedColumn<String> dispositivoId = GeneratedColumn<String>(
    'dispositivo_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _ultimaMeta = const VerificationMeta('ultima');
  late final GeneratedColumn<String> ultima = GeneratedColumn<String>(
    'ultima',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [id, cursor, dispositivoId, ultima];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'estado_sync';
  @override
  VerificationContext validateIntegrity(
    Insertable<EstadoSyncData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('cursor')) {
      context.handle(
        _cursorMeta,
        cursor.isAcceptableOrUnknown(data['cursor']!, _cursorMeta),
      );
    }
    if (data.containsKey('dispositivo_id')) {
      context.handle(
        _dispositivoIdMeta,
        dispositivoId.isAcceptableOrUnknown(
          data['dispositivo_id']!,
          _dispositivoIdMeta,
        ),
      );
    }
    if (data.containsKey('ultima')) {
      context.handle(
        _ultimaMeta,
        ultima.isAcceptableOrUnknown(data['ultima']!, _ultimaMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EstadoSyncData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EstadoSyncData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cursor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cursor'],
      )!,
      dispositivoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dispositivo_id'],
      ),
      ultima: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ultima'],
      ),
    );
  }

  @override
  EstadoSync createAlias(String alias) {
    return EstadoSync(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class EstadoSyncData extends DataClass implements Insertable<EstadoSyncData> {
  final int id;
  final int cursor;
  final String? dispositivoId;
  final String? ultima;
  const EstadoSyncData({
    required this.id,
    required this.cursor,
    this.dispositivoId,
    this.ultima,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['cursor'] = Variable<int>(cursor);
    if (!nullToAbsent || dispositivoId != null) {
      map['dispositivo_id'] = Variable<String>(dispositivoId);
    }
    if (!nullToAbsent || ultima != null) {
      map['ultima'] = Variable<String>(ultima);
    }
    return map;
  }

  EstadoSyncCompanion toCompanion(bool nullToAbsent) {
    return EstadoSyncCompanion(
      id: Value(id),
      cursor: Value(cursor),
      dispositivoId: dispositivoId == null && nullToAbsent
          ? const Value.absent()
          : Value(dispositivoId),
      ultima: ultima == null && nullToAbsent
          ? const Value.absent()
          : Value(ultima),
    );
  }

  factory EstadoSyncData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EstadoSyncData(
      id: serializer.fromJson<int>(json['id']),
      cursor: serializer.fromJson<int>(json['cursor']),
      dispositivoId: serializer.fromJson<String?>(json['dispositivo_id']),
      ultima: serializer.fromJson<String?>(json['ultima']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cursor': serializer.toJson<int>(cursor),
      'dispositivo_id': serializer.toJson<String?>(dispositivoId),
      'ultima': serializer.toJson<String?>(ultima),
    };
  }

  EstadoSyncData copyWith({
    int? id,
    int? cursor,
    Value<String?> dispositivoId = const Value.absent(),
    Value<String?> ultima = const Value.absent(),
  }) => EstadoSyncData(
    id: id ?? this.id,
    cursor: cursor ?? this.cursor,
    dispositivoId: dispositivoId.present
        ? dispositivoId.value
        : this.dispositivoId,
    ultima: ultima.present ? ultima.value : this.ultima,
  );
  EstadoSyncData copyWithCompanion(EstadoSyncCompanion data) {
    return EstadoSyncData(
      id: data.id.present ? data.id.value : this.id,
      cursor: data.cursor.present ? data.cursor.value : this.cursor,
      dispositivoId: data.dispositivoId.present
          ? data.dispositivoId.value
          : this.dispositivoId,
      ultima: data.ultima.present ? data.ultima.value : this.ultima,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EstadoSyncData(')
          ..write('id: $id, ')
          ..write('cursor: $cursor, ')
          ..write('dispositivoId: $dispositivoId, ')
          ..write('ultima: $ultima')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, cursor, dispositivoId, ultima);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EstadoSyncData &&
          other.id == this.id &&
          other.cursor == this.cursor &&
          other.dispositivoId == this.dispositivoId &&
          other.ultima == this.ultima);
}

class EstadoSyncCompanion extends UpdateCompanion<EstadoSyncData> {
  final Value<int> id;
  final Value<int> cursor;
  final Value<String?> dispositivoId;
  final Value<String?> ultima;
  const EstadoSyncCompanion({
    this.id = const Value.absent(),
    this.cursor = const Value.absent(),
    this.dispositivoId = const Value.absent(),
    this.ultima = const Value.absent(),
  });
  EstadoSyncCompanion.insert({
    this.id = const Value.absent(),
    this.cursor = const Value.absent(),
    this.dispositivoId = const Value.absent(),
    this.ultima = const Value.absent(),
  });
  static Insertable<EstadoSyncData> custom({
    Expression<int>? id,
    Expression<int>? cursor,
    Expression<String>? dispositivoId,
    Expression<String>? ultima,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cursor != null) 'cursor': cursor,
      if (dispositivoId != null) 'dispositivo_id': dispositivoId,
      if (ultima != null) 'ultima': ultima,
    });
  }

  EstadoSyncCompanion copyWith({
    Value<int>? id,
    Value<int>? cursor,
    Value<String?>? dispositivoId,
    Value<String?>? ultima,
  }) {
    return EstadoSyncCompanion(
      id: id ?? this.id,
      cursor: cursor ?? this.cursor,
      dispositivoId: dispositivoId ?? this.dispositivoId,
      ultima: ultima ?? this.ultima,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (cursor.present) {
      map['cursor'] = Variable<int>(cursor.value);
    }
    if (dispositivoId.present) {
      map['dispositivo_id'] = Variable<String>(dispositivoId.value);
    }
    if (ultima.present) {
      map['ultima'] = Variable<String>(ultima.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EstadoSyncCompanion(')
          ..write('id: $id, ')
          ..write('cursor: $cursor, ')
          ..write('dispositivoId: $dispositivoId, ')
          ..write('ultima: $ultima')
          ..write(')'))
        .toString();
  }
}

abstract class _$BaseLocal extends GeneratedDatabase {
  _$BaseLocal(QueryExecutor e) : super(e);
  $BaseLocalManager get managers => $BaseLocalManager(this);
  late final Empresas empresas = Empresas(this);
  late final Usuarios usuarios = Usuarios(this);
  late final Vehiculos vehiculos = Vehiculos(this);
  late final Acoples acoples = Acoples(this);
  late final Posiciones posiciones = Posiciones(this);
  late final Index posicionesVehiculo = Index(
    'posiciones_vehiculo',
    'CREATE INDEX posiciones_vehiculo ON posiciones (vehiculo_id)',
  );
  late final LecturasKm lecturasKm = LecturasKm(this);
  late final Index lecturasVehiculo = Index(
    'lecturas_vehiculo',
    'CREATE INDEX lecturas_vehiculo ON lecturas_km (vehiculo_id, km)',
  );
  late final TiposPieza tiposPieza = TiposPieza(this);
  late final PlantillasTarea plantillasTarea = PlantillasTarea(this);
  late final Proveedores proveedores = Proveedores(this);
  late final PreciosRepuesto preciosRepuesto = PreciosRepuesto(this);
  late final Piezas piezas = Piezas(this);
  late final Instalaciones instalaciones = Instalaciones(this);
  late final Index instalacionesPosicion = Index(
    'instalaciones_posicion',
    'CREATE INDEX instalaciones_posicion ON instalaciones (posicion_id)',
  );
  late final TareasProgramadas tareasProgramadas = TareasProgramadas(this);
  late final Index tareasVehiculo = Index(
    'tareas_vehiculo',
    'CREATE INDEX tareas_vehiculo ON tareas_programadas (vehiculo_id, estado)',
  );
  late final Intervenciones intervenciones = Intervenciones(this);
  late final Index intervencionesPosicion = Index(
    'intervenciones_posicion',
    'CREATE INDEX intervenciones_posicion ON intervenciones (posicion_id, realizado_en)',
  );
  late final Index intervencionesVehiculo = Index(
    'intervenciones_vehiculo',
    'CREATE INDEX intervenciones_vehiculo ON intervenciones (vehiculo_id, realizado_en)',
  );
  late final Novedades novedades = Novedades(this);
  late final Fotos fotos = Fotos(this);
  late final Documentos documentos = Documentos(this);
  late final Solicitudes solicitudes = Solicitudes(this);
  late final Gastos gastos = Gastos(this);
  late final FacturasCompra facturasCompra = FacturasCompra(this);
  late final Inventarios inventarios = Inventarios(this);
  late final Conteo conteo = Conteo(this);
  late final Outbox outbox = Outbox(this);
  late final FotosPendientes fotosPendientes = FotosPendientes(this);
  late final Avisados avisados = Avisados(this);
  late final CambiosVistos cambiosVistos = CambiosVistos(this);
  late final EstadoSync estadoSync = EstadoSync(this);
  Selectable<FlotaResult> flota() {
    return customSelect(
      'SELECT v.id, v.tipo, v.placa, v.marca, v.modelo, v.anio, v.vin, v.configuracion, v.conductor_id, v.suspension, v.combustible, v.frenos, v.motor, v.parado_desde, v.parado_motivo, (SELECT u.nombre FROM usuarios AS u WHERE u.id = v.conductor_id) AS conductor, coalesce(max(v.km_actual, (SELECT max(l.km) FROM lecturas_km AS l WHERE l.vehiculo_id = v.id AND NOT l.por_revisar AND l.anulado_por IS NULL)), v.km_actual) AS km, nullif(max(coalesce(v.horas_actual, 0), coalesce((SELECT max(l.horas) FROM lecturas_km AS l WHERE l.vehiculo_id = v.id AND NOT l.por_revisar AND l.anulado_por IS NULL), 0)), 0) AS horas, (SELECT r.placa FROM acoples AS a INNER JOIN vehiculos AS r ON r.id = a.remolque_id WHERE a.tracto_id = v.id AND a.hasta IS NULL) AS remolque FROM vehiculos AS v WHERE v.activo ORDER BY v.placa',
      variables: [],
      readsFrom: {this.vehiculos, this.usuarios, this.lecturasKm, this.acoples},
    ).map(
      (QueryRow row) => FlotaResult(
        id: row.read<String>('id'),
        tipo: row.read<String>('tipo'),
        placa: row.read<String>('placa'),
        marca: row.readNullable<String>('marca'),
        modelo: row.readNullable<String>('modelo'),
        anio: row.readNullable<int>('anio'),
        vin: row.readNullable<String>('vin'),
        configuracion: row.readNullable<String>('configuracion'),
        conductorId: row.readNullable<String>('conductor_id'),
        suspension: row.read<String>('suspension'),
        combustible: row.read<String>('combustible'),
        frenos: row.read<String>('frenos'),
        motor: row.readNullable<String>('motor'),
        paradoDesde: row.readNullable<String>('parado_desde'),
        paradoMotivo: row.readNullable<String>('parado_motivo'),
        conductor: row.readNullable<String>('conductor'),
        km: row.read<int>('km'),
        horas: row.readNullable<int>('horas'),
        remolque: row.readNullable<String>('remolque'),
      ),
    );
  }

  Selectable<TareasAbiertasResult> tareasAbiertas() {
    return customSelect(
      'SELECT t.id, t.vehiculo_id, t.posicion_id, t.vence_km, t.vence_fecha, t.vence_horas, t.asignada_a, t.plantilla_id, p.nombre AS tarea, p.intervalo_km, p.km_tras_disparo, p.intervalo_dias, p.intervalo_horas, p.aviso_pct, p.datos_requeridos, p.sistema, pos.nombre AS posicion, pos.eje, u.nombre AS tecnico FROM tareas_programadas AS t INNER JOIN plantillas_tarea AS p ON p.id = t.plantilla_id LEFT JOIN posiciones AS pos ON pos.id = t.posicion_id LEFT JOIN usuarios AS u ON u.id = t.asignada_a WHERE t.estado IN (\'pendiente\', \'asignada\') AND NOT EXISTS (SELECT 1 AS _c0 FROM intervenciones AS i WHERE i.tarea_id = t.id AND i.anulado_por IS NULL AND NOT (i.tipo = \'tarea\' AND coalesce(i.resultado, \'\') = \'rechazado\'))',
      variables: [],
      readsFrom: {
        this.tareasProgramadas,
        this.plantillasTarea,
        this.posiciones,
        this.usuarios,
        this.intervenciones,
      },
    ).map(
      (QueryRow row) => TareasAbiertasResult(
        id: row.read<String>('id'),
        vehiculoId: row.read<String>('vehiculo_id'),
        posicionId: row.readNullable<String>('posicion_id'),
        venceKm: row.readNullable<int>('vence_km'),
        venceFecha: row.readNullable<String>('vence_fecha'),
        venceHoras: row.readNullable<int>('vence_horas'),
        asignadaA: row.readNullable<String>('asignada_a'),
        plantillaId: row.read<String>('plantilla_id'),
        tarea: row.read<String>('tarea'),
        intervaloKm: row.readNullable<int>('intervalo_km'),
        kmTrasDisparo: row.readNullable<int>('km_tras_disparo'),
        intervaloDias: row.readNullable<int>('intervalo_dias'),
        intervaloHoras: row.readNullable<int>('intervalo_horas'),
        avisoPct: row.read<int>('aviso_pct'),
        datosRequeridos: row.read<String>('datos_requeridos'),
        sistema: row.read<String>('sistema'),
        posicion: row.readNullable<String>('posicion'),
        eje: row.readNullable<int>('eje'),
        tecnico: row.readNullable<String>('tecnico'),
      ),
    );
  }

  Selectable<UltimasInspeccionesResult> ultimasInspecciones() {
    return customSelect(
      'SELECT x.vehiculo_id, x.posicion_id, x.resultado, pos.nombre AS posicion, pos.eje FROM (SELECT i.vehiculo_id, i.posicion_id, i.resultado, row_number() OVER (PARTITION BY i.posicion_id ORDER BY i.realizado_en DESC) AS orden FROM intervenciones AS i WHERE i.tipo = \'inspeccion\' AND i.anulado_por IS NULL AND i.posicion_id IS NOT NULL) AS x INNER JOIN posiciones AS pos ON pos.id = x.posicion_id AND pos.activo WHERE x.orden = 1 AND x.resultado IN (\'rechazado\', \'observacion\')',
      variables: [],
      readsFrom: {this.posiciones, this.intervenciones},
    ).map(
      (QueryRow row) => UltimasInspeccionesResult(
        vehiculoId: row.read<String>('vehiculo_id'),
        posicionId: row.readNullable<String>('posicion_id'),
        resultado: row.readNullable<String>('resultado'),
        posicion: row.read<String>('posicion'),
        eje: row.readNullable<int>('eje'),
      ),
    );
  }

  Selectable<EnganchesResult> enganches() {
    return customSelect(
      'SELECT a.id, a.tracto_id, a.remolque_id, t.placa AS tracto FROM acoples AS a INNER JOIN vehiculos AS t ON t.id = a.tracto_id WHERE a.hasta IS NULL',
      variables: [],
      readsFrom: {this.acoples, this.vehiculos},
    ).map(
      (QueryRow row) => EnganchesResult(
        id: row.read<String>('id'),
        tractoId: row.read<String>('tracto_id'),
        remolqueId: row.read<String>('remolque_id'),
        tracto: row.read<String>('tracto'),
      ),
    );
  }

  Selectable<PorPlacaResult> porPlaca(String placa) {
    return customSelect(
      'SELECT id, activo FROM vehiculos WHERE placa = ?1',
      variables: [Variable<String>(placa)],
      readsFrom: {this.vehiculos},
    ).map(
      (QueryRow row) => PorPlacaResult(
        id: row.read<String>('id'),
        activo: row.read<bool>('activo'),
      ),
    );
  }

  Selectable<ConductoresResult> conductores() {
    return customSelect(
      'SELECT id, nombre FROM usuarios WHERE rol = \'conductor\' AND activo ORDER BY nombre',
      variables: [],
      readsFrom: {this.usuarios},
    ).map(
      (QueryRow row) => ConductoresResult(
        id: row.read<String>('id'),
        nombre: row.read<String>('nombre'),
      ),
    );
  }

  Selectable<NovedadesAbiertasResult> novedadesAbiertas() {
    return customSelect(
      'SELECT n.id, n.descripcion, n.reportado_por, v.placa FROM novedades AS n INNER JOIN vehiculos AS v ON v.id = n.vehiculo_id WHERE n.estado = \'abierta\'',
      variables: [],
      readsFrom: {this.novedades, this.vehiculos},
    ).map(
      (QueryRow row) => NovedadesAbiertasResult(
        id: row.read<String>('id'),
        descripcion: row.read<String>('descripcion'),
        reportadoPor: row.read<String>('reportado_por'),
        placa: row.read<String>('placa'),
      ),
    );
  }

  Selectable<Usuario> todosLosUsuarios() {
    return customSelect(
      'SELECT * FROM usuarios ORDER BY activo DESC, nombre',
      variables: [],
      readsFrom: {this.usuarios},
    ).asyncMap(this.usuarios.mapFromRow);
  }

  Selectable<PlantillasTareaData> plantillas() {
    return customSelect(
      'SELECT * FROM plantillas_tarea ORDER BY activo DESC, nombre',
      variables: [],
      readsFrom: {this.plantillasTarea},
    ).asyncMap(this.plantillasTarea.mapFromRow);
  }

  Selectable<TiposPiezaData> todosLosTipos() {
    return customSelect(
      'SELECT * FROM tipos_pieza ORDER BY activo DESC, nombre',
      variables: [],
      readsFrom: {this.tiposPieza},
    ).asyncMap(this.tiposPieza.mapFromRow);
  }

  Selectable<TecnicosResult> tecnicos() {
    return customSelect(
      'SELECT id, nombre FROM usuarios WHERE rol = \'tecnico\' AND activo ORDER BY nombre',
      variables: [],
      readsFrom: {this.usuarios},
    ).map(
      (QueryRow row) => TecnicosResult(
        id: row.read<String>('id'),
        nombre: row.read<String>('nombre'),
      ),
    );
  }

  Selectable<Posicione> posicionesDe(String vehiculo) {
    return customSelect(
      'SELECT * FROM posiciones WHERE vehiculo_id = ?1 AND activo',
      variables: [Variable<String>(vehiculo)],
      readsFrom: {this.posiciones},
    ).asyncMap(this.posiciones.mapFromRow);
  }

  Selectable<PiezaInstaladaResult> piezaInstalada(String posicion) {
    return customSelect(
      'SELECT i.id AS instalacion, i.pieza_id, p.tipo_pieza_id, tp.nombre AS tipo, p.codigo, p.marca, p.referencia, p.costo_cop, tp.vida_util_km, i.desde, i.km_desde FROM instalaciones AS i INNER JOIN piezas AS p ON p.id = i.pieza_id INNER JOIN tipos_pieza AS tp ON tp.id = p.tipo_pieza_id WHERE i.posicion_id = ?1 AND i.hasta IS NULL ORDER BY i.por_revisar, i.desde DESC LIMIT 1',
      variables: [Variable<String>(posicion)],
      readsFrom: {this.instalaciones, this.piezas, this.tiposPieza},
    ).map(
      (QueryRow row) => PiezaInstaladaResult(
        instalacion: row.read<String>('instalacion'),
        piezaId: row.read<String>('pieza_id'),
        tipoPiezaId: row.read<String>('tipo_pieza_id'),
        tipo: row.read<String>('tipo'),
        codigo: row.readNullable<String>('codigo'),
        marca: row.readNullable<String>('marca'),
        referencia: row.readNullable<String>('referencia'),
        costoCop: row.readNullable<double>('costo_cop'),
        vidaUtilKm: row.readNullable<int>('vida_util_km'),
        desde: row.read<String>('desde'),
        kmDesde: row.read<int>('km_desde'),
      ),
    );
  }

  Selectable<TiposPiezaData> tiposPara(String? tipo) {
    return customSelect(
      'SELECT * FROM tipos_pieza WHERE activo AND tipo_posicion = ?1 ORDER BY nombre',
      variables: [Variable<String>(tipo)],
      readsFrom: {this.tiposPieza},
    ).asyncMap(this.tiposPieza.mapFromRow);
  }

  Selectable<PiezasDeTipoResult> piezasDeTipo(List<String> tipos) {
    var $arrayStartIndex = 1;
    final expandedtipos = $expandVar($arrayStartIndex, tipos.length);
    $arrayStartIndex += tipos.length;
    return customSelect(
      'SELECT p.id, p.tipo_pieza_id, p.codigo, p.marca, p.referencia, p.estado, v.placa, pos.nombre AS posicion, i.id AS instalacion, i.km_desde, v.id AS vehiculo_id, v.km_actual FROM piezas AS p LEFT JOIN instalaciones AS i ON i.pieza_id = p.id AND i.hasta IS NULL LEFT JOIN posiciones AS pos ON pos.id = i.posicion_id LEFT JOIN vehiculos AS v ON v.id = pos.vehiculo_id WHERE p.tipo_pieza_id IN ($expandedtipos) AND p.codigo IS NOT NULL GROUP BY p.id ORDER BY p.codigo',
      variables: [for (var $ in tipos) Variable<String>($)],
      readsFrom: {
        this.piezas,
        this.vehiculos,
        this.posiciones,
        this.instalaciones,
      },
    ).map(
      (QueryRow row) => PiezasDeTipoResult(
        id: row.read<String>('id'),
        tipoPiezaId: row.read<String>('tipo_pieza_id'),
        codigo: row.readNullable<String>('codigo'),
        marca: row.readNullable<String>('marca'),
        referencia: row.readNullable<String>('referencia'),
        estado: row.read<String>('estado'),
        placa: row.readNullable<String>('placa'),
        posicion: row.readNullable<String>('posicion'),
        instalacion: row.readNullable<String>('instalacion'),
        kmDesde: row.readNullable<int>('km_desde'),
        vehiculoId: row.readNullable<String>('vehiculo_id'),
        kmActual: row.readNullable<int>('km_actual'),
      ),
    );
  }

  Selectable<BuscarPiezasResult> buscarPiezas(
    String texto,
    String lugar,
    bool sinPrecio,
  ) {
    return customSelect(
      'SELECT p.id, p.codigo, p.marca, p.referencia, p.costo_cop, tp.nombre AS tipo, v.placa, pos.nombre AS posicion, CASE WHEN i.id IS NOT NULL THEN \'instalada\' WHEN p.estado = \'en_bodega\' THEN \'en_bodega\' ELSE \'retirada\' END AS lugar FROM piezas AS p INNER JOIN tipos_pieza AS tp ON tp.id = p.tipo_pieza_id LEFT JOIN instalaciones AS i ON i.pieza_id = p.id AND i.hasta IS NULL LEFT JOIN posiciones AS pos ON pos.id = i.posicion_id LEFT JOIN vehiculos AS v ON v.id = pos.vehiculo_id WHERE coalesce(p.codigo, \'\') || \' \' || coalesce(p.marca, \'\') || \' \' || tp.nombre LIKE \'%\' || ?1 || \'%\' AND lugar = ?2 AND (NOT ?3 OR p.costo_cop IS NULL) GROUP BY p.id ORDER BY p.codigo LIMIT 100',
      variables: [
        Variable<String>(texto),
        Variable<String>(lugar),
        Variable<bool>(sinPrecio),
      ],
      readsFrom: {
        this.piezas,
        this.tiposPieza,
        this.vehiculos,
        this.posiciones,
        this.instalaciones,
      },
    ).map(
      (QueryRow row) => BuscarPiezasResult(
        id: row.read<String>('id'),
        codigo: row.readNullable<String>('codigo'),
        marca: row.readNullable<String>('marca'),
        referencia: row.readNullable<String>('referencia'),
        costoCop: row.readNullable<double>('costo_cop'),
        tipo: row.read<String>('tipo'),
        placa: row.readNullable<String>('placa'),
        posicion: row.readNullable<String>('posicion'),
        lugar: row.read<String>('lugar'),
      ),
    );
  }

  Selectable<ResumenRepuestosResult> resumenRepuestos() {
    return customSelect(
      'SELECT lugar, count(*) AS cuantos, coalesce(sum(costo_cop), 0) AS costo, sum(costo_cop IS NULL) AS sin_precio FROM (SELECT p.costo_cop, CASE WHEN EXISTS (SELECT 1 AS _c0 FROM instalaciones AS i WHERE i.pieza_id = p.id AND i.hasta IS NULL) THEN \'instalada\' WHEN p.estado = \'en_bodega\' THEN \'en_bodega\' ELSE \'retirada\' END AS lugar FROM piezas AS p) GROUP BY lugar',
      variables: [],
      readsFrom: {this.piezas, this.instalaciones},
    ).map(
      (QueryRow row) => ResumenRepuestosResult(
        lugar: row.read<String>('lugar'),
        cuantos: row.read<int>('cuantos'),
        costo: row.read<double>('costo'),
        sinPrecio: row.readNullable<int>('sin_precio'),
      ),
    );
  }

  Selectable<RepuestosDeResult> repuestosDe(String vehiculo) {
    return customSelect(
      'SELECT p.id, p.codigo, p.marca, p.referencia, p.costo_cop, tp.nombre AS tipo, tp.vida_util_km, pos.nombre AS posicion, i.km_desde FROM instalaciones AS i INNER JOIN piezas AS p ON p.id = i.pieza_id INNER JOIN tipos_pieza AS tp ON tp.id = p.tipo_pieza_id INNER JOIN posiciones AS pos ON pos.id = i.posicion_id WHERE pos.vehiculo_id = ?1 AND i.hasta IS NULL AND NOT i.por_revisar ORDER BY tp.nombre, pos.eje, pos.nombre',
      variables: [Variable<String>(vehiculo)],
      readsFrom: {
        this.piezas,
        this.tiposPieza,
        this.posiciones,
        this.instalaciones,
      },
    ).map(
      (QueryRow row) => RepuestosDeResult(
        id: row.read<String>('id'),
        codigo: row.readNullable<String>('codigo'),
        marca: row.readNullable<String>('marca'),
        referencia: row.readNullable<String>('referencia'),
        costoCop: row.readNullable<double>('costo_cop'),
        tipo: row.read<String>('tipo'),
        vidaUtilKm: row.readNullable<int>('vida_util_km'),
        posicion: row.read<String>('posicion'),
        kmDesde: row.read<int>('km_desde'),
      ),
    );
  }

  Selectable<DuracionPorMarcaResult> duracionPorMarca() {
    return customSelect(
      'SELECT tp.nombre AS tipo, tp.vida_util_km, trim(p.marca) AS marca, count(*) AS piezas, avg(i.km_hasta - i.km_desde) AS km, sum(CASE WHEN p.costo_cop IS NOT NULL THEN p.costo_cop END) * 1000.0 / nullif(sum(CASE WHEN p.costo_cop IS NOT NULL THEN i.km_hasta - i.km_desde END), 0) AS costo_mil_km FROM instalaciones AS i INNER JOIN piezas AS p ON p.id = i.pieza_id INNER JOIN tipos_pieza AS tp ON tp.id = p.tipo_pieza_id WHERE i.hasta IS NOT NULL AND NOT i.por_revisar AND i.km_hasta > i.km_desde AND i.motivo_retiro = \'Desgaste\' AND trim(coalesce(p.marca, \'\')) <> \'\' GROUP BY tp.nombre, upper(trim(p.marca)) ORDER BY tp.nombre, km DESC',
      variables: [],
      readsFrom: {this.tiposPieza, this.piezas, this.instalaciones},
    ).map(
      (QueryRow row) => DuracionPorMarcaResult(
        tipo: row.read<String>('tipo'),
        vidaUtilKm: row.readNullable<int>('vida_util_km'),
        marca: row.readNullable<String>('marca'),
        piezas: row.read<int>('piezas'),
        km: row.readNullable<double>('km'),
        costoMilKm: row.readNullable<double>('costo_mil_km'),
      ),
    );
  }

  Selectable<FichaDePiezaResult> fichaDePieza(String id) {
    return customSelect(
      'SELECT p.*, tp.nombre AS tipo, pr.nombre AS proveedor, pr.nit AS proveedor_nit, fc.numero AS numero_factura FROM piezas AS p INNER JOIN tipos_pieza AS tp ON tp.id = p.tipo_pieza_id LEFT JOIN proveedores AS pr ON pr.id = p.proveedor_id LEFT JOIN facturas_compra AS fc ON fc.id = p.factura_compra_id WHERE p.id = ?1',
      variables: [Variable<String>(id)],
      readsFrom: {
        this.tiposPieza,
        this.proveedores,
        this.facturasCompra,
        this.piezas,
      },
    ).map(
      (QueryRow row) => FichaDePiezaResult(
        id: row.read<String>('id'),
        tipoPiezaId: row.read<String>('tipo_pieza_id'),
        codigo: row.readNullable<String>('codigo'),
        marca: row.readNullable<String>('marca'),
        referencia: row.readNullable<String>('referencia'),
        proveedorId: row.readNullable<String>('proveedor_id'),
        lote: row.readNullable<String>('lote'),
        costoCop: row.readNullable<double>('costo_cop'),
        fechaCompra: row.readNullable<String>('fecha_compra'),
        factura: row.readNullable<String>('factura'),
        estado: row.read<String>('estado'),
        facturaCompraId: row.readNullable<String>('factura_compra_id'),
        tipo: row.read<String>('tipo'),
        proveedor: row.readNullable<String>('proveedor'),
        proveedorNit: row.readNullable<String>('proveedor_nit'),
        numeroFactura: row.readNullable<String>('numero_factura'),
      ),
    );
  }

  Selectable<InstalacionesDeResult> instalacionesDe(String pieza) {
    return customSelect(
      'SELECT i.id, i.desde, i.km_desde, i.hasta, i.km_hasta, i.motivo_retiro, i.por_revisar, v.placa, pos.nombre AS posicion, v.km_actual FROM instalaciones AS i INNER JOIN posiciones AS pos ON pos.id = i.posicion_id INNER JOIN vehiculos AS v ON v.id = pos.vehiculo_id WHERE i.pieza_id = ?1 ORDER BY i.desde DESC',
      variables: [Variable<String>(pieza)],
      readsFrom: {this.instalaciones, this.vehiculos, this.posiciones},
    ).map(
      (QueryRow row) => InstalacionesDeResult(
        id: row.read<String>('id'),
        desde: row.read<String>('desde'),
        kmDesde: row.read<int>('km_desde'),
        hasta: row.readNullable<String>('hasta'),
        kmHasta: row.readNullable<int>('km_hasta'),
        motivoRetiro: row.readNullable<String>('motivo_retiro'),
        porRevisar: row.read<bool>('por_revisar'),
        placa: row.read<String>('placa'),
        posicion: row.read<String>('posicion'),
        kmActual: row.read<int>('km_actual'),
      ),
    );
  }

  Selectable<Proveedore> todosLosProveedores() {
    return customSelect(
      'SELECT * FROM proveedores ORDER BY nombre',
      variables: [],
      readsFrom: {this.proveedores},
    ).asyncMap(this.proveedores.mapFromRow);
  }

  Selectable<LasFacturasResult> lasFacturas() {
    return customSelect(
      'SELECT f.*, pr.nombre AS proveedor, pr.nit, (SELECT count(*) FROM piezas AS p WHERE p.factura_compra_id = f.id) AS repuestos, (SELECT coalesce(sum(p.costo_cop), 0) FROM piezas AS p WHERE p.factura_compra_id = f.id) AS valor_repuestos, (SELECT count(*) FROM gastos AS g WHERE g.factura_compra_id = f.id AND g.anulado_por IS NULL) AS gastos, (SELECT coalesce(sum(g.valor_cop), 0) FROM gastos AS g WHERE g.factura_compra_id = f.id AND g.anulado_por IS NULL) AS valor_gastos FROM facturas_compra AS f LEFT JOIN proveedores AS pr ON pr.id = f.proveedor_id ORDER BY f.anulado_por IS NOT NULL, f.fecha DESC, f.numero',
      variables: [],
      readsFrom: {
        this.proveedores,
        this.piezas,
        this.facturasCompra,
        this.gastos,
      },
    ).map(
      (QueryRow row) => LasFacturasResult(
        id: row.read<String>('id'),
        proveedorId: row.readNullable<String>('proveedor_id'),
        numero: row.read<String>('numero'),
        fecha: row.read<String>('fecha'),
        tipoSoporte: row.readNullable<String>('tipo_soporte'),
        codigoUnico: row.readNullable<String>('codigo_unico'),
        subtotalCop: row.readNullable<double>('subtotal_cop'),
        ivaCop: row.readNullable<double>('iva_cop'),
        totalCop: row.readNullable<double>('total_cop'),
        formaPago: row.readNullable<String>('forma_pago'),
        retencionCop: row.readNullable<double>('retencion_cop'),
        anuladoPor: row.readNullable<String>('anulado_por'),
        motivoAnulacion: row.readNullable<String>('motivo_anulacion'),
        creadoPor: row.readNullable<String>('creado_por'),
        proveedor: row.readNullable<String>('proveedor'),
        nit: row.readNullable<String>('nit'),
        repuestos: row.read<int>('repuestos'),
        valorRepuestos: row.read<double>('valor_repuestos'),
        gastos: row.read<int>('gastos'),
        valorGastos: row.read<int>('valor_gastos'),
      ),
    );
  }

  Selectable<LoDeLaFacturaResult> loDeLaFactura(String? factura) {
    return customSelect(
      'SELECT \'repuesto\' AS que, p.id, trim(tp.nombre || \' \' || coalesce(p.marca, \'\') || \' \' || coalesce(p.referencia, \'\')) AS nombre, p.costo_cop AS valor FROM piezas AS p INNER JOIN tipos_pieza AS tp ON tp.id = p.tipo_pieza_id WHERE p.factura_compra_id = ?1 UNION ALL SELECT \'gasto\', g.id, coalesce(g.descripcion, g.categoria), g.valor_cop FROM gastos AS g WHERE g.factura_compra_id = ?1 AND g.anulado_por IS NULL',
      variables: [Variable<String>(factura)],
      readsFrom: {this.piezas, this.tiposPieza, this.gastos},
    ).map(
      (QueryRow row) => LoDeLaFacturaResult(
        que: row.read<String>('que'),
        id: row.read<String>('id'),
        nombre: row.read<String>('nombre'),
        valor: row.readNullable<double>('valor'),
      ),
    );
  }

  Selectable<Proveedore> elProveedor(String id) {
    return customSelect(
      'SELECT * FROM proveedores WHERE id = ?1',
      variables: [Variable<String>(id)],
      readsFrom: {this.proveedores},
    ).asyncMap(this.proveedores.mapFromRow);
  }

  Selectable<ListaPreciosResult> listaPrecios() {
    return customSelect(
      'SELECT r.*, tp.nombre AS tipo, pr.nombre AS proveedor FROM precios_repuesto AS r INNER JOIN tipos_pieza AS tp ON tp.id = r.tipo_pieza_id LEFT JOIN proveedores AS pr ON pr.id = r.proveedor_id ORDER BY r.activo DESC, tp.nombre, r.marca, r.referencia, r.precio_cop',
      variables: [],
      readsFrom: {this.tiposPieza, this.proveedores, this.preciosRepuesto},
    ).map(
      (QueryRow row) => ListaPreciosResult(
        id: row.read<String>('id'),
        tipoPiezaId: row.read<String>('tipo_pieza_id'),
        marca: row.read<String>('marca'),
        referencia: row.read<String>('referencia'),
        proveedorId: row.readNullable<String>('proveedor_id'),
        precioCop: row.read<double>('precio_cop'),
        fecha: row.read<String>('fecha'),
        activo: row.read<bool>('activo'),
        tipo: row.read<String>('tipo'),
        proveedor: row.readNullable<String>('proveedor'),
      ),
    );
  }

  Selectable<ComprasConPrecioResult> comprasConPrecio() {
    return customSelect(
      'SELECT p.tipo_pieza_id, p.marca, p.referencia, p.proveedor_id, pr.nombre AS proveedor, p.costo_cop, coalesce(p.fecha_compra, (SELECT min(i.desde) FROM instalaciones AS i WHERE i.pieza_id = p.id)) AS fecha FROM piezas AS p LEFT JOIN proveedores AS pr ON pr.id = p.proveedor_id WHERE p.referencia IS NOT NULL AND p.costo_cop > 0',
      variables: [],
      readsFrom: {this.piezas, this.proveedores, this.instalaciones},
    ).map(
      (QueryRow row) => ComprasConPrecioResult(
        tipoPiezaId: row.read<String>('tipo_pieza_id'),
        marca: row.readNullable<String>('marca'),
        referencia: row.readNullable<String>('referencia'),
        proveedorId: row.readNullable<String>('proveedor_id'),
        proveedor: row.readNullable<String>('proveedor'),
        costoCop: row.readNullable<double>('costo_cop'),
        fecha: row.readNullable<String>('fecha'),
      ),
    );
  }

  Selectable<GastosDesdeResult> gastosDesde(String desde) {
    return customSelect(
      'SELECT p.id, v.id AS vehiculo_id, v.placa, tp.nombre AS clase, p.marca, pr.nombre AS proveedor, p.costo_cop, min(i.realizado_en) AS fecha FROM intervenciones AS i INNER JOIN piezas AS p ON p.id = i.pieza_entra_id INNER JOIN tipos_pieza AS tp ON tp.id = p.tipo_pieza_id INNER JOIN vehiculos AS v ON v.id = i.vehiculo_id LEFT JOIN proveedores AS pr ON pr.id = p.proveedor_id WHERE i.tipo = \'cambio_pieza\' AND i.anulado_por IS NULL AND i.realizado_en >= ?1 AND NOT EXISTS (SELECT 1 AS _c0 FROM instalaciones AS x WHERE x.pieza_id = p.id AND julianday(x.desde) < julianday(i.realizado_en)) GROUP BY p.id',
      variables: [Variable<String>(desde)],
      readsFrom: {
        this.piezas,
        this.vehiculos,
        this.tiposPieza,
        this.proveedores,
        this.intervenciones,
        this.instalaciones,
      },
    ).map(
      (QueryRow row) => GastosDesdeResult(
        id: row.read<String>('id'),
        vehiculoId: row.read<String>('vehiculo_id'),
        placa: row.read<String>('placa'),
        clase: row.read<String>('clase'),
        marca: row.readNullable<String>('marca'),
        proveedor: row.readNullable<String>('proveedor'),
        costoCop: row.readNullable<double>('costo_cop'),
        fecha: row.readNullable<String>('fecha'),
      ),
    );
  }

  Selectable<RecorridoDesdeResult> recorridoDesde(String desde) {
    return customSelect(
      'SELECT v.id, max(l.km) - coalesce(max(CASE WHEN l.leido_en < ?1 THEN l.km END), min(l.km)) AS km FROM vehiculos AS v INNER JOIN lecturas_km AS l ON l.vehiculo_id = v.id AND l.anulado_por IS NULL AND l.por_revisar = 0 GROUP BY v.id',
      variables: [Variable<String>(desde)],
      readsFrom: {this.vehiculos, this.lecturasKm},
    ).map(
      (QueryRow row) => RecorridoDesdeResult(
        id: row.read<String>('id'),
        km: row.readNullable<int>('km'),
      ),
    );
  }

  Selectable<int> codigoUsado(String? codigo) {
    return customSelect(
      'SELECT count(*) AS _c0 FROM piezas WHERE upper(codigo) = ?1',
      variables: [Variable<String>(codigo)],
      readsFrom: {this.piezas},
    ).map((QueryRow row) => row.read<int>('_c0'));
  }

  Selectable<DerivadasDeResult> derivadasDe(String tipo, String vehiculo) {
    return customSelect(
      'SELECT nombre, km_tras_disparo FROM plantillas_tarea WHERE activo AND disparador = \'cambio:\' || ?1 AND km_tras_disparo IS NOT NULL AND (aplica_a IS NULL OR aplica_a LIKE \'%"\' || (SELECT v.tipo FROM vehiculos AS v WHERE v.id = ?2) || \'"%\')',
      variables: [Variable<String>(tipo), Variable<String>(vehiculo)],
      readsFrom: {this.plantillasTarea, this.vehiculos},
    ).map(
      (QueryRow row) => DerivadasDeResult(
        nombre: row.read<String>('nombre'),
        kmTrasDisparo: row.readNullable<int>('km_tras_disparo'),
      ),
    );
  }

  Selectable<TrabajosDeResult> trabajosDe(String? posicion) {
    return customSelect(
      'SELECT i.id, i.tipo, i.km, i.realizado_en, i.resultado, i.observaciones, pt.nombre AS tarea, u.nombre AS quien, (SELECT count(*) FROM fotos AS f WHERE f.intervencion_id = i.id) AS fotos FROM intervenciones AS i LEFT JOIN tareas_programadas AS t ON t.id = i.tarea_id LEFT JOIN plantillas_tarea AS pt ON pt.id = t.plantilla_id LEFT JOIN usuarios AS u ON u.id = i.realizado_por WHERE i.posicion_id = ?1 AND i.anulado_por IS NULL ORDER BY i.realizado_en DESC LIMIT 10',
      variables: [Variable<String>(posicion)],
      readsFrom: {
        this.intervenciones,
        this.plantillasTarea,
        this.usuarios,
        this.fotos,
        this.tareasProgramadas,
      },
    ).map(
      (QueryRow row) => TrabajosDeResult(
        id: row.read<String>('id'),
        tipo: row.read<String>('tipo'),
        km: row.read<int>('km'),
        realizadoEn: row.read<String>('realizado_en'),
        resultado: row.readNullable<String>('resultado'),
        observaciones: row.readNullable<String>('observaciones'),
        tarea: row.readNullable<String>('tarea'),
        quien: row.readNullable<String>('quien'),
        fotos: row.read<int>('fotos'),
      ),
    );
  }

  Selectable<CambiosDeResult> cambiosDe(String vehiculo) {
    return customSelect(
      'SELECT i.id, i.tipo, i.resultado, i.realizado_en, pos.nombre AS posicion, coalesce(padre.codigo, pos.codigo) AS dibujada, pt.nombre AS tarea, u.nombre AS quien, EXISTS (SELECT 1 AS _c0 FROM cambios_vistos AS c WHERE c.id = i.id) AS visto FROM intervenciones AS i LEFT JOIN posiciones AS pos ON pos.id = i.posicion_id LEFT JOIN posiciones AS padre ON padre.id = pos.padre_id LEFT JOIN tareas_programadas AS t ON t.id = i.tarea_id LEFT JOIN plantillas_tarea AS pt ON pt.id = t.plantilla_id LEFT JOIN usuarios AS u ON u.id = i.realizado_por WHERE i.vehiculo_id = ?1 AND i.anulado_por IS NULL ORDER BY i.realizado_en DESC, i.id DESC LIMIT 30',
      variables: [Variable<String>(vehiculo)],
      readsFrom: {
        this.intervenciones,
        this.posiciones,
        this.plantillasTarea,
        this.usuarios,
        this.cambiosVistos,
        this.tareasProgramadas,
      },
    ).map(
      (QueryRow row) => CambiosDeResult(
        id: row.read<String>('id'),
        tipo: row.read<String>('tipo'),
        resultado: row.readNullable<String>('resultado'),
        realizadoEn: row.read<String>('realizado_en'),
        posicion: row.readNullable<String>('posicion'),
        dibujada: row.readNullable<String>('dibujada'),
        tarea: row.readNullable<String>('tarea'),
        quien: row.readNullable<String>('quien'),
        visto: row.read<bool>('visto'),
      ),
    );
  }

  Selectable<NovedadesDeResult> novedadesDe(String vehiculo) {
    return customSelect(
      'SELECT n.id, n.descripcion, n.reportado_en, u.nombre AS quien, (SELECT count(*) FROM fotos AS f WHERE f.novedad_id = n.id) AS fotos FROM novedades AS n LEFT JOIN usuarios AS u ON u.id = n.reportado_por WHERE n.vehiculo_id = ?1 AND n.estado = \'abierta\' ORDER BY n.reportado_en DESC',
      variables: [Variable<String>(vehiculo)],
      readsFrom: {this.novedades, this.usuarios, this.fotos},
    ).map(
      (QueryRow row) => NovedadesDeResult(
        id: row.read<String>('id'),
        descripcion: row.read<String>('descripcion'),
        reportadoEn: row.read<String>('reportado_en'),
        quien: row.readNullable<String>('quien'),
        fotos: row.read<int>('fotos'),
      ),
    );
  }

  Selectable<FotosDeResult> fotosDe(String? registro) {
    return customSelect(
      'SELECT f.id, f.subida, f.tomada_en, p.jpeg FROM fotos AS f LEFT JOIN fotos_pendientes AS p ON p.id = f.id WHERE f.intervencion_id = ?1 OR f.novedad_id = ?1 ORDER BY f.tomada_en',
      variables: [Variable<String>(registro)],
      readsFrom: {this.fotos, this.fotosPendientes},
    ).map(
      (QueryRow row) => FotosDeResult(
        id: row.read<String>('id'),
        subida: row.read<bool>('subida'),
        tomadaEn: row.read<String>('tomada_en'),
        jpeg: row.readNullable<Uint8List>('jpeg'),
      ),
    );
  }

  Selectable<PapelesResult> papeles() {
    return customSelect(
      'SELECT d.id, d.vehiculo_id, d.usuario_id, d.tipo, d.nombre, d.numero, d.entidad, d.vence, v.placa, u.nombre AS persona FROM documentos AS d LEFT JOIN vehiculos AS v ON v.id = d.vehiculo_id LEFT JOIN usuarios AS u ON u.id = d.usuario_id WHERE d.activo AND coalesce(v.activo, u.activo, 0) ORDER BY d.vence',
      variables: [],
      readsFrom: {this.documentos, this.vehiculos, this.usuarios},
    ).map(
      (QueryRow row) => PapelesResult(
        id: row.read<String>('id'),
        vehiculoId: row.readNullable<String>('vehiculo_id'),
        usuarioId: row.readNullable<String>('usuario_id'),
        tipo: row.read<String>('tipo'),
        nombre: row.readNullable<String>('nombre'),
        numero: row.readNullable<String>('numero'),
        entidad: row.readNullable<String>('entidad'),
        vence: row.read<String>('vence'),
        placa: row.readNullable<String>('placa'),
        persona: row.readNullable<String>('persona'),
      ),
    );
  }

  Selectable<ComprasResult> compras() {
    return customSelect(
      'SELECT s.id, s.descripcion, s.cantidad, s.valor_cop, s.estado, s.pedido_por, s.respuesta, s.creado_en, s.respondida_en, s.respondida_por, v.placa, p.nombre AS pidio, r.nombre AS respondio FROM solicitudes AS s LEFT JOIN vehiculos AS v ON v.id = s.vehiculo_id LEFT JOIN usuarios AS p ON p.id = s.pedido_por LEFT JOIN usuarios AS r ON r.id = s.respondida_por ORDER BY s.creado_en DESC',
      variables: [],
      readsFrom: {this.solicitudes, this.vehiculos, this.usuarios},
    ).map(
      (QueryRow row) => ComprasResult(
        id: row.read<String>('id'),
        descripcion: row.read<String>('descripcion'),
        cantidad: row.read<int>('cantidad'),
        valorCop: row.readNullable<int>('valor_cop'),
        estado: row.read<String>('estado'),
        pedidoPor: row.read<String>('pedido_por'),
        respuesta: row.readNullable<String>('respuesta'),
        creadoEn: row.read<String>('creado_en'),
        respondidaEn: row.readNullable<String>('respondida_en'),
        respondidaPor: row.readNullable<String>('respondida_por'),
        placa: row.readNullable<String>('placa'),
        pidio: row.readNullable<String>('pidio'),
        respondio: row.readNullable<String>('respondio'),
      ),
    );
  }

  Selectable<PagosResult> pagos() {
    return customSelect(
      'SELECT g.id, g.vehiculo_id, g.categoria, g.descripcion, g.valor_cop, g.fecha, coalesce(pr.nombre, g.proveedor) AS proveedor, coalesce(fc.numero, g.factura) AS factura, g.anulado_por, g.motivo_anulacion, v.placa, g.factura_compra_id FROM gastos AS g LEFT JOIN vehiculos AS v ON v.id = g.vehiculo_id LEFT JOIN proveedores AS pr ON pr.id = g.proveedor_id LEFT JOIN facturas_compra AS fc ON fc.id = g.factura_compra_id ORDER BY g.fecha DESC, g.id DESC',
      variables: [],
      readsFrom: {
        this.gastos,
        this.proveedores,
        this.facturasCompra,
        this.vehiculos,
      },
    ).map(
      (QueryRow row) => PagosResult(
        id: row.read<String>('id'),
        vehiculoId: row.readNullable<String>('vehiculo_id'),
        categoria: row.read<String>('categoria'),
        descripcion: row.readNullable<String>('descripcion'),
        valorCop: row.read<int>('valor_cop'),
        fecha: row.read<String>('fecha'),
        proveedor: row.readNullable<String>('proveedor'),
        factura: row.readNullable<String>('factura'),
        anuladoPor: row.readNullable<String>('anulado_por'),
        motivoAnulacion: row.readNullable<String>('motivo_anulacion'),
        placa: row.readNullable<String>('placa'),
        facturaCompraId: row.readNullable<String>('factura_compra_id'),
      ),
    );
  }

  Selectable<RepuestosPuestosResult> repuestosPuestos() {
    return customSelect(
      'SELECT p.id, p.costo_cop, min(i.desde) AS desde, pos.vehiculo_id, v.placa FROM instalaciones AS i INNER JOIN piezas AS p ON p.id = i.pieza_id INNER JOIN posiciones AS pos ON pos.id = i.posicion_id INNER JOIN vehiculos AS v ON v.id = pos.vehiculo_id WHERE NOT i.por_revisar GROUP BY p.id',
      variables: [],
      readsFrom: {
        this.piezas,
        this.instalaciones,
        this.posiciones,
        this.vehiculos,
      },
    ).map(
      (QueryRow row) => RepuestosPuestosResult(
        id: row.read<String>('id'),
        costoCop: row.readNullable<double>('costo_cop'),
        desde: row.readNullable<String>('desde'),
        vehiculoId: row.read<String>('vehiculo_id'),
        placa: row.read<String>('placa'),
      ),
    );
  }

  Selectable<InventarioResult> inventario() {
    return customSelect(
      'SELECT tp.id, tp.nombre, tp.minimo_bodega, count(p.id) AS hay, coalesce(sum(p.costo_cop), 0) AS costo FROM tipos_pieza AS tp LEFT JOIN piezas AS p ON p.tipo_pieza_id = tp.id AND p.estado = \'en_bodega\' AND NOT EXISTS (SELECT 1 AS _c0 FROM instalaciones AS i WHERE i.pieza_id = p.id AND i.hasta IS NULL) WHERE tp.activo GROUP BY tp.id HAVING hay > 0 OR tp.minimo_bodega IS NOT NULL ORDER BY tp.nombre',
      variables: [],
      readsFrom: {this.tiposPieza, this.piezas, this.instalaciones},
    ).map(
      (QueryRow row) => InventarioResult(
        id: row.read<String>('id'),
        nombre: row.read<String>('nombre'),
        minimoBodega: row.readNullable<int>('minimo_bodega'),
        hay: row.read<int>('hay'),
        costo: row.read<double>('costo'),
      ),
    );
  }

  Selectable<EnBodegaResult> enBodega() {
    return customSelect(
      'SELECT p.id, p.tipo_pieza_id, tp.nombre AS clase, p.codigo, p.marca, p.referencia, p.costo_cop FROM piezas AS p INNER JOIN tipos_pieza AS tp ON tp.id = p.tipo_pieza_id WHERE p.estado = \'en_bodega\' AND NOT EXISTS (SELECT 1 AS _c0 FROM instalaciones AS i WHERE i.pieza_id = p.id AND i.hasta IS NULL) ORDER BY tp.nombre, p.marca, p.referencia, p.fecha_compra, p.id',
      variables: [],
      readsFrom: {this.piezas, this.tiposPieza, this.instalaciones},
    ).map(
      (QueryRow row) => EnBodegaResult(
        id: row.read<String>('id'),
        tipoPiezaId: row.read<String>('tipo_pieza_id'),
        clase: row.read<String>('clase'),
        codigo: row.readNullable<String>('codigo'),
        marca: row.readNullable<String>('marca'),
        referencia: row.readNullable<String>('referencia'),
        costoCop: row.readNullable<double>('costo_cop'),
      ),
    );
  }

  Selectable<LosInventariosResult> losInventarios() {
    return customSelect(
      'SELECT i.*, u.nombre AS quien FROM inventarios AS i LEFT JOIN usuarios AS u ON u.id = i.creado_por ORDER BY i.contado_en DESC',
      variables: [],
      readsFrom: {this.usuarios, this.inventarios},
    ).map(
      (QueryRow row) => LosInventariosResult(
        id: row.read<String>('id'),
        contadoEn: row.read<String>('contado_en'),
        lineas: row.read<String>('lineas'),
        nota: row.readNullable<String>('nota'),
        creadoPor: row.readNullable<String>('creado_por'),
        anuladoPor: row.readNullable<String>('anulado_por'),
        motivoAnulacion: row.readNullable<String>('motivo_anulacion'),
        quien: row.readNullable<String>('quien'),
      ),
    );
  }

  Selectable<FotosPorSubirResult> fotosPorSubir() {
    return customSelect(
      'SELECT id, error FROM fotos_pendientes',
      variables: [],
      readsFrom: {this.fotosPendientes},
    ).map(
      (QueryRow row) => FotosPorSubirResult(
        id: row.read<String>('id'),
        error: row.readNullable<String>('error'),
      ),
    );
  }

  Selectable<FotosPendiente> siguienteFoto() {
    return customSelect(
      'SELECT * FROM fotos_pendientes WHERE error IS NULL AND id NOT IN (SELECT fila_id FROM outbox) LIMIT 1',
      variables: [],
      readsFrom: {this.fotosPendientes, this.outbox},
    ).asyncMap(this.fotosPendientes.mapFromRow);
  }

  Selectable<OutboxData> cola() {
    return customSelect(
      'SELECT * FROM outbox ORDER BY n',
      variables: [],
      readsFrom: {this.outbox},
    ).asyncMap(this.outbox.mapFromRow);
  }

  Selectable<OutboxData> porEnviar() {
    return customSelect(
      'SELECT * FROM outbox WHERE motivo IS NULL ORDER BY n',
      variables: [],
      readsFrom: {this.outbox},
    ).asyncMap(this.outbox.mapFromRow);
  }

  Selectable<EstadoSyncData> leerEstado() {
    return customSelect(
      'SELECT * FROM estado_sync',
      variables: [],
      readsFrom: {this.estadoSync},
    ).asyncMap(this.estadoSync.mapFromRow);
  }

  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    empresas,
    usuarios,
    vehiculos,
    acoples,
    posiciones,
    posicionesVehiculo,
    lecturasKm,
    lecturasVehiculo,
    tiposPieza,
    plantillasTarea,
    proveedores,
    preciosRepuesto,
    piezas,
    instalaciones,
    instalacionesPosicion,
    tareasProgramadas,
    tareasVehiculo,
    intervenciones,
    intervencionesPosicion,
    intervencionesVehiculo,
    novedades,
    fotos,
    documentos,
    solicitudes,
    gastos,
    facturasCompra,
    inventarios,
    conteo,
    outbox,
    fotosPendientes,
    avisados,
    cambiosVistos,
    estadoSync,
  ];
}

typedef $EmpresasCreateCompanionBuilder =
    EmpresasCompanion Function({
      required String id,
      required String nombre,
      Value<bool> comparteDesgaste,
      Value<int?> aprobarDesde,
      Value<bool> adminAgregaVehiculos,
      Value<int> rowid,
    });
typedef $EmpresasUpdateCompanionBuilder =
    EmpresasCompanion Function({
      Value<String> id,
      Value<String> nombre,
      Value<bool> comparteDesgaste,
      Value<int?> aprobarDesde,
      Value<bool> adminAgregaVehiculos,
      Value<int> rowid,
    });

class $EmpresasFilterComposer extends Composer<_$BaseLocal, Empresas> {
  $EmpresasFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get comparteDesgaste => $composableBuilder(
    column: $table.comparteDesgaste,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get aprobarDesde => $composableBuilder(
    column: $table.aprobarDesde,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get adminAgregaVehiculos => $composableBuilder(
    column: $table.adminAgregaVehiculos,
    builder: (column) => ColumnFilters(column),
  );
}

class $EmpresasOrderingComposer extends Composer<_$BaseLocal, Empresas> {
  $EmpresasOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get comparteDesgaste => $composableBuilder(
    column: $table.comparteDesgaste,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get aprobarDesde => $composableBuilder(
    column: $table.aprobarDesde,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get adminAgregaVehiculos => $composableBuilder(
    column: $table.adminAgregaVehiculos,
    builder: (column) => ColumnOrderings(column),
  );
}

class $EmpresasAnnotationComposer extends Composer<_$BaseLocal, Empresas> {
  $EmpresasAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<bool> get comparteDesgaste => $composableBuilder(
    column: $table.comparteDesgaste,
    builder: (column) => column,
  );

  GeneratedColumn<int> get aprobarDesde => $composableBuilder(
    column: $table.aprobarDesde,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get adminAgregaVehiculos => $composableBuilder(
    column: $table.adminAgregaVehiculos,
    builder: (column) => column,
  );
}

class $EmpresasTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Empresas,
          Empresa,
          $EmpresasFilterComposer,
          $EmpresasOrderingComposer,
          $EmpresasAnnotationComposer,
          $EmpresasCreateCompanionBuilder,
          $EmpresasUpdateCompanionBuilder,
          (Empresa, BaseReferences<_$BaseLocal, Empresas, Empresa>),
          Empresa,
          PrefetchHooks Function()
        > {
  $EmpresasTableManager(_$BaseLocal db, Empresas table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $EmpresasFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $EmpresasOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $EmpresasAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<bool> comparteDesgaste = const Value.absent(),
                Value<int?> aprobarDesde = const Value.absent(),
                Value<bool> adminAgregaVehiculos = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EmpresasCompanion(
                id: id,
                nombre: nombre,
                comparteDesgaste: comparteDesgaste,
                aprobarDesde: aprobarDesde,
                adminAgregaVehiculos: adminAgregaVehiculos,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nombre,
                Value<bool> comparteDesgaste = const Value.absent(),
                Value<int?> aprobarDesde = const Value.absent(),
                Value<bool> adminAgregaVehiculos = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EmpresasCompanion.insert(
                id: id,
                nombre: nombre,
                comparteDesgaste: comparteDesgaste,
                aprobarDesde: aprobarDesde,
                adminAgregaVehiculos: adminAgregaVehiculos,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Empresas, Empresa>(table),
                  BaseReferences<_$BaseLocal, Empresas, Empresa>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $EmpresasProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Empresas,
      Empresa,
      $EmpresasFilterComposer,
      $EmpresasOrderingComposer,
      $EmpresasAnnotationComposer,
      $EmpresasCreateCompanionBuilder,
      $EmpresasUpdateCompanionBuilder,
      (Empresa, BaseReferences<_$BaseLocal, Empresas, Empresa>),
      Empresa,
      PrefetchHooks Function()
    >;
typedef $UsuariosCreateCompanionBuilder =
    UsuariosCompanion Function({
      required String id,
      required String nombre,
      required String rol,
      Value<bool> activo,
      Value<String?> correo,
      Value<String?> telefono,
      Value<String?> jefeId,
      Value<bool> superusuario,
      Value<int> rowid,
    });
typedef $UsuariosUpdateCompanionBuilder =
    UsuariosCompanion Function({
      Value<String> id,
      Value<String> nombre,
      Value<String> rol,
      Value<bool> activo,
      Value<String?> correo,
      Value<String?> telefono,
      Value<String?> jefeId,
      Value<bool> superusuario,
      Value<int> rowid,
    });

class $UsuariosFilterComposer extends Composer<_$BaseLocal, Usuarios> {
  $UsuariosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rol => $composableBuilder(
    column: $table.rol,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get correo => $composableBuilder(
    column: $table.correo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get telefono => $composableBuilder(
    column: $table.telefono,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jefeId => $composableBuilder(
    column: $table.jefeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get superusuario => $composableBuilder(
    column: $table.superusuario,
    builder: (column) => ColumnFilters(column),
  );
}

class $UsuariosOrderingComposer extends Composer<_$BaseLocal, Usuarios> {
  $UsuariosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rol => $composableBuilder(
    column: $table.rol,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get correo => $composableBuilder(
    column: $table.correo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get telefono => $composableBuilder(
    column: $table.telefono,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jefeId => $composableBuilder(
    column: $table.jefeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get superusuario => $composableBuilder(
    column: $table.superusuario,
    builder: (column) => ColumnOrderings(column),
  );
}

class $UsuariosAnnotationComposer extends Composer<_$BaseLocal, Usuarios> {
  $UsuariosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get rol =>
      $composableBuilder(column: $table.rol, builder: (column) => column);

  GeneratedColumn<bool> get activo =>
      $composableBuilder(column: $table.activo, builder: (column) => column);

  GeneratedColumn<String> get correo =>
      $composableBuilder(column: $table.correo, builder: (column) => column);

  GeneratedColumn<String> get telefono =>
      $composableBuilder(column: $table.telefono, builder: (column) => column);

  GeneratedColumn<String> get jefeId =>
      $composableBuilder(column: $table.jefeId, builder: (column) => column);

  GeneratedColumn<bool> get superusuario => $composableBuilder(
    column: $table.superusuario,
    builder: (column) => column,
  );
}

class $UsuariosTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Usuarios,
          Usuario,
          $UsuariosFilterComposer,
          $UsuariosOrderingComposer,
          $UsuariosAnnotationComposer,
          $UsuariosCreateCompanionBuilder,
          $UsuariosUpdateCompanionBuilder,
          (Usuario, BaseReferences<_$BaseLocal, Usuarios, Usuario>),
          Usuario,
          PrefetchHooks Function()
        > {
  $UsuariosTableManager(_$BaseLocal db, Usuarios table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $UsuariosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $UsuariosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $UsuariosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String> rol = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<String?> correo = const Value.absent(),
                Value<String?> telefono = const Value.absent(),
                Value<String?> jefeId = const Value.absent(),
                Value<bool> superusuario = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsuariosCompanion(
                id: id,
                nombre: nombre,
                rol: rol,
                activo: activo,
                correo: correo,
                telefono: telefono,
                jefeId: jefeId,
                superusuario: superusuario,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nombre,
                required String rol,
                Value<bool> activo = const Value.absent(),
                Value<String?> correo = const Value.absent(),
                Value<String?> telefono = const Value.absent(),
                Value<String?> jefeId = const Value.absent(),
                Value<bool> superusuario = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsuariosCompanion.insert(
                id: id,
                nombre: nombre,
                rol: rol,
                activo: activo,
                correo: correo,
                telefono: telefono,
                jefeId: jefeId,
                superusuario: superusuario,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Usuarios, Usuario>(table),
                  BaseReferences<_$BaseLocal, Usuarios, Usuario>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $UsuariosProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Usuarios,
      Usuario,
      $UsuariosFilterComposer,
      $UsuariosOrderingComposer,
      $UsuariosAnnotationComposer,
      $UsuariosCreateCompanionBuilder,
      $UsuariosUpdateCompanionBuilder,
      (Usuario, BaseReferences<_$BaseLocal, Usuarios, Usuario>),
      Usuario,
      PrefetchHooks Function()
    >;
typedef $VehiculosCreateCompanionBuilder =
    VehiculosCompanion Function({
      required String id,
      required String tipo,
      required String placa,
      Value<String?> marca,
      Value<String?> modelo,
      Value<int?> anio,
      Value<String?> vin,
      Value<String?> configuracion,
      Value<int> kmActual,
      Value<bool> activo,
      Value<String?> conductorId,
      Value<int?> horasActual,
      Value<String> suspension,
      Value<String> combustible,
      Value<String> frenos,
      Value<String?> motor,
      Value<String?> paradoDesde,
      Value<String?> paradoMotivo,
      Value<int> rowid,
    });
typedef $VehiculosUpdateCompanionBuilder =
    VehiculosCompanion Function({
      Value<String> id,
      Value<String> tipo,
      Value<String> placa,
      Value<String?> marca,
      Value<String?> modelo,
      Value<int?> anio,
      Value<String?> vin,
      Value<String?> configuracion,
      Value<int> kmActual,
      Value<bool> activo,
      Value<String?> conductorId,
      Value<int?> horasActual,
      Value<String> suspension,
      Value<String> combustible,
      Value<String> frenos,
      Value<String?> motor,
      Value<String?> paradoDesde,
      Value<String?> paradoMotivo,
      Value<int> rowid,
    });

class $VehiculosFilterComposer extends Composer<_$BaseLocal, Vehiculos> {
  $VehiculosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get placa => $composableBuilder(
    column: $table.placa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get marca => $composableBuilder(
    column: $table.marca,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelo => $composableBuilder(
    column: $table.modelo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get anio => $composableBuilder(
    column: $table.anio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vin => $composableBuilder(
    column: $table.vin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get configuracion => $composableBuilder(
    column: $table.configuracion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get kmActual => $composableBuilder(
    column: $table.kmActual,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conductorId => $composableBuilder(
    column: $table.conductorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get horasActual => $composableBuilder(
    column: $table.horasActual,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get suspension => $composableBuilder(
    column: $table.suspension,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get combustible => $composableBuilder(
    column: $table.combustible,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frenos => $composableBuilder(
    column: $table.frenos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motor => $composableBuilder(
    column: $table.motor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paradoDesde => $composableBuilder(
    column: $table.paradoDesde,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paradoMotivo => $composableBuilder(
    column: $table.paradoMotivo,
    builder: (column) => ColumnFilters(column),
  );
}

class $VehiculosOrderingComposer extends Composer<_$BaseLocal, Vehiculos> {
  $VehiculosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get placa => $composableBuilder(
    column: $table.placa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get marca => $composableBuilder(
    column: $table.marca,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelo => $composableBuilder(
    column: $table.modelo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get anio => $composableBuilder(
    column: $table.anio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vin => $composableBuilder(
    column: $table.vin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get configuracion => $composableBuilder(
    column: $table.configuracion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kmActual => $composableBuilder(
    column: $table.kmActual,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conductorId => $composableBuilder(
    column: $table.conductorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get horasActual => $composableBuilder(
    column: $table.horasActual,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suspension => $composableBuilder(
    column: $table.suspension,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get combustible => $composableBuilder(
    column: $table.combustible,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frenos => $composableBuilder(
    column: $table.frenos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motor => $composableBuilder(
    column: $table.motor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paradoDesde => $composableBuilder(
    column: $table.paradoDesde,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paradoMotivo => $composableBuilder(
    column: $table.paradoMotivo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $VehiculosAnnotationComposer extends Composer<_$BaseLocal, Vehiculos> {
  $VehiculosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get placa =>
      $composableBuilder(column: $table.placa, builder: (column) => column);

  GeneratedColumn<String> get marca =>
      $composableBuilder(column: $table.marca, builder: (column) => column);

  GeneratedColumn<String> get modelo =>
      $composableBuilder(column: $table.modelo, builder: (column) => column);

  GeneratedColumn<int> get anio =>
      $composableBuilder(column: $table.anio, builder: (column) => column);

  GeneratedColumn<String> get vin =>
      $composableBuilder(column: $table.vin, builder: (column) => column);

  GeneratedColumn<String> get configuracion => $composableBuilder(
    column: $table.configuracion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get kmActual =>
      $composableBuilder(column: $table.kmActual, builder: (column) => column);

  GeneratedColumn<bool> get activo =>
      $composableBuilder(column: $table.activo, builder: (column) => column);

  GeneratedColumn<String> get conductorId => $composableBuilder(
    column: $table.conductorId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get horasActual => $composableBuilder(
    column: $table.horasActual,
    builder: (column) => column,
  );

  GeneratedColumn<String> get suspension => $composableBuilder(
    column: $table.suspension,
    builder: (column) => column,
  );

  GeneratedColumn<String> get combustible => $composableBuilder(
    column: $table.combustible,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frenos =>
      $composableBuilder(column: $table.frenos, builder: (column) => column);

  GeneratedColumn<String> get motor =>
      $composableBuilder(column: $table.motor, builder: (column) => column);

  GeneratedColumn<String> get paradoDesde => $composableBuilder(
    column: $table.paradoDesde,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paradoMotivo => $composableBuilder(
    column: $table.paradoMotivo,
    builder: (column) => column,
  );
}

class $VehiculosTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Vehiculos,
          Vehiculo,
          $VehiculosFilterComposer,
          $VehiculosOrderingComposer,
          $VehiculosAnnotationComposer,
          $VehiculosCreateCompanionBuilder,
          $VehiculosUpdateCompanionBuilder,
          (Vehiculo, BaseReferences<_$BaseLocal, Vehiculos, Vehiculo>),
          Vehiculo,
          PrefetchHooks Function()
        > {
  $VehiculosTableManager(_$BaseLocal db, Vehiculos table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $VehiculosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $VehiculosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $VehiculosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String> placa = const Value.absent(),
                Value<String?> marca = const Value.absent(),
                Value<String?> modelo = const Value.absent(),
                Value<int?> anio = const Value.absent(),
                Value<String?> vin = const Value.absent(),
                Value<String?> configuracion = const Value.absent(),
                Value<int> kmActual = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<String?> conductorId = const Value.absent(),
                Value<int?> horasActual = const Value.absent(),
                Value<String> suspension = const Value.absent(),
                Value<String> combustible = const Value.absent(),
                Value<String> frenos = const Value.absent(),
                Value<String?> motor = const Value.absent(),
                Value<String?> paradoDesde = const Value.absent(),
                Value<String?> paradoMotivo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VehiculosCompanion(
                id: id,
                tipo: tipo,
                placa: placa,
                marca: marca,
                modelo: modelo,
                anio: anio,
                vin: vin,
                configuracion: configuracion,
                kmActual: kmActual,
                activo: activo,
                conductorId: conductorId,
                horasActual: horasActual,
                suspension: suspension,
                combustible: combustible,
                frenos: frenos,
                motor: motor,
                paradoDesde: paradoDesde,
                paradoMotivo: paradoMotivo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String tipo,
                required String placa,
                Value<String?> marca = const Value.absent(),
                Value<String?> modelo = const Value.absent(),
                Value<int?> anio = const Value.absent(),
                Value<String?> vin = const Value.absent(),
                Value<String?> configuracion = const Value.absent(),
                Value<int> kmActual = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<String?> conductorId = const Value.absent(),
                Value<int?> horasActual = const Value.absent(),
                Value<String> suspension = const Value.absent(),
                Value<String> combustible = const Value.absent(),
                Value<String> frenos = const Value.absent(),
                Value<String?> motor = const Value.absent(),
                Value<String?> paradoDesde = const Value.absent(),
                Value<String?> paradoMotivo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VehiculosCompanion.insert(
                id: id,
                tipo: tipo,
                placa: placa,
                marca: marca,
                modelo: modelo,
                anio: anio,
                vin: vin,
                configuracion: configuracion,
                kmActual: kmActual,
                activo: activo,
                conductorId: conductorId,
                horasActual: horasActual,
                suspension: suspension,
                combustible: combustible,
                frenos: frenos,
                motor: motor,
                paradoDesde: paradoDesde,
                paradoMotivo: paradoMotivo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Vehiculos, Vehiculo>(table),
                  BaseReferences<_$BaseLocal, Vehiculos, Vehiculo>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $VehiculosProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Vehiculos,
      Vehiculo,
      $VehiculosFilterComposer,
      $VehiculosOrderingComposer,
      $VehiculosAnnotationComposer,
      $VehiculosCreateCompanionBuilder,
      $VehiculosUpdateCompanionBuilder,
      (Vehiculo, BaseReferences<_$BaseLocal, Vehiculos, Vehiculo>),
      Vehiculo,
      PrefetchHooks Function()
    >;
typedef $AcoplesCreateCompanionBuilder =
    AcoplesCompanion Function({
      required String id,
      required String tractoId,
      required String remolqueId,
      required String desde,
      Value<String?> hasta,
      Value<int> rowid,
    });
typedef $AcoplesUpdateCompanionBuilder =
    AcoplesCompanion Function({
      Value<String> id,
      Value<String> tractoId,
      Value<String> remolqueId,
      Value<String> desde,
      Value<String?> hasta,
      Value<int> rowid,
    });

class $AcoplesFilterComposer extends Composer<_$BaseLocal, Acoples> {
  $AcoplesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tractoId => $composableBuilder(
    column: $table.tractoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remolqueId => $composableBuilder(
    column: $table.remolqueId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get desde => $composableBuilder(
    column: $table.desde,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hasta => $composableBuilder(
    column: $table.hasta,
    builder: (column) => ColumnFilters(column),
  );
}

class $AcoplesOrderingComposer extends Composer<_$BaseLocal, Acoples> {
  $AcoplesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tractoId => $composableBuilder(
    column: $table.tractoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remolqueId => $composableBuilder(
    column: $table.remolqueId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get desde => $composableBuilder(
    column: $table.desde,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hasta => $composableBuilder(
    column: $table.hasta,
    builder: (column) => ColumnOrderings(column),
  );
}

class $AcoplesAnnotationComposer extends Composer<_$BaseLocal, Acoples> {
  $AcoplesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tractoId =>
      $composableBuilder(column: $table.tractoId, builder: (column) => column);

  GeneratedColumn<String> get remolqueId => $composableBuilder(
    column: $table.remolqueId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get desde =>
      $composableBuilder(column: $table.desde, builder: (column) => column);

  GeneratedColumn<String> get hasta =>
      $composableBuilder(column: $table.hasta, builder: (column) => column);
}

class $AcoplesTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Acoples,
          Acople,
          $AcoplesFilterComposer,
          $AcoplesOrderingComposer,
          $AcoplesAnnotationComposer,
          $AcoplesCreateCompanionBuilder,
          $AcoplesUpdateCompanionBuilder,
          (Acople, BaseReferences<_$BaseLocal, Acoples, Acople>),
          Acople,
          PrefetchHooks Function()
        > {
  $AcoplesTableManager(_$BaseLocal db, Acoples table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AcoplesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AcoplesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AcoplesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> tractoId = const Value.absent(),
                Value<String> remolqueId = const Value.absent(),
                Value<String> desde = const Value.absent(),
                Value<String?> hasta = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AcoplesCompanion(
                id: id,
                tractoId: tractoId,
                remolqueId: remolqueId,
                desde: desde,
                hasta: hasta,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String tractoId,
                required String remolqueId,
                required String desde,
                Value<String?> hasta = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AcoplesCompanion.insert(
                id: id,
                tractoId: tractoId,
                remolqueId: remolqueId,
                desde: desde,
                hasta: hasta,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Acoples, Acople>(table),
                  BaseReferences<_$BaseLocal, Acoples, Acople>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $AcoplesProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Acoples,
      Acople,
      $AcoplesFilterComposer,
      $AcoplesOrderingComposer,
      $AcoplesAnnotationComposer,
      $AcoplesCreateCompanionBuilder,
      $AcoplesUpdateCompanionBuilder,
      (Acople, BaseReferences<_$BaseLocal, Acoples, Acople>),
      Acople,
      PrefetchHooks Function()
    >;
typedef $PosicionesCreateCompanionBuilder =
    PosicionesCompanion Function({
      required String id,
      required String vehiculoId,
      required String codigo,
      required String nombre,
      required String sistema,
      required String tipo,
      Value<int?> eje,
      Value<String?> lado,
      Value<String?> padreId,
      Value<bool> activo,
      Value<int> rowid,
    });
typedef $PosicionesUpdateCompanionBuilder =
    PosicionesCompanion Function({
      Value<String> id,
      Value<String> vehiculoId,
      Value<String> codigo,
      Value<String> nombre,
      Value<String> sistema,
      Value<String> tipo,
      Value<int?> eje,
      Value<String?> lado,
      Value<String?> padreId,
      Value<bool> activo,
      Value<int> rowid,
    });

class $PosicionesFilterComposer extends Composer<_$BaseLocal, Posiciones> {
  $PosicionesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sistema => $composableBuilder(
    column: $table.sistema,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eje => $composableBuilder(
    column: $table.eje,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lado => $composableBuilder(
    column: $table.lado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get padreId => $composableBuilder(
    column: $table.padreId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnFilters(column),
  );
}

class $PosicionesOrderingComposer extends Composer<_$BaseLocal, Posiciones> {
  $PosicionesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sistema => $composableBuilder(
    column: $table.sistema,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eje => $composableBuilder(
    column: $table.eje,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lado => $composableBuilder(
    column: $table.lado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get padreId => $composableBuilder(
    column: $table.padreId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PosicionesAnnotationComposer extends Composer<_$BaseLocal, Posiciones> {
  $PosicionesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get codigo =>
      $composableBuilder(column: $table.codigo, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get sistema =>
      $composableBuilder(column: $table.sistema, builder: (column) => column);

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<int> get eje =>
      $composableBuilder(column: $table.eje, builder: (column) => column);

  GeneratedColumn<String> get lado =>
      $composableBuilder(column: $table.lado, builder: (column) => column);

  GeneratedColumn<String> get padreId =>
      $composableBuilder(column: $table.padreId, builder: (column) => column);

  GeneratedColumn<bool> get activo =>
      $composableBuilder(column: $table.activo, builder: (column) => column);
}

class $PosicionesTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Posiciones,
          Posicione,
          $PosicionesFilterComposer,
          $PosicionesOrderingComposer,
          $PosicionesAnnotationComposer,
          $PosicionesCreateCompanionBuilder,
          $PosicionesUpdateCompanionBuilder,
          (Posicione, BaseReferences<_$BaseLocal, Posiciones, Posicione>),
          Posicione,
          PrefetchHooks Function()
        > {
  $PosicionesTableManager(_$BaseLocal db, Posiciones table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PosicionesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PosicionesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PosicionesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> vehiculoId = const Value.absent(),
                Value<String> codigo = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String> sistema = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<int?> eje = const Value.absent(),
                Value<String?> lado = const Value.absent(),
                Value<String?> padreId = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosicionesCompanion(
                id: id,
                vehiculoId: vehiculoId,
                codigo: codigo,
                nombre: nombre,
                sistema: sistema,
                tipo: tipo,
                eje: eje,
                lado: lado,
                padreId: padreId,
                activo: activo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String vehiculoId,
                required String codigo,
                required String nombre,
                required String sistema,
                required String tipo,
                Value<int?> eje = const Value.absent(),
                Value<String?> lado = const Value.absent(),
                Value<String?> padreId = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosicionesCompanion.insert(
                id: id,
                vehiculoId: vehiculoId,
                codigo: codigo,
                nombre: nombre,
                sistema: sistema,
                tipo: tipo,
                eje: eje,
                lado: lado,
                padreId: padreId,
                activo: activo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Posiciones, Posicione>(table),
                  BaseReferences<_$BaseLocal, Posiciones, Posicione>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $PosicionesProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Posiciones,
      Posicione,
      $PosicionesFilterComposer,
      $PosicionesOrderingComposer,
      $PosicionesAnnotationComposer,
      $PosicionesCreateCompanionBuilder,
      $PosicionesUpdateCompanionBuilder,
      (Posicione, BaseReferences<_$BaseLocal, Posiciones, Posicione>),
      Posicione,
      PrefetchHooks Function()
    >;
typedef $LecturasKmCreateCompanionBuilder =
    LecturasKmCompanion Function({
      required String id,
      required String vehiculoId,
      required int km,
      Value<String> fuente,
      required String leidoEn,
      Value<bool> porRevisar,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<String?> creadoPor,
      Value<int?> horas,
      Value<int> rowid,
    });
typedef $LecturasKmUpdateCompanionBuilder =
    LecturasKmCompanion Function({
      Value<String> id,
      Value<String> vehiculoId,
      Value<int> km,
      Value<String> fuente,
      Value<String> leidoEn,
      Value<bool> porRevisar,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<String?> creadoPor,
      Value<int?> horas,
      Value<int> rowid,
    });

class $LecturasKmFilterComposer extends Composer<_$BaseLocal, LecturasKm> {
  $LecturasKmFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get km => $composableBuilder(
    column: $table.km,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fuente => $composableBuilder(
    column: $table.fuente,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get leidoEn => $composableBuilder(
    column: $table.leidoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get porRevisar => $composableBuilder(
    column: $table.porRevisar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creadoPor => $composableBuilder(
    column: $table.creadoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get horas => $composableBuilder(
    column: $table.horas,
    builder: (column) => ColumnFilters(column),
  );
}

class $LecturasKmOrderingComposer extends Composer<_$BaseLocal, LecturasKm> {
  $LecturasKmOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get km => $composableBuilder(
    column: $table.km,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fuente => $composableBuilder(
    column: $table.fuente,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get leidoEn => $composableBuilder(
    column: $table.leidoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get porRevisar => $composableBuilder(
    column: $table.porRevisar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creadoPor => $composableBuilder(
    column: $table.creadoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get horas => $composableBuilder(
    column: $table.horas,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LecturasKmAnnotationComposer extends Composer<_$BaseLocal, LecturasKm> {
  $LecturasKmAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get km =>
      $composableBuilder(column: $table.km, builder: (column) => column);

  GeneratedColumn<String> get fuente =>
      $composableBuilder(column: $table.fuente, builder: (column) => column);

  GeneratedColumn<String> get leidoEn =>
      $composableBuilder(column: $table.leidoEn, builder: (column) => column);

  GeneratedColumn<bool> get porRevisar => $composableBuilder(
    column: $table.porRevisar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get creadoPor =>
      $composableBuilder(column: $table.creadoPor, builder: (column) => column);

  GeneratedColumn<int> get horas =>
      $composableBuilder(column: $table.horas, builder: (column) => column);
}

class $LecturasKmTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          LecturasKm,
          LecturasKmData,
          $LecturasKmFilterComposer,
          $LecturasKmOrderingComposer,
          $LecturasKmAnnotationComposer,
          $LecturasKmCreateCompanionBuilder,
          $LecturasKmUpdateCompanionBuilder,
          (
            LecturasKmData,
            BaseReferences<_$BaseLocal, LecturasKm, LecturasKmData>,
          ),
          LecturasKmData,
          PrefetchHooks Function()
        > {
  $LecturasKmTableManager(_$BaseLocal db, LecturasKm table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LecturasKmFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LecturasKmOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LecturasKmAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> vehiculoId = const Value.absent(),
                Value<int> km = const Value.absent(),
                Value<String> fuente = const Value.absent(),
                Value<String> leidoEn = const Value.absent(),
                Value<bool> porRevisar = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<String?> creadoPor = const Value.absent(),
                Value<int?> horas = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LecturasKmCompanion(
                id: id,
                vehiculoId: vehiculoId,
                km: km,
                fuente: fuente,
                leidoEn: leidoEn,
                porRevisar: porRevisar,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                creadoPor: creadoPor,
                horas: horas,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String vehiculoId,
                required int km,
                Value<String> fuente = const Value.absent(),
                required String leidoEn,
                Value<bool> porRevisar = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<String?> creadoPor = const Value.absent(),
                Value<int?> horas = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LecturasKmCompanion.insert(
                id: id,
                vehiculoId: vehiculoId,
                km: km,
                fuente: fuente,
                leidoEn: leidoEn,
                porRevisar: porRevisar,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                creadoPor: creadoPor,
                horas: horas,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LecturasKm, LecturasKmData>(table),
                  BaseReferences<_$BaseLocal, LecturasKm, LecturasKmData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LecturasKmProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      LecturasKm,
      LecturasKmData,
      $LecturasKmFilterComposer,
      $LecturasKmOrderingComposer,
      $LecturasKmAnnotationComposer,
      $LecturasKmCreateCompanionBuilder,
      $LecturasKmUpdateCompanionBuilder,
      (LecturasKmData, BaseReferences<_$BaseLocal, LecturasKm, LecturasKmData>),
      LecturasKmData,
      PrefetchHooks Function()
    >;
typedef $TiposPiezaCreateCompanionBuilder =
    TiposPiezaCompanion Function({
      required String id,
      required String codigo,
      required String nombre,
      required String sistema,
      Value<String?> tipoPosicion,
      Value<int?> vidaUtilKm,
      Value<int?> vidaUtilDias,
      Value<bool> activo,
      Value<int?> minimoBodega,
      Value<int> rowid,
    });
typedef $TiposPiezaUpdateCompanionBuilder =
    TiposPiezaCompanion Function({
      Value<String> id,
      Value<String> codigo,
      Value<String> nombre,
      Value<String> sistema,
      Value<String?> tipoPosicion,
      Value<int?> vidaUtilKm,
      Value<int?> vidaUtilDias,
      Value<bool> activo,
      Value<int?> minimoBodega,
      Value<int> rowid,
    });

class $TiposPiezaFilterComposer extends Composer<_$BaseLocal, TiposPieza> {
  $TiposPiezaFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sistema => $composableBuilder(
    column: $table.sistema,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipoPosicion => $composableBuilder(
    column: $table.tipoPosicion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get vidaUtilKm => $composableBuilder(
    column: $table.vidaUtilKm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get vidaUtilDias => $composableBuilder(
    column: $table.vidaUtilDias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minimoBodega => $composableBuilder(
    column: $table.minimoBodega,
    builder: (column) => ColumnFilters(column),
  );
}

class $TiposPiezaOrderingComposer extends Composer<_$BaseLocal, TiposPieza> {
  $TiposPiezaOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sistema => $composableBuilder(
    column: $table.sistema,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipoPosicion => $composableBuilder(
    column: $table.tipoPosicion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get vidaUtilKm => $composableBuilder(
    column: $table.vidaUtilKm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get vidaUtilDias => $composableBuilder(
    column: $table.vidaUtilDias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minimoBodega => $composableBuilder(
    column: $table.minimoBodega,
    builder: (column) => ColumnOrderings(column),
  );
}

class $TiposPiezaAnnotationComposer extends Composer<_$BaseLocal, TiposPieza> {
  $TiposPiezaAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get codigo =>
      $composableBuilder(column: $table.codigo, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get sistema =>
      $composableBuilder(column: $table.sistema, builder: (column) => column);

  GeneratedColumn<String> get tipoPosicion => $composableBuilder(
    column: $table.tipoPosicion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get vidaUtilKm => $composableBuilder(
    column: $table.vidaUtilKm,
    builder: (column) => column,
  );

  GeneratedColumn<int> get vidaUtilDias => $composableBuilder(
    column: $table.vidaUtilDias,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get activo =>
      $composableBuilder(column: $table.activo, builder: (column) => column);

  GeneratedColumn<int> get minimoBodega => $composableBuilder(
    column: $table.minimoBodega,
    builder: (column) => column,
  );
}

class $TiposPiezaTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          TiposPieza,
          TiposPiezaData,
          $TiposPiezaFilterComposer,
          $TiposPiezaOrderingComposer,
          $TiposPiezaAnnotationComposer,
          $TiposPiezaCreateCompanionBuilder,
          $TiposPiezaUpdateCompanionBuilder,
          (
            TiposPiezaData,
            BaseReferences<_$BaseLocal, TiposPieza, TiposPiezaData>,
          ),
          TiposPiezaData,
          PrefetchHooks Function()
        > {
  $TiposPiezaTableManager(_$BaseLocal db, TiposPieza table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TiposPiezaFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TiposPiezaOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TiposPiezaAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> codigo = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String> sistema = const Value.absent(),
                Value<String?> tipoPosicion = const Value.absent(),
                Value<int?> vidaUtilKm = const Value.absent(),
                Value<int?> vidaUtilDias = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<int?> minimoBodega = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TiposPiezaCompanion(
                id: id,
                codigo: codigo,
                nombre: nombre,
                sistema: sistema,
                tipoPosicion: tipoPosicion,
                vidaUtilKm: vidaUtilKm,
                vidaUtilDias: vidaUtilDias,
                activo: activo,
                minimoBodega: minimoBodega,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String codigo,
                required String nombre,
                required String sistema,
                Value<String?> tipoPosicion = const Value.absent(),
                Value<int?> vidaUtilKm = const Value.absent(),
                Value<int?> vidaUtilDias = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<int?> minimoBodega = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TiposPiezaCompanion.insert(
                id: id,
                codigo: codigo,
                nombre: nombre,
                sistema: sistema,
                tipoPosicion: tipoPosicion,
                vidaUtilKm: vidaUtilKm,
                vidaUtilDias: vidaUtilDias,
                activo: activo,
                minimoBodega: minimoBodega,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<TiposPieza, TiposPiezaData>(table),
                  BaseReferences<_$BaseLocal, TiposPieza, TiposPiezaData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $TiposPiezaProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      TiposPieza,
      TiposPiezaData,
      $TiposPiezaFilterComposer,
      $TiposPiezaOrderingComposer,
      $TiposPiezaAnnotationComposer,
      $TiposPiezaCreateCompanionBuilder,
      $TiposPiezaUpdateCompanionBuilder,
      (TiposPiezaData, BaseReferences<_$BaseLocal, TiposPieza, TiposPiezaData>),
      TiposPiezaData,
      PrefetchHooks Function()
    >;
typedef $PlantillasTareaCreateCompanionBuilder =
    PlantillasTareaCompanion Function({
      required String id,
      required String codigo,
      required String nombre,
      required String sistema,
      Value<String?> tipoPosicion,
      Value<int?> intervaloKm,
      Value<int?> intervaloDias,
      Value<int?> intervaloHoras,
      Value<int> avisoPct,
      Value<String?> disparador,
      Value<int?> kmTrasDisparo,
      Value<String> datosRequeridos,
      Value<bool> activo,
      Value<String?> aplicaA,
      Value<int> rowid,
    });
typedef $PlantillasTareaUpdateCompanionBuilder =
    PlantillasTareaCompanion Function({
      Value<String> id,
      Value<String> codigo,
      Value<String> nombre,
      Value<String> sistema,
      Value<String?> tipoPosicion,
      Value<int?> intervaloKm,
      Value<int?> intervaloDias,
      Value<int?> intervaloHoras,
      Value<int> avisoPct,
      Value<String?> disparador,
      Value<int?> kmTrasDisparo,
      Value<String> datosRequeridos,
      Value<bool> activo,
      Value<String?> aplicaA,
      Value<int> rowid,
    });

class $PlantillasTareaFilterComposer
    extends Composer<_$BaseLocal, PlantillasTarea> {
  $PlantillasTareaFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sistema => $composableBuilder(
    column: $table.sistema,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipoPosicion => $composableBuilder(
    column: $table.tipoPosicion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervaloKm => $composableBuilder(
    column: $table.intervaloKm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervaloDias => $composableBuilder(
    column: $table.intervaloDias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervaloHoras => $composableBuilder(
    column: $table.intervaloHoras,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get avisoPct => $composableBuilder(
    column: $table.avisoPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get disparador => $composableBuilder(
    column: $table.disparador,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get kmTrasDisparo => $composableBuilder(
    column: $table.kmTrasDisparo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get datosRequeridos => $composableBuilder(
    column: $table.datosRequeridos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aplicaA => $composableBuilder(
    column: $table.aplicaA,
    builder: (column) => ColumnFilters(column),
  );
}

class $PlantillasTareaOrderingComposer
    extends Composer<_$BaseLocal, PlantillasTarea> {
  $PlantillasTareaOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sistema => $composableBuilder(
    column: $table.sistema,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipoPosicion => $composableBuilder(
    column: $table.tipoPosicion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervaloKm => $composableBuilder(
    column: $table.intervaloKm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervaloDias => $composableBuilder(
    column: $table.intervaloDias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervaloHoras => $composableBuilder(
    column: $table.intervaloHoras,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get avisoPct => $composableBuilder(
    column: $table.avisoPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get disparador => $composableBuilder(
    column: $table.disparador,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kmTrasDisparo => $composableBuilder(
    column: $table.kmTrasDisparo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get datosRequeridos => $composableBuilder(
    column: $table.datosRequeridos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aplicaA => $composableBuilder(
    column: $table.aplicaA,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PlantillasTareaAnnotationComposer
    extends Composer<_$BaseLocal, PlantillasTarea> {
  $PlantillasTareaAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get codigo =>
      $composableBuilder(column: $table.codigo, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get sistema =>
      $composableBuilder(column: $table.sistema, builder: (column) => column);

  GeneratedColumn<String> get tipoPosicion => $composableBuilder(
    column: $table.tipoPosicion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get intervaloKm => $composableBuilder(
    column: $table.intervaloKm,
    builder: (column) => column,
  );

  GeneratedColumn<int> get intervaloDias => $composableBuilder(
    column: $table.intervaloDias,
    builder: (column) => column,
  );

  GeneratedColumn<int> get intervaloHoras => $composableBuilder(
    column: $table.intervaloHoras,
    builder: (column) => column,
  );

  GeneratedColumn<int> get avisoPct =>
      $composableBuilder(column: $table.avisoPct, builder: (column) => column);

  GeneratedColumn<String> get disparador => $composableBuilder(
    column: $table.disparador,
    builder: (column) => column,
  );

  GeneratedColumn<int> get kmTrasDisparo => $composableBuilder(
    column: $table.kmTrasDisparo,
    builder: (column) => column,
  );

  GeneratedColumn<String> get datosRequeridos => $composableBuilder(
    column: $table.datosRequeridos,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get activo =>
      $composableBuilder(column: $table.activo, builder: (column) => column);

  GeneratedColumn<String> get aplicaA =>
      $composableBuilder(column: $table.aplicaA, builder: (column) => column);
}

class $PlantillasTareaTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          PlantillasTarea,
          PlantillasTareaData,
          $PlantillasTareaFilterComposer,
          $PlantillasTareaOrderingComposer,
          $PlantillasTareaAnnotationComposer,
          $PlantillasTareaCreateCompanionBuilder,
          $PlantillasTareaUpdateCompanionBuilder,
          (
            PlantillasTareaData,
            BaseReferences<_$BaseLocal, PlantillasTarea, PlantillasTareaData>,
          ),
          PlantillasTareaData,
          PrefetchHooks Function()
        > {
  $PlantillasTareaTableManager(_$BaseLocal db, PlantillasTarea table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PlantillasTareaFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PlantillasTareaOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PlantillasTareaAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> codigo = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String> sistema = const Value.absent(),
                Value<String?> tipoPosicion = const Value.absent(),
                Value<int?> intervaloKm = const Value.absent(),
                Value<int?> intervaloDias = const Value.absent(),
                Value<int?> intervaloHoras = const Value.absent(),
                Value<int> avisoPct = const Value.absent(),
                Value<String?> disparador = const Value.absent(),
                Value<int?> kmTrasDisparo = const Value.absent(),
                Value<String> datosRequeridos = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<String?> aplicaA = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlantillasTareaCompanion(
                id: id,
                codigo: codigo,
                nombre: nombre,
                sistema: sistema,
                tipoPosicion: tipoPosicion,
                intervaloKm: intervaloKm,
                intervaloDias: intervaloDias,
                intervaloHoras: intervaloHoras,
                avisoPct: avisoPct,
                disparador: disparador,
                kmTrasDisparo: kmTrasDisparo,
                datosRequeridos: datosRequeridos,
                activo: activo,
                aplicaA: aplicaA,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String codigo,
                required String nombre,
                required String sistema,
                Value<String?> tipoPosicion = const Value.absent(),
                Value<int?> intervaloKm = const Value.absent(),
                Value<int?> intervaloDias = const Value.absent(),
                Value<int?> intervaloHoras = const Value.absent(),
                Value<int> avisoPct = const Value.absent(),
                Value<String?> disparador = const Value.absent(),
                Value<int?> kmTrasDisparo = const Value.absent(),
                Value<String> datosRequeridos = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<String?> aplicaA = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlantillasTareaCompanion.insert(
                id: id,
                codigo: codigo,
                nombre: nombre,
                sistema: sistema,
                tipoPosicion: tipoPosicion,
                intervaloKm: intervaloKm,
                intervaloDias: intervaloDias,
                intervaloHoras: intervaloHoras,
                avisoPct: avisoPct,
                disparador: disparador,
                kmTrasDisparo: kmTrasDisparo,
                datosRequeridos: datosRequeridos,
                activo: activo,
                aplicaA: aplicaA,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<PlantillasTarea, PlantillasTareaData>(table),
                  BaseReferences<
                    _$BaseLocal,
                    PlantillasTarea,
                    PlantillasTareaData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $PlantillasTareaProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      PlantillasTarea,
      PlantillasTareaData,
      $PlantillasTareaFilterComposer,
      $PlantillasTareaOrderingComposer,
      $PlantillasTareaAnnotationComposer,
      $PlantillasTareaCreateCompanionBuilder,
      $PlantillasTareaUpdateCompanionBuilder,
      (
        PlantillasTareaData,
        BaseReferences<_$BaseLocal, PlantillasTarea, PlantillasTareaData>,
      ),
      PlantillasTareaData,
      PrefetchHooks Function()
    >;
typedef $ProveedoresCreateCompanionBuilder =
    ProveedoresCompanion Function({
      required String id,
      required String nombre,
      Value<String?> nit,
      Value<String?> tipoDocumento,
      Value<int?> dv,
      Value<String?> direccion,
      Value<String?> municipio,
      Value<String?> pais,
      Value<int> rowid,
    });
typedef $ProveedoresUpdateCompanionBuilder =
    ProveedoresCompanion Function({
      Value<String> id,
      Value<String> nombre,
      Value<String?> nit,
      Value<String?> tipoDocumento,
      Value<int?> dv,
      Value<String?> direccion,
      Value<String?> municipio,
      Value<String?> pais,
      Value<int> rowid,
    });

class $ProveedoresFilterComposer extends Composer<_$BaseLocal, Proveedores> {
  $ProveedoresFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nit => $composableBuilder(
    column: $table.nit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipoDocumento => $composableBuilder(
    column: $table.tipoDocumento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dv => $composableBuilder(
    column: $table.dv,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direccion => $composableBuilder(
    column: $table.direccion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get municipio => $composableBuilder(
    column: $table.municipio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pais => $composableBuilder(
    column: $table.pais,
    builder: (column) => ColumnFilters(column),
  );
}

class $ProveedoresOrderingComposer extends Composer<_$BaseLocal, Proveedores> {
  $ProveedoresOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nit => $composableBuilder(
    column: $table.nit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipoDocumento => $composableBuilder(
    column: $table.tipoDocumento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dv => $composableBuilder(
    column: $table.dv,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direccion => $composableBuilder(
    column: $table.direccion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get municipio => $composableBuilder(
    column: $table.municipio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pais => $composableBuilder(
    column: $table.pais,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ProveedoresAnnotationComposer
    extends Composer<_$BaseLocal, Proveedores> {
  $ProveedoresAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get nit =>
      $composableBuilder(column: $table.nit, builder: (column) => column);

  GeneratedColumn<String> get tipoDocumento => $composableBuilder(
    column: $table.tipoDocumento,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dv =>
      $composableBuilder(column: $table.dv, builder: (column) => column);

  GeneratedColumn<String> get direccion =>
      $composableBuilder(column: $table.direccion, builder: (column) => column);

  GeneratedColumn<String> get municipio =>
      $composableBuilder(column: $table.municipio, builder: (column) => column);

  GeneratedColumn<String> get pais =>
      $composableBuilder(column: $table.pais, builder: (column) => column);
}

class $ProveedoresTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Proveedores,
          Proveedore,
          $ProveedoresFilterComposer,
          $ProveedoresOrderingComposer,
          $ProveedoresAnnotationComposer,
          $ProveedoresCreateCompanionBuilder,
          $ProveedoresUpdateCompanionBuilder,
          (Proveedore, BaseReferences<_$BaseLocal, Proveedores, Proveedore>),
          Proveedore,
          PrefetchHooks Function()
        > {
  $ProveedoresTableManager(_$BaseLocal db, Proveedores table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ProveedoresFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ProveedoresOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ProveedoresAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String?> nit = const Value.absent(),
                Value<String?> tipoDocumento = const Value.absent(),
                Value<int?> dv = const Value.absent(),
                Value<String?> direccion = const Value.absent(),
                Value<String?> municipio = const Value.absent(),
                Value<String?> pais = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProveedoresCompanion(
                id: id,
                nombre: nombre,
                nit: nit,
                tipoDocumento: tipoDocumento,
                dv: dv,
                direccion: direccion,
                municipio: municipio,
                pais: pais,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nombre,
                Value<String?> nit = const Value.absent(),
                Value<String?> tipoDocumento = const Value.absent(),
                Value<int?> dv = const Value.absent(),
                Value<String?> direccion = const Value.absent(),
                Value<String?> municipio = const Value.absent(),
                Value<String?> pais = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProveedoresCompanion.insert(
                id: id,
                nombre: nombre,
                nit: nit,
                tipoDocumento: tipoDocumento,
                dv: dv,
                direccion: direccion,
                municipio: municipio,
                pais: pais,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Proveedores, Proveedore>(table),
                  BaseReferences<_$BaseLocal, Proveedores, Proveedore>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ProveedoresProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Proveedores,
      Proveedore,
      $ProveedoresFilterComposer,
      $ProveedoresOrderingComposer,
      $ProveedoresAnnotationComposer,
      $ProveedoresCreateCompanionBuilder,
      $ProveedoresUpdateCompanionBuilder,
      (Proveedore, BaseReferences<_$BaseLocal, Proveedores, Proveedore>),
      Proveedore,
      PrefetchHooks Function()
    >;
typedef $PreciosRepuestoCreateCompanionBuilder =
    PreciosRepuestoCompanion Function({
      required String id,
      required String tipoPiezaId,
      required String marca,
      required String referencia,
      Value<String?> proveedorId,
      required double precioCop,
      required String fecha,
      Value<bool> activo,
      Value<int> rowid,
    });
typedef $PreciosRepuestoUpdateCompanionBuilder =
    PreciosRepuestoCompanion Function({
      Value<String> id,
      Value<String> tipoPiezaId,
      Value<String> marca,
      Value<String> referencia,
      Value<String?> proveedorId,
      Value<double> precioCop,
      Value<String> fecha,
      Value<bool> activo,
      Value<int> rowid,
    });

class $PreciosRepuestoFilterComposer
    extends Composer<_$BaseLocal, PreciosRepuesto> {
  $PreciosRepuestoFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipoPiezaId => $composableBuilder(
    column: $table.tipoPiezaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get marca => $composableBuilder(
    column: $table.marca,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referencia => $composableBuilder(
    column: $table.referencia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get precioCop => $composableBuilder(
    column: $table.precioCop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnFilters(column),
  );
}

class $PreciosRepuestoOrderingComposer
    extends Composer<_$BaseLocal, PreciosRepuesto> {
  $PreciosRepuestoOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipoPiezaId => $composableBuilder(
    column: $table.tipoPiezaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get marca => $composableBuilder(
    column: $table.marca,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referencia => $composableBuilder(
    column: $table.referencia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get precioCop => $composableBuilder(
    column: $table.precioCop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PreciosRepuestoAnnotationComposer
    extends Composer<_$BaseLocal, PreciosRepuesto> {
  $PreciosRepuestoAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tipoPiezaId => $composableBuilder(
    column: $table.tipoPiezaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get marca =>
      $composableBuilder(column: $table.marca, builder: (column) => column);

  GeneratedColumn<String> get referencia => $composableBuilder(
    column: $table.referencia,
    builder: (column) => column,
  );

  GeneratedColumn<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => column,
  );

  GeneratedColumn<double> get precioCop =>
      $composableBuilder(column: $table.precioCop, builder: (column) => column);

  GeneratedColumn<String> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);

  GeneratedColumn<bool> get activo =>
      $composableBuilder(column: $table.activo, builder: (column) => column);
}

class $PreciosRepuestoTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          PreciosRepuesto,
          PreciosRepuestoData,
          $PreciosRepuestoFilterComposer,
          $PreciosRepuestoOrderingComposer,
          $PreciosRepuestoAnnotationComposer,
          $PreciosRepuestoCreateCompanionBuilder,
          $PreciosRepuestoUpdateCompanionBuilder,
          (
            PreciosRepuestoData,
            BaseReferences<_$BaseLocal, PreciosRepuesto, PreciosRepuestoData>,
          ),
          PreciosRepuestoData,
          PrefetchHooks Function()
        > {
  $PreciosRepuestoTableManager(_$BaseLocal db, PreciosRepuesto table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PreciosRepuestoFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PreciosRepuestoOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PreciosRepuestoAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> tipoPiezaId = const Value.absent(),
                Value<String> marca = const Value.absent(),
                Value<String> referencia = const Value.absent(),
                Value<String?> proveedorId = const Value.absent(),
                Value<double> precioCop = const Value.absent(),
                Value<String> fecha = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PreciosRepuestoCompanion(
                id: id,
                tipoPiezaId: tipoPiezaId,
                marca: marca,
                referencia: referencia,
                proveedorId: proveedorId,
                precioCop: precioCop,
                fecha: fecha,
                activo: activo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String tipoPiezaId,
                required String marca,
                required String referencia,
                Value<String?> proveedorId = const Value.absent(),
                required double precioCop,
                required String fecha,
                Value<bool> activo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PreciosRepuestoCompanion.insert(
                id: id,
                tipoPiezaId: tipoPiezaId,
                marca: marca,
                referencia: referencia,
                proveedorId: proveedorId,
                precioCop: precioCop,
                fecha: fecha,
                activo: activo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<PreciosRepuesto, PreciosRepuestoData>(table),
                  BaseReferences<
                    _$BaseLocal,
                    PreciosRepuesto,
                    PreciosRepuestoData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $PreciosRepuestoProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      PreciosRepuesto,
      PreciosRepuestoData,
      $PreciosRepuestoFilterComposer,
      $PreciosRepuestoOrderingComposer,
      $PreciosRepuestoAnnotationComposer,
      $PreciosRepuestoCreateCompanionBuilder,
      $PreciosRepuestoUpdateCompanionBuilder,
      (
        PreciosRepuestoData,
        BaseReferences<_$BaseLocal, PreciosRepuesto, PreciosRepuestoData>,
      ),
      PreciosRepuestoData,
      PrefetchHooks Function()
    >;
typedef $PiezasCreateCompanionBuilder =
    PiezasCompanion Function({
      required String id,
      required String tipoPiezaId,
      Value<String?> codigo,
      Value<String?> marca,
      Value<String?> referencia,
      Value<String?> proveedorId,
      Value<String?> lote,
      Value<double?> costoCop,
      Value<String?> fechaCompra,
      Value<String?> factura,
      Value<String> estado,
      Value<String?> facturaCompraId,
      Value<int> rowid,
    });
typedef $PiezasUpdateCompanionBuilder =
    PiezasCompanion Function({
      Value<String> id,
      Value<String> tipoPiezaId,
      Value<String?> codigo,
      Value<String?> marca,
      Value<String?> referencia,
      Value<String?> proveedorId,
      Value<String?> lote,
      Value<double?> costoCop,
      Value<String?> fechaCompra,
      Value<String?> factura,
      Value<String> estado,
      Value<String?> facturaCompraId,
      Value<int> rowid,
    });

class $PiezasFilterComposer extends Composer<_$BaseLocal, Piezas> {
  $PiezasFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipoPiezaId => $composableBuilder(
    column: $table.tipoPiezaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get marca => $composableBuilder(
    column: $table.marca,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referencia => $composableBuilder(
    column: $table.referencia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lote => $composableBuilder(
    column: $table.lote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get costoCop => $composableBuilder(
    column: $table.costoCop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fechaCompra => $composableBuilder(
    column: $table.fechaCompra,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get factura => $composableBuilder(
    column: $table.factura,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get facturaCompraId => $composableBuilder(
    column: $table.facturaCompraId,
    builder: (column) => ColumnFilters(column),
  );
}

class $PiezasOrderingComposer extends Composer<_$BaseLocal, Piezas> {
  $PiezasOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipoPiezaId => $composableBuilder(
    column: $table.tipoPiezaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codigo => $composableBuilder(
    column: $table.codigo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get marca => $composableBuilder(
    column: $table.marca,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referencia => $composableBuilder(
    column: $table.referencia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lote => $composableBuilder(
    column: $table.lote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get costoCop => $composableBuilder(
    column: $table.costoCop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fechaCompra => $composableBuilder(
    column: $table.fechaCompra,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get factura => $composableBuilder(
    column: $table.factura,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get facturaCompraId => $composableBuilder(
    column: $table.facturaCompraId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $PiezasAnnotationComposer extends Composer<_$BaseLocal, Piezas> {
  $PiezasAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tipoPiezaId => $composableBuilder(
    column: $table.tipoPiezaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get codigo =>
      $composableBuilder(column: $table.codigo, builder: (column) => column);

  GeneratedColumn<String> get marca =>
      $composableBuilder(column: $table.marca, builder: (column) => column);

  GeneratedColumn<String> get referencia => $composableBuilder(
    column: $table.referencia,
    builder: (column) => column,
  );

  GeneratedColumn<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lote =>
      $composableBuilder(column: $table.lote, builder: (column) => column);

  GeneratedColumn<double> get costoCop =>
      $composableBuilder(column: $table.costoCop, builder: (column) => column);

  GeneratedColumn<String> get fechaCompra => $composableBuilder(
    column: $table.fechaCompra,
    builder: (column) => column,
  );

  GeneratedColumn<String> get factura =>
      $composableBuilder(column: $table.factura, builder: (column) => column);

  GeneratedColumn<String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);

  GeneratedColumn<String> get facturaCompraId => $composableBuilder(
    column: $table.facturaCompraId,
    builder: (column) => column,
  );
}

class $PiezasTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Piezas,
          Pieza,
          $PiezasFilterComposer,
          $PiezasOrderingComposer,
          $PiezasAnnotationComposer,
          $PiezasCreateCompanionBuilder,
          $PiezasUpdateCompanionBuilder,
          (Pieza, BaseReferences<_$BaseLocal, Piezas, Pieza>),
          Pieza,
          PrefetchHooks Function()
        > {
  $PiezasTableManager(_$BaseLocal db, Piezas table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $PiezasFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $PiezasOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $PiezasAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> tipoPiezaId = const Value.absent(),
                Value<String?> codigo = const Value.absent(),
                Value<String?> marca = const Value.absent(),
                Value<String?> referencia = const Value.absent(),
                Value<String?> proveedorId = const Value.absent(),
                Value<String?> lote = const Value.absent(),
                Value<double?> costoCop = const Value.absent(),
                Value<String?> fechaCompra = const Value.absent(),
                Value<String?> factura = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<String?> facturaCompraId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PiezasCompanion(
                id: id,
                tipoPiezaId: tipoPiezaId,
                codigo: codigo,
                marca: marca,
                referencia: referencia,
                proveedorId: proveedorId,
                lote: lote,
                costoCop: costoCop,
                fechaCompra: fechaCompra,
                factura: factura,
                estado: estado,
                facturaCompraId: facturaCompraId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String tipoPiezaId,
                Value<String?> codigo = const Value.absent(),
                Value<String?> marca = const Value.absent(),
                Value<String?> referencia = const Value.absent(),
                Value<String?> proveedorId = const Value.absent(),
                Value<String?> lote = const Value.absent(),
                Value<double?> costoCop = const Value.absent(),
                Value<String?> fechaCompra = const Value.absent(),
                Value<String?> factura = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<String?> facturaCompraId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PiezasCompanion.insert(
                id: id,
                tipoPiezaId: tipoPiezaId,
                codigo: codigo,
                marca: marca,
                referencia: referencia,
                proveedorId: proveedorId,
                lote: lote,
                costoCop: costoCop,
                fechaCompra: fechaCompra,
                factura: factura,
                estado: estado,
                facturaCompraId: facturaCompraId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Piezas, Pieza>(table),
                  BaseReferences<_$BaseLocal, Piezas, Pieza>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $PiezasProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Piezas,
      Pieza,
      $PiezasFilterComposer,
      $PiezasOrderingComposer,
      $PiezasAnnotationComposer,
      $PiezasCreateCompanionBuilder,
      $PiezasUpdateCompanionBuilder,
      (Pieza, BaseReferences<_$BaseLocal, Piezas, Pieza>),
      Pieza,
      PrefetchHooks Function()
    >;
typedef $InstalacionesCreateCompanionBuilder =
    InstalacionesCompanion Function({
      required String id,
      required String piezaId,
      required String posicionId,
      required String desde,
      required int kmDesde,
      Value<String?> hasta,
      Value<int?> kmHasta,
      Value<String?> motivoRetiro,
      Value<bool> porRevisar,
      Value<int> rowid,
    });
typedef $InstalacionesUpdateCompanionBuilder =
    InstalacionesCompanion Function({
      Value<String> id,
      Value<String> piezaId,
      Value<String> posicionId,
      Value<String> desde,
      Value<int> kmDesde,
      Value<String?> hasta,
      Value<int?> kmHasta,
      Value<String?> motivoRetiro,
      Value<bool> porRevisar,
      Value<int> rowid,
    });

class $InstalacionesFilterComposer
    extends Composer<_$BaseLocal, Instalaciones> {
  $InstalacionesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get piezaId => $composableBuilder(
    column: $table.piezaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get desde => $composableBuilder(
    column: $table.desde,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get kmDesde => $composableBuilder(
    column: $table.kmDesde,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hasta => $composableBuilder(
    column: $table.hasta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get kmHasta => $composableBuilder(
    column: $table.kmHasta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivoRetiro => $composableBuilder(
    column: $table.motivoRetiro,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get porRevisar => $composableBuilder(
    column: $table.porRevisar,
    builder: (column) => ColumnFilters(column),
  );
}

class $InstalacionesOrderingComposer
    extends Composer<_$BaseLocal, Instalaciones> {
  $InstalacionesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get piezaId => $composableBuilder(
    column: $table.piezaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get desde => $composableBuilder(
    column: $table.desde,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kmDesde => $composableBuilder(
    column: $table.kmDesde,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hasta => $composableBuilder(
    column: $table.hasta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kmHasta => $composableBuilder(
    column: $table.kmHasta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivoRetiro => $composableBuilder(
    column: $table.motivoRetiro,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get porRevisar => $composableBuilder(
    column: $table.porRevisar,
    builder: (column) => ColumnOrderings(column),
  );
}

class $InstalacionesAnnotationComposer
    extends Composer<_$BaseLocal, Instalaciones> {
  $InstalacionesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get piezaId =>
      $composableBuilder(column: $table.piezaId, builder: (column) => column);

  GeneratedColumn<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get desde =>
      $composableBuilder(column: $table.desde, builder: (column) => column);

  GeneratedColumn<int> get kmDesde =>
      $composableBuilder(column: $table.kmDesde, builder: (column) => column);

  GeneratedColumn<String> get hasta =>
      $composableBuilder(column: $table.hasta, builder: (column) => column);

  GeneratedColumn<int> get kmHasta =>
      $composableBuilder(column: $table.kmHasta, builder: (column) => column);

  GeneratedColumn<String> get motivoRetiro => $composableBuilder(
    column: $table.motivoRetiro,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get porRevisar => $composableBuilder(
    column: $table.porRevisar,
    builder: (column) => column,
  );
}

class $InstalacionesTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Instalaciones,
          Instalacione,
          $InstalacionesFilterComposer,
          $InstalacionesOrderingComposer,
          $InstalacionesAnnotationComposer,
          $InstalacionesCreateCompanionBuilder,
          $InstalacionesUpdateCompanionBuilder,
          (
            Instalacione,
            BaseReferences<_$BaseLocal, Instalaciones, Instalacione>,
          ),
          Instalacione,
          PrefetchHooks Function()
        > {
  $InstalacionesTableManager(_$BaseLocal db, Instalaciones table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $InstalacionesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $InstalacionesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $InstalacionesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> piezaId = const Value.absent(),
                Value<String> posicionId = const Value.absent(),
                Value<String> desde = const Value.absent(),
                Value<int> kmDesde = const Value.absent(),
                Value<String?> hasta = const Value.absent(),
                Value<int?> kmHasta = const Value.absent(),
                Value<String?> motivoRetiro = const Value.absent(),
                Value<bool> porRevisar = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstalacionesCompanion(
                id: id,
                piezaId: piezaId,
                posicionId: posicionId,
                desde: desde,
                kmDesde: kmDesde,
                hasta: hasta,
                kmHasta: kmHasta,
                motivoRetiro: motivoRetiro,
                porRevisar: porRevisar,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String piezaId,
                required String posicionId,
                required String desde,
                required int kmDesde,
                Value<String?> hasta = const Value.absent(),
                Value<int?> kmHasta = const Value.absent(),
                Value<String?> motivoRetiro = const Value.absent(),
                Value<bool> porRevisar = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstalacionesCompanion.insert(
                id: id,
                piezaId: piezaId,
                posicionId: posicionId,
                desde: desde,
                kmDesde: kmDesde,
                hasta: hasta,
                kmHasta: kmHasta,
                motivoRetiro: motivoRetiro,
                porRevisar: porRevisar,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Instalaciones, Instalacione>(table),
                  BaseReferences<_$BaseLocal, Instalaciones, Instalacione>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $InstalacionesProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Instalaciones,
      Instalacione,
      $InstalacionesFilterComposer,
      $InstalacionesOrderingComposer,
      $InstalacionesAnnotationComposer,
      $InstalacionesCreateCompanionBuilder,
      $InstalacionesUpdateCompanionBuilder,
      (Instalacione, BaseReferences<_$BaseLocal, Instalaciones, Instalacione>),
      Instalacione,
      PrefetchHooks Function()
    >;
typedef $TareasProgramadasCreateCompanionBuilder =
    TareasProgramadasCompanion Function({
      required String id,
      required String vehiculoId,
      Value<String?> posicionId,
      required String plantillaId,
      Value<int?> venceKm,
      Value<String?> venceFecha,
      Value<String> estado,
      Value<String?> asignadaA,
      Value<String?> origenId,
      Value<int?> venceHoras,
      Value<String?> motivoCancelacion,
      Value<int> rowid,
    });
typedef $TareasProgramadasUpdateCompanionBuilder =
    TareasProgramadasCompanion Function({
      Value<String> id,
      Value<String> vehiculoId,
      Value<String?> posicionId,
      Value<String> plantillaId,
      Value<int?> venceKm,
      Value<String?> venceFecha,
      Value<String> estado,
      Value<String?> asignadaA,
      Value<String?> origenId,
      Value<int?> venceHoras,
      Value<String?> motivoCancelacion,
      Value<int> rowid,
    });

class $TareasProgramadasFilterComposer
    extends Composer<_$BaseLocal, TareasProgramadas> {
  $TareasProgramadasFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get plantillaId => $composableBuilder(
    column: $table.plantillaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get venceKm => $composableBuilder(
    column: $table.venceKm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get venceFecha => $composableBuilder(
    column: $table.venceFecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asignadaA => $composableBuilder(
    column: $table.asignadaA,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origenId => $composableBuilder(
    column: $table.origenId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get venceHoras => $composableBuilder(
    column: $table.venceHoras,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivoCancelacion => $composableBuilder(
    column: $table.motivoCancelacion,
    builder: (column) => ColumnFilters(column),
  );
}

class $TareasProgramadasOrderingComposer
    extends Composer<_$BaseLocal, TareasProgramadas> {
  $TareasProgramadasOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get plantillaId => $composableBuilder(
    column: $table.plantillaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get venceKm => $composableBuilder(
    column: $table.venceKm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get venceFecha => $composableBuilder(
    column: $table.venceFecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asignadaA => $composableBuilder(
    column: $table.asignadaA,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origenId => $composableBuilder(
    column: $table.origenId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get venceHoras => $composableBuilder(
    column: $table.venceHoras,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivoCancelacion => $composableBuilder(
    column: $table.motivoCancelacion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $TareasProgramadasAnnotationComposer
    extends Composer<_$BaseLocal, TareasProgramadas> {
  $TareasProgramadasAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get plantillaId => $composableBuilder(
    column: $table.plantillaId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get venceKm =>
      $composableBuilder(column: $table.venceKm, builder: (column) => column);

  GeneratedColumn<String> get venceFecha => $composableBuilder(
    column: $table.venceFecha,
    builder: (column) => column,
  );

  GeneratedColumn<String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);

  GeneratedColumn<String> get asignadaA =>
      $composableBuilder(column: $table.asignadaA, builder: (column) => column);

  GeneratedColumn<String> get origenId =>
      $composableBuilder(column: $table.origenId, builder: (column) => column);

  GeneratedColumn<int> get venceHoras => $composableBuilder(
    column: $table.venceHoras,
    builder: (column) => column,
  );

  GeneratedColumn<String> get motivoCancelacion => $composableBuilder(
    column: $table.motivoCancelacion,
    builder: (column) => column,
  );
}

class $TareasProgramadasTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          TareasProgramadas,
          TareasProgramada,
          $TareasProgramadasFilterComposer,
          $TareasProgramadasOrderingComposer,
          $TareasProgramadasAnnotationComposer,
          $TareasProgramadasCreateCompanionBuilder,
          $TareasProgramadasUpdateCompanionBuilder,
          (
            TareasProgramada,
            BaseReferences<_$BaseLocal, TareasProgramadas, TareasProgramada>,
          ),
          TareasProgramada,
          PrefetchHooks Function()
        > {
  $TareasProgramadasTableManager(_$BaseLocal db, TareasProgramadas table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $TareasProgramadasFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $TareasProgramadasOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $TareasProgramadasAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> vehiculoId = const Value.absent(),
                Value<String?> posicionId = const Value.absent(),
                Value<String> plantillaId = const Value.absent(),
                Value<int?> venceKm = const Value.absent(),
                Value<String?> venceFecha = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<String?> asignadaA = const Value.absent(),
                Value<String?> origenId = const Value.absent(),
                Value<int?> venceHoras = const Value.absent(),
                Value<String?> motivoCancelacion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TareasProgramadasCompanion(
                id: id,
                vehiculoId: vehiculoId,
                posicionId: posicionId,
                plantillaId: plantillaId,
                venceKm: venceKm,
                venceFecha: venceFecha,
                estado: estado,
                asignadaA: asignadaA,
                origenId: origenId,
                venceHoras: venceHoras,
                motivoCancelacion: motivoCancelacion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String vehiculoId,
                Value<String?> posicionId = const Value.absent(),
                required String plantillaId,
                Value<int?> venceKm = const Value.absent(),
                Value<String?> venceFecha = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<String?> asignadaA = const Value.absent(),
                Value<String?> origenId = const Value.absent(),
                Value<int?> venceHoras = const Value.absent(),
                Value<String?> motivoCancelacion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TareasProgramadasCompanion.insert(
                id: id,
                vehiculoId: vehiculoId,
                posicionId: posicionId,
                plantillaId: plantillaId,
                venceKm: venceKm,
                venceFecha: venceFecha,
                estado: estado,
                asignadaA: asignadaA,
                origenId: origenId,
                venceHoras: venceHoras,
                motivoCancelacion: motivoCancelacion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<TareasProgramadas, TareasProgramada>(table),
                  BaseReferences<
                    _$BaseLocal,
                    TareasProgramadas,
                    TareasProgramada
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $TareasProgramadasProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      TareasProgramadas,
      TareasProgramada,
      $TareasProgramadasFilterComposer,
      $TareasProgramadasOrderingComposer,
      $TareasProgramadasAnnotationComposer,
      $TareasProgramadasCreateCompanionBuilder,
      $TareasProgramadasUpdateCompanionBuilder,
      (
        TareasProgramada,
        BaseReferences<_$BaseLocal, TareasProgramadas, TareasProgramada>,
      ),
      TareasProgramada,
      PrefetchHooks Function()
    >;
typedef $IntervencionesCreateCompanionBuilder =
    IntervencionesCompanion Function({
      required String id,
      required String vehiculoId,
      Value<String?> posicionId,
      Value<String?> tareaId,
      required String tipo,
      Value<String?> piezaSaleId,
      Value<String?> piezaEntraId,
      required int km,
      required String realizadoEn,
      required String realizadoPor,
      Value<String?> resultado,
      Value<String> mediciones,
      Value<String?> observaciones,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<int?> segundosRegistro,
      Value<int> rowid,
    });
typedef $IntervencionesUpdateCompanionBuilder =
    IntervencionesCompanion Function({
      Value<String> id,
      Value<String> vehiculoId,
      Value<String?> posicionId,
      Value<String?> tareaId,
      Value<String> tipo,
      Value<String?> piezaSaleId,
      Value<String?> piezaEntraId,
      Value<int> km,
      Value<String> realizadoEn,
      Value<String> realizadoPor,
      Value<String?> resultado,
      Value<String> mediciones,
      Value<String?> observaciones,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<int?> segundosRegistro,
      Value<int> rowid,
    });

class $IntervencionesFilterComposer
    extends Composer<_$BaseLocal, Intervenciones> {
  $IntervencionesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tareaId => $composableBuilder(
    column: $table.tareaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get piezaSaleId => $composableBuilder(
    column: $table.piezaSaleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get piezaEntraId => $composableBuilder(
    column: $table.piezaEntraId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get km => $composableBuilder(
    column: $table.km,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get realizadoEn => $composableBuilder(
    column: $table.realizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get realizadoPor => $composableBuilder(
    column: $table.realizadoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultado => $composableBuilder(
    column: $table.resultado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediciones => $composableBuilder(
    column: $table.mediciones,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observaciones => $composableBuilder(
    column: $table.observaciones,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get segundosRegistro => $composableBuilder(
    column: $table.segundosRegistro,
    builder: (column) => ColumnFilters(column),
  );
}

class $IntervencionesOrderingComposer
    extends Composer<_$BaseLocal, Intervenciones> {
  $IntervencionesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tareaId => $composableBuilder(
    column: $table.tareaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get piezaSaleId => $composableBuilder(
    column: $table.piezaSaleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get piezaEntraId => $composableBuilder(
    column: $table.piezaEntraId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get km => $composableBuilder(
    column: $table.km,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get realizadoEn => $composableBuilder(
    column: $table.realizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get realizadoPor => $composableBuilder(
    column: $table.realizadoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultado => $composableBuilder(
    column: $table.resultado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediciones => $composableBuilder(
    column: $table.mediciones,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observaciones => $composableBuilder(
    column: $table.observaciones,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get segundosRegistro => $composableBuilder(
    column: $table.segundosRegistro,
    builder: (column) => ColumnOrderings(column),
  );
}

class $IntervencionesAnnotationComposer
    extends Composer<_$BaseLocal, Intervenciones> {
  $IntervencionesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tareaId =>
      $composableBuilder(column: $table.tareaId, builder: (column) => column);

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get piezaSaleId => $composableBuilder(
    column: $table.piezaSaleId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get piezaEntraId => $composableBuilder(
    column: $table.piezaEntraId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get km =>
      $composableBuilder(column: $table.km, builder: (column) => column);

  GeneratedColumn<String> get realizadoEn => $composableBuilder(
    column: $table.realizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<String> get realizadoPor => $composableBuilder(
    column: $table.realizadoPor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resultado =>
      $composableBuilder(column: $table.resultado, builder: (column) => column);

  GeneratedColumn<String> get mediciones => $composableBuilder(
    column: $table.mediciones,
    builder: (column) => column,
  );

  GeneratedColumn<String> get observaciones => $composableBuilder(
    column: $table.observaciones,
    builder: (column) => column,
  );

  GeneratedColumn<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get segundosRegistro => $composableBuilder(
    column: $table.segundosRegistro,
    builder: (column) => column,
  );
}

class $IntervencionesTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Intervenciones,
          Intervencione,
          $IntervencionesFilterComposer,
          $IntervencionesOrderingComposer,
          $IntervencionesAnnotationComposer,
          $IntervencionesCreateCompanionBuilder,
          $IntervencionesUpdateCompanionBuilder,
          (
            Intervencione,
            BaseReferences<_$BaseLocal, Intervenciones, Intervencione>,
          ),
          Intervencione,
          PrefetchHooks Function()
        > {
  $IntervencionesTableManager(_$BaseLocal db, Intervenciones table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $IntervencionesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $IntervencionesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $IntervencionesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> vehiculoId = const Value.absent(),
                Value<String?> posicionId = const Value.absent(),
                Value<String?> tareaId = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String?> piezaSaleId = const Value.absent(),
                Value<String?> piezaEntraId = const Value.absent(),
                Value<int> km = const Value.absent(),
                Value<String> realizadoEn = const Value.absent(),
                Value<String> realizadoPor = const Value.absent(),
                Value<String?> resultado = const Value.absent(),
                Value<String> mediciones = const Value.absent(),
                Value<String?> observaciones = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<int?> segundosRegistro = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IntervencionesCompanion(
                id: id,
                vehiculoId: vehiculoId,
                posicionId: posicionId,
                tareaId: tareaId,
                tipo: tipo,
                piezaSaleId: piezaSaleId,
                piezaEntraId: piezaEntraId,
                km: km,
                realizadoEn: realizadoEn,
                realizadoPor: realizadoPor,
                resultado: resultado,
                mediciones: mediciones,
                observaciones: observaciones,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                segundosRegistro: segundosRegistro,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String vehiculoId,
                Value<String?> posicionId = const Value.absent(),
                Value<String?> tareaId = const Value.absent(),
                required String tipo,
                Value<String?> piezaSaleId = const Value.absent(),
                Value<String?> piezaEntraId = const Value.absent(),
                required int km,
                required String realizadoEn,
                required String realizadoPor,
                Value<String?> resultado = const Value.absent(),
                Value<String> mediciones = const Value.absent(),
                Value<String?> observaciones = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<int?> segundosRegistro = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IntervencionesCompanion.insert(
                id: id,
                vehiculoId: vehiculoId,
                posicionId: posicionId,
                tareaId: tareaId,
                tipo: tipo,
                piezaSaleId: piezaSaleId,
                piezaEntraId: piezaEntraId,
                km: km,
                realizadoEn: realizadoEn,
                realizadoPor: realizadoPor,
                resultado: resultado,
                mediciones: mediciones,
                observaciones: observaciones,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                segundosRegistro: segundosRegistro,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Intervenciones, Intervencione>(table),
                  BaseReferences<_$BaseLocal, Intervenciones, Intervencione>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $IntervencionesProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Intervenciones,
      Intervencione,
      $IntervencionesFilterComposer,
      $IntervencionesOrderingComposer,
      $IntervencionesAnnotationComposer,
      $IntervencionesCreateCompanionBuilder,
      $IntervencionesUpdateCompanionBuilder,
      (
        Intervencione,
        BaseReferences<_$BaseLocal, Intervenciones, Intervencione>,
      ),
      Intervencione,
      PrefetchHooks Function()
    >;
typedef $NovedadesCreateCompanionBuilder =
    NovedadesCompanion Function({
      required String id,
      required String vehiculoId,
      Value<String?> posicionId,
      required String descripcion,
      Value<int?> km,
      required String reportadoEn,
      required String reportadoPor,
      Value<String> estado,
      Value<String?> cerradaPorIntervencion,
      Value<int?> segundosRegistro,
      Value<int> rowid,
    });
typedef $NovedadesUpdateCompanionBuilder =
    NovedadesCompanion Function({
      Value<String> id,
      Value<String> vehiculoId,
      Value<String?> posicionId,
      Value<String> descripcion,
      Value<int?> km,
      Value<String> reportadoEn,
      Value<String> reportadoPor,
      Value<String> estado,
      Value<String?> cerradaPorIntervencion,
      Value<int?> segundosRegistro,
      Value<int> rowid,
    });

class $NovedadesFilterComposer extends Composer<_$BaseLocal, Novedades> {
  $NovedadesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get km => $composableBuilder(
    column: $table.km,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reportadoEn => $composableBuilder(
    column: $table.reportadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reportadoPor => $composableBuilder(
    column: $table.reportadoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cerradaPorIntervencion => $composableBuilder(
    column: $table.cerradaPorIntervencion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get segundosRegistro => $composableBuilder(
    column: $table.segundosRegistro,
    builder: (column) => ColumnFilters(column),
  );
}

class $NovedadesOrderingComposer extends Composer<_$BaseLocal, Novedades> {
  $NovedadesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get km => $composableBuilder(
    column: $table.km,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reportadoEn => $composableBuilder(
    column: $table.reportadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reportadoPor => $composableBuilder(
    column: $table.reportadoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cerradaPorIntervencion => $composableBuilder(
    column: $table.cerradaPorIntervencion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get segundosRegistro => $composableBuilder(
    column: $table.segundosRegistro,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NovedadesAnnotationComposer extends Composer<_$BaseLocal, Novedades> {
  $NovedadesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get posicionId => $composableBuilder(
    column: $table.posicionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get km =>
      $composableBuilder(column: $table.km, builder: (column) => column);

  GeneratedColumn<String> get reportadoEn => $composableBuilder(
    column: $table.reportadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reportadoPor => $composableBuilder(
    column: $table.reportadoPor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);

  GeneratedColumn<String> get cerradaPorIntervencion => $composableBuilder(
    column: $table.cerradaPorIntervencion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get segundosRegistro => $composableBuilder(
    column: $table.segundosRegistro,
    builder: (column) => column,
  );
}

class $NovedadesTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Novedades,
          Novedade,
          $NovedadesFilterComposer,
          $NovedadesOrderingComposer,
          $NovedadesAnnotationComposer,
          $NovedadesCreateCompanionBuilder,
          $NovedadesUpdateCompanionBuilder,
          (Novedade, BaseReferences<_$BaseLocal, Novedades, Novedade>),
          Novedade,
          PrefetchHooks Function()
        > {
  $NovedadesTableManager(_$BaseLocal db, Novedades table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NovedadesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NovedadesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NovedadesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> vehiculoId = const Value.absent(),
                Value<String?> posicionId = const Value.absent(),
                Value<String> descripcion = const Value.absent(),
                Value<int?> km = const Value.absent(),
                Value<String> reportadoEn = const Value.absent(),
                Value<String> reportadoPor = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<String?> cerradaPorIntervencion = const Value.absent(),
                Value<int?> segundosRegistro = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NovedadesCompanion(
                id: id,
                vehiculoId: vehiculoId,
                posicionId: posicionId,
                descripcion: descripcion,
                km: km,
                reportadoEn: reportadoEn,
                reportadoPor: reportadoPor,
                estado: estado,
                cerradaPorIntervencion: cerradaPorIntervencion,
                segundosRegistro: segundosRegistro,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String vehiculoId,
                Value<String?> posicionId = const Value.absent(),
                required String descripcion,
                Value<int?> km = const Value.absent(),
                required String reportadoEn,
                required String reportadoPor,
                Value<String> estado = const Value.absent(),
                Value<String?> cerradaPorIntervencion = const Value.absent(),
                Value<int?> segundosRegistro = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NovedadesCompanion.insert(
                id: id,
                vehiculoId: vehiculoId,
                posicionId: posicionId,
                descripcion: descripcion,
                km: km,
                reportadoEn: reportadoEn,
                reportadoPor: reportadoPor,
                estado: estado,
                cerradaPorIntervencion: cerradaPorIntervencion,
                segundosRegistro: segundosRegistro,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Novedades, Novedade>(table),
                  BaseReferences<_$BaseLocal, Novedades, Novedade>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NovedadesProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Novedades,
      Novedade,
      $NovedadesFilterComposer,
      $NovedadesOrderingComposer,
      $NovedadesAnnotationComposer,
      $NovedadesCreateCompanionBuilder,
      $NovedadesUpdateCompanionBuilder,
      (Novedade, BaseReferences<_$BaseLocal, Novedades, Novedade>),
      Novedade,
      PrefetchHooks Function()
    >;
typedef $FotosCreateCompanionBuilder =
    FotosCompanion Function({
      required String id,
      Value<String?> intervencionId,
      Value<String?> novedadId,
      required String ruta,
      Value<int?> bytes,
      Value<bool> subida,
      required String tomadaEn,
      Value<int> rowid,
    });
typedef $FotosUpdateCompanionBuilder =
    FotosCompanion Function({
      Value<String> id,
      Value<String?> intervencionId,
      Value<String?> novedadId,
      Value<String> ruta,
      Value<int?> bytes,
      Value<bool> subida,
      Value<String> tomadaEn,
      Value<int> rowid,
    });

class $FotosFilterComposer extends Composer<_$BaseLocal, Fotos> {
  $FotosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get intervencionId => $composableBuilder(
    column: $table.intervencionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get novedadId => $composableBuilder(
    column: $table.novedadId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ruta => $composableBuilder(
    column: $table.ruta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get subida => $composableBuilder(
    column: $table.subida,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tomadaEn => $composableBuilder(
    column: $table.tomadaEn,
    builder: (column) => ColumnFilters(column),
  );
}

class $FotosOrderingComposer extends Composer<_$BaseLocal, Fotos> {
  $FotosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get intervencionId => $composableBuilder(
    column: $table.intervencionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get novedadId => $composableBuilder(
    column: $table.novedadId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ruta => $composableBuilder(
    column: $table.ruta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get subida => $composableBuilder(
    column: $table.subida,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tomadaEn => $composableBuilder(
    column: $table.tomadaEn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $FotosAnnotationComposer extends Composer<_$BaseLocal, Fotos> {
  $FotosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get intervencionId => $composableBuilder(
    column: $table.intervencionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get novedadId =>
      $composableBuilder(column: $table.novedadId, builder: (column) => column);

  GeneratedColumn<String> get ruta =>
      $composableBuilder(column: $table.ruta, builder: (column) => column);

  GeneratedColumn<int> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<bool> get subida =>
      $composableBuilder(column: $table.subida, builder: (column) => column);

  GeneratedColumn<String> get tomadaEn =>
      $composableBuilder(column: $table.tomadaEn, builder: (column) => column);
}

class $FotosTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Fotos,
          Foto,
          $FotosFilterComposer,
          $FotosOrderingComposer,
          $FotosAnnotationComposer,
          $FotosCreateCompanionBuilder,
          $FotosUpdateCompanionBuilder,
          (Foto, BaseReferences<_$BaseLocal, Fotos, Foto>),
          Foto,
          PrefetchHooks Function()
        > {
  $FotosTableManager(_$BaseLocal db, Fotos table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $FotosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $FotosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $FotosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> intervencionId = const Value.absent(),
                Value<String?> novedadId = const Value.absent(),
                Value<String> ruta = const Value.absent(),
                Value<int?> bytes = const Value.absent(),
                Value<bool> subida = const Value.absent(),
                Value<String> tomadaEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FotosCompanion(
                id: id,
                intervencionId: intervencionId,
                novedadId: novedadId,
                ruta: ruta,
                bytes: bytes,
                subida: subida,
                tomadaEn: tomadaEn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> intervencionId = const Value.absent(),
                Value<String?> novedadId = const Value.absent(),
                required String ruta,
                Value<int?> bytes = const Value.absent(),
                Value<bool> subida = const Value.absent(),
                required String tomadaEn,
                Value<int> rowid = const Value.absent(),
              }) => FotosCompanion.insert(
                id: id,
                intervencionId: intervencionId,
                novedadId: novedadId,
                ruta: ruta,
                bytes: bytes,
                subida: subida,
                tomadaEn: tomadaEn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Fotos, Foto>(table),
                  BaseReferences<_$BaseLocal, Fotos, Foto>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $FotosProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Fotos,
      Foto,
      $FotosFilterComposer,
      $FotosOrderingComposer,
      $FotosAnnotationComposer,
      $FotosCreateCompanionBuilder,
      $FotosUpdateCompanionBuilder,
      (Foto, BaseReferences<_$BaseLocal, Fotos, Foto>),
      Foto,
      PrefetchHooks Function()
    >;
typedef $DocumentosCreateCompanionBuilder =
    DocumentosCompanion Function({
      required String id,
      Value<String?> vehiculoId,
      Value<String?> usuarioId,
      required String tipo,
      Value<String?> nombre,
      Value<String?> numero,
      Value<String?> entidad,
      required String vence,
      Value<bool> activo,
      Value<int> rowid,
    });
typedef $DocumentosUpdateCompanionBuilder =
    DocumentosCompanion Function({
      Value<String> id,
      Value<String?> vehiculoId,
      Value<String?> usuarioId,
      Value<String> tipo,
      Value<String?> nombre,
      Value<String?> numero,
      Value<String?> entidad,
      Value<String> vence,
      Value<bool> activo,
      Value<int> rowid,
    });

class $DocumentosFilterComposer extends Composer<_$BaseLocal, Documentos> {
  $DocumentosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get usuarioId => $composableBuilder(
    column: $table.usuarioId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entidad => $composableBuilder(
    column: $table.entidad,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vence => $composableBuilder(
    column: $table.vence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnFilters(column),
  );
}

class $DocumentosOrderingComposer extends Composer<_$BaseLocal, Documentos> {
  $DocumentosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get usuarioId => $composableBuilder(
    column: $table.usuarioId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entidad => $composableBuilder(
    column: $table.entidad,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vence => $composableBuilder(
    column: $table.vence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get activo => $composableBuilder(
    column: $table.activo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $DocumentosAnnotationComposer extends Composer<_$BaseLocal, Documentos> {
  $DocumentosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get usuarioId =>
      $composableBuilder(column: $table.usuarioId, builder: (column) => column);

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get numero =>
      $composableBuilder(column: $table.numero, builder: (column) => column);

  GeneratedColumn<String> get entidad =>
      $composableBuilder(column: $table.entidad, builder: (column) => column);

  GeneratedColumn<String> get vence =>
      $composableBuilder(column: $table.vence, builder: (column) => column);

  GeneratedColumn<bool> get activo =>
      $composableBuilder(column: $table.activo, builder: (column) => column);
}

class $DocumentosTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Documentos,
          Documento,
          $DocumentosFilterComposer,
          $DocumentosOrderingComposer,
          $DocumentosAnnotationComposer,
          $DocumentosCreateCompanionBuilder,
          $DocumentosUpdateCompanionBuilder,
          (Documento, BaseReferences<_$BaseLocal, Documentos, Documento>),
          Documento,
          PrefetchHooks Function()
        > {
  $DocumentosTableManager(_$BaseLocal db, Documentos table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DocumentosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DocumentosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DocumentosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> vehiculoId = const Value.absent(),
                Value<String?> usuarioId = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String?> nombre = const Value.absent(),
                Value<String?> numero = const Value.absent(),
                Value<String?> entidad = const Value.absent(),
                Value<String> vence = const Value.absent(),
                Value<bool> activo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DocumentosCompanion(
                id: id,
                vehiculoId: vehiculoId,
                usuarioId: usuarioId,
                tipo: tipo,
                nombre: nombre,
                numero: numero,
                entidad: entidad,
                vence: vence,
                activo: activo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> vehiculoId = const Value.absent(),
                Value<String?> usuarioId = const Value.absent(),
                required String tipo,
                Value<String?> nombre = const Value.absent(),
                Value<String?> numero = const Value.absent(),
                Value<String?> entidad = const Value.absent(),
                required String vence,
                Value<bool> activo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DocumentosCompanion.insert(
                id: id,
                vehiculoId: vehiculoId,
                usuarioId: usuarioId,
                tipo: tipo,
                nombre: nombre,
                numero: numero,
                entidad: entidad,
                vence: vence,
                activo: activo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Documentos, Documento>(table),
                  BaseReferences<_$BaseLocal, Documentos, Documento>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $DocumentosProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Documentos,
      Documento,
      $DocumentosFilterComposer,
      $DocumentosOrderingComposer,
      $DocumentosAnnotationComposer,
      $DocumentosCreateCompanionBuilder,
      $DocumentosUpdateCompanionBuilder,
      (Documento, BaseReferences<_$BaseLocal, Documentos, Documento>),
      Documento,
      PrefetchHooks Function()
    >;
typedef $SolicitudesCreateCompanionBuilder =
    SolicitudesCompanion Function({
      required String id,
      Value<String?> vehiculoId,
      required String descripcion,
      Value<int> cantidad,
      Value<int?> valorCop,
      Value<String> estado,
      required String pedidoPor,
      Value<String?> respondidaPor,
      Value<String?> respondidaEn,
      Value<String?> respuesta,
      required String creadoEn,
      Value<int> rowid,
    });
typedef $SolicitudesUpdateCompanionBuilder =
    SolicitudesCompanion Function({
      Value<String> id,
      Value<String?> vehiculoId,
      Value<String> descripcion,
      Value<int> cantidad,
      Value<int?> valorCop,
      Value<String> estado,
      Value<String> pedidoPor,
      Value<String?> respondidaPor,
      Value<String?> respondidaEn,
      Value<String?> respuesta,
      Value<String> creadoEn,
      Value<int> rowid,
    });

class $SolicitudesFilterComposer extends Composer<_$BaseLocal, Solicitudes> {
  $SolicitudesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cantidad => $composableBuilder(
    column: $table.cantidad,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get valorCop => $composableBuilder(
    column: $table.valorCop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pedidoPor => $composableBuilder(
    column: $table.pedidoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get respondidaPor => $composableBuilder(
    column: $table.respondidaPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get respondidaEn => $composableBuilder(
    column: $table.respondidaEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get respuesta => $composableBuilder(
    column: $table.respuesta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creadoEn => $composableBuilder(
    column: $table.creadoEn,
    builder: (column) => ColumnFilters(column),
  );
}

class $SolicitudesOrderingComposer extends Composer<_$BaseLocal, Solicitudes> {
  $SolicitudesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cantidad => $composableBuilder(
    column: $table.cantidad,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get valorCop => $composableBuilder(
    column: $table.valorCop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pedidoPor => $composableBuilder(
    column: $table.pedidoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get respondidaPor => $composableBuilder(
    column: $table.respondidaPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get respondidaEn => $composableBuilder(
    column: $table.respondidaEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get respuesta => $composableBuilder(
    column: $table.respuesta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creadoEn => $composableBuilder(
    column: $table.creadoEn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SolicitudesAnnotationComposer
    extends Composer<_$BaseLocal, Solicitudes> {
  $SolicitudesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cantidad =>
      $composableBuilder(column: $table.cantidad, builder: (column) => column);

  GeneratedColumn<int> get valorCop =>
      $composableBuilder(column: $table.valorCop, builder: (column) => column);

  GeneratedColumn<String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);

  GeneratedColumn<String> get pedidoPor =>
      $composableBuilder(column: $table.pedidoPor, builder: (column) => column);

  GeneratedColumn<String> get respondidaPor => $composableBuilder(
    column: $table.respondidaPor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get respondidaEn => $composableBuilder(
    column: $table.respondidaEn,
    builder: (column) => column,
  );

  GeneratedColumn<String> get respuesta =>
      $composableBuilder(column: $table.respuesta, builder: (column) => column);

  GeneratedColumn<String> get creadoEn =>
      $composableBuilder(column: $table.creadoEn, builder: (column) => column);
}

class $SolicitudesTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Solicitudes,
          Solicitude,
          $SolicitudesFilterComposer,
          $SolicitudesOrderingComposer,
          $SolicitudesAnnotationComposer,
          $SolicitudesCreateCompanionBuilder,
          $SolicitudesUpdateCompanionBuilder,
          (Solicitude, BaseReferences<_$BaseLocal, Solicitudes, Solicitude>),
          Solicitude,
          PrefetchHooks Function()
        > {
  $SolicitudesTableManager(_$BaseLocal db, Solicitudes table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SolicitudesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SolicitudesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SolicitudesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> vehiculoId = const Value.absent(),
                Value<String> descripcion = const Value.absent(),
                Value<int> cantidad = const Value.absent(),
                Value<int?> valorCop = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<String> pedidoPor = const Value.absent(),
                Value<String?> respondidaPor = const Value.absent(),
                Value<String?> respondidaEn = const Value.absent(),
                Value<String?> respuesta = const Value.absent(),
                Value<String> creadoEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SolicitudesCompanion(
                id: id,
                vehiculoId: vehiculoId,
                descripcion: descripcion,
                cantidad: cantidad,
                valorCop: valorCop,
                estado: estado,
                pedidoPor: pedidoPor,
                respondidaPor: respondidaPor,
                respondidaEn: respondidaEn,
                respuesta: respuesta,
                creadoEn: creadoEn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> vehiculoId = const Value.absent(),
                required String descripcion,
                Value<int> cantidad = const Value.absent(),
                Value<int?> valorCop = const Value.absent(),
                Value<String> estado = const Value.absent(),
                required String pedidoPor,
                Value<String?> respondidaPor = const Value.absent(),
                Value<String?> respondidaEn = const Value.absent(),
                Value<String?> respuesta = const Value.absent(),
                required String creadoEn,
                Value<int> rowid = const Value.absent(),
              }) => SolicitudesCompanion.insert(
                id: id,
                vehiculoId: vehiculoId,
                descripcion: descripcion,
                cantidad: cantidad,
                valorCop: valorCop,
                estado: estado,
                pedidoPor: pedidoPor,
                respondidaPor: respondidaPor,
                respondidaEn: respondidaEn,
                respuesta: respuesta,
                creadoEn: creadoEn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Solicitudes, Solicitude>(table),
                  BaseReferences<_$BaseLocal, Solicitudes, Solicitude>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SolicitudesProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Solicitudes,
      Solicitude,
      $SolicitudesFilterComposer,
      $SolicitudesOrderingComposer,
      $SolicitudesAnnotationComposer,
      $SolicitudesCreateCompanionBuilder,
      $SolicitudesUpdateCompanionBuilder,
      (Solicitude, BaseReferences<_$BaseLocal, Solicitudes, Solicitude>),
      Solicitude,
      PrefetchHooks Function()
    >;
typedef $GastosCreateCompanionBuilder =
    GastosCompanion Function({
      required String id,
      Value<String?> vehiculoId,
      required String categoria,
      Value<String?> descripcion,
      required int valorCop,
      required String fecha,
      Value<String?> proveedor,
      Value<String?> factura,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<String?> facturaCompraId,
      Value<String?> proveedorId,
      Value<int> rowid,
    });
typedef $GastosUpdateCompanionBuilder =
    GastosCompanion Function({
      Value<String> id,
      Value<String?> vehiculoId,
      Value<String> categoria,
      Value<String?> descripcion,
      Value<int> valorCop,
      Value<String> fecha,
      Value<String?> proveedor,
      Value<String?> factura,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<String?> facturaCompraId,
      Value<String?> proveedorId,
      Value<int> rowid,
    });

class $GastosFilterComposer extends Composer<_$BaseLocal, Gastos> {
  $GastosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get valorCop => $composableBuilder(
    column: $table.valorCop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get proveedor => $composableBuilder(
    column: $table.proveedor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get factura => $composableBuilder(
    column: $table.factura,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get facturaCompraId => $composableBuilder(
    column: $table.facturaCompraId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => ColumnFilters(column),
  );
}

class $GastosOrderingComposer extends Composer<_$BaseLocal, Gastos> {
  $GastosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get valorCop => $composableBuilder(
    column: $table.valorCop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get proveedor => $composableBuilder(
    column: $table.proveedor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get factura => $composableBuilder(
    column: $table.factura,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get facturaCompraId => $composableBuilder(
    column: $table.facturaCompraId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $GastosAnnotationComposer extends Composer<_$BaseLocal, Gastos> {
  $GastosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get vehiculoId => $composableBuilder(
    column: $table.vehiculoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoria =>
      $composableBuilder(column: $table.categoria, builder: (column) => column);

  GeneratedColumn<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get valorCop =>
      $composableBuilder(column: $table.valorCop, builder: (column) => column);

  GeneratedColumn<String> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);

  GeneratedColumn<String> get proveedor =>
      $composableBuilder(column: $table.proveedor, builder: (column) => column);

  GeneratedColumn<String> get factura =>
      $composableBuilder(column: $table.factura, builder: (column) => column);

  GeneratedColumn<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get facturaCompraId => $composableBuilder(
    column: $table.facturaCompraId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => column,
  );
}

class $GastosTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Gastos,
          Gasto,
          $GastosFilterComposer,
          $GastosOrderingComposer,
          $GastosAnnotationComposer,
          $GastosCreateCompanionBuilder,
          $GastosUpdateCompanionBuilder,
          (Gasto, BaseReferences<_$BaseLocal, Gastos, Gasto>),
          Gasto,
          PrefetchHooks Function()
        > {
  $GastosTableManager(_$BaseLocal db, Gastos table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $GastosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $GastosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $GastosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> vehiculoId = const Value.absent(),
                Value<String> categoria = const Value.absent(),
                Value<String?> descripcion = const Value.absent(),
                Value<int> valorCop = const Value.absent(),
                Value<String> fecha = const Value.absent(),
                Value<String?> proveedor = const Value.absent(),
                Value<String?> factura = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<String?> facturaCompraId = const Value.absent(),
                Value<String?> proveedorId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GastosCompanion(
                id: id,
                vehiculoId: vehiculoId,
                categoria: categoria,
                descripcion: descripcion,
                valorCop: valorCop,
                fecha: fecha,
                proveedor: proveedor,
                factura: factura,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                facturaCompraId: facturaCompraId,
                proveedorId: proveedorId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> vehiculoId = const Value.absent(),
                required String categoria,
                Value<String?> descripcion = const Value.absent(),
                required int valorCop,
                required String fecha,
                Value<String?> proveedor = const Value.absent(),
                Value<String?> factura = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<String?> facturaCompraId = const Value.absent(),
                Value<String?> proveedorId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GastosCompanion.insert(
                id: id,
                vehiculoId: vehiculoId,
                categoria: categoria,
                descripcion: descripcion,
                valorCop: valorCop,
                fecha: fecha,
                proveedor: proveedor,
                factura: factura,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                facturaCompraId: facturaCompraId,
                proveedorId: proveedorId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Gastos, Gasto>(table),
                  BaseReferences<_$BaseLocal, Gastos, Gasto>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $GastosProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Gastos,
      Gasto,
      $GastosFilterComposer,
      $GastosOrderingComposer,
      $GastosAnnotationComposer,
      $GastosCreateCompanionBuilder,
      $GastosUpdateCompanionBuilder,
      (Gasto, BaseReferences<_$BaseLocal, Gastos, Gasto>),
      Gasto,
      PrefetchHooks Function()
    >;
typedef $FacturasCompraCreateCompanionBuilder =
    FacturasCompraCompanion Function({
      required String id,
      Value<String?> proveedorId,
      required String numero,
      required String fecha,
      Value<String?> tipoSoporte,
      Value<String?> codigoUnico,
      Value<double?> subtotalCop,
      Value<double?> ivaCop,
      Value<double?> totalCop,
      Value<String?> formaPago,
      Value<double?> retencionCop,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<String?> creadoPor,
      Value<int> rowid,
    });
typedef $FacturasCompraUpdateCompanionBuilder =
    FacturasCompraCompanion Function({
      Value<String> id,
      Value<String?> proveedorId,
      Value<String> numero,
      Value<String> fecha,
      Value<String?> tipoSoporte,
      Value<String?> codigoUnico,
      Value<double?> subtotalCop,
      Value<double?> ivaCop,
      Value<double?> totalCop,
      Value<String?> formaPago,
      Value<double?> retencionCop,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<String?> creadoPor,
      Value<int> rowid,
    });

class $FacturasCompraFilterComposer
    extends Composer<_$BaseLocal, FacturasCompra> {
  $FacturasCompraFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipoSoporte => $composableBuilder(
    column: $table.tipoSoporte,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codigoUnico => $composableBuilder(
    column: $table.codigoUnico,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get subtotalCop => $composableBuilder(
    column: $table.subtotalCop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ivaCop => $composableBuilder(
    column: $table.ivaCop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalCop => $composableBuilder(
    column: $table.totalCop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get formaPago => $composableBuilder(
    column: $table.formaPago,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get retencionCop => $composableBuilder(
    column: $table.retencionCop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creadoPor => $composableBuilder(
    column: $table.creadoPor,
    builder: (column) => ColumnFilters(column),
  );
}

class $FacturasCompraOrderingComposer
    extends Composer<_$BaseLocal, FacturasCompra> {
  $FacturasCompraOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipoSoporte => $composableBuilder(
    column: $table.tipoSoporte,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codigoUnico => $composableBuilder(
    column: $table.codigoUnico,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get subtotalCop => $composableBuilder(
    column: $table.subtotalCop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ivaCop => $composableBuilder(
    column: $table.ivaCop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalCop => $composableBuilder(
    column: $table.totalCop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get formaPago => $composableBuilder(
    column: $table.formaPago,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get retencionCop => $composableBuilder(
    column: $table.retencionCop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creadoPor => $composableBuilder(
    column: $table.creadoPor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $FacturasCompraAnnotationComposer
    extends Composer<_$BaseLocal, FacturasCompra> {
  $FacturasCompraAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get proveedorId => $composableBuilder(
    column: $table.proveedorId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numero =>
      $composableBuilder(column: $table.numero, builder: (column) => column);

  GeneratedColumn<String> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);

  GeneratedColumn<String> get tipoSoporte => $composableBuilder(
    column: $table.tipoSoporte,
    builder: (column) => column,
  );

  GeneratedColumn<String> get codigoUnico => $composableBuilder(
    column: $table.codigoUnico,
    builder: (column) => column,
  );

  GeneratedColumn<double> get subtotalCop => $composableBuilder(
    column: $table.subtotalCop,
    builder: (column) => column,
  );

  GeneratedColumn<double> get ivaCop =>
      $composableBuilder(column: $table.ivaCop, builder: (column) => column);

  GeneratedColumn<double> get totalCop =>
      $composableBuilder(column: $table.totalCop, builder: (column) => column);

  GeneratedColumn<String> get formaPago =>
      $composableBuilder(column: $table.formaPago, builder: (column) => column);

  GeneratedColumn<double> get retencionCop => $composableBuilder(
    column: $table.retencionCop,
    builder: (column) => column,
  );

  GeneratedColumn<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get creadoPor =>
      $composableBuilder(column: $table.creadoPor, builder: (column) => column);
}

class $FacturasCompraTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          FacturasCompra,
          FacturasCompraData,
          $FacturasCompraFilterComposer,
          $FacturasCompraOrderingComposer,
          $FacturasCompraAnnotationComposer,
          $FacturasCompraCreateCompanionBuilder,
          $FacturasCompraUpdateCompanionBuilder,
          (
            FacturasCompraData,
            BaseReferences<_$BaseLocal, FacturasCompra, FacturasCompraData>,
          ),
          FacturasCompraData,
          PrefetchHooks Function()
        > {
  $FacturasCompraTableManager(_$BaseLocal db, FacturasCompra table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $FacturasCompraFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $FacturasCompraOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $FacturasCompraAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> proveedorId = const Value.absent(),
                Value<String> numero = const Value.absent(),
                Value<String> fecha = const Value.absent(),
                Value<String?> tipoSoporte = const Value.absent(),
                Value<String?> codigoUnico = const Value.absent(),
                Value<double?> subtotalCop = const Value.absent(),
                Value<double?> ivaCop = const Value.absent(),
                Value<double?> totalCop = const Value.absent(),
                Value<String?> formaPago = const Value.absent(),
                Value<double?> retencionCop = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<String?> creadoPor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FacturasCompraCompanion(
                id: id,
                proveedorId: proveedorId,
                numero: numero,
                fecha: fecha,
                tipoSoporte: tipoSoporte,
                codigoUnico: codigoUnico,
                subtotalCop: subtotalCop,
                ivaCop: ivaCop,
                totalCop: totalCop,
                formaPago: formaPago,
                retencionCop: retencionCop,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                creadoPor: creadoPor,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> proveedorId = const Value.absent(),
                required String numero,
                required String fecha,
                Value<String?> tipoSoporte = const Value.absent(),
                Value<String?> codigoUnico = const Value.absent(),
                Value<double?> subtotalCop = const Value.absent(),
                Value<double?> ivaCop = const Value.absent(),
                Value<double?> totalCop = const Value.absent(),
                Value<String?> formaPago = const Value.absent(),
                Value<double?> retencionCop = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<String?> creadoPor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FacturasCompraCompanion.insert(
                id: id,
                proveedorId: proveedorId,
                numero: numero,
                fecha: fecha,
                tipoSoporte: tipoSoporte,
                codigoUnico: codigoUnico,
                subtotalCop: subtotalCop,
                ivaCop: ivaCop,
                totalCop: totalCop,
                formaPago: formaPago,
                retencionCop: retencionCop,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                creadoPor: creadoPor,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<FacturasCompra, FacturasCompraData>(table),
                  BaseReferences<
                    _$BaseLocal,
                    FacturasCompra,
                    FacturasCompraData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $FacturasCompraProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      FacturasCompra,
      FacturasCompraData,
      $FacturasCompraFilterComposer,
      $FacturasCompraOrderingComposer,
      $FacturasCompraAnnotationComposer,
      $FacturasCompraCreateCompanionBuilder,
      $FacturasCompraUpdateCompanionBuilder,
      (
        FacturasCompraData,
        BaseReferences<_$BaseLocal, FacturasCompra, FacturasCompraData>,
      ),
      FacturasCompraData,
      PrefetchHooks Function()
    >;
typedef $InventariosCreateCompanionBuilder =
    InventariosCompanion Function({
      required String id,
      required String contadoEn,
      Value<String> lineas,
      Value<String?> nota,
      Value<String?> creadoPor,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<int> rowid,
    });
typedef $InventariosUpdateCompanionBuilder =
    InventariosCompanion Function({
      Value<String> id,
      Value<String> contadoEn,
      Value<String> lineas,
      Value<String?> nota,
      Value<String?> creadoPor,
      Value<String?> anuladoPor,
      Value<String?> motivoAnulacion,
      Value<int> rowid,
    });

class $InventariosFilterComposer extends Composer<_$BaseLocal, Inventarios> {
  $InventariosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contadoEn => $composableBuilder(
    column: $table.contadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lineas => $composableBuilder(
    column: $table.lineas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nota => $composableBuilder(
    column: $table.nota,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creadoPor => $composableBuilder(
    column: $table.creadoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnFilters(column),
  );
}

class $InventariosOrderingComposer extends Composer<_$BaseLocal, Inventarios> {
  $InventariosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contadoEn => $composableBuilder(
    column: $table.contadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lineas => $composableBuilder(
    column: $table.lineas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nota => $composableBuilder(
    column: $table.nota,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creadoPor => $composableBuilder(
    column: $table.creadoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $InventariosAnnotationComposer
    extends Composer<_$BaseLocal, Inventarios> {
  $InventariosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get contadoEn =>
      $composableBuilder(column: $table.contadoEn, builder: (column) => column);

  GeneratedColumn<String> get lineas =>
      $composableBuilder(column: $table.lineas, builder: (column) => column);

  GeneratedColumn<String> get nota =>
      $composableBuilder(column: $table.nota, builder: (column) => column);

  GeneratedColumn<String> get creadoPor =>
      $composableBuilder(column: $table.creadoPor, builder: (column) => column);

  GeneratedColumn<String> get anuladoPor => $composableBuilder(
    column: $table.anuladoPor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get motivoAnulacion => $composableBuilder(
    column: $table.motivoAnulacion,
    builder: (column) => column,
  );
}

class $InventariosTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Inventarios,
          Inventario,
          $InventariosFilterComposer,
          $InventariosOrderingComposer,
          $InventariosAnnotationComposer,
          $InventariosCreateCompanionBuilder,
          $InventariosUpdateCompanionBuilder,
          (Inventario, BaseReferences<_$BaseLocal, Inventarios, Inventario>),
          Inventario,
          PrefetchHooks Function()
        > {
  $InventariosTableManager(_$BaseLocal db, Inventarios table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $InventariosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $InventariosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $InventariosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> contadoEn = const Value.absent(),
                Value<String> lineas = const Value.absent(),
                Value<String?> nota = const Value.absent(),
                Value<String?> creadoPor = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventariosCompanion(
                id: id,
                contadoEn: contadoEn,
                lineas: lineas,
                nota: nota,
                creadoPor: creadoPor,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String contadoEn,
                Value<String> lineas = const Value.absent(),
                Value<String?> nota = const Value.absent(),
                Value<String?> creadoPor = const Value.absent(),
                Value<String?> anuladoPor = const Value.absent(),
                Value<String?> motivoAnulacion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventariosCompanion.insert(
                id: id,
                contadoEn: contadoEn,
                lineas: lineas,
                nota: nota,
                creadoPor: creadoPor,
                anuladoPor: anuladoPor,
                motivoAnulacion: motivoAnulacion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Inventarios, Inventario>(table),
                  BaseReferences<_$BaseLocal, Inventarios, Inventario>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $InventariosProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Inventarios,
      Inventario,
      $InventariosFilterComposer,
      $InventariosOrderingComposer,
      $InventariosAnnotationComposer,
      $InventariosCreateCompanionBuilder,
      $InventariosUpdateCompanionBuilder,
      (Inventario, BaseReferences<_$BaseLocal, Inventarios, Inventario>),
      Inventario,
      PrefetchHooks Function()
    >;
typedef $ConteoCreateCompanionBuilder =
    ConteoCompanion Function({
      required String linea,
      required int contada,
      Value<String?> motivo,
      Value<String> faltan,
      Value<int> rowid,
    });
typedef $ConteoUpdateCompanionBuilder =
    ConteoCompanion Function({
      Value<String> linea,
      Value<int> contada,
      Value<String?> motivo,
      Value<String> faltan,
      Value<int> rowid,
    });

class $ConteoFilterComposer extends Composer<_$BaseLocal, Conteo> {
  $ConteoFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get linea => $composableBuilder(
    column: $table.linea,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contada => $composableBuilder(
    column: $table.contada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get faltan => $composableBuilder(
    column: $table.faltan,
    builder: (column) => ColumnFilters(column),
  );
}

class $ConteoOrderingComposer extends Composer<_$BaseLocal, Conteo> {
  $ConteoOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get linea => $composableBuilder(
    column: $table.linea,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contada => $composableBuilder(
    column: $table.contada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get faltan => $composableBuilder(
    column: $table.faltan,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ConteoAnnotationComposer extends Composer<_$BaseLocal, Conteo> {
  $ConteoAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get linea =>
      $composableBuilder(column: $table.linea, builder: (column) => column);

  GeneratedColumn<int> get contada =>
      $composableBuilder(column: $table.contada, builder: (column) => column);

  GeneratedColumn<String> get motivo =>
      $composableBuilder(column: $table.motivo, builder: (column) => column);

  GeneratedColumn<String> get faltan =>
      $composableBuilder(column: $table.faltan, builder: (column) => column);
}

class $ConteoTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Conteo,
          ConteoData,
          $ConteoFilterComposer,
          $ConteoOrderingComposer,
          $ConteoAnnotationComposer,
          $ConteoCreateCompanionBuilder,
          $ConteoUpdateCompanionBuilder,
          (ConteoData, BaseReferences<_$BaseLocal, Conteo, ConteoData>),
          ConteoData,
          PrefetchHooks Function()
        > {
  $ConteoTableManager(_$BaseLocal db, Conteo table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ConteoFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ConteoOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ConteoAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> linea = const Value.absent(),
                Value<int> contada = const Value.absent(),
                Value<String?> motivo = const Value.absent(),
                Value<String> faltan = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConteoCompanion(
                linea: linea,
                contada: contada,
                motivo: motivo,
                faltan: faltan,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String linea,
                required int contada,
                Value<String?> motivo = const Value.absent(),
                Value<String> faltan = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConteoCompanion.insert(
                linea: linea,
                contada: contada,
                motivo: motivo,
                faltan: faltan,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Conteo, ConteoData>(table),
                  BaseReferences<_$BaseLocal, Conteo, ConteoData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ConteoProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Conteo,
      ConteoData,
      $ConteoFilterComposer,
      $ConteoOrderingComposer,
      $ConteoAnnotationComposer,
      $ConteoCreateCompanionBuilder,
      $ConteoUpdateCompanionBuilder,
      (ConteoData, BaseReferences<_$BaseLocal, Conteo, ConteoData>),
      ConteoData,
      PrefetchHooks Function()
    >;
typedef $OutboxCreateCompanionBuilder =
    OutboxCompanion Function({
      Value<int> n,
      required String filaId,
      required String tabla,
      required String operacion,
      required String datos,
      required String hechoEn,
      required String grupo,
      required String titulo,
      required String detalle,
      Value<String?> loteId,
      Value<String?> motivo,
    });
typedef $OutboxUpdateCompanionBuilder =
    OutboxCompanion Function({
      Value<int> n,
      Value<String> filaId,
      Value<String> tabla,
      Value<String> operacion,
      Value<String> datos,
      Value<String> hechoEn,
      Value<String> grupo,
      Value<String> titulo,
      Value<String> detalle,
      Value<String?> loteId,
      Value<String?> motivo,
    });

class $OutboxFilterComposer extends Composer<_$BaseLocal, Outbox> {
  $OutboxFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get n => $composableBuilder(
    column: $table.n,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filaId => $composableBuilder(
    column: $table.filaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tabla => $composableBuilder(
    column: $table.tabla,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operacion => $composableBuilder(
    column: $table.operacion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get datos => $composableBuilder(
    column: $table.datos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hechoEn => $composableBuilder(
    column: $table.hechoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get grupo => $composableBuilder(
    column: $table.grupo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detalle => $composableBuilder(
    column: $table.detalle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loteId => $composableBuilder(
    column: $table.loteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnFilters(column),
  );
}

class $OutboxOrderingComposer extends Composer<_$BaseLocal, Outbox> {
  $OutboxOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get n => $composableBuilder(
    column: $table.n,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filaId => $composableBuilder(
    column: $table.filaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tabla => $composableBuilder(
    column: $table.tabla,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operacion => $composableBuilder(
    column: $table.operacion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get datos => $composableBuilder(
    column: $table.datos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hechoEn => $composableBuilder(
    column: $table.hechoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get grupo => $composableBuilder(
    column: $table.grupo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detalle => $composableBuilder(
    column: $table.detalle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loteId => $composableBuilder(
    column: $table.loteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $OutboxAnnotationComposer extends Composer<_$BaseLocal, Outbox> {
  $OutboxAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get n =>
      $composableBuilder(column: $table.n, builder: (column) => column);

  GeneratedColumn<String> get filaId =>
      $composableBuilder(column: $table.filaId, builder: (column) => column);

  GeneratedColumn<String> get tabla =>
      $composableBuilder(column: $table.tabla, builder: (column) => column);

  GeneratedColumn<String> get operacion =>
      $composableBuilder(column: $table.operacion, builder: (column) => column);

  GeneratedColumn<String> get datos =>
      $composableBuilder(column: $table.datos, builder: (column) => column);

  GeneratedColumn<String> get hechoEn =>
      $composableBuilder(column: $table.hechoEn, builder: (column) => column);

  GeneratedColumn<String> get grupo =>
      $composableBuilder(column: $table.grupo, builder: (column) => column);

  GeneratedColumn<String> get titulo =>
      $composableBuilder(column: $table.titulo, builder: (column) => column);

  GeneratedColumn<String> get detalle =>
      $composableBuilder(column: $table.detalle, builder: (column) => column);

  GeneratedColumn<String> get loteId =>
      $composableBuilder(column: $table.loteId, builder: (column) => column);

  GeneratedColumn<String> get motivo =>
      $composableBuilder(column: $table.motivo, builder: (column) => column);
}

class $OutboxTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Outbox,
          OutboxData,
          $OutboxFilterComposer,
          $OutboxOrderingComposer,
          $OutboxAnnotationComposer,
          $OutboxCreateCompanionBuilder,
          $OutboxUpdateCompanionBuilder,
          (OutboxData, BaseReferences<_$BaseLocal, Outbox, OutboxData>),
          OutboxData,
          PrefetchHooks Function()
        > {
  $OutboxTableManager(_$BaseLocal db, Outbox table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $OutboxFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $OutboxOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $OutboxAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> n = const Value.absent(),
                Value<String> filaId = const Value.absent(),
                Value<String> tabla = const Value.absent(),
                Value<String> operacion = const Value.absent(),
                Value<String> datos = const Value.absent(),
                Value<String> hechoEn = const Value.absent(),
                Value<String> grupo = const Value.absent(),
                Value<String> titulo = const Value.absent(),
                Value<String> detalle = const Value.absent(),
                Value<String?> loteId = const Value.absent(),
                Value<String?> motivo = const Value.absent(),
              }) => OutboxCompanion(
                n: n,
                filaId: filaId,
                tabla: tabla,
                operacion: operacion,
                datos: datos,
                hechoEn: hechoEn,
                grupo: grupo,
                titulo: titulo,
                detalle: detalle,
                loteId: loteId,
                motivo: motivo,
              ),
          createCompanionCallback:
              ({
                Value<int> n = const Value.absent(),
                required String filaId,
                required String tabla,
                required String operacion,
                required String datos,
                required String hechoEn,
                required String grupo,
                required String titulo,
                required String detalle,
                Value<String?> loteId = const Value.absent(),
                Value<String?> motivo = const Value.absent(),
              }) => OutboxCompanion.insert(
                n: n,
                filaId: filaId,
                tabla: tabla,
                operacion: operacion,
                datos: datos,
                hechoEn: hechoEn,
                grupo: grupo,
                titulo: titulo,
                detalle: detalle,
                loteId: loteId,
                motivo: motivo,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Outbox, OutboxData>(table),
                  BaseReferences<_$BaseLocal, Outbox, OutboxData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $OutboxProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Outbox,
      OutboxData,
      $OutboxFilterComposer,
      $OutboxOrderingComposer,
      $OutboxAnnotationComposer,
      $OutboxCreateCompanionBuilder,
      $OutboxUpdateCompanionBuilder,
      (OutboxData, BaseReferences<_$BaseLocal, Outbox, OutboxData>),
      OutboxData,
      PrefetchHooks Function()
    >;
typedef $FotosPendientesCreateCompanionBuilder =
    FotosPendientesCompanion Function({
      required String id,
      required Uint8List jpeg,
      Value<String?> error,
      Value<int> rowid,
    });
typedef $FotosPendientesUpdateCompanionBuilder =
    FotosPendientesCompanion Function({
      Value<String> id,
      Value<Uint8List> jpeg,
      Value<String?> error,
      Value<int> rowid,
    });

class $FotosPendientesFilterComposer
    extends Composer<_$BaseLocal, FotosPendientes> {
  $FotosPendientesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get jpeg => $composableBuilder(
    column: $table.jpeg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );
}

class $FotosPendientesOrderingComposer
    extends Composer<_$BaseLocal, FotosPendientes> {
  $FotosPendientesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get jpeg => $composableBuilder(
    column: $table.jpeg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );
}

class $FotosPendientesAnnotationComposer
    extends Composer<_$BaseLocal, FotosPendientes> {
  $FotosPendientesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<Uint8List> get jpeg =>
      $composableBuilder(column: $table.jpeg, builder: (column) => column);

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);
}

class $FotosPendientesTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          FotosPendientes,
          FotosPendiente,
          $FotosPendientesFilterComposer,
          $FotosPendientesOrderingComposer,
          $FotosPendientesAnnotationComposer,
          $FotosPendientesCreateCompanionBuilder,
          $FotosPendientesUpdateCompanionBuilder,
          (
            FotosPendiente,
            BaseReferences<_$BaseLocal, FotosPendientes, FotosPendiente>,
          ),
          FotosPendiente,
          PrefetchHooks Function()
        > {
  $FotosPendientesTableManager(_$BaseLocal db, FotosPendientes table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $FotosPendientesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $FotosPendientesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $FotosPendientesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<Uint8List> jpeg = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FotosPendientesCompanion(
                id: id,
                jpeg: jpeg,
                error: error,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required Uint8List jpeg,
                Value<String?> error = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FotosPendientesCompanion.insert(
                id: id,
                jpeg: jpeg,
                error: error,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<FotosPendientes, FotosPendiente>(table),
                  BaseReferences<_$BaseLocal, FotosPendientes, FotosPendiente>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $FotosPendientesProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      FotosPendientes,
      FotosPendiente,
      $FotosPendientesFilterComposer,
      $FotosPendientesOrderingComposer,
      $FotosPendientesAnnotationComposer,
      $FotosPendientesCreateCompanionBuilder,
      $FotosPendientesUpdateCompanionBuilder,
      (
        FotosPendiente,
        BaseReferences<_$BaseLocal, FotosPendientes, FotosPendiente>,
      ),
      FotosPendiente,
      PrefetchHooks Function()
    >;
typedef $AvisadosCreateCompanionBuilder =
    AvisadosCompanion Function({
      required String id,
      required String estado,
      Value<int> rowid,
    });
typedef $AvisadosUpdateCompanionBuilder =
    AvisadosCompanion Function({
      Value<String> id,
      Value<String> estado,
      Value<int> rowid,
    });

class $AvisadosFilterComposer extends Composer<_$BaseLocal, Avisados> {
  $AvisadosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnFilters(column),
  );
}

class $AvisadosOrderingComposer extends Composer<_$BaseLocal, Avisados> {
  $AvisadosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );
}

class $AvisadosAnnotationComposer extends Composer<_$BaseLocal, Avisados> {
  $AvisadosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);
}

class $AvisadosTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          Avisados,
          Avisado,
          $AvisadosFilterComposer,
          $AvisadosOrderingComposer,
          $AvisadosAnnotationComposer,
          $AvisadosCreateCompanionBuilder,
          $AvisadosUpdateCompanionBuilder,
          (Avisado, BaseReferences<_$BaseLocal, Avisados, Avisado>),
          Avisado,
          PrefetchHooks Function()
        > {
  $AvisadosTableManager(_$BaseLocal db, Avisados table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AvisadosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AvisadosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AvisadosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AvisadosCompanion(id: id, estado: estado, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required String estado,
                Value<int> rowid = const Value.absent(),
              }) => AvisadosCompanion.insert(
                id: id,
                estado: estado,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Avisados, Avisado>(table),
                  BaseReferences<_$BaseLocal, Avisados, Avisado>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $AvisadosProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      Avisados,
      Avisado,
      $AvisadosFilterComposer,
      $AvisadosOrderingComposer,
      $AvisadosAnnotationComposer,
      $AvisadosCreateCompanionBuilder,
      $AvisadosUpdateCompanionBuilder,
      (Avisado, BaseReferences<_$BaseLocal, Avisados, Avisado>),
      Avisado,
      PrefetchHooks Function()
    >;
typedef $CambiosVistosCreateCompanionBuilder =
    CambiosVistosCompanion Function({required String id, Value<int> rowid});
typedef $CambiosVistosUpdateCompanionBuilder =
    CambiosVistosCompanion Function({Value<String> id, Value<int> rowid});

class $CambiosVistosFilterComposer
    extends Composer<_$BaseLocal, CambiosVistos> {
  $CambiosVistosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );
}

class $CambiosVistosOrderingComposer
    extends Composer<_$BaseLocal, CambiosVistos> {
  $CambiosVistosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CambiosVistosAnnotationComposer
    extends Composer<_$BaseLocal, CambiosVistos> {
  $CambiosVistosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);
}

class $CambiosVistosTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          CambiosVistos,
          CambiosVisto,
          $CambiosVistosFilterComposer,
          $CambiosVistosOrderingComposer,
          $CambiosVistosAnnotationComposer,
          $CambiosVistosCreateCompanionBuilder,
          $CambiosVistosUpdateCompanionBuilder,
          (
            CambiosVisto,
            BaseReferences<_$BaseLocal, CambiosVistos, CambiosVisto>,
          ),
          CambiosVisto,
          PrefetchHooks Function()
        > {
  $CambiosVistosTableManager(_$BaseLocal db, CambiosVistos table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CambiosVistosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CambiosVistosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CambiosVistosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CambiosVistosCompanion(id: id, rowid: rowid),
          createCompanionCallback:
              ({required String id, Value<int> rowid = const Value.absent()}) =>
                  CambiosVistosCompanion.insert(id: id, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CambiosVistos, CambiosVisto>(table),
                  BaseReferences<_$BaseLocal, CambiosVistos, CambiosVisto>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $CambiosVistosProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      CambiosVistos,
      CambiosVisto,
      $CambiosVistosFilterComposer,
      $CambiosVistosOrderingComposer,
      $CambiosVistosAnnotationComposer,
      $CambiosVistosCreateCompanionBuilder,
      $CambiosVistosUpdateCompanionBuilder,
      (CambiosVisto, BaseReferences<_$BaseLocal, CambiosVistos, CambiosVisto>),
      CambiosVisto,
      PrefetchHooks Function()
    >;
typedef $EstadoSyncCreateCompanionBuilder =
    EstadoSyncCompanion Function({
      Value<int> id,
      Value<int> cursor,
      Value<String?> dispositivoId,
      Value<String?> ultima,
    });
typedef $EstadoSyncUpdateCompanionBuilder =
    EstadoSyncCompanion Function({
      Value<int> id,
      Value<int> cursor,
      Value<String?> dispositivoId,
      Value<String?> ultima,
    });

class $EstadoSyncFilterComposer extends Composer<_$BaseLocal, EstadoSync> {
  $EstadoSyncFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dispositivoId => $composableBuilder(
    column: $table.dispositivoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ultima => $composableBuilder(
    column: $table.ultima,
    builder: (column) => ColumnFilters(column),
  );
}

class $EstadoSyncOrderingComposer extends Composer<_$BaseLocal, EstadoSync> {
  $EstadoSyncOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dispositivoId => $composableBuilder(
    column: $table.dispositivoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ultima => $composableBuilder(
    column: $table.ultima,
    builder: (column) => ColumnOrderings(column),
  );
}

class $EstadoSyncAnnotationComposer extends Composer<_$BaseLocal, EstadoSync> {
  $EstadoSyncAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get cursor =>
      $composableBuilder(column: $table.cursor, builder: (column) => column);

  GeneratedColumn<String> get dispositivoId => $composableBuilder(
    column: $table.dispositivoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ultima =>
      $composableBuilder(column: $table.ultima, builder: (column) => column);
}

class $EstadoSyncTableManager
    extends
        RootTableManager<
          _$BaseLocal,
          EstadoSync,
          EstadoSyncData,
          $EstadoSyncFilterComposer,
          $EstadoSyncOrderingComposer,
          $EstadoSyncAnnotationComposer,
          $EstadoSyncCreateCompanionBuilder,
          $EstadoSyncUpdateCompanionBuilder,
          (
            EstadoSyncData,
            BaseReferences<_$BaseLocal, EstadoSync, EstadoSyncData>,
          ),
          EstadoSyncData,
          PrefetchHooks Function()
        > {
  $EstadoSyncTableManager(_$BaseLocal db, EstadoSync table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $EstadoSyncFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $EstadoSyncOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $EstadoSyncAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> cursor = const Value.absent(),
                Value<String?> dispositivoId = const Value.absent(),
                Value<String?> ultima = const Value.absent(),
              }) => EstadoSyncCompanion(
                id: id,
                cursor: cursor,
                dispositivoId: dispositivoId,
                ultima: ultima,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> cursor = const Value.absent(),
                Value<String?> dispositivoId = const Value.absent(),
                Value<String?> ultima = const Value.absent(),
              }) => EstadoSyncCompanion.insert(
                id: id,
                cursor: cursor,
                dispositivoId: dispositivoId,
                ultima: ultima,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<EstadoSync, EstadoSyncData>(table),
                  BaseReferences<_$BaseLocal, EstadoSync, EstadoSyncData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $EstadoSyncProcessedTableManager =
    ProcessedTableManager<
      _$BaseLocal,
      EstadoSync,
      EstadoSyncData,
      $EstadoSyncFilterComposer,
      $EstadoSyncOrderingComposer,
      $EstadoSyncAnnotationComposer,
      $EstadoSyncCreateCompanionBuilder,
      $EstadoSyncUpdateCompanionBuilder,
      (EstadoSyncData, BaseReferences<_$BaseLocal, EstadoSync, EstadoSyncData>),
      EstadoSyncData,
      PrefetchHooks Function()
    >;

class $BaseLocalManager {
  final _$BaseLocal _db;
  $BaseLocalManager(this._db);
  $EmpresasTableManager get empresas =>
      $EmpresasTableManager(_db, _db.empresas);
  $UsuariosTableManager get usuarios =>
      $UsuariosTableManager(_db, _db.usuarios);
  $VehiculosTableManager get vehiculos =>
      $VehiculosTableManager(_db, _db.vehiculos);
  $AcoplesTableManager get acoples => $AcoplesTableManager(_db, _db.acoples);
  $PosicionesTableManager get posiciones =>
      $PosicionesTableManager(_db, _db.posiciones);
  $LecturasKmTableManager get lecturasKm =>
      $LecturasKmTableManager(_db, _db.lecturasKm);
  $TiposPiezaTableManager get tiposPieza =>
      $TiposPiezaTableManager(_db, _db.tiposPieza);
  $PlantillasTareaTableManager get plantillasTarea =>
      $PlantillasTareaTableManager(_db, _db.plantillasTarea);
  $ProveedoresTableManager get proveedores =>
      $ProveedoresTableManager(_db, _db.proveedores);
  $PreciosRepuestoTableManager get preciosRepuesto =>
      $PreciosRepuestoTableManager(_db, _db.preciosRepuesto);
  $PiezasTableManager get piezas => $PiezasTableManager(_db, _db.piezas);
  $InstalacionesTableManager get instalaciones =>
      $InstalacionesTableManager(_db, _db.instalaciones);
  $TareasProgramadasTableManager get tareasProgramadas =>
      $TareasProgramadasTableManager(_db, _db.tareasProgramadas);
  $IntervencionesTableManager get intervenciones =>
      $IntervencionesTableManager(_db, _db.intervenciones);
  $NovedadesTableManager get novedades =>
      $NovedadesTableManager(_db, _db.novedades);
  $FotosTableManager get fotos => $FotosTableManager(_db, _db.fotos);
  $DocumentosTableManager get documentos =>
      $DocumentosTableManager(_db, _db.documentos);
  $SolicitudesTableManager get solicitudes =>
      $SolicitudesTableManager(_db, _db.solicitudes);
  $GastosTableManager get gastos => $GastosTableManager(_db, _db.gastos);
  $FacturasCompraTableManager get facturasCompra =>
      $FacturasCompraTableManager(_db, _db.facturasCompra);
  $InventariosTableManager get inventarios =>
      $InventariosTableManager(_db, _db.inventarios);
  $ConteoTableManager get conteo => $ConteoTableManager(_db, _db.conteo);
  $OutboxTableManager get outbox => $OutboxTableManager(_db, _db.outbox);
  $FotosPendientesTableManager get fotosPendientes =>
      $FotosPendientesTableManager(_db, _db.fotosPendientes);
  $AvisadosTableManager get avisados =>
      $AvisadosTableManager(_db, _db.avisados);
  $CambiosVistosTableManager get cambiosVistos =>
      $CambiosVistosTableManager(_db, _db.cambiosVistos);
  $EstadoSyncTableManager get estadoSync =>
      $EstadoSyncTableManager(_db, _db.estadoSync);
}

class FlotaResult {
  final String id;
  final String tipo;
  final String placa;
  final String? marca;
  final String? modelo;
  final int? anio;
  final String? vin;
  final String? configuracion;
  final String? conductorId;
  final String suspension;
  final String combustible;
  final String frenos;
  final String? motor;
  final String? paradoDesde;
  final String? paradoMotivo;
  final String? conductor;
  final int km;
  final int? horas;
  final String? remolque;
  FlotaResult({
    required this.id,
    required this.tipo,
    required this.placa,
    this.marca,
    this.modelo,
    this.anio,
    this.vin,
    this.configuracion,
    this.conductorId,
    required this.suspension,
    required this.combustible,
    required this.frenos,
    this.motor,
    this.paradoDesde,
    this.paradoMotivo,
    this.conductor,
    required this.km,
    this.horas,
    this.remolque,
  });
}

class TareasAbiertasResult {
  final String id;
  final String vehiculoId;
  final String? posicionId;
  final int? venceKm;
  final String? venceFecha;
  final int? venceHoras;
  final String? asignadaA;
  final String plantillaId;
  final String tarea;
  final int? intervaloKm;
  final int? kmTrasDisparo;
  final int? intervaloDias;
  final int? intervaloHoras;
  final int avisoPct;
  final String datosRequeridos;
  final String sistema;
  final String? posicion;
  final int? eje;
  final String? tecnico;
  TareasAbiertasResult({
    required this.id,
    required this.vehiculoId,
    this.posicionId,
    this.venceKm,
    this.venceFecha,
    this.venceHoras,
    this.asignadaA,
    required this.plantillaId,
    required this.tarea,
    this.intervaloKm,
    this.kmTrasDisparo,
    this.intervaloDias,
    this.intervaloHoras,
    required this.avisoPct,
    required this.datosRequeridos,
    required this.sistema,
    this.posicion,
    this.eje,
    this.tecnico,
  });
}

class UltimasInspeccionesResult {
  final String vehiculoId;
  final String? posicionId;
  final String? resultado;
  final String posicion;
  final int? eje;
  UltimasInspeccionesResult({
    required this.vehiculoId,
    this.posicionId,
    this.resultado,
    required this.posicion,
    this.eje,
  });
}

class EnganchesResult {
  final String id;
  final String tractoId;
  final String remolqueId;
  final String tracto;
  EnganchesResult({
    required this.id,
    required this.tractoId,
    required this.remolqueId,
    required this.tracto,
  });
}

class PorPlacaResult {
  final String id;
  final bool activo;
  PorPlacaResult({required this.id, required this.activo});
}

class ConductoresResult {
  final String id;
  final String nombre;
  ConductoresResult({required this.id, required this.nombre});
}

class NovedadesAbiertasResult {
  final String id;
  final String descripcion;
  final String reportadoPor;
  final String placa;
  NovedadesAbiertasResult({
    required this.id,
    required this.descripcion,
    required this.reportadoPor,
    required this.placa,
  });
}

class TecnicosResult {
  final String id;
  final String nombre;
  TecnicosResult({required this.id, required this.nombre});
}

class PiezaInstaladaResult {
  final String instalacion;
  final String piezaId;
  final String tipoPiezaId;
  final String tipo;
  final String? codigo;
  final String? marca;
  final String? referencia;
  final double? costoCop;
  final int? vidaUtilKm;
  final String desde;
  final int kmDesde;
  PiezaInstaladaResult({
    required this.instalacion,
    required this.piezaId,
    required this.tipoPiezaId,
    required this.tipo,
    this.codigo,
    this.marca,
    this.referencia,
    this.costoCop,
    this.vidaUtilKm,
    required this.desde,
    required this.kmDesde,
  });
}

class PiezasDeTipoResult {
  final String id;
  final String tipoPiezaId;
  final String? codigo;
  final String? marca;
  final String? referencia;
  final String estado;
  final String? placa;
  final String? posicion;
  final String? instalacion;
  final int? kmDesde;
  final String? vehiculoId;
  final int? kmActual;
  PiezasDeTipoResult({
    required this.id,
    required this.tipoPiezaId,
    this.codigo,
    this.marca,
    this.referencia,
    required this.estado,
    this.placa,
    this.posicion,
    this.instalacion,
    this.kmDesde,
    this.vehiculoId,
    this.kmActual,
  });
}

class BuscarPiezasResult {
  final String id;
  final String? codigo;
  final String? marca;
  final String? referencia;
  final double? costoCop;
  final String tipo;
  final String? placa;
  final String? posicion;
  final String lugar;
  BuscarPiezasResult({
    required this.id,
    this.codigo,
    this.marca,
    this.referencia,
    this.costoCop,
    required this.tipo,
    this.placa,
    this.posicion,
    required this.lugar,
  });
}

class ResumenRepuestosResult {
  final String lugar;
  final int cuantos;
  final double costo;
  final int? sinPrecio;
  ResumenRepuestosResult({
    required this.lugar,
    required this.cuantos,
    required this.costo,
    this.sinPrecio,
  });
}

class RepuestosDeResult {
  final String id;
  final String? codigo;
  final String? marca;
  final String? referencia;
  final double? costoCop;
  final String tipo;
  final int? vidaUtilKm;
  final String posicion;
  final int kmDesde;
  RepuestosDeResult({
    required this.id,
    this.codigo,
    this.marca,
    this.referencia,
    this.costoCop,
    required this.tipo,
    this.vidaUtilKm,
    required this.posicion,
    required this.kmDesde,
  });
}

class DuracionPorMarcaResult {
  final String tipo;
  final int? vidaUtilKm;
  final String? marca;
  final int piezas;
  final double? km;
  final double? costoMilKm;
  DuracionPorMarcaResult({
    required this.tipo,
    this.vidaUtilKm,
    this.marca,
    required this.piezas,
    this.km,
    this.costoMilKm,
  });
}

class FichaDePiezaResult {
  final String id;
  final String tipoPiezaId;
  final String? codigo;
  final String? marca;
  final String? referencia;
  final String? proveedorId;
  final String? lote;
  final double? costoCop;
  final String? fechaCompra;
  final String? factura;
  final String estado;
  final String? facturaCompraId;
  final String tipo;
  final String? proveedor;
  final String? proveedorNit;
  final String? numeroFactura;
  FichaDePiezaResult({
    required this.id,
    required this.tipoPiezaId,
    this.codigo,
    this.marca,
    this.referencia,
    this.proveedorId,
    this.lote,
    this.costoCop,
    this.fechaCompra,
    this.factura,
    required this.estado,
    this.facturaCompraId,
    required this.tipo,
    this.proveedor,
    this.proveedorNit,
    this.numeroFactura,
  });
}

class InstalacionesDeResult {
  final String id;
  final String desde;
  final int kmDesde;
  final String? hasta;
  final int? kmHasta;
  final String? motivoRetiro;
  final bool porRevisar;
  final String placa;
  final String posicion;
  final int kmActual;
  InstalacionesDeResult({
    required this.id,
    required this.desde,
    required this.kmDesde,
    this.hasta,
    this.kmHasta,
    this.motivoRetiro,
    required this.porRevisar,
    required this.placa,
    required this.posicion,
    required this.kmActual,
  });
}

class LasFacturasResult {
  final String id;
  final String? proveedorId;
  final String numero;
  final String fecha;
  final String? tipoSoporte;
  final String? codigoUnico;
  final double? subtotalCop;
  final double? ivaCop;
  final double? totalCop;
  final String? formaPago;
  final double? retencionCop;
  final String? anuladoPor;
  final String? motivoAnulacion;
  final String? creadoPor;
  final String? proveedor;
  final String? nit;
  final int repuestos;
  final double valorRepuestos;
  final int gastos;
  final int valorGastos;
  LasFacturasResult({
    required this.id,
    this.proveedorId,
    required this.numero,
    required this.fecha,
    this.tipoSoporte,
    this.codigoUnico,
    this.subtotalCop,
    this.ivaCop,
    this.totalCop,
    this.formaPago,
    this.retencionCop,
    this.anuladoPor,
    this.motivoAnulacion,
    this.creadoPor,
    this.proveedor,
    this.nit,
    required this.repuestos,
    required this.valorRepuestos,
    required this.gastos,
    required this.valorGastos,
  });
}

class LoDeLaFacturaResult {
  final String que;
  final String id;
  final String nombre;
  final double? valor;
  LoDeLaFacturaResult({
    required this.que,
    required this.id,
    required this.nombre,
    this.valor,
  });
}

class ListaPreciosResult {
  final String id;
  final String tipoPiezaId;
  final String marca;
  final String referencia;
  final String? proveedorId;
  final double precioCop;
  final String fecha;
  final bool activo;
  final String tipo;
  final String? proveedor;
  ListaPreciosResult({
    required this.id,
    required this.tipoPiezaId,
    required this.marca,
    required this.referencia,
    this.proveedorId,
    required this.precioCop,
    required this.fecha,
    required this.activo,
    required this.tipo,
    this.proveedor,
  });
}

class ComprasConPrecioResult {
  final String tipoPiezaId;
  final String? marca;
  final String? referencia;
  final String? proveedorId;
  final String? proveedor;
  final double? costoCop;
  final String? fecha;
  ComprasConPrecioResult({
    required this.tipoPiezaId,
    this.marca,
    this.referencia,
    this.proveedorId,
    this.proveedor,
    this.costoCop,
    this.fecha,
  });
}

class GastosDesdeResult {
  final String id;
  final String vehiculoId;
  final String placa;
  final String clase;
  final String? marca;
  final String? proveedor;
  final double? costoCop;
  final String? fecha;
  GastosDesdeResult({
    required this.id,
    required this.vehiculoId,
    required this.placa,
    required this.clase,
    this.marca,
    this.proveedor,
    this.costoCop,
    this.fecha,
  });
}

class RecorridoDesdeResult {
  final String id;
  final int? km;
  RecorridoDesdeResult({required this.id, this.km});
}

class DerivadasDeResult {
  final String nombre;
  final int? kmTrasDisparo;
  DerivadasDeResult({required this.nombre, this.kmTrasDisparo});
}

class TrabajosDeResult {
  final String id;
  final String tipo;
  final int km;
  final String realizadoEn;
  final String? resultado;
  final String? observaciones;
  final String? tarea;
  final String? quien;
  final int fotos;
  TrabajosDeResult({
    required this.id,
    required this.tipo,
    required this.km,
    required this.realizadoEn,
    this.resultado,
    this.observaciones,
    this.tarea,
    this.quien,
    required this.fotos,
  });
}

class CambiosDeResult {
  final String id;
  final String tipo;
  final String? resultado;
  final String realizadoEn;
  final String? posicion;
  final String? dibujada;
  final String? tarea;
  final String? quien;
  final bool visto;
  CambiosDeResult({
    required this.id,
    required this.tipo,
    this.resultado,
    required this.realizadoEn,
    this.posicion,
    this.dibujada,
    this.tarea,
    this.quien,
    required this.visto,
  });
}

class NovedadesDeResult {
  final String id;
  final String descripcion;
  final String reportadoEn;
  final String? quien;
  final int fotos;
  NovedadesDeResult({
    required this.id,
    required this.descripcion,
    required this.reportadoEn,
    this.quien,
    required this.fotos,
  });
}

class FotosDeResult {
  final String id;
  final bool subida;
  final String tomadaEn;
  final Uint8List? jpeg;
  FotosDeResult({
    required this.id,
    required this.subida,
    required this.tomadaEn,
    this.jpeg,
  });
}

class PapelesResult {
  final String id;
  final String? vehiculoId;
  final String? usuarioId;
  final String tipo;
  final String? nombre;
  final String? numero;
  final String? entidad;
  final String vence;
  final String? placa;
  final String? persona;
  PapelesResult({
    required this.id,
    this.vehiculoId,
    this.usuarioId,
    required this.tipo,
    this.nombre,
    this.numero,
    this.entidad,
    required this.vence,
    this.placa,
    this.persona,
  });
}

class ComprasResult {
  final String id;
  final String descripcion;
  final int cantidad;
  final int? valorCop;
  final String estado;
  final String pedidoPor;
  final String? respuesta;
  final String creadoEn;
  final String? respondidaEn;
  final String? respondidaPor;
  final String? placa;
  final String? pidio;
  final String? respondio;
  ComprasResult({
    required this.id,
    required this.descripcion,
    required this.cantidad,
    this.valorCop,
    required this.estado,
    required this.pedidoPor,
    this.respuesta,
    required this.creadoEn,
    this.respondidaEn,
    this.respondidaPor,
    this.placa,
    this.pidio,
    this.respondio,
  });
}

class PagosResult {
  final String id;
  final String? vehiculoId;
  final String categoria;
  final String? descripcion;
  final int valorCop;
  final String fecha;
  final String? proveedor;
  final String? factura;
  final String? anuladoPor;
  final String? motivoAnulacion;
  final String? placa;
  final String? facturaCompraId;
  PagosResult({
    required this.id,
    this.vehiculoId,
    required this.categoria,
    this.descripcion,
    required this.valorCop,
    required this.fecha,
    this.proveedor,
    this.factura,
    this.anuladoPor,
    this.motivoAnulacion,
    this.placa,
    this.facturaCompraId,
  });
}

class RepuestosPuestosResult {
  final String id;
  final double? costoCop;
  final String? desde;
  final String vehiculoId;
  final String placa;
  RepuestosPuestosResult({
    required this.id,
    this.costoCop,
    this.desde,
    required this.vehiculoId,
    required this.placa,
  });
}

class InventarioResult {
  final String id;
  final String nombre;
  final int? minimoBodega;
  final int hay;
  final double costo;
  InventarioResult({
    required this.id,
    required this.nombre,
    this.minimoBodega,
    required this.hay,
    required this.costo,
  });
}

class EnBodegaResult {
  final String id;
  final String tipoPiezaId;
  final String clase;
  final String? codigo;
  final String? marca;
  final String? referencia;
  final double? costoCop;
  EnBodegaResult({
    required this.id,
    required this.tipoPiezaId,
    required this.clase,
    this.codigo,
    this.marca,
    this.referencia,
    this.costoCop,
  });
}

class LosInventariosResult {
  final String id;
  final String contadoEn;
  final String lineas;
  final String? nota;
  final String? creadoPor;
  final String? anuladoPor;
  final String? motivoAnulacion;
  final String? quien;
  LosInventariosResult({
    required this.id,
    required this.contadoEn,
    required this.lineas,
    this.nota,
    this.creadoPor,
    this.anuladoPor,
    this.motivoAnulacion,
    this.quien,
  });
}

class FotosPorSubirResult {
  final String id;
  final String? error;
  FotosPorSubirResult({required this.id, this.error});
}
