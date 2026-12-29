/// Something to see next, what it follows, and which titles that comes from.
public struct Suggestion: Equatable, Identifiable, Sendable {
  public var id: Work.ID { work.id }
  public let work: Work
  public let lead: Lead
  public let from: [Title]
  /// One of the films of the series itself, and not only like them.
  public let isInSeries: Bool
}

extension Library {
  // MARK: What to ask

  /// What to ask Trakt next: about seven titles first, and then for the lists of what they lead to,
  /// until there are five suggestions. What is off is not asked about.
  ///
  /// - Parameters:
  ///   - answers: what Trakt has said, under the id of each question.
  ///   - tried: those that could not be answered now.
  public func questions(
    _ answers: [Question.ID: Answer], _ following: Following, tried: Set<Question.ID>, year: Int
  ) -> [Question] {
    let isNew = { (question: Question) in
      answers[question.id] == nil && !tried.contains(question.id)
    }
    let first = asked(following).flatMap { work -> [Question] in
      let series = Question(.series(work))
      var questions = [Question(.groups(work)), Question(.makers(work)), series]
      // The series can be off, so that is known first.
      let isKnown = series.map { !isNew($0) } ?? true
      if isKnown, following[lead(of: work, answers)] != .off {
        questions.append(Question(.related(work)))
      }
      return questions.compactMap(\.self)
    }.filter(isNew)
    if !first.isEmpty { return first }

    let followed = follow(answers, following)
    let sorted = Following.Level.allCases.flatMap { level in
      followed.filter { following[$0.lead] == level }
    }
    var known: [Followed] = []
    var next: [Question] = []
    for followed in sorted {
      if let question = list(of: followed, following), isNew(question) {
        next.append(question)
      } else {
        known.append(followed)
      }
    }
    if suggestions(known, answers, following, year: year).count == 5,
      !sorted.prefix(5).contains(where: { one in !known.contains(one) })
    {
      return []
    }
    return Array(next.prefix(5))
  }

  /// The series of films when it is known, and otherwise the title itself.
  private func lead(of work: Work, _ answers: [Question.ID: Answer]) -> Lead {
    answers["series \(work.id)"]?.leads.first ?? Lead(.title, work.id, work.title ?? "")
  }

  /// Seven, one of each series of films.
  private func asked(_ following: Following) -> [Work] {
    let (liked, seen) = walk(following)
    var works: [Work] = []
    var names = Set<String>()
    for title in liked + seen {
      if works.count == 7 { break }
      if let name = title.work.seriesName, !names.insert(name).inserted { continue }
      works.append(title.work)
    }
    return works
  }

  private func list(of followed: Followed, _ following: Following) -> Question? {
    let lead = followed.lead
    let kinds = followed.from.compactMap { self[$0]?.work.kind }
    let kind: Work.Kind =
      lead.kind == .creator || kinds.count(where: { $0 == .series }) * 2 > kinds.count
      ? .series : .film
    return Question(.list(lead, kind), following.fame)
  }

  /// What is liked, and what is seen without an opinion, in the order they count.
  private func walk(_ following: Following) -> (liked: [Title], seen: [Title]) {
    let known = titles.filter { $0.isSeen && Trakt.details(of: $0.work) != nil }
    let liked = known.filter { $0.opinion == .like }
    let seen = known.filter { $0.opinion == nil }
    return switch following.reach {
    case .lately: (Array(liked.prefix(20)), Array(seen.prefix(20)))
    case .mixed: (Self.mixed(liked, first: 3), Self.mixed(seen, first: 3))
    case .whole: (Self.mixed(liked, first: 0), Self.mixed(seen, first: 0))
    }
  }

  /// The newest first, and then old and new in an order that is the same every day.
  private static func mixed(_ titles: [Title], first: Int) -> [Title] {
    titles.prefix(first)
      + titles.dropFirst(first).map { (key: String($0.id.reversed()), title: $0) }
      .sorted { $0.key < $1.key }.map(\.title)
  }

  // MARK: What to follow

