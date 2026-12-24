import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/catalogo_referencia.dart';
import '../registros/formulario.dart';

/// La lista predeterminada de repuestos para una posición. Elegir uno llena la marca y la referencia; siempre se puede escribir otro.
class SugerenciasRepuesto extends ConsumerStatefulWidget {
  const SugerenciasRepuesto({required this.tipo, required this.marca, required this.alElegir, super.key});
  final String? tipo;

  /// Lo que hay escrito en la marca: con eso se filtra.
  final String marca;
  final ValueChanged<RepuestoConocido> alElegir;

  @override
  ConsumerState<SugerenciasRepuesto> createState() => _SugerenciasRepuestoState();
}

class _SugerenciasRepuestoState extends ConsumerState<SugerenciasRepuesto> {
  bool _todos = false;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final escrito = widget.marca.trim().toLowerCase();
    final suyos = [
      for (final r in ref.watch(repuestosConocidosProvider).value ?? const <RepuestoConocido>[])
        if (r.tipo == widget.tipo) r,
    ];
    if (suyos.isEmpty) return const SizedBox.shrink();
    final deMarca = suyos.where((r) => r.marca.toLowerCase().contains(escrito)).toList();
    final vistos = deMarca.isEmpty ? suyos : deMarca;
    final conReferencia = vistos.where((r) => r.referencia != null).toList();
    final marcas = {for (final r in vistos) r.marca: r};
    return Campo(
      'Repuestos conocidos',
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
                          if (r.para != null) Text(r.para!, style: textos.bodySmall),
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
              child: Text('Ver los ${conReferencia.length}'),
            ),
          const SizedBox(height: 4),
          Opciones<String>(
            opciones: {for (final m in marcas.keys) m: m},
            elegida: marcas.keys.where((m) => m.toLowerCase() == escrito).firstOrNull,
            alElegir: (m) => widget.alElegir(RepuestoConocido(widget.tipo!, m, null, null)),
          ),
          const SizedBox(height: 8),
          Text('Confirme la referencia con el motor o el VIN antes de comprar.', style: textos.bodySmall),
        ],
      ),
    );
  }
}
