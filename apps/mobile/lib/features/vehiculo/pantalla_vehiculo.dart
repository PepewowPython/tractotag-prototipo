import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/domain/administracion.dart';
import '../administracion/papeles.dart';
import '../../core/distancia.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/plantilla.dart';
import '../../core/domain/vehiculo.dart';
import '../../core/domain/tablero.dart';
import '../../core/domain/vencimientos.dart';
import '../auth/sesion.dart';
import '../cuenta/pantalla_por_enviar.dart' show confirmar;
import '../cuenta/pantalla_plan.dart';
import '../flota/resumen.dart';
import '../piezas/costos.dart';
import '../registros/formulario.dart' show Opciones;
import '../registros/pantalla_cambio.dart';
import '../tareas/acciones_tarea.dart';
import 'avisos_cambios.dart';
import 'diagrama.dart';
import 'remolque.dart';
import '../../core/idioma.dart';

/// El diagrama llena la pantalla y un panel encima muestra lo que se tocó: el vehículo, un eje o una pieza.
class PantallaVehiculo extends ConsumerStatefulWidget {
  const PantallaVehiculo(this.id, {super.key});
  final String id;

  @override
  ConsumerState<PantallaVehiculo> createState() => _PantallaVehiculoState();
}

class _PantallaVehiculoState extends ConsumerState<PantallaVehiculo> {
  /// El tracto o su remolque: los dos se ven en esta pantalla.
  late String _id = widget.id;
  int? _zona;
  String? _posicionId;

  /// La pieza del aviso de cambio que se está viendo (CAM-31).
  String? _avisada;

  /// Un vehículo tiene decenas de tareas al día: se muestran solo si se piden, para no tapar lo urgente.
  bool _verProgramadas = false;

  void _atras() => setState(() => _posicionId != null ? _posicionId = null : _zona = null);

  void _abrirPosicion(Posicione p) => setState(() {
    _zona = p.eje ?? zonaChasis;
    _posicionId = p.id;
  });

