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
import '../piezas/costos.dart' show pesos;
import '../registros/formulario.dart';
import 'comun.dart';

/// Lo que el taller pide comprar y lo que el administrador responde (RF-57). Cada técnico ve solo lo suyo.
class PantallaCompras extends ConsumerStatefulWidget {
  const PantallaCompras({super.key});

  @override
  ConsumerState<PantallaCompras> createState() => _PantallaComprasState();
}

class _PantallaComprasState extends ConsumerState<PantallaCompras> {
  String? _filtro;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sesionProvider);
    final todas = ref.watch(comprasProvider).value;
    if (s == null || todas == null) return const SinDatos(null);
    // Un filtro que se quedó sin compras dejaría la lista vacía sin que se vea por qué.
    final filtro = todas.any((c) => c.estado == _filtro) ? _filtro : null;
    final vistas = [
      for (final c in todas)
        if (filtro == null || c.estado == filtro) c,
    ];
    final limite = ref.watch(aprobarDesdeProvider).value;
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: FilledButton(onPressed: () => context.push('/compra-nueva'), child: Text(tr('Pedir una compra'))),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Encabezado(
            tr('Pedidos de compra'),
            detalle: limite == null
                ? tr('El administrador aprueba cada compra antes de hacerla.')
                : tr('Las de menos de {0} se aprueban solas.', [pesos(limite)]),
            hijos: [
              if (s.esAdministrador)
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => _cambiarLimite(limite),
                  child: Text(tr('Cambiar desde qué valor se aprueban')),
                ),
              if (todas.length > 2) ...[
                const SizedBox(height: 8),
                Opciones<String?>(
                  opciones: {
                    null: tr('Todas'),
                    for (final MapEntry(:key, :value) in estadosCompra.entries)
                      if (todas.any((c) => c.estado == key)) key: value,
                  },
                  elegida: filtro,
                  alElegir: (x) => setState(() => _filtro = x),
                ),
              ],
            ],
          ),
          if (todas.isEmpty) Padding(padding: const EdgeInsets.all(Medidas.margen), child: Text(tr('No hay compras pedidas.'))),
          for (final c in vistas) _Compra(c, linea: c != vistas.last),
        ],
      ),
    );
  }

  Future<void> _cambiarLimite(int? actual) async {
    final r = await showDialog<({int? valor})>(context: context, builder: (_) => _Limite(actual));
    if (r == null || r.valor == actual || !mounted) return;
    final mensajes = ScaffoldMessenger.of(context);
    final error = await intentar(() => ref.read(enLineaProvider).aprobarDesde(r.valor));
    if (error == null) await (await ref.read(espacioProvider.future)).motor.sincronizar();
    mensajes.showSnackBar(SnackBar(content: Text(error ?? tr('Valor de aprobación guardado'))));
  }
}

class _Compra extends ConsumerWidget {
  const _Compra(this.c, {required this.linea});
  final ComprasResult c;
  final bool linea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final s = ref.watch(sesionProvider)!;
    String fecha(String iso) => fechaCorta(DateTime.parse(iso).toLocal());
    Future<void> responder(String estado, String aviso, [String? respuesta]) => guardarYAvisar(
      context,
      ref,
      [
        CambioLocal(
          'solicitudes',
          'update',
          c.id,
          {'estado': estado, 'respuesta': ?respuesta},
          soloLocal: {if (estado != 'comprada') 'respondida_por': s.usuarioId},
        ),
      ],
      titulo: aviso,
      detalle: c.descripcion,
      aviso: aviso,
    );
    return Fila(
      linea: linea,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(c.cantidad == 1 ? c.descripcion : '${c.cantidad} × ${c.descripcion}', style: textos.titleSmall)),
              const SizedBox(width: 12),
              Text(
                c.valorCop == null ? tr('Sin valor') : pesos(c.valorCop!),
                style: c.valorCop == null ? textos.bodySmall : textos.titleSmall,
              ),
            ],
          ),
          Text(
            [c.placa == null ? tr('Para bodega') : placa(c.placa!), ?quienFue(c.pidio), fecha(c.creadoEn)].join(', '),
            style: textos.bodySmall,
          ),
          const SizedBox(height: 2),
          switch (c.estado) {
            'pendiente' => TextoEstado(Estado.amarillo, texto: estadosCompra[c.estado]),
            'rechazada' => TextoEstado(Estado.rojo, texto: tr('Rechazada: {0}', [c.respuesta ?? ''])),
            _ => TextoEstado(
              Estado.verde,
              texto: c.estado == 'aprobada' && c.respondidaPor == null ? tr('Aprobada por su valor') : estadosCompra[c.estado],
            ),
          },
          if (c.estado == 'pendiente' && s.esAdministrador)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Pildora(
                    tr('Aprobar'),
                    elegida: true,
                    alTocar: () async {
                      if (!puedeRegistrar(context)) return;
                      final si = await confirmar(
                        context,
                        tr('¿Aprobar esta compra?'),
                        [c.descripcion, if (c.valorCop != null) pesos(c.valorCop!)].join(', '),
                        tr('Aprobar'),
                      );
                      if (si && context.mounted) await responder('aprobada', tr('Compra aprobada'));
                    },
                  ),
                  Pildora(
                    tr('Rechazar'),
                    elegida: false,
                    alTocar: () async {
                      if (!puedeRegistrar(context)) return;
                      final por = await pedirTexto(
                        context,
                        titulo: tr('Rechazar la compra'),
                        detalle: tr('Quien la pidió verá el motivo.'),
                        accion: tr('Rechazar'),
                      );
                      if (por != null && context.mounted) await responder('rechazada', tr('Compra rechazada'), por);
                    },
                  ),
                ],
              ),
            ),
          if (c.estado == 'aprobada' && s.editaFlota)
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () {
                if (puedeRegistrar(context)) responder('comprada', tr('Compra hecha'));
              },
              child: Text(tr('Marcar como comprada')),
            ),
        ],
      ),
    );
  }
}

