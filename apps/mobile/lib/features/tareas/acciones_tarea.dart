import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../cuenta/pantalla_plan.dart';
import '../flota/resumen.dart';
import '../registros/formulario.dart';
import '../../core/idioma.dart';

/// Lo que se puede hacer con una tarea desde cualquier lista: la de tareas y la del vehículo (RF-16, RF-26).
class AccionesTarea extends ConsumerWidget {
  const AccionesTarea(this.vehiculo, this.p, {super.key});
  final FlotaResult vehiculo;
  final Pendiente p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);
    if (sesion == null || p.tareaId == null || !(sesion.asignaTareas || sesion.gestionaTareas)) {
      return p.tecnico != null && p.asignadaA != sesion?.usuarioId
          ? Text(tr('Asignada a {0}', [p.tecnico]), style: Theme.of(context).textTheme.bodySmall)
          : const SizedBox.shrink();
    }
    return Row(
      children: [
        if (sesion.asignaTareas)
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 12)),
                onPressed: () => asignarTarea(context, vehiculo, p),
                icon: Icon(p.tecnico == null ? Icons.person_add_alt : Icons.person_outline, size: 20),
                label: Text(p.tecnico == null ? tr('Asignar técnico') : tr('{0}, cambiar', [p.tecnico])),
              ),
            ),
          )
        else if (p.tecnico != null)
          Expanded(child: Text(tr('Asignada a {0}', [p.tecnico]), style: Theme.of(context).textTheme.bodySmall))
        else
          const Spacer(),
        if (sesion.gestionaTareas)
          IconButton(
            tooltip: tr('Más opciones de {0}', [trDato(p.titulo)]),
            constraints: const BoxConstraints.tightFor(width: Medidas.tactil, height: Medidas.tactil),
            onPressed: () => _hoja(context, _Opciones(vehiculo, p)),
            icon: const Icon(Icons.more_horiz),
          ),
      ],
    );
  }
}

Future<void> _hoja(BuildContext context, Widget hijo) async {
  if (!puedeRegistrar(context)) return;
  await showModalBottomSheet<void>(
    context: context,
    // Por encima de los avisos de abajo, que taparían los botones.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colores.superficie,
    builder: (_) => hijo,
  );
}

Future<void> asignarTarea(BuildContext context, FlotaResult vehiculo, Pendiente p) => _hoja(context, _ElegirTecnico(vehiculo, p));

class _Titulo extends StatelessWidget {
  const _Titulo(this.titulo, this.vehiculo, this.p);
  final String titulo;
  final FlotaResult vehiculo;
  final Pendiente p;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Medidas.margen, 0, Medidas.margen, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          [trDato(p.titulo), placa(vehiculo.placa), if (p.posicion case final x?) trDato(x)].join(', '),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class _Opciones extends ConsumerWidget {
  const _Opciones(this.vehiculo, this.p);
  final FlotaResult vehiculo;
  final Pendiente p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);
    final router = GoRouter.of(context);
    Widget opcion(IconData icono, String texto, VoidCallback alTocar, {bool linea = true}) => Fila(
      linea: linea,
      alTocar: () {
        Navigator.of(context).pop();
        alTocar();
      },
      child: Row(
        children: [
          Icon(icono, size: 22),
          const SizedBox(width: 14),
          Expanded(child: Text(texto, style: Theme.of(context).textTheme.titleSmall)),
        ],
      ),
    );
    final raiz = Navigator.of(context, rootNavigator: true).context;
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Titulo(tr('Opciones'), vehiculo, p),
          if (sesion?.registraTrabajos ?? false)
            opcion(Icons.check_circle_outline, tr('Registrar el trabajo'), () => router.push('/tarea/${p.tareaId}')),
          if (sesion?.asignaTareas ?? false)
            opcion(
              Icons.person_outline,
              p.tecnico == null ? tr('Asignar técnico') : tr('Cambiar técnico'),
              () => asignarTarea(raiz, vehiculo, p),
            ),
          opcion(Icons.event_outlined, tr('Cambiar el vencimiento'), () => router.push('/tarea/${p.tareaId}/editar')),
          opcion(Icons.cancel_outlined, tr('Cancelar la tarea'), () => _hoja(raiz, _Cancelar(vehiculo, p)), linea: false),
        ],
      ),
    );
  }
}

/// Cancelar no borra (RN-09): la tarea sale de las listas y en la base queda quién la canceló y por qué.
class _Cancelar extends ConsumerStatefulWidget {
  const _Cancelar(this.vehiculo, this.p);
  final FlotaResult vehiculo;
  final Pendiente p;

  @override
  ConsumerState<_Cancelar> createState() => _CancelarState();
}

class _CancelarState extends ConsumerState<_Cancelar> {
  final _otro = TextEditingController();
  String? _motivo;
  bool _guardando = false;

