import Foundation
import Testing

@testable import Media

struct AnswersTests {
  func answer(_ id: String, _ answer: Fact.Answer, about work: String = "a", added: Double) -> Fact
  {
    Fact(
      id: id, work: work, event: .answered(answer), day: nil, source: .person,
      added: Date(timeIntervalSince1970: added))
  }

  @Test func `the newest counts, in any order, and undoing it brings back the one before`() {
    let phone = answer("1", .like, added: 1)
    let mac = answer("2", .dislike, added: 2)
    #expect(Fact.answers(in: [phone, mac], of: []) == ["a": .dislike])
    #expect(Fact.answers(in: [mac, phone], of: []) == ["a": .dislike])
    #expect(Fact.answers(in: [phone], of: []) == ["a": .like])
  }

  @Test func `two devices agree on answers from the same moment`() {
    let one = answer("1", .like, added: 1)
    let two = answer("2", .pass, added: 1)
    #expect(Fact.answers(in: [one, two], of: []) == Fact.answers(in: [two, one], of: []))
  }

  @Test func `the same film from two sources has one answer`() {
    let works = [
      Work(id: "a", kind: .film, numbers: [.imdb: "1"]),
      Work(id: "b", kind: .film, numbers: [.imdb: "1"]),
    ]
    let facts = [answer("1", .like, added: 1), answer("2", .pass, about: "b", added: 2)]
    #expect(Fact.answers(in: facts, of: works) == ["a": .pass])
  }
}