class _Limite extends StatefulWidget {
  const _Limite(this.actual);
  final int? actual;

  @override
  State<_Limite> createState() => _LimiteState();
}

class _LimiteState extends State<_Limite> {
  late final _valor = TextEditingController(text: '${widget.actual ?? ''}');

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(tr('¿Desde qué valor aprueba usted?'), style: Theme.of(context).textTheme.titleLarge),
    content: campoTexto(
      tr('Valor'),
      'limite',
      _valor,
      alCambiar: () {},
      pesos: true,
      ayuda: tr('Las de menos valor se aprueban solas. Vacío: usted las aprueba todas. Necesita señal.'),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Volver'))),
      TextButton(onPressed: () => Navigator.pop(context, (valor: int.tryParse(_valor.text))), child: Text(tr('Guardar'))),
    ],
  );
}

class FormularioCompra extends ConsumerStatefulWidget {
  const FormularioCompra({super.key});

  @override
  ConsumerState<FormularioCompra> createState() => _FormularioCompraState();
}

class _FormularioCompraState extends ConsumerState<FormularioCompra> {
  final _que = TextEditingController();
  final _cantidad = TextEditingController(text: '1');
  final _valor = TextEditingController();
  String? _vehiculo;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_que, _cantidad, _valor]) {
      c.dispose();
    }
    super.dispose();
  }

  void _limpiar() => setState(() => _error = null);

  Future<void> _guardar() async {
    final que = _que.text.trim();
    final cantidad = int.tryParse(_cantidad.text);
    setState(() {
      _error = que.isEmpty
          ? tr('Escriba qué hay que comprar.')
          : cantidad == null
          ? tr('Escriba cuántos.')
          : null;
      _guardando = _error == null;
    });
    if (_error != null) return;
    await guardarYAvisar(
      context,
      ref,
      [
        CambioLocal(
          'solicitudes',
          'insert',
          nuevoId(),
          {'descripcion': que, 'cantidad': cantidad, 'vehiculo_id': ?_vehiculo, 'valor_cop': ?int.tryParse(_valor.text)},
          soloLocal: {'pedido_por': ref.read(sesionProvider)!.usuarioId, 'creado_en': DateTime.now().toUtc().toIso8601String()},
        ),
      ],
      titulo: tr('Compra pedida'),
      detalle: que,
      aviso: tr('Compra pedida'),
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) => Formulario(
    titulo: tr('Pedir una compra'),
    detalle: tr('El administrador la aprueba o dice por qué no.'),
    accion: tr('Pedir la compra'),
    alGuardar: _guardando ? null : _guardar,
    error: _error,
    campos: [
      campoTexto(tr('¿Qué hay que comprar?'), 'que', _que, alCambiar: _limpiar, maximo: 120),
      campoTexto(tr('Cuántos'), 'cantidad', _cantidad, alCambiar: _limpiar, numero: true, maximo: 4),
      Campo(tr('Para qué vehículo'), ElegirVehiculo(elegido: _vehiculo, ninguno: tr('Para bodega'), alElegir: (x) => _vehiculo = x)),
      campoTexto(
        tr('Valor total aproximado (opcional)'),
        'valor',
        _valor,
        alCambiar: _limpiar,
        pesos: true,
        ayuda: tr('Sin valor, siempre espera aprobación'),
      ),
    ],
  );
}
