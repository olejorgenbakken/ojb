/// Something to see next, what it follows, and which titles that comes from.
public struct Suggestion: Equatable, Identifiable, Sendable {
  public var id: Work.ID { work.id }
  public let work: Work
  public let lead: Lead
  public let from: [Title]
  /// One of the films of the series itself, and not only like them.
  public let isInSeries: Bool
}

/// All there is to suggest: five of the best, and more from each name.
public struct Taste: Equatable, Sendable {
  public struct Row: Equatable, Identifiable, Sendable {
    public var id: Lead.ID { lead.id }
    public let lead: Lead
    public let from: [Title]
    public let works: [Work]
  }

  public var next: [Suggestion] = []
  public var rows: [Row] = []

  public init() {}
}

extension Library {
  /// Subgenres that are followed only with a like. Trakt has "epic" on almost half of the most
  /// watched films, so it says little. The rest could be read as something private about somebody.
  private static let onlyWhenLiked: Set = [
    "epic", "boys-love-bl", "yuri", "gay-romance", "erotic-thriller", "harem",
    "reverse-harem", "sex-comedy", "political-documentary",
    "political-drama", "political-humor", "political-satire", "political-thriller",
  ]

  /// The same for what comes from Wikidata, where a name is what it is known by. `adviser-legal` read
  /// the names on 2026-12-30.
  static let openOnlyWhenLiked: Set = [
    "period 1st century", "place Jerusalem", "subject the October Revolution",
    "subject resistance movements", "subject rebellion", "subject corruption",
    "subject environmental issues", "source Ramayana", "source Ben-Hur: A Tale of the Christ",
    "source Quo Vadis", "source RuPaul's Drag Race", "source Carmilla",
    "source Lady Chatterley's Lover",
  ]

  /// Studios that are followed only with a like. They have more than 200 films and series at Trakt, or
  /// have only paid for them, so they say little. Counted on 2026-12-30.
  private static let largeStudios: Set = [
    "20th-century-fox", "amazon-mgm-studios", "amazon-studios", "aniplex", "bbc",
    "cbs-television-studios", "columbia-pictures", "dentsu", "dune-entertainment",
    "france-2-cinema", "lionsgate", "metro-goldwyn-mayer", "new-line-cinema",
    "nippon-television-network-corporation-ntv", "paramount", "sony-pictures-television",
    "studio-dragon", "studiocanal", "toei-animation", "toho-company-ltd", "tsg-entertainment",
    "tv-tokyo", "universal-pictures", "universal-television", "walt-disney-pictures",
    "warner-bros-pictures", "warner-bros-television",
  ]

  /// The same for channels, with more than 500 series there.
  private static let largeChannels: Set = [
    "ABC", "BBC One", "BBC Two", "CBS", "Channel 4", "ITV1", "NBC", "Netflix", "Prime Video",
    "TOKYO MX", "Tencent Video", "YouTube",
  ]

  // MARK: What to ask

  /// What to ask Trakt next: about seven titles that are liked and four that are not, and then for
  /// the lists of what they lead to.
  ///
  /// - Parameters:
  ///   - answers: what Trakt has said, under the id of each question.
  ///   - tried: those that could not be answered now.
  ///   - limit: what was kept without age ratings is asked for again when there is one.
  public func questions(
    _ answers: [Question.ID: Answer], _ following: Following, tried: Set<Question.ID>,
    within limit: AgeLimit = AgeLimit()
  ) -> [Question] {
    let following = counting(following)
    let isNew = { (question: Question) in
      answers[question.id]?.isWhole(within: limit) != true && !tried.contains(question.id)
    }
    let liked = asked(following).flatMap { work in
      [
        Question(.groups(work)), Question(.makers(work)), Question(.series(work)),
        Question(.related(work)),
        // One more for each title, so not of those that are disliked.
        Question(.studios(work)),
      ]
    }
    let disliked = disliked(following).prefix(4).flatMap {
      [Question(.groups($0.work)), Question(.makers($0.work))]
    }
    let first = (liked + disliked).compactMap(\.self).filter(isNew)
    if !first.isEmpty { return first }

    let followed = follow(answers, following)
    let ups = followed.filter { following[$0.lead] == .up }
    let others = followed.filter { following[$0.lead] != .up }
    // Without the list of somebody with a thumb down, nothing tells which titles are theirs.
    let downs = downs(following).map { Followed(lead: $0, from: []) }
    let next = (ups + others + downs).flatMap { one in
      one.lead.kind == .title
        ? [work(of: one.lead).flatMap { Question(.related($0)) }].compactMap(\.self)
        : lists(of: one, following)
    }.filter(isNew)
    // After the lists, since they can have some of the titles.
    return next.isEmpty ? titlesToAsk(ups + others, answers, following).filter(isNew) : next
  }

