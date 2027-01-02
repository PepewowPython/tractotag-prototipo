import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/externos.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../../core/network/cliente_api.dart';
import '../administracion/comun.dart';
import '../cuenta/pantalla_por_enviar.dart' show confirmar;
import '../piezas/costos.dart' show pesos;
import '../registros/formulario.dart';

/// Mecánicos externos (CAM-30), del lado de quien los llama: el jefe de taller o el administrador. Todo va en línea.

/// Qué decir cuando no se pudo leer algo en línea.
String errorAlLeer(Object e) => switch (e) {
  SinConexion() => tr('Sin señal no se puede ver. Deslice hacia abajo para intentar de nuevo.'),
  SesionVencida() => tr('La sesión venció. Inicie sesión de nuevo desde su perfil.'),
  ErrorApi(:final detalle?) => tr(detalle),
  _ => tr('El servidor no respondió bien. Intente en unos minutos.'),
};

(Estado, String)? _estadoDe(TrabajoExterno t) => switch (t.estado) {
  'activo' when t.porDecidir > 0 => (Estado.amarillo, tr('Tiene una cotización por decidir')),
  'activo' => (Estado.verde, nombreEstadoTrabajo(t.estado)),
  'invitado' => (Estado.amarillo, nombreEstadoTrabajo(t.estado)),
  'codigo_vencido' || 'vencido' => (Estado.rojo, nombreEstadoTrabajo(t.estado)),
  _ => null,
};

class PantallaExternos extends ConsumerWidget {
  const PantallaExternos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trabajos = ref.watch(trabajosExternosProvider);
    return Scaffold(
      appBar: AppBar(),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(trabajosExternosProvider.future).catchError((_) => const <TrabajoExterno>[]),
        child: ListView(
          children: [
            Encabezado(
              tr('Mecánicos externos'),
              detalle: tr(
                'Cada trabajo le da a un mecánico de afuera acceso a un solo vehículo, por unos días. Para llamar a uno, abra el vehículo.',
              ),
            ),
            ...switch (trabajos) {
              AsyncData(value: final lista) when lista.isEmpty => [
                Padding(
                  padding: const EdgeInsets.all(Medidas.margen),
                  child: Aviso(tr('Todavía no ha llamado a ningún mecánico externo.')),
                ),
              ],
              AsyncData(value: final lista) => [
                for (final t in lista)
                  FilaValor(
                    t.nombre,
                    detalles: ['${placa(t.placa)}, ${t.descripcion}', if (_estadoDe(t) == null) nombreEstadoTrabajo(t.estado)],
                    estado: _estadoDe(t),
                    alTocar: () => context.push('/externos/${t.id}'),
                  ),
              ],
              AsyncError(:final error) => [Padding(padding: const EdgeInsets.all(Medidas.margen), child: Aviso(errorAlLeer(error)))],
              _ => [
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            },
          ],
        ),
      ),
    );
  }
}

/// Abre un trabajo sobre un vehículo y da el código. El código se ve una sola vez: el servidor guarda solo su huella.
class FormularioExterno extends ConsumerStatefulWidget {
  const FormularioExterno({required this.vehiculo, super.key});
  final String vehiculo;

  @override
  ConsumerState<FormularioExterno> createState() => _FormularioExternoState();
}

class _FormularioExternoState extends ConsumerState<FormularioExterno> {
  final _nombre = TextEditingController();
  final _celular = TextEditingController();
  final _que = TextEditingController();
  int _dias = 3;
  bool _guardando = false;
  String? _error;

  /// Un aviso de dato faltante se quita en cuanto la persona escribe.
  void _alEscribir(String _) {
    if (_error != null && !_guardando) setState(() => _error = null);
  }

  @override
  void dispose() {
    _nombre.dispose();
    _celular.dispose();
    _que.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    final celular = _celular.text.replaceAll(RegExp(r'[\s().-]'), '');
    final falta = switch (null) {
      _ when _nombre.text.trim().length < 2 => tr('Escriba el nombre del mecánico o de su taller.'),
      _ when !RegExp(r'^\+?\d{7,15}$').hasMatch(celular) => tr('Escriba el celular, con 7 a 15 números. Ahí le llega el código.'),
      _ when _que.text.trim().length < 3 => tr('Escriba qué va a hacer.'),
      _ => null,
    };
    if (falta != null) return setState(() => _error = falta);
    setState(() {
      _guardando = true;
      _error = null;
    });
    TrabajoExterno? t;
    final error = await intentar(() async {
      t = await ref.read(enLineaProvider).crearTrabajoExterno({
        'vehiculo_id': widget.vehiculo,
        'nombre': _nombre.text.trim(),
        'celular': celular,
        'descripcion': _que.text.trim(),
        'dias': _dias,
      });
    });
    if (!mounted) return;
    if (error != null) {
      return setState(() {
        _guardando = false;
        _error = error;
      });
    }
    ref.invalidate(trabajosExternosProvider);
    context.pushReplacement('/externos/${t!.id}', extra: t!.codigo);
  }

