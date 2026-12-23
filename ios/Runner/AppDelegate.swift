import AppIntents
import ContactsUI
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let contactPicker = ContactPicker()
  private var reading = UIBackgroundTaskIdentifier.invalid

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Reminders show while Qirsh is open, and a tap on one reaches it.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    keepOutOfICloud()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// The database and the model stay off iCloud, as on
  /// Android (ADR 0008): a restored database couldn't be opened without its key.
  private func keepOutOfICloud() {
    guard
      var folder = try? FileManager.default.url(
        for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
    else { return }
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try? folder.setResourceValues(values)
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
      if call.method == "openShortcuts" {
        UIApplication.shared.open(URL(string: "shortcuts://")!) { result($0) }
        return
      }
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

/// "Import to Qirsh" in Shortcuts: hands a bank's message over as a
/// `qirsh://bank` link, so it is as untrusted as any other (ADR 0022, ADR 0033).
/// It opens Qirsh, because only the app can write its encrypted data.
/// Unverified: never built on a Mac.
struct ImportToQirsh: AppIntent {
  static let title: LocalizedStringResource = "Import to Qirsh"
  static let description = IntentDescription("Hands a bank's message to Qirsh, to check in the Inbox.")
  static let openAppWhenRun = true

  @Parameter(title: "Message")
  var text: String

  @MainActor
  func perform() async throws -> some IntentResult {
    // Everything but letters and digits is escaped: a plus would arrive as a space.
    guard let escaped = text.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
      let link = URL(string: "qirsh://bank?text=" + escaped),
      await UIApplication.shared.open(link)
    else { throw NotHandedOver() }
    return .result()
  }
}

/// Shortcuts says so: a message must not get lost without a word.
struct NotHandedOver: Error, CustomLocalizedStringResourceConvertible {
  var localizedStringResource: LocalizedStringResource { "Qirsh couldn't take the message." }
}
