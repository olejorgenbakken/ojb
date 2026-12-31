import Driving
import Foundation
import Shapes

/// All that stands still along one way: the road, what carries it, and the rock and the water around it.
struct Rock {
  /// One block that stands still, on the track: how far right, how high and how far along.
  struct Solid {
    var low: SIMD3<Double>
    var high: SIMD3<Double>
    var isGround = false

    func holds(_ at: SIMD3<Double>) -> Bool {
      low.x < at.x && high.x > at.x && low.y < at.y && high.y > at.y && low.z < at.z && high.z > at.z
    }
  }
  /// `mesh` is which of the meshes of `Blocks` it is drawn with, and `life` what it does by itself. What `isSecret`
  /// glints for good lamps.
  typealias Still = (z: Double, mesh: Int, block: Instance, life: Life?, isSecret: Bool, slide: Slide?)
  /// How what lies on a platform that slides does it, and which way that is in the world.
  struct Slide {
    let sway: Sway
    let side: SIMD4<Float>
  }
  let solids: [Solid]
  let still: [Still]

  /// The road that the first ledge is the end of. It is seen behind the car, and nobody drives there.
  static func approach(_ track: Track) -> Box {
    let edge = track.before.edge
    let long = 60.0
    return Box(centre: edge - [0, 0.5, Ledge.deep + long / 2], size: [8, 1, long])
  }

