import Driving
import Foundation
import Shapes

/// A road on trestles of round logs, through one of six kinds of forest. The ground goes from a ravine to a hillside and back on the way.
struct Forest: Setting {
  /// A fall counts at `Feel.fallDepth`, and all of it is seen.
  let depth = 11.0
  /// Nearly all the way to where the haze is full, since a wide screen shows that much on both sides.
  let reach = 312.0
  let fine = 12.0
  let steep = 72.0
  // Chosen by the repo owner on 2026-12-30.
  let haze: Float = 0.85
  let isWater = false
  let isClose = true
  /// Leaves.
  let carried = Carried(size: [0.24, 0.05, 0.16], colour: SIMD3(hex: 0xB9A83C), high: 10, tumbles: true)

  func ground(on track: Track) -> SIMD3<Float>? { SIMD3(hex: Woods.of(track).ground) }

  /// A draw of its own says where it is a hillside and which side is up. It goes by the place in the world, so that it is the same for
  /// all the ways at a choice.
  func rise(_ right: Double, at place: SIMD2<Double>, on track: Track) -> Double {
    func soft(_ value: Double, _ from: Double, _ to: Double) -> Double {
      let share = max(0, min(1, (value - from) / (to - from)))
      return share * share * (3 - 2 * share)
    }
    let seed = track.seed ^ 0x6A0D
    let (turn, isRight) = (Double(seed % 628) / 100, seed.isMultiple(of: 2))
    let hill = soft(sin(place.y / 95 + 0.6 * sin(place.x / 80 + turn) + turn), -0.35, 0.35)
    let away = abs(right)
    let ravine = 9 * soft(away, 7, 26) + 2 * soft(away, 26, 70)
    let slope = (right > 0) == isRight ? 9 * soft(away, 7, 22) + 6 * soft(away, 20, 70) : -5 * soft(away, 7, 26) - 4 * soft(away, 24, 70)
    return ravine + (slope - ravine) * hill
  }

  /// Two logs along the road, and frames of round ones under them that lean out.
  func carry(_ platform: Platform, on site: inout Site) {
    let (left, right, under, middle, post) = (platform.left, platform.right, platform.under, platform.box.centre.x, Scenery.post.mesh)
    let (log, bark) = (SIMD3<Float>(hex: 0x7C6248), SIMD3<Float>(hex: 0x5E4A3A))
    let (middles, long) = platform.pieces(about: 4)
    for z in middles { for x in [left + 0.6, right - 0.6] { site.add([x - 0.22, under - 0.42, z - long / 2], [x + 0.22, under, z + long / 2], log) } }
    for (index, z) in platform.posts(about: 6.5).enumerated() {
      site.add([left - 0.3, under - 0.85, z - 0.22], [right + 0.3, under - 0.4, z + 0.22], log)
      for (x, side) in [(left + 0.6, -1.0), (right - 0.6, 1.0)] {
        site.pole((x - 0.26)...(x + 0.26), (z - 0.26)...(z + 0.26), top: under - 0.8, bark, mesh: post)
        guard !platform.isAside else { continue }
        let down = under - 0.8 - site.floor(x, z) + 1
        site.put(post, [x + side * 0.1 * down, under - 0.8 - down / 2, z], [0.38, hypot(down, 0.2 * down), 0.38], bark, roll: side * atan(0.2))
      }
      let across = right - left - 1.2
      for level in 0..<2 {
        let up = under - 1.2 - Double(level) * 4.4
        let turn = atan2(3.6, across) * ((index + level).isMultiple(of: 2) ? 1 : -1)
        site.put(post, [middle, up - 1.8, z + 0.28], [0.26, hypot(across, 3.6), 0.26], log, roll: turn - .pi / 2)
        site.put(post, [middle, up - 4, z], [0.3, across + 0.6, 0.3], log, roll: .pi / 2)
      }
    }
  }

  func surround(_ site: inout Site) {
    let woods = Woods.of(site.track)
    for tree in woods.planted(on: site) { grow(tree, on: &site) }
    for z in site.places(every: 4.5) {
      var random = site.random(z, 24)
      for side in [-1.0, 1] { lay(woods.low(using: &random), beside: side, z, on: &site, &random) }
    }
    guard woods == .wet else { return }
    for z in site.places(every: 13) {
      var random = site.random(z, 25)
      // Still water where the ground is low, under the road and beside it.
      let (x, wide) = (Double.random(in: -9...9, using: &random), Double.random(in: 7...13, using: &random))
      site.put(Scenery.post.mesh, [x, site.floor(x, z) + 0.25, z], [wide, 0.3, wide * 0.8], SIMD3(hex: 0x24404A), turn: x, casts: false)
      site.ring(x, z, wide * 0.24)
    }
  }

