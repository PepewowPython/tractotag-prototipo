import Flutter
import UIKit
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    dejarFueraDeCopias()

    // El trabajo en segundo plano corre en otro motor de Flutter, que también necesita los complementos.
    WorkmanagerPlugin.setPluginRegistrantCallback { registro in
      GeneratedPluginRegistrant.register(with: registro)
    }
    // Los mismos nombres de segundo_plano.dart y de BGTaskSchedulerPermittedIdentifiers en Info.plist.
    // iOS exige registrarlos antes de que termine este método.
    WorkmanagerPlugin.registerPeriodicTask(withIdentifier: "revisar", earliestBeginInSeconds: 3600)
    WorkmanagerPlugin.registerBGProcessingTask(withIdentifier: "enviar")

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  /// La base no va a iCloud, igual que en Android. Su llave no sale del celular: restaurada en otro no se podría abrir.
  private func dejarFueraDeCopias() {
    let archivos = FileManager.default
    guard var carpeta = archivos.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return }
    try? archivos.createDirectory(at: carpeta, withIntermediateDirectories: true)
    var valores = URLResourceValues()
    valores.isExcludedFromBackup = true
    try? carpeta.setResourceValues(valores)
  }
}