  @override
  Widget build(BuildContext context) => Formulario(
    titulo: tr('Llamar a un mecánico externo'),
    detalle: tr(
      'Le damos un código para que entre a Tractotag. Solo verá este vehículo y lo que usted le pida, hasta que termine o venza el plazo.',
    ),
    accion: _guardando ? tr('Creando el código…') : tr('Crear el código'),
    alGuardar: _guardando ? null : _crear,
    error: _error,
    campos: [
      Campo(
        tr('Nombre del mecánico o de su taller'),
        TextField(
          key: const Key('externo-nombre'),
          controller: _nombre,
          onChanged: _alEscribir,
          textCapitalization: TextCapitalization.words,
        ),
      ),
      Campo(
        tr('Celular'),
        TextField(key: const Key('externo-celular'), controller: _celular, onChanged: _alEscribir, keyboardType: TextInputType.phone),
      ),
      Campo(
        tr('Qué va a hacer'),
        TextField(
          key: const Key('externo-que'),
          controller: _que,
          onChanged: _alEscribir,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: tr('Por ejemplo: revisar la caja, se salen los cambios')),
        ),
      ),
      Campo(
        tr('Cuántos días tiene para el trabajo'),
        Opciones<int>(
          opciones: {1: tr('1 día'), 3: tr('3 días'), 7: tr('7 días'), 15: tr('15 días')},
          elegida: _dias,
          alElegir: (d) => setState(() => _dias = d),
        ),
      ),
    ],
  );
}

/// wa.me necesita el número con el indicativo y sin el +. Un celular colombiano de 10 números lleva el 57.
String numeroWhatsapp(String celular) {
  final n = celular.replaceAll(RegExp(r'\D'), '');
  return !celular.startsWith('+') && n.length == 10 && n.startsWith('3') ? '57$n' : n;
}

class PantallaTrabajoExterno extends ConsumerStatefulWidget {
  const PantallaTrabajoExterno(this.id, {this.codigo, super.key});
  final String id;

  /// El código recién creado. Solo se conoce en este momento.
  final String? codigo;

  @override
  ConsumerState<PantallaTrabajoExterno> createState() => _PantallaTrabajoExternoState();
}

