import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/theme.dart';
import '../../core/domain/plantilla.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

/// Lo que no es de un eje: motor, caja, baterías, luces.
const zonaChasis = 0;

String nombreZona(int zona, String tipo) => zona != zonaChasis
    ? tr('Eje {0}', [zona])
    : switch (tipo) {
        'remolque' => tr('Luces'),
        'bus' => tr('Motor y carrocería'),
        _ => tr('Motor, cabina y chasis'),
      };

/// El vehículo visto desde arriba. Se toca por zonas: una llanta sola es muy pequeña para acertar con guantes.
class Diagrama extends StatelessWidget {
  const Diagrama({
    required this.plantilla,
    required this.tipo,
    required this.estados,
    required this.alTocar,
    this.zona,
    this.pieza,
    this.avisada,
    super.key,
  });

  final Plantilla plantilla;

  /// tractocamion, camion, bus o remolque.
  final String tipo;
  String get unidad => tipo == 'remolque' ? 'R' : 'T';
  final Map<String, Estado> estados;
  final int? zona;

  /// Código de la pieza abierta.
  final String? pieza;

  /// Código de la pieza del aviso que se está viendo (CAM-31): se marca para que se vea qué cambió.
  final String? avisada;
  final ValueChanged<int> alTocar;

  // Del remolque se dibuja la parte de atrás, donde están los ejes; el resto es una plataforma sin piezas.
  Rect get _ventana => unidad == 'R' ? const Rect.fromLTRB(0, 672, 300, 940) : const Rect.fromLTRB(0, -8, 300, 384);

  @override
  Widget build(BuildContext context) {
    final ventana = _ventana;
    final visibles = plantilla.estadosVisibles(unidad, estados);
    final franjas = plantilla.franjas(unidad);
    Estado deZona(int z) => peor([
      for (final p in plantilla.visibles(unidad))
        if ((p.eje ?? zonaChasis) == z) visibles[p.codigo]!,
    ]);
    return LayoutBuilder(
      builder: (context, c) {
        final escala = min((c.maxWidth - 96) / ventana.width, c.maxHeight / ventana.height);
        final origen = Offset((c.maxWidth - ventana.width * escala) / 2, (c.maxHeight - ventana.height * escala) / 2);
        Widget boton(int z, double arriba, double alto, {Widget? hijo}) => Positioned(
          left: 0,
          right: 0,
          top: arriba,
          height: alto,
          child: Semantics(
            button: true,
            selected: zona == z,
            label: '${nombreZona(z, tipo)}, ${visual(deZona(z)).texto}',
            excludeSemantics: true,
            onTap: () => alTocar(z),
            child: GestureDetector(key: Key('zona-$z'), behavior: HitTestBehavior.opaque, onTap: () => alTocar(z), child: hijo),
          ),
        );
        return Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _Pintor(
                    piezas: plantilla.visibles(unidad).toList(),
                    estados: visibles,
                    tipo: tipo,
                    ventana: ventana,
                    escala: escala,
                    origen: origen,
                    resaltada: zona == null || zona == zonaChasis ? null : franjas[zona],
                    pieza: pieza,
                    avisada: avisada,
                  ),
                ),
              ),
            ),
            boton(zonaChasis, 0, c.maxHeight),
            for (final MapEntry(key: eje, value: f) in franjas.entries)
              boton(
                eje,
                origen.dy + (f.top - ventana.top) * escala,
                f.height * escala,
                hijo: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                      '$eje',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontFamily: 'SpaceGrotesk',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: zona == eje ? Colores.marca : Colores.textoSecundario,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Pintor extends CustomPainter {
  _Pintor({
    required this.piezas,
    required this.estados,
    required this.tipo,
    required this.ventana,
    required this.escala,
    required this.origen,
    required this.resaltada,
    required this.pieza,
    required this.avisada,
  });

  final List<PiezaDibujo> piezas;
  final Map<String, Estado> estados;
  final String tipo;
  final Rect ventana;
  final double escala;
  final Offset origen;
  final Rect? resaltada;
  final String? pieza;
  final String? avisada;

  final _carroceria = Paint()..color = Colores.superficie;
  final _contorno = Paint()
    ..color = Colores.lineaDibujo
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  final _estructura = Paint()..color = Colores.lineaDibujo;

  @override
  void paint(Canvas canvas, Size size) {
    if (resaltada case final f?) {
      final y = origen.dy + (f.top - ventana.top) * escala;
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, f.height * escala), Paint()..color = Colores.marca.withValues(alpha: .12));
    }
    canvas
      ..save()
      ..translate(origen.dx, origen.dy)
      ..scale(escala)
      ..translate(0, -ventana.top);
    switch (tipo) {
      case 'remolque':
        _remolque(canvas);
      case 'camion':
        _camion(canvas);
      case 'bus':
        _bus(canvas);
      default:
        _tracto(canvas);
    }
    _ejes(canvas);
    for (final p in piezas) {
      _dibujar(canvas, p);
    }
    canvas.restore();
  }

