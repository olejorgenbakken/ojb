import Foundation

/// A list as the database describes it: which columns, in which order, and what
/// kind of value each holds. `src/data/index.ts` answers the same questions for
/// the web, and both are tested against `examples.json`.
public struct RecordList: Decodable, Sendable {
  public let title: String
  public let shape: RecordShape
  /// The proportions of the pictures, or nothing when the list has none.
  public let picture: RecordPicture?
  public let columns: [RecordColumn]
  public let rows: [Record]
  public let totals: RecordTotals?
  public let notes: [String]
  public let choice: RecordChoice?

  /// The form it has of its own.
  public var look: RecordLook? { RecordLook(list: title) }

  /// The rows of each day, in the order they came.
  public func days(_ rows: [Record]) -> [(day: String, rows: [Record])] {
    let column = columns.first { $0.kind == .date }
    var found: [(day: String, rows: [Record])] = []
    for row in rows {
      let day = column.flatMap(row.text) ?? ""
      if found.last?.day == day {
        found[found.count - 1].rows.append(row)
      } else {
        found.append((day, [row]))
      }
    }
    return found
  }
}

/// One thing with a page of its own, and the lists that belong to it.
public struct RecordDetail: Decodable, Sendable {
  public let picture: RecordPicture?
  let columns: [RecordColumn]
  public let row: Record
  public let lists: [RecordList]

  public var name: String { columns.first.flatMap(row.text) ?? "Unknown" }
  public var description: String? { row.plain("description") }

  /// What is known, after the name. Missing values are left out.
  public var facts: [(column: RecordColumn, text: String, link: RecordLink?)] {
    columns.dropFirst().compactMap { column in
      row.text(column).map { (column, $0, row.link(column)) }
    }
  }
}

/// Where a value leads: a page about it, or another site.
public enum RecordLink: Hashable, Sendable {
  case page(RecordPage)
  case site(URL)

  /// Nothing for an address that is neither, so no other becomes a link.
  public init?(_ text: String) {
    if text.hasPrefix("https://"), let url = URL(string: text) {
      self = .site(url)
    } else if let page = text.wholeMatch(of: /([a-z_]+)\/([0-9a-f-]+)/) {
      self = .page(RecordPage(type: String(page.1), id: String(page.2)))
    } else {
      return nil
    }
  }
}

public struct RecordPage: Hashable, Sendable {
  public let type: String
  public let id: String
}

public struct RecordTotals: Decodable, Sendable {
  let columns: [RecordColumn]
  /// One row, with a sum in each column.
  let rows: [Record]

  /// The name of each sum and what it is.
  public var sums: [(label: String, text: String)] {
    columns.map { ($0.label, rows.first?.text($0) ?? "") }
  }
}

/// What the reader can choose between, and what is chosen.
public struct RecordChoice: Decodable, Sendable {
  public struct Option: Decodable, Hashable, Sendable {
    public let value: String
    public let label: String
  }

  public let label: String
  public let value: String
  public let options: [Option]
}

public struct RecordColumn: Decodable, Hashable, Identifiable, Sendable {
  public let name: String
  public let label: String
  public let kind: RecordKind

  public var id: String { name }
}

public struct Record: Decodable, Identifiable, Sendable {
  enum Value: Decodable, Equatable, Sendable {
    case missing
    case text(String)
    case number(Decimal)
    /// Several values are only ever pictures.
    case texts([String])

    init(from decoder: any Decoder) throws {
      let container = try decoder.singleValueContainer()
      if container.decodeNil() {
        self = .missing
      } else if let number = try? container.decode(Decimal.self) {
        self = .number(number)
      } else if let texts = try? container.decode([String].self) {
        self = .texts(texts)
      } else {
        self = .text(try container.decode(String.self))
      }
    }
  }

  private let values: [String: Value]

  public init(from decoder: any Decoder) throws {
    values = try decoder.singleValueContainer().decode([String: Value].self)
    guard case .number = values["position"] else {
      throw DecodingError.valueNotFound(
        Int.self, .init(codingPath: decoder.codingPath, debugDescription: "position"))
    }
  }

  init(values: [String: Value]) {
    self.values = values
  }

  public var position: Int {
    guard case .number(let position) = values["position"] else { return 0 }
    return NSDecimalNumber(decimal: position).intValue
  }

  public var id: Int { position }

  /// Nothing when the value is missing.
  public func text(_ column: RecordColumn) -> String? {
    format(value(column), column.kind)
  }

  public func link(_ column: RecordColumn) -> RecordLink? {
    plain("\(column.name)_link").flatMap(RecordLink.init)
  }

  public func image(_ picture: RecordPicture?) -> URL? {
    picture.flatMap { plain("\($0.rawValue)_image") }
      .flatMap { $0.hasPrefix("https://") ? URL(string: $0) : nil }
  }

  /// The pictures of what a row stands for, when it stands for several things.
  public var images: [URL] {
    guard case .texts(let addresses) = values["images"] else { return [] }
    return addresses.filter { $0.hasPrefix("https://") }.compactMap(URL.init(string:))
  }

  /// A wide picture without a name in it, for the top of a page.
  public var backdrop: URL? {
    plain("backdrop_link").flatMap { $0.hasPrefix("https://") ? URL(string: $0) : nil }
  }

  /// Where what a row counts is found, as `music/artists`.
  public var sectionPath: String? { plain("section_link") }

