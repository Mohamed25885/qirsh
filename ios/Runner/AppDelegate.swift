import ContactsUI
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let contactPicker = ContactPicker()
  private var reading = UIBackgroundTaskIdentifier.invalid

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    FlutterMethodChannel(
      name: "qirsh/contacts",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { [contactPicker] call, result in
      if call.method == "pickName" {
        contactPicker.pick(result)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    // Whether the on-device model fits this phone (ADR 0063).
    // Unverified: never built on a Mac.
    FlutterMethodChannel(
      name: "qirsh/phone",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      if call.method == "longDownloads" { return result(true) }
      guard call.method == "room" else { return result(FlutterMethodNotImplemented) }
      let home = URL(fileURLWithPath: NSHomeDirectory())
      let free = try? home.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        .volumeAvailableCapacityForImportantUsage
      result([
        "runsModels": true,
        "memory": Int64(ProcessInfo.processInfo.physicalMemory),
        "freeSpace": free as Any? ?? NSNull(),
      ])
    }
    // Reading a receipt goes on for about 30 seconds after the user leaves (ADR 0061).
    // Unverified: never built on a Mac.
    FlutterMethodChannel(
      name: "qirsh/background",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "start":
        self?.endReading()
        self?.reading = UIApplication.shared.beginBackgroundTask { self?.endReading() }
        result(nil)
      case "stop":
        self?.endReading()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func endReading() {
    guard reading != .invalid else { return }
    UIApplication.shared.endBackgroundTask(reading)
    reading = .invalid
  }
}

/// The phone's own picker hands Qirsh the one contact the user picked, so it
/// needs no contacts permission (ADR 0034).
class ContactPicker: NSObject, CNContactPickerDelegate {
  private var result: FlutterResult?

  func pick(_ result: @escaping FlutterResult) {
    finish(nil)
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    guard var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
      result(nil)
      return
    }
    while let shown = top.presentedViewController { top = shown }
    self.result = result
    let picker = CNContactPickerViewController()
    picker.delegate = self
    top.present(picker, animated: true)
  }

  func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
    finish(CNContactFormatter.string(from: contact, style: .fullName))
  }

  func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
    finish(nil)
  }

  private func finish(_ name: String?) {
    result?(name)
    result = nil
  }
}
