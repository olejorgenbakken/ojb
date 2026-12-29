import Foundation
import Testing

@testable import Media

struct SuggestionTests {
  let now = Date(timeIntervalSince1970: 1_798_500_000)

  func film(_ number: Int) -> Work {
    Work(id: "f\(number)", kind: .film, title: "Film\(number)", numbers: [.trakt: "\(number)"])
  }

  func library(liked: [Int], seen: [Int] = [], disliked: [Int] = []) -> Library {
    let facts =
      (liked + seen + disliked).map {
        Fact(.seen(times: 1), film($0).id, source: .person, changed: now - Double($0))
      } + liked.map { Fact(.answered(.like), film($0).id, source: .person, changed: now) }
      + disliked.map { Fact(.answered(.dislike), film($0).id, source: .person, changed: now) }
    return Library(facts: facts, works: (liked + seen + disliked).map(film))
  }

  func named(_ number: Int, _ title: String, year: Int? = nil) -> Work {
    Work(id: "f\(number)", kind: .film, title: title, year: year, numbers: [.trakt: "\(number)"])
  }

  func like(_ numbers: Int...) -> Answer { found(numbers.map(film)) }

  func found(_ works: [Work], votes: [Int] = []) -> Answer {
    Answer(
      asked: now,
      found: works.enumerated().map {
        Answer.Found(work: $1, votes: votes.isEmpty ? 1000 : votes[$0])
      })
  }

  func leads(_ leads: Lead...) -> Answer { Answer(asked: now, leads: leads) }

  func suggest(
    _ library: Library, _ answers: [Question.ID: Answer], _ following: Following = Following()
  ) -> [Suggestion] {
    library.suggestions(library.follow(answers, following), answers, following, year: 2026)
  }

  let director = Lead(.director, "7", "A Director")
  let series = Lead(.series, "9", "Example")

  // MARK: What to ask

