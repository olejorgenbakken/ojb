import OJBTokens
import Supabase
import SwiftUI

nonisolated private struct RecordRequest: Encodable {
  let type: String
  let id: String

  enum CodingKeys: String, CodingKey {
    case type = "type_name"
    case id
  }
}

/// One thing, what is known about it, and the lists that belong to it.
struct DetailPage: View {
  let page: RecordPage
  /// What to watch to know that it has changed.
  let tables: [String]

  /// Beside a table there is only room for one column.
  var isNarrow = false

  @State private var live = Live<RecordDetail?>()
  @Environment(\.openURL) private var openURL

  private var detail: RecordDetail? { live.value ?? nil }

  /// The first place outside the app that is about the same thing.
  private var site: (name: String, address: URL)? {
    detail?.facts.lazy.compactMap { fact in
      if case .site(let address) = fact.link { (fact.text, address) } else { nil }
    }.first
  }

  var body: some View {
    screen
      .task {
        await live.follow(
          tables,
          Query(page.type, function: "read_record", RecordRequest(type: page.type, id: page.id)))
      }
  }

  @ViewBuilder private var screen: some View {
    if isNarrow {
      content
    } else {
      content
        .navigationTitle(detail?.name ?? "")
        #if os(macOS)
          // The name is on the page, right under where the title would be.
          .toolbar(removing: .title)
        #endif
        .refreshable { await live.refresh() }
        .focusedSceneValue(\.refresh, live.refresh)
        .toolbar {
          #if os(macOS)
            // Without a title, nothing else keeps the actions at the end.
            ToolbarSpacer(.flexible)
          #endif
          if let site {
            ToolbarItemGroup(placement: .primaryAction) {
              Button("Open \(site.name)", systemImage: "safari") { openURL(site.address) }
                .help("Open \(site.name)")
              ShareLink(item: site.address, subject: Text(detail?.name ?? ""))
            }
          }
        }
    }
  }

  #if os(macOS)
    @Space(.lg) private var gap
    @Space(.sm) private var rowGap

    private var content: some View {
      ScrollView {
        VStack(alignment: .leading, spacing: gap) {
          Fetched(live, "facts") { detail in
            if let detail {
              let layout =
                isNarrow
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: rowGap))
                : AnyLayout(HStackLayout(alignment: .top, spacing: gap))
              layout {
                if let picture = detail.picture {
                  Picture(record: detail.row, picture: picture, isWhole: true)
                    .frame(maxWidth: picture == .wide ? 400 : 240)
                }
                facts(detail)
              }
              if !isNarrow {
                ForEach(detail.lists, id: \.title) { RelatedTable(list: $0) }
              }
            } else {
              Text("Not found")
            }
          } placeholder: {
            HStack(alignment: .top, spacing: gap) {
              if !isNarrow {
                Color("surface", bundle: .tokens).frame(width: 240, height: 240)
                  .clipShape(.rect(cornerRadius: 8))
              }
              VStack(alignment: .leading, spacing: rowGap) {
                Text("A longer name").step(.xl, emphasis: true)
                ForEach(0..<5, id: \.self) { _ in Text("What is known about it") }
              }
            }
          }
        }
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
        .scenePadding()
      }
      .background(Color("bg", bundle: .tokens))
    }

    private func facts(_ detail: RecordDetail) -> some View {
      VStack(alignment: .leading, spacing: gap) {
        Text(detail.name).step(isNarrow ? .lg : .xl, emphasis: true).accessibilityAddTraits(
          .isHeader)
        if !detail.facts.isEmpty {
          Facts(facts: detail.facts.map { ($0.column.label, $0.text, $0.link) })
        }
        if let description = detail.description {
          // The width of a column that is easy to read.
          Text(description).step(.base).frame(maxWidth: 640, alignment: .leading)
        }
      }
    }
  #else
    @ScaledMetric private var height = 280
    @Space(.sm) private var gap
    /// The name is on the page first, and in the bar once it is scrolled away.
    @State private var isNameHidden = false

    private var content: some View {
      Page(detail?.name ?? "") {
        Fetched(live, "facts") { detail in
          if let detail {
            header(detail)
            Section {
              if let description = detail.description {
                Text(description)
              }
              ForEach(detail.facts, id: \.column) { fact in
                Linked(link: fact.link) { LabeledContent(fact.column.label, value: fact.text) }
              }
            }
            ForEach(detail.lists, id: \.title) { list in
              Section(list.title) { RecordRows(list: list, rows: list.rows) }
            }
          } else {
            Text("Not found")
          }
        } placeholder: {
          VStack(spacing: gap) {
            Color("surface", bundle: .tokens).frame(width: height, height: height)
              .clipShape(.rect(cornerRadius: 8))
            Text("A longer name").step(.xl, emphasis: true)
            ForEach(0..<4, id: \.self) { _ in
              LabeledContent("Label", value: "What is known")
            }
          }
          .listRowSeparator(.hidden)
        }
      }
      .toolbar {
        ToolbarItem(placement: .principal) {
          Text(detail?.name ?? "").step(.base, emphasis: true).lineLimit(1)
            .opacity(isNameHidden ? 1 : 0)
            .accessibilityHidden(!isNameHidden)
        }
      }
      .onScrollGeometryChange(for: Bool.self) {
        $0.contentOffset.y + $0.contentInsets.top > height
      } action: {
        isNameHidden = $1
      }
      .navigationBarTitleDisplayMode(.inline)
    }

    /// A wide picture goes from edge to edge and on under the bar. Others stand in
    /// the middle, because their proportions are what makes them recognisable.
    private func header(_ detail: RecordDetail) -> some View {
      VStack(spacing: gap) {
        if let picture = detail.picture {
          if picture == .wide {
            Picture(record: detail.row, picture: picture, isFullWidth: true, isWhole: true)
              .backgroundExtensionEffect()
          } else {
            Picture(record: detail.row, picture: picture, isWhole: true).frame(maxHeight: height)
          }
        }
        Text(detail.name).step(.xl, emphasis: true)
          .multilineTextAlignment(.center)
          .padding(.horizontal, 16)
          .accessibilityAddTraits(.isHeader)
      }
      .frame(maxWidth: .infinity)
      .listRowInsets(EdgeInsets())
      .listRowSeparator(.hidden)
    }
  #endif
}

