import Flutter
import UIKit

/// Holding Qirsh's icon offers "Add to Qirsh" (ADR 0067). iOS then always opens
/// Qirsh, so the box comes over it, also over App Lock: it only adds.
class SceneDelegate: FlutterSceneDelegate {
  /// Picked, but Qirsh isn't on the screen yet.
  private var isAsked = false

  override func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    if connectionOptions.shortcutItem != nil { isAsked = true }
  }

  override func windowScene(
    _ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem,
    completionHandler: @escaping (Bool) -> Void
  ) {
    isAsked = true
    if windowScene.activationState == .foregroundActive { showIfAsked() }
    completionHandler(true)
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    showIfAsked()
  }

  private func showIfAsked() {
    guard isAsked else { return }
    isAsked = false
    ask()
  }

  private func ask(_ typed: String = "", note: String? = nil) {
    guard var top = window?.rootViewController else { return }
    while let next = top.presentedViewController { top = next }
    // It is open already.
    if top is UIAlertController { return }
    let box = UIAlertController(
      title: String(localized: "What did you buy?"), message: note, preferredStyle: .alert)
    let done = UIAlertAction(title: String(localized: "Done"), style: .default) { [weak self, weak box] _ in
      self?.keep(box?.textFields?.first?.text ?? "")
    }
    done.isEnabled = !WaitingTexts.isBlank(typed)
    box.addTextField { field in
      field.text = typed
      field.placeholder = String(localized: "20 biscuits")
      field.addAction(
        UIAction { [weak field] _ in done.isEnabled = !WaitingTexts.isBlank(field?.text ?? "") },
        for: .editingChanged)
    }
    box.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel))
    box.addAction(done)
    box.preferredAction = done
    top.present(box, animated: true)
  }

  private func keep(_ line: String) {
    do {
      try WaitingTexts.quickLines.add(line)
    } catch {
      ask(line, note: String(localized: "Not saved. Try again."))
      return
    }
    // For when Qirsh is left locked, before it read the line.
    Task { await InboxReminder.remindIfNone() }
    (UIApplication.shared.delegate as? AppDelegate)?.lineTyped()
  }
}
