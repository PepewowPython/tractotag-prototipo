import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/inventario.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';

import '../cuenta/pantalla_plan.dart' show puedeRegistrar;
import '../cuenta/pantalla_por_enviar.dart' show confirmar;
import '../piezas/costos.dart' show pesos;
import '../registros/formulario.dart';
import 'comun.dart';

/// Los motivos, en el idioma de la persona.
Map<String, String> get _motivos => {
  'Se perdió': tr('Se perdió'),
  'Se dañó o ya no sirve': tr('Se dañó o ya no sirve'),
  'Se usó y no se registró': tr('Se usó y no se registró'),
  'Otro': tr('Otro'),
};

String _faltan(int n) => n == 1 ? tr('Falta 1') : tr('Faltan {0}', [n]);
String _sobran(int n) => n == 1 ? tr('Sobra 1') : tr('Sobran {0}', [n]);

String _diferencias(int faltan, int sobran) =>
    faltan == 0 && sobran == 0 ? tr('Todo estaba completo') : [if (faltan > 0) _faltan(faltan), if (sobran > 0) _sobran(sobran)].join(', ');

String _nombre(String clase, String? marca, String? referencia) =>
    [trDato(clase), if ((marca ?? '').isNotEmpty) marca!, if ((referencia ?? '').isNotEmpty) referencia!].join(', ');

/// Contar lo que hay en bodega (RF-63). Funciona sin señal y se puede dejar a la mitad.
class PantallaConteo extends ConsumerStatefulWidget {
  const PantallaConteo({super.key});

  @override
  ConsumerState<PantallaConteo> createState() => _PantallaConteoState();
}

class _PantallaConteoState extends ConsumerState<PantallaConteo> {
  final _nota = TextEditingController();
  bool _guardando = false;
  bool _revisado = false;

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _anotar(Renglon r, int contada, {String? motivo, List<String>? faltan}) async {
    final base = (await ref.read(espacioProvider.future)).base;
    await base
        .into(base.conteo)
        .insertOnConflictUpdate(
          ConteoCompanion.insert(
            linea: r.clave,
            contada: contada,
            motivo: Value(motivo),
            faltan: Value(jsonEncode(faltan ?? const <String>[])),
          ),
        );
  }

  Future<void> _escribir(Renglon r, ConteoData? c) async {
    final n = await showDialog<int>(context: context, builder: (_) => _Cuantos(r, c?.contada));
    if (n != null) await _anotar(r, n, motivo: c?.motivo);
  }

  Future<void> _deNuevo() async {
    final si = await confirmar(
      context,
      tr('¿Empezar de nuevo?'),
      tr('Se borra lo que ha contado en este celular. La bodega no cambia.'),
      tr('Empezar de nuevo'),
    );
    if (!si) return;
    final base = (await ref.read(espacioProvider.future)).base;
    await base.delete(base.conteo).go();
    if (mounted) setState(() => _revisado = false);
  }

