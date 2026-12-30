public import Foundation

/// What Wikidata says about films and series, from one file that is the same for everybody. It is
/// fetched whole, so that nobody is told which titles a person has. Made by
/// `products/subscriptions/open-data/titles.py`.
public struct OpenFacts: Sendable {
  public enum Kind: String, Sendable {
    /// Where it is set.
    case place
    /// What it is about.
    case subject
    /// What it is based on.
    case source
    case award
    /// When it is set.
    case period
    case studio
  }

  public struct Value: Hashable, Identifiable, Sendable {
    /// The number at Wikidata. It is the same in the next file, and the name may not be.
    public let id: Int
    public let name: String
    /// The official page of a studio.
    public let site: URL?
  }

  /// Nothing for a kind that this version of the app does not know.
  private let kinds: [Kind?]
  private let values: [Value]
  private let titles: [String: [[Int]]]

  public init(_ file: Data) throws {
    let file = try JSONDecoder().decode(File.self, from: file)
    kinds = file.facts.map(Kind.init)
    values = file.values.map(\.value)
    // The same number is never both a film and a series at IMDb.
    titles = file.films.merging(file.series) { film, _ in film }
  }

  /// Empty when the title has no number at IMDb, or is not in the file.
  public func values(of work: Work) -> [Kind: [Value]] {
    guard let number = work.numbers[.imdb], let row = titles[number] else { return [:] }
    var found: [Kind: [Value]] = [:]
    for (kind, places) in zip(kinds, row) {
      guard let kind, !places.isEmpty else { continue }
      found[kind] = places.filter(values.indices.contains).map { values[$0] }
    }
    return found
  }

  private struct File: Decodable {
    let facts: [String]
    let values: [Line]
    let films: [String: [[Int]]]
    let series: [String: [[Int]]]
  }

  /// `[60, "New York City"]`, with an address after it for some studios.
  private struct Line: Decodable {
    let value: Value

    init(from decoder: any Decoder) throws {
      var line = try decoder.unkeyedContainer()
      let id = try line.decode(Int.self)
      let name = try line.decode(String.self)
      // Anybody can write in Wikidata, so only a page on the web is opened.
      let site = try line.decodeIfPresent(String.self).flatMap(URL.init(string:))
      let isPage = ["http", "https"].contains(site?.scheme?.lowercased())
      value = Value(id: id, name: name, site: isPage ? site : nil)
    }
  }
}
