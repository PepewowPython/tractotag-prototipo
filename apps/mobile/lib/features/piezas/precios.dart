import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/precios.dart';
import '../../core/idioma.dart';
import '../registros/formulario.dart';
import 'costos.dart';

/// Lo que vale la referencia que se está escribiendo (RF-50). Tocar un precio llena los datos del repuesto.
class PreciosDeReferencia extends ConsumerWidget {
  const PreciosDeReferencia({required this.escrito, required this.tipos, required this.elegido, required this.alElegir, super.key});
  final String escrito;
  final Set<String> tipos;
  final PrecioVisto? elegido;
  final ValueChanged<PrecioVisto> alElegir;

  static const _maximo = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final precios = buscarPrecios(
      escrito,
      lista: [
        for (final p in ref.watch(preciosProvider).value ?? const <ListaPreciosResult>[])
          if (p.activo)
            (
              tipoPiezaId: p.tipoPiezaId,
              marca: p.marca,
              referencia: p.referencia,
              proveedorId: p.proveedorId,
              proveedor: p.proveedor,
              precio: p.precioCop,
              fecha: DateTime.tryParse(p.fecha),
              compra: false,
            ),
      ],
      compras: [
        for (final p in ref.watch(preciosPagadosProvider).value ?? const <ComprasConPrecioResult>[])
          (
            tipoPiezaId: p.tipoPiezaId,
            marca: p.marca ?? '',
            referencia: p.referencia!,
            proveedorId: p.proveedorId,
            proveedor: p.proveedor,
            precio: p.costoCop!,
            fecha: DateTime.tryParse(p.fecha ?? '')?.toLocal(),
            compra: true,
          ),
      ],
      tipos: tipos,
    );
    if (precios.isEmpty) return const SizedBox.shrink();
    return Campo(
      tr('Precios de esta referencia'),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final p in precios.take(_maximo))
            InkWell(
              onTap: () => alElegir(p),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Medidas.tactil),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${p.marca} ${p.referencia}'.trim(), style: textos.titleSmall),
                            Text(
                              [
                                ?p.proveedor,
                                if (p.compra)
                                  p.fecha == null ? tr('Última compra') : tr('Última compra, {0}', [fechaCorta(p.fecha!)])
                                else if (p.fecha != null)
                                  tr('Precio del {0}', [fechaCorta(p.fecha!)]),
                              ].join(', '),
                              style: textos.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(pesos(p.precio), style: textos.titleSmall),
                      const SizedBox(width: 8),
                      Icon(p == elegido ? Icons.check_circle : Icons.add, size: 20, semanticLabel: p == elegido ? tr('Elegido') : null),
                    ],
                  ),
                ),
              ),
            ),
          if (precios.length > _maximo)
            Text(tr('Hay {0} más. Escriba más de la referencia.', [precios.length - _maximo]), style: textos.bodySmall),
        ],
      ),
    );
  }
}

/// Lo que cobra cada proveedor por una referencia. La ven y la cambian el jefe y el administrador.
class PantallaPrecios extends ConsumerStatefulWidget {
  const PantallaPrecios({super.key});

  @override
  ConsumerState<PantallaPrecios> createState() => _PantallaPreciosState();
}