  Future<void> _terminar(List<Renglon> lista, Map<String, ConteoData> conteo) async {
    if (lista.any((r) => pendienteDe(r, conteo[r.clave]) != null)) return setState(() => _revisado = true);
    if (!puedeRegistrar(context)) return;
    final lineas = [for (final r in lista) LineaContada.de(r, conteo[r.clave]!)];
    final t = sumarInventario(lineas);
    final si = await confirmar(
      context,
      tr('¿Terminar el inventario?'),
      [
        '${_diferencias(t.faltan, t.sobran)}.',
        if (t.faltan > 0) tr('Lo que falta sale de bodega.'),
        if (t.sobran > 0) tr('Lo que sobra queda anotado: regístrelo después en Registrar repuesto.'),
        tr('Después no se edita; si quedó mal, se anula.'),
      ].join(' '),
      tr('Terminar'),
    );
    if (!si || !mounted) return;
    setState(() => _guardando = true);
    final base = (await ref.read(espacioProvider.future)).base;
    if (!mounted) return;
    final id = nuevoId();
    final nota = _nota.text.trim();
    await guardarYAvisar(
      context,
      ref,
      [
        CambioLocal(
          'inventarios',
          'insert',
          id,
          {
            'contado_en': DateTime.now().toUtc().toIso8601String(),
            'lineas': [for (final l in lineas) l.json],
            if (nota.isNotEmpty) 'nota': nota,
          },
          soloLocal: {'creado_por': ref.read(sesionProvider)!.usuarioId},
        ),
      ],
      titulo: tr('Inventario'),
      detalle: _diferencias(t.faltan, t.sobran),
      aviso: tr('Inventario guardado'),
      soloAqui: [
        for (final l in lineas)
          for (final p in l.faltan) CambioLocal('piezas', 'update', p, const {'estado': 'desechada'}),
      ],
    );
    await base.delete(base.conteo).go();
    if (mounted) context.pushReplacement('/inventarios/$id');
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final piezas = ref.watch(enBodegaProvider).value;
    final anotado = ref.watch(conteoProvider).value;
    if (piezas == null || anotado == null) return const SinDatos(null);
    final lista = renglones(piezas);
    final conteo = {for (final c in anotado) c.linea: c};
    final listos = lista.where((r) => pendienteDe(r, conteo[r.clave]) == null).length;
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: FilledButton(
          onPressed: _guardando || lista.isEmpty ? null : () => _terminar(lista, conteo),
          child: Text(tr('Terminar inventario')),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: lista.length + 2,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Encabezado(
              tr('Hacer inventario'),
              detalle: tr('Cuente lo que ve en la bodega. No necesita señal y puede seguir después en este celular.'),
              hijos: [
                const SizedBox(height: 12),
                Text(
                  lista.isEmpty ? tr('No hay repuestos en bodega.') : tr('{0} de {1} contados', [listos, lista.length]),
                  style: textos.titleSmall,
                ),
                if (_revisado && listos < lista.length) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Aviso(
                      tr('Todavía no se puede terminar: complete lo que está marcado.'),
                      icono: Icons.error_outline,
                      estado: Estado.rojo,
                    ),
                  ),
                ],
              ],
            );
          }
          if (i == lista.length + 1) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (lista.isNotEmpty) campoTexto(tr('Nota (opcional)'), 'nota', _nota, alCambiar: () {}, maximo: 300),
                  if (conteo.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: _deNuevo,
                      child: Text(tr('Empezar de nuevo')),
                    ),
                  ],
                ],
              ),
            );
          }
          final r = lista[i - 1];
          return _FilaConteo(
            r,
            conteo[r.clave],
            key: Key('conteo-${r.clave}'),
            marcar: _revisado,
            alAnotar: (contada, {motivo, faltan}) => _anotar(r, contada, motivo: motivo, faltan: faltan),
            alEscribir: () => _escribir(r, conteo[r.clave]),
          );
        },
      ),
    );
  }
}

class _FilaConteo extends StatelessWidget {
  const _FilaConteo(this.r, this.c, {required this.marcar, required this.alAnotar, required this.alEscribir, super.key});
  final Renglon r;
  final ConteoData? c;

