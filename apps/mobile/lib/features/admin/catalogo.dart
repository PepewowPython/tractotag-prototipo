import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distancia.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vehiculo.dart';
import '../registros/formulario.dart';
import '../../core/idioma.dart';

Map<String, String> get sistemas => {
  'ruedas': tr('Ruedas'),
  'suspension': tr('Suspensión'),
  'frenos': tr('Frenos'),
  'motor': tr('Motor'),
  'transmision': tr('Transmisión'),
  'electrico': tr('Eléctrico'),
  'cabina': tr('Cabina'),
  'acople': tr('Acople'),
  'carroceria': tr('Carrocería'),
};

/// Los tipos de posición de la plantilla y el sistema al que pertenecen.
Map<String, (String, String)> get lugares => {
  'LLA': (tr('Llanta'), 'ruedas'),
  'BAL': (tr('Ballesta'), 'suspension'),
  'GRA': (tr('Grapas'), 'suspension'),
  'BUJ': (tr('Bujes'), 'suspension'),
  'PAS': (tr('Pasadores'), 'suspension'),
  'AMO': (tr('Amortiguador'), 'suspension'),
  'FRE': (tr('Freno'), 'frenos'),
  'AIR': (tr('Aire'), 'frenos'),
  'MOT': (tr('Motor'), 'motor'),
  'CAJ': (tr('Caja'), 'transmision'),
  'DIF': (tr('Diferencial'), 'transmision'),
  'BAT': (tr('Baterías'), 'electrico'),
  'LUC': (tr('Luces'), 'electrico'),
  'BOL': (tr('Bolsa de aire'), 'suspension'),
  'VAL': (tr('Válvula niveladora'), 'suspension'),
  'BAN': (tr('Bandas'), 'frenos'),
  'CAM': (tr('Campana'), 'frenos'),
  'EMB': (tr('Embrague'), 'transmision'),
  'CAR': (tr('Cardán'), 'transmision'),
  'FIA': (tr('Filtro de aceite'), 'motor'),
  'FIC': (tr('Filtro de combustible'), 'motor'),
  'FIR': (tr('Filtro de aire'), 'motor'),
  'COR': (tr('Correa'), 'motor'),
  'BOM': (tr('Bomba de agua'), 'motor'),
  'RAD': (tr('Radiador'), 'motor'),
  'TUR': (tr('Turbo'), 'motor'),
  'INY': (tr('Inyectores'), 'motor'),
  'CHI': (tr('Bujías'), 'motor'),
  'POS': (tr('Filtro de partículas'), 'motor'),
  'SOP': (tr('Soportes de motor'), 'motor'),
  'ALT': (tr('Alternador'), 'electrico'),
  'ARR': (tr('Arranque'), 'electrico'),
  'PLU': (tr('Plumillas'), 'cabina'),
  'QUI': (tr('Quinta rueda'), 'acople'),
  'HID': (tr('Frenos hidráulicos'), 'frenos'),
  'PUE': (tr('Puertas'), 'carroceria'),
  'CLI': (tr('Aire acondicionado'), 'carroceria'),
  'SAL': (tr('Sillas y salidas'), 'carroceria'),
  'EQU': (tr('Extintor y botiquín'), 'carroceria'),
};

/// "Cada 25.000 km o 180 días", "A los 100 km de cambiar la llanta"
String cadaCuanto(PlantillasTareaData p) {
  if (p.disparador?.startsWith('cambio:') ?? false) {
    final lugar = enFrase(lugares[p.disparador!.substring(7)]?.$1 ?? tr('la pieza'));
    return tr('A los {0} km de cambiar: {1}', [distancia(p.kmTrasDisparo ?? 0), lugar]);
  }
  final partes = [
    if (p.intervaloKm != null) conUnidad(p.intervaloKm!),
    if (p.intervaloDias != null) tr('{0} días', [p.intervaloDias]),
    if (p.intervaloHoras != null) tr('{0} horas', [miles(p.intervaloHoras!)]),
  ];
  return partes.isEmpty ? tr('Sin intervalo') : tr('Cada {0}', [partes.join(tr(' o '))]);
}

