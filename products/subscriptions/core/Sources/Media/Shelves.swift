import Foundation

/// What stands in Library. The last watched, played or saved is first on each shelf.
public struct Shelves: Equatable, Sendable {
  public let films: [Work.ID], series: [Work.ID], games: [Work.ID]
  public let savedForLater: [Work.ID]

  public init(facts: [Fact], works: [Work]) {
    let same = Work.same(in: works)
    func only(_ id: Work.ID) -> Work.ID { same[id] ?? id }
    let kinds = Dictionary(works.map { (only($0.id), $0.kind) }) { one, _ in one }
    let series = Dictionary(
      works.compactMap { work in work.episode.map { (only(work.id), only($0.series)) } }
    ) { one, _ in one }

    var last: [Work.ID: Fact] = [:]
    // An episode can be saved for later by itself.
    var lastEpisode: [Work.ID: Fact] = [:]
    var wanted: [Work.ID: Fact] = [:]
    var chosen: [Work.ID: Fact] = [:]
    for fact in facts {
      let work = only(fact.work)
      switch fact.event {
      case .watched, .played:
        let title = series[work] ?? work
        last[title] = [last[title], fact].compactMap { $0 }.max { $0.isBefore($1) }
        if title != work {
          lastEpisode[work] = [lastEpisode[work], fact].compactMap { $0 }
            .max { $0.isBefore($1) }
        }
      case .wanted, .unwanted:
        if fact.source == .person {
          chosen[work] = [chosen[work], fact].compactMap { $0 }
            .max { ($0.added, $0.id) < ($1.added, $1.id) }
        }
        if fact.event == .wanted {
          wanted[work] = [wanted[work], fact].compactMap { $0 }.max { $0.isBefore($1) }
        }
      case .heard, .rated, .answered: break
      }
    }

    func sorted(_ facts: [Work.ID: Fact]) -> [Work.ID] {
      facts.sorted { one, other in
        if one.value.isBefore(other.value) { return false }
        if other.value.isBefore(one.value) { return true }
        return one.key < other.key
      }
      .map(\.key)
    }
    let titles = sorted(last)
    films = titles.filter { kinds[$0] == .film }
    self.series = titles.filter { kinds[$0] == .series }
    games = titles.filter { kinds[$0] == .game }
    savedForLater = sorted(
      wanted.filter { work, fact in
        // What the person said last counts, whatever a service says.
        if chosen[work]?.event == .unwanted { return false }
        // One that is watched after it was saved is done.
        guard let watched = last[work] ?? lastEpisode[work], let day = watched.day,
          let saved = fact.day
        else { return true }
        if day != saved { return day < saved }
        if let one = watched.time, let other = fact.time { return one < other }
        return watched.added < fact.added
      })
  }
}

extension Fact {
  /// By the day, then the time, and then when it was added. One without a day is before all others.
  fileprivate func isBefore(_ other: Fact) -> Bool {
    let none = Day(year: 0, month: 0, day: 0)
    return (day ?? none, time ?? .distantPast, added)
      < (other.day ?? none, other.time ?? .distantPast, other.added)
  }
}
