import OJBTokens
import Supabase
import SwiftUI

nonisolated private struct ShelvesRequest: Encodable {
  let section: String

  enum CodingKeys: String, CodingKey {
    case section = "section_slug"
  }
}

enum Extent {
  /// The first list in each section, which stands for all of it.
  case first
  /// Every list.
  case all
}

/// The start of several lists, each leading to the rest of it.
struct Overview<Top: View, Bottom: View>: View {
  /// A section, and what is read for it.
  private struct Shelf {
    let section: ListSection
    let live = Live<[RecordList]>()
  }

  let title: String
  let extent: Extent
  let open: (Destination) -> Void
  let refresh: () async -> Void
  let top: Top
  let bottom: Bottom
  @State private var shelves: [Shelf]
  @Environment(\.listsInBar) private var listsInBar

  init(
    _ title: String, _ extent: Extent, of sections: [ListSection],
    open: @escaping (Destination) -> Void, refresh: @escaping () async -> Void,
    @ViewBuilder top: () -> Top, @ViewBuilder bottom: () -> Bottom
  ) {
    (self.title, self.extent) = (title, extent)
    (self.open, self.refresh) = (open, refresh)
    self.top = top()
    self.bottom = bottom()
    _shelves = State(initialValue: sections.map { Shelf(section: $0) })
  }

  var body: some View {
    content
      // Outside the list, which drops the rows that are scrolled away.
      .background {
        ForEach(shelves, id: \.section.slug) { shelf in
          Color.clear.task { await follow(shelf) }
        }
      }
      .refreshable { await refreshAll() }
      .focusedSceneValue(\.refresh, refreshAll)
  }

  /// What is newest, when it is what the page starts with.
  private func front(_ list: RecordList, in section: ListSection) -> Front.Lead? {
    extent == .first && section.slug == Place.home.rawValue ? Front.Lead(list) : nil
  }

  private var backing: Backing? {
    guard let shelf = shelves.first, let list = shelf.live.value?.first,
      let lead = front(list, in: shelf.section)
    else { return nil }
    return Backing(tone: lead.record.image(lead.picture))
  }

  private func refreshAll() async {
    await refresh()
    for shelf in shelves { await shelf.live.refresh() }
  }

  private func follow(_ shelf: Shelf) async {
    let section = shelf.section
    switch extent {
    case .all:
      await shelf.live.follow(
        section.tables,
        Query(section.title, function: "read_shelves", ShelvesRequest(section: section.slug)))
    case .first:
      guard let list = section.lists.first else { return }
      let request = ListRequest(section: section.slug, list: list, atMost: 12)
      await shelf.live.follow(
        section.tables, [Query(section.title, function: "read_list", request)]
      ) {
        try JSONDecoder().decode(RecordList?.self, from: $0[0]).map { [$0] } ?? []
      }
    }
  }

  /// Where a heading leads. What is newest is not a list of its own.
  private func destination(_ list: RecordList, in section: ListSection) -> Destination? {
    switch extent {
    case .all: .list(section: section.slug, title: list.title)
    case .first: section.slug == Place.home.rawValue ? nil : .section(section.slug)
    }
  }

