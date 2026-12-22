import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../admin/catalogo.dart' as catalogo;
import '../flota/resumen.dart';

typedef _Tarea = ({FlotaResult vehiculo, Pendiente p});

enum _Lista {
  mias('Mías'),
  sinAsignar('Sin asignar'),
  vencidas('Vencidas'),
  proximas('Próximas'),
  todas('Todas');

  const _Lista(this.nombre);
  final String nombre;

  bool incluye(_Tarea t, String usuario) => switch (this) {
    mias => t.p.asignadaA == usuario,
    sinAsignar => t.p.asignadaA == null && t.p.estado != Estado.verde,
    vencidas => t.p.estado == Estado.rojo,
    proximas => t.p.estado == Estado.amarillo,
    todas => true,
  };
}

/// Para el técnico, lo que tiene asignado (RF-16). Para el jefe y el administrador, los vencimientos de la flota (RF-19).
class PantallaTareas extends ConsumerStatefulWidget {
  const PantallaTareas({super.key});

  @override
  ConsumerState<PantallaTareas> createState() => _PantallaTareasState();
}

class _PantallaTareasState extends ConsumerState<PantallaTareas> {
  _Lista? _lista;
  String? _sistema;
  String _placa = '';

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final sesion = ref.watch(sesionProvider);
    final flota = ref.watch(flotaProvider).value;
    if (sesion == null) return const SizedBox.shrink();
    final tecnico = sesion.rol == 'tecnico';
    final listas = tecnico
        ? const [_Lista.mias, _Lista.sinAsignar]
        : const [_Lista.vencidas, _Lista.proximas, _Lista.sinAsignar, _Lista.todas];
    final elegida = _lista ?? listas.first;
    final todas = <_Tarea>[
      for (final v in flota ?? const <VehiculoConEstado>[])
        for (final p in v.pendientes)
          if (p.tareaId != null) (vehiculo: v.datos, p: p),
    ]..sort((a, b) => b.p.estado.index - a.p.estado.index);
    final deLista = todas.where((t) => elegida.incluye(t, sesion.usuarioId)).toList();
    final sistemas = {for (final t in deLista) ?t.p.sistema};
    // Un filtro que ya no tiene tareas dejaría la lista vacía sin que se vea por qué.
    final sistema = sistemas.contains(_sistema) ? _sistema : null;
    final vistas = [
      for (final t in deLista)
        if ((sistema == null || t.p.sistema == sistema) && t.vehiculo.placa.contains(_placa)) t,
    ];

    Widget pildoras(List<Widget> hijos) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: Medidas.margen, vertical: 4),
      child: Row(spacing: 8, children: hijos),
    );

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => (await ref.read(espacioProvider.future)).motor.sincronizar(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 28, Medidas.margen, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tecnico ? 'Mis tareas' : 'Tareas', style: textos.headlineLarge),
                    const BotonSync(),
                    const AvisoSesionVencida(),
                  ],
                ),
              ),
              if (!tecnico && todas.length > 8)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Medidas.margen, 0, Medidas.margen, 8),
                  child: CampoPlaca(alCambiar: (p) => setState(() => _placa = p)),
                ),
              pildoras([
                for (final l in listas)
                  Pildora(
                    '${l.nombre} ${todas.where((t) => l.incluye(t, sesion.usuarioId)).length}',
                    elegida: l == elegida,
                    alTocar: () => setState(() => _lista = l),
                  ),
              ]),
              if (!tecnico && sistemas.length > 1)
                pildoras([
                  Pildora('Todos los sistemas', elegida: sistema == null, alTocar: () => setState(() => _sistema = null)),
                  for (final s in sistemas)
                    Pildora(catalogo.sistemas[s] ?? s, elegida: s == sistema, alTocar: () => setState(() => _sistema = s)),
                ]),
              const SizedBox(height: 8),
              if (flota == null)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (vistas.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Medidas.margen),
                  child: Text(
                    _placa.isNotEmpty
                        ? 'Ninguna tarea coincide con esa placa.'
                        : elegida == _Lista.mias
                        ? 'No tiene tareas asignadas. El jefe de taller se las asigna.'
                        : 'No hay tareas en esta lista.',
                  ),
                ),
              for (final t in vistas)
                _FilaTarea(
                  t,
                  asigna: sesion.asignaTareas,
                  registra: sesion.registraTrabajos,
                  propia: t.p.asignadaA == sesion.usuarioId,
                  linea: t != vistas.last,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaTarea extends StatelessWidget {
  const _FilaTarea(this.t, {required this.asigna, required this.registra, required this.propia, required this.linea});
  final _Tarea t;
  final bool asigna;
  final bool registra;

  /// Asignada a quien la mira.
  final bool propia;
  final bool linea;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final p = t.p;
    return Fila(
      linea: linea,
      alTocar: () => context.push(registra ? '/tarea/${p.tareaId}' : '/vehiculo/${t.vehiculo.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.titulo, style: textos.titleSmall),
          Text([placa(t.vehiculo.placa), ?p.posicion].join(', '), style: textos.bodySmall),
          const SizedBox(height: 2),
          TextoEstado(p.estado, texto: p.detalle),
          if (asigna)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 12)),
                onPressed: () => asignarTarea(context, t.vehiculo, p),
                icon: Icon(p.tecnico == null ? Icons.person_add_alt : Icons.person_outline, size: 20),
                label: Text(p.tecnico == null ? 'Asignar técnico' : '${p.tecnico}, cambiar'),
              ),
            )
          else if (p.tecnico != null && !propia)
            Text('Asignada a ${p.tecnico}', style: textos.bodySmall),
        ],
      ),
    );
  }
}

Future<void> asignarTarea(BuildContext context, FlotaResult vehiculo, Pendiente p) => showModalBottomSheet<void>(
  context: context,
  // Por encima de los avisos de abajo, que taparían los botones.
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: Colores.superficie,
  builder: (_) => _ElegirTecnico(vehiculo, p),
);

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
        titulo: t == null ? 'Quitar asignación' : 'Asignar a ${t.nombre}',
        detalle: '${p.titulo}, ${placa(vehiculo.placa)}',
      );
      espacio.motor.sincronizar().ignore();
      mensajes.showSnackBar(SnackBar(content: Text(t == null ? 'La tarea quedó sin asignar' : 'Asignada a ${t.nombre}')));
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
        Padding(
          padding: const EdgeInsets.fromLTRB(Medidas.margen, 0, Medidas.margen, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('¿Quién la hace?', style: textos.headlineMedium),
              const SizedBox(height: 4),
              Text([p.titulo, placa(vehiculo.placa), ?p.posicion].join(', '), style: textos.bodySmall),
            ],
          ),
        ),
        if (tecnicos != null && tecnicos.isEmpty)
          const Padding(
            padding: EdgeInsets.all(Medidas.margen),
            child: Text('Todavía no hay técnicos en la empresa. El administrador los registra.'),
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
                          0 => 'Sin tareas',
                          1 => '1 tarea',
                          final n => '$n tareas',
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
            child: OutlinedButton(onPressed: () => _asignar(context, ref, null), child: const Text('Quitar asignación')),
          ),
      ],
    );
  }
}
