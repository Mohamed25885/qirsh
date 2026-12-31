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
  private var quickEntry: FlutterMethodChannel?

  /// A line was typed in the box over Qirsh, which is open to read it.
  func lineTyped() { quickEntry?.invokeMethod("typed", arguments: nil) }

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
      if call.method == "waitingMessages" { return result(WaitingTexts.bankMessages.all()) }
      if call.method == "removeMessage" {
        if let name = call.arguments as? String { WaitingTexts.bankMessages.remove(name) }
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
    // Lines typed without opening Qirsh (ADR 0067).
    let quickEntry = FlutterMethodChannel(
      name: "qirsh/quick_entry",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    self.quickEntry = quickEntry
    quickEntry.setMethodCallHandler { call, result in
      switch call.method {
      case "waiting":
        result(WaitingTexts.quickLines.all())
      case "remove":
        if let name = call.arguments as? String { WaitingTexts.quickLines.remove(name) }
        InboxReminder.handOver()
        result(nil)
      case "remindAt":
        InboxReminder.plan(call.arguments as? [String: Any] ?? [:])
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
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
    if WaitingTexts.isBlank(message) {
      message = try await $text.requestValue("What does your bank's message say?")
    }
    do { try WaitingTexts.bankMessages.add(message) } catch { throw NotHandedOver() }
    return .result()
  }
}

/// Shortcuts says so: a message must not get lost without a word.
struct NotHandedOver: Error, CustomLocalizedStringResourceConvertible {
  var localizedStringResource: LocalizedStringResource { "Qirsh couldn't take the message." }
}

/// "Add to Qirsh": iOS asks what the user bought, and the line waits until
/// Qirsh next opens (ADR 0067). It runs without opening Qirsh and asks for no
/// PIN, also on a locked phone where iOS allows it. Unverified on a phone.
struct AddToQirsh: AppIntent {
  static let title: LocalizedStringResource = "Add to Qirsh"
  static let description = IntentDescription("Keeps a line such as “20 biscuits” for your Inbox in Qirsh.")
  static let authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

  @Parameter(title: "What you bought", requestValueDialog: "What did you buy?")
  var text: String

  func perform() async throws -> some IntentResult {
    var line = text
    // As with "Import to Qirsh": it can come empty instead of being asked for.
    if WaitingTexts.isBlank(line) {
      line = try await $text.requestValue("What did you buy?")
    }
    do { try WaitingTexts.quickLines.add(line) } catch { throw LineNotKept() }
    await InboxReminder.remindIfNone()
    return .result()
  }
}

struct LineNotKept: Error, CustomLocalizedStringResourceConvertible {
  var localizedStringResource: LocalizedStringResource { "Not saved. Try again." }
}

/// Offers "Add to Qirsh" in search, Siri, Shortcuts and for the Action Button,
/// with nothing to set up. Siri's phrases are in AppShortcuts.strings.
struct QirshShortcuts: AppShortcutsProvider {
  @AppShortcutsBuilder static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: AddToQirsh(),
      phrases: ["Add to \(.applicationName)", "Add an expense to \(.applicationName)"],
      shortTitle: "Add to Qirsh",
      systemImageName: "square.and.pencil")
  }
}

/// The Inbox Reminders "Add to Qirsh" schedules itself (ADR 0067): Qirsh plans
/// them only while it runs, so a line would otherwise wait in silence.
enum InboxReminder {
  private static var kept: UserDefaults { .standard }
  /// Numbers, as the Reminders Qirsh plans have: its plugin reads them as such.
  private static let first = 1_364_349_000

  /// Those scheduled here go.
  private static func cancel() {
    let center = UNUserNotificationCenter.current()
    let ids = (0..<2).map { String(first + $0) }
    center.removePendingNotificationRequests(withIdentifiers: ids)
    center.removeDeliveredNotifications(withIdentifiers: ids)
    kept.removeObject(forKey: "inbox_reminder_own")
  }