  func fill(_ ground: Ground, on track: Track) -> [(z: Double, mesh: Int, block: Instance)] {
    Woods.of(track).groves(on: ground, of: track).flatMap { grove -> [(z: Double, mesh: Int, block: Instance)] in
      let (look, low) = (grove.kind.colours, ground.height(at: [Float(grove.at.x), 0, Float(grove.at.y)]))
      let place = Transform(
        at: [Float(grove.at.x), Float(low + grove.high / 2), Float(grove.at.y)], turn: grove.turn,
        scale: SIMD3<Float>([Woods.Grove.wide, 1, Woods.Grove.wide] * grove.high))
      func part(_ mesh: Scenery, _ colour: UInt32) -> (z: Double, mesh: Int, block: Instance) {
        (grove.z, mesh.mesh, Instance(place, grey: 1, colour: SIMD3(hex: colour) * grove.shade, castsShadow: false))
      }
      let crowns: Scenery = switch grove.kind {
      case .spruce: .firs
      case .pine: .pines
      case .birch, .alder: .birches
      case .beech: .beeches
      case .aspen, .rowan: .aspens
      }
      return grove.kind == .spruce ? [part(crowns, look.leaves)] : [part(crowns, look.leaves), part(.boles, look.bark)]
    }
  }

  private func grow(_ tree: Woods.Planted, on site: inout Site) {
    var random = tree.random
    let shade = Float.random(in: 0.8...1.12, using: &random)
    let turn = Double.random(in: 0...6, using: &random)
    let (x, z, high, thick, ground) = (tree.x, tree.z, tree.high, tree.trunk, site.floor(tree.x, tree.z))
    let (from, wide, look) = (tree.kind.crown.from, tree.kind.crown.wide * high, tree.kind.colours)
    /// Between two shares of its height.
    func part(_ mesh: Scenery, _ colour: SIMD3<Float>, _ low: Double, _ top: Double, _ wide: Double) {
      site.put(mesh.mesh, [x, ground + high * (low + top) / 2, z], [wide, high * (top - low), wide], colour * shade, turn: turn)
    }
    // It goes a little into the ground, which slopes, and into the crown.
    part(.bole, SIMD3(hex: look.bark), -0.05, from + 0.3, thick * 1.5)
    switch tree.kind {
    case .spruce: part(.fir, SIMD3(hex: look.leaves), from, 1, wide)
    case .pine:
      // The bark is orange further up.
      part(.bole, SIMD3(hex: 0xB0704A), 0.36, from + 0.32, thick * 1.24)
      part(.pine, SIMD3(hex: look.leaves), from, 1, wide)
    case .birch:
      part(.marks, SIMD3(hex: 0x3C3834), -0.05, from + 0.3, thick * 1.5)
      part(.birch, SIMD3(hex: look.leaves), from, 1, wide)
    case .beech: part(.beech, SIMD3(hex: look.leaves), from, 1, wide)
    case .aspen: part(.aspen, SIMD3(hex: look.leaves), from, 1, wide)
    case .alder: part(.birch, SIMD3(hex: look.leaves), from, 1, wide)
    case .rowan:
      part(.aspen, SIMD3(hex: look.leaves), from, 1, wide)
      // Its berries.
      part(.birch, SIMD3(hex: 0xB4502E), 0.42, 0.74, wide * 0.9)
    }
  }

  private func lay(_ low: Woods.Low, beside side: Double, _ z: Double, on site: inout Site, _ random: inout SeededRandom) {
    let x = side * .random(in: 6...24, using: &random)
    let wide = Double.random(in: low.wide, using: &random)
    let shade = Float.random(in: 0.86...1.1, using: &random)
    guard site.isEmpty(x, z, wide / 2 + Woods.beside) else { return }
    let high = wide * low.kind.high
    site.put(Scenery.bush.mesh, [x, site.floor(x, z) + high * 0.3, z], [wide, high, wide], SIMD3(hex: low.colour) * shade)
  }
}
