import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/sync/motor_sync.dart';
import '../../core/idioma.dart';

class PantallaPorEnviar extends ConsumerWidget {
  const PantallaPorEnviar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final espacio = ref.watch(espacioProvider).value;
    final cola = ref.watch(colaProvider).value ?? const <OutboxData>[];
    final ultima = ref.watch(ultimaSyncProvider).value;
    final registros = porRegistro(cola);
    final porEnviar = registros.where((c) => c.motivo == null).toList();
    final rechazados = registros.where((c) => c.motivo != null).toList();
    final fotos = ref.watch(pendienteDeEnvioProvider).fotos;
    final fotosMalas = [...?ref.watch(fotosPorSubirProvider).value?.where((f) => f.error != null)];
    if (espacio == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: ValueListenableBuilder<AvanceSync>(
          valueListenable: espacio.motor.avance,
          builder: (context, a, _) => FilledButton(
            onPressed: a.enCurso ? null : espacio.motor.sincronizar,
            child: Text(a.enCurso ? tr('Sincronizando…') : tr('Enviar ahora')),
          ),
        ),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<AvanceSync>(
          valueListenable: espacio.motor.avance,
          builder: (context, a, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Por enviar'), style: textos.headlineLarge),
                    const SizedBox(height: 6),
                    Text(
                      ultima == null ? tr('Todavía no se ha conectado') : tr('Última conexión: {0}', [cuando(ultima)]),
                      style: textos.bodySmall,
                    ),
                    const SizedBox(height: Medidas.separacion),
                    const AvisoSesionVencida(),
                    if (a.problema == Problema.cuentaLimitada)
                      Aviso(
                        tr('La cuenta tiene un pago pendiente. Los registros siguen guardados y se envían cuando se confirme el pago.'),
                        icono: Icons.lock_outline,
                        estado: Estado.amarillo,
                      )
                    else if (a.problema == Problema.servidor)
                      Aviso(
                        tr('El servidor tuvo un problema. Los registros siguen guardados y se intentará de nuevo.'),
                        icono: Icons.error_outline,
                        estado: Estado.amarillo,
                      )
                    else if (a.problema == Problema.sinConexion)
                      Aviso(
                        porEnviar.isEmpty && fotos == 0
                            ? tr('Sin señal. Puede seguir trabajando.')
                            : tr('Sin señal. Lo guardado en el celular se envía solo cuando vuelva.'),
                        icono: Icons.cloud_off_outlined,
                      )
                    else if (cola.isEmpty && fotos == 0 && fotosMalas.isEmpty)
                      Aviso(tr('Todo está enviado.'), icono: Icons.cloud_done_outlined),
                  ],
                ),
              ),
              for (final c in porEnviar) Fila(child: _Registro(c)),
              if (fotos > 0)
                Fila(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('{0} por subir', [contarFotos(fotos)]), style: textos.titleSmall),
                      Text(tr('El registro ya se envió. Falta la imagen.'), style: textos.bodySmall),
                    ],
                  ),
                ),
              if (rechazados.isNotEmpty || fotosMalas.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(Medidas.margen, 24, Medidas.margen, 4),
                  child: Text(tr('Necesita corrección'), style: textos.titleLarge),
                ),
                for (final f in fotosMalas)
                  Fila(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Una foto no se pudo subir'), style: textos.titleSmall),
                        Text(tr('El servidor no la aceptó: {0}', [f.error]), style: textos.bodyMedium),
                        TextButton(
                          style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
                          onPressed: () async {
                            final si = await confirmar(
                              context,
                              tr('¿Descartar la foto?'),
                              tr('Se borra de este celular y no se puede recuperar.'),
                              tr('Descartar'),
                            );
                            if (si) await (espacio.base.delete(espacio.base.fotosPendientes)..where((x) => x.id.equals(f.id))).go();
                          },
                          child: Text(tr('Descartar')),
                        ),
                      ],
                    ),
                  ),
                for (final c in rechazados)
                  Fila(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Registro(c),
                        const SizedBox(height: 8),
                        Text(tr('El servidor no lo aceptó: {0}', [tr(c.motivo!)]), style: textos.bodyMedium),
                        Text(tr('Regístrelo de nuevo con el dato correcto y descarte este.'), style: textos.bodySmall),
                        TextButton(
                          style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
                          onPressed: () => _descartar(context, espacio.base, c),
                          child: Text(tr('Descartar')),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _descartar(BuildContext context, BaseLocal base, OutboxData c) async {
    final si = await confirmar(
      context,
      tr('¿Descartar {0}?', [c.titulo]),
      tr('Se borra de este celular y no se puede recuperar.'),
      tr('Descartar'),
    );
    if (si) await base.descartar(c.grupo);
  }
}

Future<bool> confirmar(BuildContext context, String titulo, String texto, String accion) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo, style: Theme.of(context).textTheme.titleLarge),
        content: Text(texto),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Volver'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(accion)),
        ],
      ),
    ) ??
    false;

class _Registro extends StatelessWidget {
  const _Registro(this.c);
  final OutboxData c;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(c.titulo, style: textos.titleSmall),
        Text('${c.detalle}, ${cuando(DateTime.parse(c.hechoEn).toLocal())}', style: textos.bodySmall),
      ],
    );
  }
}
