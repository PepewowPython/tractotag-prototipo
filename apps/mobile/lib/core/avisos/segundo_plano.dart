import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import '../../features/auth/sesion.dart';
import '../db/base_local.dart';
import '../network/cliente_api.dart';
import '../platform/boveda.dart';
import '../sync/espacio.dart';
import '../sync/motor_sync.dart';
import 'avisos.dart';
import '../ajustes.dart';
import '../idioma.dart';

const _revisar = 'revisar';
const _enviar = 'enviar';

/// Con este nombre la app abierta atiende al trabajo en segundo plano. Así nunca sincronizan dos a la vez.
const _puerto = 'tractotag-abierta';

final _notificaciones = FlutterLocalNotificationsPlugin();

bool get _enIos => defaultTargetPlatform == TargetPlatform.iOS;

Future<void> _iniciarNotificaciones() => _notificaciones.initialize(
  settings: const InitializationSettings(
    android: AndroidInitializationSettings('ic_monocromo'),
    // El permiso se pide aparte, solo a quien recibe avisos.
    iOS: DarwinInitializationSettings(requestAlertPermission: false, requestSoundPermission: false, requestBadgePermission: false),
  ),
);

Future<void> _mostrar(List<Noticia> noticias) async {
  if (noticias.isEmpty) return;
  await _iniciarNotificaciones();
  // Un número distinto por aviso, para que uno nuevo no reemplace al anterior sin que se haya visto.
  final base = DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000000 * 10;
  for (final (i, n) in agrupar(noticias).indexed) {
    await _notificaciones.show(
      id: base + i,
      title: n.titulo,
      body: n.texto,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'taller',
          tr('Tareas y novedades'),
          channelDescription: tr('Tareas asignadas, próximas o vencidas, y novedades de los conductores'),
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(n.texto),
        ),
        iOS: const DarwinNotificationDetails(threadIdentifier: 'taller'),
      ),
    );
  }
}

/// Para mostrar en la demostración cómo llega un aviso. Espera unos segundos, para alcanzar a salir de la app.
Future<void> mostrarEjemplo(Noticia noticia) async {
  try {
    await _iniciarNotificaciones();
    await _notificaciones.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    await Future<void>.delayed(const Duration(seconds: 5));
    await _mostrar([noticia]);
  } on Exception catch (e) {
    debugPrint('Aviso de ejemplo: $e');
  }
}