  @ViewBuilder private func heading(_ list: RecordList, in section: ListSection) -> some View {
    let destination = destination(list, in: section)
    let isSection = extent == .first && destination != nil
    // A label in a list decides the size of its icon itself.
    let name = HStack(alignment: .firstTextBaseline) {
      let icon = isSection ? RecordIcon(section: section.slug) : RecordIcon(list: list.title)
      Image(systemName: icon.symbol).imageScale(.small)
      Text(isSection ? section.title : list.title)
    }
    .step(.lg, emphasis: true)
    .accessibilityElement()
    .accessibilityLabel(isSection ? section.title : list.title)
    .accessibilityAddTraits(.isHeader)

    if let destination {
      #if os(macOS)
        Button {
          open(destination)
        } label: {
          HStack(alignment: .firstTextBaseline) {
            name
            Image(systemName: "chevron.forward")
              .foregroundStyle(Color("fg-muted", bundle: .tokens))
              .accessibilityHidden(true)
          }
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help("Show all")
      #else
        if listsInBar.contains(destination) {
          Button {
            open(destination)
          } label: {
            HStack {
              name
              Spacer()
              // As the list draws it beside a link.
              Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
            }
            .contentShape(.rect)
          }
          .buttonStyle(.plain)
        } else {
          NavigationLink(value: Step.screen(destination)) { name }
        }
      #endif
    } else {
      name
    }
  }

  /// Different on the front page and on the section's own, because both are on
  /// screen while one opens over the other.
  private func place(_ section: ListSection) -> String {
    extent == .first ? "first/\(section.slug)" : section.slug
  }

  /// Every shelf is as high, whatever its pictures are.
  @ScaledMetric private var height = 150
  @Space(.sm) private var gap
  @Environment(\.accessibilityReduceMotion) private var isStill

  /// One row to scroll sideways, from edge to edge.
  private func row(
    _ list: RecordList, _ picture: RecordPicture, in section: ListSection, margin: CGFloat
  ) -> some View {
    // A board that shrinks at one end is not a board.
    let isMoving = !isStill && list.look != .bookshelf
    return ScrollView(.horizontal) {
      LazyHStack(alignment: .top, spacing: gap) {
        ForEach(list.rows) {
          PictureCard(record: $0, list: list, picture: picture, in: place(section))
            .frame(
              width: height * (list.look == .large ? 1.35 : 1)
                * CGFloat(picture.width) / CGFloat(picture.height)
            )
            .scrollTransition(axis: .horizontal) { [isMoving] card, phase in
              card.scaleEffect(phase.isIdentity || !isMoving ? 1 : 0.94)
            }
        }
      }
      .scrollTargetLayout()
    }
    .scrollIndicators(.hidden)
    .scrollTargetBehavior(.viewAligned)
    .contentMargins(.horizontal, margin, for: .scrollContent)
  }

  #if os(macOS)
    @Space(.lg) private var sectionGap
    @Space(.md) private var gridGap
    /// What `scenePadding` is on a Mac.
    private let margin: CGFloat = 20

    private var content: some View {
      ScrollView {
        VStack(alignment: .leading, spacing: sectionGap) {
          top
          ForEach(shelves, id: \.section.slug) { shelf in
            Fetched(shelf.live, shelf.section.title.lowercased()) { lists in
              ForEach(lists, id: \.title) { list in
                VStack(alignment: .leading, spacing: gap) {
                  heading(list, in: shelf.section)
                  start(of: list, in: shelf.section)
                }
              }
            } placeholder: {
              VStack(alignment: .leading, spacing: gap) {
                Text(shelf.section.title).step(.lg, emphasis: true)
                LazyVGrid(columns: PictureGrid.columns(.square, gridGap), spacing: gridGap) {
                  PicturePlaceholders(count: 6)
                }
              }
            }
          }
          bottom
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(margin)
      }
      .behind(backing)
      .navigationTitle(title)
    }

    @ViewBuilder private func start(of list: RecordList, in section: ListSection) -> some View {
      if let lead = front(list, in: section) {
        Front(list: list, lead: lead)
      } else if let picture = list.picture {
        if extent == .first {
          row(list, picture, in: section, margin: margin).padding(.horizontal, -margin)
        } else {
          PictureGrid(records: list.rows, list: list, picture: picture, place: place(section))
        }
      } else if list.totals != nil {
        RecordSummary(list: list)
      } else {
        WholeTable(list: list)
      }
    }
  #else
    private var content: some View {
      Page(title, behind: backing) {
        top
        ForEach(shelves, id: \.section.slug) { shelf in
          Fetched(shelf.live, shelf.section.title.lowercased()) { lists in
            ForEach(lists, id: \.title) { list in
              heading(list, in: shelf.section).listRowSeparator(.hidden)
              start(of: list, in: shelf.section)
            }
          } placeholder: {
            ShelfPlaceholders(title: shelf.section.title)
          }
        }
        bottom
      }
    }

    @ViewBuilder private func start(of list: RecordList, in section: ListSection) -> some View {
      if let lead = front(list, in: section) {
        Front(list: list, lead: lead)
          .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 8, trailing: 16))
          .listRowSeparator(.hidden)
      } else if let picture = list.picture {
        row(list, picture, in: section, margin: 16)
          .listRowInsets(EdgeInsets())
          .listRowSeparator(.hidden)
      } else if let totals = list.totals {
        ForEach(totals.sums, id: \.label) {
          LabeledContent($0.label, value: $0.text)
        }
        .listRowSeparator(.hidden)
      } else {
        RecordRows(list: list, rows: list.rows)
      }
    }
  #endif
}

#if !os(macOS)
  /// A shelf before it has arrived, as high as the real one.
  struct ShelfPlaceholders: View {
    var title = "A section"

    @ScaledMetric private var height = 150
    @Space(.sm) private var gap

    var body: some View {
      VStack(alignment: .leading, spacing: gap) {
        Text(title).step(.lg, emphasis: true)
        HStack(alignment: .top, spacing: gap) {
          PicturePlaceholders(count: 4).frame(width: height)
        }
        // More than there is room for, cut at the edge like the real one.
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
      }
      .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
      .clipped()
      .listRowSeparator(.hidden)
    }
  }
#endif
