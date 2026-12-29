public import Foundation

/// Everything the person has, joined and counted for the pages. It is made anew when something is
/// added, away from the main thread.
public struct Library: Sendable {
  public let diary: Diary
  public let shelves: Shelves
  private let works: [Work.ID: Work]
  private let same: [Work.ID: Work.ID]
  private let numbers: [Work.Number: Work.ID]
  private let names: [Name: Work.ID]
  /// The last one first.
  private let viewings: [Work.ID: [Viewing]]
  private let wantedAtService: Set<Work.ID>
  private let ratings: [Work.ID: Fact]

  /// What tells one that is typed in from another, since no service has given it a number.
  private struct Name: Hashable {
    let kind: Work.Kind, name: String

    init?(_ work: Work) {
      guard let title = work.title, work.places.isEmpty, work.year == nil else { return nil }
      kind = work.kind
      name = title.lowercased()
    }
  }

  public init(facts: [Fact], works: [Work], today: Day, calendar: Calendar) {
    let same = Work.same(in: works)
    let viewings = Viewing.all(from: facts, of: works)
    diary = Diary(
      facts: facts, works: works, viewings: viewings, same: same, today: today, calendar: calendar)
    shelves = Shelves(facts: facts, works: works)
    self.same = same
    self.viewings = Dictionary(grouping: viewings, by: \.work)
    wantedAtService = Set(
      facts.filter { $0.event == .wanted && $0.source != .person }
        .map { same[$0.work] ?? $0.work })
    ratings = facts.reduce(into: [:]) { ratings, fact in
      guard case .rated = fact.event else { return }
      let work = same[fact.work] ?? fact.work
      if let known = ratings[work], (known.time ?? known.added) > (fact.time ?? fact.added) {
        return
      }
      ratings[work] = fact
    }
    var joined: [Work.ID: Work] = [:]
    var numbers: [Work.Number: Work.ID] = [:]
    for work in works {
      let id = same[work.id] ?? work.id
      for number in work.places { numbers[number] = id }
      var one =
        joined[id]
        ?? Work(
          id: id, kind: work.kind,
          episode: work.episode.map {
            Work.Episode(series: same[$0.series] ?? $0.series, season: $0.season, number: $0.number)
          })
      one.title = one.title ?? work.title
      one.year = one.year ?? work.year
      one.numbers.merge(work.numbers) { known, _ in known }
      joined[id] = one
    }
    self.works = joined
    self.numbers = numbers
    names = Dictionary(joined.values.compactMap { work in Name(work).map { ($0, work.id) } }) {
      min($0, $1)
    }
  }

  public subscript(id: Work.ID) -> Work? { works[same[id] ?? id] }

  /// The same thing in the library when it is there, so that one that is found in a search is known.
  public func known(_ work: Work) -> Work? {
    self[work.id]
      ?? (work.places.lazy.compactMap { numbers[$0] }.first ?? Name(work).flatMap { names[$0] })
      .flatMap { works[$0] }
  }

  public func isSavedForLater(_ work: Work) -> Bool {
    known(work).map { shelves.savedForLater.contains($0.id) } ?? false
  }

  /// Taking one of these away does not take it away at the service.
  public func isWantedAtService(_ work: Work) -> Bool {
    known(work).map { wantedAtService.contains($0.id) } ?? false
  }

  /// The lines in the diary for one title, the last one first.
  public func lines(of work: Work) -> [(day: Day, entry: Diary.Entry)] {
    guard let known = known(work) else { return [] }
    let id = known.id
    // In the diary an episode is a part of the line of its series.
    if known.kind == .episode {
      return viewings[id, default: []].enumerated().compactMap { number, viewing in
        viewing.day.map { ($0, Diary.Entry(viewing, on: $0, number: number)) }
      }
    }
    return diary.pages.flatMap { page in
      (page.entries + page.moreSeries).filter { $0.work == id }.map { (page.day, $0) }
    }
  }

  /// How many times it was watched on a day nobody knows.
  public func undated(_ work: Work) -> Int {
    guard let known = known(work) else { return 0 }
    if known.kind == .episode {
      return viewings[known.id, default: []].filter { $0.day == nil }.count
    }
    return diary.undated[known.id] ?? 0
  }

  /// What it was given last, out of ten.
  public func rating(of work: Work) -> Double? {
    guard case .rated(let rating) = known(work).flatMap({ ratings[$0.id] })?.event else {
      return nil
    }
    return rating
  }

  /// The one after the last episode that is watched, or the first.
  public func nextEpisode(of series: Work) -> (season: Int, number: Int) {
    let series = known(series)?.id
    let last = works.values.filter { viewings[$0.id] != nil }.compactMap(\.episode)
      .filter { $0.series == series }.max { ($0.season, $0.number) < ($1.season, $1.number) }
    return last.map { ($0.season, $0.number + 1) } ?? (1, 1)
  }

  /// If it was watched that day already, so that adding it means once more.
  public func wasWatched(_ work: Work, on day: Day) -> Bool {
    known(work).map { viewings[$0.id, default: []].contains { $0.day == day } } ?? false
  }

  /// If the episode is not known, it is the one the person says.
  public func episode(_ number: Int, season: Int, of series: Work) -> Work {
    let series = known(series) ?? series
    let place = Work.Episode(series: series.id, season: season, number: number)
    return works.values.first { $0.episode == place }
      ?? Work(id: "\(series.id) \(season) \(number)", kind: .episode, episode: place)
  }

  /// What is saved when the person adds something by hand: the works that are new, and the fact.
  public func adding(
    _ event: Fact.Event, to work: Work, series: Work? = nil, on day: Day, now: Date
  ) -> (works: [Work], fact: Fact) {
    var event = event
    if case .watched = event { event = .watched(again: wasWatched(work, on: day)) }
    let fact = Fact(
      id: UUID().uuidString, work: known(work)?.id ?? work.id, event: event, day: day,
      source: .person, added: now)
    return ([series, work].compactMap { $0 }.filter { known($0) == nil }, fact)
  }
}
