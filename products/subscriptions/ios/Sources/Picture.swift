import OJBTokens
import SwiftUI

/// A picture that fills the frame its list has, so a row is even. An empty frame
/// when there is none. The name is always beside it, so it has no text.
struct Picture: View {
  let record: Record
  let picture: RecordPicture
  var isFullWidth = false
  /// By itself there is nothing to be even with, so nothing is cut off.
  var isWhole = false

  var body: some View {
    Color("surface", bundle: .tokens)
      .aspectRatio(
        CGFloat(picture.width) / CGFloat(picture.height), contentMode: .fit
      )
      .overlay {
        AsyncImage(url: record.image(picture)) {
          $0.resizable().aspectRatio(contentMode: isWhole ? .fit : .fill)
        } placeholder: {
          Color.clear
        }
      }
      .clipShape(.rect(cornerRadius: isFullWidth ? 0 : 8))
      .accessibilityHidden(true)
  }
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
  @ViewBuilder let label: Label

  var body: some View {
    switch link {
    case .page(let page):
      NavigationLink(value: Step.page(Visit(page: page, source: source))) { label }
    case .site(let address): Link(destination: address) { label }
    case nil: label
    }
  }
}

extension EnvironmentValues {
  /// Where a page grows out of the picture that was tapped.
  @Entry var pictures: Namespace.ID?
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

  init(record: Record, list: RecordList, picture: RecordPicture, in place: String = "") {
    (self.record, self.list, self.picture) = (record, list, picture)
    source = "\(place)/\(list.title)/\(record.id)"
  }

  var body: some View {
    let placed = PlacedRecord(record, in: list.columns, shape: list.shape)
    Linked(link: list.columns.first.flatMap(record.link), source: source) {
      VStack(alignment: .leading, spacing: gap) {
        frame
        VStack(alignment: .leading, spacing: 0) {
          Text(placed.name).step(.sm, emphasis: true)
          Details(of: placed.caption.map { [$0] } ?? []).step(.xs)
            .foregroundStyle(Color("fg-muted", bundle: .tokens))
        }
        .lineLimit(1)
      }
      .contentShape(.rect)
      .accessibilityElement(children: .combine)
    }
    .buttonStyle(.plain)
    .help(placed.name)
    .contextMenu { RecordActions(record: record, list: list) }
  }

  @ViewBuilder private var frame: some View {
    let image = Picture(record: record, picture: picture)
    if let pictures {
      image.matchedTransitionSource(id: source, in: pictures)
    } else {
      image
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
