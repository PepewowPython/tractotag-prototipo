import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/db/base_local.dart';
import '../../core/domain/vencimientos.dart';
import 'campo_fotos.dart';
import 'formulario.dart';

const _lugares = ['Llantas', 'Suspensión', 'Frenos', 'Motor', 'Luces', 'Otro'];

/// Algo que anda mal y el taller debe saber. Lo usa sobre todo el conductor, en la vía.
class PantallaNovedad extends ConsumerStatefulWidget {
  const PantallaNovedad(this.vehiculoId, {super.key});
  final String vehiculoId;

  @override
  ConsumerState<PantallaNovedad> createState() => _PantallaNovedadState();
}

class _PantallaNovedadState extends ConsumerState<PantallaNovedad> {
  final _descripcion = TextEditingController();
  final _km = TextEditingController();
  List<FotoTomada> _fotos = const [];
  String? _lugar;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _descripcion.dispose();
    _km.dispose();
    super.dispose();
  }

  Future<void> _guardar(FlotaResult v) async {
    final texto = _descripcion.text.trim();
    final error = _lugar == null
        ? 'Elija dónde es.'
        : texto.isEmpty
        ? 'Escriba qué pasa.'
        : null;
    setState(() {
      _error = error;
      _guardando = error == null;
    });
    if (error != null) return;

    final usuario = ref.read(sesionProvider)!.usuarioId;
    final espacio = await ref.read(espacioProvider.future);
    final ahora = DateTime.now().toUtc().toIso8601String();
    final km = int.tryParse(_km.text);
    final id = nuevoId();
    await espacio.base.guardar(
      [
        if (km != null && km > v.km) lecturaKm(v.id, km, ahora, usuario),
        // La base no tiene un campo para el lugar: va al comienzo de la descripción.
        CambioLocal('novedades', 'insert', id, {
          'vehiculo_id': v.id,
          'descripcion': _lugar == 'Otro' ? texto : '$_lugar: $texto',
          'km': ?km,
          'reportado_en': ahora,
          'reportado_por': usuario,
        }),
      ],
      titulo: 'Novedad',
      detalle: placa(v.placa),
      fotos: _fotos,
      fotosDe: ('novedad_id', id),
    );
    espacio.motor.sincronizar().ignore();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Novedad guardada en el celular')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final flota = ref.watch(flotaProvider).value;
    final v = flota?.where((x) => x.datos.id == widget.vehiculoId).firstOrNull?.datos;
    if (v == null) {
      return Scaffold(
        appBar: AppBar(),
        body: flota == null
            ? const Center(child: CircularProgressIndicator())
            : const Padding(padding: EdgeInsets.all(Medidas.margen), child: Aviso('Este vehículo ya no está a su cargo.')),
      );
    }
    return Formulario(
      titulo: 'Reportar novedad',
      detalle: '${placa(v.placa)}, el taller la verá con su nombre y la hora',
      accion: 'Guardar novedad',
      alGuardar: _guardando ? null : () => _guardar(v),
      error: _error,
      campos: [
        Campo('Fotos (opcional)', CampoFotos(fotos: _fotos, alCambiar: (f) => setState(() => _fotos = f))),
        Campo(
          '¿Dónde es?',
          Opciones(
            opciones: {for (final l in _lugares) l: l},
            elegida: _lugar,
            alElegir: (l) => setState(() {
              _lugar = l;
              _error = null;
            }),
          ),
        ),
        Campo(
          '¿Qué pasa?',
          TextField(
            key: const Key('descripcion'),
            controller: _descripcion,
            minLines: 2,
            maxLines: 5,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() => _error = null),
          ),
        ),
        Campo(
          'Kilometraje (opcional)',
          TextField(
            key: const Key('km-novedad'),
            controller: _km,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
            decoration: InputDecoration(suffixText: 'km', hintText: 'El último es ${miles(v.km)}'),
          ),
        ),
      ],
    );
  }
}
