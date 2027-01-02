import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/logo.dart';
import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/network/cliente_api.dart';
import '../../core/platform/cuenta_google.dart';
import '../cuenta/pantalla_por_enviar.dart';
import '../../core/idioma.dart';
import '../cuenta/elegir_idioma.dart';
import 'campo_codigo.dart' show pareceCorreo;

class PantallaIngreso extends ConsumerStatefulWidget {
  const PantallaIngreso({super.key});

  @override
  ConsumerState<PantallaIngreso> createState() => _PantallaIngresoState();
}

class _PantallaIngresoState extends ConsumerState<PantallaIngreso> {
  late final _usuario = TextEditingController(text: ref.read(sesionProvider)?.contacto);
  final _clave = TextEditingController();
  bool _ver = false;
  bool _acepta = false;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _usuario.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _ingresar() => _entrar(
    _usuario.text.trim().isEmpty
        ? tr('Escriba su correo o teléfono.')
        : _clave.text.isEmpty
        ? tr('Escriba su contraseña.')
        : null,
    () => ref.read(apiProvider).ingresar(_usuario.text, _clave.text),
  );

  Future<void> _ingresarConGoogle() => _entrar(null, () async {
    final quien = await ref.read(cuentaGoogleProvider).elegir();
    if (quien == null) return;
    try {
      await ref.read(apiProvider).ingresarConGoogle(quien);
    } on ErrorApi catch (e) {
      if (e.estado != 404 || !mounted) rethrow;
      final crear = await confirmar(
        context,
        tr('¿Maneja su propio camión?'),
        tr(
          '{0} no está registrado. Puede crear una cuenta para usted solo con su documento, con un vehículo y hasta 5 remolques. Si trabaja en una empresa, pida al administrador que lo agregue.',
          [quien.correo],
        ),
        tr('Crear mi cuenta'),
      );
      if (crear && mounted) unawaited(context.push('/registro', extra: quien));
    }
  });

  Future<void> _recuperar() async {
    final correo = _usuario.text.trim();
    final cambiada = await context.push<String>('/recuperar', extra: pareceCorreo(correo) ? correo : null);
    if (cambiada == null || !mounted) return;
    _usuario.text = cambiada;
    _clave.clear();
  }

  Future<void> _entrar(String? incompleto, Future<void> Function() abrir) async {
    final falta = incompleto ?? (_acepta ? null : tr('Para entrar debe aceptar la política de tratamiento de datos.'));
    setState(() {
      _error = falta;
      _enviando = falta == null;
    });
    if (falta != null) return;
    String? error;
    try {
      await abrir();
    } on FalloGoogle {
      error = tr('No se pudo usar su cuenta de Google. Entre con su contraseña.');
    } on SinConexion {
      error = tr('No hay conexión con el servidor. Busque señal e intente de nuevo.');
    } on ErrorApi catch (e) {
      error = (e.detalle == null ? null : tr(e.detalle!)) ?? tr('El servidor no respondió bien. Intente en unos minutos.');
    }
    if (mounted) {
      setState(() {
        _error = error;
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final ofrece = ref.watch(ofreceProvider).value;
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Portada(),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.all(Medidas.margen),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('Iniciar sesión'), style: textos.headlineMedium),
                          const SizedBox(height: 16),
                          Text(tr('Correo o teléfono'), style: textos.titleSmall),
                          const SizedBox(height: 6),
                          Semantics(
                            label: tr('Correo o teléfono'),
                            child: TextField(
                              key: const Key('usuario'),
                              controller: _usuario,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              autofillHints: const [AutofillHints.username],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(tr('Contraseña'), style: textos.titleSmall),
                          const SizedBox(height: 6),
                          Semantics(
                            label: tr('Contraseña'),
                            child: TextField(
                              key: const Key('clave'),
                              controller: _clave,
                              obscureText: !_ver,
                              autocorrect: false,
                              enableSuggestions: false,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) => _enviando ? null : _ingresar(),
                              decoration: InputDecoration(
                                suffixIcon: IconButton(
                                  tooltip: _ver ? tr('Ocultar contraseña') : tr('Mostrar contraseña'),
                                  onPressed: () => setState(() => _ver = !_ver),
                                  icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                                ),
                              ),
                            ),
                          ),
                          if (ofrece?.correo ?? false)
                            TextButton(onPressed: _enviando ? null : _recuperar, child: Text(tr('Olvidé mi contraseña')))
                          else ...[
                            const SizedBox(height: 8),
                            Text(tr('Si la olvidó, pida una nueva al administrador de su empresa.'), style: textos.bodySmall),
                          ],
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            key: const Key('politica'),
                            value: _acepta,
                            onChanged: (v) => setState(() => _acepta = v!),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(tr('Acepto la política de tratamiento de datos'), style: textos.bodyMedium),
                          ),
                          TextButton(onPressed: () => context.push('/politica'), child: Text(tr('Leer la política'))),
                          if (_error != null) ...[
                            const SizedBox(height: 8),
                            Semantics(
                              liveRegion: true,
                              child: Aviso(_error!, icono: Icons.error_outline, estado: Estado.rojo),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _enviando ? null : _ingresar,
                            child: Text(_enviando ? tr('Entrando…') : tr('Iniciar sesión')),
                          ),
                          if (ref.watch(cuentaGoogleProvider).activa) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: _enviando ? null : _ingresarConGoogle,
                                child: Text(tr('Continuar con Google')),
                              ),
                            ),
                          ],
                          if (ref.watch(sesionProvider) == null && (ofrece?.registro ?? false)) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: _enviando ? null : () => context.push('/registro'),
                                child: Text(tr('Crear una cuenta')),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(tr('Necesita señal solo para la primera vez. Después puede trabajar sin ella.'), style: textos.bodySmall),
                          // CAM-30: el mecánico de afuera entra con el código que le mandó quien lo llamó.
                          if (ref.watch(sesionProvider) == null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                key: const Key('tengo-codigo'),
                                onPressed: _enviando ? null : () => context.push('/codigo-externo'),
                                child: Text(tr('Tengo un código de trabajo')),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// El símbolo ampliado y recortado: un eje con su pieza marcada.
class Portada extends StatelessWidget {
  const Portada({super.key});

  @override
  Widget build(BuildContext context) => Container(
    height: 176 + MediaQuery.paddingOf(context).top,
    width: double.infinity,
    color: Colores.noche,
    child: Stack(
      children: [
        const Positioned(
          right: -150,
          top: 12,
          child: CustomPaint(
            size: Size.square(300),
            painter: Simbolo(negativo: true, cuerpo: Colores.nocheSuave),
          ),
        ),
        // Solo hay a dónde volver si la sesión venció y el usuario vino desde otra pantalla.
        if (context.canPop())
          const SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: BackButton(color: Colors.white),
            ),
          ),
        const SafeArea(
          child: Align(alignment: Alignment.topRight, child: BotonIdioma()),
        ),
        const Positioned(left: Medidas.margen, bottom: 20, child: Logo(negativo: true)),
      ],
    ),
  );
}
