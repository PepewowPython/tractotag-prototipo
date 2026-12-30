import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/idioma.dart';
import '../../core/domain/vencimientos.dart';
import '../registros/formulario.dart';

/// Guarda en el celular, dice que quedó y trata de enviarlo.
Future<void> guardarYAvisar(
  BuildContext context,
  WidgetRef ref,
  List<CambioLocal> cambios, {
  required String titulo,
  required String detalle,
  required String aviso,
  List<CambioLocal> soloAqui = const [],
}) async {
  final mensajes = ScaffoldMessenger.of(context);
  final espacio = await ref.read(espacioProvider.future);
  await espacio.base.guardar(cambios, titulo: titulo, detalle: detalle, soloAqui: soloAqui);
  espacio.motor.sincronizar().ignore();
  mensajes.showSnackBar(SnackBar(content: Text(aviso)));
}

/// Título grande de una pantalla con lista, y debajo lo que haga falta.
class Encabezado extends StatelessWidget {
  const Encabezado(this.titulo, {this.detalle, this.hijos = const [], super.key});
  final String titulo;
  final String? detalle;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: textos.headlineLarge),
          if (detalle != null) ...[const SizedBox(height: 6), Text(detalle!, style: textos.bodySmall)],
          ...hijos,
        ],
      ),
    );
  }
}

/// Un dato con su valor a la derecha y, si hace falta, un estado debajo.
class FilaValor extends StatelessWidget {
  const FilaValor(this.titulo, {this.detalles = const [], this.valor, this.estado, this.alTocar, this.linea = true, super.key});
  final String titulo;
  final List<String> detalles;
  final String? valor;
  final (Estado, String)? estado;
  final VoidCallback? alTocar;
  final bool linea;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Fila(
      linea: linea,
      alTocar: alTocar,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: textos.titleSmall),
                for (final d in detalles) Text(d, style: textos.bodySmall),
                if (estado case (final e, final texto)?) TextoEstado(e, texto: texto),
              ],
            ),
          ),
          if (valor != null) ...[const SizedBox(width: 12), Text(valor!, style: textos.titleSmall)],
          if (alTocar != null) const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

/// Un campo de texto corriente dentro de un formulario.
Widget campoTexto(
  String nombre,
  String clave,
  TextEditingController control, {
  required VoidCallback alCambiar,
  bool pesos = false,
  bool numero = false,
  int maximo = 80,
  String? ayuda,
}) => Campo(
  nombre,
  TextField(
    key: Key(clave),
    controller: control,
    keyboardType: pesos || numero ? TextInputType.number : null,
    textCapitalization: TextCapitalization.sentences,
    inputFormatters: [
      if (pesos || numero) ...[FilteringTextInputFormatter.digitsOnly, FilteringTextInputFormatter.deny(RegExp('^0'))],
      LengthLimitingTextInputFormatter(pesos ? 9 : maximo),
    ],
    onChanged: (_) => alCambiar(),
    decoration: InputDecoration(prefixText: pesos ? '\$ ' : null, helperText: ayuda, helperMaxLines: 3),
  ),
);

class BotonFecha extends StatelessWidget {
  const BotonFecha(this.fecha, {required this.alElegir, required this.desde, required this.hasta, super.key});
  final DateTime? fecha;
  final DateTime desde;
  final DateTime hasta;
  final ValueChanged<DateTime> alElegir;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(Medidas.tactil)),
    onPressed: () async {
      final hoy = DateTime.now();
      final f = await showDatePicker(
        context: context,
        initialDate: fecha ?? (hoy.isAfter(hasta) ? hasta : hoy),
        firstDate: desde,
        lastDate: hasta,
      );
      if (f != null) alElegir(f);
    },
    child: Text(fecha == null ? tr('Elegir fecha') : fechaCorta(fecha!)),
  );
}

String dia(DateTime f) => f.toIso8601String().substring(0, 10);

/// Pide un texto obligatorio, como un motivo. null si la persona se arrepiente.
Future<String?> pedirTexto(BuildContext context, {required String titulo, required String detalle, required String accion}) =>
    showDialog<String>(context: context, builder: (_) => _PedirTexto(titulo, detalle, accion));

class _PedirTexto extends StatefulWidget {
  const _PedirTexto(this.titulo, this.detalle, this.accion);
  final String titulo;
  final String detalle;
  final String accion;

  @override
  State<_PedirTexto> createState() => _PedirTextoState();
}

class _PedirTextoState extends State<_PedirTexto> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.titulo, style: Theme.of(context).textTheme.titleLarge),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.detalle),
        const SizedBox(height: 12),
        TextField(
          key: const Key('texto'),
          controller: _texto,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [LengthLimitingTextInputFormatter(120)],
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Volver'))),
      TextButton(
        onPressed: _texto.text.trim().isEmpty ? null : () => Navigator.pop(context, _texto.text.trim()),
        child: Text(widget.accion),
      ),
    ],
  );
}

/// Elegir un vehículo por su placa, o ninguno.
class ElegirVehiculo extends ConsumerWidget {
  const ElegirVehiculo({required this.elegido, required this.alElegir, required this.ninguno, super.key});
  final String? elegido;
  final ValueChanged<String?> alElegir;

  /// Cómo se llama no elegir ninguno: "Para bodega", "Toda la flota".
  final String ninguno;

  @override
  Widget build(BuildContext context, WidgetRef ref) => DropdownButtonFormField<String?>(
    key: const Key('vehiculo'),
    initialValue: elegido,
    isExpanded: true,
    items: [
      DropdownMenuItem(child: Text(ninguno)),
      for (final v in ref.watch(flotaProvider).value ?? const [])
        DropdownMenuItem(value: v.datos.id as String, child: Text(placa(v.datos.placa as String))),
    ],
    onChanged: alElegir,
  );
}
