/// What comes down or blows. Several kinds can be there at the same time. It rises and falls along a track, as `Course` has it.
public struct Weather: OptionSet, Hashable, Codable, Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }

  /// The road is slippery.
  public static let rain = Weather(rawValue: 1)
  /// Only the nearest road is seen.
  public static let dust = Weather(rawValue: 2)
  /// The wind pushes the car in the air.
  public static let windy = Weather(rawValue: 4)
  public static let clear: Weather = []

  /// One by one, as on a sign.
  public static let kinds: [Weather] = [.rain, .dust, .windy]
  /// Never more than two kinds at once.
  public static let allCases: [Weather] = [
    .clear, .rain, .dust, .windy, [.rain, .dust], [.rain, .windy], [.dust, .windy],
  ]

  /// Each kind it has, or clear, as they are on signs.
  public var parts: [Weather] { isEmpty ? [.clear] : Self.kinds.filter(contains) }

  var isPair: Bool { rawValue.nonzeroBitCount > 1 }

  /// The word on a sign, and both words when there are two kinds. Rain is snow in the peaks.
  public func title(in biome: Biome) -> String {
    let words = (contains(.rain) ? [biome == .peaks ? "snow" : "rain"] : []) + (contains(.dust) ? ["dust"] : [])
      + (contains(.windy) ? ["windy"] : [])
    return (words.isEmpty ? "clear" : words.joined(separator: " and ")).asName
  }
}

/// How the weather comes and goes along a track. It is decided by the seed, and not by the ways that are taken. Each kind
/// goes from one amount to the next between points some hundred metres apart.
struct Course: Equatable, Sendable {
  private struct Point: Equatable, Sendable {
    let z: Double
    /// Of rain, dust and wind, from 0 to 1.
    let amounts: SIMD3<Double>
  }
  private var points: [Point]

  /// Further than any track is long.
  private static let length = 8000.0

  init(seed: UInt64, biome: Biome, start: Weather, from begin: Double = 0) {
    var random = SeededRandom(state: seed ^ 0xC0A5)
    func amounts(_ weather: Weather, using random: inout SeededRandom) -> SIMD3<Double> {
      var all = SIMD3<Double>.zero
      for (index, kind) in Weather.kinds.enumerated() where weather.contains(kind) { all[index] = random.happens(0.5) ? 1 : .random(in: 0.6...1, using: &random) }
      return all
    }
    var whole = SIMD3<Double>.zero
    for (index, kind) in Weather.kinds.enumerated() where start.contains(kind) { whole[index] = 1 }
    // As the card says for a while.
    var z = begin + 150
    points = [Point(z: begin, amounts: whole), Point(z: z, amounts: whole)]
    var (last, before) = (start, Weather.clear)
    while z < begin + Self.length {
      z += .random(in: 220...380, using: &random)
      var next = biome.weathers.randomElement(using: &random)!
      if random.happens(0.25), let more = biome.kinds.randomElement(using: &random) { next.insert(more) }
      // Nothing is there at more than two points in a row.
      next.subtract(last.intersection(before))
      while next.rawValue.nonzeroBitCount > 2 { next.remove(Weather.kinds.randomElement(using: &random)!) }
      points.append(Point(z: z, amounts: amounts(next, using: &random)))
      (before, last) = (last, next)
    }
  }

  func weather(at z: Double) -> Weather {
    Weather.kinds.reduce(.clear) { amount($1, at: z) >= 0.5 ? $0.union($1) : $0 }
  }

  func amount(_ kind: Weather, at z: Double) -> Double {
    guard let index = Weather.kinds.firstIndex(of: kind) else { return 0 }
    guard let next = points.firstIndex(where: { $0.z > z }) else { return points[points.count - 1].amounts[index] }
    guard next > 0 else { return points[0].amounts[index] }
    let (from, to) = (points[next - 1], points[next])
    let share = (z - from.z) / (to.z - from.z)
    return from.amounts[index] + (to.amounts[index] - from.amounts[index]) * share * share * (3 - 2 * share)
  }
}

/// The time of the day. It is the real one when the track begins, and it moves on as one drives.
public enum Daytime: String, Named, CaseIterable, Codable, Sendable {
  case night, morning, midday, evening

  /// From where the sun is, in degrees: how high up, and clockwise from north. So it is never morning in the dark.
  public init(altitude: Double, azimuth: Double) {
    self = altitude < -4 ? .night : azimuth < 135 ? .morning : azimuth < 225 ? .midday : .evening
  }

}

/// Where a track goes. It lasts all the way, and has a rule of its own that no change can take away.
public enum Biome: String, Named, CaseIterable, Codable, Sendable {
  case canyon
  /// Hot air lifts the car, so jumps are longer.
  case desert
  /// The trees take half of the wind.
  case forest
  /// Nothing stands in the way of the wind.
  case peaks
  /// A very fast car bounces once on the water before it falls.
  case sea
  /// Rain never makes the road slippery.
  case roofs
  case sky, mine, nightCity, moon

