import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/distancia.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/domain/precios.dart';
import '../piezas/precios.dart';
import '../piezas/sugerencias.dart';
import 'campo_fotos.dart';
import 'formulario.dart';
import '../../core/idioma.dart';

/// Todo lo que necesita el formulario, leído de la base local una sola vez.
class _Datos {
  const _Datos(this.posicion, this.tipos, this.sale, this.piezas, this.derivadas);
  final Posicione posicion;
  final List<TiposPiezaData> tipos;
  final PiezaInstaladaResult? sale;
  final List<PiezasDeTipoResult> piezas;
  final List<DerivadasDeResult> derivadas;
}

final _datosProvider = FutureProvider.autoDispose.family<_Datos?, String>((ref, id) async {
  final base = (await ref.watch(espacioProvider.future)).base;
  final p = await (base.select(base.posiciones)..where((x) => x.id.equals(id))).getSingleOrNull();
  if (p == null) return null;
  final tipos = await base.tiposPara(p.tipo).get();
  if (!permiteCambio(p.tipo, tipos.length)) return null;
  return _Datos(
    p,
    tipos,
    await base.piezaInstalada(id).getSingleOrNull(),
    await base.piezasDeTipo([for (final t in tipos) t.id]).get(),
    await base.derivadasDe(p.tipo, p.vehiculoId).get(),
  );
}, retry: (_, _) => null);

/// En el motor o en el freno caben varias piezas a la vez, pero la base solo admite una instalada por posición: cambiar el filtro
/// de aire retiraría el de aceite. Esas posiciones se ofrecen solo si el catálogo tiene una única clase para ellas.
bool permiteCambio(String tipoPosicion, int clases) =>
    clases == 1 || (clases > 1 && !const {'MOT', 'FRE', 'AIR', 'LUC'}.contains(tipoPosicion));

/// Código para una pieza que no trae uno. Sin letras ni números que se confundan al leerlos o dictarlos.
String codigoInterno([Random? azar]) {
  const letras = '23456789ABCDEFGHJKMNPQRSTVWXYZ';
  final r = azar ?? Random.secure();
  return 'INT-${[for (var i = 0; i < 6; i++) letras[r.nextInt(letras.length)]].join()}';
}

/// "Llanta exterior, eje 2, lado izquierdo" → "llanta exterior"
/// Se guarda en español.
const _rotacion = 'Rotación';

String _nombre(Posicione p) => enFrase(trDato(p.nombre.split(RegExp(r', eje| \(')).first));

class PantallaCambio extends ConsumerStatefulWidget {
  const PantallaCambio(this.posicionId, {super.key});
  final String posicionId;

  @override
  ConsumerState<PantallaCambio> createState() => _PantallaCambioState();
}

class _PantallaCambioState extends ConsumerState<PantallaCambio> {
  final _abierto = DateTime.now();
  final _codigo = TextEditingController();
  final _marca = TextEditingController();
  final _referencia = TextEditingController();
  final _km = TextEditingController();
  final _costo = TextEditingController();
  final _remanente = TextEditingController();

  /// El precio que se tocó en la lista. El técnico no escribe precios: el suyo sale de aquí.
  PrecioVisto? _elegido;

