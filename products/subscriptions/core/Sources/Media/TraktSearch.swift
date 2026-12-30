public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

extension Trakt {
  /// Asks for films and series with this text in the name. ``listed(_:in:)`` reads the answer.
  public static func search(for text: String) -> URLRequest {
    search("movie,show", text, limit: 20)
  }

  /// People are asked for alone, since they come last when they are asked for with the titles.
  public static func searchPeople(_ text: String) -> URLRequest {
    search("person", text, limit: 10)
  }

  /// The series of films, which Trakt has as lists of its own that are called a collection.
  public static func searchSeriesOfFilms(_ text: String) -> URLRequest {
    search("list", "\(text) collection", limit: 20)
  }

  /// What a search found that is not a title, as something suggestions can follow.
  public static func leads(in answer: Data) throws -> [Lead] {
    struct Line: Decodable {
      struct Numbers: Decodable { let trakt: Int }
      struct Person: Decodable { let name: String, ids: Numbers }
      struct List: Decodable { let name: String, type: String?, ids: Numbers }
      let person: Person?
      let list: List?
    }
    return try decoder.decode([Lenient<Line>].self, from: answer).compactMap(\.value)
      .compactMap { line in
        if let person = line.person {
          return Lead(.person, String(person.ids.trakt), person.name)
        }
        // Anybody can make a list with such a name.
        guard let list = line.list, list.type == "official",
          list.name.lowercased().hasSuffix(" collection")
        else { return nil }
        return Lead(.series, String(list.ids.trakt), String(list.name.dropLast(11)))
      }
  }

  private static func search(_ kinds: String, _ text: String, limit: Int) -> URLRequest {
    // These mean something to the search, and are ordinary characters in a name.
    let special = Set(#"\+-&|!(){}[]^"~*?:/"#)
    let query = text.map { special.contains($0) ? "\\\($0)" : String($0) }.joined()
    return request(
      "search/\(kinds)",
      [
        URLQueryItem(name: "query", value: query), URLQueryItem(name: "limit", value: "\(limit)"),
        URLQueryItem(name: "extended", value: "full"),
      ])
  }
}
