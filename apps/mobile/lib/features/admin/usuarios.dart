import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../cuenta/pantalla_por_enviar.dart' show confirmar;
import '../registros/formulario.dart';

const nombresDeRol = {'conductor': 'Conductor', 'tecnico': 'Técnico', 'jefe_taller': 'Jefe de taller', 'administrador': 'Administrador'};

/// Usuarios de la empresa (RF-22). Solo la ve el administrador.
class PantallaUsuarios extends ConsumerWidget {
  const PantallaUsuarios({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final usuarios = ref.watch(usuariosProvider).value;
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BarraAccion(
        child: FilledButton(onPressed: () => context.push('/usuarios/nuevo'), child: const Text('Crear usuario')),
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
            child: Text('Usuarios', style: textos.headlineLarge),
          ),
          if (usuarios == null) const Center(child: CircularProgressIndicator()),
          for (final u in usuarios ?? const <Usuario>[])
            Fila(
              alTocar: () => context.push('/usuarios/${u.id}'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.nombre, style: textos.titleSmall),
                        Text(
                          [nombresDeRol[u.rol] ?? u.rol, ?u.correo ?? u.telefono, if (!u.activo) 'desactivado'].join(', '),
                          style: textos.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Una contraseña fácil de dictar. El usuario la cambia después de entrar.
String claveInicial([Random? azar]) {
  const letras = 'abcdefghjkmnpqrstuvwxyz23456789';
  final r = azar ?? Random.secure();
  String grupo() => [for (var i = 0; i < 4; i++) letras[r.nextInt(letras.length)]].join();
  return '${grupo()}-${grupo()}-${grupo()}';
}

/// Crear o editar. Va siempre en línea: las contraseñas no se guardan en el celular.
class FormularioUsuario extends ConsumerStatefulWidget {
  const FormularioUsuario({this.id, super.key});
  final String? id;

  @override
  ConsumerState<FormularioUsuario> createState() => _FormularioUsuarioState();
}

class _FormularioUsuarioState extends ConsumerState<FormularioUsuario> {
  final String _nuevoId = nuevoId();
  final _nombre = TextEditingController();
  final _contacto = TextEditingController();
  String _rol = 'conductor';
  Usuario? _antes;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _contacto.dispose();
    super.dispose();
  }

  /// Hace algo en línea y trae el resultado a la base local. Devuelve si salió bien.
  Future<bool> _hacer(Future<void> Function(EnLinea) accion) async {
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await intentar(() => accion(ref.read(enLineaProvider)));
    if (error == null) await (await ref.read(espacioProvider.future)).motor.sincronizar();
    if (!mounted) return false;
    setState(() {
      _guardando = false;
      _error = error;
    });
    return error == null;
  }

  Future<void> _mostrarClave(String clave) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text('Contraseña inicial', style: Theme.of(context).textTheme.titleLarge),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(clave, style: cifraGrande.copyWith(fontSize: 24)),
          const SizedBox(height: 12),
          const Text('Désela a la persona ahora: no se vuelve a mostrar. Ella la cambia en Perfil, Contraseña.'),
        ],
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Ya la anoté'))],
    ),
  );

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    final c = _contacto.text.trim();
    final esCorreo = c.contains('@');
    if (nombre.isEmpty) return setState(() => _error = 'Escriba el nombre.');
    if (esCorreo ? !RegExp(r'^\S+@\S+\.\S+$').hasMatch(c) : c.replaceAll(RegExp(r'\D'), '').length < 7) {
      return setState(() => _error = 'Escriba un correo o un teléfono válido: con él inicia sesión.');
    }
    final a = _antes;
    if (a == null) {
      final clave = claveInicial();
      final bien = await _hacer(
        (l) => l.crearUsuario({'id': _nuevoId, 'nombre': nombre, 'rol': _rol, 'clave': clave, esCorreo ? 'correo' : 'telefono': c}),
      );
      if (!bien) return;
      await _mostrarClave(clave);
    } else {
      final cambios = {
        if (nombre != a.nombre) 'nombre': nombre,
        if (_rol != a.rol) 'rol': _rol,
        if (c != (a.correo ?? a.telefono ?? '')) ...{
          esCorreo ? 'correo' : 'telefono': c,
          // Pasó de correo a teléfono: el correo viejo ya no sirve para entrar.
          if (!esCorreo && a.correo != null) 'correo': null,
        },
      };
      if (cambios.isNotEmpty && !await _hacer((l) => l.editarUsuario(a.id, cambios))) return;
    }
    if (mounted) context.pop();
  }

  Future<void> _nuevaClave(Usuario u) async {
    final si = await confirmar(
      context,
      '¿Dar una contraseña nueva?',
      'La anterior deja de servir y se cierra la sesión de ${u.nombre} en sus celulares.',
      'Dar contraseña',
    );
    if (!si) return;
    final clave = claveInicial();
    if (await _hacer((l) => l.editarUsuario(u.id, {'clave': clave}))) await _mostrarClave(clave);
  }

  Future<void> _activar(Usuario u, {required bool activo}) async {
    if (!activo) {
      final si = await confirmar(
        context,
        '¿Desactivar a ${u.nombre}?',
        'No podrá entrar. Lo que registró se conserva${u.rol == 'conductor' ? ' y su vehículo queda sin conductor' : ''}.',
        'Desactivar',
      );
      if (!si) return;
    }
    if (await _hacer((l) => l.editarUsuario(u.id, {'activo': activo})) && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.id != null && _antes == null) {
      final u = ref.watch(usuariosProvider).value?.where((x) => x.id == widget.id).firstOrNull;
      if (u == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      _antes = u;
      _rol = u.rol;
      _nombre.text = u.nombre;
      _contacto.text = u.correo ?? u.telefono ?? '';
    }
    final u = _antes;
    final propio = u != null && u.id == ref.watch(sesionProvider)?.usuarioId;
    return Formulario(
      titulo: u == null ? 'Crear usuario' : 'Editar usuario',
      detalle: u == null ? 'Necesita señal. Al guardar se muestra su contraseña inicial.' : 'Necesita señal.',
      accion: _guardando ? 'Guardando…' : (u == null ? 'Crear usuario' : 'Guardar datos'),
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        Campo(
          'Nombre',
          TextField(
            key: const Key('nombre'),
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            inputFormatters: [LengthLimitingTextInputFormatter(120)],
            onChanged: (_) => setState(() => _error = null),
          ),
        ),
        Campo(
          'Correo o teléfono',
          TextField(
            key: const Key('contacto'),
            controller: _contacto,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            onChanged: (_) => setState(() => _error = null),
          ),
        ),
        Campo(
          'Rol',
          propio
              ? Text('Administrador. No puede cambiar su propio rol.', style: Theme.of(context).textTheme.bodySmall)
              : Opciones(opciones: nombresDeRol, elegida: _rol, alElegir: (r) => setState(() => _rol = r)),
        ),
        if (u != null && !propio) ...[
          const SizedBox(height: 28),
          OutlinedButton(onPressed: _guardando ? null : () => _nuevaClave(u), child: const Text('Dar una contraseña nueva')),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _guardando ? null : () => _activar(u, activo: !u.activo),
            child: Text(u.activo ? 'Desactivar' : 'Volver a activar'),
          ),
        ],
      ],
    );
  }
}
