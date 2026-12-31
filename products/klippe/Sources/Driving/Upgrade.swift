/// The 17 upgrades that take the place of those in `Change`, each a thing that belongs to a car. Nothing in the rules reads them yet:
/// this is what is needed to draw them.
public enum Upgrade: String, Named, CaseIterable, Sendable {
  case turbo, nitro, gearbox, tuneUp, hydraulics, noLimit
  case jets, wings, airBrake
  case chains, headlights, spoiler, gps, spareWheel
  case magnet, taximeter, satnav

  /// What it is for, which its sign tells by its shape.
  public enum Kind: String, Named, CaseIterable, Sendable { case speed, air, safety, nuts }

  public var kind: Kind {
    switch self {
    case .turbo, .nitro, .gearbox, .tuneUp, .hydraulics, .noLimit: .speed
    case .jets, .wings, .airBrake: .air
    case .chains, .headlights, .spoiler, .gps, .spareWheel: .safety
    case .magnet, .taximeter, .satnav: .nuts
    }
  }

  public var rarity: Change.Rarity {
    switch self {
    case .turbo, .tuneUp, .jets, .chains, .headlights, .magnet: .common
    case .nitro, .hydraulics, .wings, .airBrake, .spoiler, .gps, .taximeter: .uncommon
    case .gearbox, .noLimit, .satnav: .rare
    case .spareWheel: .legendary
    }
  }

  public var title: String {
    switch self {
    case .tuneUp: "Tune-up"
    case .noLimit: "No limit"
    case .airBrake: "Air brake"
    case .gps: "GPS"
    case .spareWheel: "Spare wheel"
    default: rawValue.asName
    }
  }
}
