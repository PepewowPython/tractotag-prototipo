import 'package:material_ui/material_ui.dart';

import '../../core/db/base_local.dart';
import 'campo_fotos.dart';
import 'formulario.dart';

/// Lo que falta para guardar un resultado, o null si está completo.
String? faltaEnResultado(String resultado, String notas, List<FotoTomada> fotos) => switch (resultado) {
  'aprobado' => null,
  'observacion' => notas.isEmpty ? 'Escriba qué observó.' : null,
  _ when notas.isEmpty => 'Escriba por qué no pasó.',
  // RN-08: el servidor tampoco lo acepta sin foto.
  _ => fotos.isEmpty ? 'Tome al menos una foto de lo que no pasó.' : null,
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
    'Resultado',
    Opciones(
      opciones: const {'aprobado': 'Aprobado', 'observacion': 'Observación', 'rechazado': 'Rechazado'},
      elegida: resultado,
      alElegir: alResultado,
    ),
  ),
  if (resultado != 'aprobado')
    Campo(
      resultado == 'rechazado' ? 'Por qué no pasó' : 'Qué observó',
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
  Campo(resultado == 'rechazado' ? 'Fotos (al menos una)' : 'Fotos (opcional)', CampoFotos(fotos: fotos, alCambiar: alFotos)),
];