  /// Qirsh has planned its own Reminders now. They don't know of a line it
  /// hasn't read yet.
  static func plan(_ told: [String: Any]) {
    if WaitingTexts.quickLines.isEmpty { cancel() }
    for key in ["times", "planned", "title", "body"] {
      kept.set(told[key], forKey: "inbox_reminder_\(key)")
    }
    // Qirsh replaced every waiting notification, so a line's are set again.
    if !WaitingTexts.quickLines.isEmpty { Task { await setAgain() } }
  }

  /// Those of "planned" or "own" still to come.
  private static func ahead(_ key: String) -> [Date] {
    let times = kept.array(forKey: "inbox_reminder_\(key)") as? [NSNumber] ?? []
    return times.map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }.filter { $0 > Date() }
  }

  /// The last line was read, and Qirsh's own plan already covers it: the same
  /// plan isn't sent again.
  static func handOver() {
    if WaitingTexts.quickLines.isEmpty && !ahead("planned").isEmpty { cancel() }
  }

  /// Schedules the next of each time of day, unless a Reminder is still to come.
  static func remindIfNone() async {
    if !ahead("planned").isEmpty || !ahead("own").isEmpty { return }
    let now = Date()
    let times = kept.stringArray(forKey: "inbox_reminder_times") ?? []
    let own = times.prefix(2).compactMap { time -> NSNumber? in
      let parts = time.split(separator: ":").compactMap { Int($0) }
      guard parts.count == 2,
        let next = Calendar.current.nextDate(
          after: now, matching: DateComponents(hour: parts[0], minute: parts[1]),
          matchingPolicy: .nextTime)
      else { return nil }
      return NSNumber(value: next.timeIntervalSince1970 * 1000)
    }
    kept.set(own, forKey: "inbox_reminder_own")
    await setAgain()
  }

  private static func setAgain() async {
    let content = UNMutableNotificationContent()
    content.title = kept.string(forKey: "inbox_reminder_title") ?? "Qirsh"
    content.body = kept.string(forKey: "inbox_reminder_body") ?? ""
    content.sound = .default
    for (slot, at) in ahead("own").prefix(2).enumerated() {
      let trigger = UNCalendarNotificationTrigger(
        dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: at),
        repeats: false)
      // Without a Reminder the line still waits for Qirsh to open.
      try? await UNUserNotificationCenter.current().add(
        UNNotificationRequest(identifier: String(first + slot), content: content, trigger: trigger))
    }
    // Qirsh read the last line meanwhile.
    handOver()
  }
}

/// Texts that wait for Qirsh to open, one file each, encrypted by iOS: one can
/// be added while the phone is locked, but only read once it is unlocked.
struct WaitingTexts {
  static let bankMessages = WaitingTexts(folder: "bank_messages")
  static let quickLines = WaitingTexts(folder: "quick_lines")

  let folder: String

  private func place() throws -> URL {
    var place = try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    ).appendingPathComponent(folder, isDirectory: true)
    try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try place.setResourceValues(values)
    return place
  }

  var isEmpty: Bool {
    guard let folder = try? place(),
      let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path)
    else { return true }
    return names.isEmpty
  }

  static func isBlank(_ text: String) -> Bool {
    text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  func add(_ text: String) throws {
    guard !Self.isBlank(text) else { throw CocoaError(.fileWriteUnknown) }
    let came = Int64(Date().timeIntervalSince1970 * 1000)
    try Data(text.utf8).write(
      to: place().appendingPathComponent("\(came)_\(UUID().uuidString)"),
      options: [.atomic, .completeFileProtectionUnlessOpen])
  }

  /// Name, text and when it came (milliseconds), oldest first.
  func all() -> [[Any]] {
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

  func remove(_ name: String) {
    guard let folder = try? place() else { return }
    try? FileManager.default.removeItem(
      at: folder.appendingPathComponent((name as NSString).lastPathComponent))
  }
}