  @override
  Widget build(BuildContext context) {
    final flota = ref.watch(flotaProvider).value;
    final v = flota?.where((x) => x.datos.id == _id).firstOrNull;
    if (v == null) {
      return Scaffold(
        appBar: AppBar(),
        body: flota == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(padding: EdgeInsets.all(Medidas.margen), child: Aviso(tr('Este vehículo ya no está a su cargo.'))),
      );
    }
    final principal = flota!.where((x) => x.datos.id == widget.id).firstOrNull ?? v;
    final remolque = principal.datos.remolque == null
        ? null
        : flota.where((x) => x.datos.placa == principal.datos.remolque && x.datos.tipo == 'remolque').firstOrNull;
    final posiciones = ref.watch(posicionesProvider(_id)).value ?? const <Posicione>[];
    final porId = {for (final p in posiciones) p.id: p};
    final estados = <String, Estado>{};
    for (final p in v.pendientes) {
      if (porId[p.posicionId]?.codigo case final c?) estados[c] = peor([estados[c] ?? Estado.verde, p.estado]);
    }
    final dibujo = ref.watch(plantillaProvider(v.datos.configuracion));
    final plantilla = dibujo.value?.para({'suspension': v.datos.suspension, 'combustible': v.datos.combustible, 'frenos': v.datos.frenos});
    final unidad = v.datos.tipo == 'remolque' ? 'R' : 'T';
    final posicion = porId[_posicionId];
    // Las grapas y los bujes no se dibujan: se resalta la ballesta que los contiene.
    final dibujada = posicion?.padreId == null ? posicion : porId[posicion!.padreId];

    return PopScope(
      canPop: _zona == null && _posicionId == null,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _atras();
      },
      child: Scaffold(
        backgroundColor: Colores.fondo,
        body: LayoutBuilder(
          builder: (context, c) {
            final arriba = MediaQuery.paddingOf(context).top + 72;
            const panel = .48;
            final avisoAbajo =
                _avisada != null && unidad == 'T' && (posiciones.where((p) => p.codigo == _avisada).firstOrNull?.eje ?? zonaChasis) <= 1;
            return Stack(
              children: [
                if (plantilla != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: arriba,
                    height: c.maxHeight * (1 - panel) - arriba - 8,
                    child: Diagrama(
                      plantilla: plantilla,
                      tipo: v.datos.tipo,
                      estados: estados,
                      zona: _zona,
                      pieza: dibujada?.codigo,
                      avisada: _avisada,
                      alTocar: (z) => setState(() {
                        _zona = z;
                        _posicionId = null;
                      }),
                    ),
                  )
                else if (!dibujo.isLoading)
                  Positioned(
                    left: Medidas.margen,
                    right: Medidas.margen,
                    top: arriba,
                    child: Text(tr('Todavía no hay dibujo para esta configuración. Abajo están sus pendientes.')),
                  ),
                Positioned(
                  left: 12,
                  right: 12,
                  top: MediaQuery.paddingOf(context).top + 12,
                  child: Row(
                    children: [
                      _Flotante(
                        child: IconButton(
                          tooltip: tr('Volver'),
                          constraints: const BoxConstraints.tightFor(width: Medidas.tactil, height: Medidas.tactil),
                          onPressed: () => context.pop(),
                          icon: const Icon(Icons.arrow_back),
                        ),
                      ),
                      const Spacer(),
                      if (remolque != null)
                        _Selector(
                          opciones: {principal.datos.id: tr('Tracto'), remolque.datos.id: tr('Remolque')},
                          elegida: _id,
                          alElegir: (id) => setState(() {
                            _id = id;
                            _zona = _posicionId = _avisada = null;
                          }),
                        ),
                    ],
                  ),
                ),
                DraggableScrollableSheet(
                  initialChildSize: panel,
                  minChildSize: .24,
                  maxChildSize: .9,
                  snap: true,
                  snapSizes: const [panel],
                  builder: (context, control) => DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colores.superficie,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      boxShadow: Medidas.sombraFlotante,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListView(
                        key: ValueKey((_id, _zona, _posicionId)),
                        controller: control,
                        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
                        children: [
                          const _Agarre(),
                          if (posicion != null)
                            ..._panelPosicion(v, posicion, posiciones)
                          else if (_zona != null)
                            ..._panelZona(v, posiciones, plantilla, unidad, estados)
                          else
                            ..._panelVehiculo(v),
                        ],
                      ),
                    ),
                  ),
                ),
                // Encima de todo, también del panel. Si lo que cambió está adelante (eje 1, motor), el aviso va abajo del dibujo para
                // no taparlo.
                Positioned(
                  left: Medidas.margen,
                  right: Medidas.margen,
                  top: avisoAbajo ? null : arriba,
                  bottom: avisoAbajo ? c.maxHeight * panel + 8 : null,
                  child: AvisosDeCambios(key: ValueKey(_id), vehiculoId: _id, alMarcar: (codigo) => setState(() => _avisada = codigo)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _panelVehiculo(VehiculoConEstado v) {
    final textos = Theme.of(context).textTheme;
    final d = v.datos;
    final urgentes = v.pendientes.where((p) => p.estado != Estado.verde).toList();
    final programadas = v.pendientes.where((p) => p.estado == Estado.verde).toList();
    final novedades = ref.watch(novedadesProvider(d.id)).value ?? const [];
    final sesion = ref.watch(sesionProvider);
    final taller = sesion != null && sesion.reportaNovedades && !sesion.esConductor;
    final reportar = OutlinedButton(onPressed: () => context.push('/novedad/${d.id}'), child: Text(tr('Reportar novedad')));
    final ficha = [
      [?d.marca, ?d.modelo].join(' '),
      nombreEjes(d.configuracion, d.tipo),
    ].where((x) => x.isNotEmpty).join(', ');
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                children: [
                  Text(placa(d.placa), style: textos.headlineLarge),
                  Text(conUnidad(d.km), style: textos.titleLarge),
                ],
              ),
            ),
            Text(
              [
                if (ficha.isNotEmpty) ficha,
                if (d.horas != null) tr('{0} horas de motor', [miles(d.horas!)]),
                if (d.remolque != null) tr('con remolque {0}', [placa(d.remolque!)]),
              ].join(', '),
              style: textos.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => registrarKm(context, d), child: Text(tr('Actualizar kilometraje'))),
            // Para el conductor, reportar es lo principal; el taller trabaja sobre los pendientes.
            if (sesion?.esConductor ?? false) ...[const SizedBox(height: 8), reportar],
            const SizedBox(height: 20),
            Text(tr('Pendientes'), style: textos.titleLarge),
          ],
        ),
      ),
      if (urgentes.isEmpty)
        Padding(
          padding: EdgeInsets.fromLTRB(Medidas.margen, 12, Medidas.margen, 0),
          child: Text(tr('No hay nada vencido ni próximo. Toque un eje para ver sus piezas.')),
        ),
      for (final p in urgentes) _pendiente(v.datos, p, linea: p != urgentes.last),
      if (programadas.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _verProgramadas = !_verProgramadas),
              icon: Icon(_verProgramadas ? Icons.expand_less : Icons.expand_more),
              label: Text(
                _verProgramadas
                    ? tr('Ocultar las que están al día')
                    : programadas.length == 1
                    ? tr('Ver 1 tarea al día')
                    : tr('Ver {0} tareas al día', [programadas.length]),
              ),
            ),
          ),
        ),
      if (_verProgramadas)
        for (final p in programadas) _pendiente(v.datos, p, linea: p != programadas.last),
      if (sesion?.gestionaTareas ?? false)
        Padding(
          padding: const EdgeInsets.fromLTRB(Medidas.margen, 12, Medidas.margen, 0),
          child: OutlinedButton(onPressed: () => context.push('/tarea-nueva?vehiculo=${d.id}'), child: Text(tr('Crear tarea'))),
        ),
      if (novedades.isNotEmpty || taller)
        Padding(
          padding: const EdgeInsets.fromLTRB(Medidas.margen, 20, Medidas.margen, 0),
          child: Text(tr('Novedades'), style: textos.titleLarge),
        ),
      for (final n in novedades)
        _hecho(
          n.id,
          mostrarNovedad(n.descripcion, ref.watch(tableroProvider).value),
          [_fecha(n.reportadoEn), ?quienFue(n.quien)].join(', '),
          n.fotos,
          linea: n != novedades.last,
          alAtender: sesion?.registraTrabajos ?? false ? () => _atender(n, d) : null,
        ),
      if (taller) Padding(padding: const EdgeInsets.fromLTRB(Medidas.margen, 12, Medidas.margen, 0), child: reportar),
      if (sesion != null) ..._datosVehiculo(v.datos, sesion),
    ];
  }

  /// Quién lo maneja, qué remolque lleva y, para quien puede, cómo cambiarlo.
  List<Widget> _datosVehiculo(FlotaResult d, Sesion sesion) {
    final textos = Theme.of(context).textTheme;
    final esRemolque = d.tipo == 'remolque';
    final loLleva = esRemolque ? ref.watch(enganchesProvider).value?.where((e) => e.remolqueId == d.id).firstOrNull?.tracto : null;
    Widget dato(String nombre, String valor, {VoidCallback? alTocar, bool linea = true}) => Fila(
      linea: linea,
      alTocar: alTocar,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, style: textos.titleSmall),
                Text(valor, style: textos.bodyMedium),
              ],
            ),
          ),
          if (alTocar != null) const Icon(Icons.chevron_right),
        ],
      ),
    );
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(Medidas.margen, 28, Medidas.margen, 0),
        child: Text(tr('Datos'), style: textos.titleLarge),
      ),
      if (esRemolque)
        dato(tr('Lo lleva'), loLleva == null ? tr('Ningún tracto') : placa(loLleva))
      else ...[
        if (d.tipo == 'tractocamion')
          dato(
            tr('Remolque'),
            d.remolque == null ? tr('Sin remolque') : placa(d.remolque!),
            alTocar: sesion.enganchaRemolques ? () => cambiarRemolque(context, d) : null,
          ),
        if (!sesion.individual) dato(tr('Conductor'), d.conductor ?? tr('Sin conductor')),
      ],
      dato(
        d.paradoDesde == null ? tr('En servicio') : tr('Fuera de servicio'),
        d.paradoDesde == null ? tr('Trabajando') : textoParado(d, DateTime.now()),
        alTocar: sesion.editaFlota ? () => cambiarServicio(context, ref, d) : null,
      ),
      dato(tr('Papeles'), _papeles(d.id), alTocar: () => context.push('/papeles?vehiculo=${d.id}')),
      dato(
        tr('Datos del vehículo'),
        [
          ?d.marca,
          ?d.modelo,
          if (d.motor != null) tr('motor {0}', [d.motor]),
          if (d.anio != null) '${d.anio}',
          if (d.vin != null) tr('VIN {0}', [d.vin]),
        ].join(', ').ifEmpty(tr('Sin marca ni modelo')),
        alTocar: sesion.editaFlota ? () => context.push('/vehiculo/${d.id}/editar') : null,
      ),
      dato(
        d.tipo == 'bus' ? tr('Suspensión') : tr('Suspensión trasera'),
        suspensiones[d.suspension] ?? d.suspension,
        alTocar: sesion.editaFlota ? () => context.push('/vehiculo/${d.id}/editar') : null,
        linea: !esRemolque || sesion.editaFlota,
      ),
      if (preguntaFrenos(d.tipo)) dato(tr('Frenos'), frenos[d.frenos] ?? d.frenos),
      if (!esRemolque) dato(tr('Combustible'), combustibles[d.combustible] ?? d.combustible, linea: sesion.editaFlota),
      if (!sesion.esConductor)
        dato(tr('Ficha técnica'), tr('Torques, motor y repuestos que le sirven'), alTocar: () => context.push('/vehiculo/${d.id}/ficha')),
      if (sesion.editaFlota) ...[
        dato(tr('Repuestos instalados'), _resumenRepuestos(d.id), alTocar: () => context.push('/vehiculo/${d.id}/repuestos')),
        dato(
          tr('Mecánico externo'),
          tr('Darle acceso a este vehículo por unos días para que cotice'),
          alTocar: () => context.push('/externos/nuevo?vehiculo=${d.id}'),
        ),
        dato(tr('Reporte para auditoría'), tr('Historial en PDF o Excel'), alTocar: () => context.push('/reporte/${d.id}'), linea: false),
      ],
    ];
  }

  String _papeles(String vehiculo) {
    final hoy = DateTime.now();
    final suyos = (ref.watch(papelesProvider).value ?? const <PapelesResult>[]).where((p) => p.vehiculoId == vehiculo).toList();
    if (suyos.isEmpty) return tr('Ninguno registrado');
    return '${nombrePapel(suyos.first)}: ${enFrase(cuandoVence(suyos.first.vence, hoy))}';
  }

  String _costo(PiezaInstaladaResult p, int km) {
    if (p.costoCop == null) return tr('Sin precio');
    final rodo = km - p.kmDesde;
    return rodo < 1000 ? pesos(p.costoCop!) : tr('{0}, {1} cada 1.000 km', [pesos(p.costoCop!), pesos(cadaMil(p.costoCop! * 1000 / rodo))]);
  }

  String _resumenRepuestos(String vehiculo) {
    final r = ref.watch(repuestosDeProvider(vehiculo)).value ?? const <RepuestosDeResult>[];
    if (r.isEmpty) return tr('Ninguno registrado');
    return '${r.length}, ${pesos(r.fold(0.0, (n, x) => n + (x.costoCop ?? 0)))}';
  }

  /// Quien puede registrar trabajos va directo al formulario; los demás ven la pieza.
  Widget _pendiente(FlotaResult v, Pendiente p, {required bool linea, bool conPosicion = true}) {
    final textos = Theme.of(context).textTheme;
    final registra = p.tareaId != null && (ref.watch(sesionProvider)?.registraTrabajos ?? false);
    final posicion = conPosicion ? ref.watch(posicionesProvider(_id)).value?.where((x) => x.id == p.posicionId).firstOrNull : null;
    return Fila(
      linea: linea,
      alTocar: registra
          ? () => context.push('/tarea/${p.tareaId}')
          : posicion == null
          ? null
          : () => _abrirPosicion(posicion),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(trDato(p.titulo), style: textos.titleSmall),
                if (conPosicion && p.posicion != null && p.posicion != p.titulo) Text(trDato(p.posicion!), style: textos.bodySmall),
                const SizedBox(height: 2),
                TextoEstado(p.estado, texto: p.detalle),
                AccionesTarea(v, p),
              ],
            ),
          ),
          if (registra || posicion != null) const Icon(Icons.chevron_right),
        ],
      ),
    );
  }

  Future<void> _atender(NovedadesDeResult n, FlotaResult v) async {
    if (!puedeRegistrar(context)) return;
    final si = await confirmar(
      context,
      tr('¿Ya se atendió?'),
      tr('"{0}" sale de la lista. Queda en el reporte del vehículo.', [mostrarNovedad(n.descripcion, ref.read(tableroProvider).value)]),
      tr('Marcar atendida'),
    );
    if (!si) return;
    final espacio = await ref.read(espacioProvider.future);
    await espacio.base.guardar(
      [
        CambioLocal('novedades', 'update', n.id, const {'estado': 'cerrada'}),
      ],
      titulo: tr('Novedad atendida'),
      detalle: placa(v.placa),
    );
    espacio.motor.sincronizar().ignore();
  }

  /// Un trabajo o una novedad. Si tiene fotos, al tocarlo se ven.
  Widget _hecho(String id, String titulo, String detalle, int fotos, {required bool linea, String? notas, VoidCallback? alAtender}) {
    final textos = Theme.of(context).textTheme;
    return Fila(
      linea: linea,
      alTocar: fotos == 0 ? null : () => context.push('/fotos/$id'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: textos.titleSmall),
                Text(detalle, style: textos.bodySmall),
                if (notas != null && notas.isNotEmpty) Text(notas, style: textos.bodyMedium),
                if (alAtender != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 12)),
                    onPressed: alAtender,
                    icon: const Icon(Icons.check, size: 20),
                    label: Text(tr('Marcar atendida')),
                  ),
              ],
            ),
          ),
          if (fotos > 0) ...[
            const Icon(Icons.photo_outlined, size: 20),
            const SizedBox(width: 4),
            Text(contarFotos(fotos), style: textos.bodySmall),
          ],
        ],
      ),
    );
  }

  Widget _encabezado(String titulo, Estado estado) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 0, Medidas.margen, 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(tooltip: tr('Volver al panel anterior'), onPressed: _atras, icon: const Icon(Icons.arrow_back)),
        const SizedBox(width: 4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                TextoEstado(estado),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  /// Las piezas de un eje en dos columnas, como se ven desde el puesto del conductor.
  List<Widget> _panelZona(
    VehiculoConEstado v,
    List<Posicione> posiciones,
    Plantilla? plantilla,
    String unidad,
    Map<String, Estado> estados,
  ) {
    final visibles = plantilla?.estadosVisibles(unidad, estados) ?? estados;
    // Al cambiar la suspensión sin señal, las posiciones viejas siguen en el celular hasta sincronizar: manda la plantilla.
    final suyas = plantilla == null ? null : {for (final p in plantilla.piezas) p.codigo};
    final deZona =
        posiciones.where((p) => (p.eje ?? zonaChasis) == _zona && p.padreId == null && (suyas?.contains(p.codigo) ?? true)).toList()
          ..sort((a, b) => _orden(plantilla, a.codigo) - _orden(plantilla, b.codigo));
    Estado de(Posicione p) => visibles[p.codigo] ?? Estado.verde;
    final centro = deZona.where((p) => p.lado == null).toList();
    final izquierda = deZona.where((p) => p.lado == 'I').toList();
    return [
      _encabezado(nombreZona(_zona!, v.datos.tipo), peor(deZona.map(de))),
      // Con la letra grande no caben dos columnas sin partir las palabras.
      if (MediaQuery.textScalerOf(context).scale(10) > 15)
        for (final p in deZona.where((p) => p.lado != null))
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 0, Medidas.margen, 8),
            child: _Pieza(p, de(p), conLado: true, alTocar: () => _abrirPosicion(p)),
          )
      else if (izquierda.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
          child: Row(
            spacing: 8,
            children: [
              for (final lado in [tr('Izquierda'), tr('Derecha')])
                Expanded(child: Text(lado, style: Theme.of(context).textTheme.bodySmall)),
            ],
          ),
        ),
        for (final i in izquierda)
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 0, Medidas.margen, 8),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  for (final p in [i, deZona.where((d) => d.codigo == i.codigo.replaceFirst('-I-', '-D-')).firstOrNull])
                    Expanded(child: p == null ? const SizedBox() : _Pieza(p, de(p), alTocar: () => _abrirPosicion(p))),
                ],
              ),
            ),
          ),
      ],
      for (final p in centro)
        Padding(
          padding: const EdgeInsets.fromLTRB(Medidas.margen, 0, Medidas.margen, 8),
          child: _Pieza(p, de(p), alTocar: () => _abrirPosicion(p)),
        ),
    ];
  }

  int _orden(Plantilla? plantilla, String codigo) => plantilla?.piezas.indexWhere((p) => p.codigo == codigo) ?? 0;

  List<Widget> _panelPosicion(VehiculoConEstado v, Posicione p, List<Posicione> posiciones) {
    final textos = Theme.of(context).textTheme;
    final pendientes = v.pendientes.where((x) => x.posicionId == p.id).toList();
    final hijas = posiciones.where((x) => x.padreId == p.id).toList()..sort((a, b) => a.nombre.compareTo(b.nombre));
    Estado de(String id) => peor([
      for (final x in v.pendientes)
        if (x.posicionId == id) x.estado,
    ]);
    final pieza = ref.watch(piezaInstaladaProvider(p.id)).value;
    final cambia =
        (ref.watch(sesionProvider)?.registraTrabajos ?? false) &&
        permiteCambio(p.tipo, ref.watch(tiposParaProvider(p.tipo)).value?.length ?? 0);
    final trabajos = ref.watch(trabajosProvider(p.id)).value ?? const [];
    Widget titulo(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(Medidas.margen, 20, Medidas.margen, 4),
      child: Text(t, style: textos.titleLarge),
    );
    return [
      _encabezado(trDato(p.nombre), de(p.id)),
      for (final x in pendientes) _pendiente(v.datos, x, linea: x != pendientes.last, conPosicion: false),
      if (ref.watch(sesionProvider)?.gestionaTareas ?? false)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => context.push('/tarea-nueva?vehiculo=${v.datos.id}&posicion=${p.id}'),
              icon: const Icon(Icons.add, size: 20),
              label: Text(tr('Crear tarea aquí')),
            ),
          ),
        ),
      titulo(tr('Repuesto instalado')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
        child: pieza == null
            ? Text(tr('No hay un repuesto registrado en esta posición.'), style: textos.bodySmall)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text([trDato(pieza.tipo), ?pieza.marca, ?pieza.referencia].join(' '), style: textos.titleSmall),
                  if (pieza.codigo != null) Text(tr('Código {0}', [pieza.codigo]), style: textos.bodyMedium),
                  Text(tr('Instalada a los {0} km, {1}.', [distancia(pieza.kmDesde), _fecha(pieza.desde)]), style: textos.bodySmall),
                  Rodado((v.datos.km - pieza.kmDesde).clamp(0, 1 << 31), pieza.vidaUtilKm),
                  if (ref.watch(sesionProvider)?.editaFlota ?? false) Text(_costo(pieza, v.datos.km), style: textos.titleSmall),
                ],
              ),
      ),
      if (pieza != null && !(ref.watch(sesionProvider)?.esConductor ?? true))
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => context.push('/pieza/${pieza.piezaId}'), child: Text(tr('Ver ficha e historial'))),
          ),
        ),
      if (ref.watch(sesionProvider)?.registraTrabajos ?? false)
        Padding(
          padding: const EdgeInsets.fromLTRB(Medidas.margen, 12, Medidas.margen, 0),
          child: OutlinedButton(onPressed: () => context.push('/inspeccion/${p.id}'), child: Text(tr('Inspeccionar'))),
        ),
      if (cambia)
        Padding(
          padding: const EdgeInsets.fromLTRB(Medidas.margen, 8, Medidas.margen, 0),
          child: OutlinedButton(
            onPressed: () => context.push('/cambio/${p.id}'),
            child: Text(pieza == null ? tr('Registrar repuesto') : tr('Cambiar repuesto')),
          ),
        ),
      if (hijas.isNotEmpty) ...[
        titulo(tr('Sus partes')),
        for (final h in hijas)
          Fila(
            linea: h != hijas.last,
            alTocar: () => _abrirPosicion(h),
            child: Row(
              children: [
                Expanded(child: Text(trDato(nombreCorto(h.nombre)), style: textos.titleSmall)),
                TextoEstado(de(h.id)),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
      ],
      titulo(tr('Últimos trabajos')),
      if (trabajos.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
          child: Text(tr('Todavía no hay trabajos en esta posición.'), style: textos.bodySmall),
        ),
      for (final t in trabajos)
        _hecho(
          t.id,
          [
            if (t.tarea case final x?) trDato(x) else _tipos[t.tipo] ?? tr('Trabajo'),
            if (t.resultado == 'rechazado') tr('rechazado'),
          ].join(', '),
          [_fecha(t.realizadoEn), conUnidad(t.km), ?quienFue(t.quien)].join(', '),
          t.fotos,
          linea: t != trabajos.last,
          notas: t.observaciones,
        ),
    ];
  }
}

