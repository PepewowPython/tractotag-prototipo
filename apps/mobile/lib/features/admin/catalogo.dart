import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vehiculo.dart';
import '../../core/domain/vencimientos.dart';
import '../registros/formulario.dart';

const sistemas = {
  'ruedas': 'Ruedas',
  'suspension': 'Suspensión',
  'frenos': 'Frenos',
  'motor': 'Motor',
  'transmision': 'Transmisión',
  'electrico': 'Eléctrico',
  'cabina': 'Cabina',
  'acople': 'Acople',
  'carroceria': 'Carrocería',
};

/// Los tipos de posición de la plantilla y el sistema al que pertenecen.
const lugares = {
  'LLA': ('Llanta', 'ruedas'),
  'BAL': ('Ballesta', 'suspension'),
  'GRA': ('Grapas', 'suspension'),
  'BUJ': ('Bujes', 'suspension'),
  'PAS': ('Pasadores', 'suspension'),
  'AMO': ('Amortiguador', 'suspension'),
  'FRE': ('Freno', 'frenos'),
  'AIR': ('Aire', 'frenos'),
  'MOT': ('Motor', 'motor'),
  'CAJ': ('Caja', 'transmision'),
  'DIF': ('Diferencial', 'transmision'),
  'BAT': ('Baterías', 'electrico'),
  'LUC': ('Luces', 'electrico'),
  'BOL': ('Bolsa de aire', 'suspension'),
  'VAL': ('Válvula niveladora', 'suspension'),
  'BAN': ('Bandas', 'frenos'),
  'CAM': ('Campana', 'frenos'),
  'EMB': ('Embrague', 'transmision'),
  'CAR': ('Cardán', 'transmision'),
  'FIA': ('Filtro de aceite', 'motor'),
  'FIC': ('Filtro de combustible', 'motor'),
  'FIR': ('Filtro de aire', 'motor'),
  'COR': ('Correa', 'motor'),
  'BOM': ('Bomba de agua', 'motor'),
  'RAD': ('Radiador', 'motor'),
  'TUR': ('Turbo', 'motor'),
  'INY': ('Inyectores', 'motor'),
  'CHI': ('Bujías', 'motor'),
  'POS': ('Filtro de partículas', 'motor'),
  'SOP': ('Soportes de motor', 'motor'),
  'ALT': ('Alternador', 'electrico'),
  'ARR': ('Arranque', 'electrico'),
  'PLU': ('Plumillas', 'cabina'),
  'QUI': ('Quinta rueda', 'acople'),
  'HID': ('Frenos hidráulicos', 'frenos'),
  'PUE': ('Puertas', 'carroceria'),
  'CLI': ('Aire acondicionado', 'carroceria'),
  'SAL': ('Sillas y salidas', 'carroceria'),
  'EQU': ('Extintor y botiquín', 'carroceria'),
};

