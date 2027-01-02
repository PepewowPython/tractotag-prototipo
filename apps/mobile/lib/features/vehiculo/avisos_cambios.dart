import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

/// Más avisos de a uno ya no se alcanzan a leer: el resto se cuenta en uno solo.
const maxAvisos = 5;

/// Cuánto se ve cada aviso antes de pasar al siguiente.
const duracionAviso = Duration(seconds: 4);

/// Un mensaje pequeño sobre el dibujo (CAM-31): un registro del vehículo, o cuántos más hay. El texto se arma al mostrarlo, para que
/// salga en el idioma de ese momento.
class AvisoCambio {
  const AvisoCambio.de(CambiosDeResult this.cambio) : otros = 0, _id = null;
  const AvisoCambio.mas(this.otros, this._id) : cambio = null;
  final CambiosDeResult? cambio;
  final int otros;
  final String? _id;

  String get id => cambio?.id ?? 'mas:$_id';

  /// Código de la pieza que se marca en el dibujo mientras se ve.
  String? get dibujada => cambio?.dibujada;

  String get texto => switch (cambio) {
    null => otros == 1 ? tr('Y 1 cambio más') : tr('Y {0} cambios más', [otros]),
    final c => _texto(c).$1,
  };

  Estado get estado => cambio == null ? Estado.verde : _texto(cambio!).$2;

  String? get detalle => switch (cambio) {
    null => tr('Están en Últimos trabajos de cada pieza.'),
    final c => [?quienFue(c.quien), fechaCorta(DateTime.parse(c.realizadoEn).toLocal())].join(', '),
  };
}

(String, Estado) _texto(CambiosDeResult c) {
  final donde = c.posicion == null ? null : trDato(c.posicion!);
  final hecho = [if (c.tarea case final t?) trDato(t), ?donde].join(', ');
  return switch ((c.tipo, c.resultado)) {
    ('cambio_pieza', _) => (tr('Se cambió: {0}', [donde ?? tr('una pieza')]), Estado.verde),
    ('inspeccion', 'rechazado') => (tr('Revisado, no pasó: {0}', [hecho]), Estado.rojo),
    ('inspeccion', 'observacion') => (tr('Revisado con observación: {0}', [hecho]), Estado.amarillo),
    ('inspeccion', _) => (tr('Revisado, está bien: {0}', [hecho]), Estado.verde),
    (_, 'rechazado') => (tr('Hecho, no pasó: {0}', [hecho]), Estado.rojo),
    (_, 'observacion') => (tr('Hecho con observación: {0}', [hecho]), Estado.amarillo),
    _ => (tr('Hecho: {0}', [hecho.isEmpty ? tr('un trabajo') : hecho]), Estado.verde),
  };
}

/// De los registros del vehículo, lo más nuevo primero, qué se avisa y en qué orden: del más viejo al más nuevo.
///
/// La primera vez que se abre el vehículo en este celular solo se avisa el último, para no soltar todo el historial. Si hay más de
/// [maxAvisos] nuevos, se avisan los más recientes y un último aviso dice cuántos más hay. [yaVistos]: lo que ya se anotó como visto
/// aunque la consulta todavía no lo sepa.
List<AvisoCambio> avisosDe(List<CambiosDeResult> recientes, {required bool primeraVez, Set<String> yaVistos = const {}}) {
  final nuevos = primeraVez ? recientes.take(1).toList() : recientes.where((c) => !c.visto && !yaVistos.contains(c.id)).toList();
  return [
    for (final c in nuevos.take(maxAvisos).toList().reversed) AvisoCambio.de(c),
    if (nuevos.length > maxAvisos) AvisoCambio.mas(nuevos.length - maxAvisos, nuevos.first.id),
  ];
}

/// Los avisos de lo que cambió en el vehículo, de a uno, encima del dibujo. Avisa lo que registra la persona y lo que llega al
/// sincronizar, una sola vez en este celular. [alMarcar] recibe la pieza del aviso que se ve, o null cuando no hay ninguno.
class AvisosDeCambios extends ConsumerStatefulWidget {
  const AvisosDeCambios({required this.vehiculoId, required this.alMarcar, super.key});
  final String vehiculoId;
  final ValueChanged<String?> alMarcar;

  @override
  ConsumerState<AvisosDeCambios> createState() => _AvisosDeCambiosState();
}