  /// `beside` is where others go, and nothing stands in their way.
  init(_ stretch: Stretch, beside others: [Stretch], on ground: Ground) {
    let track = stretch.track
    let (palette, setting) = (Palette(stretch.biome), stretch.biome.setting)
    var site = Site(stretch, beside: others, on: ground, palette)
    let last = stretch.last

    let approach = Self.approach(track)
    var roads = (track.platforms + track.below).enumerated().map { (index: $0.offset, box: $0.element, isJumped: true) }
    // The last one ends where the ledge begins, and there is nothing to jump over.
    if let end = track.after?.edge.z, let last = track.platforms.last {
      let long = last.size.z - Ledge.deep
      let box = Box(centre: [last.centre.x, last.centre.y, end - Ledge.deep - long / 2], size: [last.size.x, last.size.y, long])
      roads[track.platforms.count - 1] = (track.platforms.count - 1, box, false)
    }
    if stretch.from == -.infinity { roads.append((0, approach, false)) }
    for (index, platform, isJumped) in roads where platform.end > stretch.from && platform.start < last && platform.start < stretch.roadEnds {
      let (left, right) = (platform.centre.x - platform.size.x / 2, platform.centre.x + platform.size.x / 2)
      let turns = track.bends.contains { $0.start < platform.end && $0.end > platform.start }
        || track.slopes.contains { $0.range.overlaps(platform.start...platform.end) }
      // The stone that is driven on is just as large as the platform of the rules, and what is under it casts its shadow.
      // Where it turns it is in short pieces.
      let thick = 0.45
      let (kicker, isLoose) = (isJumped && index < track.platforms.count ? track.kickers[index] : nil, track.sways[index] != nil || track.tilts[index] != nil)
      // On what the car goes over, `solids` has all that stands still.
      func pave(_ low: SIMD3<Double>, _ high: SIMD3<Double>, _ colour: SIMD3<Float>, casts: Bool = false, isSecret: Bool = false) {
        if isLoose { site.lay(low, high, colour, on: index, casts: casts) } else { site.add(low, high, colour, casts: casts, isSecret: isSecret) }
      }
      let count = max(1, Int((platform.size.z / (turns ? 3 : 24)).rounded(.up)))
      let length = platform.size.z / Double(count)
      for piece in 0..<count {
        let from = platform.start + Double(piece) * length
        // Into the next, or there is a crack between them on the outside of a bend.
        let to = min(platform.end, from + length + 0.35)
        let isInside = track.tunnel?.range.contains((from + to) / 2) ?? false
        let (low, high): (SIMD3, SIMD3) = ([left, platform.top - thick, from], [right, platform.top, to])
        // One and a half centimetres between two that are not equally lit, or they flicker where they meet.
        if isInside { Mountain.pave(low, high + [0, piece.isMultiple(of: 2) ? 0 : 0.015, 0], in: track.tunnel!, on: &site) } else { pave(low, high, palette.road) }
        // Thin, on the side in the shade. The edge where to jump lies over it.
        if track.isIcy(platform) {
          pave([left, platform.top - 0.1, from], [platform.centre.x - 0.3, platform.top + 0.02, to], SIMD3(hex: 0x9CC8E4))
        }
      }
      for z in stride(from: platform.start + 3, to: platform.end - 3, by: 5) {
        let (low, high): (SIMD3, SIMD3) = ([platform.centre.x - 0.14, platform.top - 0.1, z], [platform.centre.x + 0.14, platform.top + 0.025, z + 1.6])
        if let tunnel = track.tunnel, tunnel.range.contains(z) {
          Mountain.pave(low, high, isLine: true, in: tunnel, on: &site)
        } else {
          pave(low, high, palette.strata[0], isSecret: platform == track.below.first)
        }
      }
      // Above another road it stands on the half that is not over it.
      var held = platform
      if let low = track.below.first(where: { $0.top < platform.top && $0.start < platform.end && $0.end > platform.start }) {
        held.centre.x += (low.centre.x > platform.centre.x ? -0.25 : 0.25) * platform.size.x
        held.size.x /= 2
      }
      let isAside = held != platform
      var under = platform.top - thick
      if isLoose {
        // What carries it is narrower, so that it is seen that it leans over that or slides past it.
        held.size.x *= track.tilts[index] == nil ? 0.7 : 0.45
        under -= 0.4
        let sway = track.sways[index]
        for z in [platform.start + platform.size.z * 0.2, platform.end - platform.size.z * 0.2] {
          let half = sway == nil ? held.size.x / 2 : platform.size.x / 2 + sway!.far
          site.add([platform.centre.x - half, under, z - 0.35], [platform.centre.x + half, under + 0.38, z + 0.35], palette.strata[2])
        }
      }
      setting.carry(Platform(box: held, index: index, under: under, isAside: isAside), on: &site)
      // The last metre is dark: this is where to jump.
      if isJumped, kicker != platform.size.x {
        pave([left, platform.top - 0.1, platform.end - 1], [right, platform.top + 0.03, platform.end + 0.02], palette.edge)
      }
      // Where it throws the car it bends up, dark and pale in turn.
      if let kicker {
        let (steps, long) = (6, Track.kickerLong / 6)
        for step in 0..<steps {
          let from = platform.end - Double(steps - step) * long
          let (low, high) = (Track.bend(from - platform.end), Track.bend(from + long - platform.end))
          site.lay(
            [platform.centre.x - kicker / 2, platform.top + (low + high) / 2 - 0.35, from - 0.04],
            [platform.centre.x + kicker / 2, platform.top + (low + high) / 2 + 0.03, from + long + 0.04],
            step.isMultiple(of: 2) ? palette.strata[0] : palette.edge, on: index, up: (high - low) / long, casts: true)
        }
      }
      if platform == track.below.last { Self.ramp(at: platform, on: &site) }
      for x in [left, right] {
        pave([x - 0.1, platform.top - 0.1, platform.start + 0.1], [x + 0.1, platform.top + 1, platform.start + 0.3], palette.road, casts: true)
      }
    }

    if track.hasMarks, let first = track.below.first, let edge = track.platforms.last(where: { $0.end < first.start }) {
      Self.marks(on: edge, towards: first, on: &site)
    }

    // The finish: squares across the road, and a crossbar on two posts above it. The first ledge has one behind it too, since it
    // is where another track ended.
    var gates = [(z: track.before.finish, platform: approach)]
    if track.nextChoice == nil, let end = track.platforms.last { gates.append((track.length, end)) }
    for (z, platform) in gates where z >= stretch.from && z < min(last, stretch.roadEnds) {
      let (left, right) = (platform.centre.x - platform.size.x / 2, platform.centre.x + platform.size.x / 2)
      let top = platform.top
      for x in [left, right - 0.3] {
        site.add([x, top - 0.5, z], [x + 0.3, top + 8.4, z + 0.3], Palette.tyre)
      }
      let wide = platform.size.x / 8
      for row in 0..<2 {
        for column in 0..<8 {
          let x = left + Double(column) * wide
          let colour = (row + column).isMultiple(of: 2) ? Palette.stone : Palette.tyre
          let up = top + 7 + Double(row) * 0.7
          site.add([x, up, z + 0.05], [x + wide, up + 0.7, z + 0.25], colour)
          let along = z + Double(row) * wide
          site.add([x, top - 0.1, along], [x + wide, top + 0.03, along + wide], colour, casts: false)
        }
      }
    }

    // Between two ways, for the signs to stand on.
    for choice in track.choices where choice.end > stretch.from && choice.end <= min(last, stretch.roadEnds) {
      guard choice.left.hasSign || choice.right.hasSign else { continue }
      let platform = track.platforms[choice.leftPlatform]
      var random = site.random(platform.start, 5)
      let under = site.bands(&random, 1.2...2.4, out: -0.1...0.3)
      site.stack(
        -Signs.rock.half...Signs.rock.half, (platform.start + Signs.rock.from)...(platform.start + Signs.rock.to),
        top: platform.top - Signs.rock.down, under, uneven: 0.1, &random)
    }

    if let tunnel = track.tunnel, stretch.from < tunnel.range.upperBound { Mountain.build(tunnel, on: &site) }
    setting.surround(&site)
    if track.nextChoice == nil, stretch.to == .infinity, stretch.roadEnds == .infinity { Horizon.build(on: &site) }
    (solids, still) = (site.solids, site.still)
  }