/// Tareas con su intervalo y clases de pieza (RF-07). Solo la ve el administrador. Funciona sin señal.
class PantallaCatalogo extends ConsumerStatefulWidget {
  const PantallaCatalogo({super.key});

  @override
  ConsumerState<PantallaCatalogo> createState() => _PantallaCatalogoState();
}

class _PantallaCatalogoState extends ConsumerState<PantallaCatalogo> {
  bool _tareas = true;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final filas = _tareas
        ? [
            for (final p in ref.watch(plantillasProvider).value ?? const <PlantillasTareaData>[])
              (id: p.id, nombre: trDato(p.nombre), detalle: cadaCuanto(p), activo: p.activo),
          ]
        : [
            for (final t in ref.watch(tiposPiezaProvider).value ?? const <TiposPiezaData>[])
              (
                id: t.id,
                nombre: trDato(t.nombre),
                detalle: tr('{0}, va en {1}', [t.codigo, enFrase(lugares[t.tipoPosicion]?.$1 ?? tr('cualquier lugar'))]),
                activo: t.activo,
              ),
          ];
    final ruta = _tareas ? '/catalogo/tarea' : '/catalogo/pieza';
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: FilledButton(
          onPressed: () => context.push('$ruta/nueva'),
          child: Text(_tareas ? tr('Agregar tarea') : tr('Agregar clase de pieza')),
        ),
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Catálogo'), style: textos.headlineLarge),
                const SizedBox(height: 12),
                Opciones(
                  opciones: {true: tr('Tareas'), false: tr('Piezas')},
                  elegida: _tareas,
                  alElegir: (x) => setState(() => _tareas = x),
                ),
              ],
            ),
          ),
          for (final f in filas)
            Fila(
              alTocar: () => context.push('$ruta/${f.id}'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.nombre, style: textos.titleSmall),
                        Text(f.activo ? f.detalle : tr('{0}. Desactivada', [f.detalle]), style: textos.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "Cambio de aceite" → "CAMBIO-DE-ACEITE-4F2K". El código es obligatorio en el servidor, pero a nadie le sirve inventarlo.
String _codigo(String nombre, int maximo) {
  final con = 'ÁÉÍÓÚÜÑ';
  const sin = 'AEIOUUN';
  var t = nombre.toUpperCase();
  for (var i = 0; i < con.length; i++) {
    t = t.replaceAll(con[i], sin[i]);
  }
  t = t.replaceAll(RegExp('[^A-Z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  final cola = nuevoId().replaceAll('-', '').substring(28).toUpperCase();
  final largo = maximo - 5;
  return '${t.length > largo ? t.substring(0, largo) : t}-$cola';
}

Future<void> _guardarEnCatalogo(WidgetRef ref, String tabla, String? id, Map<String, Object?> datos, String nombre) async {
  final espacio = await ref.read(espacioProvider.future);
  await espacio.base.guardar(
    [CambioLocal(tabla, id == null ? 'insert' : 'update', id ?? nuevoId(), datos)],
    titulo: tr('Catálogo'),
    detalle: nombre,
  );
  espacio.motor.sincronizar().ignore();
}

class FormularioPlantilla extends ConsumerStatefulWidget {
  const FormularioPlantilla({this.id, super.key});
  final String? id;

  @override
  ConsumerState<FormularioPlantilla> createState() => _FormularioPlantillaState();
}

Set<String> _lista(String? json) => json == null ? {} : (jsonDecode(json) as List).cast<String>().toSet();

class _FormularioPlantillaState extends ConsumerState<FormularioPlantilla> {
  final _nombre = TextEditingController();
  final _km = TextEditingController();
  final _dias = TextEditingController();
  final _horas = TextEditingController();
  final _aviso = TextEditingController(text: '10');
  String? _lugar;
  String? _sistema;

  /// Vacío: a todos los vehículos que tengan esa pieza.
  Set<String> _aplica = {};
  bool _activo = true;
  PlantillasTareaData? _antes;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_nombre, _km, _dias, _horas, _aviso]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    final a = _antes;
    final porCambio = a?.disparador != null;
    final km = leerKm(_km.text, antes: porCambio ? a?.kmTrasDisparo : a?.intervaloKm);
    final dias = int.tryParse(_dias.text);
    final horas = int.tryParse(_horas.text);
    final aviso = int.tryParse(_aviso.text);
    final nombre = _nombre.text.trim();
    final error = nombre.isEmpty
        ? tr('Escriba el nombre de la tarea.')
        : a == null && _sistema == null
        ? tr('Elija dónde se hace.')
        : km == null && dias == null && horas == null
        ? tr('Escriba cada cuántos kilómetros, días u horas se hace.')
        : km == 0 || dias == 0 || horas == 0
        ? tr('El intervalo debe ser mayor que cero.')
        : aviso == null || aviso > 100
        ? tr('El aviso va de 0 a 100 %.')
        : null;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;
    final datos = <String, Object?>{
      if (nombre != a?.nombre) 'nombre': nombre,
      if (porCambio) ...{
        if (km != a!.kmTrasDisparo) 'km_tras_disparo': km,
      } else ...{
        if (km != a?.intervaloKm) 'intervalo_km': km,
        if (dias != a?.intervaloDias) 'intervalo_dias': dias,
        if (horas != a?.intervaloHoras) 'intervalo_horas': horas,
      },
      if (aviso != a?.avisoPct) 'aviso_pct': aviso,
      if (!setEquals(_aplica, _lista(a?.aplicaA))) 'aplica_a': _aplica.isEmpty ? null : _aplica.toList(),
      if (a != null && _activo != a.activo) 'activo': _activo,
      if (a == null) ...{'codigo': _codigo(nombre, 30), 'sistema': _sistema, 'tipo_posicion': ?_lugar},
    };
    if (datos.isNotEmpty) await _guardarEnCatalogo(ref, 'plantillas_tarea', a?.id, datos, nombre);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.id != null && _antes == null) {
      final p = ref.watch(plantillasProvider).value?.where((x) => x.id == widget.id).firstOrNull;
      if (p == null) {
        return SinDatos(ref.watch(plantillasProvider).value == null ? null : tr('Esta tarea ya no está en el catálogo.'));
      }
      _antes = p;
      _nombre.text = p.nombre;
      final km = p.disparador == null ? p.intervaloKm : p.kmTrasDisparo;
      _km.text = km == null ? '' : '${aUnidad(km)}';
      _dias.text = '${p.intervaloDias ?? ''}';
      _horas.text = '${p.intervaloHoras ?? ''}';
      _aviso.text = '${p.avisoPct}';
      _aplica = _lista(p.aplicaA);
      _activo = p.activo;
    }
    final a = _antes;
    final porCambio = a?.disparador != null;
    Widget numero(String nombre, String clave, TextEditingController c, String unidad) => Campo(
      nombre,
      TextField(
        key: Key(clave),
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(suffixText: unidad),
      ),
    );
    return Formulario(
      titulo: a == null ? tr('Agregar tarea') : tr('Editar tarea'),
      detalle: a == null
          ? tr('Se programa en toda la flota desde el kilometraje y la fecha de hoy.')
          : tr('El cambio aplica a las próximas veces. Lo que ya está programado no se mueve.'),
      accion: tr('Guardar tarea'),
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        Campo(
          tr('Nombre'),
          TextField(
            key: const Key('nombre'),
            controller: _nombre,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(120)],
            onChanged: (_) => setState(() => _error = null),
          ),
        ),
        if (a == null)
          Campo(
            tr('¿Dónde se hace?'),
            Opciones(
              opciones: {for (final MapEntry(:key, :value) in lugares.entries) key: value.$1},
              elegida: _lugar,
              alElegir: (l) => setState(() {
                _lugar = l;
                _sistema = lugares[l]!.$2;
                _error = null;
              }),
            ),
          ),
        Campo(
          tr('En qué vehículos'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Pildora(tr('Todos'), elegida: _aplica.isEmpty, alTocar: () => setState(() => _aplica = {})),
              for (final MapEntry(:key, :value) in tiposVehiculo.entries)
                Pildora(
                  value.$2,
                  elegida: _aplica.contains(key),
                  alTocar: () => setState(() => _aplica = _aplica.contains(key) ? ({..._aplica}..remove(key)) : {..._aplica, key}),
                ),
            ],
          ),
        ),
        numero(porCambio ? tr('Kilómetros después del cambio') : tr('Cada cuántos kilómetros'), 'intervalo-km', _km, siglaDistancia),
        if (!porCambio) numero(tr('O cada cuántos días'), 'intervalo-dias', _dias, tr('días')),
        if (!porCambio) numero(tr('O cada cuántas horas de motor'), 'intervalo-horas', _horas, tr('horas')),
        numero(tr('Avisar cuando falte'), 'aviso', _aviso, '%'),
        if (a != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _activo,
            onChanged: (x) => setState(() => _activo = x),
            title: Text(tr('Activa'), style: Theme.of(context).textTheme.titleSmall),
            subtitle: Text(tr('Si la desactiva, no se vuelve a programar')),
          ),
      ],
    );
  }
}