extension on String {
  String ifEmpty(String otro) => isEmpty ? otro : this;
}

Map<String, String> get _tipos => {'inspeccion': tr('Inspección'), 'cambio_pieza': tr('Cambio de pieza'), 'tarea': tr('Tarea')};

String _fecha(String iso) {
  final f = DateTime.parse(iso).toLocal();
  return fechaCorta(f);
}

/// "Llanta exterior, eje 2, lado izquierdo" → "Llanta exterior": el eje y el lado ya se ven en la pantalla.
String nombreCorto(String nombre) => nombre.replaceFirst(RegExp(r', eje \d.*$'), '');

class _Pieza extends StatelessWidget {
  const _Pieza(this.posicion, this.estado, {required this.alTocar, this.conLado = false});
  final bool conLado;
  final Posicione posicion;
  final Estado estado;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Material(
    // Solo lo pendiente lleva color; lo que está al día queda en gris.
    color: estado == Estado.verde ? Colores.fondo : visual(estado).fondo,
    borderRadius: BorderRadius.circular(Medidas.radioCampo),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: alTocar,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                trDato(nombreCorto(posicion.nombre)).replaceFirst(RegExp(r' \(.*'), '') +
                    (conLado ? (posicion.lado == 'I' ? tr(', izquierda') : tr(', derecha')) : ''),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 2),
              TextoEstado(estado),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Agarre extends StatelessWidget {
  const _Agarre();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: Colores.borde, borderRadius: BorderRadius.circular(2)),
    ),
  );
}

