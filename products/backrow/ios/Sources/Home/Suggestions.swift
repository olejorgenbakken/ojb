import Foundation
import Media

/// What Trakt said is like a title, and when.
nonisolated struct Related: Codable {
  let asked: Date
  let works: [Work]

  var isFresh: Bool { asked > .now - 24 * 60 * 60 }
}

extension Model {
  var suggestions: [Suggestion] {
    guard isSuggesting else { return [] }
    let year = Calendar(identifier: .gregorian).component(.year, from: .now)
    return library.suggestions(related.mapValues(\.works), from: seeds, year: year)
  }

  /// Called when Home is shown. Asks Trakt about each title once a day.
  func fetchSuggestions() async {
    suggestionsFailed = nil
    guard isOpen, isSuggesting else { return }
    isLooking = true
    defer { isLooking = false }
    // What was said before is shown until there is something newer.
    if seeds.isEmpty {
      seeds = library.seeds(related.mapValues(\.works), isAsking: false).chosen.map(\.id)
    }
    var answers = related.filter(\.value.isFresh).mapValues(\.works)
    while isSuggesting, let next = library.seeds(answers).next,
      let request = Trakt.related(to: next.work)
    {
      var works: [Work] = []
      do {
        let titles = try Trakt.listed(next.work.kind, in: await Web.data(for: request))
          .compactMap(\.self)
        posters.remember(titles)
        works = titles.map(\.work)
      } catch {
        if Task.isCancelled { return }
        // One that Trakt does not know has nothing related.
        if (error as? Web.Refused)?.status != 404 {
          suggestionsFailed = Self.reason(error)
          // Without a connection, or when Trakt has had enough, the others fail too.
          if error is URLError || (error as? Web.Refused)?.status == 429 {
            answers = related.mapValues(\.works)
            break
          }
          answers[next.id] = related[next.id]?.works ?? []
          continue
        }
      }
      // It can be turned off, or everything deleted, while Trakt answers.
      guard isSuggesting, library[next.id] != nil else { return }
      related[next.id] = Related(asked: .now, works: works)
      answers[next.id] = works
    }
    let found = library.seeds(answers, isAsking: false)
    seeds = found.chosen.map(\.id)
    related = related.filter { found.asked.contains($0.key) }
    if isExample { return }
    // Without the file they are fetched again the next time.
    try? JSONEncoder().encode(related).write(to: Self.relatedFile, options: .atomic)
  }

  /// In the cache of the device, so that they are there without a connection.
  private static let relatedFile = URL.cachesDirectory.appending(path: "related.json")

  func readRelated() {
    guard isSuggesting, !isExample, let data = try? Data(contentsOf: Self.relatedFile) else {
      return
    }
    related = (try? JSONDecoder().decode([Work.ID: Related].self, from: data)) ?? [:]
  }

  func forgetRelated() throws {
    related = [:]
    suggestionsFailed = nil
    if isExample { return }
    do {
      try FileManager.default.removeItem(at: Self.relatedFile)
    } catch CocoaError.fileNoSuchFile {
      // It is gone, which is what was asked for.
    }
  }
}

extension Suggestion {
  /// It sounds like a friend, and says no more than what is known.
  var reason: String {
    from.opinion == .like
      ? "You liked \(from.work.name). Try this one."
      : "You have seen \(from.work.name). Trakt lists this one as related."
  }
}
