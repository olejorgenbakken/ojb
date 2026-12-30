import AVFoundation
import SwiftUI
import Vision
import VisionKit

/// The one camera page for food. It looks for all it can read at the same time, says what that is, and
/// closes by itself with the first it is sure of. Nothing is chosen by hand.
struct Scanner: View {
  enum Found {
    case code(String)
    /// `title` is the largest text on the package.
    case package(Package.Match, title: String)
    case label(FoodLabel)
    /// No food has this name.
    case name(String)
  }
  private enum Kind: CaseIterable {
    case barcode, front, label
    var name: String {
      switch self {
      case .barcode: "Barcode"
      case .front: "Front of package"
      case .label: "Nutrition label"
      }
    }
    var symbol: String {
      switch self {
      case .barcode: "barcode"
      case .front: "shippingbox"
      case .label: "tablecells"
      }
    }
  }
  private enum Phase {
    case searching, known, front, nothing, label, unread
    var kind: Kind? {
      switch self {
      case .searching: nil
      case .known: .barcode
      case .front, .nothing: .front
      case .label, .unread: .label
      }
    }
    var line: String {
      switch self {
      case .searching: "Point the camera at one of these."
      case .known: "Barcode read already. Try the label."
      case .front: "Reading the front."
      case .nothing: "No food found. Try another side."
      case .label: "Reading the label. Keep all of it in view."
      case .unread: "Not readable. Move closer."
      }
    }
  }
  /// A build that does not say why it needs the camera may not open it.
  static let isSupported = UserDefaults.standard.string(forKey: "mode") != nil ||
    DataScannerViewController.isSupported
    && Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") != nil
  /// The same wherever the camera is opened, since it reads the same everywhere.
  static let symbol = "camera.viewfinder"

