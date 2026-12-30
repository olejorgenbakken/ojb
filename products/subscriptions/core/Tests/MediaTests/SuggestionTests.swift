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
    library.taste(library.follow(answers, following), answers, following, year: 2026).next
  }

  let director = Lead(.director, "7", "A Director")
  let series = Lead(.series, "9", "Example")

  /// One in a list, with what tells its groups.
  func entry(_ number: Int, _ genres: String...) -> Answer.Found {
    Answer.Found(work: film(number), votes: 1000, genres: genres)
  }

  // MARK: What to ask

  @Test func `seven that are liked and four that are not are asked about, and then the lists`() {
    let library = library(liked: Array(1...30), disliked: Array(31...40))
    let first = library.questions([:], Following(), tried: [])
    #expect(first.count == 7 * 5 + 4 * 2)
    var answers = Dictionary(uniqueKeysWithValues: first.map { ($0.id, Answer.nothing(now: now)) })
    #expect(library.questions(answers, Following(), tried: []).isEmpty)
    answers["people f1"] = leads(director)
    #expect(
      library.questions(answers, Following(), tried: []).map(\.id) == ["list director 7 film 1"])
    #expect(library.questions(answers, Following(), tried: ["list director 7 film 1"]).isEmpty)
  }

  @Test func `somebody with a thumb down is asked about, and a genre is not`() {
    var following = Following()
    following[director] = .down
    following[Lead(.genre, "horror", "horror")] = .down
    #expect(
      library(liked: []).questions([:], following, tried: []).map(\.id)
        == ["list director 7 film 1", "list director 7 series 1"])
  }

  @Test func `a title that is not seen can have a thumb up`() {
    var following = Following()
    let lead = Lead(.title, "trakt film 50", "Film50")
    following[lead] = .up
    let library = library(liked: [])
    #expect(library.questions([:], following, tried: []).map(\.id) == ["related trakt film 50"])
    let found = suggest(library, ["related trakt film 50": like(10)], following)
    #expect(found.map(\.id) == ["f10"] && found[0].lead == lead && found[0].from.isEmpty)
  }

  @Test func `lately is the newest, and the whole library is not`() {
    let library = library(liked: Array(1...60))
    var following = Following()
    let asked = {
      Set(
        library.questions([:], following, tried: []).compactMap {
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
      "about f1": leads(crime, Lead(.genre, "war", "war"), us), "about f2": leads(crime, us),
    ]
    #expect(library.follow(answers, Following()) == [Followed(lead: crime, from: ["f1", "f2"])])
  }

  @Test func `at most ten, and those that are changed`() {
    let library = library(liked: Array(1...7))
    var answers: [Question.ID: Answer] = [:]
    for number in 1...7 {
      answers["related f\(number)"] = like(number + 100)
      answers["people f\(number)"] = leads(
        Lead(.director, "\(number)", "D"), Lead(.composer, "\(number + 50)", "C"))
    }
    #expect(library.follow(answers, Following()).count == 10)
    var following = Following()
    following[director] = .up
    following[Lead(.director, "99", "Another")] = .up
    following[Lead(.director, "98", "Down")] = .down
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

  @Test func `what is disliked as often as it is liked is not followed`() {
    let library = library(liked: [1, 2], disliked: [3, 4])
    let crime = Lead(.genre, "crime", "crime")
    var answers = [
      "about f1": leads(crime), "about f2": leads(crime), "about f3": leads(crime),
    ]
    #expect(library.follow(answers, Following()).map(\.lead) == [crime])
    answers["about f4"] = leads(crime)
    #expect(library.follow(answers, Following()).isEmpty)
  }

  // MARK: What to suggest

  @Test func `a thumb down on a genre moves its titles down, and does not take them away`() {
    let library = library(liked: [1])
    let list = Answer(
      asked: now, found: [entry(10, "horror"), entry(11), entry(12, "horror")])
    let answers = ["people f1": leads(director), "list director 7 film 1": list]
    #expect(suggest(library, answers).map(\.id) == ["f10", "f11"])
    var following = Following()
    following[Lead(.genre, "horror", "Horror")] = .down
    #expect(suggest(library, answers, following).map(\.id) == ["f11", "f10"])
  }

  @Test func `one that more speaks for goes before one with a thumb down`() {
    let library = library(liked: [1, 2])
    let other = Lead(.director, "8", "Another")
    let answers = [
      "people f1": leads(director), "list director 7 film 1": like(10, 11),
      "people f2": leads(other), "list director 8 film 1": like(11, 12),
    ]
    #expect(suggest(library, answers).map(\.id).first == "f11")
    var following = Following()
    following[Lead(.person, "8", "Another")] = .down
    // The person is the same, whatever they did.
    #expect(suggest(library, answers, following).map(\.id) == ["f10", "f11"])
  }

  @Test
  func `some subgenres are followed only with a like`() {
    let (heist, epic) = (Lead(.subgenre, "heist", "heist"), Lead(.subgenre, "epic", "epic"))
    let love = Lead(.subgenre, "gay-romance", "gay-romance")
    let answers = [
      "about f1": leads(heist, epic, love, Lead(.subgenre, "spy", "spy")),
      "about f2": leads(heist, epic, love),
    ]
    #expect(library(liked: [1, 2]).follow(answers, Following()).map(\.lead) == [heist])
    var following = Following()
    following[epic] = .up
    #expect(library(liked: [1, 2]).follow(answers, following).map(\.lead) == [heist, epic])
  }

  @Test func `who wrote and filmed two that are liked is followed, once for each person`() {
    let (writer, camera) = (Lead(.writer, "7", "A Director"), Lead(.cinematographer, "8", "C"))
    let one = leads(director, writer, camera, Lead(.writer, "9", "W"))
    let answers = ["people f1": one, "people f2": leads(director, writer, camera)]
    #expect(library(liked: [1, 2]).follow(answers, Following()).map(\.lead) == [director, camera])
  }

  @Test func `one who only wrote is followed beside one who also directed`() {
    let (both, only) = (Lead(.writer, "7", "A Director"), Lead(.writer, "9", "W"))
    let answers = [
      "people f1": leads(director, both, only), "people f2": leads(director, both, only),
      "people f3": leads(director, both),
    ]
    #expect(
      library(liked: [1, 2, 3]).follow(answers, Following()).map(\.lead) == [director, only])
  }

  @Test func `a private subgenre lifts a title only with a like`() {
    let love = Lead(.subgenre, "gay-romance", "gay-romance")
    var answers = [
      "about f1": leads(love), "about f2": leads(love),
      "people f1": leads(director), "list director 7 film 1": like(10, 11, 12, 13, 14, 15),
    ]
    answers["list director 7 film 1"]?.found[5].subgenres = ["gay-romance"]
    let library = library(liked: [1, 2])
    #expect(suggest(library, answers).first?.id == "f10")
    var following = Following()
    following[love] = .up
    #expect(suggest(library, answers, following).first?.id == "f15")
  }

  @Test func `a list from before there were subgenres is used, and asked for again`() {
    var answers = [
      "people f1": leads(director), "list director 7 film 1": Answer(asked: now, found: [entry(8)]),
    ]
    let library = library(liked: [1])
    for question in library.questions(answers, Following(), tried: []) {
      answers[question.id] = .nothing(now: now)
    }
    #expect(suggest(library, answers).map(\.id) == ["f8"])
    #expect(
      library.questions(answers, Following(), tried: []).map(\.id) == ["list director 7 film 1"])
    answers["list director 7 film 1"]?.found[0].subgenres = []
    #expect(library.questions(answers, Following(), tried: []).isEmpty)
  }

  @Test func `a studio is followed from two titles, and a large one only with a like`() {
    let ghibli = Lead(.studio, "studio-ghibli", "Studio Ghibli")
    let paramount = Lead(.studio, "paramount", "Paramount")
    let answers = [
      "studios f1": leads(ghibli, paramount, Lead(.studio, "a24", "A24")),
      "studios f2": leads(ghibli, paramount),
    ]
    #expect(library(liked: [1, 2]).follow(answers, Following()).map(\.lead) == [ghibli])
    var following = Following()
    following[paramount] = .up
    #expect(library(liked: [1, 2]).follow(answers, following).map(\.lead) == [ghibli, paramount])
  }

  @Test func `a studio is left out when a series of films has all its titles`() {
    let ghibli = Lead(.studio, "studio-ghibli", "Studio Ghibli")
    var answers = [
      "studios f1": leads(ghibli), "studios f2": leads(ghibli),
      "series f1": leads(series), "list series 9 film 1": like(1, 2, 10),
    ]
    let library = library(liked: [1, 2, 3])
    #expect(library.follow(answers, Following()).map(\.lead) == [series])
    answers["studios f3"] = leads(ghibli)
    #expect(library.follow(answers, Following()).map(\.lead) == [series, ghibli])
  }

  @Test func `a channel is followed from two series, and a large one only with a like`() {
    let (hbo, large) = (Lead(.channel, "HBO", "HBO"), Lead(.channel, "Netflix", "Netflix"))
    let studio = leads(Lead(.studio, "hbo", "HBO"))
    var answers = [
      "about f1": leads(hbo, large), "about f2": leads(hbo, large), "studios f1": studio,
      "studios f2": studio,
    ]
    let library = library(liked: [1, 2, 3])
    #expect(library.follow(answers, Following()).map(\.lead) == [hbo])
    // The first is on the large one, which lifts it only when it is liked.
    answers["related f3"] = Answer(
      asked: now,
      found: [
        Answer.Found(work: film(9), votes: 1000),
        Answer.Found(work: film(8), votes: 1000, channel: "Netflix"),
      ])
    #expect(suggest(library, answers).map(\.id) == ["f9", "f8"])
    var following = Following()
    following[large] = .up
    #expect(library.follow(answers, following).map(\.lead).contains(large))
    #expect(suggest(library, answers, following).map(\.id) == ["f8", "f9"])
  }

  @Test func `a language is followed from two titles, and English only with a like`() {
    let (no, en) = (Lead(.language, "no", "no"), Lead(.language, "en", "en"))
    let answers = [
      "about f1": leads(no), "about f2": leads(no), "about f3": leads(en),
      "about f4": leads(en),
    ]
    let library = library(liked: [1, 2, 3, 4])
    #expect(library.follow(answers, Following()).map(\.lead) == [no])
    var following = Following()
    following[en] = .up
    #expect(library.follow(answers, following).map(\.lead) == [no, en])
  }

  @Test func `a title with many studios counts no more than one with few`() {
    let names = (1...3).map { Lead(.studio, "s\($0)", "S\($0)") }
    let all = Answer(asked: now, leads: names)
    var answers = ["studios f1": all, "studios f2": all]
    // The last is from all three, and the first from one.
    answers["list studio s1 film 1"] = like(8, 9)
    answers["list studio s2 film 1"] = like(9)
    answers["list studio s3 film 1"] = like(9)
    let library = library(liked: [1, 2])
    #expect(suggest(library, answers).map(\.id) == ["f8", "f9"])
    var following = Following()
    following[names[0]] = .down
    #expect(suggest(library, answers, following).map(\.id) == ["f9"])
    #expect(
      library.questions(
        [:], following, tried: Set(library.questions([:], following, tried: []).map(\.id))
      )
      .map(\.id) == ["list studio s1 film 1", "list studio s1 series 1"])
  }

  @Test func `a title with many subgenres counts no more than one with few`() {
    let library = library(liked: [1, 2, 3])
    let heist = Lead(.subgenre, "heist", "heist")
    let list = Answer(
      asked: now,
      found: [
        Answer.Found(work: film(8), votes: 1000, subgenres: ["heist"] + (1...19).map { "s\($0)" }),
        Answer.Found(work: film(9), votes: 1000, subgenres: ["heist"]),
      ])
    let answers = [
      "about f1": leads(heist), "about f2": leads(heist), "about f3": leads(heist),
      "list subgenre heist film 1": list,
    ]
    #expect(suggest(library, answers).map(\.id) == ["f9", "f8"])
    // One that is disliked goes last, and is still there.
    var following = Following()
    following[Lead(.subgenre, "s1", "s1")] = .down
    #expect(suggest(library, answers, following).map(\.id) == ["f9", "f8"])
  }

  @Test func `what is disliked counts without a thumb`() {
    let library = library(liked: [1], disliked: [2, 3])
    let horror = leads(Lead(.genre, "horror", "horror"))
    let list = Answer(asked: now, found: [entry(10, "horror"), entry(11)])
    #expect(
      suggest(library, ["related f1": list, "about f2": horror, "about f3": horror]).map(\.id)
        == ["f11", "f10"])
  }

  @Test func `a thumb up gives three of the five`() {
    var following = Following()
    following[director] = .up
    let found = suggest(
      library(liked: [1]),
      [
        "people f1": leads(director), "list director 7 film 1": like(10, 11, 12, 13),
        "related f1": like(20, 21, 22),
      ], following)
    #expect(found.filter { $0.lead == director }.count == 3 && found.count == 5)
  }

  @Test func `each name has a row with the rest`() {
    let library = library(liked: [1])
    let answers = [
      "people f1": leads(director), "list director 7 film 1": like(1, 10, 11, 12, 13),
    ]
    let followed = library.follow(answers, Following())
    let taste = library.taste(followed, answers, Following(), year: 2026)
    #expect(taste.next.map(\.id) == ["f10", "f11"])
    #expect(taste.rows.map { $0.works.map(\.id) } == [["f12", "f13"]])
    var following = Following()
    following[director] = .down
    let after = library.taste(followed, answers, following, year: 2026)
    #expect(after.next.isEmpty && after.rows.count == 1)
  }

  @Test func `a thumb is kept until it is taken back`() throws {
    var following = Following()
    following[director] = .down
    following[Lead(.composer, "7", "Another name")] = .up
    #expect(following.changes.map(\.thumb) == [.up])
    following.reach = .lately
    let copy = try JSONDecoder().decode(Following.self, from: JSONEncoder().encode(following))
    #expect(copy == following)
    following[director] = nil
    #expect(following.changes.isEmpty)
  }

  @Test func `the four levels of before are read as thumbs`() throws {
    let line = { (level: String, number: Int) in
      """
      {"lead": {"kind": "genre", "number": "g\(number)", "name": "G"}, "level": "\(level)"}
      """
    }
    let saved = """
      {"reach": "whole", "fame": "mixed",
       "changes": [\(line("more", 1)), \(line("less", 2)), \(line("off", 3))]}
      """
    let following = try JSONDecoder().decode(Following.self, from: Data(saved.utf8))
    #expect(following.reach == .whole && following.changes.map(\.thumb) == [.up, .down, .down])

    let one = { (kind: String, level: String) in
      """
      {"lead": {"kind": "\(kind)", "number": "7", "name": "D"}, "level": "\(level)"}
      """
    }
    let twice = """
      {"reach": "whole", "fame": "mixed",
       "changes": [\(one("director", "off")), \(one("composer", "more"))]}
      """
    let read = try JSONDecoder().decode(Following.self, from: Data(twice.utf8))
    #expect(read.changes.map(\.thumb) == [.down])
  }

  @Test func `how known is compared with the others in the list`() {
    let works = found((1...6).map(film), votes: [900, 10, 500, 20, 800, 700]).found
    #expect(
      Following.Fame.mixed.sorted(works).map(\.work.id) == ["f1", "f2", "f3", "f4", "f5", "f6"])
    #expect(Following.Fame.wellKnown.sorted(works).prefix(2).map(\.work.id) == ["f1", "f5"])
    #expect(
      Following.Fame.lesserKnown.sorted(works).prefix(3).map(\.work.id) == ["f2", "f4", "f3"])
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
    #expect(suggest(library, answers).map(\.id) == ["f15", "f14", "f16"])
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
        after.taste(followed, answers, Following(), year: 2026).next.map(\.id) == ["f10", "f12"])
    }
  }

  @Test func `the row of a series of films has only its films`() {
    let library = library(liked: [1])
    let series = Lead(.series, "3", "Example")
    let answers = [
      "series f1": leads(series), "list series 3 film 1": like(1, 10, 11, 12, 13),
      "related f1": like(20, 21, 22),
    ]
    let followed = library.follow(answers, Following())
    let rows = library.taste(followed, answers, Following(), year: 2026).rows
    #expect(rows.map(\.lead) == [series])
    #expect(Set(rows[0].works.map(\.id)).isSubset(of: ["f10", "f11", "f12", "f13"]))
  }

  @Test func `a thumb on a person counts for films and series`() {
    let library = library(liked: [1])
    var following = Following()
    following[Lead(.actor, "77", "Somebody")] = .down
    let ids = library.questions(
      Dictionary(
        uniqueKeysWithValues: library.questions([:], following, tried: []).map {
          ($0.id, Answer.nothing(now: now))
        }), following, tried: []
    ).map(\.id)
    #expect(ids == ["list actor 77 film 1", "list actor 77 series 1"])
    let answers = ["related f1": like(10, 11), "list actor 77 series 1": like(10)]
    #expect(suggest(library, answers, following).map(\.id) == ["f11", "f10"])
  }

  @Test func `more like a title ends when it is disliked`() {
    var following = Following()
    following[Lead(.title, "f1", "Film1")] = .up
    let answers = ["related f1": like(10)]
    #expect(suggest(library(liked: [1]), answers, following).map(\.id) == ["f10"])
    #expect(suggest(library(liked: [], disliked: [1]), answers, following).isEmpty)
    #expect(library(liked: [], disliked: [1]).counting(following).changes.isEmpty)
  }

  // MARK: What comes from Wikidata

  /// Each with its number at IMDb.
  func open(_ number: Int) -> Work {
    Work(
      id: "f\(number)", kind: .film, title: "Film\(number)",
      numbers: [.trakt: "\(number)", .imdb: "tt\(number)"])
  }

  /// A file with a hundred films set in the town, ten about chess, and some that are both.
  func openLibrary(liked: [Int], disliked: [Int] = []) throws -> Library {
    let films = (1...100).map { number in
      "[\"tt\(number)\",[0],[\(number % 10 == 0 ? "1" : "")]]"
    }
    // Those that have something else, so that the town is on a tenth of all.
    let others = (101...1000).map { "[\"tt\($0)\",[2]]" }
    let file = """
      {"facts":["place","subject"],"values":["Town","chess","Elsewhere"],"sites":{},
      "films":[\((films + others).joined(separator: ","))],"series":[]}
      """
    let facts =
      (liked + disliked).map {
        Fact(.seen(times: 1), "f\($0)", source: .person, changed: now - Double($0))
      } + liked.map { Fact(.answered(.like), "f\($0)", source: .person, changed: now) }
      + disliked.map { Fact(.answered(.dislike), "f\($0)", source: .person, changed: now) }
    return Library(
      facts: facts, works: (liked + disliked).map { open($0) },
      openFacts: try OpenFacts(Data(file.utf8)))
  }

  /// Everything asked and answered, with nothing in it but the titles.
  func ask(
    _ library: Library, _ following: Following = Following(), known: [Question.ID: Answer] = [:]
  ) -> (ids: [Question.ID], answers: [Question.ID: Answer]) {
    var (answers, ids) = (known, [Question.ID]())
    while case let next = library.questions(answers, following, tried: []), !next.isEmpty {
      for question in next {
        ids.append(question.id)
        let number = question.id.hasPrefix("imdb ") ? Int(question.id.dropFirst(7)) : nil
        answers[question.id] =
          number.map { found([open($0)]) } ?? .nothing(now: now)
      }
    }
    return (ids.filter { $0.hasPrefix("imdb ") }, answers)
  }

  let town = Lead(.place, "Town", "Town"), chess = Lead(.subject, "chess", "chess")

  @Test func `two about the same are followed, and the most widespread are asked for`() throws {
    let library = try openLibrary(liked: [10, 30, 200])
    let (ids, answers) = ask(library)
    // The town is on two of three as well.
    #expect(Set(library.follow(answers, Following()).map(\.lead)) == [chess, town])
    #expect(
      Set(ids) == Set([20, 40, 50, 60, 1, 2, 3, 4].map { "imdb tt\($0)" }))
    let found = suggest(library, answers)
    #expect(found.first?.lead == chess && found.first?.id == "f20")
  }

  @Test func `a place that most titles have is followed only when it is on many of the liked`()
    throws
  {
    // Two of twenty is as usual as in the file.
    let few = try openLibrary(liked: [1, 2] + Array(101...118))
    #expect(!few.follow([:], Following()).map(\.lead).contains(town))
    var following = Following()
    following[town] = .up
    #expect(few.follow([:], following).map(\.lead).contains(town))
    let many = try openLibrary(liked: Array(1...6) + Array(101...114))
    #expect(many.follow([:], Following()).map(\.lead).contains(town))
  }

  @Test func `a title that is in another answer is not asked for`() throws {
    let library = try openLibrary(liked: [10, 30, 200])
    var known = ["related f200": found([open(20), open(90)])]
    // One from before there were subgenres would be asked for again.
    for place in 0...1 { known["related f200"]?.found[place].subgenres = [] }
    let (ids, answers) = ask(library, known: known)
    #expect(!ids.contains("imdb tt20") && ids.contains("imdb tt40"))
    // The other is there too, though it was never asked for because of chess.
    let followed = library.follow(answers, Following())
    let taste = library.taste(followed, answers, Following(), year: 2026)
    let all = taste.next.map(\.id) + taste.rows.flatMap { $0.works.map(\.id) }
    #expect(all.contains("f90"))
  }

  @Test func `no more than twelve are asked for, whatever is liked`() throws {
    let library = try openLibrary(liked: [10, 30, 200])
    var following = Following()
    for lead in library.openFacts.leads { following[lead] = .up }
    #expect(ask(library, following).ids.count == 12)
    following.fame = .lesserKnown
    #expect(ask(library, following).ids.contains("imdb tt51"))
  }

  @Test func `a dislike moves what has it down, and does not take it away`() throws {
    let library = try openLibrary(liked: [200])
    let answers = ["related f200": found([open(20), open(300)])]
    #expect(suggest(library, answers).map(\.id) == ["f20", "f300"])
    var following = Following()
    following[chess] = .down
    #expect(suggest(library, answers, following).map(\.id) == ["f300", "f20"])
  }

  @Test func `what is disliked counts, and more for what is rare`() throws {
    let library = try openLibrary(liked: [200], disliked: [10, 30])
    let answers = ["related f200": found([open(20), open(300)])]
    #expect(suggest(library, answers).map(\.id) == ["f300", "f20"])
  }

  @Test func `the page of a place has what is in the library at once`() throws {
    let (known, rest) = try openLibrary(liked: [10, 30, 200]).titles(of: chess)
    #expect(known.map(\.id) == ["f10", "f30"])
    #expect(rest == ["tt20", "tt40", "tt50", "tt60", "tt70", "tt80", "tt90", "tt100"])
  }

  @Test func `the answer about a number is that title and not the series of an episode`() throws {
    let question = try #require(Question(.title("tt0000001")))
    #expect(question.request.url?.path() == "/search/imdb/tt0000001")
    let answer = { (number: String) in
      Data(
        """
        [{"type":"movie","movie":{"title":"A","year":1994,"votes":900,
        "ids":{"trakt":1,"imdb":"\(number)"}}}]
        """.utf8)
    }
    #expect(try question.read(answer("tt0000001"), now: now).0.found.map(\.work.title) == ["A"])
    #expect(try question.read(answer("tt0000002"), now: now).0.found.isEmpty)
    #expect(try question.read(Data("[]".utf8), now: now).0.found.isEmpty)
  }
}
