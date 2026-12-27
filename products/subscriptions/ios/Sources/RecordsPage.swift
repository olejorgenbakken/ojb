import OJBTokens
import Supabase
import SwiftUI

nonisolated struct ListRequest: Encodable {
  let section: String
  let list: String
  var chosen: String?
  /// Every row when it is left out.
  var atMost: Int?

  enum CodingKeys: String, CodingKey {
    case section = "section_slug"
    case list = "list_title"
    case chosen
    case atMost = "at_most"
  }
}

/// One list in a section, whichever it is. A Mac has room for the columns and
/// gets a table. An iPhone gets a row with the same values.
struct RecordsPage: View {
  let section: ListSection
  let title: String
  /// What to watch to know that a page has changed.
  let tables: (RecordPage) -> [String]

  @State private var live = Live<RecordList?>()
  /// Nothing until the reader chooses, and the database then answers with its own.
  @State private var chosen: String?
  @State private var search = ""
  @State private var order: [RecordOrder] = []
  @State private var selection: Set<Record.ID> = []
  /// Remembered for each list.
  @AppStorage private var layout: Layout
  @AppStorage("inspector") private var isInspecting = false
  @FocusState private var isSearching: Bool

  enum Layout: String {
    case rows, pictures
  }

  init(section: ListSection, title: String, tables: @escaping (RecordPage) -> [String]) {
    (self.section, self.title, self.tables) = (section, title, tables)
    _layout = AppStorage(wrappedValue: .rows, "layout.\(section.slug)/\(title)")
  }

  private struct Source: Hashable {
    let section: ListSection
    let chosen: String?
  }

  var body: some View {
    // An answer to an earlier choice is not shown under the new one.
    let list = (live.value ?? nil).flatMap {
      chosen == nil || chosen == $0.choice?.value ? $0 : nil
    }
    let found = list?.rows.filter { $0.matches(search, in: list?.columns ?? []) } ?? []
    let rows = order.isEmpty ? found : found.sorted(using: order)

    content(list, rows)
      .navigationTitle(title)
      .navigationSubtitle(count(rows, of: list))
      #if os(macOS)
        .searchable(text: $search)
      #else
        // The places are at the bottom, so what finds something in a list is here.
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
      #endif
      .searchFocused($isSearching)
      .refreshable { await live.refresh() }
      .focusedSceneValue(\.find) { isSearching = true }
      .focusedSceneValue(\.refresh, live.refresh)
      .task(id: Source(section: section, chosen: chosen)) {
        await live.follow(
          section.tables,
          Query(
            title, function: "read_list",
            ListRequest(section: section.slug, list: title, chosen: chosen)))
      }
  }

  private func count(_ rows: [Record], of list: RecordList?) -> String {
    guard let list else { return "" }
    let count =
      search.isEmpty ? "\(rows.count) rows" : "\(rows.count) of \(list.rows.count) rows"
    #if os(macOS)
      return count
    #else
      // On a phone the choice is behind a button, so what is chosen is said here.
      let current = list.choice.flatMap { choice in
        choice.options.first { $0.value == choice.value }?.label
      }
      return [current, count].compactMap(\.self).joined(separator: ", ")
    #endif
  }

  /// Stays while the list it chooses is being read.
  @ViewBuilder private var choice: some View {
    if let choice = (live.value ?? nil)?.choice {
      Picker(
        choice.label,
        selection: Binding(get: { chosen ?? choice.value }, set: { chosen = $0 })
      ) {
        ForEach(choice.options, id: \.value) { Text($0.label) }
      }
    }
  }

  private var layoutPicker: some View {
    Picker("View", selection: $layout) {
      Label("List", systemImage: "list.bullet").tag(Layout.rows)
      Label("Pictures", systemImage: "square.grid.2x2").tag(Layout.pictures)
    }
  }

