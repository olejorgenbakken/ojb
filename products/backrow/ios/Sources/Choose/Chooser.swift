import Foundation
import Media
import Observation

/// Fetches the posters to choose from, a batch at a time.
@Observable
final class Chooser {
  nonisolated enum Kinds: CaseIterable {
    case all, films, series

    var name: String {
      switch self {
      case .all: "All"
      case .films: "Films"
      case .series: "Series"
      }
    }

    var kinds: [Work.Kind] {
      switch self {
      case .all: [.film, .series]
      case .films: [.film]
      case .series: [.series]
      }
    }
  }

  nonisolated struct Question: Hashable {
    var kinds = Kinds.all
    var filter = Trakt.Group()
  }

  var question = Question() { didSet { failure = nil } }
  /// Why the next ones are not there.
  private(set) var failure: String?
  private(set) var genres: [Trakt.Genre] = []
  /// Kept for each filter, so that one that is cleared shows the same as before.
  private var all: [Question: Choices] = [:]
  /// What was there when the page was opened. What was seen then need not be marked.
  private(set) var before: Library?
  /// Two answers to the same question would write over each other.
  @ObservationIgnored private var fetching: Set<Question> = []

  var choices: Choices { all[question] ?? Choices(question.kinds.kinds, in: question.filter) }

  func open(_ library: Library) {
    if before == nil { before = library }
  }

  private func fetchGenres() async {
    guard genres.isEmpty else { return }
    var found: [Trakt.Genre] = []
    for kind in Kinds.all.kinds {
      // Without them the filter still has decades and countries.
      guard let answer = try? await Web.data(for: Trakt.genres(of: kind)),
        let names = try? Trakt.genres(in: answer)
      else { return }
      found += names.filter { !found.contains($0) }
    }
    genres = found.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
  }

  /// Not tied to the row that asks, since that one can be scrolled away.
  func grow(for model: Model) {
    let question = question
    guard failure == nil, fetching.insert(question).inserted else { return }
    Task {
      do {
        try await fetch(question, for: model)
      } catch {
        if question == self.question { failure = Model.reason(error) }
      }
      fetching.remove(question)
      // With each batch until they are there.
      if failure == nil { await fetchGenres() }
    }
  }

  func retry(for model: Model) {
    failure = nil
    grow(for: model)
  }

  private func fetch(_ question: Question, for model: Model) async throws {
    var choices = all[question] ?? Choices(question.kinds.kinds, in: question.filter)
    let count = choices.batches.count
    while choices.batches.count == count, !choices.isAtEnd {
      // Which group is asked for tells Trakt something of what is marked.
      let marked = choices.batches.flatMap(\.titles).filter {
        model.isSuggesting && model.library.known($0.work)?.isSeen == true
      }
      let group = choices.next(marked: Set(marked.map(\.id)))
      while case let pages = choices.missing(from: group), !pages.isEmpty {
        for page in pages {
          let answer = try await Web.data(
            for: Trakt.list(page.kind, in: page.group, page: page.number))
          let titles = try Trakt.listed(page.kind, in: answer)
          model.posters.remember(titles.compactMap(\.self))
          choices.take(titles, from: page) { before?.known($0)?.isSeen == true }
          all[question] = choices
        }
      }
      choices.place(group)
    }
    all[question] = choices
  }

  func name(of group: Trakt.Group) -> String {
    if group == Trakt.Group() { return "Most watched" }
    let genre = group.genre.map { slug in
      genres.first { $0.slug == slug }?.name
        ?? slug.replacing("-", with: " ").localizedCapitalized
    }
    let parts = [genre, group.decade.map { "\($0)s" }, group.country.map(Self.name(ofCountry:))]
    return "Popular: \(parts.compactMap(\.self).joined(separator: ", "))"
  }

  static func name(ofCountry code: String) -> String {
    Locale(identifier: "en").localizedString(forRegionCode: code) ?? code.uppercased()
  }
}
