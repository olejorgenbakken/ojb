import Foundation
import Testing

@testable import OJBTokens

/// The examples the web is tested against too.
private struct Examples: Decodable {
  struct Format: Decodable {
    let kind: RecordKind
    let value: Record.Value?
    let text: String
  }
  struct Place: Decodable {
    let shape: RecordShape
    let columns: [RecordColumn]
    let row: Record
    let name: String
    let details: String
    let amount: String
  }
  struct Sort: Decodable {
    let kind: RecordKind
    let values: [Record.Value?]
    let ascending: [Record.Value?]
    let descending: [Record.Value?]
  }
  struct Search: Decodable {
    let kind: RecordKind
    let value: Record.Value?
    let text: String
    let found: Bool
  }

  let format: [Format]
  let place: [Place]
  let sort: [Sort]
  let search: [Search]

  static let all: Examples = {
    let file = URL(filePath: #filePath).appending(path: "../../../../src/data/examples.json")
      .standardizedFileURL
    do {
      return try JSONDecoder().decode(Examples.self, from: Data(contentsOf: file))
    } catch {
      preconditionFailure("examples.json cannot be used: \(error)")
    }
  }()
}

/// The formatters put no-break spaces between digits.
private func plain(_ text: String?) -> String {
  (text ?? "").replacing(/\s/, with: " ")
}

private func record(_ value: Record.Value?, at position: Int = 1) -> Record {
  Record(values: ["position": .number(Decimal(position)), "it": value ?? .missing])
}

@Test func aValueBecomesTheSameTextOnEveryPlatform() {
  for example in Examples.all.format {
    #expect(plain(format(example.value ?? .missing, example.kind)) == example.text)
  }
}

@Test func aRowIsPlacedTheSameWayOnEveryPlatform() {
  for example in Examples.all.place {
    let placed = PlacedRecord(example.row, in: example.columns, shape: example.shape)
    #expect(placed.name == example.name)
    #expect(plain(placed.details) == example.details)
    #expect(plain(placed.amount) == example.amount)
  }
}

@Test func rowsAreSortedTheSameWayOnEveryPlatform() {
  for example in Examples.all.sort {
    let column = RecordColumn(name: "it", label: "It", kind: example.kind)
    let rows = example.values.enumerated().map { record($0.element, at: $0.offset + 1) }
    for (order, expected) in [
      (SortOrder.forward, example.ascending), (.reverse, example.descending),
    ] {
      let sorted = rows.sorted(using: RecordOrder(column: column, order: order))
      #expect(
        sorted.map { example.values[$0.position - 1] ?? .missing }
          == expected.map { $0 ?? .missing })
    }
  }
}

@Test func aSearchFindsTheSameRowsOnEveryPlatform() {
  for example in Examples.all.search {
    let column = RecordColumn(name: "it", label: "It", kind: example.kind)
    #expect(record(example.value).matches(example.text, in: [column]) == example.found)
  }
}