  /// For where there are no headings to sort by.
  @ViewBuilder private func sorting(_ list: RecordList) -> some View {
    Picker(
      "Sort by",
      selection: Binding(
        get: { order.first?.column },
        set: { order = $0.map { [RecordOrder(column: $0)] } ?? [] })
    ) {
      Text("Default").tag(RecordColumn?.none)
      ForEach(list.columns) { Text($0.label).tag(Optional($0)) }
    }
    if let current = order.first {
      Picker(
        "Direction",
        selection: Binding(
          get: { current.order },
          set: { order = [RecordOrder(column: current.column, order: $0)] })
      ) {
        Label("Ascending", systemImage: "arrow.up").tag(SortOrder.forward)
        Label("Descending", systemImage: "arrow.down").tag(SortOrder.reverse)
      }
    }
  }

  @ViewBuilder private func status(_ list: RecordList?, _ rows: [Record]) -> some View {
    Fetched(live, "rows") { _ in
      if list == nil, live.value ?? nil != nil {
        if live.error == nil {
          RowPlaceholders()
            .redacted(reason: .placeholder)
            .accessibilityElement()
            .accessibilityLabel("Fetched 0 rows")
        }
      } else if rows.isEmpty {
        Text("No rows")
      }
    } placeholder: {
      RowPlaceholders()
    }
  }

