import Flutter
import PhotosUI
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, PHPickerViewControllerDelegate {
  private var photoResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WasteWhistleReportPhoto") else { return }
    let channel = FlutterMethodChannel(name: "wastewhistle/reporting/photo", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "pick" else { result(FlutterMethodNotImplemented); return }
      guard let self = self, self.photoResult == nil,
            let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
              .first(where: { $0.activationState == .foregroundActive }),
            var host = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
      else { result(FlutterError(code: "busy", message: "Galeri belum tersedia.", details: nil)); return }
      while let next = host.presentedViewController { host = next }
      var config = PHPickerConfiguration()
      config.selectionLimit = 1
      config.filter = .images
      let picker = PHPickerViewController(configuration: config)
      self.photoResult = result
      picker.delegate = self
      host.present(picker, animated: true)
    }
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let callback = photoResult else { return }
    photoResult = nil
    guard let provider = results.first?.itemProvider else { callback(nil); return }
    provider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _ in
      do {
        guard let url = url,
              let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              size <= 20 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
        let data = try Data(contentsOf: url)
        DispatchQueue.main.async { callback(FlutterStandardTypedData(bytes: data)) }
      } catch {
        DispatchQueue.main.async { callback(FlutterError(code: "photo", message: "Pilih gambar yang dapat dibaca, maksimal 20 MiB.", details: nil)) }
      }
    }
  }
}
