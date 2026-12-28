import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../registros/formulario.dart';
import '../registros/pantalla_cambio.dart' show codigoInterno;
import 'sugerencias.dart';
import '../../core/idioma.dart';

/// Registrar una pieza en bodega o corregir sus datos (RF-08). Jefe y administrador; funciona sin señal.
class FormularioPieza extends ConsumerStatefulWidget {
  const FormularioPieza({this.id, super.key});
  final String? id;

  @override
  ConsumerState<FormularioPieza> createState() => _FormularioPiezaState();
}

class _FormularioPiezaState extends ConsumerState<FormularioPieza> {
  final _codigo = TextEditingController();
  final _marca = TextEditingController();
  final _referencia = TextEditingController();
  final _proveedor = TextEditingController();
  final _lote = TextEditingController();
  final _costo = TextEditingController();
  final _cantidad = TextEditingController(text: '1');
  String? _tipo;
  DateTime? _compra;
  FichaDePiezaResult? _antes;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_codigo, _marca, _referencia, _proveedor, _lote, _costo, _cantidad]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar(List<TodosLosProveedoresResult> proveedores) async {
    // Revisar el código toma un momento: un segundo toque no puede guardar otra vez.
    if (_guardando) return;
    _guardando = true;
    final a = _antes;
    final base = (await ref.read(espacioProvider.future)).base;
    final escrito = _codigo.text.trim().toUpperCase();
    final cantidad = a == null ? int.tryParse(_cantidad.text) ?? 0 : 1;
    final repetido = escrito.isNotEmpty && escrito != a?.codigo?.toUpperCase() && await base.codigoUsado(escrito).getSingle() > 0;
    if (!mounted) return;
    final error = a == null && _tipo == null
        ? tr('Elija qué clase de repuesto es.')
        : a == null && (cantidad < 1 || cantidad > 50)
        ? tr('Se pueden registrar de 1 a 50 a la vez.')
        : a == null && cantidad > 1 && escrito.isNotEmpty
        ? tr('Para varios iguales deje el código vacío: la app le pone uno a cada uno.')
        : a != null && escrito.isEmpty
        ? tr('Escriba el código.')
        : repetido
        ? tr('El código {0} ya existe.', [escrito])
        : null;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;

    String? texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final nombre = texto(_proveedor);
    final conocido = proveedores.where((p) => p.nombre.toLowerCase() == nombre?.toLowerCase()).firstOrNull;
    final proveedor = nombre == null ? null : conocido?.id ?? nuevoId();
    final datos = <String, Object?>{
      'codigo': escrito.isEmpty ? codigoInterno() : escrito,
      'marca': texto(_marca),
      'referencia': texto(_referencia),
      'proveedor_id': proveedor,
      'lote': texto(_lote),
      'costo_cop': int.tryParse(_costo.text),
      'fecha_compra': _compra?.toIso8601String().substring(0, 10),
    };
    final viejos = a == null
        ? const <String, Object?>{}
        : {
            'codigo': a.codigo,
            'marca': a.marca,
            'referencia': a.referencia,
            'proveedor_id': a.proveedorId,
            'lote': a.lote,
            'costo_cop': a.costoCop?.round(),
            'fecha_compra': a.fechaCompra?.substring(0, 10),
          };
    final cambios = {
      if (a == null) 'tipo_pieza_id': _tipo,
      for (final MapEntry(:key, :value) in datos.entries)
        if (value != viejos[key]) key: value,
    };
    if (cambios.isNotEmpty) {
      final espacio = await ref.read(espacioProvider.future);
      await espacio.base.guardar(
        [
          if (nombre != null && conocido == null) CambioLocal('proveedores', 'insert', proveedor!, {'nombre': nombre}),
          CambioLocal('piezas', a == null ? 'insert' : 'update', a?.id ?? nuevoId(), cambios),
          for (var i = 1; i < cantidad; i++) CambioLocal('piezas', 'insert', nuevoId(), {...cambios, 'codigo': codigoInterno()}),
        ],
        titulo: a == null ? tr('Pieza nueva') : tr('Datos de la pieza'),
        detalle: '${datos['codigo']}',
      );
      espacio.motor.sincronizar().ignore();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(cantidad > 1 ? tr('{0} repuestos guardados', [cantidad]) : tr('Repuesto {0} guardado', [datos['codigo']]))),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.id != null && _antes == null) {
      final p = ref.watch(fichaPiezaProvider(widget.id!)).value;
      if (p == null) {
        return SinDatos(ref.watch(fichaPiezaProvider(widget.id!)).isLoading ? null : tr('Esta pieza no está en el celular.'));
      }
      _antes = p;
      _codigo.text = p.codigo ?? '';
      _marca.text = p.marca ?? '';
      _referencia.text = p.referencia ?? '';
      _proveedor.text = p.proveedor ?? '';
      _lote.text = p.lote ?? '';
      _costo.text = '${p.costoCop?.round() ?? ''}';
      _compra = p.fechaCompra == null ? null : DateTime.parse(p.fechaCompra!);
    }
    final a = _antes;
    final tipos = [...?ref.watch(tiposPiezaProvider).value?.where((t) => t.activo)];
    final proveedores = ref.watch(proveedoresPiezaProvider).value ?? const <TodosLosProveedoresResult>[];
    final busca = _proveedor.text.trim().toLowerCase();
    final sugeridos = proveedores.where((p) => p.nombre.toLowerCase().contains(busca) && p.nombre.toLowerCase() != busca).take(4);
    Widget campo(String nombre, String clave, TextEditingController c, {bool numero = false, String? ayuda}) => Campo(
      nombre,
      TextField(
        key: Key(clave),
        controller: c,
        keyboardType: numero ? TextInputType.number : null,
        textCapitalization: clave == 'codigo' ? TextCapitalization.characters : TextCapitalization.words,
        inputFormatters: [if (numero) FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(numero ? 10 : 60)],
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(hintText: ayuda, prefixText: numero ? '\$ ' : null),
      ),
    );
    return Formulario(
      titulo: a == null ? tr('Registrar repuesto') : tr('Editar repuesto'),
      detalle: a == null ? tr('Queda en bodega hasta que se instale.') : trDato(a.tipo),
      accion: tr('Guardar repuesto'),
      alGuardar: _guardando ? null : () => _guardar(proveedores),
      error: _error,
      campos: [
        if (a == null)
          Campo(
            tr('Clase'),
            Opciones(
              opciones: {for (final t in tipos) t.id: trDato(t.nombre)},
              elegida: _tipo,
              alElegir: (t) => setState(() {
                _tipo = t;
                _error = null;
              }),
            ),
          ),
        campo(tr('Código'), 'codigo', _codigo, ayuda: a == null ? tr('Vacío: la app le pone uno') : null),
        SugerenciasRepuesto(
          tipo: ref.watch(tiposPiezaProvider).value?.where((t) => t.id == (a?.tipoPiezaId ?? _tipo)).firstOrNull?.tipoPosicion,
          marca: _marca.text,
          alElegir: (r) => setState(() {
            _marca.text = r.marca;
            if (r.referencia != null) _referencia.text = r.referencia!;
          }),
        ),
        campo(tr('Marca (opcional)'), 'marca', _marca),
        campo(tr('Referencia (opcional)'), 'referencia', _referencia),
        campo(tr('Proveedor (opcional)'), 'proveedor', _proveedor),
        if (sugeridos.isNotEmpty) ...[
          const SizedBox(height: 8),
          Opciones<String>(
            opciones: {for (final p in sugeridos) p.nombre: p.nombre},
            elegida: null,
            alElegir: (n) => setState(() => _proveedor.text = n),
          ),
        ],
        campo(tr('Lote (opcional)'), 'lote', _lote),
        campo(a == null ? tr('Precio de cada uno (opcional)') : tr('Precio (opcional)'), 'costo', _costo, numero: true),
        if (a == null)
          Campo(
            tr('Cuántos iguales'),
            TextField(
              key: const Key('cantidad'),
              controller: _cantidad,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
              onChanged: (_) => setState(() => _error = null),
            ),
          ),
        Campo(
          tr('Fecha de compra (opcional)'),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(Medidas.tactil)),
            onPressed: () async {
              final f = await showDatePicker(
                context: context,
                initialDate: _compra ?? DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime.now(),
              );
              if (f != null) setState(() => _compra = f);
            },
            child: Text(_compra == null ? tr('Elegir fecha') : fechaCorta(_compra!)),
          ),
        ),
      ],
    );
  }
}
