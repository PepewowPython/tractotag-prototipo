import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/administracion.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

import '../cuenta/pantalla_plan.dart' show puedeRegistrar;
import '../cuenta/pantalla_por_enviar.dart' show confirmar;
import '../registros/formulario.dart';
import 'comun.dart';

/// SOAT, técnico-mecánica, pólizas y licencias, lo que vence primero arriba (RF-55). Con [vehiculo], solo los suyos.
class PantallaPapeles extends ConsumerWidget {
  const PantallaPapeles({this.vehiculo, super.key});
  final String? vehiculo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sesionProvider);
    final todos = ref.watch(papelesProvider).value;
    if (s == null || todos == null) return const SinDatos(null);
    final papeles = [
      for (final p in todos)
        if (vehiculo == null || p.vehiculoId == vehiculo) p,
    ];
    final v = ref.watch(flotaProvider).value?.where((x) => x.datos.id == vehiculo).firstOrNull?.datos;
    final hoy = DateTime.now();
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: s.editaFlota
          ? BarraAccion(
              child: FilledButton(
                onPressed: () => context.push(vehiculo == null ? '/papel-nuevo' : '/papel-nuevo?vehiculo=$vehiculo'),
                child: Text(tr('Agregar un papel')),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Encabezado(
            v == null ? tr('Papeles') : tr('Papeles de {0}', [placa(v.placa).replaceAll(' ', '\u00a0')]),
            detalle: tr('La app avisa {0} días antes de que venzan.', [diasAvisoPapel]),
          ),
          if (papeles.isEmpty)
            Padding(
              padding: const EdgeInsets.all(Medidas.margen),
              child: Text(
                s.editaFlota
                    ? tr('Agregue el SOAT, la técnico-mecánica, la póliza y las licencias.')
                    : tr('Todavía no hay papeles registrados.'),
              ),
            ),
          for (final p in papeles)
            FilaValor(
              nombrePapel(p),
              detalles: [
                if (vehiculo == null) p.placa == null ? p.persona! : placa(p.placa!),
                if (p.entidad != null || p.numero != null) [?p.entidad, ?p.numero].join(', '),
              ],
              estado: (estadoPapel(p.vence, hoy), cuandoVence(p.vence, hoy)),
              alTocar: s.editaFlota ? () => context.push('/papel/${p.id}/editar') : null,
              linea: p != papeles.last,
            ),
        ],
      ),
    );
  }
}

/// Agregar un papel, o ponerle la fecha nueva cuando se renueva. La anterior queda en la bitácora.
class FormularioPapel extends ConsumerStatefulWidget {
  const FormularioPapel({this.id, this.vehiculo, super.key});
  final String? id;
  final String? vehiculo;

  @override
  ConsumerState<FormularioPapel> createState() => _FormularioPapelState();
}