class _AvisosDeCambiosState extends ConsumerState<AvisosDeCambios> {
  final _cola = <AvisoCambio>[];

  /// Lo que esta pantalla ya anotó como visto: la consulta puede llegar antes de enterarse.
  final _vistos = <String>{};
  Timer? _reloj;
  bool _revisando = false;
  List<CambiosDeResult>? _otraVez;
  String? _marcada;

  @override
  void initState() {
    super.initState();
    ref.listenManual(cambiosProvider(widget.vehiculoId), (_, ahora) {
      if (ahora.value case final l?) unawaited(_revisar(l));
    }, fireImmediately: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Si hay otra pantalla encima (la del cambio que se acaba de guardar), se espera a volver para mostrarlos.
    _programar();
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _revisar(List<CambiosDeResult> recientes) async {
    if (_revisando) {
      _otraVez = recientes;
      return;
    }
    _revisando = true;
    try {
      final base = (await ref.read(espacioProvider.future)).base;
      final marca = 'v:${widget.vehiculoId}';
      final primeraVez = await (base.select(base.cambiosVistos)..where((x) => x.id.equals(marca))).getSingleOrNull() == null;
      final avisos = avisosDe(recientes, primeraVez: primeraVez, yaVistos: _vistos);
      // Se anotan todos los nuevos, también los que no caben de a uno: ya quedaron contados en el último aviso.
      final vistos = [
        if (primeraVez) marca,
        for (final c in recientes)
          if (primeraVez || !c.visto) c.id,
      ];
      _vistos.addAll(vistos);
      await base.marcarVistos(vistos);
      if (!mounted || avisos.isEmpty) return;
      setState(() => _cola.addAll(avisos));
      _programar();
    } finally {
      _revisando = false;
      if (_otraVez case final otra?) {
        _otraVez = null;
        if (mounted) unawaited(_revisar(otra));
      }
    }
  }

  void _programar() {
    if (!mounted || _reloj != null || _cola.isEmpty || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _marcar(_cola.first.dibujada);
    _reloj = Timer(duracionAviso, _siguiente);
  }

  void _siguiente() {
    _reloj?.cancel();
    _reloj = null;
    if (!mounted) return;
    setState(() {
      if (_cola.isNotEmpty) _cola.removeAt(0);
    });
    if (_cola.isEmpty) _marcar(null);
    _programar();
  }

  void _marcar(String? codigo) {
    if (codigo == _marcada) return;
    _marcada = codigo;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.alMarcar(codigo);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Se lee aquí para que didChangeDependencies se entere cuando esta pantalla vuelve a quedar arriba.
    ModalRoute.of(context);
    final aviso = _reloj == null ? null : _cola.firstOrNull;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (hijo, animacion) => FadeTransition(
        opacity: animacion,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, -.3), end: Offset.zero).animate(animacion),
          child: hijo,
        ),
      ),
      child: aviso == null
          ? const SizedBox.shrink(key: ValueKey('sin-aviso'))
          : _Burbuja(key: ValueKey(aviso.id), aviso: aviso, quedan: _cola.length - 1, alTocar: _siguiente),
    );
  }
}

class _Burbuja extends StatelessWidget {
  const _Burbuja({required this.aviso, required this.quedan, required this.alTocar, super.key});
  final AvisoCambio aviso;
  final int quedan;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final color = visual(aviso.estado).borde;
    return Semantics(
      liveRegion: true,
      button: true,
      label: [aviso.texto, ?aviso.detalle].join('. '),
      excludeSemantics: true,
      onTap: alTocar,
      child: Material(
        key: const Key('aviso-cambio'),
        color: Colores.tinta,
        borderRadius: BorderRadius.circular(Medidas.radioCampo),
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Icon(aviso.estado == Estado.verde ? Icons.check : Icons.priority_high, size: 14, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        aviso.texto,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textos.titleSmall?.copyWith(color: Colores.sobreTinta),
                      ),
                      if (aviso.detalle case final d?)
                        Text(
                          d,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textos.bodySmall?.copyWith(color: Colores.sobreTinta.withValues(alpha: .75)),
                        ),
                    ],
                  ),
                ),
                if (quedan > 0) ...[
                  const SizedBox(width: 8),
                  Text('+$quedan', style: textos.labelLarge?.copyWith(color: Colores.sobreTinta.withValues(alpha: .75))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
