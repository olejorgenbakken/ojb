import OJBTokens
import Supabase
import SwiftUI

nonisolated private struct ListRequest: Encodable {
  let section: String
  let list: String
  let chosen: String?

  enum CodingKeys: String, CodingKey {
    case section = "section_slug"
    case list = "list_title"
    case chosen
  }
}

/// One list in a section, whichever it is. A Mac has room for the columns and
/// gets a table. An iPhone gets a row with the same values.
struct RecordsPage: View {
  let section: ListSection
  let title: String

  @State private var live = Live<RecordList?>()
  /// Nothing until the reader chooses, and the database then answers with its own.
  @State private var chosen: String?
  @State private var search = ""
  @FocusState private var isSearching: Bool

  private struct Source: Hashable {
    let section: ListSection
    let chosen: String?
  }

  var body: some View {
    // An answer to an earlier choice is not shown under the new one.
    let list = (live.value ?? nil).flatMap {
      chosen == nil || chosen == $0.choice?.value ? $0 : nil
    }
    let rows = list?.rows.filter { $0.matches(search, in: list?.columns ?? []) } ?? []

    content(list, rows)
      .navigationTitle(title)
      .navigationSubtitle(count(rows, of: list))
      .searchable(text: $search)
      .searchFocused($isSearching)
      .focusedSceneValue(\.find) { isSearching = true }
      .task(id: Source(section: section, chosen: chosen)) {
        await live.follow(section.tables) { [chosen] in
          try await read(title) {
            try await supabase.rpc(
              "read_list",
              params: ListRequest(section: section.slug, list: title, chosen: chosen)
            )
            .execute().value
          }
        }
      }
  }

  private func count(_ rows: [Record], of list: RecordList?) -> String {
    guard let list else { return "" }
    return search.isEmpty ? "\(rows.count) rows" : "\(rows.count) of \(list.rows.count) rows"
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

  @ViewBuilder private func status(_ list: RecordList?, _ rows: [Record]) -> some View {
    Fetched(live, "rows") { _ in
      if list == nil, live.value ?? nil != nil {
        if live.error == nil { Text("Fetched 0 rows") }
      } else if rows.isEmpty {
        Text("No rows")
      }
    }
  }

  #if os(macOS)
    private func content(_ list: RecordList?, _ rows: [Record]) -> some View {
      VStack(alignment: .leading, spacing: 0) {
        if list == nil || rows.isEmpty || live.error != nil || live.liveError != nil {
          VStack(alignment: .leading) { status(list, rows) }.scenePadding()
        }
        if let list {
          RecordTable(list: list, rows: rows)
          if search.isEmpty, list.totals != nil || !list.notes.isEmpty {
            RecordSummary(list: list).scenePadding()
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .background(Color("bg", bundle: .tokens))
      .toolbar { ToolbarItem { choice } }
    }
  #else
    private func content(_ list: RecordList?, _ rows: [Record]) -> some View {
      Page(title) {
        choice
        status(list, rows)
        if let list, !rows.isEmpty {
          Section {
            ForEach(rows) { record in
              let placed = PlacedRecord(record, in: list.columns, shape: list.shape)
              Row(
                position: list.shape.isRanked ? record.position : nil,
                title: placed.name, details: placed.details, amount: placed.amount)
            }
          }
          // The sums are for the whole list, not for what a search finds.
          if search.isEmpty {
            Section {
              ForEach(list.totals?.sums ?? [], id: \.label) {
                LabeledContent($0.label, value: $0.text)
              }
            } footer: {
              VStack(alignment: .leading) {
                ForEach(list.notes, id: \.self) { Text($0) }
              }
              .step(.sm)
            }
          }
        }
      }
    }
  #endif
}

#if os(macOS)
  private struct RecordTable: View {
    let list: RecordList
    let rows: [Record]

    @State private var order: [RecordOrder] = []
    @State private var selection: Set<Record.ID> = []

    var body: some View {
      let sorted = order.isEmpty ? rows : rows.sorted(using: order)
      table(sorted)
        .monospacedDigit()
        .scrollContentBackground(.hidden)
        .copyable(
          sorted.filter { selection.contains($0.id) }
            // Columns land in cells when pasted into a spreadsheet.
            .map { record in
              list.columns.map { record.text($0) ?? "" }.joined(separator: "\t")
            }
        )
    }

    @ViewBuilder private func table(_ sorted: [Record]) -> some View {
      if list.shape.isRanked {
        // The order is the answer, so the headings do not change it.
        Table(sorted, selection: $selection) {
          TableColumn("Position") { Text($0.position.formatted()) }
            .width(60)
            .alignment(.trailing)
          TableColumnForEach(list.columns) { column in
            TableColumn(column.label) { cell($0, column) }
              .width(min: 60, ideal: width(of: column))
              .alignment(column.kind.isAmount ? .trailing : .leading)
          }
        }
      } else {
        Table(sorted, selection: $selection, sortOrder: $order) {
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
      return Text(text).help(text)
    }

    private func width(of column: RecordColumn) -> CGFloat {
      column == list.columns.first ? 240 : 110
    }
  }

  private struct RecordSummary: View {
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
