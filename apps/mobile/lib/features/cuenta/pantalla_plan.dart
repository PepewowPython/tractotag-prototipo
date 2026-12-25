import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/cuenta.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../piezas/costos.dart';

/// Los conceptos llegan del servidor en español (tt.cobro_del_mes).
Map<String, String> get _conceptos => {
  'Plan individual, mes': tr('Plan individual, mes'),
  'Plan individual, días del mes anterior': tr('Plan individual, días del mes anterior'),
  'Vehículos con motor, mes': tr('Vehículos con motor, mes'),
  'Remolques, mes': tr('Remolques, mes'),
  'Vehículos con motor, año': tr('Vehículos con motor, año'),
  'Remolques, año': tr('Remolques, año'),
  'Vehículos con motor agregados, hasta renovar': tr('Vehículos con motor agregados, hasta renovar'),
  'Remolques agregados, hasta renovar': tr('Remolques agregados, hasta renovar'),
  'Vehículos con motor, días del mes anterior': tr('Vehículos con motor, días del mes anterior'),
  'Remolques, días del mes anterior': tr('Remolques, días del mes anterior'),
};

Map<String, String> get _medios => {'transferencia': tr('Transferencia'), 'pse': 'PSE', 'otro': tr('Otro medio')};

/// Plan, cobros y pagos (RF-44). Solo informa: aquí no se paga ni se piden datos bancarios.
class PantallaPlan extends ConsumerWidget {
  const PantallaPlan({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final lectura = ref.watch(cuentaProvider);
    final c = lectura.value;
    if (c == null || !c.veValores) {
      return SinDatos(lectura.isLoading ? null : tr('Para ver el plan y los pagos necesita señal.'));
    }
    final individual = ref.watch(sesionProvider)?.individual ?? false;
    Widget titulo(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(Medidas.margen, 24, Medidas.margen, 4),
      child: Text(t, style: textos.titleMedium),
    );
    Widget renglon(String nombre, String detalle, int valor) => Fila(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nombre, style: textos.titleSmall),
          const SizedBox(height: 2),
          Wrap(
            spacing: 12,
            children: [
              Text(pesos(valor), style: textos.bodyMedium),
              Text(detalle, style: textos.bodySmall),
            ],
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(cuentaProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Plan y pagos'), style: textos.headlineLarge),
                  const SizedBox(height: 6),
                  Text(
                    individual
                        ? tr('Plan individual')
                        : c.anoHasta == null
                        ? tr('Plan empresarial, pago mensual')
                        : tr('Plan empresarial, pagado por año hasta el {0}', [fechaCorta(c.anoHasta!)]),
                    style: textos.bodyMedium,
                  ),
                  const SizedBox(height: Medidas.separacion),
                  switch (c.estado) {
                    EstadoPago.prueba => Aviso(
                      tr('Prueba gratis hasta el {0}. El primer pago es el {1}.', [fechaCorta(c.pruebaHasta!), fechaCorta(c.primerCobro!)]),
                    ),
                    // Terminó la prueba y todavía no llega el día 1.
                    EstadoPago.alDia when c.cobros.isEmpty => Aviso(
                      tr('La prueba terminó. El primer pago es el {0}.', [fechaCorta(c.primerCobro!)]),
                    ),
                    EstadoPago.alDia => Aviso(tr('Está al día.'), icono: Icons.check_circle_outline, estado: Estado.verde),
                    EstadoPago.porPagar => Aviso(
                      tr('Debe {0}, más IVA, si aplica. Puede pagar hasta el {1}.', [pesos(c.debe!), fechaCorta(c.pagarHasta!)]),
                      icono: Icons.schedule,
                      estado: Estado.amarillo,
                    ),
                    EstadoPago.limitada => Aviso(
                      tr('Debe {0}, más IVA, si aplica. El plazo venció el {1} y no se puede registrar.', [
                        pesos(c.debe!),
                        fechaCorta(c.pagarHasta!),
                      ]),
                      icono: Icons.lock_outline,
                      estado: Estado.rojo,
                    ),
                  },
                  if (c.debe! > 0) ...[
                    const SizedBox(height: 12),
                    Text(
                      tr(
                        'Pague por transferencia o PSE con los datos de su factura. La app se actualiza cuando Tractotag confirme el pago.',
                      ),
                      style: textos.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
            for (final x in c.cobros.take(3)) ...[
              titulo(tr('Cobro del {0}: {1}', [fechaCorta(x.mes), pesos(x.valor)])),
              for (final l in x.lineas)
                renglon(
                  _conceptos[l.concepto] ?? l.concepto,
                  l.concepto.endsWith('días del mes anterior')
                      ? tr('Días: {0}, a {1} el mes', [l.cantidad, pesos(l.precio)])
                      : '${l.cantidad} x ${pesos(l.precio)}',
                  l.valor,
                ),
            ],
            if (c.pagos.isNotEmpty) titulo(tr('Pagos recibidos')),
            for (final p in c.pagos)
              renglon(fechaCorta(p.recibido), '${_medios[p.medio] ?? p.medio}, ${tr('referencia {0}', [p.referencia])}', p.valor),
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 20, Medidas.margen, 0),
              child: Text(tr('Valores en pesos colombianos, más IVA, si aplica.'), style: textos.bodySmall),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lo que ve quien intenta registrar con la cuenta limitada.
class PantallaLimitada extends ConsumerWidget {
  const PantallaLimitada({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(),
    body: ListView(padding: const EdgeInsets.all(Medidas.margen), children: const [AvisoPago(corto: false)]),
  );
}

/// Avisa a todos que la cuenta está limitada, y a quien paga, que se acerca un pago.
class AvisoPago extends ConsumerWidget {
  const AvisoPago({this.corto = true, super.key});
  final bool corto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(cuentaProvider).value;
    if (c == null) return const SizedBox.shrink();
    final (texto, estado) = switch (c.estado) {
      EstadoPago.limitada => (
        [
          tr('La cuenta tiene un pago pendiente. Puede ver y descargar todo, pero no registrar.'),
          if (!c.veValores) tr('Avísele al administrador.'),
          if (!corto) tr('Lo que ya guardó en este celular no se pierde: se envía cuando se confirme el pago.'),
        ].join(' '),
        Estado.rojo,
      ),
      EstadoPago.porPagar when c.veValores => (
        tr('Tiene un pago pendiente. Puede hacerlo hasta el {0}.', [fechaCorta(c.pagarHasta!)]),
        Estado.amarillo,
      ),
      EstadoPago.prueba when c.veValores && c.pruebaHasta!.difference(DateTime.now()).inDays < 7 => (
        tr('La prueba gratis termina el {0}.', [fechaCorta(c.pruebaHasta!)]),
        null,
      ),
      _ => (null, null),
    };
    if (texto == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Medidas.separacion),
      child: Aviso(
        texto,
        icono: c.limitada ? Icons.lock_outline : Icons.schedule,
        estado: estado,
        accion: c.veValores ? TextButton(onPressed: () => context.push('/plan'), child: Text(tr('Ver plan y pagos'))) : null,
      ),
    );
  }
}

/// Antes de abrir una hoja para registrar. Con la cuenta limitada explica por qué no se puede y devuelve false.
bool puedeRegistrar(BuildContext context) {
  if (!(ProviderScope.containerOf(context, listen: false).read(cuentaProvider).value?.limitada ?? false)) return true;
  context.push('/limitada');
  return false;
}
