import Foundation

/// One time a film or an episode was watched, with every fact that tells of it.
public struct Viewing: Hashable, Sendable {
  public let work: Work.ID
  public let day: Day?
  /// The one a person added is first, since it has what they wrote.
  public let facts: [Fact]
}

extension Viewing {
  /// The viewings the facts tell of, the last one first, and those without a day last.
  ///
  /// Two sources that say the same film on the same day mean the same viewing. One source that says
  /// it twice means two, and so does "Watched again".
  public static func all(from facts: [Fact], of works: [Work]) -> [Viewing] {
    let same = Work.same(in: works)
    var places: [Place: [Fact]] = [:]
    var counts: [Count: Int] = [:]
    var highest: [Count: Int] = [:]
    for fact in facts.sorted(by: { ($0.added, $0.id) < ($1.added, $1.id) }) {
      guard case .watched(let again) = fact.event else { continue }
      let work = same[fact.work] ?? fact.work
      let count = Count(work: work, day: fact.day, source: fact.source)
      let everybody = Count(work: work, day: fact.day, source: nil)
      let number: Int
      if fact.source == .person, !again {
        // Added on two devices before they had met.
        number = 0
      } else {
        // Once more than what was known when the person added it, whoever told of the others.
        number =
          fact.source == .person
          ? highest[everybody, default: 1] : counts[count, default: 0]
        counts[count] = number + 1
      }
      highest[everybody] = max(highest[everybody, default: 1], number + 1)
      places[Place(work: work, day: fact.day, number: number), default: []].append(fact)
    }
    return places.map { place, facts in
      Viewing(
        work: place.work, day: place.day,
        facts: facts.filter { $0.source == .person } + facts.filter { $0.source != .person })
    }
    .sorted { $0.order > $1.order }
  }

  private var order: (Day, Date, String) {
    (
      day ?? Day(year: 0, month: 0, day: 0), facts.map(\.added).min() ?? .distantPast,
      facts.first?.id ?? ""
    )
  }

  private struct Place: Hashable {
    let work: Work.ID, day: Day?, number: Int
  }

  private struct Count: Hashable {
    let work: Work.ID, day: Day?, source: Fact.Source?
  }
}

extension Work {
  struct Number: Hashable {
    let kind: Kind, service: Service, value: String
  }

  var places: [Number] {
    numbers.map { Number(kind: kind, service: $0.key, value: $0.value) }
  }

  /// One id for all works that are the same thing: the same kind, and the same number at a service.
  ///
  /// Two episodes are the same when they have the same place in the same series.
  static func same(in works: [Work]) -> [Work.ID: Work.ID] {
    var parents: [Work.ID: Work.ID] = [:]
    func first(_ id: Work.ID) -> Work.ID {
      var id = id
      while let parent = parents[id], parent != id { id = parent }
      return id
    }
    func join(_ one: Work.ID, _ other: Work.ID) {
      let one = first(one)
      let other = first(other)
      parents[max(one, other)] = min(one, other)
    }
    var known: [Number: Work.ID] = [:]
    for work in works {
      for number in work.places {
        join(known[number] ?? work.id, work.id)
        known[number] = work.id
      }
    }
    // After the others, when it is known which series are the same.
    var episodes: [Episode: Work.ID] = [:]
    for work in works {
      guard let episode = work.episode else { continue }
      let place = Episode(
        series: first(episode.series), season: episode.season, number: episode.number)
      join(episodes[place] ?? work.id, work.id)
      episodes[place] = work.id
    }
    return Dictionary(works.map { ($0.id, first($0.id)) }) { one, _ in one }
  }
}
