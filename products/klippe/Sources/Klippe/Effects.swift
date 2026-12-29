import Driving

extension Change {
  /// What it does, for the list after a track, where there is time to read.
  var effect: String {
    switch self {
    case .turbo: "Higher top speed"
    case .steering: "Turns better, wind pushes less"
    case .springs: "Jumps higher"
    case .paper: "Gains speed faster, wind pushes harder"
    case .airjump: "One more jump in the air for each level"
    case .wings: "Glides while jump is held"
    case .tripod: "Jumps higher, turns worse"
    case .spoiler: "Bends give more speed, for longer"
    case .splash: "No sliding in rain, faster from level 2"
    case .lamps: "Shows more of the road in dust"
    case .sail: "Turns side wind into speed"
    case .nomad: "More speed in all weather except clear"
    case .camper: "Faster for each place it has been to"
    case .waterski: "Skips on when it flies over a platform"
    case .magnet: "Pulls nuts and × to the car"
    case .priority: "Keeps some × after a fall"
    case .junction: "Always three tracks to choose from"
    case .piston: "Landings are boosts: each fifth, each third, then all"
    case .rocket: "Each air jump is a boost"
    case .scrap: "Bigger boosts for each lost part"
    case .streak: "Bigger boosts for landings in a row"
    case .dynamo: "Puts a part back for many boosts, twice a track"
    case .echo: "Each boost comes again"
    case .toll: "More × on the way"
    case .hoarder: "Faster with unspent nuts, up to 30"
    case .brink: "Faster with one part left"
    case .twin: "Raises common modifiers, then rarer ones"
    case .monsoon: "Rain on every track, and more nuts"
    case .hopper: "Jumps by itself when you forget"
    case .homing: "Steers to the next platform when you do not"
    case .scout: "Shows how many choices are left"
    case .towing: "Towed back after a fall, and nothing is lost"
    case .garage: "One more part for each level"
    case .highway: "One big boost at once"
    case .unlimited: "Higher top speed for one track"
    case .shoulder: "Lands even when it just misses the side"
    case .ramp: "Jumps higher for one track"
    case .castle: "More nuts at the finish"
    case .circuit: "Nuts at the finish if the car never falls"
    }
  }
}
