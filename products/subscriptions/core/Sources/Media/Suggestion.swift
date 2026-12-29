/// Something to see next, and what it comes from.
public struct Suggestion: Equatable, Identifiable, Sendable {
  public var id: Work.ID { work.id }
  public let work: Work
  public let from: Title
}

/// The titles that suggestions are from, chosen so that no two lead to the same things.
public struct Seeds: Equatable, Sendable {
  /// At most five.
  public var chosen: [Title] = []
  /// All that an answer was needed for, also those that led to the same as one before.
  public var asked: [Work.ID] = []
  /// What to ask about before more can be chosen.
  public var next: Title?
}

extension Library {
  /// Walks what is liked, and then what is seen without an opinion, until five are chosen or ten are
  /// asked about.
  ///
  /// - Parameters:
  ///   - related: what Trakt says is like each title, for those it has been asked about.
  ///   - isAsking: false to choose only from those, when Trakt cannot be asked.
  public func seeds(_ related: [Work.ID: [Work]], isAsking: Bool = true) -> Seeds {
    let known = titles.filter { $0.isSeen && Trakt.details(of: $0.work) != nil }
    var seeds = Seeds()
    var (reached, names) = (Set<Work.ID>(), Set<String>())
    for title in Self.mixed(known.filter { $0.opinion == .like })
      + Self.mixed(known.filter { $0.opinion == nil })
    {
      if seeds.chosen.count == 5 { break }
      let name = title.work.seriesName
      if reached.contains(title.id) || name.map(names.contains) == true { continue }
      if seeds.asked.count == 10 { break }
      if !isAsking, related[title.id] == nil { continue }
      seeds.asked.append(title.id)
      guard let works = related[title.id] else {
        seeds.next = title
        break
      }
      let leadsTo = Set(works.map(\.id))
      if works.isEmpty || seeds.chosen.contains(where: { leadsTo.contains($0.id) }) { continue }
      seeds.chosen.append(title)
      reached.formUnion(leadsTo)
      if let name { names.insert(name) }
    }
    return seeds
  }

  /// The newest first, and then old and new in an order that is the same every day.
  private static func mixed(_ titles: [Title]) -> [Title] {
    titles.prefix(1)
      + titles.dropFirst().map { (key: String($0.id.reversed()), title: $0) }
      .sorted { $0.key < $1.key }.map(\.title)
  }

  /// One from each seed in turn, at most two from each, and one of each series of films. There can be
  /// fewer than five, and never one the person has said something about.
  ///
  /// - Parameters:
  ///   - related: what Trakt says is like each of the seeds, in its order.
  ///   - seeds: those to begin from, so that what is on the page stays when others would be next.
  ///   - year: this year. What comes later cannot be seen yet.
  public func suggestions(
    _ related: [Work.ID: [Work]], from seeds: [Work.ID], year: Int
  ) -> [Suggestion] {
    // A film and a series can have the same name by chance.
    let name = { (work: Work) in work.seriesName.map { "\(work.kind) \($0)" } }
    let names = { (opinion: Fact.Opinion) in
      Set(titles.filter { $0.opinion == opinion }.compactMap { name($0.work) })
    }
    let hidden = names(.dislike).subtracting(names(.like))
    var (found, ids) = ([Suggestion](), Set<Work.ID>())
    let seeds = seeds.compactMap { self[$0] }.filter { $0.isSeen && $0.opinion != .dislike }
    for _ in 0..<2 {
      for seed in seeds where found.count < 5 {
        let best = (related[seed.id] ?? []).first { work in
          !ids.contains(work.id) && !found.contains { $0.work.sharesSeries(with: work) }
            && name(work).map(hidden.contains) != true
            && work.year ?? year <= year && !hasSaid(work)
        }
        guard let best else { continue }
        found.append(Suggestion(work: best, from: seed))
        ids.insert(best.id)
      }
    }
    return found
  }

  /// If the person has seen it, saved it or refused it.
  private func hasSaid(_ work: Work) -> Bool {
    guard let known = known(work) else { return false }
    return known.isSeen || known.isSavedForLater || known.isNotInterested
      || known.keptOpinion != nil
  }
}

extension Work {
  /// If one name is in the other, as "Example" is in "New Example". Short ones are in too many.
  fileprivate func sharesSeries(with other: Work) -> Bool {
    guard let one = seriesName, let other = other.seriesName else { return false }
    let (short, long) = one.count < other.count ? (one, other) : (other, one)
    return short == long || (short.count > 4 && " \(long) ".contains(" \(short) "))
  }

  /// What the films of a series have in common in their titles, since Trakt has no field for it.
  /// "The Example: Part Two" and "Example 3" are both "example".
  var seriesName: String? {
    guard let title = title?.lowercased() else { return nil }
    var whole = title[...]
    for mark in [":", " - ", "("] {
      if let end = whole.firstRange(of: mark), end.lowerBound > whole.startIndex {
        whole = whole[..<end.lowerBound]
      }
    }
    var words = whole.split(separator: " ")
    if words.count > 1, ["the", "a", "an"].contains(words[0]) { words.removeFirst() }
    let (parts, written) = (
      ["part", "chapter", "vol", "vol.", "volume"],
      ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
    )
    // A title that is only a number keeps it.
    while words.count > 1, let last = words.last {
      let isNumber =
        last.allSatisfy(\.isNumber)
        || ["ii", "iii", "iv", "v", "vi", "vii", "viii", "ix"].contains(last)
        || (written.contains(String(last)) && parts.contains(String(words[words.count - 2])))
      guard isNumber || parts.contains(String(last)) else { break }
      words.removeLast()
    }
    return words.isEmpty ? nil : words.joined(separator: " ")
  }
}
