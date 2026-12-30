/// What kind of car it is. One is bought in the workshop and stays for the rest of the run, with the upgrades on it. Each
/// opens one door and shuts another.
public enum Model: String, CaseIterable, Codable, Sendable {
  /// The one every run starts with.
  case rally
  /// Lands also when it misses a side, and has no place on the wheels.
  case monster
  /// The multiplier starts higher, and there is no place on the roof.
  case soapbox
  /// Two places on the wheels, and one slot less.
  case trike
  /// One more jump in the air, and one part less.
  case buggy
  /// Two places on the roof, and it turns worse.
  case bus
  /// Gains speed faster and glides by itself, and the wind pushes harder.
  case paper

  static let price = 22

  public var title: String { rawValue.uppercased() }

  public var parts: Int { self == .buggy ? Feel.parts - 1 : Feel.parts }

  /// How many upgrades there is room for in all.
  public var slots: Int { self == .trike ? Run.slots - 1 : Run.slots }

  /// And there.
  public func places(_ place: Change.Place) -> Int {
    switch (self, place) {
    case (.monster, .wheels), (.soapbox, .roof): 0
    case (.trike, .wheels), (.bus, .roof): 2
    default: 1
    }
  }
}
