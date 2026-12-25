import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/catalogo_referencia.dart';
import '../../core/domain/ficha_tecnica.dart';
import '../../core/domain/vencimientos.dart';
import '../registros/formulario.dart';
import '../../core/idioma.dart';

/// La lista predeterminada de repuestos para una posición. Elegir uno llena la marca y la referencia; siempre se puede escribir otro.
class SugerenciasRepuesto extends ConsumerStatefulWidget {
  const SugerenciasRepuesto({required this.tipo, required this.marca, required this.alElegir, this.vehiculo, super.key});
  final String? tipo;

  /// Lo que hay escrito en la marca: con eso se filtra.
  final String marca;
  final ValueChanged<RepuestoConocido> alElegir;

  /// Si se conoce, primero sale lo que le sirve y se esconde lo que no.
  final Equipo? vehiculo;

  @override
  ConsumerState<SugerenciasRepuesto> createState() => _SugerenciasRepuestoState();
}

class _SugerenciasRepuestoState extends ConsumerState<SugerenciasRepuesto> {
  bool _todos = false;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final v = widget.vehiculo;
    final escrito = widget.marca.trim().toLowerCase();
    final suyos = [
      for (final r in ref.watch(repuestosConocidosProvider).value ?? const <RepuestoConocido>[])
        if (r.tipo == widget.tipo && (v == null || sirve(r, v) != Sirve.no)) r,
    ];
    if (suyos.isEmpty) return const SizedBox.shrink();
    final deMarca = suyos.where((r) => r.marca.toLowerCase().contains(escrito)).toList();
    final vistos = deMarca.isEmpty ? suyos : deMarca;
    bool leSirve(RepuestoConocido r) => v != null && sirve(r, v) == Sirve.si;
    final conReferencia = [
      ...vistos.where((r) => r.referencia != null && leSirve(r)),
      ...vistos.where((r) => r.referencia != null && !leSirve(r)),
    ];
    final marcas = {for (final r in vistos) r.marca: r};
    return Campo(
      tr('Repuestos conocidos'),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in _todos ? conReferencia : conReferencia.take(3))
            InkWell(
              onTap: () => widget.alElegir(r),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Medidas.tactil),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${r.marca} ${r.referencia}', style: textos.titleSmall),
                          if (r.para != null) Text(trDato(r.para!), style: textos.bodySmall),
                          if (leSirve(r)) TextoEstado(Estado.verde, texto: tr('Para este vehículo')),
                        ],
                      ),
                    ),
                    const Icon(Icons.add, size: 20),
                  ],
                ),
              ),
            ),
          if (!_todos && conReferencia.length > 3)
            TextButton(
              style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 12)),
              onPressed: () => setState(() => _todos = true),
              child: Text(tr('Ver los {0}', [conReferencia.length])),
            ),
          const SizedBox(height: 4),
          Opciones<String>(
            opciones: {for (final m in marcas.keys) m: m},
            elegida: marcas.keys.where((m) => m.toLowerCase() == escrito).firstOrNull,
            alElegir: (m) => widget.alElegir(RepuestoConocido(widget.tipo!, m, null, null)),
          ),
          const SizedBox(height: 8),
          Text(tr('Confirme la referencia con el motor o el VIN antes de comprar.'), style: textos.bodySmall),
        ],
      ),
    );
  }
}
