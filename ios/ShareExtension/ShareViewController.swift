import ImageIO
import UIKit
import UniformTypeIdentifiers

/// "Qirsh" in the share sheet: hands shared text over as a `qirsh://import`
/// link, and a photo of a receipt as a `qirsh://receipt` one, both as untrusted
/// as any other (ADR 0022, 0068). It shows nothing of its own, and
/// needs no App Group, which not every Apple ID can sign.
class ShareViewController: UIViewController {
  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    Task { @MainActor in
      if let link = await link(), await handOver(link) {
        await extensionContext?.completeRequest(returningItems: nil)
      } else {
        extensionContext?.cancelRequest(withError: CocoaError(.featureUnsupported))
      }
    }
  }

  private var items: [NSExtensionItem] {
    (extensionContext?.inputItems ?? []).compactMap { $0 as? NSExtensionItem }
  }

  private func link() async -> URL? {
    let image = UTType.image.identifier
    let providers = items.flatMap { $0.attachments ?? [] }
    if let photo = providers.first(where: { $0.hasItemConformingToTypeIdentifier(image) }) {
      // Without the photo the link still opens Qirsh, which says so.
      guard let small = await smaller(photo) else {
        return URL(string: "qirsh://receipt")
      }
      let text = small.base64EncodedString()
        .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: "=", with: "")
      return URL(string: "qirsh://receipt?photo=" + text)
    }
    // Everything but letters and digits is escaped: a plus would arrive as a space.
    guard let text = await sharedText()?.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
    else { return nil }
    return URL(string: "qirsh://import?text=" + text)
  }

  private func smaller(_ photo: NSItemProvider) async -> Data? {
    let data: Data? = await withCheckedContinuation { done in
      _ = photo.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, _ in
        done.resume(returning: data)
      }
    }
    NSLog("QSHARE types %@ bytes %d start %@", photo.registeredTypeIdentifiers.joined(separator: ","), data?.count ?? -1, (data ?? Data()).prefix(12).map { String(format: "%02x", $0) }.joined())
    if let data, let small = Self.smaller(data) { return small }
    // A picture that was never a file, such as a screenshot just taken: its
    // data is iOS's own, not an image file's.
    let picture: UIImage? = await withCheckedContinuation { done in
      _ = photo.loadObject(ofClass: UIImage.self) { picture, error in
        NSLog("QSHARE object %@ %@", String(describing: picture), String(describing: error))
        done.resume(returning: picture as? UIImage)
      }
    }
    let item = try? await photo.loadItem(forTypeIdentifier: UTType.image.identifier)
    NSLog("QSHARE item %@", String(describing: item).prefix(200).description)
    return picture?.jpegData(compressionQuality: 1).flatMap(Self.smaller)
  }

  /// The size a receipt is read at (`PaddleOcr`), so nothing is lost by it, and
  /// small enough for a link. Without its metadata, such as the place.
  private static func smaller(_ photo: Data) -> Data? {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: 1600,
    ]
    guard let source = CGImageSourceCreateWithData(photo as CFData, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else { return nil }
    return UIImage(cgImage: image).jpegData(compressionQuality: 0.8)
  }

  private func sharedText() async -> String? {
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
  private func handOver(_ link: URL) async -> Bool {
    var responder: UIResponder? = self
    while let current = responder {
      if let app = current as? UIApplication { return await app.open(link) }
      responder = current.next
    }
    return false
  }
}
