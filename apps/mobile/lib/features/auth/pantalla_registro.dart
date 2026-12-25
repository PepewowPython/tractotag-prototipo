import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/proveedores.dart';
import '../../core/domain/identificacion.dart';
import '../../core/platform/cuenta_google.dart';
import '../../demo/demo.dart' show personasDemo;
import '../cuenta/pantalla_clave.dart' show minimoClave;
import '../cuenta/pantalla_por_enviar.dart' show confirmar;
import '../registros/formulario.dart';
import '../../core/idioma.dart';

/// Crea una cuenta (RF-40): de empresa, con NIT, y quien la registra queda de administrador; o personal, con documento.
class PantallaRegistro extends ConsumerStatefulWidget {
  const PantallaRegistro({this.google, super.key});

  /// Si viene de Google, la cuenta es personal y solo falta el documento.
  final IdentidadGoogle? google;

  @override
  ConsumerState<PantallaRegistro> createState() => _PantallaRegistroState();
}

class _PantallaRegistroState extends ConsumerState<PantallaRegistro> {
  final _empresa = TextEditingController();
  final _nit = TextEditingController();
  final _documento = TextEditingController();
  late bool _personal = widget.google != null;
  String _tipo = 'CC';
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _ver = false;
  bool _acepta = false;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_empresa, _nit, _documento, _nombre, _correo, _clave]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _falta() {
    if (_personal) {
      if (errorDeDocumento(_documento.text) case final e?) return e;
    } else {
      if (_empresa.text.trim().isEmpty) return tr('Escriba el nombre de la empresa.');
      if (errorDeNit(_nit.text) case final e?) return e;
    }
    if (widget.google == null) {
      if (_datosPropios() case final e?) return e;
    }
    return _acepta ? null : tr('Para registrarse debe aceptar la política de tratamiento de datos.');
  }

  String? _datosPropios() {
    if (_nombre.text.trim().isEmpty) return tr('Escriba su nombre.');
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_correo.text.trim())) return tr('Revise el correo.');
    if (_clave.text.length < minimoClave) return tr('La contraseña debe tener al menos {0} caracteres.', [minimoClave]);
    return null;
  }

  Future<void> _guardar() async {
    var error = _falta();
    if (error == null) {
      setState(() {
        _guardando = true;
        _error = null;
      });
      // Al abrirse la sesión, el router lleva a la flota.
      final cuenta = _personal
          ? {
              'documento': {'tipo': _tipo, 'numero': _documento.text.trim()},
            }
          : {'empresa': _empresa.text.trim(), 'nit': _nit.text.trim()};
      final enLinea = ref.read(enLineaProvider);
      error = await intentar(
        () => switch (widget.google) {
          final quien? => enLinea.registrarConGoogle(quien, cuenta),
          null => enLinea.registrar({...cuenta, 'nombre': _nombre.text.trim(), 'correo': _correo.text.trim(), 'clave': _clave.text}),
        },
      );
    }
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _error = error;
    });
    if (error != null || !ref.read(demoProvider)) return;
    final entrar = await confirmar(
      context,
      tr('Los datos están bien'),
      tr(
        'En la app real aquí se crea la cuenta. La demostración no guardó nada: puede entrar como la administradora de la flota ficticia.',
      ),
      tr('Entrar'),
    );
    if (entrar && mounted) await ref.read(almacenSesionProvider).guardar(personasDemo.last.$1);
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    Widget campo(String nombre, String clave, TextEditingController c, {TextInputType? teclado, bool oculto = false}) => Campo(
      nombre,
      TextField(
        key: Key(clave),
        controller: c,
        keyboardType: teclado,
        obscureText: oculto,
        autocorrect: false,
        enableSuggestions: !oculto,
        textCapitalization: teclado == null && !oculto ? TextCapitalization.words : TextCapitalization.none,
        onChanged: (_) => setState(() => _error = null),
      ),
    );
    return Formulario(
      titulo: tr('Crear una cuenta'),
      detalle: _personal
          ? tr('Para quien maneja su propio vehículo: uno con motor y hasta 5 remolques. Necesita señal.')
          : tr('Usted queda de administrador y después agrega a su equipo. Necesita señal.'),
      accion: _guardando ? tr('Creando…') : tr('Crear cuenta'),
      alGuardar: _guardando ? null : _guardar,
      error: _error,
      campos: [
        if (widget.google case final quien?)
          Campo(tr('Su cuenta de Google'), Text(quien.correo, style: textos.bodyMedium))
        else
          Campo(
            tr('¿Para quién es?'),
            Opciones<bool>(
              opciones: {false: tr('Una empresa'), true: tr('Solo para mí')},
              elegida: _personal,
              alElegir: (x) => setState(() {
                _personal = x;
                _error = null;
              }),
            ),
          ),
        if (_personal) ...[
          Campo(
            tr('Tipo de documento'),
            Opciones<String>(opciones: tiposDocumento, elegida: _tipo, alElegir: (x) => setState(() => _tipo = x)),
          ),
          campo(tr('Número de documento'), 'documento', _documento, teclado: TextInputType.number),
        ] else ...[
          campo(tr('Nombre de la empresa'), 'empresa', _empresa),
          // Teclado de texto: el numérico de algunos celulares no trae el guion.
          campo(tr('NIT, con dígito de verificación'), 'nit', _nit, teclado: TextInputType.text),
        ],
        if (widget.google == null) ...[
          campo(tr('Su nombre'), 'nombre', _nombre),
          campo(tr('Su correo'), 'correo', _correo, teclado: TextInputType.emailAddress),
          campo(tr('Contraseña, de {0} caracteres o más', [minimoClave]), 'clave', _clave, oculto: !_ver),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _ver,
            onChanged: (x) => setState(() => _ver = x),
            title: Text(tr('Mostrar la contraseña'), style: textos.titleSmall),
          ),
        ],
        CheckboxListTile(
          key: const Key('politica'),
          value: _acepta,
          onChanged: (v) => setState(() {
            _acepta = v!;
            _error = null;
          }),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(tr('Acepto la política de tratamiento de datos'), style: textos.bodyMedium),
        ),
        TextButton(onPressed: () => context.push('/politica'), child: Text(tr('Leer la política'))),
      ],
    );
  }
}
