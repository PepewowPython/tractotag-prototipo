import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import 'actualizacion.dart';
import 'pantalla_por_enviar.dart';

const _roles = {'conductor': 'Conductor', 'tecnico': 'Técnico', 'jefe_taller': 'Jefe de taller', 'administrador': 'Administrador'};

class PantallaPerfil extends ConsumerStatefulWidget {
  const PantallaPerfil({super.key});

  @override
  ConsumerState<PantallaPerfil> createState() => _PantallaPerfilState();
}

class _PantallaPerfilState extends ConsumerState<PantallaPerfil> {
  bool _saliendo = false;

  Future<void> _salir(int rechazados) async {
    final si = await confirmar(
      context,
      '¿Cerrar la sesión?',
      rechazados == 0
          ? 'Se borran los datos descargados en este celular. Para volver a entrar necesita señal.'
          : 'Se borran los datos de este celular, incluidos los registros por corregir ($rechazados).',
      'Cerrar sesión',
    );
    if (!si || !mounted) return;
    setState(() => _saliendo = true);
    await cerrarSesion(ref);
  }

  Future<void> _salirDeDemo({bool reiniciar = false}) async {
    if (reiniciar &&
        !await confirmar(
          context,
          '¿Reiniciar la demostración?',
          'Se borra lo que registró y la flota vuelve a como estaba.',
          'Reiniciar',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _saliendo = true);
    await salirDeDemo(ref, reiniciar: reiniciar);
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
                    s.individual ? 'Dueño, plan individual' : [_roles[s.rol] ?? s.rol, if (empresa.isNotEmpty) empresa].join(', '),
                    style: textos.bodySmall,
                  ),
                ],
              ),
            ),
            const Divider(thickness: 8, height: 8, color: Colores.fondo),
            if (ref.watch(actualizacionProvider).value != null)
              const Padding(padding: EdgeInsets.fromLTRB(Medidas.margen, Medidas.margen, Medidas.margen, 0), child: AvisoActualizacion()),
            if (demo)
              const Fila(child: _Dato('Demostración', 'La flota es ficticia y lo que registre queda solo en este celular'))
            else
              Fila(
                alTocar: () => context.push('/por-enviar'),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Por enviar', style: textos.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            porEnviar + rechazados + fotos == 0
                                ? 'Todo está enviado'
                                : [
                                    if (porEnviar > 0) '$porEnviar por enviar',
                                    if (rechazados > 0) '$rechazados por corregir',
                                    if (fotos > 0) '${contarFotos(fotos)} por subir',
                                  ].join(', '),
                            style: textos.bodyMedium,
                          ),
                          if (ultima != null) Text('Última conexión: ${cuando(ultima)}', style: textos.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            if (s.contacto.isNotEmpty) Fila(child: _Dato(s.contacto.contains('@') ? 'Correo' : 'Teléfono', s.contacto)),
            if (s.esAdministrador)
              Fila(alTocar: () => context.push('/usuarios'), child: const _Enlace('Usuarios', 'Crear, editar y desactivar')),
            if (s.editaCatalogo)
              Fila(alTocar: () => context.push('/catalogo'), child: const _Enlace('Catálogo', 'Tareas, intervalos y clases de pieza')),
            if (s.esAdministrador)
              Fila(
                alTocar: () => context.push('/datos-desgaste'),
                child: const _Enlace('Datos de desgaste', 'Decidir si se comparten promedios'),
              ),
            // Quien se registró con Google no tiene una contraseña de Tractotag.
            if (!s.individual && !demo) Fila(alTocar: () => context.push('/clave'), child: const _Enlace('Contraseña', 'Cambiarla')),
            if (!demo)
              Fila(alTocar: () => context.push('/politica'), child: const _Enlace('Política de datos', 'Qué se guarda y sus derechos')),
            Fila(
              alTocar: () => showLicensePage(context: context, applicationName: 'Tractotag', applicationVersion: versionApp),
              child: const Row(
                children: [
                  Expanded(child: _Dato('Versión y licencias', versionApp)),
                  Icon(Icons.chevron_right),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Medidas.margen),
              child: Column(
                children: demo
                    ? [
                        OutlinedButton(onPressed: _saliendo ? null : () => _salirDeDemo(), child: const Text('Entrar como otra persona')),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _saliendo ? null : () => _salirDeDemo(reiniciar: true),
                          child: const Text('Reiniciar la demostración'),
                        ),
                      ]
                    : [
                        if (falta > 0) ...[
                          Aviso(
                            'Tiene ${porEnviar > 0 ? (porEnviar == 1 ? '1 registro' : '$porEnviar registros') : contarFotos(fotos)} sin enviar. Espere a tener señal antes de cerrar la sesión.',
                          ),
                          const SizedBox(height: Medidas.separacion),
                        ],
                        OutlinedButton(
                          onPressed: cola == null || !fotosListas || falta > 0 || _saliendo ? null : () => _salir(rechazados),
                          child: Text(_saliendo ? 'Cerrando…' : 'Cerrar sesión'),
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
const versionApp = '0.2.0';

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
