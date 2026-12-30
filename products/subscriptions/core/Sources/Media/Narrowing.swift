/// What the person has chosen to see of a list that is all there.
public struct Narrowing: Hashable, Sendable {
  public enum State: CaseIterable, Sendable { case seen, notSeen, liked, disliked, unanswered }

  public var kind: Work.Kind?
  public var genre: String?
  public var subgenre: String?
  /// The first year, such as 1990.
  public var decade: Int?
  public var country: String?
  public var channel: String?
  public var language: String?
  public var role: String?
  public var state: State?

  public init() {}

  /// What can be chosen. Each of them leaves something, together with the rest that is chosen.
  public struct Options: Equatable, Sendable {
    public let kinds: Set<Work.Kind>
    public let genres: Set<String>
    public let subgenres: Set<String>
    public let decades: Set<Int>
    public let countries: Set<String>
    public let channels: Set<String>
    public let languages: Set<String>
    public let roles: Set<String>
    public let states: Set<State>
  }

  public func options(in titles: [Trakt.Listed], _ library: Library) -> Options {
    func left<Value>(without part: WritableKeyPath<Narrowing, Value?>) -> [Trakt.Listed] {
      var other = self
      other[keyPath: part] = nil
      return other.titles(in: titles, library)
    }
    let states = left(without: \.state)
    return Options(
      kinds: Set(left(without: \.kind).map(\.work.kind)),
      genres: Set(left(without: \.genre).flatMap(\.genres)),
      subgenres: Set(left(without: \.subgenre).flatMap(\.subgenres)),
      decades: Set(left(without: \.decade).compactMap(\.decade)),
      countries: Set(left(without: \.country).compactMap(\.country)),
      channels: Set(left(without: \.channel).compactMap(\.channel)),
      languages: Set(left(without: \.language).compactMap(\.language)),
      roles: Set(left(without: \.role).flatMap(\.roles)),
      states: Set(
        State.allCases.filter { state in states.contains { state.holds($0.work, library) } }))
  }

  public func titles(in titles: [Trakt.Listed], _ library: Library) -> [Trakt.Listed] {
    titles.filter { title in
      (kind == nil || title.work.kind == kind)
        && (genre.map { title.genres.contains($0) } ?? true)
        && (subgenre.map { title.subgenres.contains($0) } ?? true)
        && (decade == nil || title.decade == decade)
        && (country == nil || title.country == country)
        && (channel == nil || title.channel == channel)
        && (language == nil || title.language == language)
        && (role.map { title.roles.contains($0) } ?? true)
        && (state?.holds(title.work, library) ?? true)
    }
  }
}

extension Narrowing.State {
  fileprivate func holds(_ work: Work, _ library: Library) -> Bool {
    let title = library.known(work)
    return switch self {
    case .seen: title?.isSeen == true
    case .notSeen: title?.isSeen != true
    case .liked: title?.opinion == .like
    case .disliked: title?.opinion == .dislike
    case .unanswered: title?.isSeen == true && title?.opinion == nil
    }
  }
}

extension Library {
  /// How the list of all that is seen stands.
  public enum Order: String, CaseIterable, Sendable { case lastChanged, name, newest, oldest }

  /// All that is seen, with the genres and the country that Trakt has said.
  public func history(
    _ answers: [Question.ID: Answer], _ order: Order = .lastChanged
  ) -> [Trakt.Listed] {
    let listed = titles.filter(\.isSeen).map { title in
      let leads = answers["details \(title.id)"]?.leads ?? []
      return Trakt.Listed(
        work: title.work, genres: leads.filter { $0.kind == .genre }.map(\.number),
        subgenres: leads.filter { $0.kind == .subgenre }.map(\.number),
        country: leads.first { $0.kind == .country }?.number,
        channel: leads.first { $0.kind == .channel }?.number,
        language: leads.first { $0.kind == .language }?.number)
    }
    // What has no year is last both ways.
    return switch order {
    case .lastChanged: listed
    case .name:
      listed.sorted {
        ($0.work.title ?? "").localizedStandardCompare($1.work.title ?? "") == .orderedAscending
      }
    case .newest: listed.sorted { $0.work.year ?? .min > $1.work.year ?? .min }
    case .oldest: listed.sorted { $0.work.year ?? .max < $1.work.year ?? .max }
    }
  }

  /// What to ask so that all that is seen has its genres.
  public func groupsToAsk(_ answers: [Question.ID: Answer]) -> [Question] {
    titles.filter(\.isSeen).compactMap { Question.groups(of: $0.work) }
      .filter { answers[$0.id] == nil }
  }
}

extension Trakt.Listed {
  fileprivate var decade: Int? { work.year.map { $0 / 10 * 10 } }
}
