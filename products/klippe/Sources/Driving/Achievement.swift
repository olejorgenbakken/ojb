/// What is kept from run to run, the first time it happens. In the order of the wall, which is by theme and never changes.
///
/// The words, how rare each is and the pictures are approved by the repo owner (2026-12-30).
public enum Achievement: String, Named, CaseIterable, Codable, Sendable {
  case uphill, wreck, squirrel, goat, downhill, cat, duck, eagle, camel, chinup, confetti, stubborn, gravity, typical, excuse
  case regret, almost, souvenir, escape, tourist, jetlag, basement, castaway, mole, reunion, puzzle, donor, polite, proud
  case courier, sorry, elsewhere, oh, bicycle, carsick, soggy, tiptoe, bubbles, charter, caravan, oasis, fleet, thunder
  case rainbow, moody, blizzard, duststorm, fogsea, mudrain, seaglow, ice, mirage, dustdevil, aurora, streetfog, april, scenic
  case tightrope, windfall, skipstone, optimist, dragon, boomerang, bargain, parrot, later, hover, dizzy, penpal, namesake
  case uncanny, monday, once, barefoot, homemade, mint, homesick, overtime, almanac

  public var title: String { self == .bicycle ? "Hopscotch" : rawValue.asName }

  /// What is said of it before it is found.
  public enum Before: Equatable, Sendable {
    /// The same as after.
    case open
    case hint(String)
    /// Only how rare it is.
    case hidden
  }

  /// What it is for, in one sentence, how likely a middling player is to have it after ten runs, and what is said before.
  public struct Fact: Sendable {
    public let rarity: Change.Rarity
    public let before: Before
    public let text: String

    fileprivate init(_ rarity: Change.Rarity, _ before: Before, _ text: String) { (self.rarity, self.before, self.text) = (rarity, before, text) }
  }

