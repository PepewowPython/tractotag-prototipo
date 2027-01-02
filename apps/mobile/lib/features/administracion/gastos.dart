import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/administracion.dart';
import '../../core/domain/facturas.dart';
import '../../core/domain/identificacion.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

import '../cuenta/pantalla_plan.dart' show puedeRegistrar;
import '../piezas/costos.dart' show pesos;
import '../piezas/precios.dart' show ProveedoresSugeridos, proveedorConocido, proveedorPara;
import '../registros/formulario.dart';
import 'comun.dart';

/// Mano de obra, talleres, grúas y trámites (RF-59). Los repuestos no van aquí: ya cuentan por su precio.
class PantallaGastos extends ConsumerWidget {
  const PantallaGastos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final gastos = ref.watch(gastosProvider).value;
    if (gastos == null) return const SinDatos(null);
    String mes(PagosResult g) => g.fecha.substring(0, 7);
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: FilledButton(onPressed: () => context.push('/gasto-nuevo'), child: Text(tr('Anotar un gasto'))),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Encabezado(tr('Gastos'), detalle: tr('Mano de obra, talleres, grúas y trámites. Los repuestos ya cuentan por su precio.')),
          if (gastos.isEmpty) Padding(padding: const EdgeInsets.all(Medidas.margen), child: Text(tr('Todavía no hay gastos anotados.'))),
          for (final (i, g) in gastos.indexed) ...[
            if (i == 0 || mes(gastos[i - 1]) != mes(g))
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 20, Medidas.margen, 0),
                child: Row(
                  children: [
                    Expanded(child: Text(nombreMes(DateTime.parse(g.fecha)), style: textos.titleLarge)),
                    Text(
                      pesos(gastos.where((x) => mes(x) == mes(g) && x.anuladoPor == null).fold(0, (n, x) => n + x.valorCop)),
                      style: textos.titleSmall,
                    ),
                  ],
                ),
              ),
            FilaValor(
              g.descripcion ?? categoriasGasto[g.categoria] ?? g.categoria,
              detalles: [
                [
                  fechaCorta(DateTime.parse(g.fecha)),
                  g.placa == null ? tr('Toda la flota') : placa(g.placa!),
                  if (g.descripcion != null) categoriasGasto[g.categoria] ?? g.categoria,
                ].join(', '),
                if (g.proveedor != null || g.factura != null)
                  [
                    ?g.proveedor,
                    if (g.factura != null) tr('factura {0}', [g.factura]),
                  ].join(', '),
                if (g.anuladoPor != null) tr('Anulado: {0}', [g.motivoAnulacion ?? '']),
              ],
              valor: g.anuladoPor == null ? pesos(g.valorCop) : pesos(0),
              alTocar: g.anuladoPor == null ? () => _anular(context, ref, g) : null,
              linea: i + 1 < gastos.length && mes(gastos[i + 1]) == mes(g),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _anular(BuildContext context, WidgetRef ref, PagosResult g) async {
    if (!puedeRegistrar(context)) return;
    final motivo = await pedirTexto(
      context,
      titulo: tr('¿Anular este gasto?'),
      detalle: tr('{0}. No se borra: queda anulado con el motivo. Si estaba mal, anótelo de nuevo.', [pesos(g.valorCop)]),
      accion: tr('Anular'),
    );
    if (motivo == null || !context.mounted) return;
    await guardarYAvisar(
      context,
      ref,
      [
        CambioLocal(
          'gastos',
          'anular',
          g.id,
          {'motivo_anulacion': motivo},
          soloLocal: {'anulado_por': ref.read(sesionProvider)!.usuarioId},
        ),
      ],
      titulo: tr('Gasto anulado'),
      detalle: pesos(g.valorCop),
      aviso: tr('Gasto anulado'),
    );
  }
}

class FormularioGasto extends ConsumerStatefulWidget {
  const FormularioGasto({super.key});

  @override
  ConsumerState<FormularioGasto> createState() => _FormularioGastoState();
}