  /// The ten strongest, and all that the person has changed. Those that are off are left out.
  public func follow(
    _ answers: [Question.ID: Answer], _ following: Following
  ) -> [Followed] {
    var (liked, seen) = walk(following)
    // Those without an opinion help only when little is liked.
    seen.removeLast(max(0, seen.count - max(0, 7 - liked.count)))
    liked += seen
    var counted: [Lead.ID: Followed] = [:]
    var order: [Lead.ID] = []
    func count(_ lead: Lead, _ id: Work.ID) {
      if counted[lead.id] == nil { order.append(lead.id) }
      counted[lead.id, default: Followed(lead: lead, from: [])].from.append(id)
    }
    for title in liked {
      for lead in answers["makers \(title.id)"]?.leads ?? [] { count(lead, title.id) }
      for lead in answers["groups \(title.id)"]?.leads ?? [] { count(lead, title.id) }
      if let year = title.work.year {
        count(Lead(.decade, String(year / 10 * 10), "\(year / 10 * 10)s"), title.id)
      }
    }
    let titles = titlesToFollow(liked, answers, following)
    for followed in titles { counted[followed.id] = followed }
    let all = order.compactMap { counted[$0] }.filter { followed in
      switch followed.lead.kind {
      // One title says little of a whole genre, and most of what everybody has seen is from there.
      case .genre, .decade: followed.from.count > 1
      case .country: followed.from.count > 1 && followed.lead.number != "us"
      default: true
      }
    }.filter { following[$0.lead] != .off }

    // So that the first five are of different kinds.
    var pools = [
      titles, all.filter { [.director, .creator].contains($0.lead.kind) },
      all.filter { $0.lead.kind == .composer }, all.filter { $0.lead.kind == .genre },
      all.filter { $0.lead.kind == .decade }, all.filter { $0.lead.kind == .country },
    ]
    var chosen: [Followed] = []
    var used = Set<Work.ID>()
    for pool in [0, 1, 3, 0, 2, 4, 1, 0, 5, 0, 0, 1, 1, 2] where chosen.count < 10 {
      // The strongest, and of two as strong the one that says something new.
      let news = { (one: Followed) in one.from.contains { !used.contains($0) } ? 1 : 0 }
      let best = pools[pool].indices.max { one, other in
        if pool == 0 { return one > other }
        let (left, right) = (pools[pool][one], pools[pool][other])
        return (left.from.count, news(left), other) < (right.from.count, news(right), one)
      }
      guard let best else { continue }
      let followed = pools[pool].remove(at: best)
      used.formUnion(followed.from)
      chosen.append(followed)
    }
    for change in following.changes
    where change.level != .off && !chosen.contains(where: { $0.id == change.lead.id }) {
      chosen.append(counted[change.lead.id] ?? Followed(lead: change.lead, from: []))
    }
    return chosen
  }

  /// At most five titles that do not lead to each other. A film in a series stands for all of it.
  private func titlesToFollow(
    _ titles: [Title], _ answers: [Question.ID: Answer], _ following: Following
  ) -> [Followed] {
    var found: [Followed] = []
    var (reached, names) = (Set<Work.ID>(), Set<String>())
    for title in titles {
      if found.count == 5 { break }
      let related = ids(answers["related \(title.id)"])
      let lead = lead(of: title.work, answers)
      if related.isEmpty && lead.kind == .title { continue }
      if following[lead] == .off { continue }
      if let place = found.firstIndex(where: { $0.id == lead.id }) {
        found[place].from.append(title.id)
        continue
      }
      let name = title.work.seriesName
      if reached.contains(title.id) || name.map(names.contains) == true
        || found.contains(where: { !related.isDisjoint(with: $0.from) })
      {
        continue
      }
      reached.formUnion(related)
      if let name { names.insert(name) }
      var from = [title.id]
      if lead.kind == .series {
        // The others that are liked in it need not have been asked about.
        let films = ids(answers["list \(lead.id) film 1"])
        from += titles.map(\.id).filter { $0 != title.id && films.contains($0) }
        reached.formUnion(films)
      }
      found.append(Followed(lead: lead, from: from))
    }
    return found
  }

  /// As they are called here, when they are in the library.
  private func ids(_ answer: Answer?) -> Set<Work.ID> {
    Set((answer?.found ?? []).map { known($0.work)?.id ?? $0.work.id })
  }

  // MARK: What to suggest

