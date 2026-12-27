import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "FieldnoteStorage") else { return }
    let channel = FlutterMethodChannel(name: "dev.fieldnote.demo/storage", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard let args = call.arguments as? [String: Any],
            let key = args["key"] as? String,
            ["client-v1", "server-v1"].contains(key) else {
        result(FlutterError(code: "INVALID_KEY", message: "Unknown demo storage key", details: nil))
        return
      }
      do {
        let dir = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
          .appendingPathComponent("FieldnoteDemo", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appendingPathComponent(key + ".json")
        switch call.method {
        case "read":
          result(FileManager.default.fileExists(atPath: file.path) ? try String(contentsOf: file, encoding: .utf8) : nil)
        case "write":
          guard let value = args["value"] as? String else {
            result(FlutterError(code: "INVALID_VALUE", message: "Expected JSON string", details: nil)); return
          }
          try Data(value.utf8).write(to: file, options: .atomic)
          result(nil)
        default: result(FlutterMethodNotImplemented)
        }
      } catch {
        result(FlutterError(code: "STORAGE_ERROR", message: "Demo local storage could not be accessed", details: nil))
      }
    }
  }
}
