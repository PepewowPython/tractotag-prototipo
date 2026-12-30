import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distancia.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vehiculo.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/sync/motor_sync.dart';
import '../administracion/papeles.dart' show textoParado;
import '../cuenta/actualizacion.dart';
import '../cuenta/pantalla_politica.dart';
import '../cuenta/pantalla_plan.dart';
import '../vehiculo/diagrama.dart';
import '../vehiculo/pantalla_vehiculo.dart';
import 'resumen.dart';
import '../../core/idioma.dart';

class PantallaFlota extends ConsumerWidget {
  const PantallaFlota({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final conductor = ref.watch(sesionProvider)?.esConductor ?? false;
    final individual = ref.watch(sesionProvider)?.individual ?? false;
    final empresa = individual ? '' : ref.watch(empresaProvider).value ?? '';
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => (await ref.read(espacioProvider.future)).motor.sincronizar(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 28, Medidas.margen, 0),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            individual
                                ? tr('Mi camión')
                                : conductor
                                ? tr('Mis vehículos')
                                : tr('Flota'),
                            style: textos.headlineLarge,
                          ),
                        ),
                        if (ref.watch(sesionProvider)?.editaFlota ?? false)
                          IconButton.filled(
                            tooltip: tr('Registrar vehículo'),
                            constraints: const BoxConstraints.tightFor(width: Medidas.tactil, height: Medidas.tactil),
                            onPressed: () => context.push('/vehiculo-nuevo'),
                            icon: const Icon(Icons.add),
                          ),
                      ],
                    ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (empresa.isNotEmpty) Text(empresa, style: textos.bodySmall),
                        const BotonSync(),
                      ],
                    ),
                    const AvisoSesionVencida(),
                    const AvisoPago(),
                    const AvisoActualizacion(),
                    const AvisoPolitica(),
                  ],
                ),
              ),
              ref
                  .watch(flotaProvider)
                  .when(
                    loading: () => const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator())),
                    error: (_, _) => _Suelto(
                      Aviso(
                        tr('No se pudo abrir la información guardada en este celular. Cierre la app y ábrala de nuevo.'),
                        icono: Icons.error_outline,
                        estado: Estado.rojo,
                      ),
                    ),
                    data: (flota) =>
                        flota.isEmpty ? _Suelto(_Vacia(conductor: conductor)) : _Lista(flota, marcaKm: conductor || individual),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sin vehículos: porque aún no termina la primera descarga o porque no hay ninguno.
class _Vacia extends ConsumerWidget {
  const _Vacia({required this.conductor});
  final bool conductor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final motor = ref.watch(espacioProvider).value?.motor;
    if (motor == null) return const SizedBox.shrink();
    if (ref.watch(ultimaSyncProvider).value != null) {
      return Aviso(
        conductor
            ? tr('Todavía no tiene un vehículo a cargo. Pida al jefe de taller que se lo asigne.')
            : tr('Todavía no hay vehículos registrados en la empresa.'),
        accion: ref.watch(sesionProvider)?.editaFlota ?? false
            ? TextButton(onPressed: () => context.push('/vehiculo-nuevo'), child: Text(tr('Registrar el primero')))
            : null,
      );
    }
    return ValueListenableBuilder<AvanceSync>(
      valueListenable: motor.avance,
      builder: (context, a, _) => a.problema == null
          ? Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Column(children: [CircularProgressIndicator(), SizedBox(height: 16), Text(tr('Descargando la flota'))]),
            )
          : Aviso(
              tr('La primera descarga no terminó. Busque señal e intente de nuevo.'),
              icono: Icons.cloud_off_outlined,
              estado: Estado.amarillo,
              accion: TextButton(onPressed: motor.sincronizar, child: Text(tr('Intentar de nuevo'))),
            ),
    );
  }
}

class _Suelto extends StatelessWidget {
  const _Suelto(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.all(Medidas.margen),
    sliver: SliverToBoxAdapter(child: child),
  );
}

class _Lista extends StatefulWidget {
  const _Lista(this.flota, {required this.marcaKm});
  final List<VehiculoConEstado> flota;

  /// Quien maneja actualiza el kilometraje sin entrar al vehículo (CAM-17).
  final bool marcaKm;

  @override
  State<_Lista> createState() => _ListaState();
}

class _ListaState extends State<_Lista> {
  Estado? _filtro;
  String _busca = '';

