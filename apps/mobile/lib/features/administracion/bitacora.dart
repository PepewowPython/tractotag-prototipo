import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/piezas_ui.dart';
import '../../app/proveedores.dart';
import '../../app/theme.dart';
import '../../core/distancia.dart';
import '../../core/domain/administracion.dart';
import '../../core/domain/vencimientos.dart';
import '../../core/idioma.dart';
import '../cuenta/pantalla_perfil.dart' show nombresDeRol;
import '../piezas/costos.dart' show pesos;
import 'comun.dart';

/// Qué se hizo, según la tabla: al crear y al cambiar.
Map<String, (String, String)> get _acciones => {
  'vehiculos': (tr('Registró un vehículo'), tr('Cambió un vehículo')),
  'usuarios': (tr('Creó un usuario'), tr('Cambió un usuario')),
  'piezas': (tr('Registró un repuesto'), tr('Cambió un repuesto')),
  'instalaciones': (tr('Instaló un repuesto'), tr('Retiró un repuesto')),
  'intervenciones': (tr('Registró un trabajo'), tr('Anuló un trabajo')),
  'tareas_programadas': (tr('Creó una tarea'), tr('Cambió una tarea')),
  'lecturas_km': (tr('Anotó el kilometraje'), tr('Anuló un kilometraje')),
  'novedades': (tr('Reportó una novedad'), tr('Cambió una novedad')),
  'acoples': (tr('Enganchó un remolque'), tr('Soltó un remolque')),
  'tipos_pieza': (tr('Agregó una clase de pieza'), tr('Cambió una clase de pieza')),
  'plantillas_tarea': (tr('Agregó una tarea al catálogo'), tr('Cambió una tarea del catálogo')),
  'precios_repuesto': (tr('Agregó un precio a la lista'), tr('Cambió un precio de la lista')),
  'proveedores': (tr('Agregó un proveedor'), tr('Cambió un proveedor')),
  'documentos': (tr('Agregó un papel'), tr('Cambió un papel')),
  'solicitudes': (tr('Pidió una compra'), tr('Respondió una compra')),
  'gastos': (tr('Anotó un gasto'), tr('Anuló un gasto')),
  'facturas_compra': (tr('Anotó una factura'), tr('Cambió una factura')),
  'inventarios': (tr('Hizo el inventario'), tr('Anuló un inventario')),
  'empresas': (tr('Creó la empresa'), tr('Cambió la empresa')),
};

Map<String, String> get _campos => {
  'activo': tr('Activo'),
  'admin_agrega_vehiculos': tr('Los administradores pueden agregar vehículos'),
  'superusuario': tr('Superusuario'),
  'anio': tr('Año'),
  'asignada_a': tr('Asignada a'),
  'cantidad': tr('Cantidad'),
  'codigo': tr('Código'),
  'conductor_id': tr('Conductor'),
  'correo': tr('Correo'),
  'costo_cop': tr('Precio'),
  'descripcion': tr('Descripción'),
  'entidad': tr('Entidad'),
  'estado': tr('Estado'),
  'factura': tr('Número de factura'),
  'factura_compra_id': tr('Factura'),
  'forma_pago': tr('Cómo se pagó'),
  'iva_cop': tr('IVA'),
  'retencion_cop': tr('Retención'),
  'subtotal_cop': tr('Subtotal'),
  'tipo_soporte': tr('Tipo de soporte'),
  'total_cop': tr('Total'),
  'codigo_unico': tr('CUFE o CUDS'),
  'tipo_documento': tr('Tipo de documento'),
  'direccion': tr('Dirección'),
  'municipio': tr('Municipio'),
  'fecha': tr('Fecha'),
  'fecha_compra': tr('Fecha de compra'),
  'hasta': tr('Hasta'),
  'intervalo_dias': tr('Cada cuántos días'),
  'jefe_id': tr('Jefe de su grupo'),
  'intervalo_horas': tr('Cada cuántas horas'),
  'intervalo_km': tr('Cada cuántos km'),
  'km_hasta': tr('Al retirar (km)'),
  'lote': tr('Lote'),
  'marca': tr('Marca'),
  'minimo_bodega': tr('Mínimo en bodega'),
  'modelo': tr('Modelo'),
  'motivo_anulacion': tr('Motivo'),
  'motivo_cancelacion': tr('Motivo'),
  'motivo_retiro': tr('Motivo'),
  'motor': tr('Motor'),
  'nit': tr('NIT'),
  'nombre': tr('Nombre'),
  'numero': tr('Número'),
  'parado_desde': tr('Fuera de servicio desde'),
  'parado_motivo': tr('Motivo'),
  'placa': tr('Placa'),
  'proveedor_id': tr('Proveedor'),
  'precio_cop': tr('Precio'),
  'referencia': tr('Referencia'),
  'respondida_por': tr('Respondió'),
  'respuesta': tr('Respuesta'),
  'rol': tr('Rol'),
  'telefono': tr('Teléfono'),
  'valor_cop': tr('Valor'),
  'vence': tr('Vence'),
  'vence_fecha': tr('Vence (fecha)'),
  'vence_horas': tr('Vence (horas)'),
  'vence_km': tr('Vence (km)'),
  'vida_util_km': tr('Cuánto suele durar (km)'),
};

