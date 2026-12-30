import Foundation
import Media

/// What the titles on a page have in common.
nonisolated enum Listing: Hashable {
  case person(Trakt.Person)
  case group(Trakt.Group)
  case similar(Work)
  /// A series of films.
  case series(Lead)
  case studio(Lead)

  /// All of them at once, so that the filters know what is there.
  func fetch() async throws -> [Trakt.Listed] {
    switch self {
    case .person(let person):
      async let films = Web.ask(Trakt.titles(of: person, .film), isKept: true) {
        try Trakt.titles(.film, in: $0)
      }
      async let series = Web.ask(Trakt.titles(of: person, .series), isKept: true) {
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
      // Only a series has a channel.
      async let films = group.channel == nil ? Self.watched(.film, in: group) : []
      async let series = Self.watched(.series, in: group)
      let (one, other) = try await (films, series)
      return (0..<max(one.count, other.count)).flatMap { place in
        [one, other].compactMap { $0.indices.contains(place) ? $0[place] : nil }
      }
    case .studio(let lead):
      return try await Listing.group(Trakt.Group(studio: lead.number)).fetch()
    case .similar(let work):
      return try await Web.ask(Trakt.related(to: work), isKept: true) {
        try Trakt.listed(work.kind, in: $0).compactMap(\.self)
      } ?? []
    case .series(let lead):
      return try await Web.ask(Int(lead.number).map(Trakt.titles(inList:)), isKept: true) {
        try Trakt.listed(.film, in: $0).compactMap(\.self)
      } ?? []
    }
  }

  /// What a thumb on the page is about. One title has its opinion on its own page.
  var lead: Lead? {
    switch self {
    case .person(let person): Lead(.person, String(person.id), person.name)
    case .group(let group): group.lead
    case .similar: nil
    case .series(let lead), .studio(let lead): lead
    }
  }

  /// Then there can be more than what is here.
  var isMostWatched: Bool {
    switch self {
    case .group, .studio: true
    case .person, .similar, .series: false
    }
  }

  private static func watched(
    _ kind: Work.Kind, in group: Trakt.Group
  ) async throws -> [Trakt.Listed] {
    try await Web.ask(Trakt.list(kind, in: group, page: 1), isKept: true) {
      try Trakt.listed(kind, in: $0).compactMap(\.self).filter(group.holds)
    } ?? []
  }

  var name: String {
    switch self {
    case .person(let person): person.name
    case .group(let group): group.name
    case .similar(let work): "Like \(work.title ?? "this")"
    case .series(let lead), .studio(let lead): lead.name
    }
  }
}

nonisolated extension Trakt.Group {
  var name: String {
    [
      genre.map(Self.name(ofSlug:)), subgenre.map(Self.name(ofSlug:)), decade.map { "\($0)s" },
      country.map(Self.name(ofCountry:)), channel,
      language.map(Self.name(ofLanguage:)),
    ].compactMap(\.self).joined(separator: ", ")
  }

  /// Nothing when it is of more than one.
  var lead: Lead? {
    let all = [
      genre.map { Lead(.genre, $0, $0) }, subgenre.map { Lead(.subgenre, $0, $0) },
      decade.map { Lead(decade: $0) },
      country.map { Lead(.country, $0, $0) }, channel.map { Lead(.channel, $0, $0) },
      language.map { Lead(.language, $0, $0) },
    ].compactMap(\.self)
    return all.count == 1 ? all[0] : nil
  }

  /// Trakt has a name for each, but only in a list of its own.
  static func name(ofSlug slug: String) -> String {
    // The only one that is written twice.
    slug == "artificial-intelligence-a-i"
      ? "Artificial Intelligence" : slug.replacing("-", with: " ").localizedCapitalized
  }

  static func name(ofCountry code: String) -> String {
    Locale(identifier: "en").localizedString(forRegionCode: code) ?? code.uppercased()
  }

  static func name(ofLanguage code: String) -> String {
    Locale(identifier: "en").localizedString(forLanguageCode: code) ?? code.uppercased()
  }
}
