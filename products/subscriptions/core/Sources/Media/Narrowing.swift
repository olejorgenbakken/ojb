/// What the person has chosen to see of a list that is all there.
public struct Narrowing: Hashable, Sendable {
  public enum State: CaseIterable, Sendable { case seen, notSeen, liked }

  public var kind: Work.Kind?
  public var genre: String?
  /// The first year, such as 1990.
  public var decade: Int?
  public var country: String?
  public var role: String?
  public var state: State?

  public init() {}

  /// What can be chosen. Each of them leaves something, together with the rest that is chosen.
  public struct Options: Equatable, Sendable {
    public let kinds: Set<Work.Kind>
    public let genres: Set<String>
    public let decades: Set<Int>
    public let countries: Set<String>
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
      decades: Set(left(without: \.decade).compactMap(\.decade)),
      countries: Set(left(without: \.country).compactMap(\.country)),
      roles: Set(left(without: \.role).flatMap(\.roles)),
      states: Set(
        State.allCases.filter { state in states.contains { state.holds($0.work, library) } }))
  }

  public func titles(in titles: [Trakt.Listed], _ library: Library) -> [Trakt.Listed] {
    titles.filter { title in
      (kind == nil || title.work.kind == kind)
        && (genre.map { title.genres.contains($0) } ?? true)
        && (decade == nil || title.decade == decade)
        && (country == nil || title.country == country)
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
    }
  }
}

extension Trakt.Listed {
  fileprivate var decade: Int? { work.year.map { $0 / 10 * 10 } }
}
