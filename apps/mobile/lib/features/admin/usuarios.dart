import 'dart:math';

import 'package:flutter/foundation.dart' show setEquals;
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
import '../../core/idioma.dart';

Map<String, String> get nombresDeRol => {
  'conductor': tr('Conductor'),
  'tecnico': tr('Técnico'),
  'jefe_taller': tr('Jefe de taller'),
  'administrador': tr('Administrador'),
};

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
        child: FilledButton(onPressed: () => context.push('/usuarios/nuevo'), child: Text(tr('Crear usuario'))),
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Medidas.margen, 4, Medidas.margen, 8),
            child: Text(tr('Usuarios'), style: textos.headlineLarge),
          ),
          if (ref.watch(soySuperusuarioProvider)) const _PermisoVehiculos(),
          if (usuarios == null) const Center(child: CircularProgressIndicator()),
          for (final u in usuarios ?? const <Usuario>[])
            Fila(
              // Al superusuario nadie más le cambia la cuenta (RN-25).
              alTocar: _editable(u, ref) ? () => context.push('/usuarios/${u.id}') : null,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.nombre, style: textos.titleSmall),
                        Text(
                          [
                            nombresDeRol[u.rol] ?? u.rol,
                            if (u.superusuario) tr('superusuario'),
                            if (usuarios!.where((j) => j.id == u.jefeId).firstOrNull case final j?) tr('grupo de {0}', [j.nombre]),
                            ?u.correo ?? u.telefono,
                            if (!u.activo) tr('desactivado'),
                          ].join(', '),
                          style: textos.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (_editable(u, ref)) const Icon(Icons.chevron_right),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

bool _editable(Usuario u, WidgetRef ref) => !u.superusuario || u.id == ref.watch(sesionProvider)?.usuarioId;

/// Lo ve solo el superusuario: si los demás administradores pueden agregar vehículos (RF-64).
class _PermisoVehiculos extends ConsumerStatefulWidget {
  const _PermisoVehiculos();

  @override
  ConsumerState<_PermisoVehiculos> createState() => _PermisoVehiculosState();
}

class _PermisoVehiculosState extends ConsumerState<_PermisoVehiculos> {
  bool _guardando = false;

  Future<void> _cambiar(bool si) async {
    setState(() => _guardando = true);
    final mensajes = ScaffoldMessenger.of(context);
    final error = await intentar(() => ref.read(enLineaProvider).permitirVehiculos(si));
    if (error == null) await (await ref.read(espacioProvider.future)).motor.sincronizar();
    if (error != null) mensajes.showSnackBar(SnackBar(content: Text(error)));
    if (mounted) setState(() => _guardando = false);
  }

  @override
  Widget build(BuildContext context) => SwitchListTile(
    key: const Key('admin-agrega'),
    contentPadding: const EdgeInsets.symmetric(horizontal: Medidas.margen),
    value: ref.watch(adminAgregaVehiculosProvider).value ?? true,
    onChanged: _guardando ? null : _cambiar,
    title: Text(tr('Los administradores pueden agregar vehículos'), style: Theme.of(context).textTheme.titleSmall),
    subtitle: Text(tr('Usted siempre puede, porque es el superusuario. No cambia lo que hace el jefe de taller. Necesita señal.')),
  );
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

  /// El grupo del jefe que se está editando (RF-61).
  Set<String> _grupo = {};
  Set<String> _grupoAntes = {};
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
      title: Text(tr('Contraseña inicial'), style: Theme.of(context).textTheme.titleLarge),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(clave, style: cifraGrande.copyWith(fontSize: 24)),
          const SizedBox(height: 12),
          Text(tr('Désela a la persona ahora: no se vuelve a mostrar. Ella la cambia en Perfil, Contraseña.')),
        ],
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Ya la anoté')))],
    ),
  );

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    final c = _contacto.text.trim();
    final esCorreo = c.contains('@');
    if (nombre.isEmpty) return setState(() => _error = tr('Escriba el nombre.'));
    if (esCorreo ? !RegExp(r'^\S+@\S+\.\S+$').hasMatch(c) : c.replaceAll(RegExp(r'\D'), '').length < 7) {
      return setState(() => _error = tr('Escriba un correo o un teléfono válido: con él inicia sesión.'));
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
        if (_rol == 'jefe_taller' && a.activo && !setEquals(_grupo, _grupoAntes)) 'tecnicos': _grupo.toList(),
      };
      if (cambios.isNotEmpty && !await _hacer((l) => l.editarUsuario(a.id, cambios))) return;
    }
    if (mounted) context.pop();
  }

  Future<void> _nuevaClave(Usuario u) async {
    final si = await confirmar(
      context,
      tr('¿Dar una contraseña nueva?'),
      tr('La anterior deja de servir y se cierra la sesión de {0} en sus celulares.', [u.nombre]),
      tr('Dar contraseña'),
    );
    if (!si) return;
    final clave = claveInicial();
    if (await _hacer((l) => l.editarUsuario(u.id, {'clave': clave}))) await _mostrarClave(clave);
  }

  Future<void> _activar(Usuario u, {required bool activo}) async {
    if (!activo) {
      final si = await confirmar(
        context,
        tr('¿Desactivar a {0}?', [u.nombre]),
        tr('No podrá entrar. Lo que registró se conserva{0}.', [u.rol == 'conductor' ? tr(' y su vehículo queda sin conductor') : '']),
        tr('Desactivar'),
      );
      if (!si) return;
    }
    if (await _hacer((l) => l.editarUsuario(u.id, {'activo': activo})) && mounted) context.pop();
  }

  Widget _tecnicos(Usuario jefe) {
    final todos = ref.watch(usuariosProvider).value ?? const <Usuario>[];
    final tecnicos = todos.where((t) => t.rol == 'tecnico' && (t.activo || _grupo.contains(t.id))).toList();
    final textos = Theme.of(context).textTheme;
    return Campo(
      tr('Sus técnicos'),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tecnicos.isEmpty
                ? tr('Todavía no hay técnicos. Créelos en Usuarios.')
                : tr('En "Quién cambió qué" verá solo a su grupo. A un técnico sin grupo lo ven todos los jefes.'),
            style: textos.bodySmall,
          ),
          for (final t in tecnicos)
            CheckboxListTile(
              key: Key('grupo-${t.id}'),
              contentPadding: EdgeInsets.zero,
              value: _grupo.contains(t.id),
              onChanged: (si) => setState(() {
                _error = null;
                si! ? _grupo.add(t.id) : _grupo.remove(t.id);
              }),
              title: Text(t.nombre, style: textos.titleSmall),
              // Al marcarlo pasa de un grupo al otro: un técnico tiene un solo jefe.
              subtitle: switch (todos.where((j) => j.id == t.jefeId && j.id != jefe.id).firstOrNull) {
                final j? => Text(tr('Ahora está con {0}', [j.nombre]), style: textos.bodySmall),
                _ => null,
              },
            ),
        ],
      ),
    );
  }

  /// Para quien ya no trabaja ahí y pide que se quiten sus datos, o no puede entrar a hacerlo.
  Future<void> _suprimir(Usuario u) async {
    final si = await confirmar(
      context,
      tr('¿Borrar los datos de {0}?', [u.nombre]),
      tr('Se borran su nombre, su contacto y su contraseña. Los trabajos que registró quedan sin su nombre. No se puede deshacer.'),
      tr('Borrar sus datos'),
    );
    if (!si) return;
    if (await _hacer((l) => l.suprimirUsuario(u.id)) && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.id != null && _antes == null) {
      final u = ref.watch(usuariosProvider).value?.where((x) => x.id == widget.id).firstOrNull;
      if (u == null) {
        return SinDatos(ref.watch(usuariosProvider).value == null ? null : tr('Este usuario ya no está.'));
      }
      _antes = u;
      _rol = u.rol;
      _nombre.text = u.nombre;
      _contacto.text = u.correo ?? u.telefono ?? '';
      _grupoAntes = {
        for (final t in ref.read(usuariosProvider).value!)
          if (t.jefeId == u.id) t.id,
      };
      _grupo = {..._grupoAntes};
    }
    final u = _antes;
    final propio = u != null && u.id == ref.watch(sesionProvider)?.usuarioId;
    return Formulario(
      titulo: u == null ? tr('Crear usuario') : tr('Editar usuario'),
      detalle: u == null ? tr('Necesita señal. Al guardar se muestra su contraseña inicial.') : tr('Necesita señal.'),
      accion: _guardando ? tr('Guardando…') : (u == null ? tr('Crear usuario') : tr('Guardar datos')),
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        Campo(
          tr('Nombre'),
          TextField(
            key: const Key('nombre'),
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            inputFormatters: [LengthLimitingTextInputFormatter(120)],
            onChanged: (_) => setState(() => _error = null),
          ),
        ),
        Campo(
          tr('Correo o teléfono'),
          TextField(
            key: const Key('contacto'),
            controller: _contacto,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            onChanged: (_) => setState(() => _error = null),
          ),
        ),
        Campo(
          tr('Rol'),
          propio
              ? Text(tr('Administrador. No puede cambiar su propio rol.'), style: Theme.of(context).textTheme.bodySmall)
              : Opciones(opciones: nombresDeRol, elegida: _rol, alElegir: (r) => setState(() => _rol = r)),
        ),
        if (u != null && u.activo && _rol == 'jefe_taller') _tecnicos(u),
        if (u != null && !propio) ...[
          const SizedBox(height: 28),
          OutlinedButton(onPressed: _guardando ? null : () => _nuevaClave(u), child: Text(tr('Dar una contraseña nueva'))),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _guardando ? null : () => _activar(u, activo: !u.activo),
            child: Text(u.activo ? tr('Desactivar') : tr('Volver a activar')),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: _guardando ? null : () => _suprimir(u), child: Text(tr('Borrar sus datos'))),
        ],
      ],
    );
  }
}
