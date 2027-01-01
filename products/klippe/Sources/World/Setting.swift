import Driving
import Sky

/// What makes one biome look like nothing but itself. All that tells them apart is here and in `Palette`: how far down the
/// ground is, what carries the road, and what stands beside it.
protocol Setting {
  /// Metres from the lowest platform near it down to the ground.
  var depth: Double { get }
  /// How far to the side the ground is seen, in metres.
  var reach: Double { get }
  /// Rings spread on it, around what stands in it and what falls into it.
  var isWater: Bool { get }
  /// It stands so close on both sides that it ends behind the finish, where the next places are seen.
  var isClose: Bool { get }
  /// How thick the haze is in clear weather, from 0 to 1.
  var haze: Float { get }
  /// Metres from the eye to where the haze is full, so that nothing is seen to come or end. What is built when a way is chosen comes
  /// behind it.
  var sight: Float { get }
  /// Where the sun is, where it is always the same hour.
  var hour: (altitude: Double, azimuth: Double)? { get }
  /// The light, where it is not that of the hour.
  var light: Light? { get }
  /// What a strong wind takes with it here.
  var carried: Carried { get }
  /// All that holds one platform up, from `under` and down into the ground.
  func carry(_ platform: Platform, on site: inout Site)
  /// Metres between two corners of the ground, and less where it goes up and down.
  var fine: Double { get }
  /// How far out from the road that is. Further out there is one square for sixteen.
  var steep: Double { get }
  /// What stands further out than what is built along each way.
  func fill(_ ground: Ground, on track: Track) -> [(z: Double, mesh: Int, block: Instance)]
  /// How much higher the ground is than under the road, so many metres to the right of it, at a place seen from above.
  func rise(_ right: Double, at place: SIMD2<Double>, on track: Track) -> Double
  /// The colour of the ground, where it is not the same on all tracks.
  func ground(on track: Track) -> SIMD3<Float>?
  /// What nobody drives on.
  func surround(_ site: inout Site)
  /// What is so far away that it is as far from the car all the time.
  func afar(_ camera: Camera) -> [(mesh: Int, block: Instance)]
}

extension Setting {
  var isClose: Bool { false }
  var haze: Float { 0.12 }
  var sight: Float { 340 }
  var fine: Double { 40 }
  var steep: Double { .infinity }
  func fill(_ ground: Ground, on track: Track) -> [(z: Double, mesh: Int, block: Instance)] { [] }
  func rise(_ right: Double, at place: SIMD2<Double>, on track: Track) -> Double { 0 }
  func ground(on track: Track) -> SIMD3<Float>? { nil }
  var hour: (altitude: Double, azimuth: Double)? { nil }
  var light: Light? { nil }
  func afar(_ camera: Camera) -> [(mesh: Int, block: Instance)] { [] }
}

/// Something light that blows past: how large, how high up it reaches in metres, and whether it turns over as it goes.
struct Carried {
  let size: SIMD3<Float>
  let colour: SIMD3<Float>
  let high: Double
  let tumbles: Bool
}

/// A platform as what is under it sees it.
struct Platform {
  let box: Box
  let index: Int
  /// The lower side of the stone that is driven on.
  let under: Double
  /// There is another road under half of it, and what holds it up must not reach in there.
  var isAside = false
  var left: Double { box.centre.x - box.size.x / 2 }
  var right: Double { box.centre.x + box.size.x / 2 }
  var wide: Double { box.size.x }

  /// The middle of each of the pieces it is divided into, and how long they are.
  func pieces(about length: Double) -> (middles: [Double], length: Double) {
    let count = max(1, Int((box.size.z / length).rounded()))
    let length = box.size.z / Double(count)
    let first = box.start + length / 2
    return ((0..<count).map { first + length * Double($0) }, length)
  }

  /// From near its beginning to near its end.
  func posts(about gap: Double, in end: Double = 0.8) -> [Double] {
    let spans = max(1, Int((box.size.z / gap).rounded()))
    let (first, gap) = (box.start + end, (box.size.z - 2 * end) / Double(spans))
    return (0...spans).map { first + gap * Double($0) }
  }
}

extension Biome {
  var setting: any Setting {
    switch self {
    case .canyon: Canyon()
    case .desert: Desert()
    case .forest: Forest()
    case .peaks: Peaks()
    case .sea: Sea()
    case .roofs: Roofs()
    case .sky: Clouds()
    case .mine: Mine()
    case .nightCity: NightCity()
    case .moon: Moon()
    }
  }
}
