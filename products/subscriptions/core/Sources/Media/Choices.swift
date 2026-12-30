extension Trakt {
  /// What the titles in a list have in common. With nothing said it is all of them.
  public struct Group: Hashable, Sendable {
    /// As Trakt writes it in an address.
    public var genre: String?
    public var subgenre: String?
    /// The first year, such as 1990.
    public var decade: Int?
    /// Two small letters.
    public var country: String?
    /// As Trakt writes it in an address, such as `studio-ghibli`.
    public var studio: String?
    /// The name of it, since Trakt has nothing else with a series.
    public var channel: String?
    /// Two small letters.
    public var language: String?

    public init(
      genre: String? = nil, subgenre: String? = nil, decade: Int? = nil, country: String? = nil,
      studio: String? = nil, channel: String? = nil, language: String? = nil
    ) {
      self.genre = genre
      self.subgenre = subgenre
      self.decade = decade
      self.country = country
      self.studio = studio
      self.channel = channel
      self.language = language
    }

    /// If a title from the list is in the group. Trakt gives all titles for a channel that it does not
    /// know, and those where it is one of several. A language only has to be spoken.
    public func holds(_ title: Listed) -> Bool {
      (channel == nil || title.channel == channel)
        && (language == nil || title.language == language)
    }
  }
}

extension Lead {
  /// What the most watched titles of it are asked for with. Nothing for the rest.
  public var group: Trakt.Group? {
    switch kind {
    case .genre: Trakt.Group(genre: number)
    case .subgenre: Trakt.Group(subgenre: number)
    case .decade: Trakt.Group(decade: Int(number))
    case .country: Trakt.Group(country: number)
    case .studio: Trakt.Group(studio: number)
    case .channel: Trakt.Group(channel: number)
    case .language: Trakt.Group(language: number)
    case .series, .title, .person, .director, .creator, .writer, .cinematographer, .composer,
      .actor, .place, .subject, .source, .award, .period:
      nil
    }
  }
}

/// The posters to choose from. It only grows at the end, so that nothing moves under a finger, and
/// what comes next follows what is marked. It is worked out here and sent nowhere, but the group
/// that is asked for is seen by Trakt.
public struct Choices: Sendable {
  public struct Batch: Identifiable, Sendable {
    public let id: Int
    public let group: Trakt.Group
    public let titles: [Trakt.Listed]
  }

  /// One page of one list.
  public struct Page: Hashable, Sendable {
    public let kind: Work.Kind
    public let group: Trakt.Group
    public let number: Int
  }

  private struct Source: Hashable { let kind: Work.Kind, group: Trakt.Group }
  private struct Pool {
    var titles: [Trakt.Listed] = []
    var page = 1
    var isAtEnd = false
  }

  public static let size = 30
  public private(set) var batches: [Batch] = []
  /// There is nothing more to ask for.
  public private(set) var isAtEnd = false
  private let kinds: [Work.Kind]
  private let filter: Trakt.Group
  private var pools: [Source: Pool] = [:]
  private var shown: Set<Work.ID> = []
  private var used: Set<Trakt.Group> = []

  /// - Parameter filter: what the person has chosen. Then everything is from there.
  public init(_ kinds: [Work.Kind], in filter: Trakt.Group) {
    self.kinds = kinds
    self.filter = filter
  }

  /// The group the next ones are from: a genre or a decade that much is marked in, and every other
  /// time what everybody has seen, so that one genre does not take over.
  public func next(marked: Set<Work.ID>) -> Trakt.Group {
    if filter != Trakt.Group() || batches.count < 2 || !batches.count.isMultiple(of: 2) {
      return filter
    }
    var counts: [Trakt.Group: Int] = [:]
    for title in batches.flatMap(\.titles) where marked.contains(title.id) {
      for genre in title.genres { counts[Trakt.Group(genre: genre), default: 0] += 1 }
      if let year = title.work.year { counts[Trakt.Group(decade: year / 10 * 10), default: 0] += 1 }
    }
    let best = counts.filter { $0.value > 1 && !used.contains($0.key) }.max { one, other in
      (one.value, Self.name(other.key)) < (other.value, Self.name(one.key))
    }
    return best?.key ?? filter
  }

  private static func name(_ group: Trakt.Group) -> String {
    "\(group.genre ?? "") \(group.decade ?? 0)"
  }

  /// What must be fetched before there is a full batch from the group.
  public func missing(from group: Trakt.Group) -> [Page] {
    let share = (Self.size + kinds.count - 1) / kinds.count
    return kinds.compactMap { kind in
      let pool = pools[Source(kind: kind, group: group)] ?? Pool()
      if pool.isAtEnd || pool.titles.filter({ !shown.contains($0.id) }).count >= share {
        return nil
      }
      return Page(kind: kind, group: group, number: pool.page)
    }
  }

  /// - Parameter hidden: those that were seen before, which there is no need to mark.
  public mutating func take(
    _ answer: [Trakt.Listed?], from page: Page, hidden: (Work) -> Bool
  ) {
    let source = Source(kind: page.kind, group: page.group)
    var pool = pools[source] ?? Pool()
    guard pool.page == page.number else { return }
    pool.page += 1
    // A list that gives the same page each time has no end of its own.
    pool.isAtEnd = answer.isEmpty || page.number >= 50
    var known = Set(pool.titles.map(\.id))
    pool.titles += answer.compactMap(\.self).filter {
      !shown.contains($0.id) && !hidden($0.work) && known.insert($0.id).inserted
    }
    pools[source] = pool
  }

  /// Puts the next batch at the end: a film, a series, a film, as far as there are both.
  public mutating func place(_ group: Trakt.Group) {
    var lists = kinds.map { kind in
      (pools[Source(kind: kind, group: group)]?.titles ?? []).filter { !shown.contains($0.id) }[...]
    }
    var titles: [Trakt.Listed] = []
    while titles.count < Self.size, lists.contains(where: { !$0.isEmpty }) {
      for index in lists.indices where titles.count < Self.size {
        if let title = lists[index].popFirst() { titles.append(title) }
      }
    }
    if group != filter { used.insert(group) }
    if titles.isEmpty {
      if group == filter { isAtEnd = true }
      return
    }
    shown.formUnion(titles.map(\.id))
    batches.append(Batch(id: batches.count, group: group, titles: titles))
  }
}
