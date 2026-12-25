import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

/// El administrador decide si el desgaste de sus repuestos entra en promedios que Tractotag puede vender (RF-29, ADR 020).
class PantallaDatosDesgaste extends ConsumerStatefulWidget {
  const PantallaDatosDesgaste({super.key});

  @override
  ConsumerState<PantallaDatosDesgaste> createState() => _PantallaDatosDesgasteState();
}

class _PantallaDatosDesgasteState extends ConsumerState<PantallaDatosDesgaste> {
  bool _guardando = false;
  String? _error;

  Future<void> _cambiar(bool comparte) async {
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await intentar(() => ref.read(enLineaProvider).compartirDesgaste(comparte));
    if (error == null) await (await ref.read(espacioProvider.future)).motor.sincronizar();
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final comparte = ref.watch(comparteDesgasteProvider).value;
    Widget parrafo(String titulo, String texto) => Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: textos.titleSmall),
          const SizedBox(height: 4),
          Text(texto, style: textos.bodyMedium),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: comparte == null
          ? null
          : BarraAccion(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_error != null) ...[Aviso(_error!, icono: Icons.error_outline, estado: Estado.rojo), const SizedBox(height: 12)],
                  if (comparte)
                    OutlinedButton(onPressed: _guardando ? null : () => _cambiar(false), child: Text(tr('Dejar de compartir')))
                  else
                    FilledButton(onPressed: _guardando ? null : () => _cambiar(true), child: Text(tr('Compartir promedios'))),
                ],
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 24),
        children: [
          Text(tr('Datos de desgaste'), style: textos.headlineLarge),
          const SizedBox(height: 6),
          Text(comparte ?? false ? tr('Su empresa comparte promedios.') : tr('Su empresa no comparte nada.'), style: textos.bodyMedium),
          parrafo(
            tr('Para qué'),
            tr('Saber cuánto dura cada marca les sirve a talleres, aseguradoras y fabricantes. Tractotag podría vender esos promedios.'),
          ),
          parrafo(
            tr('Qué se comparte'),
            tr(
              'Clase de repuesto, marca, referencia, suspensión del vehículo y kilómetros que duró. Siempre como promedio de al menos 5 empresas y 30 repuestos.',
            ),
          ),
          parrafo(tr('Qué no se comparte'), tr('Su empresa, placas, personas, precios, proveedores ni fotos.')),
          parrafo(
            tr('Si cambia de opinión'),
            tr(
              'Puede dejar de compartir cuando quiera. Sus datos salen desde la siguiente consulta; lo que ya se entregó no se puede recoger.',
            ),
          ),
          parrafo(tr('Su decisión no cambia el servicio'), tr('La app funciona igual si no comparte. Hoy no se vende nada.')),
        ],
      ),
    );
  }
}