  #if os(macOS)
    private func content(_ list: RecordList?, _ rows: [Record]) -> some View {
      VStack(alignment: .leading, spacing: 0) {
        if list == nil || rows.isEmpty || live.error != nil || live.liveError != nil {
          VStack(alignment: .leading) { status(list, rows) }.scenePadding()
        }
        if let list {
          if layout == .pictures, let picture = list.picture {
            ScrollView {
              PictureGrid(records: rows, list: list, picture: picture).scenePadding()
            }
          } else {
            RecordTable(list: list, rows: rows, order: $order, selection: $selection)
          }
          if search.isEmpty, list.totals != nil || !list.notes.isEmpty {
            RecordSummary(list: list).scenePadding()
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .background(Color("bg", bundle: .tokens))
      .toolbar { toolbar(list) }
      .inspector(isPresented: $isInspecting) {
        inspector(list).inspectorColumnWidth(min: 240, ideal: 300, max: 420)
      }
    }

    @ToolbarContentBuilder private func toolbar(_ list: RecordList?) -> some ToolbarContent {
      if list?.choice != nil || chosen != nil {
        ToolbarItem { choice }
        ToolbarSpacer(.fixed)
      }
      if let list, list.picture != nil {
        if layout == .pictures, !list.shape.isRanked {
          ToolbarItem {
            Menu("Sort", systemImage: "arrow.up.arrow.down") {
              sorting(list).pickerStyle(.inline)
            }
            .help("Sort")
          }
        }
        ToolbarItem { layoutPicker.pickerStyle(.segmented) }
        ToolbarSpacer(.fixed)
      }
      ToolbarItem {
        Button("Inspector", systemImage: "sidebar.trailing") { isInspecting.toggle() }
          .help(isInspecting ? "Hide inspector" : "Show inspector")
      }
      .visibilityPriority(.high)
    }

    /// What is known about the selected row, without leaving the table.
    @ViewBuilder private func inspector(_ list: RecordList?) -> some View {
      let selected = list?.rows.filter { selection.contains($0.id) } ?? []
      if let list, selected.count == 1, let record = selected.first {
        if case .page(let page) = list.columns.first.flatMap(record.link) {
          DetailPage(page: page, tables: tables(page), isNarrow: true).id(page)
        } else {
          ScrollView {
            Facts(
              facts: list.columns.compactMap { column in
                record.text(column).map { (column.label, $0, record.link(column)) }
              }
            )
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .scenePadding()
          }
        }
      } else {
        Text(selected.isEmpty ? "No row selected" : "\(selected.count) rows selected")
          .foregroundStyle(Color("fg-muted", bundle: .tokens))
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
  #else
    private func content(_ list: RecordList?, _ rows: [Record]) -> some View {
      Group {
        if layout == .pictures, let list, let picture = list.picture {
          pictures(list, rows, picture)
        } else {
          Page(title) {
            status(list, rows)
            if let list, !rows.isEmpty {
              if list.look == .diary, order.isEmpty {
                RecordDays(list: list, rows: rows)
              } else {
                Section { RecordRows(list: list, rows: rows) }
              }
              // The sums are for the whole list, not for what a search finds.
              if search.isEmpty {
                Section {
                  sums(list)
                } footer: {
                  notes(list)
                }
              }
            }
          }
        }
      }
      .toolbar { toolbar(list) }
    }

    /// Not in a `List`, where the whole grid would be one row.
    private func pictures(_ list: RecordList, _ rows: [Record], _ picture: RecordPicture)
      -> some View
    {
      ScrollView {
        VStack(alignment: .leading) {
          status(list, rows)
          PictureGrid(records: rows, list: list, picture: picture)
          if search.isEmpty {
            sums(list)
            notes(list)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .scenePadding()
      }
      .background(Color("bg", bundle: .tokens))
    }

    private func sums(_ list: RecordList) -> some View {
      ForEach(list.totals?.sums ?? [], id: \.label) {
        LabeledContent($0.label, value: $0.text)
      }
    }

    private func notes(_ list: RecordList) -> some View {
      VStack(alignment: .leading) {
        ForEach(list.notes, id: \.self) { Text($0) }
      }
      .step(.sm)
    }

    /// What changes the list is in the corner.
    @ToolbarContentBuilder private func toolbar(_ list: RecordList?) -> some ToolbarContent {
      if let choice = (live.value ?? nil)?.choice {
        ToolbarItem(placement: .topBarTrailing) {
          Menu(choice.label, systemImage: "line.3.horizontal.decrease") {
            self.choice.pickerStyle(.inline)
          }
        }
      }
      if let list, list.picture != nil || !list.shape.isRanked {
        ToolbarItem(placement: .topBarTrailing) {
          Menu("View options", systemImage: "ellipsis") {
            if list.picture != nil {
              layoutPicker.pickerStyle(.inline).labelsHidden()
            }
            if !list.shape.isRanked {
              sorting(list).pickerStyle(.menu)
            }
          }
        }
      }
    }
  #endif
}

/// Rows before they have arrived.
private struct RowPlaceholders: View {
  @Space(.md) private var gap

  var body: some View {
    VStack(alignment: .leading, spacing: gap) {
      ForEach(0..<12, id: \.self) { _ in
        Row(
          title: "The name of a row", details: [PlacedDetail("What is known about it")],
          amount: "Amount")
      }
    }
    .listRowSeparator(.hidden)
  }
}

#if !os(macOS)
  /// The rows of a list, each leading to its page.
  struct RecordRows: View {
    let list: RecordList
    let rows: [Record]
    /// Where a heading already says the day.
    var isDated = true

    var body: some View {
      ForEach(rows) { record in
        let placed = PlacedRecord(
          record, in: list.columns.filter { isDated || $0.kind != .date }, shape: list.shape)
        Linked(link: list.columns.first.flatMap(record.link)) {
          Row(
            position: list.shape.isRanked ? record.position : nil,
            picture: list.picture.map { Picture(record: record, picture: $0) },
            title: placed.name, details: placed.details, amount: placed.amount,
            share: record.share(in: list.columns),
            pictureHeight: list.look == .diary ? 88 : 56)
        }
        .contextMenu { RecordActions(record: record, list: list) }
        .swipeActions {
          // The system draws the symbol in white.
          SiteActions(record: record, list: list, isBrief: true).tint(.gray)
        }
      }
    }
  }

  /// What happened each day, under the day.
  private struct RecordDays: View {
    let list: RecordList
    let rows: [Record]

    var body: some View {
      ForEach(list.days(rows), id: \.day) { day in
        Section {
          RecordRows(list: list, rows: day.rows, isDated: false)
        } header: {
          Text(day.day).step(.sm, emphasis: true)
            .foregroundStyle(Color("fg", bundle: .tokens))
        }
      }
    }
  }
#endif

#if os(macOS)
  struct RecordTable: View {
    let list: RecordList
    let rows: [Record]

    @Binding var order: [RecordOrder]
    @Binding var selection: Set<Record.ID>

    @Environment(\.openPage) private var openPage
    @Environment(\.openURL) private var openURL

    var body: some View {
      table
        .monospacedDigit()
        .scrollContentBackground(.hidden)
        .alternatingRowBackgrounds(.disabled)
        .contextMenu(forSelectionType: Record.ID.self) { selected in
          ForEach(links(selected), id: \.link) { item in
            switch item.link {
            case .page:
              Button("Open \(item.text)", systemImage: "arrow.forward") { open(item.link) }
            case .site(let address):
              Button("Open \(item.text)", systemImage: "safari") { open(item.link) }
              ShareLink(item: address)
            }
          }
        } primaryAction: { selected in
          if let first = links(selected).first { open(first.link) }
        }
        .copyable(
          rows.filter { selection.contains($0.id) }
            // Columns land in cells when pasted into a spreadsheet.
            .map { record in
              list.columns.map { record.text($0) ?? "" }.joined(separator: "\t")
            }
        )
    }

    /// Where one selected row leads.
    private func links(_ selected: Set<Record.ID>) -> [(text: String, link: RecordLink)] {
      guard selected.count == 1, let record = rows.first(where: { selected.contains($0.id) })
      else { return [] }
      return list.columns.compactMap { column in
        record.link(column).map { (record.text(column) ?? column.label, $0) }
      }
    }

    private func open(_ link: RecordLink) {
      switch link {
      case .page(let page): openPage(page)
      case .site(let address): openURL(address)
      }
    }

    @ViewBuilder private var table: some View {
      if list.shape.isRanked {
        // The order is the answer, so the headings do not change it.
        Table(rows, selection: $selection) {
          TableColumn("Position") { Text($0.position.formatted()).step(.lg) }
            .width(60)
            .alignment(.trailing)
          TableColumnForEach(list.columns) { column in
            TableColumn(column.label) { cell($0, column) }
              .width(min: 60, ideal: width(of: column))
              .alignment(column.kind.isAmount ? .trailing : .leading)
          }
        }
      } else if list.look == .diary, order.isEmpty {
        Table(of: Record.self, selection: $selection, sortOrder: $order) {
          TableColumnForEach(list.columns.filter { $0.kind != .date }) { column in
            TableColumn(column.label, sortUsing: RecordOrder(column: column)) {
              cell($0, column)
            }
            .width(min: 60, ideal: width(of: column))
          }
        } rows: {
          ForEach(list.days(rows), id: \.day) { day in
            Section(day.day) { ForEach(day.rows) { TableRow($0) } }
          }
        }
      } else {
        Table(rows, selection: $selection, sortOrder: $order) {
          TableColumnForEach(list.columns) { column in
            TableColumn(column.label, sortUsing: RecordOrder(column: column)) {
              cell($0, column)
            }
            .width(min: 60, ideal: width(of: column))
            .alignment(column.kind.isAmount ? .trailing : .leading)
          }
        }
      }
    }

    private func cell(_ record: Record, _ column: RecordColumn) -> some View {
      let text = record.text(column) ?? ""
      return HStack {
        if column == list.columns.first, let picture = list.picture {
          Picture(record: record, picture: picture).frame(height: Self.rowHeight(of: list))
        }
        Text(text)
        if column.kind == .percent, let share = record.share(in: [column]) {
          Ring(share: share)
        }
      }
      .frame(height: Self.rowHeight(of: list))
      .help(text)
    }

    /// From the edge of the table to the text in the first column.
    static var inset: CGFloat { 16 }

    private static func rowHeight(of list: RecordList) -> CGFloat {
      list.picture == nil ? 20 : list.look == .diary ? 56 : 36
    }

    /// With the headings and all the rows. A table does not say how tall it is, so
    /// the rows have a height that is known.
    static func height(of list: RecordList) -> CGFloat {
      38 + CGFloat(list.rows.count) * (rowHeight(of: list) + 8)
    }

    private func width(of column: RecordColumn) -> CGFloat {
      column == list.columns.first ? 240 : 110
    }
  }

  struct RecordSummary: View {
    let list: RecordList

    var body: some View {
      VStack(alignment: .leading) {
        Grid(alignment: .leading) {
          ForEach(list.totals?.sums ?? [], id: \.label) { sum in
            GridRow {
              Text(sum.label)
              Text(sum.text).gridColumnAlignment(.trailing)
            }
          }
        }
        .step(.base, emphasis: true)
        .monospacedDigit()
        ForEach(list.notes, id: \.self) { Text($0).step(.sm) }
      }
      .textSelection(.enabled)
    }
  }
#endif
