import Foundation

/// The number plates that are found, and what is counted over all runs. It is one piece in the store, so that an app that stops in the
/// middle leaves the last whole one.
public struct Wall: Codable, Equatable, Sendable {
  /// Written at the moment it was found, and never changed after it. One from before this was saved knows only its name, and some know the
  /// place, since there is no other. It gets the rest the next time it happens.
  public struct Find: Codable, Equatable, Sendable {
    public var place: Biome?
    public var day: Date?
    public var track: Int?
    /// Of the run.
    public var code: String?
    /// It rained on the track.
    public var isWet: Bool?
  }

  /// By the name of the achievement, so that one from a newer version is kept by an older.
  private var finds: [String: Find] = [:]
  /// What was found for the first time in this run, in order.
  private var new: [String] = []
  private var lostIn: Set<Biome> = []
  private var driven: Set<Model> = []

  public init() {}

  public subscript(achievement: Achievement) -> Find? { finds[achievement.rawValue] }
  public var count: Int { Achievement.allCases.count { self[$0] != nil } }
  /// The rarest first.
  public var fresh: [Achievement] {
    let all = new.compactMap(Achievement.init(rawValue:))
    return Change.Rarity.allCases.reversed().flatMap { rarity in all.filter { $0.fact.rarity == rarity } }
  }

  /// With another run nothing is new.
  public mutating func begin() { new = [] }

  /// In each frame of a track, and gives what was found for the first time. `isPaused` is when the car stands still in the middle of it.
  public mutating func follow(_ run: Run, _ game: Game, isPaused: Bool = false, on day: Date = .now) -> [Achievement] {
    lostIn.formUnion(game.deeds.lostIn)
    if game.status == .finished { driven.insert(game.model) }
    var all = run.achievements(in: game)
    if isPaused, game.isInAir { all.insert(.hover) }
    if lostIn.count == Biome.allCases.count { all.insert(.souvenir) }
    if driven.count == Model.allCases.count { all.insert(.fleet) }
    if Phenomenon.allCases.allSatisfy({ self[Achievement($0)] != nil || all.contains(Achievement($0)) }) { all.insert(.almanac) }
    let isWet = game.track.weather(at: game.car.z).contains(.rain)
    return add(all, Find(place: game.place, day: day, track: run.number, code: run.code, isWet: isWet))
  }

  /// What is done between two tracks belongs to the one that is just finished.
  public mutating func follow(_ run: Run, choosing option: Run.Option, on day: Date = .now) -> [Achievement] {
    add(run.achievements(choosing: option), between(run, on: day))
  }

  /// The car was turned three times round in the workshop.
  public mutating func turn(in run: Run, on day: Date = .now) -> [Achievement] { add([.dizzy], between(run, on: day)) }

  private func between(_ run: Run, on day: Date) -> Find {
    Find(place: run.plan.biome, day: day, track: run.number, code: run.code, isWet: run.weather(of: run.plan).contains(.rain))
  }

  private mutating func add(_ all: Set<Achievement>, _ find: Find) -> [Achievement] {
    let missing = all.filter { self[$0]?.day == nil }.sorted { $0.rawValue < $1.rawValue }
    let first = missing.filter { self[$0] == nil }
    for one in missing { finds[one.rawValue] = find }
    new += first.map(\.rawValue)
    return first
  }
}

/// What only a newer version knows is left out, and the rest is kept. Or else the next save would write over all of it.
extension Wall {
  public init(from decoder: any Decoder) throws {
    let saved = try decoder.container(keyedBy: CodingKeys.self)
    func names(_ key: CodingKeys) -> [String] { (try? saved.decode([String].self, forKey: key)) ?? [] }
    finds = try saved.decode([String: Find].self, forKey: .finds)
    new = names(.new)
    lostIn = Set(names(.lostIn).compactMap(Biome.init))
    driven = Set(names(.driven).compactMap(Model.init))
  }
}

extension Wall.Find {
  public init(from decoder: any Decoder) throws {
    let saved = try decoder.container(keyedBy: CodingKeys.self)
    place = try? saved.decode(Biome.self, forKey: .place)
    day = try? saved.decode(Date.self, forKey: .day)
    track = try? saved.decode(Int.self, forKey: .track)
    code = try? saved.decode(String.self, forKey: .code)
    isWet = try? saved.decode(Bool.self, forKey: .isWet)
  }
}

extension Wall {
  private static let key = "wall"

  public init(from store: UserDefaults) {
    self = store.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Wall.self, from: $0) } ?? Wall()
    // As the first versions saved it. It is left there, and read each time.
    for name in store.stringArray(forKey: "phenomena") ?? [] where finds[name] == nil {
      finds[name] = Find(place: Achievement(rawValue: name)?.onlyPlace)
    }
  }

  public func save(to store: UserDefaults) { if let data = try? JSONEncoder().encode(self) { store.set(data, forKey: Self.key) } }
}
