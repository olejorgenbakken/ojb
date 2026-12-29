public import Foundation

/// What Home shows: the last seven days in numbers, and then day by day with the last one first.
public struct Diary: Equatable, Sendable {
  public struct Week: Equatable, Sendable {
    public var films = 0, episodes = 0, games = 0
    /// Nothing when no source knows how long.
    public var minutes: Int?

    public var isEmpty: Bool { films + episodes + games == 0 }
  }

  public struct Entry: Equatable, Identifiable, Sendable {
    public struct ID: Hashable, Sendable {
      let work: Work.ID, day: Day, number: Int
    }

    public enum Event: Equatable, Sendable {
      case film
      case episodes(Int)
      case game(minutes: Int?)
    }

    public let id: ID
    /// The film, the series or the game.
    public let work: Work.ID
    public let event: Event
    /// What the person added by hand, which is what can be taken away here. The first added is first.
    public let byHand: [Fact]
    /// If a service tells of it too. That is taken away at the service.
    public let isAtService: Bool
  }

  public struct Page: Equatable, Identifiable, Sendable {
    public var id: Day { day }
    public let day: Day
    public let entries: [Entry]
    /// The series that are left when there are more than three, the one with most episodes first.
    public let moreSeries: [Entry]
  }

  public let week: Week
  /// What has no date is not here.
  public let pages: [Page]
  /// How many times each film or series was watched on a day nobody knows.
  public let undated: [Work.ID: Int]

  public init(facts: [Fact], works: [Work], today: Day, calendar: Calendar) {
    self.init(
      facts: facts, works: works, viewings: Viewing.all(from: facts, of: works),
      same: Work.same(in: works), today: today, calendar: calendar)
  }

  init(
    facts: [Fact], works: [Work], viewings: [Viewing], same: [Work.ID: Work.ID], today: Day,
    calendar: Calendar
  ) {
    let series = Dictionary(
      works.compactMap { work in
        work.episode.map { (same[work.id] ?? work.id, same[$0.series] ?? $0.series) }
      }
    ) { one, _ in one }

    var days: [Day: [Entry.ID: Found]] = [:]
    var numbers: [Entry.ID: Int] = [:]
    var undated: [Work.ID: Int] = [:]
    // The first one is the last that was watched, so the numbers are counted from the other end.
    for viewing in viewings.reversed() {
      guard let day = viewing.day else {
        undated[series[viewing.work] ?? viewing.work, default: 0] += 1
        continue
      }
      if let series = series[viewing.work] {
        let id = Entry.ID(work: series, day: day, number: 0)
        days[day, default: [:]][id, default: Found()].add(viewing.facts, episodes: 1)
      } else {
        let first = Entry.ID(work: viewing.work, day: day, number: 0)
        let id = Entry.ID(work: viewing.work, day: day, number: numbers[first, default: 0])
        numbers[first, default: 0] += 1
        days[day, default: [:]][id, default: Found()].add(viewing.facts)
      }
    }
    for fact in facts {
      guard case .played(let minutes) = fact.event, let day = fact.day else { continue }
      let id = Entry.ID(work: same[fact.work] ?? fact.work, day: day, number: 0)
      days[day, default: [:]][id, default: Found()].add([fact], minutes: .some(minutes))
    }

    self.undated = undated
    var week = Week()
    var games: Set<Work.ID> = []
    let first = calendar.date(
      from: DateComponents(year: today.year, month: today.month, day: today.day - 6)
    ).map { Day($0, in: calendar) }
    pages = days.sorted { $0.key > $1.key }.map { day, found in
      let entries = found.sorted { $0.value.isBefore($1.value, $0.key, $1.key) }
        .map {
          Entry(
            id: $0.key, work: $0.key.work, event: $0.value.event,
            byHand: $0.value.byHand.sorted { ($0.added, $0.id) < ($1.added, $1.id) },
            isAtService: $0.value.isAtService)
        }
      if let first, first <= day, day <= today {
        for entry in entries {
          switch entry.event {
          case .film: week.films += 1
          case .episodes(let count): week.episodes += count
          case .game(let minutes):
            games.insert(entry.work)
            if let minutes { week.minutes = sum(week.minutes ?? 0, minutes) }
          }
        }
      }
      let bySize = entries.filter { $0.episodes > 0 }.enumerated()
        .sorted { ($1.element.episodes, $0.offset) < ($0.element.episodes, $1.offset) }
        .map(\.element)
      let more = Array(bySize.dropFirst(3))
      let left = Set(more.map(\.id))
      return Page(day: day, entries: entries.filter { !left.contains($0.id) }, moreSeries: more)
    }
    week.games = games.count
    self.week = week
  }
}

extension Diary.Entry {
  /// One episode by itself.
  init(_ viewing: Viewing, on day: Day, number: Int) {
    self.init(
      id: ID(work: viewing.work, day: day, number: number), work: viewing.work, event: .episodes(1),
      byHand: viewing.facts.filter { $0.source == .person },
      isAtService: viewing.facts.contains { $0.source != .person })
  }

  fileprivate var episodes: Int {
    if case .episodes(let count) = event { count } else { 0 }
  }
}

/// Stops at the largest number. A wrong one that is saved would otherwise end the app at each start.
private func sum(_ one: Int, _ other: Int) -> Int {
  let (sum, isTooLarge) = one.addingReportingOverflow(other)
  return isTooLarge ? (one < 0 ? .min : .max) : sum
}

/// What the facts say of one line, while they are gathered.
private struct Found {
  var episodes = 0
  /// Per source, since two sources can tell of the same hour. Nothing at all for a film.
  var played: [Fact.Source: Int?] = [:]
  var time: Date?
  var added = Date.distantPast
  var byHand: [Fact] = []
  var isAtService = false

  mutating func add(_ facts: [Fact], episodes: Int = 0, minutes: Int?? = nil) {
    self.episodes += episodes
    for fact in facts {
      if let time = fact.time { self.time = max(self.time ?? time, time) }
      added = max(added, fact.added)
      if fact.source == .person { byHand.append(fact) } else { isAtService = true }
      if let minutes {
        let before = played[fact.source] ?? nil
        played[fact.source] = .some(minutes.map { sum($0, before ?? 0) } ?? before)
      }
    }
  }

  var event: Diary.Entry.Event {
    if episodes > 0 { return .episodes(episodes) }
    if played.isEmpty { return .film }
    return .game(minutes: played.values.compactMap { $0 }.max())
  }

  /// The last one first. What has no time is on top, the last added first.
  func isBefore(_ other: Found, _ id: Diary.Entry.ID, _ otherID: Diary.Entry.ID) -> Bool {
    let one = (time ?? .distantFuture, added)
    let two = (other.time ?? .distantFuture, other.added)
    return one == two ? (id.work, id.number) < (otherID.work, otherID.number) : one > two
  }
}
