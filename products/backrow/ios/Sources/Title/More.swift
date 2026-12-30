import Foundation
import Media

/// What Trakt has about a title beyond its name. The answers are kept in the cache, see `Web`.
struct More {
  var details: Trakt.Details?
  var people: [Trakt.Credit] = []
  var portraits: [String: URL?] = [:]
  /// Who made it and who is in it, and the series of films it is in.
  var names: [Lead] = []
  var series: Lead?
  var similar: [Trakt.Listed] = []
  var studios: [String] = []
  var seasons: [Trakt.Season] = []
  var links: [Trakt.Link] = []

  var isEmpty: Bool { details == nil && people.isEmpty && similar.isEmpty }

  /// Why a part is not there, when the others are.
  var missing: (any Error)?

  /// All at once, so that the page is filled in one time and nothing moves after that.
  ///
  /// - Throws: only when there is nothing to show for it.
  static func fetch(_ work: Work) async throws -> More {
    async let details = Web.page(Trakt.details(of: work)) {
      (try Trakt.details(in: $0), try Trakt.links(work.kind, in: $0))
    }
    async let people = Web.page(Trakt.people(of: work)) {
      (
        try Trakt.people(in: $0), try Trakt.makers(of: work.kind, in: $0, cast: 10),
        try Trakt.portraits(in: $0)
      )
    }
    async let similar = Web.page(Trakt.related(to: work)) {
      try Trakt.listed(work.kind, in: $0).compactMap(\.self)
    }
    async let studios = Web.page(Trakt.studios(of: work), Trakt.studios(in:))
    async let seasons = Web.page(Trakt.seasons(of: work), Trakt.seasons(in:))
    async let series = Web.page(Trakt.officialLists(of: work), Trakt.seriesOfFilms(in:))
    var more = More()
    var failures: [any Error] = []
    func read<Part>(_ part: Result<Part?, any Error>) -> Part? {
      do { return try part.get() } catch {
        failures.append(error)
        return nil
      }
    }
    if let (details, links) = read(await details) { (more.details, more.links) = (details, links) }
    (more.people, more.names, more.portraits) = read(await people) ?? ([], [], [:])
    more.series = read(await series) ?? nil
    more.similar = read(await similar) ?? []
    more.studios = read(await studios) ?? []
    more.seasons = read(await seasons) ?? []
    more.missing = failures.first
    if let failure = failures.first, more.isEmpty { throw failure }
    return more
  }
}

nonisolated extension Web {
  /// - Returns: nothing when there is nothing to ask, or when Trakt does not have it.
  @concurrent static func ask<Answer: Sendable>(
    _ request: URLRequest?, isKept: Bool = false,
    _ read: @escaping @Sendable (Data) throws -> Answer
  ) async throws -> Answer? {
    guard let request else { return nil }
    do {
      return try await isKept ? kept(request, read) : read(data(for: request))
    } catch let error as Refused where error.status == 404 {
      return nil
    }
  }

  static func part<Answer: Sendable>(
    _ request: URLRequest?, _ read: @escaping @Sendable (Data) throws -> Answer
  ) async -> Result<Answer?, any Error> {
    do { return .success(try await ask(request, read)) } catch { return .failure(error) }
  }

  /// A part of a page, from the last time when it is there.
  static func page<Answer: Sendable>(
    _ request: URLRequest?, _ read: @escaping @Sendable (Data) throws -> Answer
  ) async -> Result<Answer?, any Error> {
    do { return .success(try await ask(request, isKept: true, read)) } catch {
      return .failure(error)
    }
  }
}
