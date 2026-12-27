import OJBTokens
import SwiftUI

/// A picture that fills the frame its list has, so a row is even. An empty frame
/// when there is none. The name is always beside it, so it has no text.
struct Picture: View {
  let record: Record
  let picture: RecordPicture
  /// By itself there is nothing to be even with, so nothing is cut off.
  var isWhole = false
  /// As large as there is room for, whatever its proportions are.
  var isFilling = false
  /// As high as the thing itself is beside the others, on the same floor.
  var isStanding = false

  /// Four in a square, or two beside each other. Never an empty corner.
  private var several: [URL] {
    Array(record.images.prefix(record.images.count < 4 ? 2 : 4))
  }

  var body: some View {
    if isStanding || isWhole {
      Color.clear
        .aspectRatio(ratio, contentMode: .fit)
        .overlay(alignment: isStanding ? .bottom : wholeAlignment) {
          AsyncImage(url: record.image(picture)) {
            $0.resizable().scaledToFit().clipShape(.rect(cornerRadius: radius))
          } placeholder: {
            surface.clipShape(.rect(cornerRadius: radius))
          }
        }
        .accessibilityHidden(true)
    } else {
      Group {
        if isFilling { surface } else { surface.aspectRatio(ratio, contentMode: .fit) }
      }
      .overlay {
        if several.isEmpty {
          image(record.image(picture))
        } else {
          mosaic
        }
      }
      .clipShape(.rect(cornerRadius: 8))
      .accessibilityHidden(true)
    }
  }

  private var radius: CGFloat { isStanding ? 4 : 8 }

  /// Next to what it lines up with: the name is beside it or under it.
  private var wholeAlignment: Alignment {
    #if os(macOS)
      .topLeading
    #else
      .bottom
    #endif
  }

  private var surface: Color { Color("surface", bundle: .tokens) }

  private var ratio: CGFloat { CGFloat(picture.width) / CGFloat(picture.height) }

  private func image(_ address: URL?) -> some View {
    AsyncImage(url: address) {
      $0.resizable().scaledToFill()
    } placeholder: {
      Color.clear
    }
  }

  private var mosaic: some View {
    VStack(spacing: 1) {
      ForEach(Array(stride(from: 0, to: several.count, by: 2)), id: \.self) { start in
        HStack(spacing: 1) {
          ForEach(several[start..<min(start + 2, several.count)], id: \.self) { address in
            Color.clear.overlay { image(address) }.clipped()
          }
        }
      }
    }
  }
}

/// How much of the whole there is. The number is beside it, or is said for it.
struct Ring: View {
  /// From 0 to 100.
  let share: Double
  /// With room for the number in it.
  var isLarge = false

  @ScaledMetric private var scale = 1
  private let line = StrokeStyle(lineWidth: 2.5)

  var body: some View {
    ZStack {
      Circle().stroke(Color("line-field", bundle: .tokens).opacity(0.5), style: line)
      Circle().trim(from: 0, to: share / 100)
        .stroke(Color("fg", bundle: .tokens), style: line)
        .rotationEffect(.degrees(-90))
    }
    .padding(line.lineWidth / 2)
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }

  private var size: CGFloat { (isLarge ? 48 : 16) * scale }
}

/// A page, and the picture it was opened from.
struct Visit: Hashable {
  let page: RecordPage
  var source: String?
}

/// Leads to a page or another site. Only the label when there is no link.
struct Linked<Label: View>: View {
  let link: RecordLink?
  var source: String?
  /// False for one of several in a row of a list. A tap in such a row opens
  /// every `NavigationLink` in it, whatever their style.
  var isAlone = true
  @ViewBuilder let label: Label

  @Environment(\.next) private var next

  var body: some View {
    switch link {
    case .page(let page):
      let step = Step.page(Visit(page: page, source: source))
      if !isAlone, let next {
        Button {
          next.wrappedValue = step
        } label: {
          label
        }
      } else {
        NavigationLink(value: step) { label }
      }
    case .site(let address): Link(destination: address) { label }
    case nil: label
    }
  }
}

extension EnvironmentValues {
  /// Where a page grows out of the picture that was tapped.
  @Entry var pictures: Namespace.ID?

  /// What to open next, from where a `NavigationLink` does not work.
  @Entry var next: Binding<Step?>?
}

/// A picture with its name under it, as on a shelf.
struct PictureCard: View {
  let record: Record
  let list: RecordList
  let picture: RecordPicture
  /// Unique on the screen, because one thing can be in several lists.
  let source: String

  @Environment(\.pictures) private var pictures
  @Space(.xs) private var gap
  @Space(.sm) private var beside

  private var isStanding: Bool { list.look == .bookshelf }

  init(record: Record, list: RecordList, picture: RecordPicture, in place: String = "") {
    (self.record, self.list, self.picture) = (record, list, picture)
    source = "\(place)/\(list.title)/\(record.id)"
  }