  /// Solo se anota lo que el vehículo ya traía: no es un trabajo, así que no programa requinteo.
  bool _yaEstaba = false;
  DateTime? _desde;
  List<FotoTomada> _fotos = const [];
  String? _motivo;
  String? _tipoId;
  bool _guardando = false;
  bool _kmPuesto = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_codigo, _marca, _referencia, _km, _costo, _remanente]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Una sola clase, la elegida o la misma de la pieza que sale.
  TiposPiezaData? _tipo(_Datos d) =>
      d.tipos.length == 1 ? d.tipos.single : d.tipos.where((t) => t.id == (_tipoId ?? d.sale?.tipoPiezaId)).firstOrNull;

  /// Cambió la marca o la referencia: el precio que se había tocado ya no es de este repuesto.
  void _otroRepuesto() => setState(() {
    if (_elegido != null && _costo.text == '${_elegido!.precio.round()}') _costo.clear();
    _elegido = null;
    _error = null;
  });

  String get _escrito => _codigo.text.trim().toUpperCase();

  Future<void> _guardar(_Datos d, FlotaResult v) async {
    // Revisar el código toma un momento: un segundo toque no puede guardar otra vez.
    if (_guardando) return;
    _guardando = true;
    final sale = d.sale;
    final existente = d.piezas.where((p) => p.codigo!.toUpperCase() == _escrito).firstOrNull;
    final km = leerKm(_km.text, antes: v.km);
    final espacio = await ref.read(espacioProvider.future);
    final base = espacio.base;
    final error = sale != null && _motivo == null
        ? tr('Elija por qué se retira la pieza que sale.')
        : existente != null && existente.id == sale?.piezaId
        ? tr('Esa es la pieza que sale. Escriba el código de la que entra.')
        : existente == null && _escrito.isNotEmpty && await base.codigoUsado(_escrito).getSingle() > 0
        ? tr('El código {0} ya es de otra clase de pieza. Revíselo.', [_escrito])
        : existente == null && _tipo(d) == null
        ? tr('Elija qué clase de pieza entra.')
        : km == null || km <= 0
        ? tr('Escriba el kilometraje que marca el tablero.')
        : sale != null && km < sale.kmDesde
        ? tr('La pieza que sale se instaló a los {0} km. El kilometraje no puede ser menor.', [distancia(sale.kmDesde)])
        : _yaEstaba && km > v.km
        ? tr('Va en {0} km. Si ya estaba puesto, se instaló antes de ese kilometraje.', [distancia(v.km)])
        : null;
    if (!mounted) return;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;

    final usuario = ref.read(sesionProvider)!.usuarioId;
    final ahora = DateTime.now().toUtc().toIso8601String();
    final entra = existente?.id ?? nuevoId();
    final id = nuevoId();
    final desde = _yaEstaba ? (_desde ?? DateTime.now()).toUtc().toIso8601String() : ahora;
    final costo = ref.read(sesionProvider)!.editaFlota ? int.tryParse(_costo.text) : _elegido?.precio.round();
    final remanente = num.tryParse(_remanente.text.replaceAll(',', '.'));
    String? texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    // El orden importa: la posición debe quedar libre antes de instalar la que entra (docs/sincronizacion.md).
    await base.guardar(
      [
        if (km! > v.km) lecturaKm(v.id, km, ahora, usuario),
        if (existente == null)
          CambioLocal(
            'piezas',
            'insert',
            entra,
            {
              'tipo_pieza_id': _tipo(d)!.id,
              'codigo': _escrito.isEmpty ? codigoInterno() : _escrito,
              'marca': ?texto(_marca),
              'referencia': ?texto(_referencia),
              'costo_cop': ?costo,
              'proveedor_id': ?_elegido?.proveedorId,
            },
            soloLocal: {'estado': 'instalada'},
          ),
        if (sale != null)
          CambioLocal('instalaciones', 'cerrar', sale.instalacion, {'hasta': ahora, 'km_hasta': km, 'motivo_retiro': _motivo}),
        // RF-09: si está puesta en otro lado, se retira de allí en el mismo registro y conserva su historial.
        if (existente?.instalacion case final otra?)
          CambioLocal('instalaciones', 'cerrar', otra, {
            'hasta': ahora,
            'km_hasta': max(existente!.kmDesde!, existente.vehiculoId == v.id ? km : existente.kmActual!),
            'motivo_retiro': _rotacion,
          }),
        CambioLocal(
          'instalaciones',
          'insert',
          nuevoId(),
          {'pieza_id': entra, 'posicion_id': d.posicion.id, 'desde': desde, 'km_desde': km},
          soloLocal: {'por_revisar': false},
        ),
        if (!_yaEstaba)
          CambioLocal('intervenciones', 'insert', id, {
            'vehiculo_id': v.id,
            'posicion_id': d.posicion.id,
            'tipo': 'cambio_pieza',
            'pieza_sale_id': ?sale?.piezaId,
            'pieza_entra_id': entra,
            'km': km,
            'realizado_en': ahora,
            'realizado_por': usuario,
            'segundos_registro': ?segundosDesde(_abierto),
            if (sale != null && remanente != null) 'mediciones': {'remanente_mm': remanente},
          }),
      ],
      titulo: _yaEstaba ? tr('Repuesto instalado') : tr('Cambio de {0}', [_nombre(d.posicion)]),
      detalle: [placa(v.placa), trDato(d.posicion.nombre)].join(', '),
      fotos: _yaEstaba ? const [] : _fotos,
      fotosDe: ('intervencion_id', id),
    );
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_yaEstaba ? tr('Repuesto guardado en el celular') : tr('Cambio guardado en el celular'))));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final lectura = ref.watch(_datosProvider(widget.posicionId));
    final flota = ref.watch(flotaProvider).value;
    final d = lectura.value;
    final v = flota?.where((x) => x.datos.id == d?.posicion.vehiculoId).firstOrNull?.datos;
    if (d == null || v == null) {
      return Scaffold(
        appBar: AppBar(),
        body: lectura.isLoading || flota == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: EdgeInsets.all(Medidas.margen),
                child: Aviso(tr('En esta posición todavía no se pueden registrar cambios desde la app.')),
              ),
      );
    }
    if (!_kmPuesto) {
      _kmPuesto = true;
      _km.text = '${aUnidad(v.km)}';
    }
    final sale = d.sale;
    final existente = d.piezas.where((p) => p.codigo!.toUpperCase() == _escrito).firstOrNull;
    final libres = [
      if (existente == null)
        for (final p in d.piezas)
          if (p.placa == null && p.id != sale?.piezaId && p.codigo!.toUpperCase().contains(_escrito)) p,
    ];
    final km = leerKm(_km.text, antes: v.km);
    void limpiar() => setState(() => _error = null);

    return Formulario(
      titulo: sale == null ? tr('Registrar {0}', [_nombre(d.posicion)]) : tr('Cambiar {0}', [_nombre(d.posicion)]),
      detalle: [placa(v.placa), trDato(d.posicion.nombre)].join(', '),
      accion: _yaEstaba ? tr('Guardar repuesto') : tr('Guardar cambio'),
      alGuardar: _guardando ? null : () => _guardar(d, v),
      error: _error,
      campos: [
        Campo(
          tr('Sale'),
          Text(
            sale == null
                ? tr('No hay un repuesto registrado aquí. Solo se anota el que entra.')
                : [
                    sale.codigo ?? tr('Sin código'),
                    ?sale.marca,
                    ?sale.referencia,
                    tr('desde los {0} km', [distancia(sale.kmDesde)]),
                  ].join(', '),
            style: textos.bodyMedium,
          ),
        ),
        if (sale == null)
          Campo(
            tr('¿Cuándo se instaló?'),
            Opciones(
              opciones: {false: tr('Se instala ahora'), true: tr('Ya estaba puesto')},
              elegida: _yaEstaba,
              alElegir: (y) => setState(() {
                _yaEstaba = y;
                _error = null;
              }),
            ),
          ),
        if (_yaEstaba)
          Campo(
            tr('Fecha en que se instaló (opcional)'),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(Medidas.tactil)),
              onPressed: () async {
                final hoy = DateTime.now();
                final f = await showDatePicker(context: context, initialDate: _desde ?? hoy, firstDate: DateTime(2000), lastDate: hoy);
                if (f != null) setState(() => _desde = f);
              },
              child: Text(_desde == null ? tr('Elegir fecha') : fechaCorta(_desde!)),
            ),
          ),
        if (sale != null)
          Campo(
            tr('¿Por qué se retira?'),
            Opciones(
              opciones: {'Desgaste': tr('Desgaste'), 'Daño': tr('Daño'), 'Rotación': tr('Rotación'), 'Otro': tr('Otro')},
              elegida: _motivo,
              alElegir: (m) => setState(() {
                _motivo = m;
                _error = null;
              }),
            ),
          ),
        if ((sale == null ? null : {'LLA': tr('Labrado'), 'BAN': tr('Espesor')}[d.posicion.tipo]) case final medida?)
          Campo(
            tr('{0} que le quedaba (opcional)', [medida]),
            TextField(
              key: const Key('remanente'),
              controller: _remanente,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,2}([.,]\d?)?'))],
              decoration: const InputDecoration(suffixText: 'mm'),
            ),
          ),
        Campo(
          tr('Entra'),
          TextField(
            key: const Key('codigo'),
            controller: _codigo,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
            onChanged: (_) => limpiar(),
            decoration: InputDecoration(hintText: tr('Código de la pieza')),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          existente != null
              ? [
                  if (existente.placa != null)
                    tr('Está en {0}, {1}. Al guardar se retira de allí', [placa(existente.placa!), enFrase(trDato(existente.posicion!))])
                  else if (existente.estado == 'en_bodega')
                    tr('En bodega')
                  else
                    tr('Retirada antes'),
                  ?existente.marca,
                  ?existente.referencia,
                ].join(', ')
              : _escrito.isEmpty
              ? tr('Si no tiene código, déjelo vacío y la app le pone uno.')
              : tr('Es una pieza nueva.'),
          style: textos.bodySmall,
        ),
        for (final p in libres.take(3))
          InkWell(
            onTap: () => setState(() {
              _codigo.text = p.codigo!;
              _error = null;
            }),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Medidas.tactil),
              child: Row(
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Text([p.codigo!, ?p.marca, ?p.referencia].join(', '), style: textos.titleSmall)),
                  Text(p.estado == 'en_bodega' ? tr('En bodega') : tr('Retirada'), style: textos.bodySmall),
                ],
              ),
            ),
          ),
        if (existente == null) ...[
          if (d.tipos.length > 1)
            Campo(
              tr('Clase'),
              Opciones(
                opciones: {for (final t in d.tipos) t.id: trDato(t.nombre)},
                elegida: _tipo(d)?.id,
                alElegir: (t) => setState(() {
                  _tipoId = t;
                  _error = null;
                }),
              ),
            ),
          SugerenciasRepuesto(
            tipo: d.posicion.tipo,
            marca: _marca.text,
            vehiculo: (tipo: v.tipo, marca: v.marca, modelo: v.modelo, motor: v.motor),
            alElegir: (r) {
              _marca.text = r.marca;
              if (r.referencia != null) _referencia.text = r.referencia!;
              _otroRepuesto();
            },
          ),
          Campo(
            tr('Marca (opcional)'),
            TextField(
              key: const Key('marca'),
              controller: _marca,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              onChanged: (_) => _otroRepuesto(),
            ),
          ),
          Campo(
            tr('Referencia (opcional)'),
            TextField(
              key: const Key('referencia'),
              controller: _referencia,
              autocorrect: false,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              onChanged: (_) => _otroRepuesto(),
            ),
          ),
          PreciosDeReferencia(
            escrito: _referencia.text,
            tipos: {
              for (final t in d.tipos)
                if (_tipoId == null || t.id == _tipoId) t.id,
            },
            elegido: _elegido,
            alElegir: (p) => setState(() {
              _elegido = p;
              _tipoId = p.tipoPiezaId;
              _marca.text = p.marca;
              _referencia.text = p.referencia;
              _costo.text = '${p.precio.round()}';
              _error = null;
            }),
          ),
          if (ref.watch(sesionProvider)?.editaFlota ?? false)
            Campo(
              tr('Precio (opcional)'),
              TextField(
                key: const Key('precio'),
                controller: _costo,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                decoration: const InputDecoration(prefixText: '\$ '),
              ),
            ),
        ],
        Campo(
          _yaEstaba ? tr('Kilometraje al que se instaló') : tr('Kilometraje'),
          TextField(
            key: const Key('km-cambio'),
            controller: _km,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
            onChanged: (_) => limpiar(),
            decoration: InputDecoration(suffixText: siglaDistancia),
          ),
        ),
        if (!_yaEstaba) Campo(tr('Fotos (opcional)'), CampoFotos(fotos: _fotos, alCambiar: (f) => setState(() => _fotos = f))),
        if (km != null && !_yaEstaba)
          for (final x in d.derivadas)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Aviso(
                tr('Al enviarse se programa: {0}, a los {1} km.', [enFrase(trDato(x.nombre)), distancia(km + x.kmTrasDisparo!)]),
                icono: Icons.event_outlined,
              ),
            ),
      ],
    );
  }
}
