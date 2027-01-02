import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/avisos/segundo_plano.dart';
import '../core/db/base_local.dart';
import '../core/domain/catalogo_referencia.dart';
import '../core/domain/administracion.dart';
import '../core/domain/cuenta.dart';
import '../core/domain/externos.dart';
import '../core/domain/ficha_tecnica.dart';
import '../core/domain/plantilla.dart';
import '../core/domain/tablero.dart';
import '../core/domain/vehiculo.dart';
import '../core/network/cliente_api.dart';
import '../core/platform/boveda.dart';
import '../core/platform/camara.dart';
import '../core/platform/cuenta_google.dart';
import '../core/sync/espacio.dart';
import '../core/sync/motor_sync.dart';
import '../demo/demo.dart';
import '../features/auth/sesion.dart';
import '../features/cuenta/actualizacion.dart';
import '../features/flota/resumen.dart';
import '../core/ajustes.dart';
import '../core/idioma.dart';

export '../core/sync/espacio.dart';

/// Si la app corre como demostración, sin servidor. Es fijo en cada versión; las pruebas lo cambian.
final demoProvider = Provider<bool>((ref) => modoDemo);

/// En la demostración se puede simular que no hay señal, para mostrar que se sigue trabajando.
final senalDemoProvider = NotifierProvider<SenalDemo, bool>(SenalDemo.new);

class SenalDemo extends Notifier<bool> {
  @override
  bool build() => true;

  Future<void> cambiar(bool hay) async {
    state = hay;
    await (await ref.read(espacioProvider.future)).motor.sincronizar();
  }
}

final bovedaProvider = Provider<Boveda>((ref) => BovedaSegura());

/// El idioma de la app (RF-41). Quien arme textos fuera de una pantalla debe mirarlo para rehacerlos.
final idiomaProvider = NotifierProvider<IdiomaElegido, Idioma>(IdiomaElegido.new);

class IdiomaElegido extends Notifier<Idioma> {
  @override
  Idioma build() => idiomaActual;

  Future<void> elegir(Idioma idioma) async {
    idiomaActual = idioma;
    state = idioma;
    await ref.read(bovedaProvider).escribir('idioma', idioma.name);
  }
}

/// Tema, letra y distancia (RF-48, RF-49). Quien arme textos con distancias fuera de una pantalla debe mirarlo para rehacerlos.
final ajustesProvider = NotifierProvider<AjustesElegidos, Ajustes>(AjustesElegidos.new);

class AjustesElegidos extends Notifier<Ajustes> {
  @override
  Ajustes build() => ajustes;

  Future<void> cambiar(Ajustes a) async {
    state = ajustes = a;
    await a.guardar(ref.read(bovedaProvider));
  }
}

/// Se abre en main antes de dibujar la primera pantalla.
final almacenSesionProvider = Provider<AlmacenSesion>((ref) => throw UnimplementedError('falta en main'));

final apiProvider = Provider<ClienteApi>((ref) => ClienteApi(urlApi, ref.watch(almacenSesionProvider)));

final sesionProvider = Provider<Sesion?>((ref) {
  final almacen = ref.watch(almacenSesionProvider);
  almacen.addListener(ref.invalidateSelf);
  ref.onDispose(() => almacen.removeListener(ref.invalidateSelf));
  return almacen.actual;
});

