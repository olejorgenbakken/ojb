public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

extension Trakt {
  /// Asks for films and series with this text in the name. It needs no sign-in, so it says nothing
  /// about who is asking.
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

  /// What the search found, the best match first.
  public static func found(in answer: Data) throws -> [Work] {
    try decoder.decode([Line].self, from: answer).compactMap { $0.item?.works()?.last }
  }

  /// Asks who has signed in.
  public static let accountRequest = request("users/settings", [])

  /// The `uuid` of the person, and nothing else of what Trakt says about them.
  public static func account(in answer: Data) throws -> String {
    struct Settings: Decodable {
      struct User: Decodable {
        struct Numbers: Decodable { let uuid: String }
        let ids: Numbers
      }
      let user: User
    }
    return try decoder.decode(Settings.self, from: answer).user.ids.uuid
  }
}
