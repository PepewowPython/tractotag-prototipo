import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/proveedores.dart';
import '../../core/idioma.dart';
import '../cuenta/pantalla_clave.dart' show minimoClave;
import '../registros/formulario.dart';
import 'campo_codigo.dart';

/// Pone una contraseña nueva con un código que llega al correo (RF-46). Al terminar vuelve al ingreso con ese correo.
class PantallaRecuperar extends ConsumerStatefulWidget {
  const PantallaRecuperar({this.correo, super.key});
  final String? correo;

  @override
  ConsumerState<PantallaRecuperar> createState() => _PantallaRecuperarState();
}

class _PantallaRecuperarState extends ConsumerState<PantallaRecuperar> {
  late final _correo = TextEditingController(text: widget.correo);
  final _codigo = TextEditingController();
  final _nueva = TextEditingController();
  final _foco = FocusNode();

  /// A dónde se envió el código. Hasta entonces solo se pide el correo.
  String? _enviadoA;
  bool _ver = false;
  bool _ocupado = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_correo, _codigo, _nueva]) {
      c.dispose();
    }
    _foco.dispose();
    super.dispose();
  }

  Future<bool> _hacer(String? falta, Future<void> Function() accion) async {
    setState(() {
      _error = falta;
      _ocupado = falta == null;
    });
    if (falta != null) return false;
    final error = await intentar(accion);
    if (!mounted) return false;
    setState(() {
      _error = error;
      _ocupado = false;
    });
    return error == null;
  }

  Future<void> _pedir() async {
    final correo = _correo.text.trim();
    if (await _hacer(pareceCorreo(correo) ? null : tr('Revise el correo.'), () => ref.read(enLineaProvider).pedirCodigo(correo, 'clave'))) {
      setState(() => _enviadoA = correo);
      _codigo.clear();
      _foco.requestFocus();
    }
  }

  Future<void> _cambiar() async {
    final falta =
        errorDeCodigo(_codigo.text) ??
        (_nueva.text.length < minimoClave ? tr('La contraseña debe tener al menos {0} caracteres.', [minimoClave]) : null);
    if (!await _hacer(falta, () => ref.read(enLineaProvider).recuperar(_enviadoA!, _codigo.text, _nueva.text))) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ref.read(demoProvider)
              ? tr('Así se cambia en la app real. La demostración no guardó nada.')
              : tr('Contraseña cambiada. Entre con la nueva.'),
        ),
      ),
    );
    Navigator.of(context).pop(_enviadoA);
  }

  @override
  Widget build(BuildContext context) {
    final enviado = _enviadoA;
    return Formulario(
      titulo: tr('Recuperar la contraseña'),
      detalle: enviado == null
          ? tr('Le enviamos un código a su correo. Si entra con su teléfono, pida una nueva al administrador de su empresa.')
          : tr('Si {0} tiene una cuenta, le llega un código en un momento. Se cierran sus sesiones en todos los celulares.', [enviado]),
      accion: _ocupado
          ? tr('Un momento…')
          : enviado == null
          ? tr('Enviarme el código')
          : tr('Cambiar contraseña'),
      alGuardar: _ocupado
          ? null
          : enviado == null
          ? _pedir
          : _cambiar,
      error: _error,
      campos: enviado == null
          ? [
              Campo(
                tr('Su correo'),
                TextField(
                  key: const Key('correo'),
                  controller: _correo,
                  autofocus: true,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
            ]
          : [
              CampoCodigo(
                control: _codigo,
                foco: _foco,
                alCambiar: () => setState(() => _error = null),
                pedirOtro: _ocupado ? null : _pedir,
              ),
              Campo(
                tr('Contraseña nueva, de {0} caracteres o más', [minimoClave]),
                TextField(
                  key: const Key('nueva'),
                  controller: _nueva,
                  obscureText: !_ver,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _ver,
                onChanged: (x) => setState(() => _ver = x),
                title: Text(tr('Mostrar la contraseña'), style: Theme.of(context).textTheme.titleSmall),
              ),
            ],
    );
  }
}
