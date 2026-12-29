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
    return Array(library.suggestions(related.mapValues(\.works), from: seeds).prefix(5))
  }

  /// Called when Home is shown. Asks Trakt about each title once a day.
  func fetchSuggestions() async {
    suggestionsFailed = nil
    guard isOpen, isSuggesting else { return }
    seeds = library.seeds.map(\.id)
    for seed in seeds.compactMap({ library[$0] }) where related[seed.id]?.isFresh != true {
      // It can be turned off, or everything deleted, while Trakt answers about the one before.
      guard isSuggesting, library[seed.id] != nil else { return }
      guard let request = Trakt.related(to: seed.work) else { continue }
      do {
        let titles = try Trakt.listed(seed.work.kind, in: await Web.data(for: request))
          .compactMap(\.self)
        posters.remember(titles)
        keep(titles.map(\.work), relatedTo: seed.id)
      } catch {
        if Task.isCancelled { return }
        // One that Trakt does not know has nothing related.
        if (error as? Web.Refused)?.status == 404 {
          keep([], relatedTo: seed.id)
          continue
        }
        suggestionsFailed = Self.reason(error)
        // Without a connection, or when Trakt has had enough, the others fail too.
        if error is URLError || (error as? Web.Refused)?.status == 429 { return }
      }
    }
  }

  /// In the cache of the device, so that they are there without a connection.
  private static let relatedFile = URL.cachesDirectory.appending(path: "related.json")

  func readRelated() {
    guard isSuggesting, !isExample, let data = try? Data(contentsOf: Self.relatedFile) else {
      return
    }
    related = (try? JSONDecoder().decode([Work.ID: Related].self, from: data)) ?? [:]
  }

  private func keep(_ works: [Work], relatedTo seed: Work.ID) {
    guard isSuggesting, library[seed] != nil else { return }
    related[seed] = Related(asked: .now, works: works)
    if isExample { return }
    let shown = related.filter { seeds.contains($0.key) }
    // Without the file they are fetched again the next time.
    try? JSONEncoder().encode(shown).write(to: Self.relatedFile, options: .atomic)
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
    guard let first = from.first else { return "" }
    if first.opinion != .like {
      return "You have seen \(first.work.name). Trakt lists this one as related."
    }
    if from.count > 1 {
      return "You liked \(first.work.name) and \(from[1].work.name). Both lead here."
    }
    return "You liked \(first.work.name). Try this one."
  }
}
