import Foundation
import Testing

@testable import Media

struct ChoicesTests {
  func title(
    _ number: Int, _ kind: Work.Kind = .film, year: Int? = nil, genres: [String] = []
  ) -> Trakt.Listed {
    Trakt.Listed(
      work: Work(
        id: "trakt \(kind.rawValue) \(number)", kind: kind, year: year,
        numbers: [.trakt: "\(number)"]),
      genres: genres)
  }

  /// Fills the next batch from lists that have a hundred on each page.
  func grow(
    _ choices: inout Choices, marked: Set<Work.ID> = [], hidden: (Work) -> Bool = { _ in false },
    _ list: (Choices.Page) -> [Trakt.Listed]
  ) {
    let group = choices.next(marked: marked)
    while case let pages = choices.missing(from: group), !pages.isEmpty {
      for page in pages { choices.take(list(page), from: page, hidden: hidden) }
    }
    choices.place(group)
  }

  @Test func `films and series take turns, and nothing comes twice`() {
    var choices = Choices([.film, .series], in: Trakt.Group())
    for _ in 0..<8 {
      grow(&choices) { page in
        (0..<100).map { title((page.number - 1) * 100 + $0, page.kind) }
      }
    }
    let first = choices.batches[0].titles
    #expect(first.count == 30)
    #expect(first.prefix(4).map(\.work.kind) == [.film, .series, .film, .series])
    let all = choices.batches.flatMap(\.titles).map(\.id)
    #expect(all.count == 240)
    #expect(Set(all).count == 240)
  }

  @Test func `what comes next follows what is marked, and what is there stays`() {
    var choices = Choices([.film], in: Trakt.Group())
    let list = { (page: Choices.Page) in
      (0..<100).map { number in
        page.group.genre == "crime"
          ? title(1000 + number, genres: ["crime"])
          : title((page.number - 1) * 100 + number, genres: [number < 3 ? "crime" : "drama"])
      }
    }
    grow(&choices, list)
    grow(&choices, list)
    let before = choices.batches.flatMap(\.titles)
    let marked: Set = ["trakt film 0", "trakt film 1", "trakt film 5"]
    grow(&choices, marked: marked, list)
    #expect(
      choices.batches.map(\.group) == [Trakt.Group(), Trakt.Group(), Trakt.Group(genre: "crime")])
    #expect(Array(choices.batches.flatMap(\.titles).prefix(60)) == before)
    grow(&choices, marked: marked, list)
    // Crime has had its turn, and one that is marked in drama is not enough.
    grow(&choices, marked: marked, list)
    #expect(choices.batches.suffix(2).map(\.group) == [Trakt.Group(), Trakt.Group()])
  }

  @Test func `with a filter everything is from there, and it ends`() {
    let filter = Trakt.Group(genre: "crime", decade: 1990)
    var choices = Choices([.film, .series], in: filter)
    while !choices.isAtEnd {
      grow(&choices, marked: ["trakt film 1", "trakt film 2"]) { page in
        page.number == 1 && page.kind == .film
          ? (0..<40).map { title($0, year: 1991, genres: ["crime"]) } : []
      }
    }
    #expect(choices.batches.map(\.titles.count) == [30, 10])
    #expect(choices.batches.map(\.group) == [filter, filter])
  }

  @Test func `one that was seen before is not there`() {
    var choices = Choices([.film], in: Trakt.Group())
    let list = { (page: Choices.Page) in page.number == 1 ? [title(0), title(1)] : [] }
    grow(&choices, hidden: { $0.id == "trakt film 0" }, list)
    #expect(choices.batches.flatMap(\.titles).map(\.id) == ["trakt film 1"])
  }

  @Test func `a list that never ends is left, and an old answer is not taken twice`() {
    var choices = Choices([.film], in: Trakt.Group())
    grow(&choices) { _ in [title(0)] }
    #expect(choices.batches.flatMap(\.titles).count == 1)
    var other = Choices([.film], in: Trakt.Group())
    let page = other.missing(from: Trakt.Group())[0]
    other.take([title(0)], from: page, hidden: { _ in false })
    other.take([], from: page, hidden: { _ in false })
    #expect(other.missing(from: Trakt.Group()).map(\.number) == [2])
  }
}