class FormularioTipo extends ConsumerStatefulWidget {
  const FormularioTipo({this.id, super.key});
  final String? id;

  @override
  ConsumerState<FormularioTipo> createState() => _FormularioTipoState();
}

class _FormularioTipoState extends ConsumerState<FormularioTipo> {
  final _nombre = TextEditingController();
  final _dura = TextEditingController();
  String? _lugar;
  bool _activo = true;
  TiposPiezaData? _antes;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _dura.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final a = _antes;
    final dura = leerKm(_dura.text, antes: a?.vidaUtilKm);
    final nombre = _nombre.text.trim();
    final error = nombre.isEmpty
        ? tr('Escriba el nombre.')
        : a == null && _lugar == null
        ? tr('Elija dónde va.')
        : null;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;
    final datos = <String, Object?>{
      if (nombre != a?.nombre) 'nombre': nombre,
      if (dura != a?.vidaUtilKm) 'vida_util_km': dura,
      if (a != null && _activo != a.activo) 'activo': _activo,
      if (a == null) ...{'codigo': _codigo(nombre, 20), 'sistema': lugares[_lugar]!.$2, 'tipo_posicion': _lugar},
    };
    if (datos.isNotEmpty) await _guardarEnCatalogo(ref, 'tipos_pieza', a?.id, datos, nombre);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.id != null && _antes == null) {
      final t = ref.watch(tiposPiezaProvider).value?.where((x) => x.id == widget.id).firstOrNull;
      if (t == null) {
        return SinDatos(ref.watch(tiposPiezaProvider).value == null ? null : tr('Esta clase ya no está en el catálogo.'));
      }
      _antes = t;
      _nombre.text = t.nombre;
      _activo = t.activo;
      _dura.text = t.vidaUtilKm == null ? '' : '${aUnidad(t.vidaUtilKm!)}';
    }
    final a = _antes;
    return Formulario(
      titulo: a == null ? tr('Agregar clase de pieza') : tr('Editar clase de pieza'),
      detalle: a == null ? tr('Por ejemplo: llanta de tracción, ballesta de 10 hojas.') : tr('Código {0}', [a.codigo]),
      accion: tr('Guardar clase'),
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        Campo(
          tr('Nombre'),
          TextField(
            key: const Key('nombre'),
            controller: _nombre,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
            onChanged: (_) => setState(() => _error = null),
          ),
        ),
        Campo(
          tr('Cuánto suele durar (opcional)'),
          TextField(
            key: const Key('dura'),
            controller: _dura,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              FilteringTextInputFormatter.deny(RegExp('^0')),
              LengthLimitingTextInputFormatter(7),
            ],
            decoration: InputDecoration(suffixText: siglaDistancia, helperText: tr('Con esto se comparan las marcas y se avisa')),
          ),
        ),
        if (a == null)
          Campo(
            tr('¿Dónde va?'),
            Opciones(
              opciones: {for (final MapEntry(:key, :value) in lugares.entries) key: value.$1},
              elegida: _lugar,
              alElegir: (l) => setState(() {
                _lugar = l;
                _error = null;
              }),
            ),
          )
        else
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _activo,
            onChanged: (x) => setState(() => _activo = x),
            title: Text(tr('Activa'), style: Theme.of(context).textTheme.titleSmall),
            subtitle: Text(tr('Si la desactiva, no se ofrece al cambiar piezas')),
          ),
      ],
    );
  }
}