/// Control que va encima del diagrama.
class _Flotante extends StatelessWidget {
  const _Flotante({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: Colores.superficie, shape: const StadiumBorder(), shadows: Medidas.sombraFlotante),
    child: Material(type: MaterialType.transparency, shape: const StadiumBorder(), clipBehavior: Clip.antiAlias, child: child),
  );
}

class _Selector extends StatelessWidget {
  const _Selector({required this.opciones, required this.elegida, required this.alElegir});
  final Map<String, String> opciones;
  final String elegida;
  final ValueChanged<String> alElegir;

  @override
  Widget build(BuildContext context) => _Flotante(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final MapEntry(key: id, value: nombre) in opciones.entries)
          Semantics(
            selected: id == elegida,
            button: true,
            child: InkWell(
              onTap: () => alElegir(id),
              child: Container(
                height: Medidas.tactil,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: ShapeDecoration(color: id == elegida ? Colores.tinta : null, shape: const StadiumBorder()),
                child: Text(
                  nombre,
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: id == elegida ? Colores.sobreTinta : Colores.tinta),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// [recorrido] abre el formulario en "Solo lo recorrido" (CAM-17).
Future<void> registrarKm(BuildContext context, FlotaResult vehiculo, {bool recorrido = false}) async {
  if (!puedeRegistrar(context)) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true, // en la pantalla principal, el aviso de guardado taparía el botón
    builder: (_) => _FormularioKm(vehiculo, recorrido: recorrido),
  );
}

class _FormularioKm extends ConsumerStatefulWidget {
  const _FormularioKm(this.vehiculo, {required this.recorrido});
  final FlotaResult vehiculo;
  final bool recorrido;

  @override
  ConsumerState<_FormularioKm> createState() => _FormularioKmState();
}

class _FormularioKmState extends ConsumerState<_FormularioKm> {
  final _texto = TextEditingController();
  final _horas = TextEditingController();
  final _foco = FocusNode();

  /// Escribe lo que sumaron las rutas y no lo que marca el tablero (CAM-04).
  late bool _recorrido = widget.recorrido;
  bool _confirmarMucho = false;
  bool _confirmarMenor = false;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _texto.dispose();
    _horas.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _alEscribir(String _) => setState(() {
    _confirmarMenor = false;
    _confirmarMucho = false;
    _error = null;
  });

  /// Borra lo escrito: un total sumado como recorrido duplicaría el kilometraje.
  void _elegir(bool recorrido) {
    if (recorrido == _recorrido) return;
    _texto.clear();
    _recorrido = recorrido;
    _alEscribir('');
    _foco.requestFocus(); // lo que sigue es escribir el número
  }

  Future<void> _guardar() async {
    final v = widget.vehiculo;
    final escrito = int.tryParse(_texto.text);
    if (escrito == null || escrito <= 0) {
      return setState(
        () => _error = _recorrido ? tr('Escriba los kilómetros que recorrió.') : tr('Escriba el kilometraje que marca el tablero.'),
      );
    }
    if (_recorrido && aKm(escrito) > 5000 && !_confirmarMucho) {
      return setState(() {
        _confirmarMucho = true;
        _error = tr('Son muchos kilómetros para un recorrido. Si es el total del tablero, elija esa opción. Si está bien, guárdelo.');
      });
    }
    final km = _recorrido ? aKm(aUnidad(v.km) + escrito) : leerKm(_texto.text, antes: v.km)!;
    final horas = int.tryParse(_horas.text);
    final menosHoras = horas != null && horas < (v.horas ?? 0);
    final menor = km < v.km || menosHoras;
    if (menor && !_confirmarMenor) {
      return setState(() {
        _confirmarMenor = true;
        final actual = km < v.km ? conUnidad(v.km) : tr('{0} horas de motor', [miles(v.horas!)]);
        _error = tr('Es menor que el actual, {0}. Revise el número. Si está bien, guárdelo y el taller lo revisará.', [actual]);
      });
    }
    setState(() => _guardando = true);
    final usuario = ref.read(sesionProvider)!;
    final espacio = await ref.read(espacioProvider.future);
    await espacio.base.guardar(
      [
        CambioLocal(
          'lecturas_km',
          'insert',
          nuevoId(),
          {'vehiculo_id': v.id, 'km': km, 'horas': ?horas, 'leido_en': DateTime.now().toUtc().toIso8601String()},
          soloLocal: {'por_revisar': menor, 'creado_por': usuario.usuarioId},
        ),
      ],
      titulo: tr('Kilometraje {0}', [conUnidad(km)]),
      detalle: placa(v.placa),
    );
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Kilometraje guardado en el celular'))));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Medidas.margen,
        24,
        Medidas.margen,
        Medidas.margen + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('Kilometraje de {0}', [placa(widget.vehiculo.placa)]), style: textos.titleLarge),
          const SizedBox(height: 4),
          Text(tr('El último es {0} km.', [distancia(widget.vehiculo.km)]), style: textos.bodySmall),
          const SizedBox(height: 16),
          Opciones(opciones: {false: tr('Total del tablero'), true: tr('Solo lo recorrido')}, elegida: _recorrido, alElegir: _elegir),
          const SizedBox(height: 16),
          TextField(
            key: const Key('km'),
            style: cifraGrande,
            controller: _texto,
            focusNode: _foco,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
            onChanged: _alEscribir,
            decoration: InputDecoration(prefixText: _recorrido ? '+ ' : null, suffixText: siglaDistancia),
          ),
          if (_recorrido) ...[
            const SizedBox(height: 8),
            Text(
              tr('Queda en {0} km.', [miles(aUnidad(widget.vehiculo.km) + (int.tryParse(_texto.text) ?? 0))]),
              key: const Key('total'),
              style: textos.titleMedium,
            ),
          ],
          if (widget.vehiculo.tipo != 'remolque') ...[
            const SizedBox(height: 16),
            Text(tr('Horas de motor, si el tablero las muestra'), style: textos.titleSmall),
            if (widget.vehiculo.horas case final h?) Text(tr('Las últimas son {0}.', [miles(h)]), style: textos.bodySmall),
            const SizedBox(height: 8),
            TextField(
              key: const Key('horas'),
              controller: _horas,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              onChanged: _alEscribir,
              decoration: InputDecoration(suffixText: tr('horas')),
            ),
          ],
          if (_error != null) ...[const SizedBox(height: 12), Aviso(_error!, icono: Icons.warning_amber_rounded, estado: Estado.amarillo)],
          const SizedBox(height: 16),
          FilledButton(onPressed: _guardando ? null : _guardar, child: Text(_confirmarMenor ? tr('Guardar para revisión') : tr('Guardar'))),
        ],
      ),
    );
  }
}
