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

  /// All at once, so that the page is filled in one time and nothing moves after that.
  static func fetch(_ work: Work) async throws -> More {
    async let details = Web.ask(Trakt.details(of: work), Trakt.details(in:))
    async let people = Web.ask(Trakt.people(of: work), Trakt.people(in:))
    async let similar = Web.ask(Trakt.related(to: work)) {
      try Trakt.listed(work.kind, in: $0).compactMap(\.self)
    }
    async let studios = Web.ask(Trakt.studios(of: work), Trakt.studios(in:))
    async let seasons = Web.ask(Trakt.seasons(of: work), Trakt.seasons(in:))
    return try await More(
      details: details, people: people ?? [], similar: similar ?? [], studios: studios ?? [],
      seasons: seasons ?? [])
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
}