class _FormularioPapelState extends ConsumerState<FormularioPapel> {
  final _nombre = TextEditingController();
  final _numero = TextEditingController();
  final _entidad = TextEditingController();
  late String? _vehiculo = widget.vehiculo;
  String? _persona;
  bool _dePersona = false;
  String? _tipo;
  DateTime? _vence;
  PapelesResult? _antes;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_nombre, _numero, _entidad]) {
      c.dispose();
    }
    super.dispose();
  }

  void _limpiar() => setState(() => _error = null);

  Future<void> _guardar() async {
    final a = _antes;
    String? texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final error = a == null && !_dePersona && _vehiculo == null
        ? tr('Elija el vehículo.')
        : a == null && _dePersona && _persona == null
        ? tr('Elija el conductor.')
        : !_dePersona && _tipo == null
        ? tr('Elija qué papel es.')
        : _tipo == 'otro' && texto(_nombre) == null
        ? tr('Escriba qué papel es.')
        : _vence == null
        ? tr('Elija cuándo vence.')
        : null;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;
    final datos = <String, Object?>{
      'vence': dia(_vence!),
      if (!_dePersona) ...{'numero': texto(_numero), 'entidad': texto(_entidad), if (_tipo == 'otro') 'nombre': texto(_nombre)},
    };
    final viejos = {'vence': a?.vence.substring(0, 10), 'numero': a?.numero, 'entidad': a?.entidad, 'nombre': a?.nombre};
    final cambios = {
      if (a == null) ...{
        'tipo': _dePersona ? 'licencia' : _tipo,
        _dePersona ? 'usuario_id' : 'vehiculo_id': _dePersona ? _persona : _vehiculo,
      },
      for (final MapEntry(:key, :value) in datos.entries)
        if (value != viejos[key]) key: value,
    };
    if (cambios.isNotEmpty) await _escribir(cambios, tr('Papel guardado'));
    if (mounted) context.pop();
  }

  Future<void> _escribir(Map<String, Object?> cambios, String aviso) {
    final a = _antes;
    final tipo = a == null ? (_dePersona ? tr('Licencia de conducción') : tiposPapel[_tipo]!) : nombrePapel(a);
    final conductor = ref.read(conductoresProvider).value?.where((c) => c.id == _persona).firstOrNull?.nombre;
    final v = ref.read(flotaProvider).value?.where((x) => x.datos.id == _vehiculo).firstOrNull?.datos.placa;
    return guardarYAvisar(
      context,
      ref,
      [CambioLocal('documentos', a == null ? 'insert' : 'update', a?.id ?? nuevoId(), cambios)],
      titulo: tipo,
      detalle: a?.persona ?? conductor ?? placa(a?.placa ?? v ?? ''),
      aviso: aviso,
    );
  }

  Future<void> _quitar() async {
    if (!await confirmar(context, tr('¿Quitar este papel?'), tr('Deja de avisar. Queda en el historial.'), tr('Quitar')) || !mounted) {
      return;
    }
    await _escribir(const {'activo': false}, tr('Papel quitado'));
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.id != null && _antes == null) {
      final p = ref.watch(papelesProvider).value?.where((x) => x.id == widget.id).firstOrNull;
      if (p == null) return SinDatos(ref.watch(papelesProvider).value == null ? null : tr('Este papel ya no está.'));
      _antes = p;
      _dePersona = p.usuarioId != null;
      _tipo = p.tipo;
      _nombre.text = p.nombre ?? '';
      _numero.text = p.numero ?? '';
      _entidad.text = p.entidad ?? '';
      _vence = DateTime.parse(p.vence);
    }
    final a = _antes;
    final hoy = DateTime.now();
    final conductores = ref.watch(conductoresProvider).value ?? const <ConductoresResult>[];
    return Formulario(
      titulo: a == null ? tr('Agregar un papel') : nombrePapel(a),
      detalle: a == null ? tr('La app avisa {0} días antes de que venza.', [diasAvisoPapel]) : (a.persona ?? placa(a.placa!)),
      accion: tr('Guardar papel'),
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        if (a == null && widget.vehiculo == null && conductores.isNotEmpty)
          Campo(
            tr('¿De quién es?'),
            Opciones(
              opciones: {false: tr('De un vehículo'), true: tr('De un conductor')},
              elegida: _dePersona,
              alElegir: (x) => setState(() {
                _dePersona = x;
                _error = null;
              }),
            ),
          ),
        if (a == null && widget.vehiculo == null)
          _dePersona
              ? Campo(
                  tr('Conductor'),
                  Opciones(
                    opciones: {for (final c in conductores) c.id: c.nombre},
                    elegida: _persona,
                    alElegir: (x) => setState(() {
                      _persona = x;
                      _error = null;
                    }),
                  ),
                )
              : Campo(
                  tr('Vehículo'),
                  ElegirVehiculo(
                    elegido: _vehiculo,
                    ninguno: tr('Elegir'),
                    alElegir: (x) => setState(() {
                      _vehiculo = x;
                      _error = null;
                    }),
                  ),
                ),
        if (a == null && !_dePersona)
          Campo(
            tr('Papel'),
            Opciones(
              opciones: tiposPapel,
              elegida: _tipo,
              alElegir: (x) => setState(() {
                _tipo = x;
                _error = null;
              }),
            ),
          ),
        if (_dePersona) ...[
          const SizedBox(height: 16),
          Aviso(tr('De la licencia solo se guarda cuándo vence. No anote el número de documento.')),
        ] else ...[
          if (_tipo == 'otro') campoTexto(tr('¿Qué papel es?'), 'nombre', _nombre, alCambiar: _limpiar, maximo: 60),
          campoTexto(tr('Número (opcional)'), 'numero', _numero, alCambiar: _limpiar, maximo: 40),
          campoTexto(
            tr('Entidad (opcional)'),
            'entidad',
            _entidad,
            alCambiar: _limpiar,
            maximo: 60,
            ayuda: tr('Aseguradora o centro de diagnóstico'),
          ),
        ],
        Campo(
          tr('Vence'),
          BotonFecha(
            _vence,
            desde: DateTime(hoy.year - 5),
            hasta: DateTime(hoy.year + 20),
            alElegir: (f) => setState(() {
              _vence = f;
              _error = null;
            }),
          ),
        ),
        if (a != null) ...[
          const SizedBox(height: 28),
          OutlinedButton(onPressed: _guardando ? null : _quitar, child: Text(tr('Quitar este papel'))),
        ],
      ],
    );
  }
}

/// Sacar un vehículo de servicio, o devolverlo. Lo ven todos en Flota y cuenta en el resumen.
Future<void> cambiarServicio(BuildContext context, WidgetRef ref, FlotaResult v) async {
  if (!puedeRegistrar(context)) return;
  final parado = v.paradoDesde != null;
  final String? motivo;
  if (parado) {
    if (!await confirmar(
      context,
      tr('¿Ya está en servicio?'),
      tr('{0} deja de aparecer como parado.', [placa(v.placa)]),
      tr('Volver a servicio'),
    )) {
      return;
    }
    motivo = null;
  } else {
    motivo = await pedirTexto(
      context,
      titulo: tr('Sacar de servicio'),
      detalle: tr('¿Por qué está parado? Todos lo verán en Flota.'),
      accion: tr('Sacar de servicio'),
    );
    if (motivo == null) return;
  }
  if (!context.mounted) return;
  await guardarYAvisar(
    context,
    ref,
    [
      CambioLocal('vehiculos', 'update', v.id, {'parado_desde': parado ? null : dia(DateTime.now()), 'parado_motivo': motivo}),
    ],
    titulo: parado ? tr('Vuelve a servicio') : tr('Fuera de servicio'),
    detalle: placa(v.placa),
    aviso: parado ? tr('{0} está en servicio', [placa(v.placa)]) : tr('{0} quedó fuera de servicio', [placa(v.placa)]),
  );
}

/// "Fuera de servicio hace 3 días: motor"
String textoParado(FlotaResult v, DateTime hoy) {
  final dias = -diasPara(v.paradoDesde!, hoy);
  final hace = switch (dias) {
    <= 0 => tr('Fuera de servicio desde hoy'),
    1 => tr('Fuera de servicio desde ayer'),
    _ => tr('Fuera de servicio hace {0} días', [dias]),
  };
  return v.paradoMotivo == null ? hace : '$hace: ${v.paradoMotivo}';
}
