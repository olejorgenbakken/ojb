extension Upgrade {
  /// What it does at that level, for the workshop, where there is time to read. The page shows a spark plug for the word revs.
  /// `withWings` is for a car that glides, where the brake comes after it.
  public func effect(at level: Int, withWings: Bool = false) -> String {
    func each(_ words: String...) -> String { words[max(1, min(level, words.count)) - 1] }
    switch self {
    case .turbo: return "Each rev gives \(each("6", "7", "8")) % more speed"
    case .nitro: return each("Speeds up 30 % faster", "Speeds up 60 % faster", "Speeds up twice as fast")
    case .gearbox:
      return each("Loses only half as much speed uphill", "Loses only a quarter as much speed uphill", "Loses no speed uphill")
    case .tuneUp: return "Each spark plug gives \(each("0.3", "0.4", "0.5")) revs"
    case .hydraulics: return each("A bad landing costs only 0.15 revs", "A bad landing costs only 0.1 revs", "A bad landing costs no revs")
    case .noLimit: return "revs can go up to \(each("5", "6", "7"))"
    case .jets: return "Jumps \(each("18", "31", "44")) % higher"
    case .wings: return each("Hold to glide and fall 40 % slower", "Hold to glide and fall half as fast", "Hold to glide and fall 58 % slower")
    case .airBrake:
      return withWings ? "Let go and hold again to come down \(each("fast", "faster", "fastest"))" : "Hold in the air to come down \(each("fast", "faster", "fastest"))"
    case .chains: return "Turns \(each("30", "45", "60")) % better in rain, snow and dust"
    case .headlights: return "Lights up what is hard to see, \(each("48", "62", "80")) metres ahead"
    case .spoiler: return "The wind pushes \(each("30", "50", "70")) % less"
    case .gps:
      return each("Always three tracks to choose from", "Three tracks to choose from, and 2 more nuts at the finish", "Three tracks to choose from, and 4 more nuts at the finish")
    case .spareWheel: return "One fall in a run costs nothing"
    case .magnet: return "Pulls in nuts and spark plugs from \(each("1 metre", "2 metres", "3 metres")) further away"
    case .taximeter: return "A nut every \(each("300", "220", "150")) metres"
    case .satnav: return "Rare places show up more often"
    }
  }
}

extension Model {
  /// What is good about it, what is bad, and its places for upgrades besides the six that all have.
  public var effect: String {
    switch self {
    case .commuter: "Turns faster. Room for 6 upgrades"
    case .cart: "Fast downhill, no sliding on tilted road. Slow uphill. Room for 1 more air upgrade. No speed upgrades"
    case .monster: "Lands even if it just misses the side. Jumps 10 % shorter. Room for 1 more nut upgrade. No safety upgrades"
    case .paper: "Glides, but not in rain. Wind and hills move it more. Room for 1 more speed upgrade. No air upgrades"
    case .bus: "Long, and rolls over steps. Turns worse. Room for 2 more safety upgrades. No nut upgrades"
    case .buggy: "Jumps again in the air. Room for 1 more upgrade"
    }
  }
}
