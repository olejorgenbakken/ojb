import OJBTokens
import Supabase
import SwiftUI

nonisolated private struct ShelvesRequest: Encodable {
  let section: String

  enum CodingKeys: String, CodingKey {
    case section = "section_slug"
  }
}

/// The first things in every list. An iPhone gets shelves to swipe, and a Mac a
/// grid that follows the window.
struct Overview<Top: View>: View {
  /// A section, and what is read for it.
  private struct Shelf {
    let section: ListSection
    let live = Live<[RecordList]>()
  }

  let open: (Destination) -> Void
  let refresh: () async -> Void
  let top: Top
  @State private var shelves: [Shelf]

  init(
    sections: [ListSection]?, open: @escaping (Destination) -> Void = { _ in },
    refresh: @escaping () async -> Void = {},
    @ViewBuilder top: () -> Top = { EmptyView() }
  ) {
    self.open = open
    self.refresh = refresh
    self.top = top()
    _shelves = State(initialValue: (sections ?? []).map { Shelf(section: $0) })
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

  private func refreshAll() async {
    await refresh()
    for shelf in shelves { await shelf.live.refresh() }
  }

  private func follow(_ shelf: Shelf) async {
    let section = shelf.section
    await shelf.live.follow(
      section.tables,
      Query(section.title, function: "read_shelves", ShelvesRequest(section: section.slug)))
  }

  /// One list says the same as its section, so only the section's title is used.
  private func heading(_ list: RecordList, in section: ListSection) -> some View {
    let isAlone = section.lists.count == 1
    // A label in a list decides the size of its icon itself.
    return HStack(alignment: .firstTextBaseline) {
      Image(systemName: RecordIcon(section: section.slug).symbol).imageScale(.small)
      Text(isAlone ? section.title : list.title)
    }
    .step(.lg, emphasis: true)
    .accessibilityElement()
    .accessibilityLabel(isAlone ? section.title : "\(section.title), \(list.title)")
    .accessibilityAddTraits(.isHeader)
  }

  #if os(macOS)
    @Space(.lg) private var gap
    @Space(.md) private var gridGap
    @Space(.sm) private var headingGap

    private var content: some View {
      ScrollView {
        VStack(alignment: .leading, spacing: gap) {
          ForEach(shelves, id: \.section.slug) { shelf in
            Fetched(shelf.live, shelf.section.title.lowercased()) { lists in
              ForEach(lists, id: \.title) { grid($0, in: shelf.section) }
            } placeholder: {
              VStack(alignment: .leading) {
                Text(shelf.section.title).step(.lg, emphasis: true)
                LazyVGrid(columns: PictureGrid.columns(.square, gridGap), spacing: gridGap) {
                  PicturePlaceholders(count: 12)
                }
              }
            }
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .scenePadding()
      }
      .background(Color("bg", bundle: .tokens))
      .navigationTitle("Overview")
    }

    private func grid(_ list: RecordList, in section: ListSection) -> some View {
      VStack(alignment: .leading, spacing: headingGap) {
        Button {
          open(.list(section: section.slug, title: list.title))
        } label: {
          HStack(alignment: .firstTextBaseline) {
            heading(list, in: section)
            Image(systemName: "chevron.forward")
              .foregroundStyle(Color("fg-muted", bundle: .tokens))
              .accessibilityHidden(true)
          }
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help("Show all")
        if let picture = list.picture {
          PictureGrid(
            records: list.rows, list: list, picture: picture, place: section.slug)
        } else {
          RecordSummary(list: list)
        }
      }
    }
  #else
    /// Every shelf is as high, whatever its pictures are.
    @ScaledMetric private var height = 150
    @Space(.sm) private var gap

    private var content: some View {
      Page("Personal") {
        top
        ForEach(shelves, id: \.section.slug) { shelf in
          Fetched(shelf.live, shelf.section.title.lowercased()) { lists in
            ForEach(lists, id: \.title) { list in
              NavigationLink(
                value: Destination.list(section: shelf.section.slug, title: list.title)
              ) {
                heading(list, in: shelf.section)
              }
              if let picture = list.picture {
                row(list, picture, in: shelf.section)
              } else {
                ForEach(list.totals?.sums ?? [], id: \.label) {
                  LabeledContent($0.label, value: $0.text)
                }
              }
            }
          } placeholder: {
            ShelfPlaceholders(title: shelf.section.title)
          }
        }
        .listRowSeparator(.hidden)
      }
    }

    private func row(_ list: RecordList, _ picture: RecordPicture, in section: ListSection)
      -> some View
    {
      ScrollView(.horizontal) {
        LazyHStack(alignment: .top, spacing: gap) {
          ForEach(list.rows) {
            PictureCard(record: $0, list: list, picture: picture, in: section.slug)
              .frame(width: height * CGFloat(picture.width) / CGFloat(picture.height))
          }
        }
        .scrollTargetLayout()
      }
      .scrollIndicators(.hidden)
      .scrollTargetBehavior(.viewAligned)
      .contentMargins(.horizontal, 16, for: .scrollContent)
      .listRowInsets(EdgeInsets())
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
