import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/avisos/avisos.dart';
import '../../core/avisos/segundo_plano.dart' show mostrarEjemplo;
import '../../core/domain/vencimientos.dart' show placa;
import 'actualizacion.dart';
import 'pantalla_por_enviar.dart';
import '../../core/idioma.dart';

Map<String, String> get nombresDeRol => {
  'conductor': tr('Conductor'),
  'tecnico': tr('Técnico'),
  'jefe_taller': tr('Jefe de taller'),
  'administrador': tr('Administrador'),
};

class PantallaPerfil extends ConsumerStatefulWidget {
  const PantallaPerfil({super.key});

  @override
  ConsumerState<PantallaPerfil> createState() => _PantallaPerfilState();
}

class _PantallaPerfilState extends ConsumerState<PantallaPerfil> {
  bool _saliendo = false;
  bool _descargando = false;

  Future<void> _descargar() async {
    setState(() => _descargando = true);
    final linea = ref.read(enLineaProvider);
    final error = await intentar(() async {
      if (!await linea.abrir(await linea.exportar())) throw StateError('sin navegador');
    });
    if (!mounted) return;
    setState(() => _descargando = false);
    if (error != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _salir(int rechazados) async {
    final si = await confirmar(
      context,
      tr('¿Cerrar la sesión?'),
      rechazados == 0
          ? tr('Se borran los datos descargados en este celular. Para volver a entrar necesita señal.')
          : tr('Se borran los datos de este celular, incluidos los registros por corregir ({0}).', [rechazados]),
      tr('Cerrar sesión'),
    );
    if (!si || !mounted) return;
    setState(() => _saliendo = true);
    await cerrarSesion(ref);
  }

  Future<void> _salirDeDemo({bool reiniciar = false}) async {
    if (reiniciar &&
        !await confirmar(
          context,
          tr('¿Reiniciar la demostración?'),
          tr('Se borra lo que registró y la flota vuelve a como estaba.'),
          tr('Reiniciar'),
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _saliendo = true);
    await salirDeDemo(ref, reiniciar: reiniciar);
  }

  void _avisoDeEjemplo() {
    final v = ref.read(flotaProvider).value?.where((v) => v.pendientes.isNotEmpty).firstOrNull;
    if (v == null) return;
    final p = v.pendientes.first;
    unawaited(mostrarEjemplo(Noticia(trDato(p.titulo), '${placa(v.datos.placa)}. ${p.detalle}')));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('El aviso llega en 5 segundos. Puede salir de la app.'))));
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final s = ref.watch(sesionProvider);
    if (s == null) return const SizedBox.shrink();
    final demo = ref.watch(demoProvider);
    final empresa = ref.watch(empresaProvider).value ?? '';
    final ultima = ref.watch(ultimaSyncProvider).value;
    final cola = ref.watch(colaProvider).value;
    final (:porEnviar, porCorregir: rechazados, :fotos) = ref.watch(pendienteDeEnvioProvider);
    final fotosListas = ref.watch(fotosPorSubirProvider).hasValue;
    // Cerrar la sesión borra la base: nada que falte por enviar se puede perder.
    final falta = porEnviar + fotos;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Medidas.margen, 28, Medidas.margen, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.nombre, style: textos.headlineLarge),
                  const SizedBox(height: 6),
                  Text(
                    s.individual ? tr('Dueño, plan individual') : [nombresDeRol[s.rol] ?? s.rol, if (empresa.isNotEmpty) empresa].join(', '),
                    style: textos.bodySmall,
                  ),
                ],
              ),
            ),
            Divider(thickness: 8, height: 8, color: Colores.fondo),
            if (ref.watch(actualizacionProvider).value != null)
              const Padding(padding: EdgeInsets.fromLTRB(Medidas.margen, Medidas.margen, Medidas.margen, 0), child: AvisoActualizacion()),
            if (demo) ...[
              Fila(child: _Dato(tr('Demostración'), tr('La flota es ficticia y lo que registre queda solo en este celular'))),
              SwitchListTile(
                key: const Key('sin-senal'),
                contentPadding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
                value: !ref.watch(senalDemoProvider),
                onChanged: (sin) => ref.read(senalDemoProvider.notifier).cambiar(!sin),
                title: Text(tr('Simular que no hay señal'), style: textos.titleSmall),
                subtitle: Text(tr('Registre algo y mire cómo espera en el celular'), style: textos.bodySmall),
              ),
              const Divider(indent: Medidas.margen),
              Fila(
                alTocar: _avisoDeEjemplo,
                child: _Enlace(tr('Ver un aviso de ejemplo'), tr('Llega en 5 segundos, aunque salga de la app')),
              ),
            ],
            if (!demo || !ref.watch(senalDemoProvider) || porEnviar > 0)
              Fila(
                alTocar: () => context.push('/por-enviar'),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('Por enviar'), style: textos.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            porEnviar + rechazados + fotos == 0
                                ? tr('Todo está enviado')
                                : [
                                    if (porEnviar > 0) tr('{0} por enviar', [porEnviar]),
                                    if (rechazados > 0) tr('{0} por corregir', [rechazados]),
                                    if (fotos > 0) tr('{0} por subir', [contarFotos(fotos)]),
                                  ].join(', '),
                            style: textos.bodyMedium,
                          ),
                          if (ultima != null) Text(tr('Última conexión: {0}', [cuando(ultima)]), style: textos.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            if (s.editaFlota || s.esAdministrador || s.individual) _Grupo(tr('Administrar')),
            if (ref.watch(cuentaProvider).value?.veValores ?? false)
              Fila(alTocar: () => context.push('/plan'), child: _Enlace(tr('Plan y pagos'), tr('Lo que usted le paga a Tractotag'))),
            if (s.esAdministrador)
              Fila(alTocar: () => context.push('/usuarios'), child: _Enlace(tr('Usuarios'), tr('Crear, editar y desactivar'))),
            if (s.editaFlota)
              Fila(
                alTocar: () => context.push('/contador'),
                child: _Enlace(tr('Para el contador'), tr('Compras con factura y NIT, inventario y gastos')),
              ),
            if (s.editaFlota)
              Fila(
                alTocar: () => context.push('/externos'),
                child: _Enlace(tr('Mecánicos externos'), tr('Trabajos, códigos y cotizaciones')),
              ),
            if (s.editaCatalogo)
              Fila(alTocar: () => context.push('/catalogo'), child: _Enlace(tr('Catálogo'), tr('Tareas, intervalos y clases de pieza'))),
            if (s.esAdministrador)
              Fila(
                alTocar: () => context.push('/datos-desgaste'),
                child: _Enlace(tr('Datos de desgaste'), tr('Decidir si se comparten promedios')),
              ),
            if (s.esAdministrador || s.individual)
              Fila(
                alTocar: _descargando ? null : _descargar,
                child: _Enlace(
                  tr('Descargar los datos'),
                  _descargando ? tr('Preparando el Excel…') : tr('Todo lo registrado, en un Excel'),
                ),
              ),
            _Grupo(tr('Su cuenta')),
            if (s.contacto.isNotEmpty) Fila(child: _Dato(s.contacto.contains('@') ? tr('Correo') : tr('Teléfono'), s.contacto)),
            Fila(alTocar: () => context.push('/configuracion'), child: _Enlace(tr('Configuración'), tr('Idioma, tema, letra y distancia'))),
            // Quien se registró con Google no tiene una contraseña de Tractotag.
            if (!(s.individual && s.conGoogle))
              Fila(alTocar: () => context.push('/clave'), child: _Enlace(tr('Contraseña'), tr('Cambiarla'))),
            Fila(
              alTocar: () => context.push('/borrar-cuenta'),
              child: _Enlace(tr('Borrar mi cuenta'), tr('Ver qué se borra y confirmarlo')),
            ),
            _Grupo(tr('Acerca de la app')),
            Fila(alTocar: () => context.push('/politica'), child: _Enlace(tr('Política de datos'), tr('Qué se guarda y sus derechos'))),
            Fila(alTocar: () => context.push('/terminos'), child: _Enlace(tr('Términos de uso'), tr('Qué ofrece Tractotag y qué no'))),
            Fila(
              alTocar: () => showLicensePage(context: context, applicationName: 'Tractotag', applicationVersion: versionApp),
              child: Row(
                children: [
                  Expanded(child: _Dato(tr('Versión y licencias'), versionApp)),
                  Icon(Icons.chevron_right),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Medidas.margen),
              child: Column(
                children: demo
                    ? [
                        OutlinedButton(onPressed: _saliendo ? null : () => _salirDeDemo(), child: Text(tr('Entrar como otra persona'))),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _saliendo ? null : () => _salirDeDemo(reiniciar: true),
                          child: Text(tr('Reiniciar la demostración')),
                        ),
                      ]
                    : [
                        if (falta > 0) ...[
                          Aviso(
                            tr('Tiene {0} sin enviar. Espere a tener señal antes de cerrar la sesión.', [
                              porEnviar > 0 ? (porEnviar == 1 ? tr('1 registro') : tr('{0} registros', [porEnviar])) : contarFotos(fotos),
                            ]),
                          ),
                          const SizedBox(height: Medidas.separacion),
                        ],
                        OutlinedButton(
                          onPressed: cola == null || !fotosListas || falta > 0 || _saliendo ? null : () => _salir(rechazados),
                          child: Text(_saliendo ? tr('Cerrando…') : tr('Cerrar sesión')),
                        ),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La misma de pubspec.yaml; una prueba comprueba que coincidan.
const versionApp = '0.5.5';

class _Grupo extends StatelessWidget {
  const _Grupo(this.titulo);
  final String titulo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Medidas.margen, 28, Medidas.margen, 4),
    child: Semantics(header: true, child: Text(titulo, style: Theme.of(context).textTheme.titleLarge)),
  );
}

class _Enlace extends StatelessWidget {
  const _Enlace(this.titulo, this.valor);
  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: _Dato(titulo, valor)),
      const Icon(Icons.chevron_right),
    ],
  );
}

class _Dato extends StatelessWidget {
  const _Dato(this.titulo, this.valor);
  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(titulo, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 2),
      Text(valor, style: Theme.of(context).textTheme.bodyMedium),
    ],
  );
}