  /// The most widespread titles of each place, subject and so on that are not in the library. Each is a
  /// question of its own, so it is four from each and twelve in all, the strongest first.
  private func titlesToAsk(
    _ followed: [Followed], _ answers: [Question.ID: Answer], _ following: Following
  ) -> [Question] {
    let all = followed.filter { Lead.openKinds.contains($0.lead.kind) }.map { one in
      let numbers = kinds(of: one, following).map { kind in
        let titles = openFacts.titles(of: one.lead, kind)
        // What few have seen is further back.
        return titles.dropFirst(following.fame == .lesserKnown ? titles.count / 2 : 0)
          .filter { known(imdb: $0, kind) == nil }
      }
      return Array(Self.byTurns(numbers).prefix(4))
    }
    if all.isEmpty { return [] }
    let told = told(answers)
    var asked = Set<String>()
    return Self.byTurns(all).filter { asked.insert($0).inserted }.prefix(12)
      .filter { told[$0] == nil }.compactMap { Question(.title($0)) }
  }

  /// What Trakt has said of titles in any answer, by their numbers at IMDb.
  private func told(_ answers: [Question.ID: Answer]) -> [String: Answer.Found] {
    var told: [String: Answer.Found] = [:]
    for found in answers.values.lazy.flatMap(\.found) {
      guard let number = found.work.numbers[.imdb] else { continue }
      // An old answer can be without the age rating.
      if told[number]?.certification == nil { told[number] = found }
    }
    return told
  }

  /// The first of each, then the second of each, so that none comes last.
  static func byTurns<One>(_ lists: [[One]]) -> [One] {
    (0..<(lists.map(\.count).max() ?? 0)).flatMap { place in
      lists.compactMap { place < $0.count ? $0[place] : nil }
    }
  }

  /// Without the titles that more like them was asked for, and that then were disliked or refused.
  public func counting(_ following: Following) -> Following {
    var counting = following
    for change in following.changes where change.lead.kind == .title && change.thumb == .up {
      let title = work(of: change.lead).flatMap(known)
      if title?.opinion == .dislike || title?.isNotInterested == true {
        counting[change.lead] = nil
      }
    }
    return counting
  }

  private func downs(_ following: Following) -> [Lead] {
    following.changes.filter { $0.thumb == .down && $0.lead.isOnlyInList }
      .map(\.lead)
  }

