extension Change {
  /// What it does, for the list after a track, where there is time to read.
  public var effect: String {
    switch self {
    case .turbo: "Higher top speed"
    case .steering: "Turns better. × starts 0.25 lower, at most 2"
    case .springs: "Jumps higher"
    case .airjump: "One more jump in the air for each level"
    case .wings: "Glides while jump is held"
    case .tripod: "Jumps higher, turns worse"
    case .spoiler: "Bends give more speed, for longer"
    case .splash: "Speed and nuts in all weather except clear"
    case .lamps: "Shows how many choices are left"
    case .sail: "Side wind gives speed, strong wind pushes less"
    case .rumble: "The edge is felt just before it comes"
    case .camper: "Higher × after new places"
    case .magnet: "Pulls nuts and × to the car"
    case .priority: "Keeps some × after a fall"
    case .junction: "Always three tracks to choose from"
    case .piston: "Landings in a row are boosts"
    case .rocket: "Each air jump is a boost"
    case .scrap: "Wind pushes less for each lost part"
    case .streak: "Landings in a row raise ×"
    case .dynamo: "Boosts put a part back, twice a track"
    case .echo: "Each boost counts more than once"
    case .radar: "Nuts for boosts at high speed"
    case .toll: "More × on the way"
    case .hoarder: "Higher × for unspent nuts, up to 30"
    case .brink: "Higher × for each lost part"
    case .monsoon: "Rain and wind on every track, more nuts"
    case .hopper: "Jumps when you forget, costs × and your row"
    case .homing: "Steers in the air, × starts 0.25 lower"
    case .towing: "A fall takes × in place of a part"
    case .garage: "Puts a part back after a track"
    }
  }

  /// Most only do more of the same at a higher level.
  public func effect(at level: Int) -> String {
    switch (self, level) {
    case (.piston, 1): "Each 5th landing is a boost"
    case (.piston, 2): "Each 3rd landing is a boost"
    case (.piston, 3): "Each landing is a boost"
    case (.piston, _): "The boost never ends"
    case (.streak, 4): "A fall does not end the row"
    case (.spoiler, 4): "All of a bend counts as the inside"
    case (.scrap, 4): "Wind pushes as little as with one part left"
    case (.junction, 2...): "Three tracks to choose from, and more nuts"
    case (.toll, 4): "Each × counts twice"
    case (.rumble, 1): "The edge is felt 0.3 s before it comes"
    case (.rumble, 2): "The edge is felt 0.45 s before it comes"
    case (.rumble, _): "The edge is felt 0.6 s before it comes"
    case (.towing, 1): "At ×2 a fall takes × and not a part"
    case (.towing, 2): "At ×1.5 a fall takes × and not a part"
    case (.radar, 1): "A nut for each 12th boost at high speed"
    case (.radar, 2): "A nut for each 10th boost at high speed"
    case (.radar, _): "A nut for each 8th boost at high speed"
    default: effect
    }
  }
}

extension Change.Rarity {
  public var title: String {
    switch self {
    case .common: "Common"
    case .uncommon: "Uncommon"
    case .rare: "Rare"
    case .legendary: "Legendary"
    }
  }
}

extension Item {
  /// What it does to the track it is put up at, or to the car.
  public var effect: String {
    switch self {
    case .roadwork: "More hazards, and they pay twice"
    case .quarry: "Each nut counts twice"
    case .viewpoint: "Each × counts twice"
    case .market: "Something rare in the next workshop"
    case .detour: "Another track in place of this one"
    case .shortcut: "A secret way for sure"
    case .forecast: "Other weather"
    case .nightfall: "Night, and 3 nuts more at the finish"
    case .weld: "One is lost, and another rises two levels"
    case .swap: "One becomes another, one rarity higher"
    case .copy: "One rises a level"
    }
  }
}

extension Model {
  /// The door it opens, and the one it shuts.
  public var effect: String {
    switch self {
    case .rally: "The car every run starts with"
    case .monster: "Lands past the side, no place on the wheels"
    case .soapbox: "× starts 0.5 higher, no place on the roof"
    case .trike: "Two on the wheels, one slot less"
    case .buggy: "One more jump in the air, one part less"
    case .bus: "Two on the roof, turns worse"
    case .paper: "Glides and speeds up fast, more wind"
    }
  }
}
