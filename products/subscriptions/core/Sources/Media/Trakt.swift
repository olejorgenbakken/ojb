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
      let known = known.filter { fact in
        guard fact.source == .service(.trakt), fact.id.hasPrefix("trakt \(account) ") else {
          return false
        }
        return switch fact.event {
        case .watched: list == .history
        case .rated: list == .ratings
        case .wanted: list == .watchlist
        case .played, .heard, .unwanted, .answered: false
        }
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
  ///   - calendar: decides which day something was watched, where the person is.
  ///   - ask: sends the request as the person, with ``Access/data(for:now:)``. It throws when the
  ///     answer is not a good one.
  ///   - fetched: told how many there are so far, after each page.
  public static func read(
    _ list: List, account: String, calendar: Calendar, now: Date,
    ask: (URLRequest) async throws -> Data, fetched: (Int) async -> Void = { _ in }
  ) async throws -> Answer {
    var works: [Work.ID: Work] = [:]
    // A page can repeat what was on the one before, when something was added in between.
    var facts: [Fact.ID: Fact] = [:]
    var order: (works: [Work.ID], facts: [Fact.ID]) = ([], [])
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
        // A season is not a work.
        if line.item?.type == "season" { continue }
        guard let item = line.item, let found = item.works(), let work = found.last,
          let fact = item.fact(
            in: list, of: account, about: work.id, calendar: calendar, now: now)
        else {
          unread.append(line.title)
          continue
        }
        for work in found where works.updateValue(work, forKey: work.id) == nil {
          order.works.append(work.id)
        }
        if facts.updateValue(fact, forKey: fact.id) == nil { order.facts.append(fact.id) }
      }
      await fetched(facts.count)
    }
    return Answer(
      works: order.works.compactMap { works[$0] }, facts: order.facts.compactMap { facts[$0] },
      unread: unread, isWhole: isWhole)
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
      let season: Int?
      let number: Int?
      let ids: Numbers
    }
    /// The number of the viewing, only in the history.
    let id: Int?
    let type: String
    let movie: Media?
    let show: Media?
    let episode: Media?
    let watchedAt: String?
    let ratedAt: String?
    let listedAt: String?
    let rating: Double?

    /// The film, the series, or the series and then the episode.
    func works() -> [Work]? {
      func work(_ media: Media, _ kind: Work.Kind, episode: Work.Episode? = nil) -> Work {
        var numbers: [Service: String] = [.trakt: String(media.ids.trakt)]
        if let imdb = media.ids.imdb, !imdb.isEmpty { numbers[.imdb] = imdb }
        return Work(
          id: "trakt \(kind.rawValue) \(media.ids.trakt)", kind: kind, title: media.title,
          year: media.year, episode: episode, numbers: numbers)
      }
      switch type {
      case "movie":
        return movie.map { [work($0, .film)] }
      case "show":
        return show.map { [work($0, .series)] }
      case "episode":
        guard let show, let episode, let season = episode.season, let number = episode.number
        else { return nil }
        let series = work(show, .series)
        return [
          series,
          work(
            episode, .episode,
            episode: Work.Episode(series: series.id, season: season, number: number)),
        ]
      default:
        return nil
      }
    }

    func fact(
      in list: List, of account: String, about work: Work.ID, calendar: Calendar, now: Date
    ) -> Fact? {
      let event: Fact.Event
      let name: String
      let moment: String?
      switch list {
      case .history:
        guard let id else { return nil }
        (event, name, moment) = (.watched(), "trakt \(account) \(id)", watchedAt)
      case .ratings:
        guard let rating else { return nil }
        // A new rating is a new fact, so two devices never disagree about one.
        name = "trakt \(account) rating \(work) \(ratedAt ?? "") \(rating)"
        (event, moment) = (.rated(outOfTen: rating), ratedAt)
      case .watchlist:
        (event, name, moment) = (.wanted, "trakt \(account) wanted \(work)", listedAt)
      }
      // Trakt says the first day of 1970 when the person did not know when.
      let time = moment.flatMap(Self.date).flatMap { $0.timeIntervalSince1970 < 86_400 ? nil : $0 }
      return Fact(
        id: name, work: work, event: event, day: time.map { Day($0, in: calendar) }, time: time,
        source: .service(.trakt), added: now)
    }

    private static func date(_ text: String) -> Date? {
      (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
        ?? (try? Date(text, strategy: .iso8601))
    }
  }
}
