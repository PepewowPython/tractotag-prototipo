import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/administracion.dart' show categoriasGasto;
import '../../core/domain/facturas.dart';
import '../../core/domain/identificacion.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../cuenta/pantalla_plan.dart' show puedeRegistrar;
import '../piezas/costos.dart' show pesos;
import '../piezas/precios.dart' show ProveedoresSugeridos, proveedorConocido, proveedorPara;
import '../registros/formulario.dart';
import 'comun.dart';

/// Las facturas de compra (CAM-29): cada una con su proveedor, su IVA, cómo se pagó y lo que le falta para el contador.
class PantallaFacturas extends ConsumerWidget {
  const PantallaFacturas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final facturas = ref.watch(facturasProvider).value;
    if (facturas == null) return const SinDatos(null);
    final falta = FaltaEnFacturas(facturas);
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: FilledButton(onPressed: () => context.push('/factura/nueva'), child: Text(tr('Anotar una factura'))),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Encabezado(
            tr('Facturas de compra'),
            detalle: tr(
              'Cada factura junta los repuestos y gastos que llegaron en ella. Anote el tipo de soporte, el IVA y cómo se pagó: es lo que pregunta el contador.',
            ),
            hijos: [
              if (falta.vigentes.isNotEmpty) ...[
                const SizedBox(height: 12),
                falta.porCompletar == 0
                    ? TextoEstado(Estado.verde, texto: tr('Todas completas'))
                    : TextoEstado(Estado.amarillo, texto: tr('{0} de {1} por completar', [falta.porCompletar, falta.vigentes.length])),
              ],
            ],
          ),
          if (facturas.isEmpty)
            Padding(
              padding: const EdgeInsets.all(Medidas.margen),
              child: Text(tr('Todavía no hay facturas. Se crean solas al escribir el número de factura en un repuesto o un gasto.')),
            ),
          for (final (i, f) in facturas.indexed)
            FilaValor(
              [f.numero, ?f.proveedor].join(' · '),
              detalles: [
                [fechaCorta(DateTime.parse(f.fecha)), ?tiposSoporte[f.tipoSoporte], ?formasPago[f.formaPago]].join(', '),
                _loQueTrae(f),
                if (f.anuladoPor != null) tr('Anulada: {0}', [f.motivoAnulacion ?? '']),
              ],
              valor: f.totalCop == null ? null : pesos(f.totalCop!.round()),
              estado: _estado(f),
              alTocar: () => context.push('/factura/${f.id}'),
              linea: i + 1 < facturas.length,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 16, Medidas.margen, 0),
            child: Text(tr('Tractotag no envía nada a la DIAN: estos datos son para su contador.'), style: textos.bodySmall),
          ),
        ],
      ),
    );
  }
}

/// Lo que se marca debajo de una factura: que no se acepta, lo que le falta o nada.
(Estado, String)? _estado(LasFacturasResult f) {
  if (f.anuladoPor != null) return null;
  if (efectivoQueNoSeAcepta(formaPago: f.formaPago, total: f.totalCop, fecha: f.fecha)) {
    return (Estado.rojo, tr('En efectivo desde 100 UVT: no se acepta como costo'));
  }
  final falta = faltaEnFactura(f);
  return falta.isEmpty ? null : (Estado.amarillo, falta.join(', '));
}

/// "2 repuestos, 1 gasto: $ 480.000"
String _loQueTrae(LasFacturasResult f) {
  final partes = [
    if (f.repuestos == 1) tr('1 repuesto') else if (f.repuestos > 1) tr('{0} repuestos', [f.repuestos]),
    if (f.gastos == 1) tr('1 gasto') else if (f.gastos > 1) tr('{0} gastos', [f.gastos]),
  ];
  if (partes.isEmpty) return tr('Sin repuestos ni gastos');
  return '${partes.join(', ')}: ${pesos((f.valorRepuestos + f.valorGastos).round())}';
}

/// Anotar una factura o completar la que se creó sola desde un repuesto o un gasto.
class FormularioFactura extends ConsumerStatefulWidget {
  const FormularioFactura({this.id, super.key});
  final String? id;

  @override
  ConsumerState<FormularioFactura> createState() => _FormularioFacturaState();
}

