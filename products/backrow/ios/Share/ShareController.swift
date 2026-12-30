import SwiftUI
import UniformTypeIdentifiers

/// What the system opens when something is shared to Backrow.
final class ShareController: UIViewController {
  override func viewDidLoad() {
    super.viewDidLoad()
    let items = (extensionContext?.inputItems ?? []).compactMap { $0 as? NSExtensionItem }
    let page = UIHostingController(
      rootView: SharePage {
        await Self.read(items)
      } close: { [weak self] in
        self?.extensionContext?.completeRequest(returningItems: nil)
      })
    addChild(page)
    page.view.frame = view.bounds
    page.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(page.view)
    page.didMove(toParent: self)
  }

  /// An address first, then text, and a picture last. An app can send all three about the same title.
  private static func read(_ items: [NSExtensionItem]) async -> Given {
    let providers = items.flatMap { $0.attachments ?? [] }
    var texts: [String] = []
    for provider in providers where provider.canLoadObject(ofClass: URL.self) {
      let address = await withCheckedContinuation { done in
        _ = provider.loadObject(ofClass: URL.self) { @Sendable address, _ in
          done.resume(returning: address)
        }
      }
      if let address, !address.isFileURL { texts.append(address.absoluteString) }
    }
    // With an address it is the title of the page, which can be private and which nobody chose to share.
    if texts.isEmpty { texts = items.compactMap { $0.attributedContentText?.string } }
    for provider in providers where provider.canLoadObject(ofClass: String.self) {
      let text = await withCheckedContinuation { done in
        _ = provider.loadObject(ofClass: String.self) { @Sendable text, _ in
          done.resume(returning: text)
        }
      }
      if let text, !texts.contains(text) { texts.append(text) }
    }
    var picture: Data?
    if let provider = providers.first(where: {
      $0.hasItemConformingToTypeIdentifier(UTType.image.identifier)
    }) {
      picture = await withCheckedContinuation { done in
        _ = provider.loadDataRepresentation(for: .image) { @Sendable data, _ in
          done.resume(returning: data)
        }
      }
    }
    return Given(texts: texts, picture: picture)
  }
}