  /// Whether it fills in a food that is being made, and does not look for one to log.
  var isFilling = false
  /// The food has a name, which is all that a front could give it.
  var isNamed = false
  /// Barcodes that have been looked up already.
  var known: Set<String> = []
  var found: (Found) -> Void
  var type: () -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var sight = Sight()
  @State private var phase = Phase.searching
  @State private var access = CameraAccess.checking
  /// The largest text on a package that no food was found for. It stays when the camera is lowered.
  @State private var title = ""
  /// The page is closing, so what is found now is too late.
  @State private var isDone = false
  @State private var failure: String?
  private let kitchen = Kitchen.shared
  init(
    isFilling: Bool = false, isNamed: Bool = false, known: Set<String> = [],
    found: @escaping (Found) -> Void,
    type: @escaping () -> Void
  ) {
    (self.isFilling, self.isNamed, self.known) = (isFilling, isNamed, known)
    (self.found, self.type) = (found, type)
  }
  private var instead: String { isFilling ? "Enter the values" : "Search by typing" }
  var body: some View {
    NavigationStack {
      Group {
        if access == .available {
          Camera(sight: sight) { failure = $0 }
            .accessibilityHidden(true)
            .ignoresSafeArea()
            .safeAreaInset(edge: .bottom) { bar }
        } else {
          NoCamera(access: access, instead: instead, close: leave)
        }
      }
      .navigationTitle("Scan").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(role: .close) {
            isDone = true
            dismiss()
          }
        }
        if access == .available {
          ToolbarItem(placement: .primaryAction) {
            Button(instead, systemImage: "keyboard", action: leave).tint(.primary)
          }
        }
      }
      .alert(
        "Could not scan",
        isPresented: Binding(
          get: { failure != nil }, set: { if !$0 { failure = nil } }
        )
      ) {
        Button("OK") { failure = nil }
      } message: {
        Text(failure ?? "")
      }
    }
    .onChange(of: phase.line) { _, line in AccessibilityNotification.Announcement(line).post() }
    .task { access = await .asked() }
    .task(id: access) { if access == .available { await look() } }
  }
  /// What it looks for, with what it sees now marked, and what it does about it.
  private var bar: some View {
    VStack(spacing: 14) {
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 20) { kinds }
        HStack(alignment: .top, spacing: 16) { kinds }.labelStyle(Under())
        // The camera is what is needed most, so large text leaves only the icons.
        HStack(spacing: 28) { kinds }.labelStyle(.iconOnly)
      }
      HStack(spacing: 10) {
        ProgressView().accessibilityHidden(true)
        Text(phase.line).fixedSize(horizontal: false, vertical: true)
      }
      if !title.isEmpty {
        Button(isFilling ? "Use the name" : "New food") { finish(.name(title)) }
          .buttonStyle(.bordered).tint(.primary)
      }
    }.padding().frame(maxWidth: .infinity).background(Color(.systemBackground))
  }
  private var kinds: some View {
    ForEach(Kind.allCases.filter { !isNamed || $0 != .front }, id: \.self) { kind in
      let isSeen = phase.kind == kind
      Label(kind.name, systemImage: kind.symbol)
        .font(.sans(15, .subheadline, bold: isSeen))
        .foregroundStyle(isSeen ? .primary : .secondary)
        .accessibilityAddTraits(isSeen ? .isSelected : [])
    }
  }
  private func finish(_ one: Found) {
    guard !isDone else { return }
    isDone = true
    found(one)
  }
  private func leave() {
    isDone = true
    type()
  }

  private func look() async {
    let foods = kitchen.foods
    // Too slow for the page, which shows the camera and reads barcodes meanwhile.
    let making = Task { [sight] in
      sight.package = await Task.detached { Package(foods) }.value
    }
    defer { making.cancel() }
    // Rounds of a quarter of a second: with a label, without one, with a front and without one.
    var (labelled, unlabelled, fronts, blank) = (0, 0, 0, 0)
    // How large the text was when the label could not be read.
    var (tries, size) = (0, 0.0)
    var next = ContinuousClock.now
    var (coming, rounds) = (Phase.searching, 0)
    while !Task.isCancelled, !isDone {
      let items = sight.items
      let codes = items.compactMap(\.code)
      if let code = codes.first(where: { !known.contains($0) }) { return finish(.code(code)) }
      let lines = items.compactMap(\.lines).sorted { $0.top < $1.top }.flatMap(\.lines)
      let isLabel = FoodLabel.isSeen(in: lines.map(\.text))
      let isFront = !isLabel && !isNamed && Package.hasText(lines)
      (labelled, unlabelled) = isLabel ? (labelled + 1, 0) : (0, unlabelled + 1)
      (fronts, blank) = isFront ? (fronts + 1, 0) : (fronts, blank + 1)
      // Another package, or the same one once more.
      if unlabelled == 4 { tries = 0 }
      if blank == 4 { fronts = 0 }
      if fronts == 1 { title = "" }
      let largest = lines.map(\.height).max() ?? 0
      if tries == 3, largest > size * 1.25 { tries = 0 }
      var now = Phase.searching
      if isLabel {
        now = tries < 3 ? .label : .unread
        // It has been still for a moment, so the picture is sharp.
        if labelled >= 3, tries < 3, next <= .now {
          (tries, size) = (tries + 1, largest)
          // Some of the figures are enough only when more could not be read.
          if let label = await sight.label(), label.isWhole || tries == 3 {
            guard !Task.isCancelled, !isDone else { return }
            Haptic.done.play()
            return finish(.label(label))
          }
          next = .now + .seconds(2)
        }
      } else if isFront {
        if let match = await match(lines) {
          guard !Task.isCancelled, !isDone else { return }
          Haptic.done.play()
          return finish(.package(match, title: Package.title(lines)))
        }
        now = fronts < 32 ? .front : .nothing
        if now == .nothing { title = Package.title(lines) }
      } else if !codes.isEmpty {
        now = .known
      }
      // What comes and goes is not said.
      (coming, rounds) = now == coming ? (coming, rounds + 1) : (now, 1)
      if rounds >= 3, phase != now { phase = now }
      try? await Task.sleep(for: .milliseconds(250))
    }
  }
  private func match(_ lines: [Package.Line]) async -> Package.Match? {
    guard let package = sight.package else { return nil }
    let (next, match) = await Task.detached {
      var package = package
      let match = package.read(lines)
      return (package, match)
    }.value
    sight.package = next
    return match
  }
}

private struct Under: LabelStyle {
  func makeBody(configuration: Configuration) -> some View {
    VStack(spacing: 4) {
      configuration.icon
      configuration.title
    }
  }
}

/// What the camera sees now. It is not state, since the page does not show it.
private final class Sight {
  var items: [RecognizedItem] = []
  var scanner: DataScannerViewController?
  var package: Package?

