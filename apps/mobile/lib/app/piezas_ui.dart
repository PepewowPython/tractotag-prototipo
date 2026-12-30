import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/domain/vencimientos.dart';
import '../core/sync/motor_sync.dart';
import 'proveedores.dart';
import 'theme.dart';
import '../core/idioma.dart';

EstadoMantenimiento visual(Estado e) => switch (e) {
  Estado.verde => EstadoMantenimiento.verde,
  Estado.amarillo => EstadoMantenimiento.amarillo,
  Estado.rojo => EstadoMantenimiento.rojo,
};

String contarFotos(int n) => n == 1 ? tr('1 foto') : tr('{0} fotos', [n]);

/// "hoy a las 9:05", "ayer a las 16:40", "18/12/2026 a las 8:00"
String cuando(DateTime f) {
  final ahora = DateTime.now();
  final dias = DateTime.utc(ahora.year, ahora.month, ahora.day).difference(DateTime.utc(f.year, f.month, f.day)).inDays;
  final dia = switch (dias) {
    0 => tr('hoy'),
    1 => tr('ayer'),
    _ => fechaCorta(f),
  };
  return tr('{0} a las {1}:{2}', [dia, f.hour, f.minute.toString().padLeft(2, '0')]);
}

/// Fila de una lista, de borde a borde. Las listas no llevan tarjetas: las separa una línea.
class Fila extends StatelessWidget {
  const Fila({required this.child, this.alTocar, this.linea = true, this.sangria = Medidas.margen, super.key});
  final Widget child;
  final VoidCallback? alTocar;
  final bool linea;

  /// Dónde empieza la línea, para que quede alineada con el texto y no con el ícono.
  final double sangria;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: alTocar,
    child: Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Medidas.margen, vertical: 14),
            child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: child),
          ),
        ),
        if (linea) Divider(indent: sangria),
      ],
    ),
  );
}

/// Pantalla de algo que todavía no se ha leído o que ya no existe. Sin [falta], está cargando.
class SinDatos extends StatelessWidget {
  const SinDatos(this.falta, {super.key});
  final String? falta;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: falta == null
        ? const Center(child: CircularProgressIndicator())
        : Padding(padding: const EdgeInsets.all(Medidas.margen), child: Aviso(falta!)),
  );
}

/// Abre una dirección en el navegador. Si no hay con qué, lo dice.
Future<void> abrirEnlace(BuildContext context, WidgetRef ref, String url) async {
  final mensajes = ScaffoldMessenger.of(context);
  var abierto = false;
  try {
    abierto = await ref.read(enLineaProvider).abrir(url);
  } on Exception catch (e) {
    debugPrint('Abrir enlace: $e');
  }
  if (!abierto) mensajes.showSnackBar(SnackBar(content: Text(tr('No hay una app para abrir el enlace en este celular.'))));
}

/// Estado con color, ícono y texto (nunca solo color).
class TextoEstado extends StatelessWidget {
  const TextoEstado(this.estado, {this.texto, super.key});
  final Estado estado;

  /// Si falta, el nombre del estado.
  final String? texto;

  @override
  Widget build(BuildContext context) {
    final v = visual(estado);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(v.icono, size: 17, color: v.sobreFondo),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            texto ?? v.texto,
            style: TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w600, color: v.sobreFondo),
          ),
        ),
      ],
    );
  }
}

/// Zona de abajo con la acción principal, siempre en el mismo sitio y al alcance del pulgar.
class BarraAccion extends StatelessWidget {
  const BarraAccion({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(padding: const EdgeInsets.fromLTRB(Medidas.margen, 12, Medidas.margen, 16), child: child),
  );
}

/// Buscador por placa. Avisa sin espacios y en mayúscula, como se guarda.
class CampoPlaca extends StatelessWidget {
  const CampoPlaca({required this.alCambiar, super.key});
  final ValueChanged<String> alCambiar;

  @override
  Widget build(BuildContext context) => TextField(
    key: const Key('buscar'),
    textCapitalization: TextCapitalization.characters,
    autocorrect: false,
    onChanged: (t) => alCambiar(t.replaceAll(RegExp(r'[\s-]'), '').toUpperCase()),
    decoration: InputDecoration(
      hintText: tr('Buscar por placa'),
      prefixIcon: Icon(Icons.search),
      fillColor: Colores.fondo,
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Medidas.radioCampo)), borderSide: BorderSide.none),
    ),
  );
}

