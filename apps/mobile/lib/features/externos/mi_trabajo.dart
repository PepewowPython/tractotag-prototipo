import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart' show FotoTomada, nuevoId;
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../../core/network/cliente_api.dart';
import '../administracion/comun.dart';
import '../cuenta/pantalla_por_enviar.dart' show confirmar;
import '../registros/formulario.dart';
import 'trabajos.dart';

/// Mecánicos externos (CAM-30), del lado del mecánico: entra con un código, ve su trabajo y manda cotizaciones.

/// Lo que acepta quien entra con un código. Es distinto de la autorización de los empleados y lo tiene que revisar el abogado
/// (docs/plan-mecanico-externo.md).
String get textoParaTerceros => tr(
  'Usted entra como mecánico externo: no trabaja en la empresa que lo llamó. Esa empresa es la responsable de sus datos y Tractotag el encargado. Se guardan su nombre, lo que escriba y sus fotos, para este trabajo y su pago. Solo verá el vehículo del trabajo, hasta que termine o venza.',
);

class PantallaCodigoExterno extends ConsumerStatefulWidget {
  const PantallaCodigoExterno({super.key});

  @override
  ConsumerState<PantallaCodigoExterno> createState() => _PantallaCodigoExternoState();
}

class _PantallaCodigoExternoState extends ConsumerState<PantallaCodigoExterno> {
  final _codigo = TextEditingController();
  bool _entrando = false;
  String? _error;

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final limpio = _codigo.text.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{8}$').hasMatch(limpio)) {
      return setState(() => _error = tr('Escriba las 8 letras y números del código.'));
    }
    setState(() {
      _entrando = true;
      _error = null;
    });
    final error = await intentar(() => ref.read(enLineaProvider).ingresarExterno(limpio));
    // Si entró, el router lo lleva a su trabajo.
    if (mounted && error != null) {
      setState(() {
        _entrando = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Formulario(
    titulo: tr('Entrar con un código de trabajo'),
    detalle: tr('Quien lo llamó le mandó un código de 8 letras y números. No necesita contraseña: la sesión queda en este celular.'),
    accion: _entrando ? tr('Entrando…') : tr('Aceptar y entrar'),
    alGuardar: _entrando ? null : _entrar,
    error: _error,
    campos: [
      Campo(
        tr('Código'),
        TextField(
          key: const Key('codigo-trabajo'),
          controller: _codigo,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [LengthLimitingTextInputFormatter(12)],
          style: Theme.of(context).textTheme.titleLarge,
          decoration: const InputDecoration(hintText: 'ABCD-2345'),
          onSubmitted: (_) => _entrar(),
        ),
      ),
      const SizedBox(height: 20),
      Aviso(textoParaTerceros, icono: Icons.shield_outlined),
    ],
  );
}

class PantallaMiTrabajo extends ConsumerStatefulWidget {
  const PantallaMiTrabajo({super.key});

  @override
  ConsumerState<PantallaMiTrabajo> createState() => _PantallaMiTrabajoState();
}

class _PantallaMiTrabajoState extends ConsumerState<PantallaMiTrabajo> {
  bool _ocupado = false;

  Future<void> _termine() async {
    if (!await confirmar(
      context,
      tr('Avisar que terminó'),
      tr('Le avisamos a quien lo llamó. Usted puede seguir mandando fotos hasta que él cierre el trabajo.'),
      tr('Avisar'),
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _ocupado = true);
    final mensajes = ScaffoldMessenger.of(context);
    final error = await intentar(() => ref.read(enLineaProvider).avisarTermine());
    if (!mounted) return;
    setState(() => _ocupado = false);
    ref.invalidate(miTrabajoExternoProvider);
    mensajes.showSnackBar(SnackBar(content: Text(error ?? tr('Listo, ya le avisamos.'))));
  }

  @override
  Widget build(BuildContext context) {
    final leido = ref.watch(miTrabajoExternoProvider);
    final textos = Theme.of(context).textTheme;
    final t = leido.value;
    // Terminado o vencido: el servidor ya no deja entrar. La sesión se marca vencida al no poder renovarla.
    final termino = leido.error is SesionVencida || (leido.error is ErrorApi && (leido.error! as ErrorApi).estado == 401);
    final salir = TextButton(onPressed: () => salirDelTrabajoExterno(ref), child: Text(tr('Salir')));
    if (t == null) {
      return Scaffold(
        appBar: AppBar(actions: [salir]),
        body: Padding(
          padding: const EdgeInsets.all(Medidas.margen),
          child: switch (leido) {
            AsyncError() when termino => Aviso(
              tr('Su trabajo terminó o se venció el plazo. Si le falta algo, pida a quien lo llamó un código nuevo.'),
              accion: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: FilledButton(onPressed: () => salirDelTrabajoExterno(ref), child: Text(tr('Salir'))),
              ),
            ),
            AsyncError(:final error) => Aviso(
              errorAlLeer(error),
              accion: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: OutlinedButton(onPressed: () => ref.invalidate(miTrabajoExternoProvider), child: Text(tr('Intentar de nuevo'))),
              ),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      );
    }
    final porDecidir = t.cotizaciones.any((c) => c.porDecidir);
    return Scaffold(
      appBar: AppBar(actions: [salir]),
      bottomNavigationBar: BarraAccion(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(
              key: const Key('mandar-cotizacion'),
              onPressed: _ocupado ? null : () => context.push('/trabajo-externo/cotizar'),
              child: Text(porDecidir ? tr('Mandar otra cotización') : tr('Mandar cotización')),
            ),
            if (t.avisoTerminado == null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(onPressed: _ocupado ? null : _termine, child: Text(tr('Ya terminé'))),
              ),
            ],
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(miTrabajoExternoProvider.future).catchError((_) => t),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Encabezado(
              tr('Su trabajo'),
              detalle: [
                if (t.llamadoPor != null) tr('Lo llamó {0}.', [t.llamadoPor]),
                if (t.venceEn != null) tr('Puede trabajar hasta {0}.', [cuando(t.venceEn!)]),
              ].join(' '),
            ),
            FilaValor(
              placa(t.placa),
              detalles: [
                [?t.marca, ?t.modelo].join(' '),
              ].where((x) => x.isNotEmpty).toList(),
            ),
            FilaValor(tr('Qué hay que hacer'), detalles: [t.descripcion]),
            if (t.avisoTerminado != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 12, Medidas.margen, 0),
                child: Aviso(
                  tr('Usted avisó que terminó {0}. Quien lo llamó cierra el trabajo.', [cuando(t.avisoTerminado!)]),
                  icono: Icons.task_alt,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 24, Medidas.margen, 4),
              child: Text(tr('Novedades abiertas del vehículo'), style: textos.titleLarge),
            ),
            if (t.novedades.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
                child: Text(tr('Ninguna.'), style: textos.bodyMedium),
              ),
            for (final n in t.novedades)
              FilaValor(
                n.descripcion,
                detalles: [
                  if (n.mia) tr('La reportó usted, {0}', [cuando(n.reportadaEn)]) else cuando(n.reportadaEn),
                ],
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 24, Medidas.margen, 4),
              child: Text(tr('Sus cotizaciones'), style: textos.titleLarge),
            ),
            if (t.cotizaciones.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
                child: Text(
                  tr('Todavía no ha mandado ninguna. Revise el vehículo y mande cuánto cobra, con fotos.'),
                  style: textos.bodyMedium,
                ),
              ),
            for (final c in t.cotizaciones) TarjetaCotizacion(c),
          ],
        ),
      ),
    );
  }
}