/// Quién cambió qué y qué decía antes (RF-60). Se consulta en línea: el celular no guarda la bitácora.
class PantallaBitacora extends ConsumerStatefulWidget {
  const PantallaBitacora({super.key});

  @override
  ConsumerState<PantallaBitacora> createState() => _PantallaBitacoraState();
}

class _PantallaBitacoraState extends ConsumerState<PantallaBitacora> {
  final _hechos = <Hecho>[];
  String? _siguiente;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _traer();
  }

  Future<void> _traer() async {
    if (!_cargando) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }
    PaginaDeHechos? r;
    final error = await intentar(() async => r = await ref.read(enLineaProvider).bitacora(pagina: _siguiente));
    if (!mounted) return;
    setState(() {
      _cargando = false;
      _error = error;
      if (r case final p?) {
        _hechos.addAll(p.hechos);
        _siguiente = p.siguiente;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Encabezado(
          tr('Quién cambió qué'),
          detalle: (ref.watch(sesionProvider)?.esAdministrador ?? false)
              ? tr('Lo más reciente primero. Necesita señal.')
              : tr('Solo lo que cambia su grupo de técnicos. Lo más reciente primero. Necesita señal.'),
        ),
        for (final h in _hechos) _HechoEnLista(h, linea: h != _hechos.last),
        Padding(
          padding: const EdgeInsets.all(Medidas.margen),
          child: _cargando
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Aviso(
                  _error!,
                  estado: Estado.rojo,
                  accion: TextButton(onPressed: _traer, child: Text(tr('Intentar de nuevo'))),
                )
              : _siguiente != null
              ? OutlinedButton(onPressed: _traer, child: Text(tr('Ver más')))
              : Text(_hechos.isEmpty ? tr('Todavía no hay cambios.') : tr('No hay más cambios.')),
        ),
      ],
    ),
  );
}

class _HechoEnLista extends StatelessWidget {
  const _HechoEnLista(this.h, {required this.linea});
  final Hecho h;
  final bool linea;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final (crea, cambia) = _acciones[h.tabla] ?? (tr('Registró algo'), tr('Cambió algo'));
    // El servidor guarda kilómetros; se muestran en la unidad de la persona.
    String valor(String campo, String? v) => switch (v) {
      null || '' => tr('vacío'),
      'true' => tr('sí'),
      'false' => tr('no'),
      final n when campo.endsWith('_cop') && int.tryParse(n) != null => pesos(int.parse(n)),
      final n when campo.endsWith('_horas') && int.tryParse(n) != null => miles(int.parse(n)),
      final f when RegExp(r'^\d{4}-\d\d-\d\d').hasMatch(f) && DateTime.tryParse(f) != null => fechaCorta(
        f.length == 10 ? DateTime.parse(f) : DateTime.parse(f).toLocal(),
      ),
      _ when campo == 'rol' => nombresDeRol[v] ?? v,
      _ when campo == 'placa' => placa(v),
      final n when (campo.endsWith('_km') || campo.startsWith('km_')) && int.tryParse(n) != null => distancia(int.parse(n)),
      _ => v,
    };
    return Fila(
      linea: linea,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(h.nuevo ? crea : cambia, style: textos.titleSmall),
          if (h.que != null || h.placa != null)
            Text(
              [
                if (h.que != null) h.tabla == 'vehiculos' ? placa(h.que!) : trDato(h.que!),
                if (h.placa != null && h.placa != h.que) placa(h.placa!),
              ].join(', '),
              style: textos.bodyMedium,
            ),
          for (final c in h.cambios)
            Text(
              '${_campos[c.campo] ?? c.campo.replaceAll('_', ' ')}: ${valor(c.campo, c.antes)} → ${valor(c.campo, c.despues)}',
              style: textos.bodyMedium,
            ),
          Text([quienFue(h.quien) ?? tr('Alguien'), cuando(h.en)].join(', '), style: textos.bodySmall),
        ],
      ),
    );
  }
}