class _PantallaTrabajoExternoState extends ConsumerState<PantallaTrabajoExterno> {
  late String? _codigo = widget.codigo;
  TrabajoExterno? _actual;
  bool _ocupado = false;
  // Vive con la pantalla: el diálogo todavía lo usa mientras se cierra.
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _hacer(Future<TrabajoExterno> Function(EnLinea) accion, {String? aviso}) async {
    setState(() => _ocupado = true);
    final mensajes = ScaffoldMessenger.of(context);
    TrabajoExterno? t;
    final error = await intentar(() async => t = await accion(ref.read(enLineaProvider)));
    if (!mounted) return;
    setState(() {
      _ocupado = false;
      if (t != null) _actual = t;
    });
    ref.invalidate(trabajosExternosProvider);
    if ((error ?? aviso) case final texto?) mensajes.showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _otroCodigo() async {
    await _hacer((l) => l.codigoNuevoExterno(widget.id));
    if (_actual?.codigo case final c?) setState(() => _codigo = c);
  }

  Future<void> _rechazar(CotizacionExterna c) async {
    final motivo = _motivo..clear();
    final si = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Rechazar la cotización'), style: Theme.of(context).textTheme.titleLarge),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('El mecánico ve el motivo y puede mandar otra.')),
            const SizedBox(height: 12),
            TextField(
              key: const Key('motivo-rechazo'),
              controller: motivo,
              autofocus: true,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: tr('Por ejemplo: la mano de obra está alta')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Volver'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Rechazar'))),
        ],
      ),
    );
    final texto = motivo.text.trim();
    if (si != true || !mounted) return;
    if (texto.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Escriba por qué la rechaza: el mecánico lo ve.'))));
      return;
    }
    await _hacer((l) => l.decidirCotizacion(c.id, false, texto), aviso: tr('Cotización rechazada. El mecánico ve el motivo.'));
  }

  Future<void> _aprobar(CotizacionExterna c) async {
    if (!await confirmar(
      context,
      tr('Aprobar la cotización'),
      tr('Queda anotado que usted aprobó {0}. El mecánico lo ve enseguida.', [pesos(c.total)]),
      tr('Aprobar'),
    )) {
      return;
    }
    await _hacer((l) => l.decidirCotizacion(c.id, true, null), aviso: tr('Cotización aprobada.'));
  }

  Future<void> _alargar() async {
    final dias = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('¿Cuántos días más?'), style: Theme.of(context).textTheme.titleLarge),
        children: [
          for (final (d, texto) in [(1, tr('1 día')), (3, tr('3 días')), (7, tr('7 días'))])
            SimpleDialogOption(onPressed: () => Navigator.pop(context, d), child: Text(texto)),
        ],
      ),
    );
    if (dias != null) await _hacer((l) => l.alargarTrabajoExterno(widget.id, dias), aviso: tr('Plazo alargado.'));
  }

  Future<void> _terminar(TrabajoExterno t) async {
    final invitado = t.esperaCodigo;
    if (!await confirmar(
      context,
      invitado ? tr('Quitar la invitación') : tr('Terminar el trabajo'),
      invitado ? tr('El código deja de servir.') : tr('El mecánico deja de ver el vehículo en este momento. Lo que mandó queda guardado.'),
      invitado ? tr('Quitar') : tr('Terminar'),
    )) {
      return;
    }
    await _hacer((l) => l.terminarTrabajoExterno(widget.id, null));
  }

  @override
  Widget build(BuildContext context) {
    final leido = ref.watch(trabajoExternoProvider(widget.id));
    final t = _actual ?? leido.value;
    if (t == null) return SinDatos(leido.hasError ? errorAlLeer(leido.error!) : null);
    final textos = Theme.of(context).textTheme;
    final codigo = t.esperaCodigo ? _codigo : null;
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: t.abierto
          ? BarraAccion(
              child: Row(
                children: [
                  if (t.estado == 'activo' || t.estado == 'vencido') ...[
                    Expanded(
                      child: OutlinedButton(onPressed: _ocupado ? null : _alargar, child: Text(tr('Alargar el plazo'))),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('terminar-externo'),
                      onPressed: _ocupado ? null : () => _terminar(t),
                      child: Text(t.esperaCodigo ? tr('Quitar la invitación') : tr('Terminar el trabajo')),
                    ),
                  ),
                ],
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          _actual = null;
          await ref.refresh(trabajoExternoProvider(widget.id).future).catchError((_) => t);
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Encabezado(
              t.nombre,
              detalle: [
                placa(t.placa),
                [?t.marca, ?t.modelo].join(' '),
              ].where((x) => x.isNotEmpty).join(', '),
            ),
            if (codigo != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 8, Medidas.margen, 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colores.seleccion, borderRadius: BorderRadius.circular(Medidas.radioCampo)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Código para el mecánico'), style: textos.titleSmall),
                      const SizedBox(height: 6),
                      SelectableText(codigoLegible(codigo), key: const Key('codigo-externo'), style: textos.headlineLarge),
                      const SizedBox(height: 6),
                      Text(
                        tr('Sirve una sola vez, hasta {0}. Solo se ve ahora: si lo pierde, pida otro.', [cuando(t.codigoVenceEn!)]),
                        style: textos.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed: () => abrirEnlace(
                              context,
                              ref,
                              'https://wa.me/${numeroWhatsapp(t.celular ?? '')}?text=${Uri.encodeComponent(mensajeInvitacion(t, codigo))}',
                            ),
                            child: Text(tr('Mandar por WhatsApp')),
                          ),
                          OutlinedButton(
                            onPressed: () async {
                              final mensajes = ScaffoldMessenger.of(context);
                              await Clipboard.setData(ClipboardData(text: mensajeInvitacion(t, codigo)));
                              mensajes.showSnackBar(SnackBar(content: Text(tr('Mensaje copiado.'))));
                            },
                            child: Text(tr('Copiar el mensaje')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else if (t.esperaCodigo)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Medidas.margen, vertical: 8),
                child: Aviso(
                  tr('El código solo se ve al crearlo. Si el mecánico no lo tiene o ya venció, dele otro: el anterior deja de servir.'),
                  accion: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: OutlinedButton(onPressed: _ocupado ? null : _otroCodigo, child: Text(tr('Dar otro código'))),
                  ),
                ),
              ),
            FilaValor(tr('Estado'), detalles: [if (_estadoDe(t) == null) nombreEstadoTrabajo(t.estado)], estado: _estadoDe(t)),
            FilaValor(tr('Qué va a hacer'), detalles: [t.descripcion]),
            if (t.venceEn != null && t.abierto) FilaValor(tr('Puede trabajar hasta'), detalles: [cuando(t.venceEn!)]),
            if (t.celular != null) FilaValor(tr('Celular'), detalles: [t.celular!]),
            if (t.avisoTerminado != null && t.abierto)
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 12, Medidas.margen, 0),
                child: Aviso(
                  tr('El mecánico avisó que terminó {0}. Revise y termine el trabajo para cerrarle el acceso.', [
                    cuando(t.avisoTerminado!),
                  ]),
                  icono: Icons.task_alt,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 24, Medidas.margen, 4),
              child: Text(tr('Cotizaciones'), style: textos.titleLarge),
            ),
            if (t.cotizaciones.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
                child: Text(tr('Todavía no ha mandado ninguna.'), style: textos.bodyMedium),
              ),
            for (final c in t.cotizaciones)
              TarjetaCotizacion(
                c,
                fotos: true,
                acciones: c.porDecidir && t.abierto
                    ? [
                        FilledButton(
                          key: Key('aprobar-${c.id}'),
                          onPressed: _ocupado ? null : () => _aprobar(c),
                          child: Text(tr('Aprobar')),
                        ),
                        OutlinedButton(
                          key: Key('rechazar-${c.id}'),
                          onPressed: _ocupado ? null : () => _rechazar(c),
                          child: Text(tr('Rechazar')),
                        ),
                      ]
                    : const [],
              ),
          ],
        ),
      ),
    );
  }
}

