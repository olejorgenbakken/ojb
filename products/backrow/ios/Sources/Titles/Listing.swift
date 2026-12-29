import Foundation
import Media

/// What the titles on a page have in common.
nonisolated enum Listing: Hashable {
  case person(Trakt.Person)
  case group(Trakt.Group)
  case similar(Work)

  /// All of them at once, so that the filters know what is there.
  func fetch() async throws -> [Trakt.Listed] {
    switch self {
    case .person(let person):
      async let films = Web.ask(Trakt.titles(of: person, .film)) { try Trakt.titles(.film, in: $0) }
      async let series = Web.ask(Trakt.titles(of: person, .series)) {
        try Trakt.titles(.series, in: $0)
      }
      let titles = try await (films ?? []) + (series ?? [])
      // The newest first. What has no year is often not made yet, and can wait.
      return titles.enumerated().sorted { one, other in
        (-(one.element.work.year ?? 0), one.offset) < (
          -(other.element.work.year ?? 0), other.offset
        )
      }.map(\.element)
    case .group(let group):
      async let films = Self.watched(.film, in: group)
      async let series = Self.watched(.series, in: group)
      let (one, other) = try await (films, series)
      return (0..<max(one.count, other.count)).flatMap { place in
        [one, other].compactMap { $0.indices.contains(place) ? $0[place] : nil }
      }
    case .similar(let work):
      return try await Web.ask(Trakt.related(to: work)) {
        try Trakt.listed(work.kind, in: $0).compactMap(\.self)
      } ?? []
    }
  }

  private static func watched(
    _ kind: Work.Kind, in group: Trakt.Group
  ) async throws -> [Trakt.Listed] {
    try await Web.ask(Trakt.list(kind, in: group, page: 1)) {
      try Trakt.listed(kind, in: $0).compactMap(\.self)
    } ?? []
  }

  var name: String {
    switch self {
    case .person(let person): person.name
    case .group(let group): group.name
    case .similar(let work): "Like \(work.title ?? "this")"
    }
  }
}

nonisolated extension Trakt.Group {
  var name: String {
    [genre.map(Self.name(ofSlug:)), decade.map { "\($0)s" }, country.map(Self.name(ofCountry:))]
      .compactMap(\.self).joined(separator: ", ")
  }

  /// Trakt has a name for each, but only in a list of its own.
  static func name(ofSlug slug: String) -> String {
    slug.replacing("-", with: " ").localizedCapitalized
  }

  static func name(ofCountry code: String) -> String {
    Locale(identifier: "en").localizedString(forRegionCode: code) ?? code.uppercased()
  }
}
