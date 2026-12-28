import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/proveedores.dart';
import '../../core/idioma.dart';
import '../registros/formulario.dart';

bool pareceCorreo(String texto) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(texto.trim());

/// null si están los 6 números.
String? errorDeCodigo(String texto) => RegExp(r'^\d{6}$').hasMatch(texto) ? null : tr('Escriba los 6 números que llegaron a su correo.');

/// Los 6 números que llegan al correo (RF-46, RF-47).
class CampoCodigo extends ConsumerWidget {
  const CampoCodigo({required this.control, required this.foco, required this.alCambiar, required this.pedirOtro, super.key});
  final TextEditingController control;
  final FocusNode foco;
  final VoidCallback alCambiar;

  /// null mientras se envía algo.
  final VoidCallback? pedirOtro;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Campo(
    tr('Código'),
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('codigo'),
          controller: control,
          focusNode: foco,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          autofillHints: const [AutofillHints.oneTimeCode],
          onChanged: (_) => alCambiar(),
        ),
        const SizedBox(height: 6),
        Text(
          ref.watch(demoProvider)
              ? tr('En la demostración no se envía nada: escriba 123456.')
              : tr('Vence en 15 minutos. Si no lo ve, revise el correo no deseado.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        TextButton(onPressed: pedirOtro, child: Text(tr('Enviar otro código'))),
      ],
    ),
  );
}
