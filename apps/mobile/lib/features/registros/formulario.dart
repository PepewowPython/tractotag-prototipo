import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/theme.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

/// Cuánto se demoró un registro, para saber si toma menos de 2 minutos (RNF-03): los segundos desde que se abrió el formulario.
/// null si entretanto corrigieron la hora del celular hacia atrás.
int? segundosDesde(DateTime abierto) {
  final s = DateTime.now().difference(abierto).inSeconds;
  return s < 0 ? null : s;
}

/// Pantalla para registrar algo: título, campos y un botón fijo abajo, con el error encima de él.
class Formulario extends StatelessWidget {
  const Formulario({
    required this.titulo,
    required this.detalle,
    required this.campos,
    required this.accion,
    required this.alGuardar,
    this.error,
    super.key,
  });
  final String titulo;
  final String detalle;
  final List<Widget> campos;
  final String accion;

  /// null mientras se guarda.
  final VoidCallback? alGuardar;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: tr('Cancelar'), onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: BarraAccion(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Aviso(error!, icono: Icons.error_outline, estado: Estado.rojo),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(onPressed: alGuardar, child: Text(accion)),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: textos.headlineMedium),
            const SizedBox(height: 6),
            Text(detalle, style: textos.bodySmall),
            ...campos,
          ],
        ),
      ),
    );
  }
}

class Campo extends StatelessWidget {
  const Campo(this.nombre, this.child, {super.key});
  final String nombre;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(nombre, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        Semantics(label: nombre, child: child),
      ],
    ),
  );
}

/// Una sola respuesta entre pocas, todas a la vista.
class Opciones<T> extends StatelessWidget {
  const Opciones({required this.opciones, required this.elegida, required this.alElegir, super.key});
  final Map<T, String> opciones;
  final T? elegida;
  final ValueChanged<T> alElegir;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final MapEntry(key: valor, value: nombre) in opciones.entries)
        Pildora(nombre, elegida: valor == elegida, alTocar: () => alElegir(valor)),
    ],
  );
}