final espacioProvider = FutureProvider<Espacio>((ref) async {
  final quien = ref.watch(sesionProvider.select((s) => s == null ? null : (s.usuarioId, s.dispositivoId)));
  if (quien == null) throw StateError('no hay sesión');
  final (usuarioId, dispositivoId) = quien;
  var descartado = false;
  ref.onDispose(() => descartado = true);

  final boveda = ref.watch(bovedaProvider);
  final demo = ref.watch(demoProvider);
  // En la demostración todos comparten una base: lo que hace uno lo ve el siguiente.
  final dueno = demo ? 'demo' : usuarioId;
  final base = BaseLocal.cifrada(await archivoDeBase(dueno), await boveda.llaveDeBase(dueno));
  final espacio = Espacio(
    base,
    demo
        ? MotorSync(
            base,
            ApiDemo(base, _datosDemo, haySenal: () => ref.read(senalDemoProvider)),
            dispositivoId: dispositivoId,
            subeFotos: false,
          )
        : MotorSync(base, ref.read(apiProvider), dispositivoId: dispositivoId),
  );
  if (descartado) {
    await espacio.cerrar();
    throw StateError('la sesión cambió');
  }
  ref.onDispose(espacio.cerrar);

  final motor = espacio.motor;
  if (demo) {
    await motor.sincronizar(); // la primera vez carga la flota
    return espacio;
  }
  final red = Connectivity().onConnectivityChanged.listen((r) {
    if (!r.contains(ConnectivityResult.none)) unawaited(motor.sincronizar());
  });
  final ciclo = AppLifecycleListener(
    onResume: () {
      // Lo que se haya bajado con la app cerrada, para que las pantallas lo vuelvan a leer.
      base.markTablesUpdated(base.allTables);
      unawaited(motor.sincronizar());
    },
  );
  final sesion = ref.read(sesionProvider)!;
  final atender = AtenderSegundoPlano(espacio, sesion);
  ref
    ..onDispose(red.cancel)
    ..onDispose(ciclo.dispose)
    ..onDispose(atender.cerrar)
    ..listen(sesionProvider, (antes, ahora) {
      if ((antes?.vencida ?? false) && ahora != null && !ahora.vencida) unawaited(motor.sincronizar());
    });
  unawaited(motor.sincronizar());
  return espacio;
}, retry: (_, _) => null);

Future<Map<String, Object?>> _datosDemo() async {
  final b = await rootBundle.load('assets/demo/datos.json.gz');
  return datosDemo(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes), DateTime.now());
}

StreamProvider<T> _consulta<T>(Stream<T> Function(BaseLocal) f) => StreamProvider<T>((ref) async* {
  yield* f((await ref.watch(espacioProvider.future)).base);
}, retry: (_, _) => null);

final _vehiculosProvider = _consulta((b) => b.flota().watch());
final _tareasProvider = _consulta((b) => b.tareasAbiertas().watch());
final _inspeccionesProvider = _consulta((b) => b.ultimasInspecciones().watch());
final tareasProvider = _tareasProvider;
final colaProvider = _consulta((b) => b.cola().watch());
final fotosPorSubirProvider = _consulta((b) => b.fotosPorSubir().watch());

/// La cola como la entiende quien la mira: lo que se guardó de una vez (kilometraje, trabajo y fotos) es un solo registro.
List<OutboxData> porRegistro(Iterable<OutboxData> cola) {
  final vistos = <(String, bool)>{};
  return [
    for (final c in cola)
      if (vistos.add((c.grupo, c.motivo == null))) c,
  ];
}

/// Cuánto falta por salir de este celular. fotos: las que esperan a subir después de su registro.
final pendienteDeEnvioProvider = Provider<({int porEnviar, int porCorregir, int fotos})>((ref) {
  final cola = porRegistro(ref.watch(colaProvider).value ?? const []);
  final enCola = {for (final c in ref.watch(colaProvider).value ?? const <OutboxData>[]) c.filaId};
  final fotos = ref.watch(fotosPorSubirProvider).value ?? const [];
  final porEnviar = cola.where((c) => c.motivo == null).length;
  return (
    porEnviar: porEnviar,
    porCorregir: cola.length - porEnviar + fotos.where((f) => f.error != null).length,
    fotos: ref.watch(demoProvider) ? 0 : fotos.where((f) => f.error == null && !enCola.contains(f.id)).length,
  );
});

final camaraProvider = Provider<Camara>((ref) => CamaraDelCelular());
final cuentaGoogleProvider = Provider<CuentaGoogle>((ref) => CuentaGoogleDelCelular());

final conductoresProvider = _consulta((b) => b.conductores().watch());
final enganchesProvider = _consulta((b) => b.enganches().watch());

typedef Ofrece = ({bool registro, bool correo});

/// Lo que solo puede hacer el servidor y por eso necesita señal. Las pruebas lo reemplazan completo.
class EnLinea {
  EnLinea(this._api);
  final ClienteApi _api;

