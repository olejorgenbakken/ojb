public import Foundation

/// Everything the person has, joined for the pages. It is made anew when something is changed, away
/// from the main thread.
public struct Library: Sendable {
  /// The last changed first.
  public let titles: [Title]
  /// What Wikidata says, for everybody.
  let openFacts: OpenFacts
  private let places: [Work.ID: Int]
  private let same: [Work.ID: Work.ID]
  private let numbers: [Work.Number: Work.ID]
  private let facts: [Work.ID: [Fact]]

  /// What is saved and taken away when the person says something.
  public struct Change: Equatable, Sendable {
    public var works: [Work] = []
    public var facts: [Fact] = []
    public var gone: Set<Fact.ID> = []
  }

  public init(facts: [Fact], works: [Work], openFacts: OpenFacts = .none) {
    self.openFacts = openFacts
    let same = Work.same(in: works)
    let facts = Dictionary(grouping: facts) { same[$0.work] ?? $0.work }
    var joined: [Work.ID: Work] = [:]
    var numbers: [Work.Number: Work.ID] = [:]
    for work in works {
      let id = same[work.id] ?? work.id
      for number in work.places { numbers[number] = id }
      var one = joined[id] ?? Work(id: id, kind: work.kind)
      one.title = one.title ?? work.title
      one.year = one.year ?? work.year
      one.numbers.merge(work.numbers) { known, _ in known }
      joined[id] = one
    }
    let newest = facts.mapValues { $0.map(\.changed).max() ?? .distantPast }
    titles = joined.values
      .sorted { one, other in
        let dates = (newest[one.id] ?? .distantPast, newest[other.id] ?? .distantPast)
        if dates.0 != dates.1 { return dates.0 > dates.1 }
        return (one.title ?? "", one.id) < (other.title ?? "", other.id)
      }
      .map { Title($0, facts[$0.id] ?? []) }
    places = Dictionary(uniqueKeysWithValues: titles.enumerated().map { ($1.id, $0) })
    self.same = same
    self.numbers = numbers
    self.facts = facts
  }

  public subscript(id: Work.ID) -> Title? { places[same[id] ?? id].map { titles[$0] } }

  /// The same thing in the library when it is there, so that one that is found in a search is known.
  public func known(_ work: Work) -> Title? {
    self[work.id] ?? work.places.lazy.compactMap { numbers[$0] }.first.flatMap { self[$0] }
  }

  /// Nothing to show. An opinion can be kept about a title that is on no page.
  public var isEmpty: Bool {
    !titles.contains { $0.isSeen || $0.isSavedForLater || $0.isNotInterested }
  }

  public var seenCount: Int { titles.count(where: \.isSeen) }

  /// What the second step asks about: seen, and not asked about before.
  public var unanswered: [Title] { titles.filter { $0.isSeen && $0.opinion == nil } }

  public func marking(_ work: Work, seen isSeen: Bool, now: Date) -> Change {
    // What was said of it stays, so that a slip does not cost an answer, and so does how many times it is seen.
    say(isSeen ? .seen(times: known(work)?.times ?? 1) : .notSeen, of: work, now: now)
  }

  public func saving(_ work: Work, forLater isSaved: Bool, now: Date) -> Change {
    say(isSaved ? .wanted : .notWanted, of: work, now: now)
  }

  public func refusing(_ work: Work, _ isRefused: Bool, now: Date) -> Change {
    say(isRefused ? .notInterested : .notWanted, of: work, now: now)
  }

  /// - Parameter opinion: nothing to take the answer back, so that it is asked again.
  public func answering(_ opinion: Fact.Opinion?, about work: Work, now: Date) -> Change {
    if let opinion { return say(.answered(opinion), of: work, now: now) }
    return Change(gone: Set(mine("answered", about: known(work)?.id ?? work.id).map(\.id)))
  }

  private func say(_ event: Fact.Event, of work: Work, now: Date) -> Change {
    let known = known(work)
    let id = known?.id ?? work.id
    let before = mine(event.name, about: id)
    // A tap that is taken back leaves nothing, unless a service says something else.
    let isNo = event == .notSeen || event == .notWanted
    let isAtService = facts[id, default: []].contains {
      $0.source != .person && $0.event.name == event.name
    }
    if isNo, !isAtService { return Change(gone: Set(before.map(\.id))) }
    let fact = Fact(event, id, source: .person, changed: now)
    return Change(
      works: known == nil ? [work] : [], facts: [fact],
      gone: Set(before.map(\.id)).subtracting([fact.id]))
  }

  private func mine(_ name: String, about work: Work.ID) -> [Fact] {
    facts[work, default: []].filter { $0.source == .person && $0.event.name == name }
  }

  /// Everything, in a file the person can read.
  ///
  /// - Parameter following: what suggestions follow.
  public func export(_ following: Following) throws -> Data {
    struct File: Encodable {
      let suggestions: Following
      let titles: [Line]
    }
    struct Line: Encodable {
      let kind: Work.Kind
      let title: String?
      let year: Int?
      let numbers: [Service: String]
      let isSeen: Bool
      let times: Int?
      let isSavedForLater: Bool
      let isNotInterested: Bool
      let rating: Double?
      let opinion: Fact.Opinion?
      /// From before it was marked as not seen.
      let keptOpinion: Fact.Opinion?
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let lines =
      titles.map {
        Line(
          kind: $0.work.kind, title: $0.work.title, year: $0.work.year, numbers: $0.work.numbers,
          isSeen: $0.isSeen, times: $0.times, isSavedForLater: $0.isSavedForLater,
          isNotInterested: $0.isNotInterested, rating: $0.rating, opinion: $0.opinion,
          keptOpinion: $0.keptOpinion)
      }
    return try encoder.encode(File(suggestions: following, titles: lines))
  }
}