  /// Señalar lo que falta por completar.
  final bool marcar;
  final void Function(int contada, {String? motivo, List<String>? faltan}) alAnotar;
  final VoidCallback alEscribir;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final contada = c?.contada;
    final faltan = c == null ? const <String>[] : leerIds(c!.faltan);
    final n = contada == null ? 0 : r.faltantes(contada);
    void cambiar(int x) => alAnotar(max(x, 0), motivo: c?.motivo);
    return Fila(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_nombre(r.clase, r.marca, r.referencia), style: textos.titleSmall),
          Text(tr('Debe haber {0}', [r.esperada]), style: textos.bodySmall),
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: tr('Quitar uno'),
                onPressed: (contada ?? 0) > 0 ? () => cambiar(contada! - 1) : null,
                icon: const Icon(Icons.remove),
              ),
              Semantics(
                label: tr('¿Cuántos hay?'),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(80, Medidas.tactil)),
                  onPressed: alEscribir,
                  child: Text(contada == null ? tr('Contar') : '$contada'),
                ),
              ),
              IconButton(tooltip: tr('Agregar uno'), onPressed: () => cambiar((contada ?? 0) + 1), icon: const Icon(Icons.add)),
              if (contada != r.esperada) TextButton(onPressed: () => cambiar(r.esperada), child: Text(tr('Están todos'))),
            ],
          ),
          if (contada != null && contada > r.esperada) TextoEstado(Estado.amarillo, texto: _sobran(contada - r.esperada)),
          if (n > 0) ...[
            TextoEstado(Estado.amarillo, texto: _faltan(n)),
            if (r.preguntaCuales(contada!))
              Campo(
                tr('¿Cuáles faltan?'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in r.conCodigo)
                      Pildora(
                        p.codigo!,
                        elegida: faltan.contains(p.id),
                        alTocar: () => alAnotar(
                          contada,
                          motivo: c!.motivo,
                          // Al marcar uno de más sale el primero que se marcó.
                          faltan: faltan.contains(p.id)
                              ? ([...faltan]..remove(p.id))
                              : [...faltan.skip(max(faltan.length + 1 - n, 0)), p.id],
                        ),
                      ),
                  ],
                ),
              ),
            Campo(
              tr('¿Qué pasó?'),
              Opciones(
                opciones: _motivos,
                elegida: c!.motivo,
                alElegir: (m) => alAnotar(contada, motivo: m, faltan: faltan),
              ),
            ),
          ],
          if (marcar)
            if (pendienteDe(r, c) case final p?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextoEstado(
                  Estado.rojo,
                  texto: switch (p) {
                    Pendiente.contar => tr('Falta contarlo'),
                    Pendiente.cuales => tr('Marque cuáles faltan'),
                    Pendiente.motivo => tr('Elija qué pasó'),
                  },
                ),
              ),
        ],
      ),
    );
  }
}

class _Cuantos extends StatefulWidget {
  const _Cuantos(this.r, this.contada);
  final Renglon r;
  final int? contada;

  @override
  State<_Cuantos> createState() => _CuantosState();
}

class _CuantosState extends State<_Cuantos> {
  late final _valor = TextEditingController(text: '${widget.contada ?? ''}');

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = int.tryParse(_valor.text);
    return AlertDialog(
      scrollable: true,
      title: Text(_nombre(widget.r.clase, widget.r.marca, widget.r.referencia), style: Theme.of(context).textTheme.titleLarge),
      content: Campo(
        tr('¿Cuántos hay?'),
        TextField(
          key: const Key('cuantos'),
          controller: _valor,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
          onChanged: (_) => setState(() {}),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Volver'))),
        TextButton(onPressed: n == null ? null : () => Navigator.pop(context, n), child: Text(tr('Guardar'))),
      ],
    );
  }
}

/// Los inventarios ya hechos, del más nuevo al más viejo.
class PantallaInventarios extends ConsumerWidget {
  const PantallaInventarios({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hechos = ref.watch(inventariosProvider).value;
    if (hechos == null) return const SinDatos(null);
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Encabezado(tr('Inventarios'), detalle: tr('Cada conteo de la bodega, con lo que faltaba y lo que sobraba.')),
          if (hechos.isEmpty)
            Padding(padding: const EdgeInsets.all(Medidas.margen), child: Text(tr('Todavía no se ha hecho ningún inventario.'))),
          for (final i in hechos)
            if (sumarInventario(LineaContada.leer(i.lineas)) case final t)
              FilaValor(
                fechaCorta(DateTime.parse(i.contadoEn).toLocal()),
                detalles: [
                  ?i.quien,
                  if (i.anuladoPor != null) tr('Anulado: {0}', [i.motivoAnulacion ?? '']) else _diferencias(t.faltan, t.sobran),
                ],
                valor: pesos(t.valor),
                alTocar: () => context.push('/inventarios/${i.id}'),
                linea: i != hechos.last,
              ),
        ],
      ),
    );
  }
}

/// Un inventario terminado: qué cambió, la descarga para el contador y anularlo.
class PantallaInventarioHecho extends ConsumerStatefulWidget {
  const PantallaInventarioHecho(this.id, {super.key});
  final String id;

  @override
  ConsumerState<PantallaInventarioHecho> createState() => _PantallaInventarioHechoState();
}