#if os(macOS)
  /// A heading and every row under it.
  private struct RelatedTable: View {
    let list: RecordList

    var body: some View {
      VStack(alignment: .leading) {
        Text(list.title).step(.lg, emphasis: true).accessibilityAddTraits(.isHeader)
        WholeTable(list: list)
      }
    }
  }

  /// The same table as on a list's own page, but as tall as its rows, so the page
  /// is what scrolls.
  struct WholeTable: View {
    let list: RecordList

    @State private var order: [RecordOrder] = []
    @State private var selection: Set<Record.ID> = []

    var body: some View {
      RecordTable(
        list: list, rows: order.isEmpty ? list.rows : list.rows.sorted(using: order),
        order: $order, selection: $selection
      )
      .scrollDisabled(true)
      .frame(height: RecordTable.height(of: list))
      // The text in the first column lines up with the heading.
      .padding(.horizontal, -RecordTable.inset)
    }
  }

  /// What is known, with each value next to its label.
  struct Facts: View {
    let facts: [(label: String, text: String, link: RecordLink?)]
    @Space(.sm) private var gap
    @Space(.xs) private var rowGap

    var body: some View {
      Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: gap, verticalSpacing: rowGap) {
        ForEach(facts, id: \.label) { fact in
          GridRow {
            Text(fact.label).foregroundStyle(Color("fg-muted", bundle: .tokens))
            FactValue(text: fact.text, link: fact.link)
          }
          .accessibilityElement(children: .combine)
        }
      }
    }
  }

  /// The arrow says that it leads somewhere, and whether that is outside the app.
  private struct FactValue: View {
    let text: String
    let link: RecordLink?

    private var symbol: String? {
      switch link {
      case .page: "chevron.forward"
      case .site: "arrow.up.forward"
      case nil: nil
      }
    }

    var body: some View {
      Linked(link: link) {
        HStack(spacing: 4) {
          Text(text)
          if let symbol {
            Image(systemName: symbol).imageScale(.small)
              .foregroundStyle(Color("fg-muted", bundle: .tokens))
              .accessibilityHidden(true)
          }
        }
        .contentShape(.rect)
      }
      .buttonStyle(.plain)
    }
  }
#endif
