import OJBTokens
import SwiftUI

/// What is newest, close together: one large and the rest around it.
struct Front: View {
  /// The first thing with a page and a picture, which leads the front.
  struct Lead {
    let record: Record
    let page: RecordPage
    let picture: RecordPicture

    init?(_ list: RecordList) {
      guard let picture = list.picture, let column = list.columns.first else { return nil }
      for record in list.rows where record.image(picture) != nil {
        if case .page(let page) = record.link(column) {
          (self.record, self.page, self.picture) = (record, page, picture)
          return
        }
      }
      return nil
    }
  }

  let list: RecordList
  let lead: Lead

  /// The lead is as large as four, so either fills its rows.
  @State private var isWide = false
  @Space(.sm) private var gap

  var body: some View {
    let rest = list.rows.filter { $0.id != lead.record.id }.prefix(isWide ? 8 : 5)
    FrontLayout(columns: isWide ? 6 : 3, gap: gap) {
      LeadCell(list: list, lead: lead).id(lead.page)
      ForEach(rest) { FrontCell(list: list, record: $0, picture: lead.picture) }
    }
    .onGeometryChange(for: Bool.self) {
      $0.size.width > 600
    } action: {
      isWide = $1
    }
  }
}

/// The list has a small picture of it, which is shown until the page about it has
/// answered with the large one.
private struct LeadCell: View {
  let list: RecordList
  let lead: Front.Lead

  @State private var live = Live<RecordDetail?>()

  var body: some View {
    let detail = live.value ?? nil
    let large = detail.flatMap { detail in
      detail.picture.flatMap { shape in
        detail.row.image(shape).map { _ in (detail.row, shape) }
      }
    }
    FrontCell(
      list: list, record: lead.record, picture: lead.picture, large: large, isLead: true
    )
    // It is read again when the list changes, so the page is not watched too.
    .task { await live.follow([], .page(lead.page)) }
  }
}

/// What happened is on the picture, when an icon can say it. The name is in one
/// line, so that the pictures in a row end at the same height.
private struct FrontCell: View {
  let list: RecordList
  let record: Record
  let picture: RecordPicture
  var large: (record: Record, picture: RecordPicture)?
  var isLead = false

  @Environment(\.pictures) private var pictures
  @Space(.xs) private var gap

  private var source: String { "front/\(record.id)" }

  var body: some View {
    let placed = PlacedRecord(record, in: list.columns, shape: list.shape)
    Linked(link: list.columns.first.flatMap(record.link), source: source) {
      VStack(alignment: .leading, spacing: gap) {
        Picture(
          record: large?.record ?? record, picture: large?.picture ?? picture, isFilling: isLead
        )
        .growsFrom(source, in: pictures)
        .overlay(alignment: .topLeading) {
          if let mark = placed.caption, let icon = mark.icon {
            PictureBadge { Image(systemName: icon.symbol).imageScale(.small) }
              .help(mark.spoken)
          }
        }
        Text(placed.name).step(.sm).lineLimit(1)
      }
      .contentShape(.rect)
      .accessibilityElement()
      .accessibilityLabel(
        [placed.name, placed.caption?.spoken].compactMap(\.self).joined(separator: ", "))
    }
    .buttonStyle(.plain)
    // In a list each link would get an arrow beside it.
    .navigationLinkIndicatorVisibility(.hidden)
    .lifts()
    .help(placed.name)
    .contextMenu { RecordActions(record: record, list: list) }
  }
}

/// A small thing on a picture, on the page colour so that it can be read.
struct PictureBadge<Content: View>: View {
  @ViewBuilder let content: Content
  @ScaledMetric private var size = 28

  var body: some View {
    content
      .step(.sm)
      .frame(width: size, height: size)
      .background(Color("bg", bundle: .tokens), in: .circle)
      .padding(4)
      .accessibilityHidden(true)
  }
}

/// A grid where the first takes two rows and two columns.
private struct FrontLayout: Layout {
  let columns: Int
  let gap: CGFloat

  private func cell(_ width: CGFloat, _ subviews: Subviews) -> CGSize {
    let column = (width - gap * CGFloat(columns - 1)) / CGFloat(columns)
    let height =
      subviews.dropFirst().map {
        $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height
      }.max() ?? column * 1.5
    return CGSize(width: max(column, 0), height: height)
  }

  /// The places that the first does not take, row by row.
  private func places(_ count: Int) -> [(column: Int, row: Int)] {
    var found: [(column: Int, row: Int)] = []
    var row = 0
    while found.count < count {
      for column in (row < 2 ? 2 : 0)..<columns where found.count < count {
        found.append((column, row))
      }
      row += 1
    }
    return found
  }

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width = proposal.width ?? 360
    let rows = max(2, (places(subviews.count - 1).last?.row ?? 0) + 1)
    let height = cell(width, subviews).height * CGFloat(rows) + gap * CGFloat(rows - 1)
    return CGSize(width: width, height: height)
  }

  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    guard let lead = subviews.first else { return }
    let cell = cell(bounds.width, subviews)
    lead.place(
      at: bounds.origin,
      proposal: ProposedViewSize(
        width: cell.width * 2 + gap, height: cell.height * 2 + gap))
    for (subview, place) in zip(subviews.dropFirst(), places(subviews.count - 1)) {
      subview.place(
        at: CGPoint(
          x: bounds.minX + CGFloat(place.column) * (cell.width + gap),
          y: bounds.minY + CGFloat(place.row) * (cell.height + gap)),
        proposal: ProposedViewSize(width: cell.width, height: cell.height))
    }
  }
}
