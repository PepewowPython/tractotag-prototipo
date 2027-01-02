import '../idioma.dart';

/// Mecánico externo por trabajo (CAM-30). Todo va en línea: nada de esto se guarda en el celular.

/// invitado: nadie ha usado el código. codigo_vencido: pasaron las 24 horas sin usarlo. activo, vencido (pasó la fecha sin
/// cerrarlo), terminado (lo cerró quien lo llamó) o quitado (la invitación se quitó antes de usarla).
String nombreEstadoTrabajo(String estado) => switch (estado) {
  'invitado' => tr('Esperando que use el código'),
  'codigo_vencido' => tr('El código venció sin usarse'),
  'activo' => tr('Trabajando'),
  'vencido' => tr('Se venció el plazo'),
  'terminado' => tr('Terminado'),
  'quitado' => tr('Invitación quitada'),
  _ => estado,
};

String nombreEstadoCotizacion(String estado) => switch (estado) {
  'enviada' => tr('Por decidir'),
  'aprobada' => tr('Aprobada'),
  'rechazada' => tr('Rechazada'),
  'reemplazada' => tr('Reemplazada por otra'),
  _ => estado,
};

class CotizacionExterna {
  const CotizacionExterna({
    required this.id,
    required this.manoObra,
    required this.repuestos,
    required this.estado,
    required this.enviadaEn,
    this.detalle,
    this.dias,
    this.motivo,
    this.decididaPor,
    this.novedades = const [],
    this.fotos = const [],
  });

  factory CotizacionExterna.deJson(Map<String, dynamic> j) => CotizacionExterna(
    id: j['id'] as String,
    manoObra: (j['mano_obra_cop'] as num).toDouble(),
    repuestos: (j['repuestos_cop'] as num).toDouble(),
    estado: j['estado'] as String,
    enviadaEn: DateTime.parse(j['enviada_en'] as String).toLocal(),
    detalle: j['detalle'] as String?,
    dias: j['dias_estimados'] as int?,
    motivo: j['motivo'] as String?,
    decididaPor: j['decidida_por'] as String?,
    novedades: [for (final n in j['novedades'] as List? ?? const []) n as String],
    fotos: [for (final f in j['fotos'] as List? ?? const []) f as String],
  );

  final String id;
  final double manoObra;
  final double repuestos;
  double get total => manoObra + repuestos;
  final String estado;
  final DateTime enviadaEn;
  final String? detalle;
  final int? dias;
  final String? motivo;
  final String? decididaPor;
  final List<String> novedades;
  final List<String> fotos;

  bool get porDecidir => estado == 'enviada';

  /// Para la demostración, que decide en la memoria.
  CotizacionExterna decidir(String nuevo, String? motivo, String? quien) => CotizacionExterna(
    id: id,
    manoObra: manoObra,
    repuestos: repuestos,
    estado: nuevo,
    enviadaEn: enviadaEn,
    detalle: detalle,
    dias: dias,
    motivo: motivo,
    decididaPor: quien,
    novedades: novedades,
    fotos: fotos,
  );
}

class NovedadDelVehiculo {
  const NovedadDelVehiculo(this.descripcion, this.reportadaEn, {this.mia = false});
  final String descripcion;
  final DateTime reportadaEn;
  final bool mia;
}

class TrabajoExterno {
  const TrabajoExterno({
    required this.id,
    required this.vehiculoId,
    required this.placa,
    required this.tipo,
    required this.descripcion,
    required this.nombre,
    required this.estado,
    required this.dias,
    required this.creadoEn,
    this.marca,
    this.modelo,
    this.celular,
    this.llamadoPor,
    this.codigo,
    this.codigoVenceEn,
    this.venceEn,
    this.avisoTerminado,
    this.porDecidir = 0,
    this.cotizaciones = const [],
    this.novedades = const [],
  });

