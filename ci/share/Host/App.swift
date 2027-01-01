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
    let what = ProcessInfo.processInfo.arguments
    func file(_ name: String) -> URL { Bundle.main.url(forResource: name, withExtension: "jpg")! }
    let item: Any =
      what.contains("text") ? "85 coffee" as Any
      : what.contains("big") ? file("big") as Any
      : what.contains("picture") ? UIImage(contentsOfFile: file("receipt").path)! as Any : file("receipt") as Any
    let sheet = UIActivityViewController(activityItems: [item], applicationActivities: nil)
    sheet.popoverPresentationController?.sourceView = view
    present(sheet, animated: true)
  }
}
