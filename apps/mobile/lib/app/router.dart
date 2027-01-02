import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/platform/cuenta_google.dart';
import '../demo/pantalla_demo.dart';
import '../demo/pantalla_reporte_demo.dart';
import '../features/admin/catalogo.dart';
import '../features/administracion/bitacora.dart';
import '../features/administracion/compras.dart';
import '../features/administracion/contador.dart';
import '../features/administracion/facturas.dart';
import '../features/administracion/gastos.dart';
import '../features/administracion/inventario.dart';
import '../features/administracion/papeles.dart';
import '../features/administracion/resumen.dart';
import '../features/admin/usuarios.dart';
import '../features/auth/pantalla_ingreso.dart';
import '../features/auth/pantalla_recuperar.dart';
import '../features/auth/pantalla_registro.dart';
import '../features/cuenta/pantalla_borrar.dart';
import '../features/externos/mi_trabajo.dart';
import '../features/externos/trabajos.dart';
import '../features/cuenta/pantalla_clave.dart';
import '../features/cuenta/pantalla_configuracion.dart';
import '../features/cuenta/pantalla_datos_desgaste.dart';
import '../features/cuenta/pantalla_plan.dart';
import '../features/cuenta/pantalla_perfil.dart';
import '../features/cuenta/pantalla_politica.dart';
import '../features/cuenta/pantalla_por_enviar.dart';
import '../features/flota/formulario_vehiculo.dart';
import '../features/flota/pantalla_flota.dart';
import '../features/piezas/costos.dart';
import '../features/piezas/formulario_pieza.dart';
import '../features/piezas/informe_costos.dart';
import '../features/piezas/piezas.dart';
import '../features/piezas/precios.dart';
import '../features/registros/pantalla_cambio.dart';
import '../features/registros/pantalla_fotos.dart';
import '../features/registros/pantalla_inspeccion.dart';
import '../features/registros/pantalla_novedad.dart';
import '../features/registros/pantalla_tarea.dart';
import '../features/vehiculo/pantalla_ficha.dart';
import '../features/vehiculo/pantalla_reporte.dart';
import '../features/tareas/formulario_tarea.dart';
import '../features/tareas/pantalla_tareas.dart';
import '../features/vehiculo/pantalla_vehiculo.dart';
import 'proveedores.dart';
import 'theme.dart';
import '../core/idioma.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final almacen = ref.watch(almacenSesionProvider);
  final router = GoRouter(
    initialLocation: '/flota',
    refreshListenable: almacen,
    redirect: (context, estado) {
      final s = almacen.actual;
      final enIngreso = const {'/login', '/registro', '/recuperar', '/codigo-externo'}.contains(estado.matchedLocation);
      if (const {'/politica', '/terminos'}.contains(estado.matchedLocation)) return null;
      if (s == null) return enIngreso ? null : '/login';
      // El mecánico externo (CAM-30) solo tiene su trabajo: cualquier otra pantalla lo lleva allá.
      if (s.esExterno) return estado.matchedLocation.startsWith('/trabajo-externo') ? null : '/trabajo-externo';
      if (enIngreso && !s.vencida) return '/flota';
      return _registra.hasMatch(estado.matchedLocation) && (ref.read(cuentaProvider).value?.limitada ?? false) ? '/limitada' : null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => ref.read(demoProvider) ? const PantallaDemo() : const PantallaIngreso()),
      GoRoute(
        path: '/registro',
        builder: (_, s) => PantallaRegistro(google: s.extra as IdentidadGoogle?),
      ),
      GoRoute(
        path: '/recuperar',
        builder: (_, s) => PantallaRecuperar(correo: s.extra as String?),
      ),
      GoRoute(path: '/terminos', builder: (_, _) => const PantallaTerminos()),
      GoRoute(path: '/codigo-externo', builder: (_, _) => const PantallaCodigoExterno()),
      GoRoute(path: '/trabajo-externo', builder: (_, _) => const PantallaMiTrabajo()),
      GoRoute(path: '/trabajo-externo/cotizar', builder: (_, _) => const FormularioCotizacion()),
      GoRoute(path: '/externos', builder: (_, _) => const PantallaExternos()),
      GoRoute(
        path: '/externos/nuevo',
        builder: (_, s) => FormularioExterno(vehiculo: s.uri.queryParameters['vehiculo']!),
      ),
      GoRoute(
        path: '/externos/:id',
        builder: (_, s) => PantallaTrabajoExterno(s.pathParameters['id']!, codigo: s.extra as String?),
      ),
      GoRoute(path: '/politica', builder: (_, _) => const PantallaPolitica()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, marco) => _Marco(marco),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/flota', builder: (_, _) => const PantallaFlota())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/tareas', builder: (_, _) => const PantallaTareas())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/piezas', builder: (_, _) => const PantallaPiezas())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/perfil', builder: (_, _) => const PantallaPerfil())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/resumen', builder: (_, _) => const PantallaResumen())],
          ),
        ],
      ),
      GoRoute(path: '/vehiculo-nuevo', builder: (_, _) => const FormularioVehiculo()),
      GoRoute(
        path: '/vehiculo/:id/editar',
        builder: (_, s) => FormularioVehiculo(id: s.pathParameters['id']),
      ),
      GoRoute(path: '/vehiculo/:id', builder: (_, s) => PantallaVehiculo(s.pathParameters['id']!)),
      GoRoute(path: '/vehiculo/:id/ficha', builder: (_, s) => PantallaFicha(s.pathParameters['id']!)),
      GoRoute(path: '/vehiculo/:id/repuestos', builder: (_, s) => RepuestosDelVehiculo(s.pathParameters['id']!)),
      GoRoute(
        path: '/tarea-nueva',
        builder: (_, s) => FormularioTarea(vehiculo: s.uri.queryParameters['vehiculo'], posicion: s.uri.queryParameters['posicion']),
      ),
      GoRoute(
        path: '/tarea/:id/editar',
        builder: (_, s) => FormularioTarea(id: s.pathParameters['id']),
      ),
      GoRoute(path: '/tarea/:id', builder: (_, s) => PantallaTarea(s.pathParameters['id']!)),
      GoRoute(path: '/cambio/:posicion', builder: (_, s) => PantallaCambio(s.pathParameters['posicion']!)),
      GoRoute(path: '/inspeccion/:posicion', builder: (_, s) => PantallaInspeccion(s.pathParameters['posicion']!)),
      GoRoute(
        path: '/papeles',
        builder: (_, s) => PantallaPapeles(vehiculo: s.uri.queryParameters['vehiculo']),
      ),
      GoRoute(
        path: '/papel-nuevo',
        builder: (_, s) => FormularioPapel(vehiculo: s.uri.queryParameters['vehiculo']),
      ),
      GoRoute(
        path: '/papel/:id/editar',
        builder: (_, s) => FormularioPapel(id: s.pathParameters['id']),
      ),
      GoRoute(path: '/compras', builder: (_, _) => const PantallaCompras()),
      GoRoute(path: '/compra-nueva', builder: (_, _) => const FormularioCompra()),
      GoRoute(path: '/contador', builder: (_, _) => const PantallaContador()),
      GoRoute(path: '/gastos', builder: (_, _) => const PantallaGastos()),
      GoRoute(path: '/gasto-nuevo', builder: (_, _) => const FormularioGasto()),
      GoRoute(path: '/facturas', builder: (_, _) => const PantallaFacturas()),
      GoRoute(
        path: '/factura/:id',
        builder: (_, s) => FormularioFactura(id: _id(s)),
      ),
      GoRoute(path: '/inventario', builder: (_, _) => const PantallaInventario()),
      GoRoute(path: '/inventario/contar', builder: (_, _) => const PantallaConteo()),
      GoRoute(path: '/inventarios', builder: (_, _) => const PantallaInventarios()),
      GoRoute(path: '/inventarios/:id', builder: (_, s) => PantallaInventarioHecho(s.pathParameters['id']!)),
      GoRoute(path: '/bitacora', builder: (_, _) => const PantallaBitacora()),
      GoRoute(path: '/costos', builder: (_, _) => const PantallaCostos()),
      GoRoute(path: '/precios', builder: (_, _) => const PantallaPrecios()),
      GoRoute(
        path: '/precios/:id',
        builder: (_, s) => FormularioPrecio(id: s.pathParameters['id'] == 'nuevo' ? null : s.pathParameters['id']),
      ),
      GoRoute(path: '/duracion', builder: (_, _) => const PantallaDuracion()),
      GoRoute(path: '/datos-desgaste', builder: (_, _) => const PantallaDatosDesgaste()),
      GoRoute(path: '/pieza-nueva', builder: (_, _) => const FormularioPieza()),
      GoRoute(path: '/pieza/:id', builder: (_, s) => FichaPieza(s.pathParameters['id']!)),
      GoRoute(
        path: '/pieza/:id/editar',
        builder: (_, s) => FormularioPieza(id: s.pathParameters['id']),
      ),
      GoRoute(path: '/novedad/:vehiculo', builder: (_, s) => PantallaNovedad(s.pathParameters['vehiculo']!)),
      GoRoute(path: '/fotos/:registro', builder: (_, s) => PantallaFotos(s.pathParameters['registro']!)),
      GoRoute(path: '/reporte/:vehiculo', builder: (_, s) => PantallaReporte(s.pathParameters['vehiculo']!)),
      GoRoute(
        path: '/reporte/:vehiculo/muestra',
        builder: (_, s) => PantallaReporteDemo(s.pathParameters['vehiculo']!, desde: s.uri.queryParameters['desde']),
      ),
      GoRoute(path: '/borrar-cuenta', builder: (_, _) => const PantallaBorrarCuenta()),
      GoRoute(path: '/configuracion', builder: (_, _) => const PantallaConfiguracion()),
      GoRoute(path: '/clave', builder: (_, _) => const PantallaClave()),
      GoRoute(path: '/usuarios', builder: (_, _) => const PantallaUsuarios()),
      GoRoute(path: '/usuarios/nuevo', builder: (_, _) => const FormularioUsuario()),
      GoRoute(
        path: '/usuarios/:id',
        builder: (_, s) => FormularioUsuario(id: s.pathParameters['id']),
      ),
      GoRoute(path: '/catalogo', builder: (_, _) => const PantallaCatalogo()),
      GoRoute(
        path: '/catalogo/tarea/:id',
        builder: (_, s) => FormularioPlantilla(id: _id(s)),
      ),
      GoRoute(
        path: '/catalogo/pieza/:id',
        builder: (_, s) => FormularioTipo(id: _id(s)),
      ),
      GoRoute(path: '/plan', builder: (_, _) => const PantallaPlan()),
      GoRoute(path: '/limitada', builder: (_, _) => const PantallaLimitada()),
      GoRoute(path: '/por-enviar', builder: (_, _) => const PantallaPorEnviar()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Las pantallas para registrar trabajo, cerradas mientras la cuenta tenga un pago atrasado (RF-44). Editar usuarios queda
/// abierto: siempre se puede desactivar a alguien.
final _registra = RegExp(
  r'^/(vehiculo-nuevo|tarea-nueva|pieza-nueva|papel-nuevo|compra-nueva|gasto-nuevo|inventario/contar|usuarios/nuevo|externos/nuevo|(tarea|cambio|inspeccion|novedad|factura)/.+|(vehiculo|pieza|papel)/[^/]+/editar|(catalogo|precios)/.+)$',
);

/// "nueva" en la ruta es un registro que todavía no existe.
String? _id(GoRouterState s) => s.pathParameters['id'] == 'nueva' ? null : s.pathParameters['id'];

class _Marco extends ConsumerWidget {
  const _Marco(this.marco);
  final StatefulNavigationShell marco;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El conductor no tiene tareas ni repuestos: lo suyo está en su vehículo.
    final ramas = [
      0,
      if (!(ref.watch(sesionProvider)?.esConductor ?? true)) ...[1, 2],
      // El resumen es para quien administra. En la barra va antes de Perfil.
      if (ref.watch(sesionProvider)?.editaFlota ?? false) 4,
      3,
    ];
    return Scaffold(
      body: marco,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colores.borde)),
        ),
        // Con la letra grande los nombres se partían en dos renglones: aquí crecen solo hasta donde caben. El ícono no cambia.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: ramas.length > 4 ? 1 : 1.2,
          child: NavigationBar(
            selectedIndex: ramas.contains(marco.currentIndex) ? ramas.indexOf(marco.currentIndex) : 0,
            onDestinationSelected: (i) => marco.goBranch(ramas[i], initialLocation: ramas[i] == marco.currentIndex),
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.local_shipping_outlined),
                selectedIcon: Icon(Icons.local_shipping),
                label: tr('Flota'),
              ),
              if (ramas.contains(1))
                NavigationDestination(icon: Icon(Icons.checklist_outlined), selectedIcon: Icon(Icons.checklist), label: tr('Tareas')),
              if (ramas.contains(2))
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: tr('Repuestos'),
                ),
              if (ramas.contains(4))
                NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: tr('Resumen')),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: tr('Perfil')),
            ],
          ),
        ),
      ),
    );
  }
}
