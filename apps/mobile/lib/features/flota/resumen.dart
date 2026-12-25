import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

/// Una tarea abierta o una inspección que dejó algo por atender.
class Pendiente {
  const Pendiente(
    this.titulo,
    this.detalle,
    this.estado, {
    this.posicion,
    this.posicionId,
    this.eje,
    this.tareaId,
    this.sistema,
    this.asignadaA,
    this.tecnico,
  });
  final String titulo;
  final String detalle;
  final Estado estado;
  final String? posicion;
  final String? posicionId;
  final int? eje;

  /// null si viene de una inspección.
  final String? tareaId;
  final String? sistema;
  final String? asignadaA;

  /// Nombre de quien la tiene asignada.
  final String? tecnico;
}

class VehiculoConEstado {
  const VehiculoConEstado(this.datos, this.pendientes);
  final FlotaResult datos;

  /// Lo más urgente primero.
  final List<Pendiente> pendientes;

  Estado get estado => peor(pendientes.map((p) => p.estado));

  /// El peor estado de cada eje; los ejes que no están aquí van al día.
  Map<int, Estado> get ejes {
    final r = <int, Estado>{};
    for (final p in pendientes) {
      if (p.eje case final e?) r[e] = peor([r[e] ?? Estado.verde, p.estado]);
    }
    return r;
  }
}

List<VehiculoConEstado> resumirFlota(
  List<FlotaResult> vehiculos,
  List<TareasAbiertasResult> tareas,
  List<UltimasInspeccionesResult> inspecciones,
  DateTime hoy,
) {
  final r = [
    for (final v in vehiculos)
      VehiculoConEstado(
        v,
        [
          for (final t in tareas)
            if (t.vehiculoId == v.id) _tarea(t, v, hoy),
          for (final i in inspecciones)
            if (i.vehiculoId == v.id)
              Pendiente(
                i.posicion,
                i.resultado == 'rechazado' ? tr('La última inspección no pasó') : tr('La última inspección dejó una observación'),
                i.resultado == 'rechazado' ? Estado.rojo : Estado.amarillo,
                posicionId: i.posicionId,
                eje: i.eje,
              ),
        ]..sort((a, b) => b.estado.index - a.estado.index),
      ),
  ];
  return r..sort((a, b) {
    final porEstado = b.estado.index - a.estado.index;
    return porEstado != 0 ? porEstado : a.datos.placa.compareTo(b.datos.placa);
  });
}

Pendiente _tarea(TareasAbiertasResult t, FlotaResult vehiculo, DateTime hoy) {
  final v = Vencimiento(
    venceKm: t.venceKm,
    venceFecha: t.venceFecha == null ? null : DateTime.parse(t.venceFecha!),
    venceHoras: t.venceHoras,
    intervaloKm: t.intervaloKm,
    kmTrasDisparo: t.kmTrasDisparo,
    intervaloDias: t.intervaloDias,
    intervaloHoras: t.intervaloHoras,
    avisoPct: t.avisoPct,
  );
  return Pendiente(
    t.tarea,
    v.descripcion(vehiculo.km, hoy, horas: vehiculo.horas),
    v.estado(vehiculo.km, hoy, horas: vehiculo.horas),
    posicion: t.posicion,
    posicionId: t.posicionId,
    eje: t.eje,
    tareaId: t.id,
    sistema: t.sistema,
    asignadaA: t.asignadaA,
    tecnico: t.tecnico,
  );
}