  /// Boards that lean up over the end of the road below.
  private static func ramp(at platform: Box, on site: inout Site) {
    let (long, wide, colour) = (4.4, platform.size.x / 6, site.palette.strata[0])
    for board in 0..<6 {
      let x = platform.centre.x - platform.size.x / 2 + (Double(board) + 0.5) * wide
      site.put(
        0, [x, platform.top + 0.62, platform.end - long / 2 + 0.1], [wide * 0.92, 0.16, long], board.isMultiple(of: 2) ? colour : colour * 0.8,
        pitch: -0.3)
    }
    for x in [platform.centre.x - platform.size.x * 0.4, platform.centre.x + platform.size.x * 0.4] {
      site.put(0, [x, platform.top + 0.5, platform.end - 0.5], [0.3, 1, 0.3], site.palette.strata[2])
    }
  }

  /// Two tyres that turned over the side, darker the harder they did.
  private static func marks(on platform: Box, towards low: Box, on site: inout Site) {
    let (side, steps, long) = (low.centre.x > platform.centre.x ? 1.0 : -1, 20, 24.0)
    func place(_ step: Int) -> SIMD2<Double> {
      let share = Double(step) / Double(steps)
      return [platform.centre.x + side * share * share * (platform.size.x / 2 - 1), platform.end - long * (1 - share)]
    }
    for step in 0..<steps {
      let (from, to) = (place(step), place(step + 1))
      let (middle, along) = ((from + to) / 2, to - from)
      let colour = site.palette.road * Float(0.62 - 0.4 * Double(step) / Double(steps))
      for wheel in [-0.75, 0.75] {
        site.put(
          0, [middle.x + wheel, platform.top + 0.035, middle.y], [0.3, 0.02, hypot(along.x, along.y) + 0.05], colour,
          turn: atan2(along.x, along.y), casts: false)
      }
    }
  }
}