/// Una cotización: cuánto, qué incluye, las novedades que encontró, las fotos y qué se decidió.
class TarjetaCotizacion extends ConsumerWidget {
  const TarjetaCotizacion(this.c, {this.acciones = const [], this.fotos = false, super.key});
  final CotizacionExterna c;
  final List<Widget> acciones;

  /// Quien la decide ve las fotos. El mecánico ya las tiene.
  final bool fotos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final estado = switch (c.estado) {
      'enviada' => Estado.amarillo,
      'aprobada' => Estado.verde,
      'rechazada' => Estado.rojo,
      _ => null,
    };
    Widget monto(String nombre, double valor, {TextStyle? estilo}) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(child: Text(nombre, style: estilo ?? textos.bodyMedium)),
          Text(pesos(valor), style: estilo ?? textos.bodyMedium),
        ],
      ),
    );
    return Fila(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Enviada {0}', [cuando(c.enviadaEn)]), style: textos.bodySmall),
          if (estado != null)
            TextoEstado(estado, texto: nombreEstadoCotizacion(c.estado))
          else
            Text(nombreEstadoCotizacion(c.estado), style: textos.bodySmall),
          if (c.motivo != null) Text(tr('Motivo: {0}', [c.motivo]), style: textos.bodyMedium),
          if (c.decididaPor != null) Text(tr('Decidió {0}', [c.decididaPor]), style: textos.bodySmall),
          const SizedBox(height: 6),
          monto(tr('Mano de obra'), c.manoObra),
          monto(tr('Repuestos'), c.repuestos),
          monto(tr('Total'), c.total, estilo: textos.titleSmall),
          if (c.dias != null) ...[
            const SizedBox(height: 6),
            Text(c.dias == 1 ? tr('Le toma 1 día') : tr('Le toma {0} días', [c.dias]), style: textos.bodyMedium),
          ],
          if (c.detalle != null) ...[const SizedBox(height: 6), Text(c.detalle!, style: textos.bodyMedium)],
          if (c.novedades.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(tr('Novedades que encontró'), style: textos.titleSmall),
            for (final n in c.novedades) Text('• $n', style: textos.bodyMedium),
          ],
          if (fotos && c.fotos.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final f in c.fotos) _FotoExterna(f)]),
          ],
          if (acciones.isNotEmpty) ...[const SizedBox(height: 12), Wrap(spacing: 12, runSpacing: 8, children: acciones)],
        ],
      ),
    );
  }
}

final _urlFotoExterna = FutureProvider.autoDispose.family<String, String>(
  (ref, id) => ref.watch(enLineaProvider).urlFotoExterna(id),
  retry: (_, _) => null,
);

class _FotoExterna extends ConsumerWidget {
  const _FotoExterna(this.id);
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(_urlFotoExterna(id)).value;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Medidas.radioCampo),
      child: SizedBox(
        width: 96,
        height: 96,
        child: url == null
            ? ColoredBox(color: Colores.seleccion, child: const Icon(Icons.photo_outlined))
            : GestureDetector(
                onTap: () => abrirEnlace(context, ref, url),
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  semanticLabel: tr('Foto del mecánico'),
                  errorBuilder: (_, _, _) => ColoredBox(color: Colores.seleccion, child: const Icon(Icons.broken_image_outlined)),
                ),
              ),
      ),
    );
  }
}
