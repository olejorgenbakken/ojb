import Driving

extension Change {
  /// What it does, for the list after a track, where there is time to read.
  var effect: String {
    switch self {
    case .turbo: "Higher top speed"
    case .steering: "Turns better, × starts 0.25 lower and stops at 2"
    case .springs: "Jumps higher"
    case .airjump: "One more jump in the air for each level"
    case .wings: "Glides while jump is held"
    case .tripod: "Jumps higher, turns worse"
    case .spoiler: "Bends give more speed, for longer"
    case .splash: "Speed and nuts in all weather except clear"
    case .lamps: "Shows how many choices are left"
    case .sail: "Side wind gives speed, a strong one pushes less"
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
}

extension Item {
  /// What it does to the track it is put up at, or to the car.
  var effect: String {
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
  var effect: String {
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
