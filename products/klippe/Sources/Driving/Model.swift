/// What kind of car it is. One is bought in the workshop and stays for the rest of the run, with the upgrades it has room for. All that is
/// bad about anything belongs to a car, and for each place and each hazard one does well and another does not.
public enum Model: String, Named, CaseIterable, Codable, Sendable {
  /// The one every run starts with. It turns faster.
  case commuter
  /// Fast downhill and slow uphill, and it holds on where the road leans.
  case cart
  /// Lands also when it misses a side, and jumps shorter.
  case monster
  /// Glides by itself, but not in rain. The wind and the slopes take it more.
  case paper
  /// Rolls over steps, and turns worse.
  case bus
  /// One more jump in the air.
  case buggy

  public var title: String {
    switch self {
    case .cart: "Mine cart"
    case .paper: "Paper plane"
    case .buggy: "Moon buggy"
    default: rawValue.asName
    }
  }

  /// What it was called in a run or on a wall that was saved before. Nothing for one that is gone.
  init?(saved name: String) { self.init(rawValue: name == "rally" ? "commuter" : name) }

  public var rarity: Rarity {
    switch self {
    case .commuter, .monster: .common
    case .bus: .uncommon
    case .cart, .paper: .rare
    case .buggy: .legendary
    }
  }

  /// In nuts. The first one is not for sale.
  public var price: Int {
    switch self {
    case .commuter: 0
    case .cart: 16
    case .monster: 22
    case .paper, .bus: 28
    case .buggy: 36
    }
  }

  /// The place it is from. After a track there it can be for sale. The others are not in the game before their places are: Mine for the
  /// cart, Sky for the plane, Night city for the bus and the Moon for the buggy.
  public var home: Biome? { self == .monster ? .canyon : nil }

  /// How many upgrades there is room for, of any kind.
  public var slots: Int { self == .buggy ? Run.slots + 1 : Run.slots }

  /// How many more there is room for of one kind.
  public func extra(_ kind: Upgrade.Kind) -> Int {
    switch (self, kind) {
    case (.cart, .air), (.monster, .nuts), (.paper, .speed): 1
    case (.bus, .safety): 2
    default: 0
    }
  }

  /// The kind it cannot have.
  public var barred: Upgrade.Kind? {
    switch self {
    case .commuter, .buggy: nil
    case .cart: .speed
    case .monster: .safety
    case .paper: .air
    case .bus: .nuts
    }
  }

  /// Whether there is room for all of these together. Those of its own kind take its own places first.
  func holds(_ upgrades: some Collection<Upgrade>) -> Bool {
    guard !upgrades.contains(where: { $0.kind == barred }) else { return false }
    return Upgrade.Kind.allCases.reduce(0) { sum, kind in sum + max(0, upgrades.count { $0.kind == kind } - extra(kind)) } <= slots
  }
}
