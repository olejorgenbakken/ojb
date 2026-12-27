import SwiftUI

/// Variants of one exercise, the best known first.
struct Family: Identifiable, Hashable {
  var id: String { name }
  let name: String, all: [Exercise]
  /// More sources have what more people do.
  var known: Int { all.reduce(0) { $0 + $1.sources.count } }
  var title: String { all.count == 1 ? all[0].name : name }
}

@Observable final class Library {
  static let shared = Library()
  private(set) var all: [Exercise] = []
  private(set) var byID: [String: Exercise] = [:]
  private var words: [String: String] = [:]

  func load() async {
    guard all.isEmpty, let url = Bundle.main.url(forResource: "exercises", withExtension: "json")
    else { return }
    let read = await Self.read(url)
    words = Dictionary(
      uniqueKeysWithValues: read.map {
        ($0.id, Self.plain(([$0.name] + $0.also).joined(separator: " | ")))
      })
    byID = Dictionary(uniqueKeysWithValues: read.map { ($0.id, $0) })
    all = read
  }
  @concurrent private static func read(_ url: URL) async -> [Exercise] {
    do {
      return try JSONDecoder().decode([Exercise].self, from: Data(contentsOf: url))
    } catch {
      fatalError("exercises.json could not be read: \(error)")
    }
  }
  private static func plain(_ text: String) -> String {
    text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
      .replacing("-", with: " ")
  }
  static func name(_ id: String) -> String { shared.byID[id]?.name ?? id }
  func families(_ list: [Exercise]) -> [Family] {
    Dictionary(grouping: list, by: \.family).map { name, all in
      Family(
        name: name, all: all.sorted { ($1.sources.count, $0.name) < ($0.sources.count, $1.name) })
    }.sorted { ($1.known, $0.name) < ($0.known, $1.name) }
  }
  func family(of exercise: Exercise) -> Family {
    families(all.filter { $0.family == exercise.family })[0]
  }
  /// Every word has to be there. A name that starts with what was written comes first.
  func find(_ text: String, in list: [Exercise]) -> [Exercise] {
    let whole = Self.plain(text).trimmingCharacters(in: .whitespaces)
    let parts = whole.split(separator: " ")
    func place(_ exercise: Exercise) -> Int {
      let name = Self.plain(exercise.name)
      return name == whole ? 0 : name.hasPrefix(whole) ? 1 : 2
    }
    return list.filter { exercise in
      parts.allSatisfy { words[exercise.id, default: ""].contains($0) }
    }
    .map { (place($0), $0) }
    .sorted { ($0.0, $1.1.sources.count, $0.1.name) < ($1.0, $0.1.sources.count, $1.1.name) }
    .map(\.1)
  }
}