  /// How much of the whole a row has, from 0 to 100, drawn as a ring.
  public func share(in columns: [RecordColumn]) -> Double? {
    guard let column = columns.first(where: { $0.kind == .percent }),
      case .number(let share) = value(column)
    else { return nil }
    return NSDecimalNumber(decimal: share).doubleValue
  }

  fileprivate func plain(_ name: String) -> String? {
    guard case .text(let text) = values[name] else { return nil }
    return text
  }

  public func matches(_ search: String, in columns: [RecordColumn]) -> Bool {
    let wanted = fold(search.trimmingCharacters(in: .whitespacesAndNewlines))
    return wanted.isEmpty
      || columns.contains { text($0).map { fold($0).contains(wanted) } ?? false }
  }

  fileprivate func value(_ column: RecordColumn) -> Value {
    values[column.name] ?? .missing
  }
}

func format(_ value: Record.Value, _ kind: RecordKind) -> String? {
  switch (value, kind) {
  case (.missing, _), (.texts, _):
    nil
  case (.text(let text), .date):
    (try? Date(text, strategy: .iso8601.year().month().day())).map {
      $0.formatted(
        Date.FormatStyle(locale: Locale(identifier: "en_GB"), timeZone: .gmt)
          .day().month(.wide).year())
    } ?? text
  case (.text(let text), _):
    text
  case (.number(let number), .text), (.number(let number), .date):
    number.formatted(.number.grouping(.never))
  case (.number(let number), .number):
    number.formatted(
      .number.precision(.fractionLength(0...kind.decimals))
        .rounded(rule: .toNearestOrAwayFromZero).locale(norwegian))
  case (.number(let number), .percent):
    (number / 100).formatted(
      .percent.precision(.fractionLength(0...kind.decimals))
        .rounded(rule: .toNearestOrAwayFromZero).locale(norwegian))
  case (.number(let number), .money):
    number.formatted(
      .currency(code: "NOK").precision(.fractionLength(0...kind.decimals))
        .rounded(rule: .toNearestOrAwayFromZero).locale(norwegian))
  }
}

private let norwegian = Locale(identifier: "nb_NO")

/// Without case and accents, and with every space the same.
private func fold(_ text: String) -> String {
  text.decomposedStringWithCompatibilityMapping
    .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
}

/// One thing said about a row.
public struct PlacedDetail: Equatable, Sendable {
  /// Empty when the icon says it all.
  public let text: String
  /// Instead of the label.
  public let icon: RecordIcon?
  /// With the label, for when the icon is not seen.
  public let spoken: String

  public init(_ text: String) {
    (self.text, icon, spoken) = (text, nil, text)
  }

  /// An icon or the label is in front of a value that says too little alone.
  init?(_ record: Record, _ column: RecordColumn) {
    guard let value = record.text(column) else { return nil }
    if let mark = RecordIcon(column: column.name, value: value) {
      (text, icon, spoken) = ("", mark, value)
      return
    }
    guard column.kind.needsLabel else {
      (text, icon, spoken) = (value, nil, value)
      return
    }
    let mark = ColumnMark(column: column.name)
    let measured = mark?.unit.map { "\(value)\u{A0}\($0)" } ?? value
    spoken = "\(column.label.lowercased()) \(measured)"
    icon = mark?.icon
    text = mark == nil ? spoken : measured
  }
}

/// A row where there is no room for columns.
public struct PlacedRecord: Equatable, Sendable {
  public let name: String
  public let details: [PlacedDetail]
  public let amount: String?
  /// The one thing said under a picture.
  public let caption: PlacedDetail?

  public init(_ record: Record, in columns: [RecordColumn], shape: RecordShape) {
    let last = columns.count > 1 ? columns.last : nil
    let amount = last.flatMap { $0.kind.hasUnit || shape.isRanked ? $0 : nil }
    self.name = columns.first.flatMap(record.text) ?? "Unknown"
    let details = columns.dropFirst().filter { $0 != amount }
      .compactMap { PlacedDetail(record, $0) }
    // An icon in the middle would break up the sentence.
    self.details = details.filter { $0.icon == nil } + details.filter { $0.icon != nil }
    self.amount = amount.flatMap(record.text)
    self.caption = columns.dropFirst().lazy.compactMap { PlacedDetail(record, $0) }.first
  }
}

/// Orders rows by one column. Missing values are last in both directions.
public struct RecordOrder: SortComparator, Sendable {
  public let column: RecordColumn
  public var order: SortOrder

  public init(column: RecordColumn, order: SortOrder = .forward) {
    (self.column, self.order) = (column, order)
  }

  public func compare(_ first: Record, _ second: Record) -> ComparisonResult {
    let result: ComparisonResult
    switch (first.value(column), second.value(column)) {
    case (.missing, .missing): return .orderedSame
    case (.missing, _): return .orderedDescending
    case (_, .missing): return .orderedAscending
    case (.number(let first), .number(let second)):
      result = ComparableComparator<Decimal>().compare(first, second)
    case (.text(let first), .text(let second)):
      result = first.compare(
        second, options: [.numeric, .caseInsensitive], locale: norwegian)
    case (.texts, _), (_, .texts): return .orderedSame
    case (.number, .text): result = .orderedAscending
    case (.text, .number): result = .orderedDescending
    }
    return switch (order, result) {
    case (.reverse, .orderedAscending): .orderedDescending
    case (.reverse, .orderedDescending): .orderedAscending
    default: result
    }
  }
}
