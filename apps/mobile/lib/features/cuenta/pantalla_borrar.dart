import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../../core/network/cliente_api.dart';
import '../../core/platform/cuenta_google.dart';
import '../registros/formulario.dart';
import 'pantalla_por_enviar.dart' show confirmar;

/// Borrar la cuenta propia (RF-42). Primero dice qué se borra; lo decide el servidor.
class PantallaBorrarCuenta extends ConsumerStatefulWidget {
  const PantallaBorrarCuenta({super.key});

  @override
  ConsumerState<PantallaBorrarCuenta> createState() => _PantallaBorrarCuentaState();
}

class _PantallaBorrarCuentaState extends ConsumerState<PantallaBorrarCuenta> {
  final _clave = TextEditingController();
  bool _borrando = false;
  bool _ver = false;
  String? _error;

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  Future<void> _borrar(LoQueSeBorra que, {required bool conGoogle}) async {
    if (!conGoogle && _clave.text.isEmpty) {
      setState(() => _error = tr('Escriba su contraseña.'));
      return;
    }
    final si = await confirmar(
      context,
      que.completa ? tr('¿Borrar la cuenta completa?') : tr('¿Borrar su cuenta?'),
      tr('Es inmediato y no se puede deshacer.'),
      tr('Borrar para siempre'),
    );
    if (!si || !mounted) return;
    setState(() {
      _borrando = true;
      _error = null;
    });
    final mensajes = ScaffoldMessenger.of(context);
    var cancelo = false;
    String? error;
    try {
      error = await intentar(() async {
        final quien = conGoogle ? await ref.read(cuentaGoogleProvider).elegir() : null;
        cancelo = conGoogle && quien == null;
        if (!cancelo) await ref.read(enLineaProvider).borrarCuenta(que, clave: conGoogle ? null : _clave.text, google: quien);
      });
    } on FalloGoogle {
      error = tr('No se pudo usar su cuenta de Google. Intente de nuevo.');
    }
    if (!mounted) return;
    if (error != null || cancelo) {
      // Lo que se borraría pudo cambiar: se vuelve a preguntar.
      ref.invalidate(loQueSeBorraProvider);
      setState(() {
        _borrando = false;
        _error = error;
      });
      return;
    }
    await cerrarSesion(ref, avisar: false);
    mensajes.showSnackBar(SnackBar(content: Text(tr('Su cuenta se borró'))));
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final sesion = ref.watch(sesionProvider);
    if (sesion == null) return const SizedBox.shrink();
    final consulta = ref.watch(loQueSeBorraProvider);
    final que = consulta.value;
    final (:porEnviar, porCorregir: _, :fotos) = ref.watch(pendienteDeEnvioProvider);
    // Sus trabajos se quedan en la empresa: no se pueden perder. Con la cuenta completa se borran igual.
    final falta = que != null && !que.completa && porEnviar + fotos > 0;
    return Formulario(
      titulo: tr('Borrar mi cuenta'),
      detalle: tr('Es inmediato y no se puede deshacer.'),
      accion: _borrando
          ? tr('Borrando…')
          : sesion.conGoogle
          ? tr('Confirmar con Google y borrar')
          : tr('Borrar mi cuenta'),
      alGuardar: _borrando || que == null || falta ? null : () => _borrar(que, conGoogle: sesion.conGoogle),
      error: _error,
      campos: [
        const SizedBox(height: Medidas.margen),
        if (que == null && consulta.hasError) ...[
          Aviso(tr('Para ver qué se borraría necesita señal.'), icono: Icons.error_outline, estado: Estado.rojo),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => ref.invalidate(loQueSeBorraProvider), child: Text(tr('Reintentar'))),
        ] else if (que == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          for (final linea in _explicar(que))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(linea, style: textos.bodyMedium),
            ),
          if (falta) Aviso(tr('Tiene registros sin enviar. Espere a que se envíen antes de borrar su cuenta.')),
          if (!sesion.conGoogle) ...[
            Campo(
              tr('Contraseña'),
              TextField(
                key: const Key('clave'),
                controller: _clave,
                obscureText: !_ver,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) => setState(() => _error = null),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _ver,
              onChanged: (x) => setState(() => _ver = x),
              title: Text(tr('Mostrar lo que escribo'), style: textos.titleSmall),
            ),
          ],
        ],
      ],
    );
  }
}

List<String> _explicar(LoQueSeBorra q) => !q.completa
    ? [
        tr('En {0} se borran su nombre, su contacto y su contraseña.', [q.empresa]),
        tr('Los trabajos que registró quedan en el historial de los vehículos, sin su nombre.'),
      ]
    : [
        q.individual
            ? tr('Se borra su cuenta completa: sus vehículos, los repuestos, todo el historial y las fotos.')
            : tr('Se borra la cuenta completa de {0}, con todo el historial y las fotos. Vehículos: {1}. Personas: {2}.', [
                q.empresa,
                q.vehiculos,
                q.personas,
              ]),
        if (!q.individual) tr('Usted es el único administrador. Si no quiere borrar la empresa, nombre antes a otro en Usuarios.'),
        tr('Descargue antes los reportes que necesite conservar.'),
      ];
