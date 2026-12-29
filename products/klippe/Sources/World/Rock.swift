import Driving
import Foundation
import Shapes

/// A track as far as it is drawn: metres along it.
struct Stretch {
  let track: Track
  let path: Path
  var from: Double
  var to: Double

  /// Where its middle goes, every fourth metre.
  var middle: [SIMD3<Float>] {
    let first = max(-60, from)
    let last = min(to, track.nextChoice?.end ?? track.length + 60)
    return stride(from: first, to: last, by: 4).map { path.place([0, 0, $0]) }
  }
}

/// All that stands still along one way: the road, what carries it, and the rock and the water around it.
struct Rock {
  /// One block that stands still, on the track: how far right, how high and how far along.
  struct Solid {
    var low: SIMD3<Double>
    var high: SIMD3<Double>
    var isGround = false
  }
  let solids: [Solid]
  /// `mesh` is which of the meshes of `Blocks` it is drawn with.
  let still: [(z: Double, mesh: Int, block: Instance)]
  /// How high the water is, for each 16 metres from `first`.
  private let waters: [Double]
  private static let first = -96.0

  /// One layer of a stack, and how much further out than the top it is.
  private struct Band {
    var high: Double
    var out: Double
    var colour: SIMD3<Float>
  }

  /// `beside` is where others go, and nothing stands in their way.
  init(_ stretch: Stretch, beside others: [Stretch]) {
    let (track, path) = (stretch.track, stretch.path)
    /// The same for the same place, also when more of the track is made later.
    func random(_ place: Double, _ kind: UInt64) -> SeededRandom {
      SeededRandom(state: place.bitPattern &* 31 &+ track.platforms[0].size.z.bitPattern &+ kind)
    }
    let taken = others.flatMap(\.middle)
    var solids: [Solid] = []
    var looks: [(mesh: Int, casts: Bool, colour: SIMD3<Float>)] = []
    /// What nothing stands on, and nothing is carried by.
    var loose: [(z: Double, mesh: Int, block: Instance)] = []
    let palette = Palette(track.biome)

    func add(
      _ low: SIMD3<Double>, _ high: SIMD3<Double>, _ colour: SIMD3<Float>, mesh: Int = 0, casts: Bool = true, isGround: Bool = false
    ) {
      solids.append(Solid(low: low, high: high, isGround: isGround))
      looks.append((mesh, casts, colour))
    }
    /// The water, in pieces of 16 metres and always well below the platforms near it. It goes down only in whole steps,
    /// so that it is level nearly everywhere.
    let first = Self.first
    let last = min(track.nextChoice?.end ?? track.length + 320, stretch.to)
    let waters = stride(from: first, to: last, by: 16).map { z in
      let near = track.platforms.filter { $0.start < z + 48 && $0.end > z - 32 }
      let platform = near.map(\.top).min() ?? (z < 0 ? track.platforms[0].top : track.platforms[track.platforms.count - 1].top)
      // Another way can go down beside this one, and then the water is below that too.
      let middle = path.place([0, 0, z + 8])
      let lower = taken.filter { (($0 - middle) * [1, 0, 1]).length < 90 }.map { $0.y - middle.y }.min() ?? 0
      return ((platform - 18 + Double(min(0, lower))) / 8).rounded(.down) * 8
    }
    self.waters = waters
    for (index, top) in waters.enumerated() {
      let z = first + Double(index) * 16
      guard z + 16 > stretch.from else { continue }
      add([-70, top - 40, z], [70, top, z + 16], palette.water, casts: false, isGround: true)
    }
    /// Three thin rings on the water around what stands in it.
    func ring(_ x: Double, _ z: Double, _ radius: Double) {
      let place = path.transform(at: [x, Self.level(waters, z) + 0.1, z], scale: SIMD3(Float(radius), 1, Float(radius)))
      loose.append((z, Blocks.ring, Instance(place, grey: 1, colour: palette.ring, castsShadow: false)))
    }
    /// `growth` makes them thicker further down, where they are seen from above. There are enough to reach any water.
    func bands(
      _ random: inout SeededRandom, _ high: ClosedRange<Double>, out: ClosedRange<Double>, growth: Double = 0.09
    ) -> [Band] {
      let start = Int.random(in: 0..<4, using: &random)
      var (bands, down): ([Band], Double) = ([], 0)
      while down < 120 {
        let high = Double.random(in: high, using: &random) * (1 + down * growth)
        let colour = palette.strata[(start + bands.count * 3) % 4] * Float.random(in: 0.88...1.06, using: &random)
        bands.append(Band(high: high, out: .random(in: out, using: &random), colour: colour))
        down += high
      }
      return bands
    }
    /// All that carries something is made here, and it always goes down into the water. Each layer goes a little further in
    /// or out than its place, except for the uppermost. `ends` is whether it may do so ahead and behind too.
    func stack(
      _ x: ClosedRange<Double>, _ z: ClosedRange<Double>, top: Double, _ bands: [Band], mesh: Int = 0, uneven: Double,
      ends: Bool = true, _ random: inout SeededRandom
    ) {
      let bottom = min(Self.level(waters, z.lowerBound), Self.level(waters, z.upperBound)) - 1
      var high = top
      for (index, band) in bands.enumerated() where high > bottom {
        // What is left goes into the last one.
        let low = high - band.high < bottom + 2 ? bottom : high - band.high
        func out() -> Double { index == 0 ? 0 : band.out + .random(in: -uneven...uneven, using: &random) }
        let (left, right, back, front) = (out(), out(), ends ? out() : 0, ends ? out() : 0)
        add(
          [x.lowerBound - left, low, z.lowerBound - back], [x.upperBound + right, high, z.upperBound + front], band.colour,
          mesh: mesh)
        high = low
      }
    }
    /// One thin thing from the water and up.
    func pole(_ x: ClosedRange<Double>, _ z: ClosedRange<Double>, top: Double, _ colour: SIMD3<Float>) {
      let bottom = min(Self.level(waters, z.lowerBound), Self.level(waters, z.upperBound)) - 1
      add([x.lowerBound, bottom, z.lowerBound], [x.upperBound, top, z.upperBound], colour)
    }

    for (index, platform) in track.platforms.enumerated() where platform.start >= stretch.from && platform.start < last {
      // Every fourth or so is a bridge. The others are stacks of flat stones that stand in the water.
      var random = random(platform.start, UInt64(index))
      let isBridge = Double.random(in: 0...1, using: &random) < 0.25 && index > 0
      let (left, right) = (platform.centre.x - platform.size.x / 2, platform.centre.x + platform.size.x / 2)
      let turns = track.bends.contains { $0.start < platform.end && $0.end > platform.start }
        || track.slopes.contains { $0.overlaps(platform.start...platform.end) }
      // The stone that is driven on is just as large as the platform of the rules, and what is under it casts its shadow.
      // Where it turns it is in short pieces.
      let thick = isBridge ? 0.8 : 0.45
      let count = max(1, Int((platform.size.z / (turns ? 3 : 24)).rounded(.up)))
      let length = platform.size.z / Double(count)
      for piece in 0..<count {
        let from = platform.start + Double(piece) * length
        // Into the next, or there is a crack between them on the outside of a bend.
        let to = min(platform.end, from + length + 0.35)
        add([left, platform.top - thick, from], [right, platform.top, to], palette.road, casts: false)
        // Thin, on the side in the shade. The edge where to jump lies over it.
        if track.isIcy(platform) {
          add([left, platform.top - 0.1, from], [platform.centre.x - 0.3, platform.top + 0.02, to], SIMD3(hex: 0x9CC8E4), casts: false)
        }
      }
      for z in stride(from: platform.start + 3, to: platform.end - 3, by: 5) {
        add(
          [platform.centre.x - 0.14, platform.top - 0.1, z], [platform.centre.x + 0.14, platform.top + 0.025, z + 1.6],
          palette.strata[0], casts: false)
      }
      let under = bands(&random, 1.0...2.3, out: -0.1...0.34)
      if isBridge {
        // As wide as the deck, or it looks like it floats from where the car is.
        let spans = max(1, Int((platform.size.z / 14).rounded()))
        for index in 0...spans {
          let z = platform.start + 0.4 + (platform.size.z - 2.4) * Double(index) / Double(spans)
          stack(
            (left + 0.4)...(right - 0.4), z...(z + 1.6), top: platform.top - thick, under, mesh: Blocks.stone, uneven: 0.1, ends: false,
            &random)
        }
      } else {
        let count = max(1, Int((platform.size.z / 6).rounded()))
        let length = platform.size.z / Double(count)
        for piece in 0..<count {
          // Each goes well into the next, and none is further out than the end of the platform.
          let from = platform.start + Double(piece) * length + (piece == 0 ? 0.1 : -0.3)
          let to = platform.start + Double(piece + 1) * length + (piece == count - 1 ? -0.1 : 0.3)
          stack(
            (left + 0.12)...(right - 0.12), from...to, top: platform.top - thick, under, mesh: Blocks.stone, uneven: 0.12, ends: false,
            &random)
        }
      }
      for z in [platform.start + 3, platform.end - 3] { ring(platform.centre.x, z, platform.size.x * 0.8) }
      // The last metre is dark: this is where to jump.
      add(
        [left, platform.top - 0.1, platform.end - 1], [right, platform.top + 0.03, platform.end + 0.02], palette.water, casts: false)
      for x in [left, right] {
        add([x - 0.1, platform.top - 0.1, platform.start + 0.1], [x + 0.1, platform.top + 1, platform.start + 0.3], palette.road)
      }
    }

    // The start and the finish: squares across the road, and a beam on two posts above it.
    var gates = [(z: 6.0, platform: track.platforms[0])]
    if track.nextChoice == nil, let end = track.platforms.last { gates.append((track.length, end)) }
    for (z, platform) in gates where z >= stretch.from && z < last {
      let (left, right) = (platform.centre.x - platform.size.x / 2, platform.centre.x + platform.size.x / 2)
      let top = platform.top
      for x in [left, right - 0.3] {
        add([x, top - 0.5, z], [x + 0.3, top + 8.4, z + 0.3], Palette.tyre)
      }
      let wide = platform.size.x / 8
      for row in 0..<2 {
        for column in 0..<8 {
          let x = left + Double(column) * wide
          let colour = (row + column).isMultiple(of: 2) ? Palette.stone : Palette.tyre
          let up = top + 7 + Double(row) * 0.7
          add([x, up, z + 0.05], [x + wide, up + 0.7, z + 0.25], colour)
          let along = z + Double(row) * wide
          add([x, top - 0.1, along], [x + wide, top + 0.03, along + wide], colour, casts: false)
        }
      }
    }

    // Between two ways, for the signs to stand on.
    for choice in track.choices where choice.end > stretch.from && choice.end <= last {
      // Three hang from a beam over the road, on a post at each side.
      if choice.isHard {
        let approach = track.platforms[choice.approach]
        let (z, up) = (approach.end - Signs.beam.back, approach.top + Signs.beam.up)
        for x in [-Signs.beam.half, Signs.beam.half - 0.35] { pole(x...(x + 0.35), z...(z + 0.35), top: up, Palette.metal) }
        add([-Signs.beam.half, up, z], [Signs.beam.half, up + 0.4, z + 0.35], Palette.metal)
        continue
      }
      let platform = track.platforms[choice.leftPlatform]
      var random = random(platform.start, 5)
      let under = bands(&random, 1.2...2.4, out: -0.1...0.3)
      stack(
        -Signs.rock.half...Signs.rock.half, (platform.start + Signs.rock.from)...(platform.start + Signs.rock.to),
        top: platform.top - Signs.rock.down, under, uneven: 0.1, &random)
    }

    // Steps of rock on both sides, higher further out, and never near the way.
    let walls = Walls(track.biome)
    // The same layers go through all of it, so that it was one rock once.
    var layering = random(0, 13)
    let deep = bands(&layering, 2.2...4.6, out: 0...0, growth: 0)
    for z in stride(from: -60, to: last, by: 16) where z >= stretch.from {
      var random = random(z, 7)
      let top = track.platforms.min { abs($0.centre.z - z) < abs($1.centre.z - z) }?.top ?? 0
      for side in [-1.0, 1] {
        for step in 0..<3 where Double.random(in: 0...1, using: &random) < walls.share {
          let high = top - 5 + Double(step) * walls.step + .random(in: -3...3, using: &random)
          let near = walls.near + Double(step) * 13 + .random(in: 0...4, using: &random)
          let x = side < 0 ? (-near - 16)...(-near) : near...(near + 16)
          // Only low rock where another way goes, until there is room for a wall between them.
          let middle = path.place([side * (near + 8), 0, z])
          guard !taken.contains(where: { (($0 - middle) * [1, 0, 1]).length < 24 }) else { continue }
          var (layers, from, low): ([Band], Double, Double) = ([], high, 60)
          for one in deep {
            low -= one.high
            let ends = low + .random(in: -0.4...0.4, using: &random)
            guard from - ends > 1 else { continue }
            let out = layers.isEmpty ? 0 : .random(in: -0.7...0.7, using: &random) + walls.flare * Double(layers.count)
            layers.append(Band(high: from - ends, out: out, colour: layers.isEmpty ? palette.cap : one.colour))
            from = ends
          }
          // What is behind another is only seen above it.
          let seen = step == 0 ? 4 : 1 + Int(walls.step / 4)
          if layers.count > seen { layers[seen].high = 100 }
          stack(x, (z - 8.5)...(z + 8.5), top: high, layers, uneven: 0.3, &random)
          if step == 0, Int(z / 16).isMultiple(of: 2) { ring(x.lowerBound + 8, z, 11) }
        }
      }
    }

    // Spruces between the road and the rock, each on a trunk that reaches the ground.
    if track.biome == .forest {
      for z in stride(from: -60, to: last - 8, by: 5) where z >= stretch.from {
        var random = random(z, 11)
        let near = track.platforms.filter { $0.start < z + 14 && $0.end > z - 14 }
        let top = near.map(\.top).min() ?? 0
        for side in [-1.0, 1] where Double.random(in: 0...1, using: &random) < 0.7 {
          let x = side * .random(in: 10...17, using: &random)
          let high = Double.random(in: 5...11, using: &random)
          let middle = path.place([x, 0, z])
          guard !near.contains(where: { abs($0.centre.x - x) < $0.size.x / 2 + 5 }),
            !taken.contains(where: { (($0 - middle) * [1, 0, 1]).length < 12 })
          else { continue }
          pole((x - 0.35)...(x + 0.35), (z - 0.35)...(z + 0.35), top: top - 2 + high * 0.4, SIMD3(hex: 0x4A3B3A))
          let tree = path.transform(at: [x, top - 3, z], scale: SIMD3(Float(high * 0.3), Float(high), Float(high * 0.3)))
          loose.append((z, Blocks.tree, Instance(tree, grey: .random(in: 0.7...1.1, using: &random), colour: SIMD3(hex: 0x3F6650))))
        }
      }
    }
    self.solids = solids
    still = loose + zip(solids, looks).map { solid, look in
      let (middle, size) = ((solid.low + solid.high) / 2, solid.high - solid.low)
      let place = path.transform(at: middle, scale: SIMD3<Float>(size))
      return (middle.z, look.mesh, Instance(place, grey: 1, colour: look.colour, castsShadow: look.casts))
    }
  }

  private static func level(_ waters: [Double], _ z: Double) -> Double {
    waters[max(0, min(waters.count - 1, Int((z - first) / 16)))]
  }

  func water(at z: Double) -> Double { Self.level(waters, z) }
}

/// What the rock at the sides is like, which is most of what tells one biome from another.
private struct Walls {
  /// Metres from the middle of the track to the lowest, and up from each to the next.
  var near = 15.0
  var step = 14.0
  /// How many of them there are, from 0 to 1, and how much further out each layer is than the one above.
  var share = 1.0
  var flare = 0.0

  init(_ biome: Biome) {
    switch biome {
    case .canyon: break
    // Low, with a long view over the water between them.
    case .desert: (near, step, share, flare) = (20, 3, 0.5, 0.4)
    case .forest: (near, step, share, flare) = (20, 7, 0.8, 0.3)
    // High, and wider further down.
    case .peaks: (near, step, flare) = (19, 19, 0.5)
    }
  }
}
