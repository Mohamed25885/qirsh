import SwiftUI
import UIKit

@main struct HostApp: App {
  var body: some Scene { WindowGroup { Share().ignoresSafeArea() } }
}

/// Shares an invented receipt as Photos does: an image file.
struct Share: UIViewControllerRepresentable {
  func makeUIViewController(context: Context) -> UIViewController { Sharer() }
  func updateUIViewController(_ c: UIViewController, context: Context) {}
}

final class Sharer: UIViewController {
  private var shown = false
  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    guard !shown else { return }
    shown = true
    let text = ProcessInfo.processInfo.arguments.contains("text")
    let item: Any = text ? "85 coffee" : Bundle.main.url(forResource: "receipt", withExtension: "jpg")!
    let sheet = UIActivityViewController(activityItems: [item], applicationActivities: nil)
    sheet.popoverPresentationController?.sourceView = view
    present(sheet, animated: true)
  }
}
