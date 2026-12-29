import Driving
import Foundation
import Shapes

/// A track as far as it is drawn: metres along it.
struct Route {
  let track: Track
  let path: Path
  var from: Double
  var to: Double

  /// Where its middle goes, every fourth metre.
  var middle: [SIMD3<Float>] {
    let first = max(-60, from)
    let last = min(to, track.nextFork?.end ?? track.length + 60)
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

  /// `beside` is where others go, and nothing stands in their way.
  init(_ route: Route, beside others: [Route]) {
    let (track, path) = (route.track, route.path)
    /// The same for the same place, also when more of the track is made later.
    func random(_ place: Double, _ kind: UInt64) -> SeededRandom {
      SeededRandom(state: place.bitPattern &* 31 &+ track.floors[0].size.z.bitPattern &+ kind)
    }
    let taken = others.flatMap(\.middle)
    var solids: [Solid] = []
    var looks: [(grey: Float, casts: Bool)] = []

    func add(_ low: SIMD3<Double>, _ high: SIMD3<Double>, grey: Float, casts: Bool = true, isGround: Bool = false) {
      solids.append(Solid(low: low, high: high, isGround: isGround))
      looks.append((grey, casts))
    }
    /// The bottom of the canyon, in pieces of 16 metres, always well below the floors near it.
    let first = -96.0
    let last = min(track.nextFork?.end ?? track.length + 320, route.to)
    let grounds = stride(from: first, to: last, by: 16).map { z in
      let near = track.floors.filter { $0.start < z + 48 && $0.end > z - 32 }
      let floor = near.map(\.top).min() ?? (z < 0 ? track.floors[0].top : track.floors[track.floors.count - 1].top)
      return floor - 24
    }
    for (index, top) in grounds.enumerated() {
      let z = first + Double(index) * 16
      guard z + 16 > route.from else { continue }
      add([-70, top - 40, z], [70, top, z + 16], grey: 0.24, isGround: true)
    }
    /// All that carries something is made here, and it always goes down into the ground.
    func stand(_ x: ClosedRange<Double>, _ z: ClosedRange<Double>, top: Double, grey: Float) {
      func index(_ z: Double) -> Int { max(0, min(grounds.count - 1, Int((z - first) / 16))) }
      let bottom = grounds[index(z.lowerBound)...index(z.upperBound)].min()! - 1
      add([x.lowerBound, bottom, z.lowerBound], [x.upperBound, top, z.upperBound], grey: grey)
    }

    for (index, floor) in track.floors.enumerated() where floor.start >= route.from && floor.start < last {
      // Every fourth or so is a bridge. The others are the top of the rock, which goes in steps down and
      // out to the walls, so that a gap is a crack through all of it.
      let isBridge = index > 0 && random(floor.start, UInt64(index)).first() < 0.25
      let isBeside = track.floors.contains { $0 != floor && $0.start < floor.end && $0.end > floor.start }
      let (left, right) = (floor.centre.x - floor.size.x / 2, floor.centre.x + floor.size.x / 2)
      // In slices, so that it follows a bend.
      let count = max(1, Int((floor.size.z / 3).rounded()))
      let length = floor.size.z / Double(count)
      for slice in 0..<count {
        let z = floor.start + Double(slice) * length
        if isBridge {
          add([left, floor.top - 0.8, z], [right, floor.top, z + length + 0.1], grey: 0.68)
          continue
        }
        stand(left...right, z...(z + length + 0.1), top: floor.top, grey: 0.68)
        for (out, down, grey) in [(2.0, 3.0, Float(0.5)), (5, 7, 0.42), (24, 12, 0.34)] {
          // Two floors beside each other stand close, so there only the lowest step is wide.
          let wide = isBeside && out < 24 ? 1 : out
          // Each is a little longer than the one above, so that their ends never lie in one plane.
          stand(
            (left - wide)...(right + wide), (z - down / 24)...(z + length + 0.1 + down / 24),
            top: floor.top - down, grey: grey)
        }
      }
      if isBridge {
        // As wide as the deck, or it looks like it floats from where the car is.
        let spans = max(1, Int((floor.size.z / 14).rounded()))
        for index in 0...spans {
          let z = floor.start + 0.2 + (floor.size.z - 1.6) * Double(index) / Double(spans)
          stand((left + 0.3)...(right - 0.3), z...(z + 1.2), top: floor.top - 0.8, grey: 0.5)
        }
      }
      // The last metre is dark: this is where to jump.
      add([left, floor.top - 0.1, floor.end - 1], [right, floor.top + 0.03, floor.end + 0.02], grey: 0.06, casts: false)
      for x in [left, right] {
        add([x - 0.1, floor.top - 0.1, floor.start + 0.1], [x + 0.1, floor.top + 1, floor.start + 0.3], grey: 0.95)
      }
      // The flag shows the wind of the jump that begins here.
      let wind = index < track.winds.count ? track.winds[index] : 0
      if abs(wind) > 0.5 {
        let foot = wind > 0 ? right : left
        let tip = foot + wind * 0.35 + (wind > 0 ? 0.6 : -0.6)
        let z = floor.end - 1.2
        add([foot - 0.06, floor.top - 0.5, z - 0.06], [foot + 0.06, floor.top + 4, z + 0.06], grey: 0.06)
        add([min(foot, tip), floor.top + 3.2, z - 0.05], [max(foot, tip), floor.top + 4, z + 0.05], grey: 0.95)
      }
    }

    // Between two ways, for the signs to stand on.
    for fork in track.forks where fork.end > route.from && fork.end <= last {
      let floor = track.floors[fork.leftFloor]
      stand(
        -Signs.rock.half...Signs.rock.half, (floor.start + Signs.rock.from)...(floor.start + Signs.rock.to),
        top: floor.top - Signs.rock.down, grey: 0.42)
    }

    // The canyon: steps of rock on both sides, higher further out, and never near the way.
    for z in stride(from: -60, to: last, by: 16) where z >= route.from {
      var random = random(z, 7)
      let top = track.floors.min { abs($0.centre.z - z) < abs($1.centre.z - z) }?.top ?? 0
      for side in [-1.0, 1] {
        for step in 0..<3 {
          let high = top - 5 + Double(step) * 11 + .random(in: -3...3, using: &random)
          let near = 15 + Double(step) * 13 + .random(in: 0...4, using: &random)
          let x = side < 0 ? (-near - 16)...(-near) : near...(near + 16)
          // Only low rock where another way goes, until there is room for a wall between them.
          let middle = path.place([side * (near + 8), 0, z])
          guard !taken.contains(where: { (($0 - middle) * [1, 0, 1]).length < 24 }) else { continue }
          stand(x, (z - 8.5)...(z + 8.5), top: high, grey: 0.3 + 0.08 * Float(step))
        }
      }
    }
    self.solids = solids
    still = zip(solids, looks).map { solid, look in
      let (middle, size) = ((solid.low + solid.high) / 2, solid.high - solid.low)
      let place = path.transform(at: middle, scale: SIMD3<Float>(size))
      return (middle.z, Instance(place, grey: look.grey, castsShadow: look.casts))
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