class _FormularioGastoState extends ConsumerState<FormularioGasto> {
  final _valor = TextEditingController();
  final _que = TextEditingController();
  final _proveedor = TextEditingController();
  final _nit = TextEditingController();
  final _factura = TextEditingController();
  String? _categoria;
  String? _vehiculo;
  DateTime _fecha = DateTime.now();
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_valor, _que, _proveedor, _nit, _factura]) {
      c.dispose();
    }
    super.dispose();
  }

  void _limpiar() => setState(() => _error = null);

  /// Como en los repuestos: el NIT es del proveedor y sale solo al reconocerlo (CAM-29).
  String? _conocido;
  void _nitConocido(List<Proveedore> proveedores) {
    final p = proveedorConocido(_proveedor.text, proveedores);
    if (p?.id == _conocido) return;
    _conocido = p?.id;
    _nit.text = p?.nit ?? '';
  }

  Future<void> _guardar(List<Proveedore> proveedores, List<LasFacturasResult> facturas) async {
    final valor = int.tryParse(_valor.text);
    String? texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    setState(() {
      _error = _categoria == null
          ? tr('Elija qué se pagó.')
          : valor == null
          ? tr('Escriba el valor.')
          : _proveedor.text.trim().isEmpty && _nit.text.trim().isNotEmpty
          ? tr('Escriba de qué proveedor es ese NIT.')
          : errorDeNitDeProveedor(_nit.text);
      _guardando = _error == null;
    });
    if (_error != null) return;
    final (id: proveedor, cambio: delProveedor) = proveedorPara(_proveedor.text, proveedores, nit: _nit.text.trim());
    final (id: factura, cambio: deFactura) = facturaPara(_factura.text, proveedorId: proveedor, fecha: dia(_fecha), facturas: facturas);
    await guardarYAvisar(
      context,
      ref,
      [
        ?delProveedor,
        ?deFactura,
        CambioLocal('gastos', 'insert', nuevoId(), {
          'categoria': _categoria,
          'valor_cop': valor,
          'fecha': dia(_fecha),
          'vehiculo_id': ?_vehiculo,
          'descripcion': ?texto(_que),
          'proveedor': ?texto(_proveedor),
          'proveedor_id': ?proveedor,
          'factura': ?texto(_factura),
          'factura_compra_id': ?factura,
        }),
      ],
      titulo: categoriasGasto[_categoria]!,
      detalle: pesos(valor!),
      aviso: tr('Gasto guardado'),
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final hoy = DateTime.now();
    final proveedores = ref.watch(proveedoresPiezaProvider).value ?? const <Proveedore>[];
    final facturas = ref.watch(facturasProvider).value ?? const <LasFacturasResult>[];
    return Formulario(
      titulo: tr('Anotar un gasto'),
      detalle: tr('Si compró un repuesto, regístrelo en Repuestos con su precio. Aquí se contaría dos veces.'),
      accion: tr('Guardar gasto'),
      alGuardar: _guardando ? null : () => _guardar(proveedores, facturas),
      error: _error,
      campos: [
        Campo(
          tr('¿Qué se pagó?'),
          Opciones(
            opciones: categoriasGasto,
            elegida: _categoria,
            alElegir: (x) => setState(() {
              _categoria = x;
              _error = null;
            }),
          ),
        ),
        campoTexto(tr('Valor'), 'valor', _valor, alCambiar: _limpiar, pesos: true),
        Campo(tr('Vehículo'), ElegirVehiculo(elegido: _vehiculo, ninguno: tr('Toda la flota'), alElegir: (x) => _vehiculo = x)),
        Campo(tr('Fecha'), BotonFecha(_fecha, desde: DateTime(hoy.year - 2), hasta: hoy, alElegir: (f) => setState(() => _fecha = f))),
        campoTexto(tr('Descripción (opcional)'), 'que', _que, alCambiar: _limpiar, maximo: 120),
        campoTexto(
          tr('A quién se le pagó (opcional)'),
          'proveedor',
          _proveedor,
          alCambiar: () {
            _nitConocido(proveedores);
            _limpiar();
          },
          maximo: 60,
        ),
        ProveedoresSugeridos(
          _proveedor.text,
          proveedores,
          (n) => setState(() {
            _proveedor.text = n;
            _nitConocido(proveedores);
          }),
        ),
        campoTexto(
          tr('NIT o cédula (opcional)'),
          'nit',
          _nit,
          alCambiar: _limpiar,
          maximo: 20,
          ayuda: tr('Queda guardado para la próxima vez'),
        ),
        campoTexto(tr('Número de factura (opcional)'), 'factura', _factura, alCambiar: _limpiar, maximo: 40),
      ],
    );
  }
}

/// "Diciembre 2026"
String nombreMes(DateTime f) =>
    '${[tr('Enero'), tr('Febrero'), tr('Marzo'), tr('Abril'), tr('Mayo'), tr('Junio'), tr('Julio'), tr('Agosto'), tr('Septiembre'), tr('Octubre'), tr('Noviembre'), tr('Diciembre')][f.month - 1]} ${f.year}';
