public import Foundation

/// What Wikidata says about films and series, from a file in the app that is the same for everybody.
/// So nobody is told which titles a person has. Made by `products/subscriptions/open-data/titles.py`.
public struct OpenFacts: Sendable {
  public static let none = OpenFacts()

  /// All there is to follow, the ones with most titles first.
  public private(set) var leads: [Lead] = []
  /// How many titles there are.
  private(set) var count = 0
  private var parts: [String: [Lead]] = [:]
  private var films: [Lead.ID: [String]] = [:]
  private var series: [Lead.ID: [String]] = [:]
  private var sites: [String: String] = [:]

  private init() {}

  public init(_ file: Data) throws {
    let file = try JSONDecoder().decode(File.self, from: file)
    // One that this version of the app does not know is left out.
    let kinds = file.facts.map { name in
      Lead.Kind(rawValue: name).flatMap { Lead.openKinds.contains($0) ? $0 : nil }
    }
    let known = file.values.map { value in kinds.map { $0.map { Lead($0, value, value) } } }
    func read(_ rows: [Row]) -> [Lead.ID: [String]] {
      var titles: [Lead.ID: [String]] = [:]
      for row in rows {
        for (fact, places) in zip(kinds.indices, row.places) {
          for place in places where known.indices.contains(place) {
            guard let lead = known[place][fact] else { continue }
            parts[row.number, default: []].append(lead)
            titles[lead.id, default: []].append(row.number)
          }
        }
      }
      return titles
    }
    films = read(file.films)
    series = read(file.series)
    count = parts.count
    leads = known.joined().compactMap(\.self).filter {
      films[$0.id] != nil || series[$0.id] != nil
    }
    sites = Dictionary(file.sites.map { ($0.key.lowercased(), $0.value) }) { one, other in
      min(one, other)
    }
  }

  /// Where it is set, what it is about and the rest. Empty when the title has no number at IMDb, or is
  /// not in the file.
  public func leads(of work: Work) -> [Lead] {
    work.numbers[.imdb].flatMap { parts[$0] } ?? []
  }

  /// The numbers at IMDb, the most widespread first.
  func titles(of lead: Lead, _ kind: Work.Kind) -> [String] {
    (kind == .series ? series : films)[lead.id] ?? []
  }

  /// The official page of a studio. Trakt has none.
  public func page(ofStudio name: String) -> Trakt.Link? {
    sites[name.lowercased()].flatMap { Trakt.official($0, ["http", "https"]) }
  }

  private struct File: Decodable {
    let facts: [String]
    let values: [String]
    let sites: [String: String]
    let films: [Row]
    let series: [Row]
  }

  /// `["tt0000001",[0,4],[],[2]]`, with a list for each fact until there are no more.
  private struct Row: Decodable {
    let number: String
    var places: [[Int]] = []

    init(from decoder: any Decoder) throws {
      var row = try decoder.unkeyedContainer()
      number = try row.decode(String.self)
      while !row.isAtEnd { places.append(try row.decode([Int].self)) }
    }
  }
}

extension Library {
  func known(imdb number: String, _ kind: Work.Kind) -> Title? {
    known(Work(id: "", kind: kind, numbers: [.imdb: number]))
  }

  /// The titles of something from the file, for its page. What is in the library is there at once, and
  /// the rest is numbers at IMDb that Trakt must be asked about.
  public func titles(of lead: Lead) -> (known: [Trakt.Listed], rest: [String]) {
    var (known, rest) = ([Trakt.Listed](), [[String]]())
    for kind in [Work.Kind.film, .series] {
      rest.append(
        openFacts.titles(of: lead, kind).filter { number in
          guard let title = self.known(imdb: number, kind) else { return true }
          known.append(Trakt.Listed(work: title.work))
          return false
        })
    }
    return (known, Self.byTurns(rest))
  }
}

extension Lead {
  /// Those that come from the file and not from Trakt.
  public static let openKinds = storyKinds.union([.award])
  public static let storyKinds: Set<Kind> = [.place, .subject, .source, .period]
}