  /// Nothing in the game gives `courier`, `sorry`, `monday`, `once` and `oh` yet: there is no crate, no daily run and no traces. Nor those
  /// that ask for a part, for a car that is not for sale or for an upgrade that is gone: `wreck`, `confetti`, `typical`, `souvenir`, `reunion`,
  /// `puzzle`, `donor`, `polite`, `proud`, `bubbles`, `caravan` and `optimist`. They are hidden, and stay on the wall of who has them. `once` is
  /// hidden until there is a daily run, and `open` from then on, since nobody can do what it says before that.
  public var fact: Fact {
    switch self {
    case .uphill: Fact(.common, .open, "Finish a track with the steepest climb there is and two rows of hops")
    case .wreck: Fact(.common, .hidden, "Finish a track with one part left")
    case .squirrel: Fact(.common, .open, "Take every nut on a Forest track with four nuts or more, and finish it")
    case .goat: Fact(.common, .open, "Reach the finish in the Peaks in wind, without a fall on the track")
    case .downhill: Fact(.uncommon, .open, "Finish track 8")
    case .cat: Fact(.common, .open, "Reach the finish on the Roofs at night, without a fall on the track")
    case .duck: Fact(.rare, .hint("A very fast car can survive a fall at the Sea"), "Bounce off the water at the Sea")
    case .eagle: Fact(.rare, .open, "Fly 30 metres or more in one jump in the Canyon")
    case .camel: Fact(.uncommon, .open, "Finish a long track in the Desert")
    case .chinup: Fact(.common, .hidden, "Hit the front of a platform, and get up on it anyway")
    case .confetti: Fact(.common, .hidden, "Lose three parts or more on one track, and finish it")
    case .stubborn: Fact(.legendary, .hidden, "Fall at the same gap three times or more on one track, and then get over it")
    case .gravity: Fact(.rare, .hidden, "Fall at the first gap of a run")
    case .typical: Fact(.rare, .hidden, "Get a part back, and fall again before the car has landed on two more platforms")
    case .excuse: Fact(.common, .hidden, "Fall on an easy road in clear weather")
    case .regret: Fact(.rare, .hidden, "Fall with revs at 3 or more")
    case .almost: Fact(.rare, .hidden, "Lose the run at the last gap before a finish")
    case .souvenir: Fact(.common, .hidden, "Lose a part in each of the six places, in any number of runs")
    case .escape: Fact(.common, .hint("Some ways have no sign"), "Take a way without a sign, further on and lower down than the others")
    case .tourist: Fact(.uncommon, .open, "Finish a track in all six places in one run")
    case .jetlag: Fact(.rare, .open, "Drive in the morning, at midday, in the evening and at night in one run")
    case .basement: Fact(.uncommon, .hidden, "Fall, and land on the road below")
    case .castaway: Fact(.common, .hidden, "Land on both of two small islands beside the road")
    case .mole: Fact(.uncommon, .hidden, "Drive through the tunnel to another place")
    case .reunion: Fact(.common, .hidden, "Pick up a part that the car has lost")
    case .puzzle: Fact(.rare, .hidden, "Pick up three parts that the car has lost, in one run")
    case .donor: Fact(.uncommon, .hidden, "Get a part from the old car beside the road")
    case .polite: Fact(.uncommon, .hidden, "Drive up to the old car with no part missing")
    case .proud: Fact(.rare, .hidden, "Finish a track with one part left, past the old car and without a stop there")
    case .courier: Fact(.uncommon, .hidden, "Bring the crate all the way to the house")
    case .sorry: Fact(.common, .hidden, "Fall with the crate on the car")
    case .elsewhere: Fact(.common, .hidden, "Use Detour on a track to a place that was seen on the horizon")
    case .oh: Fact(.legendary, .hidden, "See a trace of something very large in each of the six places, in any number of runs")
    case .bicycle: Fact(.rare, .hint("A Trike can also be made to jump higher"), "Finish a track with Lowrider on a Trike")
    case .carsick: Fact(.rare, .hint("Not all roads suit a Bus"), "Drive through bend after bend in a Bus, and finish the track")
    case .soggy: Fact(.rare, .hint("Not all weather suits a Paper car"), "Reach the finish in a Paper car in rain or snow")
    case .tiptoe: Fact(.legendary, .hint("Not all ways suit a Monster"), "Drive a narrow way to its end in a Monster")
    case .bubbles: Fact(.uncommon, .hidden, "Reach the finish in a Soapbox in rain or snow")
    case .charter: Fact(.legendary, .hint("A Bus has room on its roof"), "Finish a track in a Bus with Wings on it")
    case .caravan: Fact(.rare, .hidden, "Finish a track with Camper on the roof and a Trailer behind")
    case .oasis: Fact(.rare, .hint("It can also rain in the Desert"), "Finish a track in the Desert with Chaser on the car")
    case .fleet: Fact(.legendary, .open, "Finish a track in each of the six cars, in any number of runs")
    case .thunder: Fact(.common, .hidden, "Drive for five seconds in thunder, in rain and wind")
    case .rainbow: Fact(.common, .hidden, "Drive for five seconds with a rainbow over the Forest, on a rainy morning or evening")
    case .moody: Fact(.rare, .hidden, "Drive for five seconds in a rainbow and in thunder, on one Forest track")
    case .blizzard: Fact(.common, .hidden, "Drive for five seconds in snow and wind in the Peaks")
    case .duststorm: Fact(.common, .hidden, "Drive for five seconds in dust and wind at once")
    case .fogsea: Fact(.common, .hidden, "Drive for five seconds above a sea of fog in the Peaks, in clear weather")
    case .mudrain: Fact(.common, .hidden, "Drive for five seconds in rain and dust at once")
    case .seaglow: Fact(.uncommon, .hidden, "Drive for five seconds over shining water, on the Sea at night")
    case .ice: Fact(.uncommon, .hidden, "Drive for five seconds with ice on the road, on a clear morning in the Canyon or the Forest")
    case .mirage: Fact(.uncommon, .hidden, "Drive for five seconds on a dry road that looks wet, in the Desert at midday")
    case .dustdevil: Fact(.uncommon, .hidden, "Drive for five seconds among whirls of dust, in the Canyon at midday")
    case .aurora: Fact(.uncommon, .hidden, "Drive for five seconds under northern lights, in the Peaks at night")
    case .streetfog: Fact(.uncommon, .hidden, "Drive for five seconds above fog in the streets, on the Roofs in the morning")
    case .april: Fact(.common, .open, "Drive in three kinds of weather on one track")
    case .scenic: Fact(.rare, .hint("Viewpoint can also be put up where nothing is seen"), "Put up Viewpoint at a track that begins in dust, and finish it")
    case .tightrope: Fact(.uncommon, .open, "Drive a narrow way to its end in wind, without a fall on the track")
    case .windfall: Fact(.rare, .hint("There is more to earn in the Forest when it is windy"), "Earn 40 nuts or more on one Forest track, with wind at the finish")
    case .skipstone: Fact(.legendary, .hint("A very fast car can fly over a whole platform"), "Fly over a whole platform at 108 km/h or more, so that the car skips on over the next ones")
    case .optimist: Fact(.common, .hidden, "Leave the workshop with Hoarder on the car and 0 nuts")
    case .dragon: Fact(.rare, .hint("Nuts do not have to be spent"), "Leave the workshop with 60 nuts or more, and nothing bought there")
    case .boomerang: Fact(.rare, .hidden, "Remove an upgrade, and buy it again in the same run")
    case .bargain: Fact(.legendary, .hidden, "Use Weld so that a legendary upgrade is lost and a common one is raised")
    case .parrot: Fact(.legendary, .hint("Copy can be used on any upgrade"), "Use Copy on Echo")
    case .later: Fact(.rare, .hidden, "Finish track 8 with two road signs still not used")
    case .hover: Fact(.common, .hint("The game can be paused at any time"), "Pause while the car is in the air")
    case .dizzy: Fact(.uncommon, .hint("The car can be turned in the workshop"), "Turn the car three times round, one way, in one workshop")
    case .penpal: Fact(.uncommon, .open, "Finish a track in a run started from a code")
    case .namesake: Fact(.legendary, .hint("A name can also be a code"), "Start a run with the code K11PPE, and finish track 1")
    case .uncanny: Fact(.rare, .hidden, "Earn exactly as many nuts in a run as there are whole metres in its longest jump")
    case .monday: Fact(.rare, .hidden, "Lose the last part of the car on the first track of a daily run")
    case .once: Fact(.rare, .hidden, "Finish all eight tracks of a daily run")
    case .barefoot: Fact(.legendary, .open, "Finish track 8 without one upgrade in the whole run")
    case .homemade: Fact(.legendary, .open, "Finish track 8 with common upgrades only in the whole run, and none at the fourth level")
    case .mint: Fact(.legendary, .open, "Finish track 8 without one fall in the whole run")
    case .homesick: Fact(.legendary, .open, "Finish track 8 in the Canyon")
    case .overtime: Fact(.rare, .open, "Finish track 12 in one run, four tracks after the last one")
    case .almanac: Fact(.legendary, .hidden, "Drive for five seconds in all twelve kinds of special weather, in any number of runs")
    }
  }

  init(_ phenomenon: Phenomenon) { self = Self(rawValue: phenomenon.rawValue)! }

  /// The only place that has this weather, for one that was found before the place was saved.
  var onlyPlace: Biome? {
    guard let phenomenon = Phenomenon(rawValue: rawValue) else { return nil }
    let all = Biome.allCases.filter { biome in
      Weather.allCases.contains { weather in
        weather.isSubset(of: biome.kinds.reduce(.clear) { $0.union($1) }) && Daytime.allCases.contains { phenomenon.fits(weather, in: biome, at: $0) }
      }
    }
    return all.count == 1 ? all[0] : nil
  }
}