/// La cotización del mecánico: cuánto cobra, qué incluye, las novedades que encontró y fotos de la cámara.
class FormularioCotizacion extends ConsumerStatefulWidget {
  const FormularioCotizacion({super.key});

  @override
  ConsumerState<FormularioCotizacion> createState() => _FormularioCotizacionState();
}

class _FormularioCotizacionState extends ConsumerState<FormularioCotizacion> {
  // El id y los de las fotos no cambian entre intentos: si se cae la señal y se repite, el servidor no duplica nada.
  final _id = nuevoId();
  final _manoObra = TextEditingController();
  final _repuestos = TextEditingController();
  final _detalle = TextEditingController();
  final _dias = TextEditingController();
  final _novedades = [TextEditingController()];
  final _fotos = <(String, FotoTomada)>[];
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_manoObra, _repuestos, _detalle, _dias, ..._novedades]) {
      c.dispose();
    }
    super.dispose();
  }

  static int? _pesos(String texto) => texto.trim().isEmpty ? 0 : int.tryParse(texto.replaceAll(RegExp(r'[\s.,$]'), ''));

  Future<void> _tomarFoto() async {
    final f = await ref.read(camaraProvider).tomar();
    if (f != null && mounted) setState(() => _fotos.add((nuevoId(), f)));
  }

  Future<void> _enviar() async {
    final mano = _pesos(_manoObra.text);
    final repuestos = _pesos(_repuestos.text);
    final dias = _dias.text.trim().isEmpty ? null : int.tryParse(_dias.text.trim());
    final falta = switch (null) {
      _ when mano == null || repuestos == null => tr('Escriba los valores en pesos, solo con números.'),
      _ when mano + repuestos <= 0 => tr('Escriba cuánto cobra por la mano de obra o por los repuestos.'),
      _ when _dias.text.trim().isNotEmpty && (dias == null || dias > 90) => tr('Los días son un número de 0 a 90.'),
      _ => null,
    };
    if (falta != null) return setState(() => _error = falta);
    setState(() {
      _enviando = true;
      _error = null;
    });
    final error = await intentar(
      () => ref.read(enLineaProvider).cotizarExterno({
        'id': _id,
        'mano_obra_cop': mano,
        'repuestos_cop': repuestos,
        'detalle': ?(_detalle.text.trim().isEmpty ? null : _detalle.text.trim()),
        'dias_estimados': ?dias,
        'novedades': [
          for (final n in _novedades)
            if (n.text.trim().isNotEmpty) n.text.trim(),
        ],
      }, _fotos),
    );
    if (!mounted) return;
    if (error != null) {
      return setState(() {
        _enviando = false;
        _error = error;
      });
    }
    ref.invalidate(miTrabajoExternoProvider);
    final mensajes = ScaffoldMessenger.of(context);
    context.pop();
    mensajes.showSnackBar(SnackBar(content: Text(tr('Cotización enviada. Quien lo llamó la revisa y usted ve aquí lo que decida.'))));
  }

  @override
  Widget build(BuildContext context) {
    final numero = [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))];
    return Formulario(
      titulo: tr('Mandar cotización'),
      detalle: tr('Quien lo llamó la aprueba o la rechaza en la app. Si manda otra, reemplaza a la que esperaba respuesta.'),
      accion: _enviando ? tr('Enviando…') : tr('Mandar cotización'),
      alGuardar: _enviando ? null : _enviar,
      error: _error,
      campos: [
        Campo(
          tr('Mano de obra, en pesos'),
          TextField(key: const Key('mano-obra'), controller: _manoObra, keyboardType: TextInputType.number, inputFormatters: numero),
        ),
        Campo(
          tr('Repuestos, en pesos'),
          TextField(key: const Key('repuestos'), controller: _repuestos, keyboardType: TextInputType.number, inputFormatters: numero),
        ),
        Campo(
          tr('Qué incluye'),
          TextField(
            key: const Key('detalle-cotizacion'),
            controller: _detalle,
            minLines: 2,
            maxLines: 6,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: tr('Repuestos, marcas y qué va a hacer')),
          ),
        ),
        Campo(
          tr('Cuántos días le toma'),
          TextField(key: const Key('dias-cotizacion'), controller: _dias, keyboardType: TextInputType.number, inputFormatters: numero),
        ),
        Campo(
          tr('Novedades que encontró'),
          Column(
            children: [
              for (final (i, n) in _novedades.indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                  child: TextField(
                    key: Key('novedad-$i'),
                    controller: n,
                    maxLength: 500,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(hintText: tr('Por ejemplo: fuga de aceite en el retén trasero')),
                  ),
                ),
              if (_novedades.length < 10)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _novedades.add(TextEditingController())),
                    icon: const Icon(Icons.add),
                    label: Text(tr('Agregar otra novedad')),
                  ),
                ),
            ],
          ),
        ),
        Campo(
          tr('Fotos'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (i, (_, f)) in _fotos.indexed)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(Medidas.radioCampo),
                      child: Image.memory(f.jpeg, width: 88, height: 88, fit: BoxFit.cover, semanticLabel: tr('Foto {0}', [i + 1])),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: IconButton(
                        tooltip: tr('Quitar la foto'),
                        onPressed: _enviando ? null : () => setState(() => _fotos.removeAt(i)),
                        icon: const Icon(Icons.close),
                        style: IconButton.styleFrom(backgroundColor: Colores.superficie),
                      ),
                    ),
                  ],
                ),
              if (_fotos.length < 10)
                OutlinedButton.icon(
                  key: const Key('tomar-foto-externa'),
                  onPressed: _enviando ? null : _tomarFoto,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(tr('Tomar foto')),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
