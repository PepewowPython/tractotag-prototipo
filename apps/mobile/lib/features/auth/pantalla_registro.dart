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
import 'campo_codigo.dart';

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
  final _codigo = TextEditingController();
  final _focoCodigo = FocusNode();

  /// A qué correo se envió el código. Si la persona lo cambia, hay que pedir otro.
  String? _enviadoA;
  bool _ver = false;
  bool _acepta = false;
  bool _terminos = false;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_empresa, _nit, _documento, _nombre, _correo, _clave, _codigo]) {
      c.dispose();
    }
    _focoCodigo.dispose();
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
    if (!_terminos) return tr('Para registrarse debe aceptar los términos de uso.');
    return _acepta ? null : tr('Para registrarse debe aceptar la política de tratamiento de datos.');
  }

  String? _datosPropios() {
    if (_nombre.text.trim().isEmpty) return tr('Escriba su nombre.');
    if (!pareceCorreo(_correo.text)) return tr('Revise el correo.');
    if (_clave.text.length < minimoClave) return tr('La contraseña debe tener al menos {0} caracteres.', [minimoClave]);
    return null;
  }

  /// El correo se comprueba con un código, si el servidor los envía. Con Google ya está comprobado (RF-47).
  bool get _conCodigo => widget.google == null && (ref.read(ofreceProvider).value?.correo ?? false);
  bool get _faltaPedirlo => _conCodigo && _enviadoA != _correo.text.trim();

  Future<void> _pedirCodigo() async {
    final correo = _correo.text.trim();
    var error = _falta();
    if (error == null) {
      setState(() {
        _guardando = true;
        _error = null;
      });
      error = await intentar(() => ref.read(enLineaProvider).pedirCodigo(correo, 'registro'));
    }
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _error = error;
      if (error == null) _enviadoA = correo;
    });
    if (error != null) return;
    _codigo.clear();
    _focoCodigo.requestFocus();
  }

  Future<void> _guardar() async {
    if (_faltaPedirlo) return _pedirCodigo();
    var error = _falta() ?? (_conCodigo ? errorDeCodigo(_codigo.text) : null);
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
          null => enLinea.registrar({
            ...cuenta,
            'nombre': _nombre.text.trim(),
            'correo': _correo.text.trim(),
            'clave': _clave.text,
            if (_conCodigo) 'codigo': _codigo.text,
          }),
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
    ref.watch(ofreceProvider);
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
      accion: _faltaPedirlo
          ? (_guardando ? tr('Un momento…') : tr('Enviarme el código'))
          : _guardando
          ? tr('Creando…')
          : tr('Crear cuenta'),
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
          key: const Key('terminos'),
          value: _terminos,
          onChanged: (v) => setState(() {
            _terminos = v!;
            _error = null;
          }),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(tr('Acepto los términos de uso'), style: textos.bodyMedium),
        ),
        TextButton(onPressed: () => context.push('/terminos'), child: Text(tr('Leer los términos'))),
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
        if (_conCodigo && !_faltaPedirlo) ...[
          const SizedBox(height: 12),
          Text(tr('Enviamos un código a {0}. Escríbalo para crear la cuenta.', [_enviadoA]), style: textos.bodyMedium),
          CampoCodigo(
            control: _codigo,
            foco: _focoCodigo,
            alCambiar: () => setState(() => _error = null),
            pedirOtro: _guardando ? null : _pedirCodigo,
          ),
        ],
      ],
    );
  }
}
