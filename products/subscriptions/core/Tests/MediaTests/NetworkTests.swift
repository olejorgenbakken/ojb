import Foundation
import Testing

@testable import Media

struct NetworkTests {
  let now = Date(timeIntervalSince1970: 1_798_500_000)
  let ada = Lead(.director, "1", "Ada"), bo = Lead(.actor, "2", "Bo")
  let crime = Lead(.genre, "crime", "crime")

  func film(_ number: Int, year: Int? = nil) -> Work {
    Work(
      id: "f\(number)", kind: .film, title: "Film\(number)", year: year,
      numbers: [.trakt: "\(number)"])
  }

  func library(_ films: [Work], unanswered: [Work] = []) -> Library {
    let all = films + unanswered
    return Library(
      facts: all.map { Fact(.seen(times: 1), $0.id, source: .person, changed: now) }
        + films.map { Fact(.answered(.like), $0.id, source: .person, changed: now) },
      works: all)
  }

  func leads(_ leads: Lead...) -> Answer { Answer(asked: now, leads: leads) }

  func ids(_ network: Network) -> Set<String> { Set(network.nodes.map(\.id)) }

  @Test func `a name is there when it ties two titles together`() {
    let network = library([film(1), film(2), film(3)]).network(
      ["people f1": leads(ada, bo), "people f2": leads(ada), "people f3": leads()],
      Following(), of: [.director, .actor])
    #expect(ids(network) == ["f1", "f2", "person 1"])
    #expect(network["person 1"]?.near.count == 2)
    #expect(network["f1"]?.near == ["person 1"])
  }

  @Test func `one who did two things is one, and the line says both`() {
    let same = Lead(.actor, "1", "Ada")
    let network = library([film(1), film(2)]).network(
      ["people f1": leads(ada, same), "people f2": leads(same)], Following(),
      of: [.director, .actor])
    #expect(network.nodes.count == 3)
    #expect(network.line(between: "person 1", and: "f1")?.kinds == [.director, .actor])
    #expect(network.line(between: "f2", and: "person 1")?.kinds == [.actor])
    #expect(network.line(between: "f1", and: "f2") == nil)
  }

  @Test func `a name with a thumb is there also with one title`() {
    var following = Following()
    following[bo] = .down
    let network = library([film(1)]).network(
      ["people f1": leads(ada, bo)], following, of: [.director, .actor])
    #expect(ids(network) == ["f1", "person 2"])
  }

  @Test func `only the kinds that are asked for are there`() {
    let library = library([film(1, year: 1994), film(2, year: 1996)])
    let answers = ["details f1": leads(crime), "details f2": leads(crime)]
    #expect(library.network(answers, Following(), of: [.actor]).nodes.isEmpty)
    #expect(ids(library.network(answers, Following(), of: [.genre])).contains("genre crime"))
    #expect(ids(library.network(answers, Following(), of: [.decade])).contains("decade 1990"))
  }

  @Test func `a title without an opinion is not a part of taste`() {
    let network = library([film(1)], unanswered: [film(2)]).network(
      ["people f1": leads(ada), "people f2": leads(ada)], Following(), of: [.director])
    #expect(network.nodes.isEmpty)
  }

  @Test func `the title of a page has all its names, and ties to the library`() {
    let network = library([film(1)]).network(
      ["people f1": leads(ada)], Following(), of: [.director, .actor],
      around: (film(9), [ada, bo]))
    #expect(ids(network) == ["f9", "f1", "person 1", "person 2"])
    #expect(network.nodes.first?.id == "f9")
  }

  @Test func `it asks for what is not known, and only for the kinds that are shown`() {
    let library = library([film(1)], unanswered: [film(2)])
    let ask = { (kinds: Set<Lead.Kind>) in library.networkToAsk([:], of: kinds) }
    #expect(ask([.actor, .series]).map(\.id) == ["people f1"])
    #expect(ask([.genre]).map(\.id) == ["details f1"])
    #expect(ask([.studio]).map(\.id) == ["studios f1"])
    #expect(ask([.decade]).isEmpty)
  }

  @Test func `the best tie is a maker of liked titles, and not an actor`() throws {
    let library = library([film(1), film(2), film(3)])
    let network = library.network(
      [
        "people f1": leads(bo, ada), "people f2": leads(bo, ada), "people f3": leads(bo),
      ], Following(), of: [.director, .actor])
    let best = try #require(library.bestTie(in: network))
    #expect(best.lead == ada)
    #expect(best.titles == 2)
    #expect(library.bestTie(in: .empty) == nil)
  }

  /// Sixty films by twenty people, so that there is something to untangle.
  var large: Network {
    let films = (1...60).map { film($0) }
    let answers = films.enumerated().map { place, film in
      (
        "people \(film.id)",
        leads(
          Lead(.director, "\(place % 20)", "D"), Lead(.actor, "\((place * 7 + 3) % 20)", "A"))
      )
    }
    return library(films).network(
      Dictionary(uniqueKeysWithValues: answers), Following(), of: [.director, .actor])
  }

  @Test func `none lies on another, and the places are the same each time`() {
    let network = large
    let places = network.layout()
    #expect(network.nodes.count == 80)
    #expect(places == network.layout())
    #expect(places.count == network.nodes.count)
    #expect(closest(in: network, places) > 0)
  }

  /// The least room between two of them. Less than zero when they lie on each other.
  func closest(in network: Network, _ places: [Network.Node.ID: Network.Point]) -> Double {
    var closest = Double.infinity
    for (place, one) in network.nodes.enumerated() {
      for other in network.nodes.dropFirst(place + 1) {
        let (left, right) = (places[one.id]!, places[other.id]!)
        let away = hypot(left.x - right.x, left.y - right.y)
        closest = min(closest, away - Network.radius(of: one) - Network.radius(of: other))
      }
    }
    return closest
  }

  @Test(arguments: [5, 20, 50, 80])
  func `none lies on another when some stood before the answers came`(known: Int) {
    // A hundred films with twelve names each, as when the network is opened the first time.
    let films = (1...100).map { film($0) }
    var answers: [Question.ID: Answer] = [:]
    var early: [Question.ID: Answer] = [:]
    for (place, film) in films.enumerated() {
      let people = (0..<12).map { turn -> Lead in
        let person = (place * 37 + turn * turn * 53) % 350
        return Lead(.actor, "\(person)", "A")
      }
      let answer = Answer(asked: now, leads: people)
      answers["people \(film.id)"] = answer
      if place < known { early["people \(film.id)"] = answer }
    }
    let first = library(films).network(early, Following(), of: [.actor])
    let all = library(films).network(answers, Following(), of: [.actor])
    let old = first.layout()
    let new = all.layout(keeping: old)
    #expect(!first.nodes.isEmpty && all.nodes.count > 100)
    #expect(new.count == all.nodes.count)
    #expect(closest(in: all, new) > 0)
    for node in first.nodes where all[node.id] != nil { #expect(new[node.id] == old[node.id]) }
  }

  @Test func `those that stand stay when more come`() {
    let network = large
    let old = network.layout().filter { $0.key != "f1" && $0.key != "f2" }
    let new = network.layout(keeping: old)
    #expect(new.count == network.nodes.count)
    #expect(new.filter { old[$0.key] != nil } == old)
  }
}