class _FormularioFacturaState extends ConsumerState<FormularioFactura> {
  final _numero = TextEditingController();
  final _proveedor = TextEditingController();
  final _nit = TextEditingController();
  final _subtotal = TextEditingController();
  final _iva = TextEditingController();
  final _total = TextEditingController();
  final _retencion = TextEditingController();
  final _codigo = TextEditingController();
  final _direccion = TextEditingController();
  final _municipio = TextEditingController();
  DateTime _fecha = DateTime.now();
  String? _soporte;
  String? _pago;
  String? _tipoDocumento;
  LasFacturasResult? _antes;
  Proveedore? _delProveedor;
  bool _cargada = false;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_numero, _proveedor, _nit, _subtotal, _iva, _total, _retencion, _codigo, _direccion, _municipio]) {
      c.dispose();
    }
    super.dispose();
  }

  void _limpiar() => setState(() => _error = null);

  /// El total sale solo de subtotal más IVA, mientras la persona no lo escriba distinto.
  void _sumar() {
    final s = int.tryParse(_subtotal.text), i = int.tryParse(_iva.text);
    if (s != null && i != null) _total.text = '${s + i}';
    _limpiar();
  }

  /// Los datos de la exógena del proveedor que se escribió, si ya se conoce. [id]: el de la factura, al abrirla.
  Future<void> _cargarProveedor(List<Proveedore> proveedores, {String? id}) async {
    final buscado = id ?? proveedorConocido(_proveedor.text, proveedores)?.id;
    if (buscado == _delProveedor?.id) return;
    final base = (await ref.read(espacioProvider.future)).base;
    final completo = buscado == null ? null : await base.elProveedor(buscado).getSingleOrNull();
    if (!mounted) return;
    setState(() {
      _delProveedor = completo;
      _nit.text = completo?.nit ?? '';
      _tipoDocumento = completo?.tipoDocumento;
      _direccion.text = completo?.direccion ?? '';
      _municipio.text = completo?.municipio ?? '';
    });
  }

  Future<void> _guardar(List<Proveedore> proveedores) async {
    if (_guardando) return;
    String? texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    int? cifra(TextEditingController c) => int.tryParse(c.text);
    final (subtotal, iva, total) = (cifra(_subtotal), cifra(_iva), cifra(_total));
    final codigo = texto(_codigo)?.replaceAll(RegExp(r'\s'), '');
    setState(() {
      _error = texto(_numero) == null
          ? tr('Escriba el número de la factura.')
          : _proveedor.text.trim().isEmpty && _nit.text.trim().isNotEmpty
          ? tr('Escriba de qué proveedor es ese NIT.')
          : subtotal != null && iva != null && total != null && subtotal + iva != total
          ? tr('El subtotal más el IVA no da el total. Revise los tres.')
          : codigo != null && !RegExp(r'^[0-9A-Za-z]{1,120}$').hasMatch(codigo)
          ? tr('El CUFE o CUDS solo lleva letras y números.')
          : errorDeNitDeProveedor(_nit.text);
      _guardando = _error == null;
    });
    if (_error != null) return;

    final (id: proveedorId, cambio: delProveedor) = proveedorPara(_proveedor.text, proveedores, nit: _nit.text.trim());
    // Los datos de la exógena van en el proveedor, no en la factura: la próxima vez salen solos.
    final nit = _nit.text.trim();
    final dv = RegExp(r'-(\d)$').firstMatch(nit)?.group(1);
    final exogena = <String, Object?>{
      'tipo_documento': _tipoDocumento ?? (dv != null ? 'nit' : null),
      'dv': dv == null ? null : int.parse(dv),
      'direccion': texto(_direccion),
      'municipio': texto(_municipio),
    };
    final conocido = _delProveedor;
    final cambiosProveedor = {
      for (final MapEntry(:key, :value) in exogena.entries)
        if (switch (key) {
              'tipo_documento' => conocido?.tipoDocumento,
              'dv' => conocido?.dv,
              'direccion' => conocido?.direccion,
              _ => conocido?.municipio,
            } !=
            value)
          key: value,
    };
    final a = _antes;
    final datos = <String, Object?>{
      'numero': texto(_numero),
      'fecha': dia(_fecha),
      'proveedor_id': proveedorId,
      'tipo_soporte': _soporte,
      'codigo_unico': codigo,
      'subtotal_cop': subtotal,
      'iva_cop': iva,
      'total_cop': total,
      'forma_pago': _pago,
      'retencion_cop': cifra(_retencion),
    };
    final viejos = a == null
        ? const <String, Object?>{}
        : {
            'numero': a.numero,
            'fecha': a.fecha.substring(0, 10),
            'proveedor_id': a.proveedorId,
            'tipo_soporte': a.tipoSoporte,
            'codigo_unico': a.codigoUnico,
            'subtotal_cop': a.subtotalCop?.round(),
            'iva_cop': a.ivaCop?.round(),
            'total_cop': a.totalCop?.round(),
            'forma_pago': a.formaPago,
            'retencion_cop': a.retencionCop?.round(),
          };
    final cambios = {
      for (final MapEntry(:key, :value) in datos.entries)
        if (a == null ? value != null : value != viejos[key]) key: value,
    };
    final nuevo = delProveedor?.operacion == 'insert';
    final delTercero = {
      for (final MapEntry(:key, :value) in cambiosProveedor.entries)
        if (!nuevo || value != null) key: value,
    };
    if (!mounted) return;
    await guardarYAvisar(
      context,
      ref,
      [
        if (delProveedor != null)
          CambioLocal('proveedores', delProveedor.operacion, delProveedor.id, {...delProveedor.datos, ...delTercero})
        else if (proveedorId != null && delTercero.isNotEmpty)
          CambioLocal('proveedores', 'update', proveedorId, delTercero),
        if (a == null || cambios.isNotEmpty) CambioLocal('facturas_compra', a == null ? 'insert' : 'update', a?.id ?? nuevoId(), cambios),
      ],
      titulo: tr('Factura {0}', [datos['numero']]),
      detalle: total == null ? '' : pesos(total),
      aviso: tr('Factura guardada'),
    );
    if (mounted) context.pop();
  }

  Future<void> _anular(LasFacturasResult f) async {
    if (!puedeRegistrar(context)) return;
    final motivo = await pedirTexto(
      context,
      titulo: tr('¿Anular esta factura?'),
      detalle: tr('No se borra: queda anulada con el motivo y deja de salir en la lista del contador. Sus repuestos y gastos no cambian.'),
      accion: tr('Anular'),
    );
    if (motivo == null || !mounted) return;
    await guardarYAvisar(
      context,
      ref,
      [
        CambioLocal(
          'facturas_compra',
          'anular',
          f.id,
          {'motivo_anulacion': motivo},
          soloLocal: {'anulado_por': ref.read(sesionProvider)!.usuarioId},
        ),
      ],
      titulo: tr('Factura anulada'),
      detalle: f.numero,
      aviso: tr('Factura anulada'),
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final facturas = ref.watch(facturasProvider).value;
    final proveedores = ref.watch(proveedoresPiezaProvider).value ?? const <Proveedore>[];
    if (facturas == null) return const SinDatos(null);
    if (!_cargada) {
      _cargada = true;
      final f = widget.id == null ? null : facturas.where((x) => x.id == widget.id).firstOrNull;
      if (widget.id != null && f == null) return SinDatos(tr('Esta factura no está en el celular.'));
      _antes = f;
      if (f != null) {
        _numero.text = f.numero;
        _proveedor.text = f.proveedor ?? '';
        _fecha = DateTime.parse(f.fecha);
        _soporte = f.tipoSoporte;
        _pago = f.formaPago;
        _codigo.text = f.codigoUnico ?? '';
        for (final (c, v) in [(_subtotal, f.subtotalCop), (_iva, f.ivaCop), (_total, f.totalCop), (_retencion, f.retencionCop)]) {
          c.text = '${v?.round() ?? ''}';
        }
        if (f.proveedorId case final id?) WidgetsBinding.instance.addPostFrameCallback((_) => _cargarProveedor(proveedores, id: id));
      }
    }
    final a = _antes;
    final textos = Theme.of(context).textTheme;
    final hoy = DateTime.now();
    final efectivo = efectivoQueNoSeAcepta(formaPago: _pago, total: double.tryParse(_total.text), fecha: dia(_fecha));
    final lineas = a == null ? null : ref.watch(loDeLaFacturaProvider(a.id)).value;
    return Formulario(
      titulo: a == null ? tr('Anotar una factura') : tr('Factura {0}', [a.numero]),
      detalle: tr('Lo que pide su contador. Tractotag no envía nada a la DIAN.'),
      accion: tr('Guardar factura'),
      alGuardar: _guardando || a?.anuladoPor != null ? null : () => _guardar(proveedores),
      error: _error,
      campos: [
        if (a?.anuladoPor != null) Aviso(tr('Anulada: {0}', [a!.motivoAnulacion ?? '']), estado: Estado.rojo),
        campoTexto(tr('Número de factura'), 'numero', _numero, alCambiar: _limpiar, maximo: 60),
        Campo(
          tr('Fecha de la factura'),
          BotonFecha(_fecha, desde: DateTime(hoy.year - 10), hasta: hoy, alElegir: (f) => setState(() => _fecha = f)),
        ),
        campoTexto(
          tr('Proveedor'),
          'proveedor',
          _proveedor,
          alCambiar: () {
            _limpiar();
            _cargarProveedor(proveedores);
          },
          maximo: 60,
        ),
        ProveedoresSugeridos(_proveedor.text, proveedores, (n) {
          setState(() => _proveedor.text = n);
          _cargarProveedor(proveedores);
        }),
        campoTexto(tr('NIT o cédula del proveedor'), 'nit', _nit, alCambiar: _limpiar, maximo: 20),
        Campo(tr('Tipo de soporte'), Opciones(opciones: tiposSoporte, elegida: _soporte, alElegir: (x) => setState(() => _soporte = x))),
        campoTexto(tr('Subtotal, sin IVA'), 'subtotal', _subtotal, alCambiar: _sumar, pesos: true),
        campoTexto(tr('IVA'), 'iva', _iva, alCambiar: _sumar, pesos: true, ayuda: tr('Si no tiene IVA, escriba 0.')),
        campoTexto(tr('Total'), 'total', _total, alCambiar: _limpiar, pesos: true),
        Campo(tr('Cómo se pagó'), Opciones(opciones: formasPago, elegida: _pago, alElegir: (x) => setState(() => _pago = x))),
        if (efectivo)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Aviso(
              tr('Un pago en efectivo desde 100 UVT no se acepta como costo ante la DIAN. Si se pagó por otro medio, cámbielo.'),
              icono: Icons.warning_amber,
              estado: Estado.rojo,
            ),
          ),
        campoTexto(
          tr('Retención que se le hizo (opcional)'),
          'retencion',
          _retencion,
          alCambiar: _limpiar,
          pesos: true,
          ayuda: tr('Escríbala como la calculó su contador. La app no la calcula.'),
        ),
        campoTexto(
          tr('CUFE o CUDS (opcional)'),
          'codigo',
          _codigo,
          alCambiar: _limpiar,
          maximo: 120,
          ayuda: tr('El código largo que trae la factura electrónica, debajo del código QR.'),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 28),
          child: Text(tr('Del proveedor, para la información exógena'), style: textos.titleMedium),
        ),
        Campo(
          tr('Tipo de documento'),
          Opciones(opciones: documentosDeTercero, elegida: _tipoDocumento, alElegir: (x) => setState(() => _tipoDocumento = x)),
        ),
        campoTexto(tr('Dirección (opcional)'), 'direccion', _direccion, alCambiar: _limpiar, maximo: 200),
        campoTexto(tr('Municipio (opcional)'), 'municipio', _municipio, alCambiar: _limpiar, maximo: 80),
        if (a != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 28),
            child: Text(tr('Lo que llegó en esta factura'), style: textos.titleMedium),
          ),
          if (lineas != null && lineas.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(tr('Todavía nada. Escriba este número de factura en un repuesto o un gasto.'), style: textos.bodySmall),
            ),
          for (final l in lineas ?? const <LoDeLaFacturaResult>[])
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l.que == 'repuesto' ? trDato(l.nombre) : categoriasGasto[l.nombre] ?? l.nombre, style: textos.bodyMedium),
                  ),
                  Text(l.valor == null ? tr('Sin precio') : pesos(l.valor!.round()), style: textos.bodyMedium),
                ],
              ),
            ),
          if (a.anuladoPor == null)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => _anular(a),
                  child: Text(tr('Anular factura')),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