/// "Cada 25.000 km o 180 días", "A los 100 km de cambiar la llanta"
String cadaCuanto(PlantillasTareaData p) {
  if (p.disparador?.startsWith('cambio:') ?? false) {
    final lugar = lugares[p.disparador!.substring(7)]?.$1.toLowerCase() ?? 'la pieza';
    return 'A los ${miles(p.kmTrasDisparo ?? 0)} km de cambiar: $lugar';
  }
  final partes = [
    if (p.intervaloKm != null) '${miles(p.intervaloKm!)} km',
    if (p.intervaloDias != null) '${p.intervaloDias} días',
    if (p.intervaloHoras != null) '${p.intervaloHoras} horas',
  ];
  return partes.isEmpty ? 'Sin intervalo' : 'Cada ${partes.join(' o ')}';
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
              (id: p.id, nombre: p.nombre, detalle: cadaCuanto(p), activo: p.activo),
          ]
        : [
            for (final t in ref.watch(tiposPiezaProvider).value ?? const <TiposPiezaData>[])
              (
                id: t.id,
                nombre: t.nombre,
                detalle: '${t.codigo}, va en ${lugares[t.tipoPosicion]?.$1.toLowerCase() ?? 'cualquier lugar'}',
                activo: t.activo,
              ),
          ];
    final ruta = _tareas ? '/catalogo/tarea' : '/catalogo/pieza';
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: FilledButton(
          onPressed: () => context.push('$ruta/nueva'),
          child: Text(_tareas ? 'Agregar tarea' : 'Agregar clase de pieza'),
        ),
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Catálogo', style: textos.headlineLarge),
                const SizedBox(height: 12),
                Opciones(opciones: const {true: 'Tareas', false: 'Piezas'}, elegida: _tareas, alElegir: (x) => setState(() => _tareas = x)),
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
                        Text(f.activo ? f.detalle : '${f.detalle}. Desactivada', style: textos.bodySmall),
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
  const con = 'ÁÉÍÓÚÜÑ';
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
    titulo: 'Catálogo',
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
    final km = int.tryParse(_km.text);
    final dias = int.tryParse(_dias.text);
    final horas = int.tryParse(_horas.text);
    final aviso = int.tryParse(_aviso.text);
    final nombre = _nombre.text.trim();
    final error = nombre.isEmpty
        ? 'Escriba el nombre de la tarea.'
        : a == null && _sistema == null
        ? 'Elija dónde se hace.'
        : km == null && dias == null && horas == null
        ? 'Escriba cada cuántos kilómetros, días u horas se hace.'
        : km == 0 || dias == 0 || horas == 0
        ? 'El intervalo debe ser mayor que cero.'
        : aviso == null || aviso > 100
        ? 'El aviso va de 0 a 100 %.'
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
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      _antes = p;
      _nombre.text = p.nombre;
      _km.text = '${(p.disparador == null ? p.intervaloKm : p.kmTrasDisparo) ?? ''}';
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
      titulo: a == null ? 'Agregar tarea' : 'Editar tarea',
      detalle: a == null
          ? 'Se programa en toda la flota desde el kilometraje y la fecha de hoy.'
          : 'El cambio aplica a las próximas veces. Lo que ya está programado no se mueve.',
      accion: 'Guardar tarea',
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        Campo(
          'Nombre',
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
            '¿Dónde se hace?',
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
          'En qué vehículos',
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Pildora('Todos', elegida: _aplica.isEmpty, alTocar: () => setState(() => _aplica = {})),
              for (final MapEntry(:key, :value) in tiposVehiculo.entries)
                Pildora(
                  value.$2,
                  elegida: _aplica.contains(key),
                  alTocar: () => setState(() => _aplica = _aplica.contains(key) ? ({..._aplica}..remove(key)) : {..._aplica, key}),
                ),
            ],
          ),
        ),
        numero(porCambio ? 'Kilómetros después del cambio' : 'Cada cuántos kilómetros', 'intervalo-km', _km, 'km'),
        if (!porCambio) numero('O cada cuántos días', 'intervalo-dias', _dias, 'días'),
        if (!porCambio) numero('O cada cuántas horas de motor', 'intervalo-horas', _horas, 'horas'),
        numero('Avisar cuando falte', 'aviso', _aviso, '%'),
        if (a != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _activo,
            onChanged: (x) => setState(() => _activo = x),
            title: Text('Activa', style: Theme.of(context).textTheme.titleSmall),
            subtitle: const Text('Si la desactiva, no se vuelve a programar'),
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
    final nombre = _nombre.text.trim();
    final error = nombre.isEmpty
        ? 'Escriba el nombre.'
        : a == null && _lugar == null
        ? 'Elija dónde va.'
        : null;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;
    final datos = <String, Object?>{
      if (nombre != a?.nombre) 'nombre': nombre,
      if (int.tryParse(_dura.text) != a?.vidaUtilKm) 'vida_util_km': int.tryParse(_dura.text),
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
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      _antes = t;
      _nombre.text = t.nombre;
      _activo = t.activo;
      _dura.text = '${t.vidaUtilKm ?? ''}';
    }
    final a = _antes;
    return Formulario(
      titulo: a == null ? 'Agregar clase de pieza' : 'Editar clase de pieza',
      detalle: a == null ? 'Por ejemplo: llanta de tracción, ballesta de 10 hojas.' : 'Código ${a.codigo}',
      accion: 'Guardar clase',
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        Campo(
          'Nombre',
          TextField(
            key: const Key('nombre'),
            controller: _nombre,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
            onChanged: (_) => setState(() => _error = null),
          ),
        ),
        Campo(
          'Cuánto suele durar (opcional)',
          TextField(
            key: const Key('dura'),
            controller: _dura,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              FilteringTextInputFormatter.deny(RegExp('^0')),
              LengthLimitingTextInputFormatter(7),
            ],
            decoration: const InputDecoration(suffixText: 'km', helperText: 'Con esto se comparan las marcas y se avisa'),
          ),
        ),
        if (a == null)
          Campo(
            '¿Dónde va?',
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
            title: Text('Activa', style: Theme.of(context).textTheme.titleSmall),
            subtitle: const Text('Si la desactiva, no se ofrece al cambiar piezas'),
          ),
      ],
    );
  }
}