  /// One from each in turn, as many as its level allows, and one of each series of films unless it
  /// is the series that is followed. There can be fewer than five, and never one the person has said
  /// something about.
  ///
  /// - Parameters:
  ///   - followed: from ``follow(_:_:)``, so that what is on the page stays when others would be next.
  ///   - year: this year. What comes later cannot be seen yet.
  public func suggestions(
    _ followed: [Followed], _ answers: [Question.ID: Answer], _ following: Following, year: Int
  ) -> [Suggestion] {
    struct Pool {
      let lead: Lead
      let level: Following.Level
      let from: [Title]
      let works: [Work]
      let films: Set<Work.ID>
      var taken = 0
    }
    var pools = followed.compactMap { one -> Pool? in
      let level = following[one.lead]
      let from = one.from.compactMap { self[$0] }.filter { $0.isSeen && $0.opinion != .dislike }
      if level == .off || (from.isEmpty && !one.from.isEmpty) { return nil }
      let list = list(of: one, following).flatMap { answers[$0.id]?.found } ?? []
      let related = from.lazy.compactMap { answers["related \($0.id)"]?.found }.first ?? []
      let isTitle = [.title, .series].contains(one.lead.kind)
      return Pool(
        lead: one.lead, level: level, from: from,
        works: following.fame.sorted(list) + (isTitle ? following.fame.sorted(related) : []),
        films: one.lead.kind == .series ? Set(list.map(\.work.id)) : [])
    }
    pools = [.more, .normal, .less].flatMap { level in pools.filter { $0.level == level } }

    // A film and a series can have the same name by chance.
    let name = { (work: Work) in work.seriesName.map { "\(work.kind) \($0)" } }
    let names = { (opinion: Fact.Opinion) in
      Set(titles.filter { $0.opinion == opinion }.compactMap { name($0.work) })
    }
    var hidden = names(.dislike)
    if !hidden.isEmpty { hidden.subtract(names(.like)) }
    var off = Set<Work.ID>()
    for change in following.changes where change.level == .off && change.lead.kind == .series {
      // James Bond is in none of the titles of his films.
      off.formUnion(answers["list \(change.lead.id) film 1"]?.found.map(\.work.id) ?? [])
      if let name = name(Work(id: "", kind: .film, title: change.lead.name)) { hidden.insert(name) }
    }

    var found: [Suggestion] = []
    func isFree(_ work: Work, _ pool: Pool) -> Bool {
      if name(work).map(hidden.contains) == true || work.year ?? year > year || hasSaid(work)
        || off.contains(work.id)
      {
        return false
      }
      let isOwn = pool.films.contains(work.id)
      return !found.contains { other in
        if other.id == work.id { return true }
        if isOwn, pool.films.contains(other.id) { return other.lead != pool.lead }
        return other.work.sharesSeries(with: work)
          || pools.contains { $0.films.contains(work.id) && $0.films.contains(other.id) }
      }
    }
    for round in 0..<3 {
      for place in pools.indices {
        let turns = round == 0 && pools[place].level == .more ? 2 : 1
        for _ in 0..<turns where found.count < 5 && pools[place].taken < pools[place].level.most {
          let pool = pools[place]
          guard let best = pool.works.first(where: { isFree($0, pool) }) else { break }
          found.append(
            Suggestion(
              work: best, lead: pool.lead, from: pool.from,
              isInSeries: pool.films.contains(best.id)))
          pools[place].taken += 1
        }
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

extension Following.Fame {
  /// Compared with the others in the same list, since no number is much both for Norway and for crime.
  /// The third that is asked for is first, in the order of the list, and then the nearest.
  func sorted(_ found: [Answer.Found]) -> [Work] {
    if self == .mixed { return found.map(\.work) }
    let sorted = found.enumerated().sorted { one, other in
      let (left, right) = (one.element.votes, other.element.votes)
      if left == right { return one.offset < other.offset }
      return self == .wellKnown ? left > right : left < right
    }
    let third = (found.count + 2) / 3
    return (sorted.prefix(third).sorted { $0.offset < $1.offset } + sorted.dropFirst(third))
      .map(\.element.work)
  }
}

extension Work {
  /// If one name is in the other, as "Example" is in "New Example". Short ones are in too many.
  fileprivate func sharesSeries(with other: Work) -> Bool {
    guard let one = seriesName, let other = other.seriesName else { return false }
    let (short, long) = one.count < other.count ? (one, other) : (other, one)
    return short == long || (short.count > 4 && " \(long) ".contains(" \(short) "))
  }

  /// What the films of a series have in common in their titles, for when it is not known
  /// which list at Trakt it is in.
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
    // "Example Person and the Lost Thing" is one of those about Example Person.
    if let and = words.indices.first(where: { $0 > 1 && words[$0...].starts(with: ["and", "the"]) })
    {
      words = Array(words[..<and])
    }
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
