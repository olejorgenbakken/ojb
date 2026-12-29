import Foundation
import Media

extension Model {
  var suggestions: [Suggestion] { Array(library.suggestions(related).prefix(5)) }

  /// Asks Trakt about each title once, until the app is started again.
  func fetchSuggestions() async {
    suggestionsFailed = nil
    for seed in library.seeds where related[seed.id] == nil {
      guard let request = Trakt.related(to: seed.work) else { continue }
      do {
        let titles = try Trakt.listed(seed.work.kind, in: await Web.data(for: request))
          .compactMap(\.self)
        posters.remember(titles)
        related[seed.id] = titles.map(\.work)
      } catch {
        if !Task.isCancelled { suggestionsFailed = Self.reason(error) }
        return
      }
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