class _PantallaPreciosState extends ConsumerState<PantallaPrecios> {
  String _texto = '';

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final todos = ref.watch(preciosProvider).value;
    final llave = llaveReferencia(_texto);
    final vistos = [
      for (final p in todos ?? const <ListaPreciosResult>[])
        if (llaveReferencia('${p.referencia} ${p.marca} ${trDato(p.tipo)} ${p.proveedor ?? ''}').contains(llave)) p,
    ];
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: FilledButton(onPressed: () => context.push('/precios/nuevo'), child: Text(tr('Agregar precio'))),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Lista de precios'), style: textos.headlineLarge),
                const SizedBox(height: 6),
                Text(tr('El técnico la ve al escribir la referencia de lo que va a instalar.'), style: textos.bodySmall),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('buscar-precio'),
                  autocorrect: false,
                  onChanged: (t) => setState(() => _texto = t),
                  decoration: InputDecoration(
                    hintText: tr('Referencia, marca o proveedor'),
                    prefixIcon: const Icon(Icons.search),
                    fillColor: Colores.fondo,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(Medidas.radioCampo)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (todos != null && vistos.isEmpty)
            Padding(
              padding: const EdgeInsets.all(Medidas.margen),
              child: Text(
                todos.isEmpty ? tr('Todavía no hay precios. Agregue los que le cotizan sus proveedores.') : tr('Ningún precio coincide.'),
              ),
            ),
          for (final p in vistos)
            Fila(
              alTocar: () => context.push('/precios/${p.id}'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${p.marca} ${p.referencia}', style: textos.titleSmall),
                        Text([trDato(p.tipo), ?p.proveedor].join(', '), style: textos.bodySmall),
                        Text(
                          p.activo ? tr('Precio del {0}', [fechaCorta(DateTime.parse(p.fecha))]) : tr('Desactivado'),
                          style: textos.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(pesos(p.precioCop), style: textos.titleSmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class FormularioPrecio extends ConsumerStatefulWidget {
  const FormularioPrecio({this.id, super.key});
  final String? id;

  @override
  ConsumerState<FormularioPrecio> createState() => _FormularioPrecioState();
}

class _FormularioPrecioState extends ConsumerState<FormularioPrecio> {
  final _marca = TextEditingController();
  final _referencia = TextEditingController();
  final _proveedor = TextEditingController();
  final _precio = TextEditingController();
  String? _tipo;
  bool _activo = true;
  ListaPreciosResult? _antes;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_marca, _referencia, _proveedor, _precio]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar(List<Proveedore> proveedores) async {
    if (_guardando) return;
    final marca = _marca.text.trim();
    final referencia = _referencia.text.trim();
    final precio = int.tryParse(_precio.text);
    final error = _tipo == null
        ? tr('Elija qué clase de repuesto es.')
        : marca.isEmpty
        ? tr('Escriba la marca.')
        : llaveReferencia(referencia).length < 2
        ? tr('Escriba la referencia.')
        : precio == null || precio <= 0
        ? tr('Escriba el precio.')
        : null;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;
    final a = _antes;
    final (:id, :cambio) = proveedorPara(_proveedor.text, proveedores);
    final hoy = DateTime.now().toIso8601String().substring(0, 10);
    final datos = <String, Object?>{
      if (_tipo != a?.tipoPiezaId) 'tipo_pieza_id': _tipo,
      if (marca != a?.marca) 'marca': marca,
      if (referencia != a?.referencia) 'referencia': referencia,
      if (id != a?.proveedorId) 'proveedor_id': id,
      if (precio != a?.precioCop.round()) 'precio_cop': precio,
      // Guardar es confirmar que ese es el precio de hoy.
      if (hoy != a?.fecha) 'fecha': hoy,
      if (a != null && _activo != a.activo) 'activo': _activo,
    };
    if (datos.isNotEmpty) {
      final espacio = await ref.read(espacioProvider.future);
      await espacio.base.guardar(
        [?cambio, CambioLocal('precios_repuesto', a == null ? 'insert' : 'update', a?.id ?? nuevoId(), datos)],
        titulo: tr('Lista de precios'),
        detalle: '$marca $referencia',
      );
      espacio.motor.sincronizar().ignore();
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.id != null && _antes == null) {
      final lista = ref.watch(preciosProvider).value;
      final p = lista?.where((x) => x.id == widget.id).firstOrNull;
      if (p == null) return SinDatos(lista == null ? null : tr('Este precio ya no está en la lista.'));
      _antes = p;
      _tipo = p.tipoPiezaId;
      _marca.text = p.marca;
      _referencia.text = p.referencia;
      _proveedor.text = p.proveedor ?? '';
      _precio.text = '${p.precioCop.round()}';
      _activo = p.activo;
    }
    final a = _antes;
    final proveedores = ref.watch(proveedoresPiezaProvider).value ?? const <Proveedore>[];
    Widget campo(String nombre, String clave, TextEditingController c, {bool numero = false}) => Campo(
      nombre,
      TextField(
        key: Key(clave),
        controller: c,
        autocorrect: false,
        keyboardType: numero ? TextInputType.number : null,
        textCapitalization: clave == 'referencia' ? TextCapitalization.characters : TextCapitalization.words,
        inputFormatters: [if (numero) FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(numero ? 10 : 60)],
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(prefixText: numero ? '\$ ' : null),
      ),
    );
    return Formulario(
      titulo: a == null ? tr('Agregar precio') : tr('Editar precio'),
      detalle: tr('Al guardar queda con la fecha de hoy.'),
      accion: tr('Guardar precio'),
      alGuardar: _guardando ? null : () => _guardar(proveedores),
      error: _error,
      campos: [
        Campo(
          tr('Clase'),
          Opciones(
            opciones: {
              for (final t in ref.watch(tiposPiezaProvider).value ?? const <TiposPiezaData>[])
                if (t.activo || t.id == _tipo) t.id: trDato(t.nombre),
            },
            elegida: _tipo,
            alElegir: (t) => setState(() {
              _tipo = t;
              _error = null;
            }),
          ),
        ),
        campo(tr('Marca'), 'marca', _marca),
        campo(tr('Referencia'), 'referencia', _referencia),
        campo(tr('Proveedor (opcional)'), 'proveedor', _proveedor),
        ProveedoresSugeridos(_proveedor.text, proveedores, (n) => setState(() => _proveedor.text = n)),
        campo(tr('Precio'), 'precio', _precio, numero: true),
        if (a != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _activo,
              onChanged: (x) => setState(() => _activo = x),
              title: Text(tr('Mostrar en la lista'), style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
      ],
    );
  }
}

/// El proveedor escrito: el que ya existe con ese nombre o uno nuevo. [cambio] es lo que hay que guardar primero.
/// [nit] sin valor no toca el que ya tiene.
({String? id, CambioLocal? cambio}) proveedorPara(String escrito, List<Proveedore> proveedores, {String? nit}) {
  final nombre = escrito.trim();
  if (nombre.isEmpty) return (id: null, cambio: null);
  final conocido = proveedorConocido(nombre, proveedores);
  if (conocido != null) {
    final otro = nit != null && nit != (conocido.nit ?? '');
    return (id: conocido.id, cambio: otro ? CambioLocal('proveedores', 'update', conocido.id, {'nit': nit.isEmpty ? null : nit}) : null);
  }
  final id = nuevoId();
  return (id: id, cambio: CambioLocal('proveedores', 'insert', id, {'nombre': nombre, if (nit != null && nit.isNotEmpty) 'nit': nit}));
}

Proveedore? proveedorConocido(String escrito, List<Proveedore> proveedores) =>
    proveedores.where((p) => p.nombre.toLowerCase() == escrito.trim().toLowerCase()).firstOrNull;

class ProveedoresSugeridos extends StatelessWidget {
  const ProveedoresSugeridos(this.escrito, this.proveedores, this.alElegir, {super.key});
  final String escrito;
  final List<Proveedore> proveedores;
  final ValueChanged<String> alElegir;

  @override
  Widget build(BuildContext context) {
    final busca = escrito.trim().toLowerCase();
    final sugeridos = proveedores.where((p) => p.nombre.toLowerCase().contains(busca) && p.nombre.toLowerCase() != busca).take(4);
    if (sugeridos.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Opciones<String>(opciones: {for (final p in sugeridos) p.nombre: p.nombre}, elegida: null, alElegir: alElegir),
    );
  }
}