/// Se llama al abrir la app. Android repite la revisión cada hora, más o menos, aunque la app esté cerrada.
/// iOS decide cuándo, según el uso, y no lo hace si la persona cerró la app desde el selector.
/// Los nombres de los trabajos están repetidos en Info.plist y AppDelegate.swift.
Future<void> prepararSegundoPlano() async {
  try {
    await Workmanager().initialize(segundoPlano);
    await Workmanager().registerPeriodicTask(
      _revisar,
      _revisar,
      frequency: const Duration(hours: 1),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } on Exception catch (e) {
    // Sin esto la app funciona igual mientras esté abierta.
    debugPrint('Segundo plano: $e');
  }
}

@pragma('vm:entry-point')
void segundoPlano() => Workmanager().executeTask((_, _) async {
  try {
    DartPluginRegistrant.ensureInitialized();
    if (!await _pedirALaAbierta()) await _hacerlo();
  } on Object catch (e) {
    debugPrint('Segundo plano: $e');
  }
  return true; // si algo falló, la siguiente revisión lo vuelve a intentar
});

/// Si la app está viva, que lo haga ella. false si no hay quien conteste.
Future<bool> _pedirALaAbierta() async {
  final app = IsolateNameServer.lookupPortByName(_puerto);
  if (app == null) return false;
  final respuestas = ReceivePort();
  final eventos = StreamIterator(respuestas);
  try {
    app.send(respuestas.sendPort);
    if (!await eventos.moveNext().timeout(const Duration(seconds: 5))) return false;
    await eventos.moveNext().timeout(const Duration(minutes: 3));
    return true;
  } on TimeoutException {
    // La pantalla se cerró, pero el proceso sigue: el nombre quedó sin dueño.
    if (eventos.current == null) IsolateNameServer.removePortNameMapping(_puerto);
    return eventos.current != null;
  } finally {
    respuestas.close();
  }
}

Future<void> _hacerlo() async {
  final boveda = BovedaSegura();
  await cargarIdioma(boveda);
  ajustes = await Ajustes.leer(boveda);
  final almacen = await AlmacenSesion.abrir(boveda);
  final s = almacen.actual;
  if (s == null) return;
  final base = BaseLocal.cifrada(await archivoDeBase(s.usuarioId), await boveda.llaveDeBase(s.usuarioId));
  final espacio = Espacio(base, MotorSync(base, ClienteApi(urlApi, almacen), dispositivoId: s.dispositivoId));
  try {
    // Sin señal también sirve revisar: una tarea puede vencer por fecha.
    await espacio.motor.sincronizar();
    await _mostrar(await revisarNoticias(base, usuarioId: s.usuarioId, rol: s.rol));
  } finally {
    await espacio.cerrar();
  }
}

/// La parte de la app abierta: atiende al trabajo en segundo plano, revisa los avisos después de cada sincronización y, si
/// quedó algo sin enviar por falta de señal, le pide al celular que la despierte cuando vuelva.
class AtenderSegundoPlano {
  AtenderSegundoPlano(this._espacio, this._sesion) {
    IsolateNameServer.removePortNameMapping(_puerto);
    IsolateNameServer.registerPortWithName(_recibe.sendPort, _puerto);
    _recibe.listen((m) async {
      final responder = m as SendPort..send('voy');
      await _espacio.motor.sincronizar();
      await _revisarAhora();
      responder.send('listo');
    });
    _espacio.motor.avance.addListener(_alAvanzar);
    unawaited(_pedirPermiso());
  }

  final Espacio _espacio;
  final Sesion _sesion;
  final _recibe = ReceivePort();
  Future<void> _revision = Future.value();
  bool _cerrado = false;

  Future<void> _pedirPermiso() async {
    if (_sesion.rol != 'tecnico' && _sesion.rol != 'jefe_taller') return;
    try {
      await _iniciarNotificaciones();
      await _notificaciones
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _notificaciones.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(
        alert: true,
        sound: true,
      );
    } on Exception catch (e) {
      debugPrint('Permiso de avisos: $e');
    }
  }

  void _alAvanzar() {
    final a = _espacio.motor.avance.value;
    if (a.enCurso) return;
    unawaited(_revisarAhora());
    if (a.problema == Problema.sinConexion) unawaited(_despertarConSenal());
  }

  /// Una tras otra: dos revisiones a la vez avisarían dos veces.
  Future<void> _revisarAhora() => _revision = _revision.then((_) async {
    if (_cerrado) return;
    try {
      final noticias = await revisarNoticias(_espacio.base, usuarioId: _sesion.usuarioId, rol: _sesion.rol);
      // Con la app a la vista no hace falta: ya lo está viendo.
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) await _mostrar(noticias);
    } on Object catch (e) {
      debugPrint('Avisos: $e');
    }
  });

  Future<void> _despertarConSenal() async {
    if (_cerrado) return;
    try {
      if ((await _espacio.base.porEnviar().get()).isEmpty && await _espacio.base.siguienteFoto().getSingleOrNull() == null) return;
      final conRed = Constraints(networkType: NetworkType.connected);
      // En iOS un trabajo de una sola vez corre ya mismo; el que sabe esperar la señal es el de procesamiento.
      if (_enIos) return await Workmanager().registerProcessingTask(_enviar, _enviar, constraints: conRed);
      await Workmanager().registerOneOffTask(_enviar, _enviar, constraints: conRed, existingWorkPolicy: ExistingWorkPolicy.keep);
    } on Object catch (e) {
      debugPrint('Despertar con señal: $e');
    }
  }

  /// Espera la revisión en curso, porque después se cierra la base.
  Future<void> cerrar() async {
    _cerrado = true;
    _espacio.motor.avance.removeListener(_alAvanzar);
    IsolateNameServer.removePortNameMapping(_puerto);
    _recibe.close();
    await _revision;
  }
}