  /// El servidor crea las posiciones y las primeras tareas del vehículo.
  Future<void> crearVehiculo(Map<String, Object?> datos) => _api.crearVehiculo(datos);
  Future<void> crearUsuario(Map<String, Object?> datos) => _api.crearUsuario(datos);
  Future<void> editarUsuario(String id, Map<String, Object?> datos) => _api.editarUsuario(id, datos);
  Future<void> suprimirUsuario(String id) => _api.suprimirUsuario(id);
  Future<String> exportar() => _api.exportar();
  Future<void> aceptarPolitica() => _api.aceptarPolitica();
  Future<void> cambiarClave(String actual, String nueva) => _api.cambiarClave(actual, nueva);
  Future<LoQueSeBorra> loQueSeBorra() => _api.loQueSeBorra();
  Future<void> borrarCuenta(LoQueSeBorra visto, {String? clave, IdentidadGoogle? google}) =>
      _api.borrarCuenta(visto, clave: clave, google: google);
  Future<String> reporte(String vehiculo, Map<String, Object?> opciones) => _api.reporte('vehiculo/$vehiculo', opciones);

  /// Lo gastado en repuestos por toda la flota, en PDF o Excel.
  Future<String> costos(Map<String, Object?> opciones) => _api.reporte('costos', opciones);

  /// Los repuestos comprados, con factura y NIT, para el contador (RF-62).
  Future<String> compras(Map<String, Object?> opciones) => _api.reporte('compras', opciones);

  /// Un inventario terminado, para firmarlo o entregarlo al contador (RF-63).
  Future<String> inventario(String id, Map<String, Object?> opciones) => _api.reporte('inventario/$id', opciones);
  Future<void> compartirDesgaste(bool comparte) => _api.compartirDesgaste(comparte);
  Future<void> aprobarDesde(int? valor) => _api.aprobarDesde(valor);
  Future<void> permitirVehiculos(bool si) => _api.permitirVehiculos(si);
  Future<PaginaDeHechos> bitacora({String? pagina}) => _api.bitacora(pagina: pagina);

  Future<void> registrar(Map<String, Object?> datos) => _api.registrar(datos);
  Future<void> registrarConGoogle(IdentidadGoogle quien, Map<String, Object?> cuenta) => _api.registrarConGoogle(quien, cuenta);

  Future<void> pedirCodigo(String correo, String motivo) => _api.pedirCodigo(correo, motivo);
  Future<void> recuperar(String correo, String codigo, String nueva) => _api.recuperar(correo, codigo, nueva);

  /// Si el servidor deja crear cuentas con contraseña y si envía códigos por correo. Sin señal no se ofrece nada.
  Future<Ofrece> ofrece() async {
    try {
      final v = await _api.version();
      return (registro: v['registro_abierto'] == true, correo: v['correo'] == true);
    } on Exception {
      return (registro: false, correo: false);
    }
  }

  /// Qué versión de la app hay publicada. null si no se pudo saber: nunca estorba para trabajar.
  Future<VersionPublicada?> version() async {
    try {
      return VersionPublicada.deJson(await _api.version());
    } on Exception {
      return null;
    }
  }

  /// Cómo va el pago de la cuenta. null si el servidor no cobra o no se pudo saber.
  Future<Cuenta?> cuenta() async {
    try {
      return Cuenta.deJson(await _api.cuenta());
    } on Exception {
      return null;
    }
  }

