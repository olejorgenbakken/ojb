public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

extension Trakt {
  /// Asks for films and series with this text in the name. ``listed(_:in:)`` reads the answer.
  public static func search(for text: String) -> URLRequest {
    // These mean something to the search, and are ordinary characters in a name.
    let special = Set(#"\+-&|!(){}[]^"~*?:/"#)
    let query = text.map { special.contains($0) ? "\\\($0)" : String($0) }.joined()
    return request(
      "search/movie,show",
      [
        URLQueryItem(name: "query", value: query), URLQueryItem(name: "limit", value: "20"),
        URLQueryItem(name: "extended", value: "full"),
      ])
  }
}