class _PantallaInventarioHechoState extends ConsumerState<PantallaInventarioHecho> {
  String? _generando;
  String? _error;

  Future<void> _descargar(String formato) async {
    if (_generando != null) return;
    setState(() {
      _generando = formato;
      _error = null;
    });
    final linea = ref.read(enLineaProvider);
    final error = await intentar(() async {
      final url = await linea.inventario(widget.id, {'formato': formato});
      if (!await linea.abrir(url)) throw StateError('sin navegador');
    }).catchError((Object _) => tr('No hay una app para abrir el reporte en este celular.'));
    if (!mounted) return;
    setState(() {
      _generando = null;
      _error = error;
    });
  }

  Future<void> _anular() async {
    if (!puedeRegistrar(context)) return;
    final motivo = await pedirTexto(
      context,
      titulo: tr('¿Anular este inventario?'),
      detalle: tr('Lo que se sacó por faltar vuelve a bodega. El inventario no se borra: queda anulado con el motivo.'),
      accion: tr('Anular'),
    );
    if (motivo == null || !mounted) return;
    await guardarYAvisar(
      context,
      ref,
      [
        CambioLocal(
          'inventarios',
          'anular',
          widget.id,
          {'motivo_anulacion': motivo},
          soloLocal: {'anulado_por': ref.read(sesionProvider)!.usuarioId},
        ),
      ],
      titulo: tr('Inventario anulado'),
      detalle: motivo,
      aviso: tr('Inventario anulado'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final hechos = ref.watch(inventariosProvider).value;
    final i = hechos?.where((x) => x.id == widget.id).firstOrNull;
    if (i == null) return SinDatos(hechos == null ? null : tr('Este inventario ya no está.'));
    final lineas = LineaContada.leer(i.lineas);
    final t = sumarInventario(lineas);
    final distintas = lineas.where((l) => l.diferencia != 0).toList();
    final sinPrecio = lineas.fold(0, (n, l) => n + l.sinPrecio);
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Encabezado(
            tr('Inventario'),
            hijos: [
              const SizedBox(height: 6),
              Text([cuando(DateTime.parse(i.contadoEn).toLocal()), ?i.quien].join(', '), style: textos.bodySmall),
              const SizedBox(height: 16),
              Text(pesos(t.valor), style: cifraGrande),
              Text(_diferencias(t.faltan, t.sobran), style: textos.bodyMedium),
              if (sinPrecio > 0) Text(tr('{0} sin precio', [sinPrecio]), style: textos.bodySmall),
              if (i.nota != null) Text(i.nota!, style: textos.bodySmall),
              if (i.anuladoPor != null) TextoEstado(Estado.rojo, texto: tr('Anulado: {0}', [i.motivoAnulacion ?? ''])),
            ],
          ),
          for (final l in distintas)
            FilaValor(
              _nombre(l.clase, l.marca, l.referencia),
              detalles: [
                tr('Debía haber {0} y había {1}', [l.esperada, l.contada]),
                if (l.motivo != null) _motivos[l.motivo] ?? l.motivo!,
              ],
              valor: l.diferencia > 0 ? '+${l.diferencia}' : '${l.diferencia}',
              linea: l != distintas.last,
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Campo(
                  _generando == null ? tr('Descargar el inventario') : tr('Generando…'),
                  Opciones(
                    key: const Key('descargar-inventario'),
                    opciones: {'pdf': 'PDF', 'xlsx': tr('Excel')},
                    elegida: _generando,
                    alElegir: _descargar,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('Para firmarlo y entregárselo a su contador. Tractotag no lo envía a la DIAN y no reemplaza el acta de destrucción.'),
                  style: textos.bodySmall,
                ),
                Text(
                  ref.watch(demoProvider)
                      ? tr('En la demostración no se descargan archivos: el PDF y el Excel los arma el servidor.')
                      : tr('Necesita señal.'),
                  style: textos.bodySmall,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Aviso(_error!, icono: Icons.error_outline, estado: Estado.rojo),
                  ),
                ],
                if (i.anuladoPor == null) ...[
                  const SizedBox(height: 24),
                  OutlinedButton(onPressed: _anular, child: Text(tr('Anular inventario'))),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
