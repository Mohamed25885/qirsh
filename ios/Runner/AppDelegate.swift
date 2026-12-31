import AppIntents
import ContactsUI
import Flutter
import LocalAuthentication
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
    // Unverified on a phone.
    FlutterMethodChannel(
      name: "qirsh/phone",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      if call.method == "longDownloads" { return result(true) }
      if call.method == "openShortcuts" {
        UIApplication.shared.open(URL(string: "shortcuts://")!) { result($0) }
        return
      }
      // A Sync (ADR 0064).
      if call.method == "keepScreenOn" {
        UIApplication.shared.isIdleTimerDisabled = call.arguments as? Bool ?? false
        return result(nil)
      }
      if call.method == "openAppSettings" {
        UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
        return result(nil)
      }
      if call.method == "faceId" {
        // The type is only known after asking, whatever the answer is.
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        return result(context.biometryType == .faceID)
      }
      if call.method == "waitingMessages" { return result(WaitingMessages.all()) }
      if call.method == "removeMessage" {
        if let name = call.arguments as? String { WaitingMessages.remove(name) }
        return result(nil)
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
    // Unverified on a phone.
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

/// "Import to Qirsh" in Shortcuts: keeps a bank's message until Qirsh next
/// opens and reads it (ADR 0033). It runs without opening Qirsh, also on a
/// locked phone. Unverified on a phone.
struct ImportToQirsh: AppIntent {
  static let title: LocalizedStringResource = "Import to Qirsh"
  static let description = IntentDescription("Keeps a bank's message for your Inbox in Qirsh.")
  static let authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

  @Parameter(title: "Message")
  var text: String

  func perform() async throws -> some IntentResult {
    var message = text
    // Run from search, iOS hands over an empty text instead of asking for it.
    if WaitingMessages.isBlank(message) {
      message = try await $text.requestValue("What does your bank's message say?")
    }
    do { try WaitingMessages.add(message) } catch { throw NotHandedOver() }
    return .result()
  }
}

/// Shortcuts says so: a message must not get lost without a word.
struct NotHandedOver: Error, CustomLocalizedStringResourceConvertible {
  var localizedStringResource: LocalizedStringResource { "Qirsh couldn't take the message." }
}

/// The messages that wait, one file each, encrypted by iOS: one can be added
/// while the phone is locked, but only read once it is unlocked.
enum WaitingMessages {
  private static func place() throws -> URL {
    var folder = try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    ).appendingPathComponent("bank_messages", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try folder.setResourceValues(values)
    return folder
  }

  static func isBlank(_ text: String) -> Bool {
    text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  static func add(_ text: String) throws {
    guard !isBlank(text) else { throw CocoaError(.fileWriteUnknown) }
    let came = Int64(Date().timeIntervalSince1970 * 1000)
    try Data(text.utf8).write(
      to: place().appendingPathComponent("\(came)_\(UUID().uuidString)"),
      options: [.atomic, .completeFileProtectionUnlessOpen])
  }

  /// Name, text and when it came (milliseconds), oldest first.
  static func all() -> [[Any]] {
    guard let folder = try? place(),
      let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path)
    else { return [] }
    return names.sorted().compactMap { name in
      guard let came = Int64(name.prefix(while: { $0 != "_" })),
        let text = try? String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
      else { return nil }
      return [name, text, came]
    }
  }

  static func remove(_ name: String) {
    guard let folder = try? place() else { return }
    try? FileManager.default.removeItem(
      at: folder.appendingPathComponent((name as NSString).lastPathComponent))
  }
}
