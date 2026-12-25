import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../cuenta/pantalla_plan.dart';

/// Enganchar, cambiar o soltar el remolque de un tracto (RF-02).
Future<void> cambiarRemolque(BuildContext context, FlotaResult tracto) async {
  if (!puedeRegistrar(context)) return;
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colores.superficie,
    builder: (_) => _ElegirRemolque(tracto),
  );
}

class _ElegirRemolque extends ConsumerStatefulWidget {
  const _ElegirRemolque(this.tracto);
  final FlotaResult tracto;

  @override
  ConsumerState<_ElegirRemolque> createState() => _ElegirRemolqueState();
}

class _ElegirRemolqueState extends ConsumerState<_ElegirRemolque> {
  FlotaResult get tracto => widget.tracto;
  bool _guardando = false;

  Future<void> _cambiar(List<EnganchesResult> abiertos, FlotaResult? remolque) async {
    if (_guardando) return;
    _guardando = true;
    final mensajes = ScaffoldMessenger.of(context);
    final hoja = Navigator.of(context);
    final espacio = await ref.read(espacioProvider.future);
    final ahora = DateTime.now().toUtc().toIso8601String();
    await espacio.base.guardar(
      [
        // Primero se sueltan los dos: un tracto lleva un solo remolque y un remolque va con un solo tracto.
        for (final e in abiertos)
          if (e.tractoId == tracto.id || e.remolqueId == remolque?.id) CambioLocal('acoples', 'cerrar', e.id, {'hasta': ahora}),
        if (remolque != null)
          CambioLocal('acoples', 'insert', nuevoId(), {'tracto_id': tracto.id, 'remolque_id': remolque.id, 'desde': ahora}),
      ],
      titulo: remolque == null ? tr('Soltar remolque') : tr('Enganchar {0}', [placa(remolque.placa)]),
      detalle: placa(tracto.placa),
    );
    espacio.motor.sincronizar().ignore();
    mensajes.showSnackBar(
      SnackBar(
        content: Text(
          remolque == null ? tr('{0} quedó sin remolque', [placa(tracto.placa)]) : tr('Enganchado {0}', [placa(remolque.placa)]),
        ),
      ),
    );
    if (hoja.mounted) hoja.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final abiertos = ref.watch(enganchesProvider).value;
    final remolques = [
      for (final v in ref.watch(flotaProvider).value ?? const [])
        if (v.datos.tipo == 'remolque') v.datos,
    ];
    if (abiertos == null) return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
    final actual = abiertos.where((e) => e.tractoId == tracto.id).firstOrNull;
    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Medidas.margen, 0, Medidas.margen, 8),
          child: Text(tr('Remolque de {0}', [placa(tracto.placa)]), style: textos.headlineMedium),
        ),
        if (remolques.isEmpty)
          Padding(
            padding: EdgeInsets.all(Medidas.margen),
            child: Text(tr('No hay remolques registrados. El jefe de taller o el administrador los registra en Flota.')),
          ),
        for (final r in remolques)
          Fila(
            alTocar: r.id == actual?.remolqueId ? null : () => _cambiar(abiertos, r),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(placa(r.placa), style: textos.titleSmall),
                      Text(switch (abiertos.where((e) => e.remolqueId == r.id).firstOrNull) {
                        null => tr('Libre'),
                        final e when e.tractoId == tracto.id => tr('Enganchado aquí'),
                        final e => tr('Hoy va con {0}. Si lo elige, se suelta de allí.', [placa(e.tracto)]),
                      }, style: textos.bodySmall),
                    ],
                  ),
                ),
                if (r.id == actual?.remolqueId) const Icon(Icons.check),
              ],
            ),
          ),
        if (actual != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 16, Medidas.margen, 0),
            child: OutlinedButton(onPressed: () => _cambiar(abiertos, null), child: Text(tr('Soltar remolque'))),
          ),
      ],
    );
  }
}
