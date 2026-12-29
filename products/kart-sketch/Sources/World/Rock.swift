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

/// All that stands still along one way: the road, what carries it, and the canyon around it.
struct Rock {
  /// One block that stands still, on the track: how far right, how high and how far along.
  struct Solid {
    var low: SIMD3<Double>
    var high: SIMD3<Double>
    var isGround = false
  }
  let solids: [Solid]
  let still: [(z: Double, block: Instance)]
  let trees: [(z: Double, tree: Instance)]

  /// `beside` is where others go, and nothing stands in their way.
  init(_ stretch: Stretch, beside others: [Stretch]) {
    let (track, path) = (stretch.track, stretch.path)
    /// The same for the same place, also when more of the track is made later.
    func random(_ place: Double, _ kind: UInt64) -> SeededRandom {
      SeededRandom(state: place.bitPattern &* 31 &+ track.platforms[0].size.z.bitPattern &+ kind)
    }
    let taken = others.flatMap(\.middle)
    var solids: [Solid] = []
    var trees: [(z: Double, tree: Instance)] = []
    var looks: [(grey: Float, casts: Bool, colour: SIMD3<Float>)] = []

    func add(_ low: SIMD3<Double>, _ high: SIMD3<Double>, grey: Float, casts: Bool = true, isGround: Bool = false,
      colour: SIMD3<Float> = .one
    ) {
      solids.append(Solid(low: low, high: high, isGround: isGround))
      looks.append((grey, casts, colour))
    }
    /// The bottom of the canyon, in pieces of 16 metres, always well below the platforms near it.
    let first = -96.0
    let last = min(track.nextChoice?.end ?? track.length + 320, stretch.to)
    let grounds = stride(from: first, to: last, by: 16).map { z in
      let near = track.platforms.filter { $0.start < z + 48 && $0.end > z - 32 }
      let platform = near.map(\.top).min() ?? (z < 0 ? track.platforms[0].top : track.platforms[track.platforms.count - 1].top)
      // Another way can go down beside this one, and then the bottom is below that too.
      let middle = path.place([0, 0, z + 8])
      let lower = taken.filter { (($0 - middle) * [1, 0, 1]).length < 90 }.map { $0.y - middle.y }.min() ?? 0
      return platform - 24 + Double(min(0, lower))
    }
    for (index, top) in grounds.enumerated() {
      let z = first + Double(index) * 16
      guard z + 16 > stretch.from else { continue }
      add([-70, top - 40, z], [70, top, z + 16], grey: 0.24, isGround: true)
    }
    /// All that carries something is made here, and it always goes down into the ground.
    func stand(_ x: ClosedRange<Double>, _ z: ClosedRange<Double>, top: Double, grey: Float) {
      func index(_ z: Double) -> Int { max(0, min(grounds.count - 1, Int((z - first) / 16))) }
      let bottom = grounds[index(z.lowerBound)...index(z.upperBound)].min()! - 1
      add([x.lowerBound, bottom, z.lowerBound], [x.upperBound, top, z.upperBound], grey: grey)
    }

    for (index, platform) in track.platforms.enumerated() where platform.start >= stretch.from && platform.start < last {
      // Every fourth or so is a bridge. The others are the top of the rock, which goes in steps down and
      // out to the walls, so that a gap is a crack through all of it.
      let isBridge = index > 0 && random(platform.start, UInt64(index)).first() < 0.25
      let isBeside = track.platforms.contains { $0 != platform && $0.start < platform.end && $0.end > platform.start }
      let (left, right) = (platform.centre.x - platform.size.x / 2, platform.centre.x + platform.size.x / 2)
      // In slices, so that it follows a bend.
      let count = max(1, Int((platform.size.z / 3).rounded()))
      let length = platform.size.z / Double(count)
      for slice in 0..<count {
        let z = platform.start + Double(slice) * length
        // Thin, on the side in the shade. The edge where to jump lies over it.
        if track.isIcy(platform) {
          add(
            [left, platform.top - 0.1, z], [platform.centre.x - 0.3, platform.top + 0.02, z + length + 0.1], grey: 0.75,
            casts: false, colour: [0.62, 0.86, 1])
        }
        if isBridge {
          add([left, platform.top - 0.8, z], [right, platform.top, z + length + 0.1], grey: 0.68)
          continue
        }
        stand(left...right, z...(z + length + 0.1), top: platform.top, grey: 0.68)
        for (out, down, grey) in [(2.0, 3.0, Float(0.5)), (5, 7, 0.42), (24, 12, 0.34)] {
          // Two platforms beside each other stand close, so there only the lowest step is wide.
          let wide = isBeside && out < 24 ? 1 : out
          // Each is a little longer than the one above, so that their ends never lie in one plane.
          stand(
            (left - wide)...(right + wide), (z - down / 24)...(z + length + 0.1 + down / 24),
            top: platform.top - down, grey: grey)
        }
      }
      if isBridge {
        // As wide as the deck, or it looks like it floats from where the car is.
        let spans = max(1, Int((platform.size.z / 14).rounded()))
        for index in 0...spans {
          let z = platform.start + 0.2 + (platform.size.z - 1.6) * Double(index) / Double(spans)
          stand((left + 0.3)...(right - 0.3), z...(z + 1.2), top: platform.top - 0.8, grey: 0.5)
        }
      }
      // The last metre is dark: this is where to jump.
      add([left, platform.top - 0.1, platform.end - 1], [right, platform.top + 0.03, platform.end + 0.02], grey: 0.06, casts: false)
      for x in [left, right] {
        add([x - 0.1, platform.top - 0.1, platform.start + 0.1], [x + 0.1, platform.top + 1, platform.start + 0.3], grey: 0.95)
      }
    }

    // The start and the finish: squares across the road, and a beam on two posts above it.
    var gates = [(z: 6.0, platform: track.platforms[0])]
    if track.nextChoice == nil, let end = track.platforms.last { gates.append((track.length, end)) }
    for (z, platform) in gates where z >= stretch.from && z < last {
      let (left, right) = (platform.centre.x - platform.size.x / 2, platform.centre.x + platform.size.x / 2)
      let top = platform.top
      for x in [left, right - 0.3] {
        add([x, top - 0.5, z], [x + 0.3, top + 8.4, z + 0.3], grey: 0.06)
      }
      let wide = platform.size.x / 8
      for row in 0..<2 {
        for column in 0..<8 {
          let x = left + Double(column) * wide
          let grey: Float = (row + column).isMultiple(of: 2) ? 0.95 : 0.06
          let up = top + 7 + Double(row) * 0.7
          add([x, up, z + 0.05], [x + wide, up + 0.7, z + 0.25], grey: grey)
          let along = z + Double(row) * wide
          add([x, top - 0.1, along], [x + wide, top + 0.03, along + wide], grey: grey, casts: false)
        }
      }
    }

    // Between two ways, for the signs to stand on.
    for choice in track.choices where choice.end > stretch.from && choice.end <= last {
      // Three hang from a beam over the road, on a post at each side.
      if choice.isHard {
        let approach = track.platforms[choice.approach]
        let (z, up) = (approach.end - Signs.beam.back, approach.top + Signs.beam.up)
        for x in [-Signs.beam.half, Signs.beam.half - 0.35] { stand(x...(x + 0.35), z...(z + 0.35), top: up, grey: 0.45) }
        add([-Signs.beam.half, up, z], [Signs.beam.half, up + 0.4, z + 0.35], grey: 0.45)
        continue
      }
      let platform = track.platforms[choice.leftPlatform]
      stand(
        -Signs.rock.half...Signs.rock.half, (platform.start + Signs.rock.from)...(platform.start + Signs.rock.to),
        top: platform.top - Signs.rock.down, grey: 0.42)
    }

    // Steps of rock on both sides, higher further out, and never near the way.
    let walls = Walls(track.biome)
    for z in stride(from: -60, to: last, by: 16) where z >= stretch.from {
      var random = random(z, 7)
      let top = track.platforms.min { abs($0.centre.z - z) < abs($1.centre.z - z) }?.top ?? 0
      for side in [-1.0, 1] {
        for step in 0..<3 {
          let high = top - 5 + Double(step) * walls.step + .random(in: -3...3, using: &random)
          let near = walls.near + Double(step) * 13 + .random(in: 0...4, using: &random)
          let x = side < 0 ? (-near - 16)...(-near) : near...(near + 16)
          // Only low rock where another way goes, until there is room for a wall between them.
          let middle = path.place([side * (near + 8), 0, z])
          guard !taken.contains(where: { (($0 - middle) * [1, 0, 1]).length < 24 }) else { continue }
          stand(x, (z - 8.5)...(z + 8.5), top: high, grey: walls.greys[step])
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
          stand((x - 0.35)...(x + 0.35), (z - 0.35)...(z + 0.35), top: top - 2 + high * 0.4, grey: 0.12)
          let tree = path.transform(at: [x, top - 3, z], scale: SIMD3(Float(high * 0.3), Float(high), Float(high * 0.3)))
          trees.append((z, Instance(tree, grey: 0.2 + 0.1 * .random(in: 0...1, using: &random))))
        }
      }
    }
    self.solids = solids
    self.trees = trees
    still = zip(solids, looks).map { solid, look in
      let (middle, size) = ((solid.low + solid.high) / 2, solid.high - solid.low)
      let place = path.transform(at: middle, scale: SIMD3<Float>(size))
      return (middle.z, Instance(place, grey: look.grey, colour: look.colour, castsShadow: look.casts))
    }
  }
}

/// What the rock at the sides is like, which is most of what tells one biome from another.
private struct Walls {
  /// Metres from the middle of the track to the lowest, and up from each to the next.
  var near = 15.0
  var step = 11.0
  var greys: [Float] = [0.3, 0.38, 0.46]

  init(_ biome: Biome) {
    switch biome {
    case .canyon: break
    // Low and light, with a long view.
    case .desert: (near, step, greys) = (24, 3, [0.62, 0.68, 0.74])
    case .forest: (near, step, greys) = (20, 7, [0.16, 0.19, 0.22])
    // High, with snow on top.
    case .peaks: (near, step, greys) = (17, 19, [0.36, 0.6, 0.95])
    }
  }
}

extension SeededRandom {
  /// One number from 0 to 1.
  fileprivate func first() -> Double {
    var random = self
    return .random(in: 0...1, using: &random)
  }
}
