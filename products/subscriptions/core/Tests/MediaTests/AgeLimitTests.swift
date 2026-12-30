import Foundation
import Testing

@testable import Media

struct AgeLimitTests {
  let now = Date(timeIntervalSince1970: 1_798_500_000)
  let director = Lead(.director, "7", "A Director")

  @Test func `without a limit all are let through`() {
    #expect(!AgeLimit().isSet)
    for certification in ["NC-17", "NR", "Something", nil] {
      #expect(AgeLimit().allows(certification, for: .film))
      #expect(AgeLimit().allows(certification, for: .series))
    }
  }

  @Test(arguments: [
    (0, []), (100, ["G"]), (200, ["G", "PG"]), (300, ["G", "PG", "PG-13"]),
    // Other countries have numbers in between.
    (350, ["G", "PG", "PG-13"]), (400, ["G", "PG", "PG-13", "R"]),
    (500, ["G", "PG", "PG-13", "R", "NC-17"]),
  ])
  func `films up to the limit`(number: Int, through: [String]) {
    let limit = AgeLimit(film: number)
    let all = ["G", "PG", "PG-13", "R", "NC-17", "NR", "TV-G", ""]
    #expect(limit.isSet && all.filter { limit.allows($0, for: .film) } == through)
    #expect(!limit.allows(nil, for: .film))
    #expect(limit.allows("TV-MA", for: .series))
  }

  @Test(arguments: [
    (0, 0), (100, 1), (200, 2), (300, 3), (400, 4), (500, 5), (600, 6),
  ])
  func `series up to the limit`(number: Int, count: Int) {
    let limit = AgeLimit(series: number)
    let all = ["TV-Y", "TV-Y7", "TV-G", "TV-PG", "TV-14", "TV-MA", "NR", "G"]
    #expect(
      limit.isSet && all.filter { limit.allows($0, for: .series) } == Array(all.prefix(count)))
    #expect(limit.allows("R", for: .film))
  }

  func film(_ number: Int) -> Work {
    Work(id: "f\(number)", kind: .film, title: "Film\(number)", numbers: [.trakt: "\(number)"])
  }

  var library: Library {
    Library(
      facts: [
        Fact(.seen(times: 1), "f1", source: .person, changed: now),
        Fact(.answered(.like), "f1", source: .person, changed: now),
      ], works: [film(1)])
  }

  @Test func `what is above the limit is in no suggestion and no row`() {
    let certifications = ["R", "PG", "NR", "", nil, "G", "PG", "PG", "PG", "PG"]
    let answers = [
      "people f1": Answer(asked: now, leads: [director]),
      "list director 7 film 1": Answer(
        asked: now,
        found: certifications.enumerated().map {
          Answer.Found(work: film(10 + $0), votes: 1000, certification: $1)
        }),
    ]
    let shown = { (limit: AgeLimit) in
      let followed = library.follow(answers, Following())
      let taste = library.taste(followed, answers, Following(), year: 2026, within: limit)
      return Set(taste.next.map(\.id) + taste.rows.flatMap(\.works).map(\.id))
    }
    #expect(shown(AgeLimit()).count == 10)
    #expect(shown(AgeLimit(series: 100)).count == 10)
    #expect(shown(AgeLimit(film: 200)) == ["f11", "f15", "f16", "f17", "f18", "f19"])
    #expect(shown(AgeLimit(film: 0)).isEmpty)
  }

  @Test func `a list from before the ratings were read is asked for again only with a limit`() {
    let list = "list director 7 film 1"
    var answers = ["people f1": Answer(asked: now, leads: [director])]
    for question in library.questions(answers, Following(), tried: []) {
      answers[question.id] = .nothing(now: now)
    }
    answers[list] = Answer(
      asked: now, found: [Answer.Found(work: film(8), votes: 1000, subgenres: [])])
    let asked = { (limit: AgeLimit) in
      library.questions(answers, Following(), tried: [], within: limit).map(\.id)
    }
    #expect(asked(AgeLimit()).isEmpty)
    #expect(asked(AgeLimit(series: 300)).isEmpty)
    #expect(asked(AgeLimit(film: 300)) == [list])
    // Trakt has said that there is none.
    answers[list]?.found[0].certification = ""
    #expect(asked(AgeLimit(film: 300)).isEmpty)
  }

  @Test func `the rating is kept from a list, also that there is none`() throws {
    let question = try #require(Question(.related(film(1))))
    let data = Data(
      #"[{"title":"A","ids":{"trakt":2},"certification":"PG-13"},{"title":"B","ids":{"trakt":3},"certification":null}]"#
        .utf8)
    let (answer, _) = try question.read(data, now: now)
    #expect(answer.found.map(\.certification) == ["PG-13", ""])
    let kept = try JSONDecoder().decode(Answer.self, from: JSONEncoder().encode(answer))
    #expect(kept == answer)
  }
}
