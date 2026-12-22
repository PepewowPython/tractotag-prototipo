import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Símbolo y nombre. Las medidas son las de diseno/logo/simbolo.svg, sobre un cuadro de 96.
class Logo extends StatelessWidget {
  const Logo({this.negativo = false, super.key});

  /// Sobre fondo oscuro.
  final bool negativo;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Tractotag',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size.square(36),
          painter: Simbolo(negativo: negativo),
        ),
        const SizedBox(width: 10),
        Text(
          'tractotag',
          style: TextStyle(
            fontFamily: 'SpaceGrotesk',
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: negativo ? Colors.white : Colores.tinta,
          ),
        ),
      ],
    ),
  );
}

class Simbolo extends CustomPainter {
  const Simbolo({this.negativo = false, this.cuerpo});
  final bool negativo;

  /// Color de lo que no es la llanta marcada, si no es el normal.
  final Color? cuerpo;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 96);
    RRect barra(double x, double ancho, double alto) => RRect.fromLTRBR(x, 8, x + ancho, 8 + alto, const Radius.circular(4));
    final tinta = Paint()..color = cuerpo ?? (negativo ? Colors.white : Colores.tinta);
    for (final (x, ancho, alto) in const [(20.0, 14.0, 32.0), (62.0, 14.0, 32.0), (80.0, 14.0, 32.0), (38.0, 20.0, 80.0)]) {
      canvas.drawRRect(barra(x, ancho, alto), tinta);
    }
    final placa = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(barra(2, 14, 32))
      ..addOval(Rect.fromCircle(center: const Offset(9, 16), radius: 3.5));
    canvas.drawPath(placa, Paint()..color = negativo ? Colores.marcaClara : Colores.marca);
  }

  @override
  bool shouldRepaint(Simbolo old) => old.negativo != negativo || old.cuerpo != cuerpo;
}