  /// The title of a lead, which need not be in the library.
  public func work(of lead: Lead) -> Work? {
    if let known = self[lead.number] { return known.work }
    let parts = lead.number.split(separator: " ")
    guard parts.count == 3, parts[0] == "trakt", let kind = Work.Kind(rawValue: String(parts[1]))
    else { return nil }
    return Work(id: lead.number, kind: kind, title: lead.name, numbers: [.trakt: String(parts[2])])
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

  /// The titles of a name.
  private func lists(of followed: Followed, _ following: Following) -> [Question] {
    kinds(of: followed, following).compactMap {
      Question(.list(followed.lead, $0), following.fame)
    }
  }

  /// One with a thumb counts for both kinds, and the others for the kind that they were found in.
  private func kinds(of followed: Followed, _ following: Following) -> [Work.Kind] {
    let lead = followed.lead
    let kinds = followed.from.compactMap { self[$0]?.work.kind }
    let isBoth = kinds.isEmpty || following[lead] != nil
    return switch lead.kind {
    case .creator, .channel: [.series]
    case .series: [.film]
    case _ where isBoth: [.film, .series]
    default: kinds.count { $0 == .series } * 2 > kinds.count ? [.series] : [.film]
    }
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

  private func disliked(_ following: Following) -> [Title] {
    let all = titles.filter {
      $0.isSeen && $0.opinion == .dislike && Trakt.details(of: $0.work) != nil
    }
    return following.reach == .lately ? Array(all.prefix(20)) : all
  }

  // MARK: What to follow

  /// What Trakt and Wikidata have said that a title is made of.
  func parts(of title: Title, _ answers: [Question.ID: Answer]) -> [Lead] {
    var parts = ["people", "about", "studios"].flatMap {
      answers["\($0) \(title.id)"]?.leads ?? []
    }
    if let year = title.work.year { parts.append(Lead(decade: year)) }
    return parts + openFacts.leads(of: title.work)
  }

  /// How much it says that some of these titles have a name from Wikidata: nothing when it is as usual
  /// there as in the whole file, and all of it, 1, from three times as usual. Two films set in New York
  /// City say nothing among twenty, and two about chess do.
  private func meaning(of lead: Lead, on count: Int, of titles: Int) -> Double {
    let all = openFacts.titles(of: lead, .film).count + openFacts.titles(of: lead, .series).count
    guard titles > 0, all > 0 else { return 0 }
    let share = Double(count) / Double(titles)
    return min(1, max(0, (share * Double(openFacts.count) / Double(all) - 1) / 2))
  }

  /// From -1 to 1 for each name: how much more of it is liked than not. A thumb is not in it.
  private func weights(
    _ answers: [Question.ID: Answer], _ following: Following
  ) -> [String: Double] {
    var counts: [String: (liked: Double, all: Double)] = [:]
    var open: [String: Lead] = [:]
    var known = 0
    for (titles, isLiked) in [(walk(following).liked, true), (disliked(following), false)] {
      for title in titles {
        let parts = parts(of: title, answers)
        let ofFile = parts.filter { Lead.openKinds.contains($0.kind) }
        if !ofFile.isEmpty { known += 1 }
        for lead in ofFile { open[lead.key] = lead }
        for key in Set(parts.map(\.key)) {
          counts[key, default: (0, 0)].liked += isLiked ? 1 : -1
          counts[key, default: (0, 0)].all += 1
        }
      }
    }
    // One title alone says little.
    var weights = counts.mapValues { $0.liked / ($0.all + 2) }
    for (key, lead) in open {
      weights[key]? *= meaning(of: lead, on: Int(counts[key]?.all ?? 0), of: known)
    }
    return weights
  }

  /// The ten strongest, and all with a thumb up. Those with a thumb down are left out, and so is
  /// what is disliked as often as it is liked.
  public func follow(
    _ answers: [Question.ID: Answer], _ following: Following
  ) -> [Followed] {
    let following = counting(following)
    var (liked, seen) = walk(following)
    // Those without an opinion help only when little is liked.
    seen.removeLast(max(0, seen.count - max(0, 7 - liked.count)))
    liked += seen
    var counted: [Lead.ID: Followed] = [:]
    var order: [Lead.ID] = []
    for title in liked {
      for lead in parts(of: title, answers) {
        if counted[lead.id] == nil { order.append(lead.id) }
        counted[lead.id, default: Followed(lead: lead, from: [])].from.append(title.id)
      }
    }
    let titles = titlesToFollow(liked, answers, following)
    for followed in titles { counted[followed.id] = followed }
    let weights = weights(answers, following)
    let known = liked.count { !openFacts.leads(of: $0.work).isEmpty }
    let all = order.compactMap { counted[$0] }.filter { followed in
      if following[followed.lead] == .down || weights[followed.lead.key, default: 1] <= 0 {
        return false
      }
      return switch followed.lead.kind {
      // One title says little of a whole genre or of who wrote it, and most of what everybody has seen is from there.
      case .genre, .decade, .actor, .writer, .cinematographer: followed.from.count > 1
      case .country: followed.from.count > 1 && followed.lead.number != "us"
      case .subgenre: followed.from.count > 1 && !Self.onlyWhenLiked.contains(followed.lead.number)
      case .language: followed.from.count > 1 && followed.lead.number != "en"
      case .channel: followed.from.count > 1 && !Self.largeChannels.contains(followed.lead.number)
      case .studio: followed.from.count > 1 && !Self.largeStudios.contains(followed.lead.number)
      case .place, .subject, .source, .award, .period:
        followed.from.count > 1 && !Self.openOnlyWhenLiked.contains(followed.lead.id)
          && meaning(of: followed.lead, on: followed.from.count, of: known) == 1
      default: true
      }
    }

    // So that the first five are of different kinds.
    func those(_ kinds: Lead.Kind...) -> [Followed] {
      all.filter { kinds.contains($0.lead.kind) }
    }
    var pools = [
      titles, those(.director, .creator), those(.composer), those(.genre), those(.decade),
      those(.country), those(.actor), those(.subgenre), those(.writer), those(.cinematographer),
      those(.studio), those(.channel), those(.language), those(.subject), those(.place),
      those(.period), those(.source), those(.award),
    ]
    var chosen: [Followed] = []
    var used = Set<Work.ID>()
    for pool in [
      0, 1, 3, 13, 7, 0, 14, 6, 2, 8, 16, 11, 10, 15, 12, 17, 4, 9, 7, 1, 0, 5, 0, 0, 1, 1, 2,
    ]
    where chosen.count < 10 {
      // One who did two things on the same titles is one name. A studio says nothing more than
      // the channel with its name. Neither it nor what a title is based on says more than a series of
      // films that has all its titles.
      pools[pool].removeAll { one in
        chosen.contains {
          $0.lead.key == one.lead.key
            || one.lead.kind == .studio && $0.lead.kind == .channel
              && $0.lead.name == one.lead.name
            || [.studio, .source].contains(one.lead.kind) && $0.lead.kind == .series
              && Set(one.from).isSubset(of: $0.from)
        }
      }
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
    where change.thumb == .up && !chosen.contains(where: { $0.lead.key == change.id }) {
      let known = order.lazy.compactMap { counted[$0] }.first { $0.lead.key == change.id }
      chosen.append(known ?? Followed(lead: change.lead, from: []))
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
      if following[lead] == .down { continue }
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

  /// Each title gets one score from all that is known about it: which names it belongs to, what it
  /// is like, its genres, subgenres, studios, channel, decade, country and language, what Wikidata says, and every
  /// thumb. So a thumb down on
  /// a genre moves its titles down, and one that much else speaks for can still be there. Never one the person has
  /// said something about.
  ///
  /// - Parameters:
  ///   - followed: from ``follow(_:_:)``, so that what is on the page stays when others would be next.
  ///   - year: this year. What comes later cannot be seen yet.
  ///   - limit: nothing above it is suggested.
  public func taste(
    _ followed: [Followed], _ answers: [Question.ID: Answer], _ following: Following, year: Int,
    within limit: AgeLimit = AgeLimit()
  ) -> Taste {
    let following = counting(following)
    struct Pool {
      let followed: Followed
      let from: [Title]
      let films: Set<Work.ID>
      /// The best first.
      var found: [(work: Work, score: Double)]
      var taken = 0
    }
    let score = scores(followed, answers, following)
    let isFree = freedom(year: year)
    let told = followed.contains { Lead.openKinds.contains($0.lead.kind) } ? told(answers) : [:]
    let pools = followed.compactMap { one -> Pool? in
      let from = one.from.compactMap { self[$0] }.filter { $0.isSeen && $0.opinion != .dislike }
      if from.isEmpty && !one.from.isEmpty { return nil }
      // By turns, so that neither the films nor the series come last.
      let lists =
        Lead.openKinds.contains(one.lead.kind)
        ? kinds(of: one, following).map { kind in
          openFacts.titles(of: one.lead, kind).compactMap { told[$0] }
        } : lists(of: one, following).map { answers[$0.id]?.found ?? [] }
      let list = Self.byTurns(lists.map(following.fame.sorted))
      let isTitle = [.title, .series].contains(one.lead.kind)
      let related =
        (from.map(\.id) + [one.lead.number]).lazy
        .compactMap { answers["related \($0)"]?.found }.first ?? []
      let all = list + (isTitle ? following.fame.sorted(related) : [])
      var ids = Set<Work.ID>()
      let found = all.enumerated().filter {
        ids.insert($1.work.id).inserted && isFree($1.work)
          && limit.allows($1.certification, for: $1.work.kind)
      }
      // Where it stands in the list of Trakt counts too.
      .map { (work: $1.work, score: score($1) - 0.6 * Double($0) / Double(max(all.count, 10))) }
      return Pool(
        followed: one, from: from,
        films: one.lead.kind == .series ? Set(list.map(\.work.id)) : [],
        found: found.enumerated()
          .sorted { ($1.element.1, $0.offset) < ($0.element.1, $1.offset) }.map(\.element))
    }

    var taste = Taste()
    var open = pools.filter { following[$0.followed.lead] != .down }
    let isAlone = { (work: Work, pool: Pool) in
      let isOwn = pool.films.contains(work.id)
      return !taste.next.contains { other in
        if other.id == work.id { return true }
        if isOwn, pool.films.contains(other.id) { return other.lead != pool.followed.lead }
        return other.work.sharesSeries(with: work)
          || pools.contains { $0.films.contains(work.id) && $0.films.contains(other.id) }
      }
    }
    while taste.next.count < 5 {
      var best: (pool: Int, work: Work, score: Double)?
      for (place, pool) in open.enumerated()
      where pool.taken < (following[pool.followed.lead] == .up ? 3 : 2) {
        guard let first = pool.found.first(where: { isAlone($0.work, pool) }) else { continue }
        // So that the five are not all from one name.
        let score = first.score - 0.5 * Double(pool.taken)
        if best.map({ score > $0.score }) ?? true { best = (place, first.work, score) }
      }
      guard let best else { break }
      let pool = open[best.pool]
      open[best.pool].taken += 1
      taste.next.append(
        Suggestion(
          work: best.work, lead: pool.followed.lead, from: pool.from,
          isInSeries: pool.films.contains(best.work.id)))
    }
    let shown = Set(taste.next.map(\.id))
    taste.rows = pools.compactMap { pool in
      // A row that is called a series of films has only those.
      let isSeries = pool.followed.lead.kind == .series
      let works = pool.found.map(\.work).filter {
        !shown.contains($0.id) && (!isSeries || pool.films.contains($0.id))
      }.prefix(12)
      // It stays with a thumb down until the names change, so that the thumb can be undone.
      return works.isEmpty
        ? nil : Taste.Row(lead: pool.followed.lead, from: pool.from, works: Array(works))
    }
    return taste
  }

  private func scores(
    _ followed: [Followed], _ answers: [Question.ID: Answer], _ following: Following
  ) -> (Answer.Found) -> Double {
    var weights = weights(answers, following)
    // They lift nothing by themselves either, so that nothing private is guessed.
    for slug in Self.onlyWhenLiked { weights[Lead(.subgenre, slug, slug).key] = nil }
    for id in Self.openOnlyWhenLiked { weights[id] = nil }
    let value = { [weights] (lead: Lead) -> Double in
      let thumb: Double =
        switch following[lead] {
        case .up: 1
        case .down: -1
        case nil: 0
        }
      // The largest are on so many titles that they would only lift what is most common.
      let isLarge =
        lead.id == "language en"
        || lead.kind == .channel && Self.largeChannels.contains(lead.number)
      return thumb + (isLarge ? 0 : weights[lead.key, default: 0] / 2)
    }
    // The names each title belongs to, once for each name, and what its studios count.
    var names: [Work.ID: [String: Double]] = [:]
    var studios: [Work.ID: [Double]] = [:]
    for one in followed + downs(following).map({ Followed(lead: $0, from: []) })
    where one.lead.isOnlyInList {
      for found in lists(of: one, following).flatMap({ answers[$0.id]?.found ?? [] }) {
        if one.lead.kind == .studio {
          studios[found.work.id, default: []].append(value(one.lead))
          continue
        }
        // No other name says as much as one more film of a series that is liked.
        let own = one.lead.kind == .series && !one.from.isEmpty ? 0.4 : 0
        names[found.work.id, default: [:]][one.lead.key] = value(one.lead) + own
      }
    }
    var alike: [Work.ID: Double] = [:]
    for title in walk(following).liked {
      for found in answers["related \(title.id)"]?.found ?? [] {
        alike[found.work.id, default: 0] += 0.2
      }
    }
    for change in following.changes where change.lead.kind == .title {
      for found in answers["related \(change.lead.number)"]?.found ?? [] {
        alike[found.work.id, default: 0] += value(change.lead)
      }
    }
    return { found in
      let genres = found.genres.map { Lead(.genre, $0, $0) }
      let subgenres = (found.subgenres ?? []).map { Lead(.subgenre, $0, $0) }
      let open = openFacts.leads(of: found.work)
      let thumbs = (genres + subgenres + open).filter { following[$0] != nil }.map(value)
        .reduce(0, +)
      // The mean, so that one with twenty subgenres counts no more than one with two.
      let mean = { (leads: [Lead]) in
        leads.map { weights[$0.key, default: 0] }.reduce(0, +) / Double(max(1, leads.count))
      }
      // Half, as for the decade, since a war is often the subject, the time and the place at once.
      let told = Lead.openKinds.map { kind in mean(open.filter { $0.kind == kind }) / 2 }
        .reduce(0, +)
      // The best and the worst, so that one with six studios counts no more than one with two.
      let made = studios[found.work.id] ?? []
      let studio = max(0, made.max() ?? 0) + min(0, made.min() ?? 0)
      let decade = found.work.year.map { value(Lead(decade: $0)) } ?? 0
      let country = found.country.map { value(Lead(.country, $0, $0)) } ?? 0
      let channel = found.channel.map { value(Lead(.channel, $0, $0)) } ?? 0
      let language = found.language.map { value(Lead(.language, $0, $0)) } ?? 0
      return (names[found.work.id] ?? [:]).values.reduce(0, +)
        + min(1.5, alike[found.work.id, default: 0]) + thumbs + mean(genres) + mean(subgenres)
        + told + studio + decade + country
        + channel + language
    }
  }

  /// If a title can be suggested at all.
  private func freedom(year: Int) -> (Work) -> Bool {
    // A film and a series can have the same name by chance.
    let name = { (work: Work) in work.seriesName.map { "\(work.kind) \($0)" } }
    let names = { (opinion: Fact.Opinion) in
      Set(titles.filter { $0.opinion == opinion }.compactMap { name($0.work) })
    }
    var hidden = names(.dislike)
    if !hidden.isEmpty { hidden.subtract(names(.like)) }
    return { work in
      name(work).map(hidden.contains) != true && work.year ?? year <= year && !hasSaid(work)
    }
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
  func sorted(_ found: [Answer.Found]) -> [Answer.Found] {
    if self == .mixed { return found }
    let sorted = found.enumerated().sorted { one, other in
      let (left, right) = (one.element.votes, other.element.votes)
      if left == right { return one.offset < other.offset }
      return self == .wellKnown ? left > right : left < right
    }
    let third = (found.count + 2) / 3
    return (sorted.prefix(third).sorted { $0.offset < $1.offset } + sorted.dropFirst(third))
      .map(\.element)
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