  /// The figures, when one table with a clear column is in the picture. The picture is not kept.
  func label() async -> FoodLabel? {
    guard let photo = try? await scanner?.capturePhoto(), let image = photo.cgImage,
      let seen = try? await RecognizeDocumentsRequest().perform(
        on: image, orientation: .init(photo.imageOrientation))
    else { return nil }
    let labels = seen.flatMap { observation in
      observation.document.tables.compactMap { table -> FoodLabel? in
        let rows = (0..<table.rows.count).map { row in
          (0..<table.columns.count).map { column in
            guard let cell = table.cell(row: row, col: column),
              cell.rowRange.count == 1, cell.columnRange.count == 1
            else { return "" }
            return cell.content.text.transcript
          }
        }
        let merged = table.rows.flatMap { row in
          row.filter { $0.rowRange.count > 1 || $0.columnRange.count > 1 }
            .map(\.content.text.transcript)
        }
        return FoodLabel.read(
          rows, merged: merged, around: [observation.document.text.transcript])
      }
    }
    guard labels.count == 1, let label = labels.first, !label.isEmpty else { return nil }
    return label
  }
}
extension CGImagePropertyOrientation {
  fileprivate init(_ orientation: UIImage.Orientation) {
    self =
      switch orientation {
      case .up: .up
      case .down: .down
      case .left: .left
      case .right: .right
      case .upMirrored: .upMirrored
      case .downMirrored: .downMirrored
      case .leftMirrored: .leftMirrored
      case .rightMirrored: .rightMirrored
      @unknown default: .up
      }
  }
}
extension RecognizedItem {
  fileprivate var code: String? {
    if case .barcode(let code) = self { code.payloadStringValue } else { nil }
  }
  /// A block of text can be several lines, which are taken as equally high.
  fileprivate var lines: (top: Double, lines: [Package.Line])? {
    guard case .text(let text) = self else { return nil }
    let all = text.transcript.split(whereSeparator: \.isNewline).map(String.init)
    let (top, bottom) = (text.bounds.topLeft, text.bounds.bottomLeft)
    let height = hypot(bottom.x - top.x, bottom.y - top.y) / Double(max(all.count, 1))
    return (top.y, all.map { Package.Line(text: $0, height: height) })
  }
}
enum CameraAccess {
  case checking, available, refused, unavailable
  static func asked() async -> Self {
    guard await AVCaptureDevice.requestAccess(for: .video) else { return .refused }
    return DataScannerViewController.isAvailable ? .available : .unavailable
  }
}
/// In place of the camera, with the way on.
private struct NoCamera: View {
  var access: CameraAccess, instead: String
  var close: () -> Void
  @Environment(\.openURL) private var open
  var body: some View {
    if access == .checking {
      Text("Checking camera access").foregroundStyle(.secondary)
    } else {
      ContentUnavailableView {
        Label(
          access == .refused ? "The camera is off" : "The camera cannot be used now",
          systemImage: Scanner.symbol)
      } description: {
        if access == .refused { Text("Turn it on for Stabel in iPhone Settings.") }
      } actions: {
        if access == .refused {
          Button("Open Settings") { open(URL(string: UIApplication.openSettingsURLString)!) }
            .mainButton(.borderedProminent)
        }
        Button(instead, action: close).buttonStyle(.bordered).tint(.primary)
      }
    }
  }
}
private struct Camera: UIViewControllerRepresentable {
  var sight: Sight
  var failed: (String) -> Void
  func makeCoordinator() -> Finder { Finder(sight: sight) }
  func makeUIViewController(context: Context) -> DataScannerViewController {
    let scanner = DataScannerViewController(
      recognizedDataTypes: [.text(), .barcode(symbologies: [.ean13, .ean8, .upce])],
      recognizesMultipleItems: true)
    scanner.delegate = context.coordinator
    sight.scanner = scanner
    do {
      try scanner.startScanning()
    } catch {
      DispatchQueue.main.async {
        failed("\(error.localizedDescription) Close the page and try again.")
      }
    }
    return scanner
  }
  func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {}
  static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Finder) {
    scanner.stopScanning()
    coordinator.sight.scanner = nil
  }
  final class Finder: DataScannerViewControllerDelegate {
    let sight: Sight
    init(sight: Sight) { self.sight = sight }
    func dataScanner(
      _ scanner: DataScannerViewController, didAdd items: [RecognizedItem],
      allItems: [RecognizedItem]
    ) { sight.items = allItems }
    func dataScanner(
      _ scanner: DataScannerViewController, didUpdate items: [RecognizedItem],
      allItems: [RecognizedItem]
    ) { sight.items = allItems }
    func dataScanner(
      _ scanner: DataScannerViewController, didRemove items: [RecognizedItem],
      allItems: [RecognizedItem]
    ) { sight.items = allItems }
  }
}
