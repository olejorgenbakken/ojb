import Foundation
import Media

/// Made-up titles, shown with `-example YES`. Nothing is saved then.
enum Example {
  static let works: [Work] =
    [
      Work(id: "a", kind: .film, title: "The Lighthouse Keeper's Daughter", year: 2017),
      Work(id: "b", kind: .film, title: "Nine Winters", year: 2009),
      Work(id: "c", kind: .film, title: "Ø", year: 1994),
      Work(id: "s", kind: .series, title: "Harbour Street", year: 2021),
      Work(id: "g", kind: .game, title: "Paper Mountains"),
      Work(id: "w", kind: .film, title: "A Room Without Clocks", year: 2024),
    ] + (1...8).map { episode($0) }

  private static func episode(_ number: Int) -> Work {
    Work(
      id: "s\(number)", kind: .episode,
      episode: Work.Episode(series: "s", season: 1, number: number))
  }

  static func facts(today: Date) -> [Fact] {
    var facts: [Fact] = []
    func add(_ work: String, _ event: Fact.Event, daysAgo: Int) {
      let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: today) ?? today
      facts.append(
        Fact(
          id: "\(facts.count)", work: work, event: event, day: Day(date, in: .current),
          source: .person, added: date))
    }
    add("a", .watched(), daysAgo: 0)
    for number in 1...3 { add("s\(number)", .watched(), daysAgo: 0) }
    add("g", .played(minutes: 70), daysAgo: 1)
    for number in 4...8 { add("s\(number)", .watched(), daysAgo: 3) }
    add("b", .watched(), daysAgo: 12)
    add("c", .watched(), daysAgo: 400)
    add("w", .wanted, daysAgo: 2)
    return facts
  }
}
