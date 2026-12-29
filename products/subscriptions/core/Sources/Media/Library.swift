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
  private let watched: [Work.ID: Set<Day>]
  private let wantedAtService: Set<Work.ID>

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
    watched = viewings.reduce(into: [:]) { days, viewing in
      if let day = viewing.day { days[viewing.work, default: []].insert(day) }
    }
    wantedAtService = Set(
      facts.filter { $0.event == .wanted && $0.source != .person }
        .map { same[$0.work] ?? $0.work })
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
    guard let id = known(work)?.id else { return [] }
    return diary.pages.flatMap { page in
      (page.entries + page.moreSeries).filter { $0.work == id }.map { (page.day, $0) }
    }
  }

  /// If it was watched that day already, so that adding it means once more.
  public func wasWatched(_ work: Work, on day: Day) -> Bool {
    known(work).map { watched[$0.id]?.contains(day) ?? false } ?? false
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
