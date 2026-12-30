import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distancia.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/catalogo_referencia.dart';
import '../../core/domain/vehiculo.dart';
import '../../core/domain/vencimientos.dart';
import '../cuenta/pantalla_por_enviar.dart' show confirmar;
import '../registros/formulario.dart';
import '../../core/idioma.dart';

/// Registrar un vehículo (en línea) o editar uno que ya existe (también sin señal).
class FormularioVehiculo extends ConsumerStatefulWidget {
  const FormularioVehiculo({this.id, super.key});
  final String? id;

  @override
  ConsumerState<FormularioVehiculo> createState() => _FormularioVehiculoState();
}

class _FormularioVehiculoState extends ConsumerState<FormularioVehiculo> {
  /// El mismo en cada intento: si el servidor lo creó y se perdió la respuesta, se reconoce al volver a enviar.
  late final String _id = widget.id ?? nuevoId();
  final _placa = TextEditingController();
  final _km = TextEditingController();
  final _marca = TextEditingController();
  final _modelo = TextEditingController();
  final _anio = TextEditingController();
  final _vin = TextEditingController();
  final _motor = TextEditingController();
  String _tipo = 'tractocamion';

  /// Se pregunta siempre: suponerla dejaría el diagrama con piezas que el vehículo no tiene.
  String? _suspension;
  String _combustible = 'diesel';
  String? _frenos;
  String? _ejes = '3S2';
  String? _conductor;
  FlotaResult? _antes;
  bool _guardando = false;
  String? _error;

  /// Un vehículo dado de baja con la placa que se escribió.
  String? _deBaja;

