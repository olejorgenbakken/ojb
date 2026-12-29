public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// Reads what a person has watched, rated and wants to watch from Trakt.
///
/// The addresses and answers are from <https://developer.trakt.tv/openapi.json>, 2026-12-28.
public enum Trakt {
  /// Public by design: it stands in the address of every sign-in. There is no secret beside it.
  static let clientID = "USM_JoGj3zTkxuSPMrBR4pPoND-wyy5O3JYbumhuDwU"
  /// Registered at Trakt in exactly this form. Only for the app in development, since Trakt wants
  /// an https address before everybody can sign in.
  static let returnAddress = "\(returnScheme)://trakt"
  public static let returnScheme = "ojb-media"

  public enum List: String, CaseIterable, Sendable {
    case history, ratings, watchlist

    /// The name of the event it tells of.
    fileprivate var event: String {
      switch self {
      case .history: "seen"
      case .ratings: "rated"
      case .watchlist: "wanted"
      }
    }
  }

  /// Everything one list holds.
  public struct Answer: Equatable, Sendable {
    public var works: [Work] = []
    public var facts: [Fact] = []
    /// The title of each thing that could not be read, or nothing when it has none. The person is
    /// told, since the rest is saved.
    public var unread: [String?] = []
    /// If the list was read to its end.
    var isWhole = false

    /// The facts from before that the person has taken away at Trakt since. None when something in
    /// the list could not be read, since it can be one of these.
    public func gone(
      from known: some Sequence<Fact>, in list: List, of account: String
    ) -> Set<Fact.ID> {
      guard isWhole, unread.isEmpty else { return [] }
      let known = known.filter {
        $0.source == .service(.trakt) && $0.id.hasPrefix("trakt \(account) \(list.event) ")
      }
      return Set(known.map(\.id)).subtracting(facts.map(\.id))
    }
  }

  public enum Failure: Error {
    /// The list went on after a thousand pages, which is a quarter of a million things.
    case endless
  }

  /// Reads a whole list, page by page until one is empty. The counts Trakt sends are not always right.
  ///
  /// - Parameters:
  ///   - account: the `uuid` Trakt has for the person, so that two accounts never share a record.
  ///   - ask: sends the request as the person, with ``Access/data(for:now:)``. It throws when the
  ///     answer is not a good one.
  ///   - fetched: told how many lines there are so far, after each page.
  public static func read(
    _ list: List, account: String, now: Date,
    ask: (URLRequest) async throws -> Data, fetched: (Int) async -> Void = { _ in }
  ) async throws -> Answer {
    var works: [Work.ID: Work] = [:]
    var order: [Work.ID] = []
    // The lines about each title. A page can repeat what was on the one before, when something was
    // added in between.
    var lines: [Work.ID: Set<String>] = [:]
    var ratings: [Work.ID: Double] = [:]
    var count = 0
    var unread: [String?] = []
    var last: Data?
    var isWhole = false
    for page in 1... {
      if page > 1000 { throw Failure.endless }
      let data = try await ask(request(for: list, page: page))
      // The same page again: the list does not follow the number, and would never end.
      if data == last { break }
      last = data
      let items = try decoder.decode([Line].self, from: data)
      if items.isEmpty {
        isWhole = true
        break
      }
      for line in items {
        // A rating of a season or an episode is not one of the series.
        if let type = line.item?.type, type == "season" || (type == "episode" && list == .ratings) {
          continue
        }
        guard let item = line.item, let work = item.work, let name = item.name(in: list) else {
          unread.append(line.title)
          continue
        }
        if works.updateValue(work, forKey: work.id) == nil { order.append(work.id) }
        if lines[work.id, default: []].insert(name).inserted { count += 1 }
        ratings[work.id] = item.rating
      }
      await fetched(count)
    }
    let facts = order.compactMap { work -> Fact? in
      let event: Fact.Event? =
        switch list {
        case .history: .seen(times: lines[work]?.count ?? 1)
        case .ratings: ratings[work].map { .rated(outOfTen: $0) }
        case .watchlist: .wanted
        }
      return event.map {
        Fact($0, work, source: .service(.trakt), account: account, changed: now)
      }
    }
    return Answer(
      works: order.compactMap { works[$0] }, facts: facts, unread: unread, isWhole: isWhole)
  }

  /// Trakt writes `watched_at` where Swift has `watchedAt`.
  static var decoder: JSONDecoder {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return decoder
  }

  static func request(for list: List, page: Int) -> URLRequest {
    request(
      "sync/\(list.rawValue)",
      [URLQueryItem(name: "page", value: "\(page)"), URLQueryItem(name: "limit", value: "250")])
  }

  static func request(_ path: String, _ query: [URLQueryItem]) -> URLRequest {
    var address = URLComponents(string: "https://api.trakt.tv/\(path)")!
    if !query.isEmpty { address.queryItems = query }
    // A plus is a space to many servers, and Foundation lets it stand.
    address.percentEncodedQuery = address.percentEncodedQuery?.replacing("+", with: "%2B")
    var request = URLRequest(url: address.url!)
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("2", forHTTPHeaderField: "trakt-api-version")
    request.setValue(clientID, forHTTPHeaderField: "trakt-api-key")
    return request
  }
}

extension Trakt {
  /// One thing on a page. One that is wrong does not stop the others.
  struct Line: Decodable {
    struct Name: Decodable {
      struct Media: Decodable { let title: String? }
      let movie: Media?
      let show: Media?
    }
    let item: Item?
    let title: String?

    init(from decoder: any Decoder) {
      item = try? Item(from: decoder)
      let name = try? Name(from: decoder)
      title = name?.movie?.title ?? name?.show?.title
    }
  }

  struct Item: Decodable {
    struct Media: Decodable {
      // The number from TMDB is there too. It may not be saved, so it is not read.
      struct Numbers: Decodable {
        let trakt: Int
        let imdb: String?
      }
      let title: String?
      let year: Int?
      let ids: Numbers
    }
    /// The number of the viewing, only in the history.
    let id: Int?
    let type: String
    let movie: Media?
    let show: Media?
    let rating: Double?

    /// The film or the series. An episode is its series.
    var work: Work? {
      let (media, kind): (Media?, Work.Kind) = type == "movie" ? (movie, .film) : (show, .series)
      guard let media, ["movie", "show", "episode"].contains(type) else { return nil }
      return Work(media, kind: kind)
    }

    /// What tells this line from the others about the same title.
    func name(in list: List) -> String? {
      switch list {
      case .history: id.map(String.init)
      case .ratings: rating.map { _ in "" }
      case .watchlist: ""
      }
    }
  }
}

extension Work {
  init(_ media: Trakt.Item.Media, kind: Kind) {
    var numbers: [Service: String] = [.trakt: String(media.ids.trakt)]
    if let imdb = media.ids.imdb, !imdb.isEmpty { numbers[.imdb] = imdb }
    self.init(
      id: "trakt \(kind.rawValue) \(media.ids.trakt)", kind: kind, title: media.title,
      year: media.year, numbers: numbers)
  }
}
