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
import 'acciones_tarea.dart';
import '../../core/idioma.dart';

typedef _Tarea = ({FlotaResult vehiculo, Pendiente p});

enum _Lista {
  mias('Mías'),
  sinAsignar('Sin asignar'),
  vencidas('Vencidas'),
  proximas('Próximas'),
  todas('Todas');

  const _Lista(this._nombre);
  final String _nombre;
  String get nombre => tr(_nombre);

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
                    Row(
                      children: [
                        Expanded(child: Text(tecnico ? tr('Mis tareas') : tr('Tareas'), style: textos.headlineLarge)),
                        if (sesion.gestionaTareas)
                          IconButton.filled(
                            tooltip: tr('Crear tarea'),
                            style: IconButton.styleFrom(backgroundColor: Colores.tinta, foregroundColor: Colores.sobreTinta),
                            constraints: const BoxConstraints.tightFor(width: Medidas.tactil, height: Medidas.tactil),
                            onPressed: () => context.push('/tarea-nueva'),
                            icon: const Icon(Icons.add),
                          ),
                      ],
                    ),
                    const BotonSync(),
                    const AvisoSesionVencida(),
                  ],
                ),
              ),
              if (!tecnico && (todas.length > 8 || _placa.isNotEmpty))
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
                  Pildora(tr('Todos los sistemas'), elegida: sistema == null, alTocar: () => setState(() => _sistema = null)),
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
                        ? tr('Ninguna tarea coincide con esa placa.')
                        : elegida == _Lista.mias
                        ? tr('No tiene tareas asignadas. El jefe de taller se las asigna.')
                        : tr('No hay tareas en esta lista.'),
                  ),
                ),
              for (final t in vistas) _FilaTarea(t, registra: sesion.registraTrabajos, linea: t != vistas.last),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaTarea extends StatelessWidget {
  const _FilaTarea(this.t, {required this.registra, required this.linea});
  final _Tarea t;
  final bool registra;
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
          Text(trDato(p.titulo), style: textos.titleSmall),
          Text([placa(t.vehiculo.placa), if (p.posicion case final x?) trDato(x)].join(', '), style: textos.bodySmall),
          const SizedBox(height: 2),
          TextoEstado(p.estado, texto: p.detalle),
          AccionesTarea(t.vehiculo, p),
        ],
      ),
    );
  }
}
