public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// Trakt gives the address of a picture together with everything else about a title. The app keeps
/// the pictures itself, since Trakt lets nobody show them straight from there:
/// <https://developer.trakt.tv/docs/images>, 2026-12-29.
extension Trakt {
  /// Asks about a film or a series. Nothing when Trakt does not know it.
  public static func details(of work: Work) -> URLRequest? {
    let kind: String
    switch work.kind {
    case .film: kind = "movies"
    case .series: kind = "shows"
    case .game, .artist, .album, .song: return nil
    }
    // It becomes part of an address, and can come from a file one day.
    guard let number = work.numbers[.trakt].flatMap({ Int($0) }) else { return nil }
    return request("\(kind)/\(number)", [URLQueryItem(name: "extended", value: "full")])
  }

  /// Asks about a person. Nothing when it is not a number, since it becomes part of an address.
  public static func details(ofPerson number: String) -> URLRequest? {
    Int(number).map { request("people/\($0)", [URLQueryItem(name: "extended", value: "full")]) }
  }

  /// Where the poster is, or the picture of a person, from the answer to ``details(of:)`` or
  /// ``details(ofPerson:)``.
  public static func picture(in answer: Data) throws -> URL? {
    let pictures = try decoder.decode(Pictures.self, from: answer)
    return pictures.poster ?? pictures.portrait
  }

  /// Where the pictures of people are, by their number, from the answer to ``people(of:)`` or
  /// ``searchPeople(_:)``.
  public static func portraits(in answer: Data) throws -> [String: URL] {
    struct Line: Decodable {
      struct Person: Decodable {
        struct Numbers: Decodable { let trakt: Int }
        let ids: Numbers
        let pictures: Pictures
        init(from decoder: any Decoder) throws {
          ids = try decoder.container(keyedBy: Key.self).decode(Numbers.self, forKey: .ids)
          pictures = try Pictures(from: decoder)
        }
        enum Key: CodingKey { case ids }
      }
      let person: Person
    }
    struct Workers: Decodable {
      let cast: [Lenient<Line>]?
      let crew: [String: [Lenient<Line>]]?
    }
    let lines: [Lenient<Line>]
    if let found = try? decoder.decode([Lenient<Line>].self, from: answer) {
      lines = found
    } else {
      let workers = try decoder.decode(Workers.self, from: answer)
      lines = (workers.cast ?? []) + (workers.crew ?? [:]).values.flatMap(\.self)
    }
    return Dictionary(
      lines.compactMap(\.value?.person).compactMap { person in
        person.pictures.portrait.map { (String(person.ids.trakt), $0) }
      }, uniquingKeysWith: { one, _ in one })
  }

  struct Pictures: Decodable {
    struct Addresses: Decodable { let poster: [String]?, fanart: [String]?, headshot: [String]? }
    let images: Addresses?

    var poster: URL? { Self.address(images?.poster) }
    /// A wide one, without the title in it.
    var wide: URL? { Self.address(images?.fanart) }
    var portrait: URL? { Self.address(images?.headshot) }

    /// Trakt leaves out `https://`. Another place than Trakt is not asked.
    private static func address(_ found: [String]?) -> URL? {
      guard let text = found?.first, let url = URL(string: "https://\(text)"),
        url.host()?.hasSuffix(".trakt.tv") == true
      else { return nil }
      return url
    }

    init(from decoder: any Decoder) throws {
      images = try? decoder.container(keyedBy: Key.self).decode(Addresses.self, forKey: .images)
    }

    enum Key: CodingKey { case images }
  }
}