  @override
  void dispose() {
    _otro.dispose();
    super.dispose();
  }

  Future<void> _cancelar() async {
    final motivo = _motivo == 'Otro' ? _otro.text.trim() : _motivo!;
    setState(() => _guardando = true);
    final mensajes = ScaffoldMessenger.of(context);
    final espacio = await ref.read(espacioProvider.future);
    await espacio.base.guardar(
      [
        CambioLocal('tareas_programadas', 'update', widget.p.tareaId!, {'estado': 'cancelada', 'motivo_cancelacion': motivo}),
      ],
      titulo: tr('Cancelar tarea'),
      detalle: '${trDato(widget.p.titulo)}, ${placa(widget.vehiculo.placa)}',
    );
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    Navigator.of(context).pop();
    mensajes.showSnackBar(SnackBar(content: Text(tr('Tarea cancelada'))));
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom + 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Titulo(tr('¿Por qué se cancela?'), widget.vehiculo, widget.p),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Opciones(
                opciones: {
                  'Repetida': tr('Está repetida'),
                  'Ya se hizo': tr('Ya se hizo'),
                  'No aplica': tr('No aplica'),
                  'Otro': tr('Otro motivo'),
                },
                elegida: _motivo,
                alElegir: (m) => setState(() => _motivo = m),
              ),
              if (_motivo == 'Otro')
                Campo(
                  tr('Motivo'),
                  TextField(
                    key: const Key('motivo'),
                    controller: _otro,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: [LengthLimitingTextInputFormatter(120)],
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                _motivo == 'Ya se hizo'
                    ? tr('Si ya se hizo, es mejor registrar el trabajo: así queda en el historial y se programa la siguiente.')
                    : tr('Sale de las listas y no se vuelve a programar sola. Queda guardado quién la canceló.'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _guardando || _motivo == null || (_motivo == 'Otro' && _otro.text.trim().isEmpty) ? null : _cancelar,
                child: Text(tr('Cancelar la tarea')),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ElegirTecnico extends ConsumerWidget {
  const _ElegirTecnico(this.vehiculo, this.p);
  final FlotaResult vehiculo;
  final Pendiente p;

  Future<void> _asignar(BuildContext context, WidgetRef ref, TecnicosResult? t) async {
    final mensajes = ScaffoldMessenger.of(context);
    final hoja = Navigator.of(context);
    if (t?.id != p.asignadaA) {
      final espacio = await ref.read(espacioProvider.future);
      await espacio.base.guardar(
        [
          // El estado lo pone el servidor: si el técnico ya la cerró, una asignación tardía no la reabre.
          CambioLocal(
            'tareas_programadas',
            'update',
            p.tareaId!,
            {'asignada_a': t?.id},
            soloLocal: {'estado': t == null ? 'pendiente' : 'asignada'},
          ),
        ],
        titulo: t == null ? tr('Quitar asignación') : tr('Asignar a {0}', [t.nombre]),
        detalle: '${trDato(p.titulo)}, ${placa(vehiculo.placa)}',
      );
      espacio.motor.sincronizar().ignore();
      mensajes.showSnackBar(SnackBar(content: Text(t == null ? tr('La tarea quedó sin asignar') : tr('Asignada a {0}', [t.nombre]))));
    }
    if (hoja.mounted) hoja.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final tecnicos = ref.watch(tecnicosProvider).value;
    // Cuántas tiene cada uno, para repartir el trabajo.
    final carga = <String, int>{};
    for (final t in ref.watch(tareasProvider).value ?? const <TareasAbiertasResult>[]) {
      if (t.asignadaA case final a?) carga[a] = (carga[a] ?? 0) + 1;
    }
    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
      children: [
        _Titulo(tr('¿Quién la hace?'), vehiculo, p),
        if (tecnicos != null && tecnicos.isEmpty)
          Padding(
            padding: EdgeInsets.all(Medidas.margen),
            child: Text(tr('Todavía no hay técnicos en la empresa. El administrador los registra.')),
          ),
        for (final t in tecnicos ?? const <TecnicosResult>[])
          Semantics(
            selected: t.id == p.asignadaA,
            child: Fila(
              alTocar: () => _asignar(context, ref, t),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.nombre, style: textos.titleSmall),
                        Text(switch (carga[t.id] ?? 0) {
                          0 => tr('Sin tareas'),
                          1 => tr('1 tarea'),
                          final n => tr('{0} tareas', [n]),
                        }, style: textos.bodySmall),
                      ],
                    ),
                  ),
                  if (t.id == p.asignadaA) const Icon(Icons.check),
                ],
              ),
            ),
          ),
        if (p.asignadaA != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 16, Medidas.margen, 0),
            child: OutlinedButton(onPressed: () => _asignar(context, ref, null), child: Text(tr('Quitar asignación'))),
          ),
      ],
    );
  }
}