/// Opción que se marca: un filtro o una respuesta.
/// Botones en una sola fila que se desliza de lado: lo que importa de la pantalla es la lista de abajo.
class FilaDeslizante extends StatelessWidget {
  const FilaDeslizante(this.hijos, {super.key});
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: Medidas.margen, vertical: 4),
    child: Row(spacing: 8, children: hijos),
  );
}

class Pildora extends StatelessWidget {
  const Pildora(this.texto, {required this.elegida, required this.alTocar, super.key});
  final String texto;
  final bool elegida;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: elegida,
    child: Material(
      color: elegida ? Colores.tinta : Colores.seleccion,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Medidas.tactil),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Center(
              widthFactor: 1,
              child: Text(
                texto,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: elegida ? Colores.sobreTinta : Colores.tinta),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Aviso en una franja: sin señal, error, sesión vencida.
class Aviso extends StatelessWidget {
  const Aviso(this.texto, {this.icono = Icons.info_outline, this.estado, this.accion, super.key});
  final String texto;
  final IconData icono;
  final Estado? estado;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final v = estado == null ? null : visual(estado!);
    final color = v?.sobreFondo ?? Colores.tintaSuave;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: v?.fondo ?? Colores.seleccion, borderRadius: BorderRadius.circular(Medidas.radioCampo)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icono, size: 20, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(texto, style: TextStyle(fontSize: 14, height: 1.4, color: color)),
              ),
            ],
          ),
          ?accion,
        ],
      ),
    );
  }
}

/// Resumen de la sincronización. Al tocarlo se ven los registros por enviar.
class BotonSync extends ConsumerWidget {
  const BotonSync({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(demoProvider) && ref.watch(senalDemoProvider)) {
      return Text(tr('Demostración, datos ficticios'), style: Theme.of(context).textTheme.bodySmall);
    }
    final motor = ref.watch(espacioProvider).value?.motor;
    if (motor == null) return const SizedBox.shrink();
    final (:porEnviar, :porCorregir, :fotos) = ref.watch(pendienteDeEnvioProvider);
    return ValueListenableBuilder<AvanceSync>(
      valueListenable: motor.avance,
      builder: (context, a, _) {
        final (icono, estado) = switch (a) {
          AvanceSync(enCurso: true) => (Icons.sync, tr('Sincronizando')),
          AvanceSync(problema: Problema.sinConexion) => (Icons.cloud_off_outlined, tr('Sin señal')),
          AvanceSync(problema: Problema.sesionVencida) => (Icons.lock_outline, tr('Sesión vencida')),
          AvanceSync(problema: Problema.cuentaLimitada) => (Icons.lock_outline, tr('Pago pendiente')),
          AvanceSync(problema: Problema.servidor) => (Icons.error_outline, tr('Error al sincronizar')),
          _ => (Icons.cloud_done_outlined, tr('Sincronizado')),
        };
        final texto = [
          if (a.enCurso || a.problema != null || porEnviar + porCorregir + fotos == 0) estado,
          if (porEnviar > 0) tr('{0} por enviar', [porEnviar]),
          if (porCorregir > 0) tr('{0} por corregir', [porCorregir]),
          if (fotos > 0) contarFotos(fotos),
        ].join(', ');
        return TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Colores.tintaSuave, padding: const EdgeInsets.symmetric(horizontal: 4)),
          onPressed: () => context.push('/por-enviar'),
          icon: Icon(icono, size: 18),
          label: Text(texto),
        );
      },
    );
  }
}

/// Aviso que invita a entrar de nuevo cuando el servidor ya no acepta la sesión.
class AvisoSesionVencida extends ConsumerWidget {
  const AvisoSesionVencida({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final motor = ref.watch(espacioProvider).value?.motor;
    if (motor == null) return const SizedBox.shrink();
    return ValueListenableBuilder<AvanceSync>(
      valueListenable: motor.avance,
      builder: (context, a, _) => a.problema != Problema.sesionVencida
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: Medidas.separacion),
              child: Aviso(
                tr('La sesión venció. Puede seguir trabajando; para enviar los registros, inicie sesión de nuevo.'),
                icono: Icons.lock_outline,
                estado: Estado.amarillo,
                accion: TextButton(onPressed: () => context.push('/login'), child: Text(tr('Iniciar sesión'))),
              ),
            ),
    );
  }
}