  void _tracto(Canvas canvas) {
    // Largueros, y encima la trompa y la cabina.
    for (final x in const [125.0, 170.0]) {
      canvas.drawRect(Rect.fromLTWH(x, 60, 5, 316), _estructura);
    }
    final trompa = Path()
      ..moveTo(76, 138)
      ..lineTo(76, 34)
      ..quadraticBezierTo(76, 16, 96, 14)
      ..lineTo(204, 14)
      ..quadraticBezierTo(224, 16, 224, 34)
      ..lineTo(224, 138)
      ..close();
    final cabina = RRect.fromLTRBR(66, 128, 234, 222, const Radius.circular(12));
    for (final pintura in [_carroceria, _contorno]) {
      canvas
        ..drawPath(trompa, pintura)
        ..drawRRect(cabina, pintura);
    }
  }

  /// Cabina adelante, sobre el motor, y el furgón o la estaca detrás.
  void _camion(Canvas canvas) {
    final furgon = RRect.fromLTRBR(12, 200, 288, 376, const Radius.circular(6));
    final cabina = RRect.fromLTRBAndCorners(
      66,
      14,
      234,
      178,
      topLeft: const Radius.circular(22),
      topRight: const Radius.circular(22),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    );
    canvas
      ..drawRRect(furgon, _carroceria)
      ..drawRRect(furgon, _contorno);
    for (final x in const [125.0, 170.0]) {
      canvas.drawRect(Rect.fromLTWH(x, 60, 5, 316), _estructura);
    }
    canvas
      ..drawRRect(cabina, _carroceria)
      ..drawRRect(cabina, _contorno);
  }

  void _bus(Canvas canvas) {
    final cuerpo = RRect.fromLTRBAndCorners(
      12,
      14,
      288,
      378,
      topLeft: const Radius.circular(26),
      topRight: const Radius.circular(26),
      bottomLeft: const Radius.circular(10),
      bottomRight: const Radius.circular(10),
    );
    canvas
      ..drawRRect(cuerpo, _carroceria)
      ..drawRRect(cuerpo, _contorno);
  }

  void _remolque(Canvas canvas) {
    // Corte dentado arriba: la plataforma sigue hacia adelante.
    final borde = Path()..moveTo(8, 690);
    for (var i = 0; i < 12; i++) {
      borde.lineTo(8 + (i + 1) * 284 / 12, i.isEven ? 680 : 690);
    }
    borde
      ..lineTo(292, 926)
      ..quadraticBezierTo(292, 932, 286, 932)
      ..lineTo(14, 932)
      ..quadraticBezierTo(8, 932, 8, 926)
      ..close();
    canvas
      ..drawPath(borde, _carroceria)
      ..drawPath(borde, _contorno);
    for (final x in const [125.0, 170.0]) {
      canvas.drawRect(Rect.fromLTWH(x, 692, 5, 238), _estructura);
    }
  }

  void _ejes(Canvas canvas) {
    final porEje = <int, List<Rect>>{};
    for (final p in piezas.where((p) => p.tipo == 'LLA')) {
      (porEje[p.eje!] ??= []).add(p.forma!);
    }
    for (final llantas in porEje.values) {
      final y = llantas.first.center.dy;
      canvas.drawRect(
        Rect.fromLTRB(llantas.map((r) => r.left).reduce(min) + 6, y - 3, llantas.map((r) => r.right).reduce(max) - 6, y + 3),
        _estructura,
      );
    }
  }

