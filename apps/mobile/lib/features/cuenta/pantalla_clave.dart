import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/proveedores.dart';
import '../registros/formulario.dart';
import '../../core/idioma.dart';

const minimoClave = 10; // el mismo del servidor (claveNueva)

class PantallaClave extends ConsumerStatefulWidget {
  const PantallaClave({super.key});

  @override
  ConsumerState<PantallaClave> createState() => _PantallaClaveState();
}

class _PantallaClaveState extends ConsumerState<PantallaClave> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _otra = TextEditingController();
  bool _guardando = false;
  bool _ver = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_actual, _nueva, _otra]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    var error = _actual.text.isEmpty
        ? tr('Escriba su contraseña actual.')
        : _nueva.text.length < minimoClave
        ? tr('La nueva debe tener al menos {0} caracteres.', [minimoClave])
        : _nueva.text != _otra.text
        ? tr('Las dos contraseñas nuevas no son iguales.')
        : null;
    if (error == null) {
      setState(() => _guardando = true);
      error = await intentar(() => ref.read(enLineaProvider).cambiarClave(_actual.text, _nueva.text));
    }
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _error = error;
    });
    if (error != null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Contraseña cambiada'))));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    Widget campo(String nombre, String clave, TextEditingController c) => Campo(
      nombre,
      TextField(
        key: Key(clave),
        controller: c,
        obscureText: !_ver,
        autocorrect: false,
        enableSuggestions: false,
        onChanged: (_) => setState(() => _error = null),
      ),
    );
    return Formulario(
      titulo: tr('Cambiar contraseña'),
      detalle: tr('Necesita señal. Se cierra su sesión en los demás celulares.'),
      accion: _guardando ? tr('Cambiando…') : tr('Cambiar contraseña'),
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        campo(tr('Contraseña actual'), 'actual', _actual),
        campo(tr('Contraseña nueva'), 'nueva', _nueva),
        campo(tr('Repita la nueva'), 'otra', _otra),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _ver,
          onChanged: (x) => setState(() => _ver = x),
          title: Text(tr('Mostrar lo que escribo'), style: Theme.of(context).textTheme.titleSmall),
        ),
      ],
    );
  }
}