  /// Those a track can go to. A code and a saved run draw from these, so one more gives other tracks.
  public static let allCases: [Biome] = [.canyon, .desert, .forest, .peaks, .sea, .roofs]
  /// Drawn, and out of sight. No track goes there yet.
  public static let coming: [Biome] = [.sky, .mine, .nightCity, .moon]

  public var title: String { self == .nightCity ? "Night city" : rawValue.asName }

  /// How often it comes, among all the places (#572). Those that are to come have 13, 6, 4 and 1.
  public var rarity: Rarity { [.canyon, .forest, .sea].contains(self) ? .common : .uncommon }
  var tickets: Int { rarity == .common ? 13 : 6 }

  /// How much of the wind there is.
  var wind: Double {
    switch self {
    case .canyon, .desert, .sea, .roofs, .sky, .nightCity: 1
    case .forest: 0.5
    case .peaks: 1.5
    // Under the ground, and where there is no air.
    case .mine, .moon: 0
    }
  }

  /// What can come. There is no dust among trees, in snow, at sea or in a town.
  public var kinds: [Weather] {
    switch self {
    case .canyon, .desert: [.rain, .dust, .windy]
    case .forest, .peaks, .sea, .roofs, .sky, .nightCity: [.rain, .windy]
    case .mine, .moon: []
    }
  }

  /// What a track begins with and what comes on the way, each as many times as it has tickets. Two kinds only come
  /// together on the way. The wind belongs to the canyon, the peaks and the sea, dust to the desert, and rain to the
  /// forest and the roofs.
  var weathers: [Weather] {
    switch self {
    case .canyon: [.clear, .clear, .clear, .windy, .windy, .dust, .rain]
    case .desert: [.clear, .clear, .clear, .dust, .dust, .dust, .windy, .rain]
    case .forest: [.clear, .clear, .clear, .rain, .rain, .rain, .windy]
    case .peaks: [.clear, .clear, .rain, .rain, .windy, .windy]
    case .sea: [.clear, .clear, .clear, .windy, .windy, .rain]
    case .roofs: [.clear, .clear, .rain, .rain, .rain, .windy]
    case .sky: [.clear, .clear, .clear, .windy, .windy, .rain]
    case .nightCity: [.clear, .clear, .rain, .rain, .windy]
    case .mine, .moon: [.clear]
    }
  }
}

/// What arises by itself when the place, the weather and the time of the day come together. Driving through one for the first time is an achievement.
public enum Phenomenon: String, Named, CaseIterable, Codable, Sendable {
  case mirage, dustdevil, duststorm, mudrain, thunder, rainbow, blizzard, fogsea, ice, seaglow, streetfog, aurora

  /// What it needs of the weather, the place and the hour. Those whose needs are met at the same time can be there at
  /// the same time, as in the world.
  public func fits(_ weather: Weather, in biome: Biome, at daytime: Daytime) -> Bool {
    switch self {
    case .blizzard: weather == [.rain, .windy] && biome == .peaks
    case .thunder: weather == [.rain, .windy] && biome != .peaks
    case .mudrain: weather == [.rain, .dust]
    case .duststorm: weather == [.dust, .windy]
    // A low sun behind the one who sees it, whether it blows or not.
    case .rainbow: weather.contains(.rain) && biome == .forest && [.morning, .evening].contains(daytime)
    // A wind mixes the warm or cold air near the ground with the rest.
    case .mirage: weather == .clear && biome == .desert && daytime == .midday
    case .dustdevil: weather == .clear && biome == .canyon && daytime == .midday
    case .ice: weather == .clear && [.canyon, .forest].contains(biome) && daytime == .morning
    case .fogsea: weather == .clear && biome == .peaks && daytime != .midday
    // Rain in cool air makes fog too.
    case .streetfog: !weather.contains(.windy) && biome == .roofs && daytime == .morning
    // Drops and waves only make it shine more.
    case .seaglow: biome == .sea && daytime == .night
    // Far above the wind, and behind the clouds that snow comes from.
    case .aurora: !weather.contains(.rain) && biome == .peaks && daytime == .night
    }
  }

  /// How often it is there when all it needs is. What fits more kinds of weather has less, so that it is as rare.
  var luck: Double {
    switch self {
    case .mudrain, .duststorm, .blizzard: 1
    case .thunder, .ice, .mirage, .dustdevil: 0.5
    case .rainbow: 0.46
    case .fogsea: 0.36
    case .seaglow: 0.29
    case .aurora: 0.28
    case .streetfog: 0.23
    }
  }
}