  Future<bool> abrir(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  // Mecánico externo (CAM-30). Todo en línea.
  Future<void> ingresarExterno(String codigo) => _api.ingresarExterno(codigo);
  Future<TrabajoExterno> miTrabajoExterno() async => TrabajoExterno.deJson(await _api.miTrabajoExterno());

  /// Sube las fotos que falten y manda la cotización. Si se cae la señal a mitad de camino, se repite igual: las fotos y la
  /// cotización llevan su id desde que se tomaron y el servidor no las duplica.
  Future<TrabajoExterno> cotizarExterno(Map<String, Object?> datos, List<(String, FotoTomada)> fotos) async {
    for (final (id, foto) in fotos) {
      try {
        await _api.subirFotoExterna(id, foto.jpeg);
      } on ErrorApi catch (e) {
        if (e.estado != 409) rethrow; // ya estaba subida
      }
    }
    return TrabajoExterno.deJson(
      await _api.cotizarExterno({
        ...datos,
        'fotos': [for (final (id, _) in fotos) id],
      }),
    );
  }

  Future<TrabajoExterno> avisarTermine() async => TrabajoExterno.deJson(await _api.avisarTermine());
  Future<List<TrabajoExterno>> trabajosExternos() async => [for (final t in await _api.trabajosExternos()) TrabajoExterno.deJson(t)];
  Future<TrabajoExterno> trabajoExterno(String id) async => TrabajoExterno.deJson(await _api.trabajoExterno(id));
  Future<TrabajoExterno> crearTrabajoExterno(Map<String, Object?> datos) async =>
      TrabajoExterno.deJson(await _api.crearTrabajoExterno(datos));
  Future<TrabajoExterno> codigoNuevoExterno(String id) async => TrabajoExterno.deJson(await _api.codigoNuevoExterno(id));
  Future<TrabajoExterno> terminarTrabajoExterno(String id, String? motivo) async =>
      TrabajoExterno.deJson(await _api.terminarTrabajoExterno(id, motivo));
  Future<TrabajoExterno> alargarTrabajoExterno(String id, int dias) async =>
      TrabajoExterno.deJson(await _api.alargarTrabajoExterno(id, dias));
  Future<TrabajoExterno> decidirCotizacion(String id, bool aprobar, String? motivo) async =>
      TrabajoExterno.deJson(await _api.decidirCotizacion(id, aprobar, motivo));
  Future<String> urlFotoExterna(String id) => _api.urlFotoExterna(id);
}

/// El trabajo del mecánico externo de la sesión. Se vuelve a pedir al deslizar hacia abajo.
final miTrabajoExternoProvider = FutureProvider.autoDispose<TrabajoExterno>(
  (ref) => ref.watch(enLineaProvider).miTrabajoExterno(),
  retry: (_, _) => null,
);

/// Los trabajos externos de la empresa, para el jefe y el administrador.
final trabajosExternosProvider = FutureProvider.autoDispose<List<TrabajoExterno>>(
  (ref) => ref.watch(enLineaProvider).trabajosExternos(),
  retry: (_, _) => null,
);

final trabajoExternoProvider = FutureProvider.autoDispose.family<TrabajoExterno, String>(
  (ref, id) => ref.watch(enLineaProvider).trabajoExterno(id),
  retry: (_, _) => null,
);

/// El externo no tiene base en el celular: salir es cerrar la sesión y olvidarla.
Future<void> salirDelTrabajoExterno(WidgetRef ref) async {
  try {
    await ref.read(apiProvider).cerrarSesion().timeout(const Duration(seconds: 8));
  } on Exception {
    // Si el trabajo ya terminó, el servidor ya la cerró.
  }
  await ref.read(almacenSesionProvider).borrar();
}

final enLineaProvider = Provider<EnLinea>(
  (ref) => ref.watch(demoProvider)
      ? EnLineaDemo(
          () => ref.read(espacioProvider.future),
          haySenal: () => ref.read(senalDemoProvider),
          administra: ref.watch(sesionProvider.select((s) => s?.esAdministrador ?? false)),
        )
      : EnLinea(ref.watch(apiProvider)),
);

/// Se vuelve a preguntar después de cada sincronización: así el aviso se quita solo cuando se confirma el pago.
final cuentaProvider = FutureProvider<Cuenta?>((ref) async {
  if (ref.watch(sesionProvider.select((s) => s?.usuarioId)) == null) return null;
  ref.watch(ultimaSyncProvider.select((u) => u.value));
  return ref.watch(enLineaProvider).cuenta();
}, retry: (_, _) => null);

final loQueSeBorraProvider = FutureProvider.autoDispose<LoQueSeBorra>(
  (ref) => ref.watch(enLineaProvider).loQueSeBorra(),
  retry: (_, _) => null,
);

final ofreceProvider = FutureProvider.autoDispose<Ofrece>((ref) => ref.watch(enLineaProvider).ofrece(), retry: (_, _) => null);

/// Qué decirle a la persona cuando algo en línea falla. null si no falló.
Future<String?> intentar(Future<void> Function() accion) async {
  try {
    await accion();
    return null;
  } on SinConexion {
    return tr('Esto necesita señal. Lo que escribió sigue aquí.');
  } on SesionVencida {
    return tr('La sesión venció. Inicie sesión de nuevo desde su perfil.');
  } on ErrorApi catch (e) {
    return (e.detalle == null ? null : tr(e.detalle!)) ?? tr('El servidor no respondió bien. Intente en unos minutos.');
  }
}

/// Inactivo y sin correo ni teléfono solo queda quien borró su cuenta: no se muestra ni se edita.
final usuariosProvider = _consulta(
  (b) => b.todosLosUsuarios().watch().map(
    (l) => [
      for (final u in l)
        if (u.activo || u.correo != null || u.telefono != null) u,
    ],
  ),
);
final plantillasProvider = _consulta((b) => b.plantillas().watch());
final tiposPiezaProvider = _consulta((b) => b.todosLosTipos().watch());

final tecnicosProvider = _consulta((b) => b.tecnicos().watch());

final tiposParaProvider = StreamProvider.autoDispose.family<List<TiposPiezaData>, String>((ref, tipoPosicion) async* {
  yield* (await ref.watch(espacioProvider.future)).base.tiposPara(tipoPosicion).watch();
}, retry: (_, _) => null);

final piezasProvider = StreamProvider.autoDispose.family<List<BuscarPiezasResult>, (String, String, bool)>((ref, busca) async* {
  yield* (await ref.watch(espacioProvider.future)).base.buscarPiezas(busca.$1, busca.$2, busca.$3).watch();
}, retry: (_, _) => null);

final papelesProvider = _consulta((b) => b.papeles().watch());
final comprasProvider = _consulta((b) => b.compras().watch());
final gastosProvider = _consulta((b) => b.pagos().watch());
final repuestosPuestosProvider = _consulta((b) => b.repuestosPuestos().watch());
final inventarioProvider = _consulta((b) => b.inventario().watch());
final enBodegaProvider = _consulta((b) => b.enBodega().watch());
final inventariosProvider = _consulta((b) => b.losInventarios().watch());
final conteoProvider = _consulta((b) => b.select(b.conteo).watch());
final novedadesAbiertasProvider = _consulta((b) => b.novedadesAbiertas().watch());

/// Desde qué valor una compra necesita aprobación. null: todas.
final aprobarDesdeProvider = _consulta((b) => b.select(b.empresas).watch().map((l) => l.firstOrNull?.aprobarDesde));

/// Si el superusuario deja que los demás administradores agreguen vehículos (RF-64).
final adminAgregaVehiculosProvider = _consulta((b) => b.select(b.empresas).watch().map((l) => l.firstOrNull?.adminAgregaVehiculos ?? true));

final soySuperusuarioProvider = Provider<bool>((ref) {
  final yo = ref.watch(sesionProvider.select((s) => s?.usuarioId));
  return ref.watch(usuariosProvider).value?.any((u) => u.id == yo && u.superusuario) ?? false;
});

/// Registrar un vehículo o reactivar uno dado de baja. La base vuelve a comprobarlo (RN-25).
final agregaVehiculosProvider = Provider<bool>((ref) {
  final s = ref.watch(sesionProvider);
  if (s == null || !s.editaFlota) return false;
  return !s.esAdministrador || (ref.watch(adminAgregaVehiculosProvider).value ?? true) || ref.watch(soySuperusuarioProvider);
});

final resumenRepuestosProvider = _consulta((b) => b.resumenRepuestos().watch());
final duracionProvider = _consulta((b) => b.duracionPorMarca().watch());

final repuestosDeProvider = StreamProvider.autoDispose.family<List<RepuestosDeResult>, String>((ref, vehiculo) async* {
  yield* (await ref.watch(espacioProvider.future)).base.repuestosDe(vehiculo).watch();
}, retry: (_, _) => null);

/// Con load y no con loadString: ese guarda la lectura a medias, y en las pruebas la siguiente se queda esperándola.
Future<String> _texto(String archivo) async {
  final d = await rootBundle.load(archivo);
  return utf8.decode(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
}

/// Las listas que trae la app: modelos de vehículo y repuestos.
final modelosConocidosProvider = FutureProvider<List<ModeloConocido>>(
  (ref) async => ModeloConocido.deJson(await _texto('assets/catalogo/modelos.json')),
  retry: (_, _) => null,
);
final fichaTecnicaProvider = FutureProvider<FichaTecnica>(
  (ref) async => FichaTecnica.deJson(await _texto('assets/catalogo/ficha.json')),
  retry: (_, _) => null,
);
final tableroProvider = FutureProvider<Tablero>(
  (ref) async => Tablero.deJson(await _texto('assets/catalogo/tablero.json')),
  retry: (_, _) => null,
);
final repuestosConocidosProvider = FutureProvider<List<RepuestoConocido>>(
  (ref) async => RepuestoConocido.deJson(await _texto('assets/catalogo/repuestos.json')),
  retry: (_, _) => null,
);

final fichaPiezaProvider = StreamProvider.autoDispose.family<FichaDePiezaResult?, String>((ref, id) async* {
  yield* (await ref.watch(espacioProvider.future)).base.fichaDePieza(id).watchSingleOrNull();
}, retry: (_, _) => null);

final instalacionesProvider = StreamProvider.autoDispose.family<List<InstalacionesDeResult>, String>((ref, pieza) async* {
  yield* (await ref.watch(espacioProvider.future)).base.instalacionesDe(pieza).watch();
}, retry: (_, _) => null);

final preciosProvider = _consulta((b) => b.listaPrecios().watch());
final preciosPagadosProvider = _consulta((b) => b.comprasConPrecio().watch());

/// Desde qué momento, en UTC.
final costosProvider = StreamProvider.autoDispose.family<List<GastosDesdeResult>, String>((ref, desde) async* {
  yield* (await ref.watch(espacioProvider.future)).base.gastosDesde(desde).watch();
}, retry: (_, _) => null);

/// Las compras que van en la lista para el contador, desde un día (`AAAA-MM-DD`).
final comprasDesdeProvider = StreamProvider.autoDispose.family<List<CompraParaContador>, String>((ref, desde) async* {
  yield* (await ref.watch(espacioProvider.future)).base.comprasDesde(desde).watch();
}, retry: (_, _) => null);
final sinFechaDeCompraProvider = _consulta((b) => b.sinFechaDeCompra().watch().map((l) => l.firstOrNull ?? 0));
final recorridoProvider = StreamProvider.autoDispose.family<List<RecorridoDesdeResult>, String>((ref, desde) async* {
  yield* (await ref.watch(espacioProvider.future)).base.recorridoDesde(desde).watch();
}, retry: (_, _) => null);

final proveedoresPiezaProvider = _consulta((b) => b.todosLosProveedores().watch());

/// CAM-29: las facturas de compra, y lo que llegó en cada una.
final facturasProvider = _consulta((b) => b.lasFacturas().watch());
final loDeLaFacturaProvider = StreamProvider.autoDispose.family<List<LoDeLaFacturaResult>, String>((ref, id) async* {
  yield* (await ref.watch(espacioProvider.future)).base.loDeLaFactura(id).watch();
});

final novedadesProvider = StreamProvider.autoDispose.family<List<NovedadesDeResult>, String>((ref, vehiculo) async* {
  yield* (await ref.watch(espacioProvider.future)).base.novedadesDe(vehiculo).watch();
}, retry: (_, _) => null);

/// Lo último que se hizo en un vehículo, lo más nuevo primero, para avisarlo sobre el dibujo (CAM-31).
final cambiosProvider = StreamProvider.autoDispose.family<List<CambiosDeResult>, String>((ref, vehiculo) async* {
  yield* (await ref.watch(espacioProvider.future)).base.cambiosDe(vehiculo).watch();
}, retry: (_, _) => null);

final fotosProvider = StreamProvider.autoDispose.family<List<FotosDeResult>, String>((ref, registro) async* {
  yield* (await ref.watch(espacioProvider.future)).base.fotosDe(registro).watch();
}, retry: (_, _) => null);

/// Última sincronización completa, en hora local. null: todavía no termina la primera.
final ultimaSyncProvider = _consulta(
  (b) => b.leerEstado().watchSingleOrNull().map((e) => e?.ultima == null ? null : DateTime.parse(e!.ultima!).toLocal()),
);

final empresaProvider = _consulta((b) => b.select(b.empresas).watch().map((e) => e.isEmpty ? '' : e.first.nombre));

final comparteDesgasteProvider = _consulta((b) => b.select(b.empresas).watch().map((e) => e.isNotEmpty && e.first.comparteDesgaste));

final posicionesProvider = StreamProvider.family<List<Posicione>, String>((ref, vehiculo) async* {
  yield* (await ref.watch(espacioProvider.future)).base.posicionesDe(vehiculo).watch();
}, retry: (_, _) => null);

final piezaInstaladaProvider = StreamProvider.autoDispose.family<PiezaInstaladaResult?, String>((ref, posicion) async* {
  yield* (await ref.watch(espacioProvider.future)).base.piezaInstalada(posicion).watchSingleOrNull();
}, retry: (_, _) => null);

final trabajosProvider = StreamProvider.autoDispose.family<List<TrabajosDeResult>, String>((ref, posicion) async* {
  yield* (await ref.watch(espacioProvider.future)).base.trabajosDe(posicion).watch();
}, retry: (_, _) => null);

/// El dibujo de una configuración, o null si la app no lo trae.
final plantillaProvider = FutureProvider.family<Plantilla?, String?>((ref, configuracion) async {
  if (!configuraciones.containsKey(configuracion)) return null;
  return Plantilla.deJson(await _texto('assets/plantillas/${configuracion!.toLowerCase()}.json'));
}, retry: (_, _) => null);

/// La flota con su estado, lo más urgente primero.
final flotaProvider = Provider<AsyncValue<List<VehiculoConEstado>>>((ref) {
  ref.watch(idiomaProvider);
  ref.watch(ajustesProvider);
  final v = ref.watch(_vehiculosProvider);
  final t = ref.watch(_tareasProvider);
  final i = ref.watch(_inspeccionesProvider);
  for (final x in [v, t, i]) {
    if (x.hasError) return AsyncError(x.error!, x.stackTrace!);
  }
  if (!v.hasValue || !t.hasValue || !i.hasValue) return const AsyncLoading();
  var vehiculos = v.requireValue;
  // Los dibujos se cargan de una vez, para que el vehículo abra con el suyo (RNF-06).
  for (final c in {for (final x in vehiculos) x.configuracion}) {
    ref.listen(plantillaProvider(c), (_, _) {});
  }
  // El servidor le manda al conductor solo lo suyo. En la demostración la base es de todos y se separa aquí.
  if (ref.watch(demoProvider) && (ref.watch(sesionProvider)?.esConductor ?? false)) {
    final yo = ref.watch(sesionProvider)!.usuarioId;
    final mios = {
      for (final x in vehiculos)
        if (x.conductorId == yo) ...[x.placa, ?x.remolque],
    };
    vehiculos = [
      for (final x in vehiculos)
        if (mios.contains(x.placa)) x,
    ];
  }
  return AsyncData(resumirFlota(vehiculos, t.requireValue, i.requireValue, DateTime.now()));
});

/// Vuelve a la pantalla de elegir persona. Con [reiniciar], además borra lo registrado y la flota empieza de nuevo.
Future<void> salirDeDemo(WidgetRef ref, {bool reiniciar = false}) async {
  final almacen = ref.read(almacenSesionProvider);
  final espacio = await ref.read(espacioProvider.future);
  // Lo que quedó por enviar llega antes de cambiar de persona.
  await ref.read(senalDemoProvider.notifier).cambiar(true);
  await almacen.borrar();
  await espacio.cerrar();
  if (reiniciar) await _borrarBase('demo');
}

Future<void> _borrarBase(String dueno) async {
  final archivo = await archivoDeBase(dueno);
  for (final sufijo in ['', '-wal', '-shm']) {
    final f = File('${archivo.path}$sufijo');
    if (f.existsSync()) await f.delete();
  }
}

/// Cierra la sesión y borra de este celular la base del usuario y su llave. Si la cuenta ya se borró, no hay a quién avisarle.
Future<void> cerrarSesion(WidgetRef ref, {bool avisar = true}) async {
  final almacen = ref.read(almacenSesionProvider);
  final boveda = ref.read(bovedaProvider);
  final usuarioId = almacen.actual!.usuarioId;
  final espacio = await ref.read(espacioProvider.future);
  try {
    if (avisar) await ref.read(apiProvider).cerrarSesion().timeout(const Duration(seconds: 8));
  } on Exception {
    // Sin señal también se puede salir: aquí se borra todo y el token del servidor vence solo.
  }
  await almacen.borrar();
  await espacio.cerrar();
  await _borrarBase(usuarioId);
  await boveda.borrar('llave_$usuarioId');
}