  @Test func `seven are asked about first, and the series before what is like it`() {
    let library = library(liked: Array(1...30))
    let first = library.questions([:], Following(), tried: [], year: 2026)
    #expect(first.count == 21)
    #expect(!first.contains { $0.id.hasPrefix("related") })
    let answers = Dictionary(uniqueKeysWithValues: first.map { ($0.id, Answer.nothing(now: now)) })
    let second = library.questions(answers, Following(), tried: [], year: 2026)
    #expect(second.count == 7)
    #expect(second.allSatisfy { $0.id.hasPrefix("related") })
    #expect(
      library.questions(answers, Following(), tried: Set(second.map(\.id)), year: 2026).isEmpty)
  }

  @Test func `what is off is not asked about`() {
    let library = library(liked: [1])
    var answers = [
      "groups f1": Answer.nothing(now: now), "makers f1": leads(director),
      "series f1": leads(series),
    ]
    #expect(
      library.questions(answers, Following(), tried: [], year: 2026).map(\.id) == ["related f1"])
    answers["related f1"] = like(10)
    #expect(
      Set(library.questions(answers, Following(), tried: [], year: 2026).map(\.id))
        == ["list series 9 film 1", "list director 7 film 1"])
    var following = Following()
    following[director] = .off
    following[series] = .off
    answers["related f1"] = nil
    #expect(library.questions(answers, following, tried: [], year: 2026).isEmpty)
  }

  @Test func `nothing more is asked when there are five`() {
    let library = library(liked: Array(1...5))
    var answers: [Question.ID: Answer] = [:]
    var asked = 0
    while asked < 100 {
      let next = library.questions(answers, Following(), tried: [], year: 2026)
      if next.isEmpty { break }
      for question in next {
        asked += 1
        let number = Int(question.id.split(separator: " ")[1].dropFirst()) ?? 0
        answers[question.id] =
          question.id.hasPrefix("related")
          ? like(number * 10, number * 10 + 1)
          : question.id.hasPrefix("makers")
            ? leads(Lead(.director, "\(number)", "D"), Lead(.composer, "\(number + 50)", "C"))
            : question.id.hasPrefix("list") ? like(asked * 1000) : .nothing(now: now)
      }
    }
    #expect(asked <= 30)
    #expect(suggest(library, answers).count == 5)
  }

  @Test func `lately is the newest, and the whole library is not`() {
    let library = library(liked: Array(1...60))
    var following = Following()
    let asked = {
      Set(
        library.questions([:], following, tried: [], year: 2026).compactMap {
          Int($0.id.split(separator: " ")[1].dropFirst())
        })
    }
    following.reach = .lately
    // All are from the same moment, so they stand as their ids do.
    #expect(asked() == [1, 10, 11, 12, 13, 14, 15])
    following.reach = .mixed
    #expect(asked().isSuperset(of: [1, 10, 11]) && asked().contains { $0 > 20 })
    following.reach = .whole
    #expect(asked().contains { $0 > 20 } && !asked().isSuperset(of: [1, 10, 11]))
  }

  @Test func `what is less known is asked for further back in a genre`() {
    let film = Question(.list(Lead(.genre, "crime", "crime"), .film), .lesserKnown)
    #expect(film?.request.url?.query()?.contains("page=5") == true)
    let person = Question(.list(director, .film), .lesserKnown)
    #expect(person?.id == "list director 7 film 1")
  }

  // MARK: What to follow

  @Test func `two that lead to each other are one`() {
    let library = library(liked: [1, 2, 3])
    let answers = [
      "related f1": like(2, 10), "related f2": like(1), "related f3": like(1, 11),
    ]
    #expect(library.follow(answers, Following()).map(\.lead.number) == ["f1"])
  }

  @Test func `a series of films has all that are liked in it`() {
    let library = library(liked: [1, 2, 3])
    let answers = [
      "series f1": leads(series), "list series 9 film 1": like(1, 3, 10, 11),
      "related f1": like(12),
    ]
    let followed = library.follow(answers, Following())
    #expect(followed == [Followed(lead: series, from: ["f1", "f3"])])
    let found = suggest(library, answers)
    #expect(found.map(\.id) == ["f10", "f11"])
    #expect(found.allSatisfy { $0.isInSeries && $0.from.map(\.id) == ["f1", "f3"] })
  }

  @Test func `one title is not enough for a genre, and a country everybody sees is none`() {
    let library = library(liked: [1, 2])
    let crime = Lead(.genre, "crime", "crime")
    let us = Lead(.country, "us", "us")
    let answers = [
      "groups f1": leads(crime, Lead(.genre, "war", "war"), us), "groups f2": leads(crime, us),
    ]
    #expect(library.follow(answers, Following()) == [Followed(lead: crime, from: ["f1", "f2"])])
  }

  @Test func `at most ten, and those that are changed`() {
    let library = library(liked: Array(1...7))
    var answers: [Question.ID: Answer] = [:]
    for number in 1...7 {
      answers["related f\(number)"] = like(number + 100)
      answers["makers f\(number)"] = leads(
        Lead(.director, "\(number)", "D"), Lead(.composer, "\(number + 50)", "C"))
    }
    #expect(library.follow(answers, Following()).count == 10)
    var following = Following()
    following[director] = .more
    following[Lead(.director, "99", "Another")] = .less
    following[Lead(.director, "98", "Off")] = .off
    let followed = library.follow(answers, following).map(\.lead.number)
    #expect(followed.contains("7") && followed.contains("99") && !followed.contains("98"))
  }

  @Test func `when what is liked is not enough it goes on with what is seen, never a dislike`() {
    let answers = ["related f1": like(10), "related f3": like(11), "related f4": like(12)]
    let ids = { (library: Library) in library.follow(answers, Following()).map(\.lead.number) }
    #expect(ids(library(liked: [], seen: [3], disliked: [4])) == ["f3"])
    #expect(ids(library(liked: [1], seen: [3])) == ["f1", "f3"])
    #expect(ids(library(liked: [], disliked: [4])).isEmpty)
  }

  // MARK: What to suggest

  @Test(arguments: zip(Following.Level.allCases, [3, 2, 1, 0]))
  func `each level has its number of the five`(level: Following.Level, count: Int) {
    let library = library(liked: [1, 2, 3])
    var answers = ["makers f1": leads(director), "list director 7 film 1": like(10, 11, 12, 13)]
    for number in 1...3 {
      answers["related f\(number)"] = like(number * 100, number * 100 + 1, number * 100 + 2)
    }
    var following = Following()
    following[director] = level
    let found = suggest(library, answers, following)
    #expect(found.count == 5)
    let own = found.filter { $0.lead == director }.count
    // The three others have a part in the five too.
    #expect(level.most == count && (min(count, 1)...count).contains(own))
  }

  @Test func `more gives three when there is room`() {
    var following = Following()
    following[director] = .more
    let found = suggest(
      library(liked: [1]),
      [
        "makers f1": leads(director), "list director 7 film 1": like(10, 11, 12, 13),
        "related f1": like(20, 21, 22),
      ], following)
    #expect(found.map(\.id) == ["f10", "f11", "f20", "f12", "f21"])
  }

  @Test func `a change is kept until it is normal again`() throws {
    var following = Following()
    following[director] = .less
    following[Lead(.director, "7", "Another name")] = .more
    #expect(following.changes.map(\.level) == [.more])
    following.reach = .lately
    let copy = try JSONDecoder().decode(Following.self, from: JSONEncoder().encode(following))
    #expect(copy == following)
    following[director] = .normal
    #expect(following.changes.isEmpty)
  }

  @Test func `how known is compared with the others in the list`() {
    let works = found((1...6).map(film), votes: [900, 10, 500, 20, 800, 700]).found
    #expect(Following.Fame.mixed.sorted(works).map(\.id) == ["f1", "f2", "f3", "f4", "f5", "f6"])
    #expect(Following.Fame.wellKnown.sorted(works).prefix(2).map(\.id) == ["f1", "f5"])
    #expect(Following.Fame.lesserKnown.sorted(works).prefix(3).map(\.id) == ["f2", "f4", "f3"])
  }

  @Test func `a disliked series does not hide a film with the same name`() {
    let series = Work(id: "s1", kind: .series, title: "Example", numbers: [.trakt: "1"])
    let facts = [
      Fact(.seen(times: 1), "s1", source: .person, changed: now),
      Fact(.answered(.dislike), "s1", source: .person, changed: now),
      Fact(.seen(times: 1), "f1", source: .person, changed: now),
    ]
    let library = Library(facts: facts, works: [series, film(1)])
    #expect(suggest(library, ["related f1": found([named(10, "Example 2")])]).map(\.id) == ["f10"])
  }

  @Test func `one from each in turn, two from each at most, and nothing that is seen`() {
    let library = library(liked: [1, 2], seen: [3], disliked: [4])
    let found = suggest(
      library,
      ["related f1": like(3, 10, 11, 14), "related f2": like(4, 10, 12), "related f4": like(13)])
    #expect(found.map(\.id) == ["f10", "f12", "f11"])
    #expect(found.map(\.lead.number) == ["f1", "f2", "f1"])
  }

  @Test func `one of each series, none from a disliked one, and nothing from next year`() {
    let facts = [1, 2, 3].flatMap {
      [
        Fact(.seen(times: 1), "f\($0)", source: .person, changed: now),
        Fact(.answered($0 == 2 ? .dislike : .like), "f\($0)", source: .person, changed: now),
      ]
    }
    let library = Library(facts: facts, works: [film(1), named(2, "The Bad One"), film(3)])
    let answers = [
      "related f1": found([
        named(10, "Bad One 2"), named(11, "Later", year: 2027), named(12, "Example: Part One"),
        named(13, "New Example 2"), named(14, "It", year: 2026),
      ]),
      // Short names are in too many others.
      "related f3": found([named(15, "Example III"), named(16, "As It Was")]),
    ]
    #expect(suggest(library, answers).map(\.id) == ["f12", "f16", "f14"])
  }

  @Test func `a series that is off is not suggested by others either`() {
    var following = Following()
    following[series] = .off
    let found = suggest(
      library(liked: [1]),
      [
        "related f1": found([named(10, "Example 3"), film(12), film(11)]),
        // One without the name of the series in its title.
        "list series 9 film 1": like(12),
      ], following)
    #expect(found.map(\.id) == ["f11"])
  }

  @Test(arguments: [
    ("The Example: Part Two", "example"), ("Example 3", "example"), ("Example Part II", "example"),
    ("Example (2020)", "example"), ("Example - Again", "example"), ("An Example Vol. 2", "example"),
    ("1917", "1917"), ("(500) Examples", "(500) examples"), ("The Ten", "ten"),
    ("Part Two", "part"),
    ("Example-Man", "example-man"), ("Example Person and the Lost Thing", "example person"),
    ("Thing and the Other", "thing and the other"),
  ])
  func `the name of a series`(title: String, name: String) {
    #expect(named(1, title).seriesName == name)
  }

  @Test func `one that is saved for later is not suggested`() {
    let wanted = Fact(.wanted, "f10", source: .person, changed: now)
    let library = Library(
      facts: [
        Fact(.seen(times: 1), "f1", source: .person, changed: now),
        Fact(.answered(.like), "f1", source: .person, changed: now), wanted,
      ], works: [film(1), film(10)])
    #expect(suggest(library, ["related f1": like(10, 11)]).map(\.id) == ["f11"])
  }

  @Test func `one that is refused goes, and the others stay where they are`() {
    let answers = ["related f1": like(10, 11, 12)]
    let before = library(liked: [], seen: [1])
    let followed = before.follow(answers, Following())
    #expect(suggest(before, answers).map(\.id) == ["f10", "f11"])
    for change in [
      before.refusing(film(11), true, now: now), before.marking(film(11), seen: true, now: now + 9),
    ] {
      let seen = Fact(.seen(times: 1), "f1", source: .person, changed: now)
      let after = Library(facts: [seen] + change.facts, works: [film(1)] + change.works)
      #expect(
        after.suggestions(followed, answers, Following(), year: 2026).map(\.id) == ["f10", "f12"])
    }
  }
}
