import Foundation
import Media

/// Made-up titles, shown with `-example YES`. Nothing is saved then.
enum Example {
  static let works = [
    Work(id: "a", kind: .film, title: "The Lighthouse Keeper's Daughter", year: 2017),
    Work(id: "b", kind: .film, title: "Nine Winters", year: 2009),
    Work(id: "c", kind: .film, title: "Ø", year: 1994),
    Work(id: "s", kind: .series, title: "Harbour Street", year: 2021),
    Work(id: "g", kind: .game, title: "Paper Mountains"),
    Work(id: "w", kind: .film, title: "A Room Without Clocks", year: 2024),
  ]

  static let facts = [
    fact("a", .seen(times: 2)), fact("a", .answered(.like)), fact("b", .seen(times: 1)),
    fact("c", .seen(times: 1)), fact("s", .seen(times: 1)), fact("g", .seen(times: 1)),
    fact("g", .answered(.dislike)), fact("w", .wanted),
  ]

  private static func fact(_ work: String, _ event: Fact.Event) -> Fact {
    Fact(event, work, source: .person, changed: .now)
  }
}
