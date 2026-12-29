/// Something to see next, and what it comes from.
public struct Suggestion: Equatable, Identifiable, Sendable {
  public var id: Work.ID { work.id }
  public let work: Work
  /// The ones it is like, the best first.
  public let from: [Title]
}

extension Library {
  /// What to ask about: what was liked last, and until something is liked, what is only seen.
  public var seeds: [Title] {
    let known = titles.filter { $0.isSeen && Trakt.details(of: $0.work) != nil }
    let liked = known.filter { $0.opinion == .like }
    return Array((liked.isEmpty ? known.filter { $0.opinion == nil } : liked).prefix(5))
  }

  /// - Parameter related: what Trakt says is like each of the seeds, in its order.
  /// - Returns: those that several lead to first, and nothing that is seen, answered about or already saved for later.
  public func suggestions(_ related: [Work.ID: [Work]]) -> [Suggestion] {
    var found: [(work: Work, from: [Title], place: Int)] = []
    for seed in seeds {
      for (place, work) in (related[seed.id] ?? []).enumerated() {
        if let known = known(work), known.isSeen || known.opinion != nil || known.isSavedForLater {
          continue
        }
        if let index = found.firstIndex(where: { $0.work.id == work.id }) {
          found[index].from.append(seed)
          found[index].place = min(found[index].place, place)
        } else {
          found.append((work, [seed], place))
        }
      }
    }
    return found.enumerated().sorted { one, other in
      (-one.element.from.count, one.element.place, one.offset)
        < (-other.element.from.count, other.element.place, other.offset)
    }
    .map { Suggestion(work: $0.element.work, from: $0.element.from) }
  }
}