  factory TrabajoExterno.deJson(Map<String, dynamic> j) {
    DateTime? fecha(String k) => j[k] == null ? null : DateTime.parse(j[k] as String).toLocal();
    return TrabajoExterno(
      id: j['id'] as String,
      vehiculoId: j['vehiculo_id'] as String,
      placa: j['placa'] as String,
      tipo: j['tipo'] as String,
      marca: j['marca'] as String?,
      modelo: j['modelo'] as String?,
      descripcion: j['descripcion'] as String,
      nombre: j['nombre'] as String,
      celular: j['celular'] as String?,
      estado: j['estado'] as String,
      dias: j['dias'] as int,
      creadoEn: fecha('creado_en')!,
      llamadoPor: j['llamado_por'] as String?,
      codigo: j['codigo'] as String?,
      codigoVenceEn: fecha('codigo_vence_en'),
      venceEn: fecha('vence_en'),
      avisoTerminado: fecha('aviso_terminado'),
      porDecidir: j['por_decidir'] as int? ?? 0,
      cotizaciones: [for (final c in j['cotizaciones'] as List? ?? const []) CotizacionExterna.deJson(c as Map<String, dynamic>)],
      novedades: [
        for (final n in j['novedades'] as List? ?? const [])
          NovedadDelVehiculo(
            (n as Map<String, dynamic>)['descripcion'] as String,
            DateTime.parse(n['reportado_en'] as String).toLocal(),
            mia: n['mia'] as bool? ?? false,
          ),
      ],
    );
  }

  final String id;
  final String vehiculoId;
  final String placa;
  final String tipo;
  final String? marca;
  final String? modelo;
  final String descripcion;
  final String nombre;
  final String? celular;
  final String estado;
  final int dias;
  final DateTime creadoEn;
  final String? llamadoPor;

  /// Solo al crearlo o al pedir otro: el servidor no lo guarda.
  final String? codigo;
  final DateTime? codigoVenceEn;
  final DateTime? venceEn;
  final DateTime? avisoTerminado;
  final int porDecidir;
  final List<CotizacionExterna> cotizaciones;
  final List<NovedadDelVehiculo> novedades;

  bool get abierto => const {'invitado', 'codigo_vencido', 'activo', 'vencido'}.contains(estado);
  bool get esperaCodigo => estado == 'invitado' || estado == 'codigo_vencido';

  /// Para la demostración, que guarda los trabajos en la memoria.
  TrabajoExterno copiar({
    String? estado,
    String? codigo,
    DateTime? codigoVenceEn,
    DateTime? venceEn,
    DateTime? avisoTerminado,
    List<CotizacionExterna>? cotizaciones,
  }) {
    final cots = cotizaciones ?? this.cotizaciones;
    return TrabajoExterno(
      id: id,
      vehiculoId: vehiculoId,
      placa: placa,
      tipo: tipo,
      marca: marca,
      modelo: modelo,
      descripcion: descripcion,
      nombre: nombre,
      celular: celular,
      estado: estado ?? this.estado,
      dias: dias,
      creadoEn: creadoEn,
      llamadoPor: llamadoPor,
      codigo: codigo,
      codigoVenceEn: codigoVenceEn ?? this.codigoVenceEn,
      venceEn: venceEn ?? this.venceEn,
      avisoTerminado: avisoTerminado ?? this.avisoTerminado,
      porDecidir: cots.where((c) => c.porDecidir).length,
      cotizaciones: cots,
      novedades: novedades,
    );
  }
}

/// ABCD2345 → ABCD-2345, más fácil de dictar y de leer.
String codigoLegible(String codigo) => codigo.length == 8 ? '${codigo.substring(0, 4)}-${codigo.substring(4)}' : codigo;

/// El mensaje que el jefe manda por WhatsApp. Sin datos de la empresa: solo el código y qué hacer con él.
String mensajeInvitacion(TrabajoExterno t, String codigo) => tr(
  'Hola, {0}. Para el trabajo en el vehículo {1}, instale Tractotag, toque "Tengo un código de trabajo" y escriba este código: {2}. Sirve una sola vez, durante 24 horas.',
  [t.nombre, t.placa, codigoLegible(codigo)],
);