  void _dibujar(Canvas canvas, PiezaDibujo p) {
    final e = estados[p.codigo]!;
    final v = visual(e);
    final llanta = p.tipo == 'LLA';
    final r = RRect.fromRectAndRadius(p.forma!, Radius.circular(llanta ? 6 : 4));
    // Al día no pide atención: llanta negra con el labrado verde y el resto apenas teñido. Lo pendiente va lleno de su color.
    if (llanta || e != Estado.verde) {
      canvas.drawRRect(r, Paint()..color = e == Estado.verde ? Colores.tinta : v.borde);
    } else {
      canvas
        ..drawRRect(r, Paint()..color = v.fondo)
        ..drawRRect(
          r.deflate(.75),
          Paint()
            ..color = v.borde
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
    }
    if (llanta) {
      final labrado = Paint()
        ..color = e == Estado.verde ? Colores.labrado : Colors.white.withValues(alpha: .35)
        ..strokeWidth = 2;
      for (final dx in const [9.0, 19.0]) {
        canvas.drawLine(Offset(r.left + dx, r.top + 5), Offset(r.left + dx, r.bottom - 5), labrado);
      }
    }
    if (e != Estado.verde) _marca(canvas, p.forma!.center, e);
    if (p.codigo == avisada) {
      // Un halo suave, distinto del borde de la pieza abierta.
      canvas.drawRRect(
        r.inflate(6),
        Paint()
          ..color = Colores.marca.withValues(alpha: .35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
    }
    if (p.codigo == pieza) {
      canvas.drawRRect(
        r.inflate(3),
        Paint()
          ..color = Colores.marca
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  /// Círculo si está próxima, admiración si está vencida: se distinguen sin ver el color.
  void _marca(Canvas canvas, Offset c, Estado e) {
    final blanco = Paint()..color = Colors.white;
    if (e == Estado.amarillo) {
      canvas.drawCircle(c, 5, blanco);
    } else {
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(0, -3), width: 4.5, height: 11), const Radius.circular(2)),
          blanco,
        )
        ..drawCircle(c.translate(0, 7), 2.5, blanco);
    }
  }

  final _oscuro = temaOscuro;

  @override
  bool shouldRepaint(_Pintor o) =>
      o._oscuro != _oscuro ||
      o.escala != escala ||
      o.origen != origen ||
      o.resaltada != resaltada ||
      o.pieza != pieza ||
      o.avisada != avisada ||
      o.tipo != tipo ||
      !_iguales(o.estados);

  bool _iguales(Map<String, Estado> o) => o.length == estados.length && o.entries.every((x) => estados[x.key] == x.value);
}

/// El vehículo en pequeño, con sus ejes del color de su estado. Acompaña la placa en las listas.
class MiniVehiculo extends StatelessWidget {
  const MiniVehiculo({required this.tipo, required this.configuracion, required this.ejes, super.key});
  final String tipo;
  final String? configuracion;
  final Map<int, Estado> ejes;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: const Size(40, 60), painter: _PintorMini(tipo, configuracion, ejes)),
  );
}

class _PintorMini extends CustomPainter {
  const _PintorMini(this.tipo, this.configuracion, this.ejes);
  final String tipo;
  final String? configuracion;
  final Map<int, Estado> ejes;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..color = Colores.tinta;
    RRect barra(double x, double y, double w, double h) => RRect.fromLTRBR(x, y, x + w, y + h, const Radius.circular(2));
    switch (tipo) {
      case 'remolque' || 'bus':
        canvas.drawRRect(barra(12, 0, 16, 60), tinta);
      case 'camion':
        canvas
          ..drawRRect(barra(12, 0, 16, 18), tinta)
          ..drawRRect(barra(17, 0, 6, 60), tinta)
          ..drawRRect(barra(11, 21, 18, 39), tinta);
      default:
        canvas
          ..drawRRect(barra(12, 0, 16, 25), tinta)
          ..drawRRect(barra(17, 0, 6, 60), tinta);
    }
    final remolque = tipo == 'remolque';
    final sencillas = configuracion?.endsWith('S') ?? false;
    final alturas = configuracion == 'S3'
        ? const {1: 18.0, 2: 32.0, 3: 46.0}
        : remolque
        ? const {1: 32.0, 2: 46.0}
        : tipo == 'tractocamion' || (configuracion?.contains('3') ?? false)
        ? const {1: 6.0, 2: 32.0, 3: 46.0}
        : const {1: 6.0, 2: 40.0};
    for (final MapEntry(key: eje, value: y) in alturas.entries) {
      final e = ejes[eje] ?? Estado.verde;
      final color = Paint()..color = e == Estado.verde ? Colores.tinta : visual(e).borde;
      final doble = remolque || (eje > 1 && !sencillas && !(tipo == 'bus' && eje == 3));
      canvas.drawRect(Rect.fromLTWH(6, y + 5, 28, 2), tinta);
      for (final x in doble ? const [0.0, 5.0, 31.0, 36.0] : const [3.0, 33.0]) {
        canvas.drawRRect(barra(x, y, 4, 12), color);
      }
    }
  }

  @override
  bool shouldRepaint(_PintorMini o) => true;
}
