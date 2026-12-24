import UIKit
import UniformTypeIdentifiers

/// "Qirsh" in the share sheet: hands shared text over as a `qirsh://import`
/// link, as untrusted as any other (ADR 0022). It shows nothing of its own, and
/// needs no App Group, which not every Apple ID can sign.
class ShareViewController: UIViewController {
  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    Task { @MainActor in
      if let text = await sharedText(), await handOver(text) {
        await extensionContext?.completeRequest(returningItems: nil)
      } else {
        extensionContext?.cancelRequest(withError: CocoaError(.featureUnsupported))
      }
    }
  }

  private func sharedText() async -> String? {
    let items = (extensionContext?.inputItems ?? []).compactMap { $0 as? NSExtensionItem }
    let type = UTType.plainText.identifier
    for provider in items.flatMap({ $0.attachments ?? [] })
    where provider.hasItemConformingToTypeIdentifier(type) {
      let item = try? await provider.loadItem(forTypeIdentifier: type)
      if let text = item as? String { return text }
      if let data = item as? Data { return String(data: data, encoding: .utf8) }
    }
    return items.first?.attributedContentText?.string
  }

  /// An extension reaches the app that shows it through the responder chain.
  private func handOver(_ text: String) async -> Bool {
    // Everything but letters and digits is escaped: a plus would arrive as a space.
    guard let escaped = text.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
      let link = URL(string: "qirsh://import?text=" + escaped)
    else { return false }
    var responder: UIResponder? = self
    while let current = responder {
      if let app = current as? UIApplication { return await app.open(link) }
      responder = current.next
    }
    return false
  }
}
