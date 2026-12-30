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
  /// A place, a subject and the rest that comes from Wikidata. The page has only numbers at IMDb, so
  /// Trakt is asked about some at a time.
  case open(Lead)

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
    // Its page fetches some at a time.
    case .open: return []
    }
  }

  /// Titles by their numbers at IMDb, five questions at a time.
  ///
  /// - Returns: those that came, in the same order, the numbers that were answered, also when Trakt does
  ///   not have the title, and why the others were not.
  static func fetch(
    _ numbers: ArraySlice<String>
  ) async -> (titles: [Trakt.Listed], answered: Set<String>, failure: (any Error)?) {
    var (titles, answered) = ([Trakt.Listed](), Set<String>())
    var rest = numbers
    while !rest.isEmpty {
      let next = rest.prefix(5)
      rest = rest.dropFirst(5)
      let found = await withTaskGroup { group in
        for number in next {
          group.addTask {
            let shared = Shared.imdb(number)
            return (number, await Web.page(shared.request) { try shared.titles(in: $0) })
          }
        }
        var found: [String: Result<[Trakt.Listed]?, any Error>] = [:]
        for await (number, answer) in group { found[number] = answer }
        return found
      }
      var failure: (any Error)?
      for number in next {
        switch found[number] {
        case .success(let some):
          answered.insert(number)
          // The number of an episode gives its series, which is another title.
          titles += (some ?? []).filter { $0.work.numbers[.imdb] == number }
        case .failure(let error): failure = error
        case nil: break
        }
      }
      if let failure { return (titles, answered, failure) }
    }
    return (titles, answered, nil)
  }

  /// What a thumb on the page is about. One title has its opinion on its own page.
  var lead: Lead? {
    switch self {
    case .person(let person): Lead(.person, String(person.id), person.name)
    case .group(let group): group.lead
    case .similar: nil
    case .series(let lead), .studio(let lead), .open(let lead): lead
    }
  }

  /// Then there can be more than what is here.
  var isMostWatched: Bool {
    switch self {
    case .group, .studio: true
    case .person, .similar, .series, .open: false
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
    case .open(let lead): lead.shownName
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