  var body: some View {
    let placed = PlacedRecord(record, in: list.columns, shape: list.shape)
    Linked(link: list.columns.first.flatMap(record.link), source: source, isAlone: false) {
      VStack(alignment: .leading, spacing: gap) {
        frame
        HStack(spacing: beside) {
          if list.shape.isRanked {
            Text(record.position.formatted()).step(.lg).monospacedDigit()
          }
          VStack(alignment: .leading, spacing: 0) {
            Text(placed.name).step(.sm, emphasis: true)
            Details(of: placed.caption.map { [$0] } ?? []).step(.xs)
              .foregroundStyle(Color("fg-muted", bundle: .tokens))
          }
        }
        .lineLimit(1)
      }
      .contentShape(.rect)
      .accessibilityElement(children: .combine)
      .accessibilityValue(share.map { "\(Int($0.rounded())) %" } ?? "")
    }
    .buttonStyle(.plain)
    .lifts(!isStanding)
    .help(placed.name)
    .contextMenu { RecordActions(record: record, list: list) }
  }

  private var share: Double? { record.share(in: list.columns) }

  private var frame: some View {
    Picture(record: record, picture: picture, isStanding: isStanding)
      .growsFrom(source, in: pictures)
      .overlay(alignment: isStanding ? .bottomLeading : .topTrailing) {
        if let share { PictureBadge { Ring(share: share) } }
      }
      .overlay(alignment: .bottom) {
        if isStanding {
          // Over the gap as well, so that the boards meet.
          Color("line", bundle: .tokens).frame(height: 2).padding(.horizontal, -16)
            .offset(y: 2)
            .accessibilityHidden(true)
        }
      }
  }
}

/// What can be done with a thing that has a page on another site.
struct SiteActions: View {
  let record: Record
  let list: RecordList
  /// Where the row itself says what is opened.
  var isBrief = false

  @Environment(\.openURL) private var openURL

  var body: some View {
    ForEach(list.columns) { column in
      if case .site(let address) = record.link(column) {
        let title = "Open \(record.text(column) ?? column.label)"
        Button(isBrief ? "Open" : title, systemImage: "safari") { openURL(address) }
          .accessibilityLabel(title)
        ShareLink(item: address)
      }
    }
  }
}

/// What can be done with one thing without opening it.
struct RecordActions: View {
  let record: Record
  let list: RecordList

  var body: some View {
    let name = list.columns.first.flatMap(record.text) ?? ""
    Button("Copy name", systemImage: "document.on.document") { copy(name) }
    SiteActions(record: record, list: list)
  }

  private func copy(_ text: String) {
    #if os(macOS)
      NSPasteboard.general.clearContents()
      NSPasteboard.general.setString(text, forType: .string)
    #else
      UIPasteboard.general.string = text
    #endif
  }
}

/// Pictures in as many columns as there is room for.
struct PictureGrid: View {
  let records: [Record]
  let list: RecordList
  let picture: RecordPicture
  var place = ""

  @Space(.md) private var gap

  var body: some View {
    LazyVGrid(columns: Self.columns(picture, gap), spacing: gap) {
      ForEach(records) { PictureCard(record: $0, list: list, picture: picture, in: place) }
    }
  }

  static func columns(_ picture: RecordPicture, _ gap: CGFloat) -> [GridItem] {
    #if os(macOS)
      let width: CGFloat = picture == .wide ? 200 : 120
    #else
      let width: CGFloat = picture == .wide ? 150 : 100
    #endif
    return [GridItem(.adaptive(minimum: width), spacing: gap, alignment: .top)]
  }
}

/// The shape of a row of pictures that has not arrived.
struct PicturePlaceholders: View {
  var count = 8

  @Space(.xs) private var gap

  var body: some View {
    ForEach(0..<count, id: \.self) { _ in
      VStack(alignment: .leading, spacing: gap) {
        Color("surface", bundle: .tokens).aspectRatio(1, contentMode: .fit)
          .clipShape(.rect(cornerRadius: 8))
        VStack(alignment: .leading, spacing: 0) {
          Text("A name").step(.sm, emphasis: true)
          Text("A caption").step(.xs)
        }
      }
    }
  }
}

extension View {
  /// The page about it grows out of this picture.
  @ViewBuilder func growsFrom(_ source: String, in pictures: Namespace.ID?) -> some View {
    if let pictures {
      matchedTransitionSource(id: source, in: pictures)
    } else {
      self
    }
  }

  /// Comes a little closer under the pointer.
  func lifts(_ isLifting: Bool = true) -> some View {
    modifier(Lift(isLifting: isLifting))
  }
}

private struct Lift: ViewModifier {
  let isLifting: Bool

  @State private var isUnderPointer = false
  @Environment(\.accessibilityReduceMotion) private var isStill

  func body(content: Content) -> some View {
    content
      .scaleEffect(isUnderPointer && isLifting && !isStill ? 1.03 : 1)
      .animation(.snappy, value: isUnderPointer)
      .onHover { isUnderPointer = $0 }
  }
}
