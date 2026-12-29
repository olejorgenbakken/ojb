import Foundation
import Media

/// What Trakt has about a title beyond its name. It is kept while the page is open, and not saved.
struct More {
  var details: Trakt.Details?
  var people: [Trakt.Credit] = []
  var similar: [Trakt.Listed] = []
  var studios: [String] = []
  var seasons: [Trakt.Season] = []

  var isEmpty: Bool { details == nil && people.isEmpty && similar.isEmpty }

  /// Why a part is not there, when the others are.
  var missing: (any Error)?

  /// All at once, so that the page is filled in one time and nothing moves after that.
  ///
  /// - Throws: only when there is nothing to show for it.
  static func fetch(_ work: Work) async throws -> More {
    async let details = Web.part(Trakt.details(of: work), Trakt.details(in:))
    async let people = Web.part(Trakt.people(of: work), Trakt.people(in:))
    async let similar = Web.part(Trakt.related(to: work)) {
      try Trakt.listed(work.kind, in: $0).compactMap(\.self)
    }
    async let studios = Web.part(Trakt.studios(of: work), Trakt.studios(in:))
    async let seasons = Web.part(Trakt.seasons(of: work), Trakt.seasons(in:))
    var more = More()
    var failures: [any Error] = []
    func read<Part>(_ part: Result<Part?, any Error>) -> Part? {
      do { return try part.get() } catch {
        failures.append(error)
        return nil
      }
    }
    more.details = read(await details)
    more.people = read(await people) ?? []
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
  static func ask<Answer: Sendable>(
    _ request: URLRequest?, _ read: @Sendable (Data) throws -> Answer
  ) async throws -> Answer? {
    guard let request else { return nil }
    do {
      return try read(await data(for: request))
    } catch let error as Refused where error.status == 404 {
      return nil
    }
  }

  static func part<Answer: Sendable>(
    _ request: URLRequest?, _ read: @Sendable (Data) throws -> Answer
  ) async -> Result<Answer?, any Error> {
    do { return .success(try await ask(request, read)) } catch { return .failure(error) }
  }
}
