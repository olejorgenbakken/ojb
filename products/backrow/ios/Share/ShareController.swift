import Media
import SwiftUI
import UniformTypeIdentifiers
import Vision

/// What the system opens when something is shared to Backrow. It finds what to look for, puts it where the app can
/// take it, and opens the app. Nothing is sent from here.
final class ShareController: UIViewController {
  /// What somebody closed while it was read is not handed over.
  private var isClosed = false

  private var items: [NSExtensionItem] {
    (extensionContext?.inputItems ?? []).compactMap { $0 as? NSExtensionItem }
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    let page = UIHostingController(
      rootView: SharePage { [weak self] in
        try await self?.handOver()
      } openApp: { [weak self] in
        await self?.openApp() ?? false
      } close: { [weak self] in
        self?.isClosed = true
        self?.extensionContext?.completeRequest(returningItems: nil)
      })
    addChild(page)
    page.view.frame = view.bounds
    page.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(page.view)
    page.didMove(toParent: self)
  }

  private func handOver() async throws {
    guard let folder = Handover.folder else { throw CocoaError(.fileNoSuchFile) }
    let texts = await texts()
    var field = Shared.field(for: texts)
    if field == nil, let picture = await picture() { field = try? await Self.name(in: picture) }
    let hasText = texts.contains { $0.contains { !$0.isWhitespace } }
    let origin =
      Shared.site(in: texts).map { "the link from \($0)" } ?? (hasText ? "the text" : "the picture")
    guard !isClosed else { throw CancellationError() }
    try (field.map(Handover.field) ?? .noTitle(in: origin)).put(in: folder)
  }

  /// Apple has no supported way to open the app from here. This is public, and has worked for others on iOS 26 and 27.
  /// The address says nothing of what was shared, since another app can have the same one.
  private func openApp() async -> Bool {
    guard let address = URL(string: "backrow://search") else { return false }
    var responder: UIResponder? = self
    while let one = responder {
      if let app = one as? UIApplication { return await app.open(address) }
      responder = one.next
    }
    return false
  }

  /// Addresses first, then the title of the page, and then other texts.
  private func texts() async -> [String] {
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
    texts += items.compactMap { $0.attributedContentText?.string }
    for provider in providers where provider.canLoadObject(ofClass: String.self) {
      let text = await withCheckedContinuation { done in
        _ = provider.loadObject(ofClass: String.self) { @Sendable text, _ in
          done.resume(returning: text)
        }
      }
      if let text { texts.append(text) }
    }
    return texts
  }

  private func picture() async -> Data? {
    let provider = items.flatMap { $0.attachments ?? [] }.first {
      $0.hasItemConformingToTypeIdentifier(UTType.image.identifier)
    }
    guard let provider else { return nil }
    return await withCheckedContinuation { done in
      _ = provider.loadDataRepresentation(for: .image) { @Sendable data, _ in
        done.resume(returning: data)
      }
    }
  }

  /// The picture is read on the device, and never sent.
  @concurrent private static func name(in picture: Data) async throws -> String? {
    let lines = try await RecognizeTextRequest().perform(on: picture)
      .sorted { $0.boundingBox.origin.y > $1.boundingBox.origin.y }
      .compactMap { line in
        line.topCandidates(1).first.map {
          (text: $0.string, height: Double(line.boundingBox.height))
        }
      }
    return Shared.name(in: lines)
  }
}

/// Is gone at once when the app opens. When it does not, what was shared waits for it.
private struct SharePage: View {
  let handOver: () async throws -> Void
  let openApp: () async -> Bool
  let close: () -> Void
  @State private var line = "Reading"

  var body: some View {
    NavigationStack {
      Text(line)
        .multilineTextAlignment(.center)
        .padding()
        .navigationTitle("Backrow")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Close", systemImage: "xmark", action: close)
          }
        }
    }
    .tint(.primary)
    .task {
      do {
        try await handOver()
      } catch {
        line = "Not saved. \(error.localizedDescription)"
        return
      }
      // Before it is tried, since nobody promises that there is an answer.
      line = "Open Backrow to find the title."
      if await openApp() { close() }
    }
  }
}