  @override
  void dispose() {
    for (final c in [_placa, _km, _marca, _modelo, _anio, _vin, _motor]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fallar(String? error) {
    if (!mounted) return;
    setState(() {
      _error = error;
      _guardando = false;
    });
  }

  String? _texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _guardar() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final p = _placa.text.trim();
    final anio = int.tryParse(_anio.text);
    final km = leerKm(_km.text);
    final nuevo = widget.id == null;
    final error = !RegExp(r'^[A-Z0-9]{5,7}$').hasMatch(p)
        ? tr('La placa tiene entre 5 y 7 letras o números.')
        : _anio.text.isNotEmpty && (anio == null || anio < 1950 || anio > DateTime.now().year + 1)
        ? tr('Revise el año del modelo.')
        : nuevo && _tipo != 'remolque' && (km == null || km <= 0)
        ? tr('Escriba el kilometraje que marca el tablero. Desde ahí se programan las tareas.')
        : _ejes == null
        ? tr('Elija cuántos ejes tiene.')
        : _suspension == null
        ? tr('Elija la suspensión{0}. De ella dependen las piezas del diagrama.', [_tipo == 'bus' ? '' : tr(' trasera')])
        : _frenos == null && preguntaFrenos(_tipo)
        ? tr('Elija cómo son los frenos.')
        : null;
    if (error != null) return _fallar(error);
    setState(() {
      _error = null;
      _deBaja = null;
      _guardando = true;
    });
    final espacio = await ref.read(espacioProvider.future);
    final repetido = (await espacio.base.porPlaca(p).get()).where((v) => v.id != _id).firstOrNull;
    if (repetido != null) {
      _deBaja = repetido.activo || !nuevo ? null : repetido.id;
      return _fallar(tr('{0} ya está {1}.', [placa(p), repetido.activo ? tr('en la flota') : tr('registrado, pero dado de baja')]));
    }
    final datos = {
      'placa': p,
      'marca': _texto(_marca),
      'modelo': _texto(_modelo),
      'anio': anio,
      'vin': _texto(_vin),
      'motor': _texto(_motor),
      'suspension': _suspension,
      'combustible': _combustible,
      'frenos': _frenos ?? 'aire',
      'configuracion': _ejes,
    };
    if (nuevo) return _crear(espacio, datos, km);

    final antes = _antes!;
    final viejos = {
      'placa': antes.placa,
      'marca': antes.marca,
      'modelo': antes.modelo,
      'anio': antes.anio,
      'vin': antes.vin,
      'motor': antes.motor,
      'suspension': antes.suspension,
      'combustible': antes.combustible,
      'frenos': antes.frenos,
      'configuracion': antes.configuracion,
    };
    // Solo lo que cambió, para no pisar lo que otra persona haya editado.
    final cambios = {
      for (final MapEntry(:key, :value) in datos.entries)
        if (value != viejos[key]) key: value,
      if (_conductor != antes.conductorId) 'conductor_id': _conductor,
    };
    if (!mounted) return;
    if (const ['suspension', 'combustible', 'frenos', 'configuracion'].any(cambios.containsKey)) {
      final si = await confirmar(
        context,
        tr('¿Cambiar las piezas del diagrama?'),
        tr(
          'Las posiciones que este vehículo ya no tiene se ocultan: sus tareas se cancelan y sus repuestos quedan retirados. El historial se conserva.',
        ),
        tr('Cambiar'),
      );
      if (!si) return _fallar(null);
    }
    if (cambios.isNotEmpty) await _enviar(espacio, _id, cambios, tr('Datos del vehículo'), p);
    _salir(tr('Datos guardados'));
  }

  Future<void> _enviar(Espacio espacio, String id, Map<String, Object?> cambios, String titulo, String p) async {
    await espacio.base.guardar([CambioLocal('vehiculos', 'update', id, cambios)], titulo: titulo, detalle: placa(p));
    espacio.motor.sincronizar().ignore();
  }

  Future<void> _crear(Espacio espacio, Map<String, Object?> datos, int? km) async {
    final error = await intentar(
      () => ref.read(enLineaProvider).crearVehiculo({
        'id': _id,
        'tipo': _tipo,
        'km_inicial': ?km,
        for (final MapEntry(:key, :value) in datos.entries) key: ?value,
      }),
    );
    // También si falló: puede que un intento anterior sí lo haya creado.
    await espacio.motor.sincronizar();
    final ya = await (espacio.base.select(espacio.base.vehiculos)..where((v) => v.id.equals(_id))).getSingleOrNull();
    if (ya == null && error != null) return _fallar(error);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ya == null ? tr('Vehículo registrado. Aparece en la flota al sincronizar.') : tr('Vehículo registrado'))),
    );
    ya == null ? context.pop() : context.pushReplacement('/vehiculo/$_id');
  }

  /// Nombres conocidos que coinciden con lo escrito. Si ya está completo, no estorban.
  Widget _sugerir(Set<String> nombres, TextEditingController c, ValueChanged<String> alElegir) {
    final escrito = c.text.trim().toLowerCase();
    final posibles = nombres.where((n) => n.toLowerCase().contains(escrito) && n.toLowerCase() != escrito);
    if (posibles.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Opciones<String>(
        opciones: {for (final n in posibles.take(6)) n: n},
        elegida: null,
        alElegir: (n) => setState(() {
          alElegir(n);
          _error = null;
        }),
      ),
    );
  }

  void _salir(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
    context.pop();
  }

  Future<void> _reactivar() async {
    if (!ref.read(agregaVehiculosProvider)) {
      return _fallar(tr('El superusuario de su empresa no permite que los administradores agreguen vehículos'));
    }
    final espacio = await ref.read(espacioProvider.future);
    await _enviar(espacio, _deBaja!, {'activo': true}, tr('Volver a activar'), _placa.text);
    _salir(tr('{0} volvió a la flota', [placa(_placa.text)]));
  }

  Future<void> _darDeBaja(FlotaResult v) async {
    final si = await confirmar(
      context,
      tr('¿Dar de baja {0}?', [placa(v.placa)]),
      tr('Sale de la flota y de los vencimientos. Su historial se conserva y se puede volver a activar registrando la misma placa.'),
      tr('Dar de baja'),
    );
    if (!si) return;
    final espacio = await ref.read(espacioProvider.future);
    final ahora = DateTime.now().toUtc().toIso8601String();
    final abiertos = await espacio.base.enganches().get();
    await espacio.base.guardar(
      [
        for (final e in abiertos)
          if (e.tractoId == v.id || e.remolqueId == v.id) CambioLocal('acoples', 'cerrar', e.id, {'hasta': ahora}),
        CambioLocal('vehiculos', 'update', v.id, const {'activo': false}),
      ],
      titulo: tr('Dar de baja'),
      detalle: placa(v.placa),
    );
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('{0} quedó dado de baja', [placa(v.placa)]))));
    context.go('/flota');
  }

  @override
  Widget build(BuildContext context) {
    final nuevo = widget.id == null;
    if (!nuevo && _antes == null) {
      final v = ref.watch(flotaProvider).value?.where((x) => x.datos.id == widget.id).firstOrNull?.datos;
      if (v == null) {
        return SinDatos(ref.watch(flotaProvider).value == null ? null : tr('Este vehículo ya no está en la flota.'));
      }
      _antes = v;
      _tipo = v.tipo;
      _conductor = v.conductorId;
      _suspension = v.suspension;
      _combustible = v.combustible;
      _frenos = v.frenos;
      _ejes = v.configuracion;
      _placa.text = v.placa;
      _marca.text = v.marca ?? '';
      _modelo.text = v.modelo ?? '';
      _anio.text = v.anio?.toString() ?? '';
      _vin.text = v.vin ?? '';
      _motor.text = v.motor ?? '';
    }
    final modelos = [
      for (final m in ref.watch(modelosConocidosProvider).value ?? const <ModeloConocido>[])
        if (m.tipo == _tipo) m,
    ];
    final deMarca = modelos.where((m) => m.marca.toLowerCase() == _marca.text.trim().toLowerCase()).toList();
    final conductores = ref.watch(conductoresProvider).value ?? const [];
    final textos = Theme.of(context).textTheme;
    void limpiar(String _) => setState(() {
      _error = null;
      _deBaja = null;
    });
    Widget texto(String nombre, String clave, TextEditingController c, {int max = 60, TextInputType? teclado}) => Campo(
      nombre,
      TextField(
        key: Key(clave),
        controller: c,
        keyboardType: teclado,
        textCapitalization: TextCapitalization.words,
        inputFormatters: [
          if (teclado == TextInputType.number) FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(max),
        ],
        onChanged: limpiar,
      ),
    );

    return Formulario(
      titulo: nuevo ? tr('Registrar vehículo') : tr('Editar {0}', [placa(_antes!.placa)]),
      detalle: nuevo ? tr('Necesita señal: el servidor crea sus posiciones y sus primeras tareas.') : tr('Se guarda aunque no haya señal.'),
      accion: _guardando ? tr('Guardando…') : (nuevo ? tr('Registrar vehículo') : tr('Guardar datos')),
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        if (nuevo)
          Campo(
            tr('Qué es'),
            Opciones(
              opciones: {for (final MapEntry(:key, :value) in tiposVehiculo.entries) key: value.$1},
              elegida: _tipo,
              alElegir: (t) => setState(() {
                _tipo = t;
                final posibles = ejesDe(t);
                _ejes = posibles.length == 1 ? posibles.keys.single : null;
                _suspension = _frenos = null;
                _combustible = 'diesel';
                _error = null;
              }),
            ),
          ),
        Campo(
          tr('Placa'),
          TextField(
            key: const Key('placa'),
            controller: _placa,
            style: cifraGrande,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              TextInputFormatter.withFunction((_, n) {
                final t = n.text.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
                return TextEditingValue(
                  text: t,
                  selection: TextSelection.collapsed(offset: t.length),
                );
              }),
              LengthLimitingTextInputFormatter(7),
            ],
            onChanged: limpiar,
          ),
        ),
        if (_deBaja != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OutlinedButton(onPressed: _reactivar, child: Text(tr('Volver a activarlo'))),
          ),
        if (nuevo)
          Campo(
            _tipo != 'remolque' ? tr('Kilometraje') : tr('Kilometraje (opcional)'),
            TextField(
              key: const Key('km-inicial'),
              controller: _km,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
              onChanged: limpiar,
              decoration: InputDecoration(suffixText: siglaDistancia),
            ),
          ),
        if (!nuevo && _tipo != 'remolque' && !(ref.watch(sesionProvider)?.individual ?? false))
          Campo(
            tr('Conductor'),
            conductores.isEmpty
                ? Text(tr('No hay conductores registrados. El administrador los crea.'), style: textos.bodySmall)
                : Opciones<String?>(
                    opciones: {null: tr('Nadie'), for (final c in conductores) c.id: c.nombre},
                    elegida: _conductor,
                    alElegir: (c) => setState(() => _conductor = c),
                  ),
          ),
        texto(tr('Marca (opcional)'), 'marca', _marca),
        if (_tipo != 'remolque') _sugerir({for (final m in modelos) m.marca}, _marca, (m) => _marca.text = m),
        texto(tr('Modelo (opcional)'), 'modelo', _modelo),
        if (_tipo != 'remolque')
          _sugerir({for (final m in deMarca) m.modelo}, _modelo, (nombre) {
            final m = deMarca.firstWhere((x) => x.modelo == nombre);
            _modelo.text = nombre;
            if (nuevo) {
              _suspension = m.suspension ?? _suspension;
              _combustible = m.combustible ?? _combustible;
              _frenos = m.frenos ?? _frenos;
            }
          }),
        if (ejesDe(_tipo).length > 1)
          Campo(
            tr('Ejes'),
            Opciones(
              opciones: ejesDe(_tipo),
              elegida: _ejes,
              alElegir: (e) => setState(() {
                _ejes = e;
                _error = null;
              }),
            ),
          ),
        Campo(
          _tipo == 'bus' ? tr('Suspensión') : tr('Suspensión trasera'),
          Opciones(
            opciones: suspensiones,
            elegida: _suspension,
            alElegir: (s) => setState(() {
              _suspension = s;
              _error = null;
            }),
          ),
        ),
        const SizedBox(height: 8),
        Text(tr('Mírela en el vehículo: un mismo modelo puede venir con cualquiera de las dos.'), style: textos.bodySmall),
        if (preguntaFrenos(_tipo))
          Campo(
            tr('Frenos'),
            Opciones(
              opciones: frenos,
              elegida: _frenos,
              alElegir: (x) => setState(() {
                _frenos = x;
                _error = null;
              }),
            ),
          ),
        if (_tipo != 'remolque')
          Campo(
            tr('Combustible'),
            Opciones(opciones: combustiblesDe(_tipo), elegida: _combustible, alElegir: (c) => setState(() => _combustible = c)),
          ),
        if (_tipo != 'remolque') ...[
          texto(tr('Motor (opcional)'), 'motor', _motor),
          _sugerir((ref.watch(fichaTecnicaProvider).value?.motoresDe(_marca.text) ?? const []).toSet(), _motor, (m) => _motor.text = m),
        ],
        texto(tr('Año (opcional)'), 'anio', _anio, max: 4, teclado: TextInputType.number),
        texto(tr('VIN (opcional)'), 'vin', _vin, max: 40),
        if (nuevo && ejesDe(_tipo).length == 1)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(tr('Se crea con el diagrama de ejes 3S2, el único disponible para este tipo.'), style: textos.bodySmall),
          )
        else if (!nuevo)
          Padding(
            padding: const EdgeInsets.only(top: 28),
            child: OutlinedButton(onPressed: _guardando ? null : () => _darDeBaja(_antes!), child: Text(tr('Dar de baja'))),
          ),
      ],
    );
  }
}

Map<String, String> ejesDe(String tipo) => {
  for (final MapEntry(key: codigo, value: (tipos, _)) in configuraciones.entries)
    if (tipos.contains(tipo)) codigo: nombreEjes(codigo, tipo),
};
