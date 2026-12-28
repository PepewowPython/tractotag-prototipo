import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/idioma.dart';

const _maximo = 5;

/// Fotos de un registro que se está llenando. Todavía no se guardan: van junto con el registro.
class CampoFotos extends ConsumerStatefulWidget {
  const CampoFotos({required this.fotos, required this.alCambiar, super.key});
  final List<FotoTomada> fotos;
  final ValueChanged<List<FotoTomada>> alCambiar;

  @override
  ConsumerState<CampoFotos> createState() => _CampoFotosState();
}

class _CampoFotosState extends ConsumerState<CampoFotos> {
  bool _tomando = false;

  Future<void> _tomar() async {
    setState(() => _tomando = true);
    FotoTomada? f;
    var fallo = false;
    try {
      f = await ref.read(camaraProvider).tomar();
    } on Exception catch (e) {
      debugPrint('Cámara: $e');
      fallo = true;
    }
    if (!mounted) return;
    setState(() => _tomando = false);
    if (f != null) widget.alCambiar([...widget.fotos, f]);
    if (fallo) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('No se pudo tomar la foto. Revise que la cámara funcione e intente de nuevo.'))));
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (i, f) in widget.fotos.indexed)
        SizedBox.square(
          dimension: 104,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Medidas.radioCampo),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(f.jpeg, fit: BoxFit.cover, cacheWidth: 312, semanticLabel: tr('Foto {0}', [i + 1])),
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    tooltip: tr('Quitar foto {0}', [i + 1]),
                    onPressed: () => widget.alCambiar([...widget.fotos]..removeAt(i)),
                    icon: DecoratedBox(
                      decoration: BoxDecoration(color: Colores.tinta, shape: BoxShape.circle),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(Icons.close, size: 18, color: Colores.sobreTinta),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      if (widget.fotos.length < _maximo)
        Material(
          color: Colores.seleccion,
          borderRadius: BorderRadius.circular(Medidas.radioCampo),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('tomar-foto'),
            onTap: _tomando ? null : _tomar,
            child: ConstrainedBox(
              // Sin fotos ocupa todo el ancho; después queda al lado de las que ya hay.
              constraints: BoxConstraints(minHeight: 104, minWidth: widget.fotos.isEmpty ? double.infinity : 104),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_tomando)
                      const SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 3))
                    else
                      const Icon(Icons.photo_camera_outlined, size: 28),
                    const SizedBox(height: 6),
                    Text(widget.fotos.isEmpty ? tr('Tomar foto') : tr('Otra foto'), style: Theme.of(context).textTheme.titleSmall),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
