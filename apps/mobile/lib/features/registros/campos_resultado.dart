import 'package:material_ui/material_ui.dart';

import '../../core/db/base_local.dart';
import 'campo_fotos.dart';
import 'formulario.dart';
import '../../core/idioma.dart';

/// Lo que falta para guardar un resultado, o null si está completo.
String? faltaEnResultado(String resultado, String notas, List<FotoTomada> fotos) => switch (resultado) {
  'aprobado' => null,
  'observacion' => notas.isEmpty ? tr('Escriba qué observó.') : null,
  _ when notas.isEmpty => tr('Escriba por qué no pasó.'),
  // RN-08: el servidor tampoco lo acepta sin foto.
  _ => fotos.isEmpty ? tr('Tome al menos una foto de lo que no pasó.') : null,
};

/// Resultado, notas y fotos: lo mismo en una tarea que en una inspección.
List<Widget> camposResultado(
  BuildContext context, {
  required String resultado,
  required TextEditingController notas,
  required List<FotoTomada> fotos,
  required void Function(String) alResultado,
  required void Function(List<FotoTomada>) alFotos,
  required void Function() alEscribir,
}) => [
  Campo(
    tr('Resultado'),
    Opciones(
      opciones: {'aprobado': tr('Aprobado'), 'observacion': tr('Observación'), 'rechazado': tr('Rechazado')},
      elegida: resultado,
      alElegir: alResultado,
    ),
  ),
  if (resultado != 'aprobado')
    Campo(
      resultado == 'rechazado' ? tr('Por qué no pasó') : tr('Qué observó'),
      TextField(
        key: const Key('notas'),
        controller: notas,
        minLines: 2,
        maxLines: 5,
        maxLength: 500,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => alEscribir(),
      ),
    ),
  Campo(resultado == 'rechazado' ? tr('Fotos (al menos una)') : tr('Fotos (opcional)'), CampoFotos(fotos: fotos, alCambiar: alFotos)),
];
