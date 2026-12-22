import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../cuenta/pantalla_por_enviar.dart' show confirmar;
import '../registros/formulario.dart';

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
  String _tipo = 'tractocamion';
  String? _conductor;
  FlotaResult? _antes;
  bool _guardando = false;
  String? _error;

  /// Un vehículo dado de baja con la placa que se escribió.
  String? _deBaja;

  @override
  void dispose() {
    for (final c in [_placa, _km, _marca, _modelo, _anio, _vin]) {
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
    final km = int.tryParse(_km.text);
    final nuevo = widget.id == null;
    final error = !RegExp(r'^[A-Z0-9]{5,7}$').hasMatch(p)
        ? 'La placa tiene entre 5 y 7 letras o números.'
        : _anio.text.isNotEmpty && (anio == null || anio < 1950 || anio > DateTime.now().year + 1)
        ? 'Revise el año del modelo.'
        : nuevo && _tipo == 'tractocamion' && (km == null || km <= 0)
        ? 'Escriba el kilometraje que marca el tablero. Desde ahí se programan las tareas.'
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
      return _fallar('${placa(p)} ya está ${repetido.activo ? 'en la flota' : 'registrado, pero dado de baja'}.');
    }
    final datos = {'placa': p, 'marca': _texto(_marca), 'modelo': _texto(_modelo), 'anio': anio, 'vin': _texto(_vin)};
    if (nuevo) return _crear(espacio, datos, km);

    final antes = _antes!;
    final viejos = {'placa': antes.placa, 'marca': antes.marca, 'modelo': antes.modelo, 'anio': antes.anio, 'vin': antes.vin};
    // Solo lo que cambió, para no pisar lo que otra persona haya editado.
    final cambios = {
      for (final MapEntry(:key, :value) in datos.entries)
        if (value != viejos[key]) key: value,
      if (_conductor != antes.conductorId) 'conductor_id': _conductor,
    };
    if (cambios.isNotEmpty) await _enviar(espacio, _id, cambios, 'Datos del vehículo', p);
    _salir('Datos guardados');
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
        'configuracion': '3S2',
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
      SnackBar(content: Text(ya == null ? 'Vehículo registrado. Aparece en la flota al sincronizar.' : 'Vehículo registrado')),
    );
    ya == null ? context.pop() : context.pushReplacement('/vehiculo/$_id');
  }

  void _salir(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
    context.pop();
  }

  Future<void> _reactivar() async {
    final espacio = await ref.read(espacioProvider.future);
    await _enviar(espacio, _deBaja!, {'activo': true}, 'Volver a activar', _placa.text);
    _salir('${placa(_placa.text)} volvió a la flota');
  }

  Future<void> _darDeBaja(FlotaResult v) async {
    final si = await confirmar(
      context,
      '¿Dar de baja ${placa(v.placa)}?',
      'Sale de la flota y de los vencimientos. Su historial se conserva y se puede volver a activar registrando la misma placa.',
      'Dar de baja',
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
      titulo: 'Dar de baja',
      detalle: placa(v.placa),
    );
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${placa(v.placa)} quedó dado de baja')));
    context.go('/flota');
  }

  @override
  Widget build(BuildContext context) {
    final nuevo = widget.id == null;
    if (!nuevo && _antes == null) {
      final v = ref.watch(flotaProvider).value?.where((x) => x.datos.id == widget.id).firstOrNull?.datos;
      if (v == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      _antes = v;
      _tipo = v.tipo;
      _conductor = v.conductorId;
      _placa.text = v.placa;
      _marca.text = v.marca ?? '';
      _modelo.text = v.modelo ?? '';
      _anio.text = v.anio?.toString() ?? '';
      _vin.text = v.vin ?? '';
    }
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
      titulo: nuevo ? 'Registrar vehículo' : 'Editar ${placa(_antes!.placa)}',
      detalle: nuevo ? 'Necesita señal: el servidor crea sus posiciones y sus primeras tareas.' : 'Se guarda aunque no haya señal.',
      accion: _guardando ? 'Guardando…' : (nuevo ? 'Registrar vehículo' : 'Guardar datos'),
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        if (nuevo)
          Campo(
            'Qué es',
            Opciones(
              opciones: const {'tractocamion': 'Tractocamión', 'remolque': 'Remolque'},
              elegida: _tipo,
              alElegir: (t) => setState(() {
                _tipo = t;
                _error = null;
              }),
            ),
          ),
        Campo(
          'Placa',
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
            child: OutlinedButton(onPressed: _reactivar, child: const Text('Volver a activarlo')),
          ),
        if (nuevo)
          Campo(
            _tipo == 'tractocamion' ? 'Kilometraje' : 'Kilometraje (opcional)',
            TextField(
              key: const Key('km-inicial'),
              controller: _km,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
              onChanged: limpiar,
              decoration: const InputDecoration(suffixText: 'km'),
            ),
          ),
        if (!nuevo && _tipo == 'tractocamion' && !(ref.watch(sesionProvider)?.individual ?? false))
          Campo(
            'Conductor',
            conductores.isEmpty
                ? Text('No hay conductores registrados. El administrador los crea.', style: textos.bodySmall)
                : Opciones<String?>(
                    opciones: {null: 'Nadie', for (final c in conductores) c.id: c.nombre},
                    elegida: _conductor,
                    alElegir: (c) => setState(() => _conductor = c),
                  ),
          ),
        texto('Marca (opcional)', 'marca', _marca),
        texto('Modelo (opcional)', 'modelo', _modelo),
        texto('Año (opcional)', 'anio', _anio, max: 4, teclado: TextInputType.number),
        texto('VIN (opcional)', 'vin', _vin, max: 40),
        if (nuevo)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text('Se crea con el diagrama 3S2, el único disponible por ahora.', style: textos.bodySmall),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 28),
            child: OutlinedButton(onPressed: _guardando ? null : () => _darDeBaja(_antes!), child: const Text('Dar de baja')),
          ),
      ],
    );
  }
}