  bool _conBotones(VehiculoConEstado v) => widget.marcaKm && v.datos.tipo != 'remolque';

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final flota = widget.flota;
    // Un filtro que ya no tiene vehículos dejaría la lista vacía sin que se vea por qué.
    final filtro = flota.any((v) => v.estado == _filtro) ? _filtro : null;
    final vistos = [
      for (final v in flota)
        if ((filtro == null || v.estado == filtro) && v.datos.placa.contains(_busca)) v,
    ];
    final grupos = {
      for (final MapEntry(key: tipo, value: nombres) in tiposVehiculo.entries)
        nombres.$2: vistos.where((v) => v.datos.tipo == tipo).toList(),
    };
    final filas = <Widget>[
      if (flota.length > 6 || _busca.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(Medidas.margen, 8, Medidas.margen, 4),
          child: CampoPlaca(alCambiar: (p) => setState(() => _busca = p)),
        ),
      if (flota.length > 2 || filtro != null)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Medidas.margen, vertical: 4),
          child: Row(
            spacing: 8,
            children: [
              for (final (e, nombre) in [
                (null, tr('Todos')),
                (Estado.rojo, tr('Con vencidas')),
                (Estado.amarillo, tr('Con próximas')),
                (Estado.verde, tr('Al día')),
              ])
                if (e == null || flota.any((v) => v.estado == e))
                  Pildora(
                    '$nombre ${e == null ? flota.length : flota.where((v) => v.estado == e).length}',
                    elegida: filtro == e,
                    alTocar: () => setState(() => _filtro = e),
                  ),
            ],
          ),
        ),
      if (vistos.isEmpty)
        Padding(padding: EdgeInsets.all(Medidas.margen), child: Text(tr('Ningún vehículo coincide. Revise la placa o el filtro.'))),
      for (final MapEntry(key: titulo, value: lista) in grupos.entries)
        if (lista.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 20, Medidas.margen, 2),
            child: Text(titulo, style: textos.titleLarge),
          ),
          for (final v in lista) ...[
            // Sin raya entre el vehículo y sus botones: son de él.
            _Vehiculo(v, linea: v != lista.last && !_conBotones(v)),
            if (_conBotones(v)) _BotonesKm(v.datos),
          ],
        ],
      const SizedBox(height: 20),
    ];
    return SliverList.builder(itemCount: filas.length, itemBuilder: (_, i) => filas[i]);
  }
}

class _BotonesKm extends StatelessWidget {
  const _BotonesKm(this.vehiculo);
  final FlotaResult vehiculo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Medidas.margen, 8, Medidas.margen, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        FilledButton.icon(
          onPressed: () => registrarKm(context, vehiculo, recorrido: true),
          icon: const Icon(Icons.add_road),
          label: Text(tr('Sumar ruta')),
        ),
        OutlinedButton.icon(
          onPressed: () => registrarKm(context, vehiculo),
          icon: const Icon(Icons.speed),
          label: Text(tr('Marcar tablero')),
        ),
      ],
    ),
  );
}

class _Vehiculo extends StatelessWidget {
  const _Vehiculo(this.v, {required this.linea});
  final VehiculoConEstado v;
  final bool linea;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final d = v.datos;
    final urgentes = v.pendientes.where((p) => p.estado != Estado.verde).toList();
    return Fila(
      alTocar: () => context.push('/vehiculo/${d.id}'),
      linea: linea,
      sangria: Medidas.margen + 56,
      child: Row(
        children: [
          MiniVehiculo(tipo: d.tipo, configuracion: d.configuracion, ejes: v.ejes),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(placa(d.placa), style: textos.titleLarge),
                      Text(conUnidad(d.km), style: textos.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                if (d.paradoDesde != null) TextoEstado(Estado.amarillo, texto: textoParado(d, DateTime.now())),
                if (urgentes.isEmpty)
                  const TextoEstado(Estado.verde)
                else ...[
                  Text(trDato(urgentes.first.titulo), style: textos.bodyMedium),
                  TextoEstado(v.estado, texto: urgentes.first.detalle),
                  if (urgentes.length > 1)
                    Text(
                      urgentes.length == 2 ? tr('y otra pendiente') : tr('y otras {0} pendientes', [urgentes.length - 1]),
                      style: textos.bodySmall,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
