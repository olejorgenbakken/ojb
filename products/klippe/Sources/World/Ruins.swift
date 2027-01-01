import Driving
import Foundation

/// A SKETCH for #572. A road on walls and pillars that were once a temple, with jungle that grows over all of it. What was carved as
/// people has lost its head, so that nothing of stone has a face.
struct Ruins: Setting {
  let depth = 14.5
  let reach = 150.0
  let isWater = false
  let isClose = true
  let haze: Float = 0.2
  let sight: Float = 320
  let carried = Carried(size: [0.34, 0.05, 0.16], colour: SIMD3(hex: 0x7C8A4E), high: 5, tumbles: true)

  private static let leaves = [0x4E6A38, 0x5C7840, 0x42603C, 0x6E7E42].map { SIMD3<Float>(hex: $0) }
  private static let vine = SIMD3<Float>(hex: 0x56713C)
  private static let bark = SIMD3<Float>(hex: 0x6A5748)
  private static let dark = SIMD3<Float>(hex: 0x37332F)

  private func stone(_ site: Site, _ random: inout SeededRandom) -> SIMD3<Float> {
    site.palette.strata[[0, 1, 1, 3].randomElement(using: &random)!] * Float.random(in: 0.84...0.98, using: &random)
  }

  func carry(_ platform: Platform, on site: inout Site) {
    var random = site.random(platform.box.start, 841)
    if Double.random(in: 0...1, using: &random) < 0.55, !platform.isAside { pillars(under: platform, &site, &random) } else { terrace(under: platform, &site, &random) }
  }

  private func pillars(under platform: Platform, _ site: inout Site, _ random: inout SeededRandom) {
    let (box, under) = (platform.box, platform.under), beam = stone(site, &random), post = Scenery.post.mesh
    let (middles, length) = platform.pieces(about: 7)
    for z in middles { site.add([platform.left - 0.5, under - 1.3, z - length / 2 + 0.06], [platform.right + 0.5, under, z + length / 2 - 0.06], beam * Float.random(in: 0.92...1.04, using: &random)) }
    for z in platform.posts(about: 6.5, in: 1.3) {
      for side in [-1.0, 1] {
        let (x, colour) = (box.centre.x + side * (platform.wide / 2 - 0.8), stone(site, &random)), low = site.floor(x, z)
        site.add([x - 1.25, under - 2, z - 1.25], [x + 1.25, under - 1.3, z + 1.25], colour * 0.9)
        site.pole((x - 0.85)...(x + 0.85), (z - 0.85)...(z + 0.85), top: under - 2, colour, mesh: post)
        // It is made of drums, and there is a line between them.
        for up in stride(from: low + 3.2, to: under - 3, by: 4.5) { site.put(post, [x, up, z], [1.76, 0.12, 1.76], colour * 0.62, casts: false) }
        site.put(0, [x, low + 0.7, z], [2.8, 2, 2.8], colour * 0.86)
        if Double.random(in: 0...1, using: &random) < 0.42 { creeper([x + side * 0.9, under - 1.2, z], long: .random(in: 3...9, using: &random), wide: 1.1, side, &site, &random) }
      }
    }
    let low = site.floor(box.centre.x, box.centre.z)
    site.put(Blocks.stone, [box.centre.x, low + 0.1, box.centre.z], [platform.wide + 4.4, 1, box.size.z + 2], site.palette.strata[2] * 1.1)
  }

  /// A wall in steps, each a little further out, with moss where it is flat.
  private func terrace(under platform: Platform, _ site: inout Site, _ random: inout SeededRandom) {
    let box = platform.box, (middles, length) = platform.pieces(about: 6)
    for z in middles {
      let bottom = site.floor(box.centre.x, z) - 1.5
      var (top, step) = (platform.under, 0)
      while top > bottom {
        let high = [0.9, 3.2, 0.7, 3.4, 0.8, 9][min(step, 5)], low = top - high < bottom + 1 ? bottom : top - high
        // A thin course stands out over the one below it.
        let out = platform.isAside ? -0.1 : [0.45, 0.1, 0.9, 0.55, 1.5, 1.1][min(step, 5)]
        let (from, to) = (max(box.start + 0.1, z - length / 2), min(box.end - 0.1, z + length / 2))
        let colour = stone(site, &random)
        site.add([platform.left - out, low, from + 0.03], [platform.right + out, top, to - 0.03], colour)
        if step % 2 == 1, high > 3, top - low > 2.5 {
          // A blind doorway in every other piece.
          for side in [-1.0, 1] where Double.random(in: 0...1, using: &random) < 0.5 {
            site.put(0, [box.centre.x + side * (platform.wide / 2 + out + 0.02), low + 1.15, z], [0.1, 2.3, 1.5], Self.dark, casts: false)
          }
        }
        if step > 0, step % 2 == 0, !platform.isAside { for side in [-1.0, 1] {
          site.put(Wild.pan.mesh, [box.centre.x + side * (platform.wide / 2 + out - 0.3), top + 0.06, z], [0.9, 1, length * 0.9], site.palette.cap, casts: false)
          if Double.random(in: 0...1, using: &random) < 0.4 { creeper([box.centre.x + side * (platform.wide / 2 + out), top, z + .random(in: -2...2, using: &random)], long: .random(in: 2...5, using: &random), wide: 1.5, side, &site, &random) }
        } }
        top = low
        step += 1
      }
    }
  }

  /// What hangs down over an edge, in strands that are not as long.
  private func creeper(_ top: SIMD3<Double>, long: Double, wide: Double, _ side: Double, _ site: inout Site, _ random: inout SeededRandom) {
    for index in 0..<4 {
      let high = long * .random(in: 0.45...1, using: &random)
      site.put(Coast.wisp.mesh, top + [side * 0.1, 0.3 - high / 2, (Double(index) - 1.5) * wide * 0.42], [0.4, high * 1.05, wide * 0.62], Self.vine * Float.random(in: 0.8...1.08, using: &random))
    }
  }

  func surround(_ site: inout Site) {
    for z in site.places(every: 13) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 843 : 844)
        let row = Int((z + 60) / 13)
        // A temple now and then, first on one side and then on the other.
        let hasTemple = row % 9 == (side < 0 ? 2 : 6) && site.isOwn(side * 50, z) && site.isEmpty(side * 50, z, 22)
        if hasTemple { temple(side, z, &site, &random) }
        let isByTemple = [(row + 2) % 9, (row + 1) % 9, row % 9, (row + 8) % 9, (row + 7) % 9].contains(side < 0 ? 2 : 6)
        for (step, near) in [14.0, 25, 38, 56, 78].enumerated() {
          let x = side * (near + .random(in: 0...10, using: &random)), along = z + .random(in: -6...6, using: &random), draw = Double.random(in: 0...1, using: &random)
          guard !(isByTemple && step > 0 && step < 4), draw < [0.42, 0.64, 0.68, 0.68, 0.6][step], site.isOwn(x, along), site.isEmpty(x, along, step == 0 ? 5 : 7) else { continue }
          tree(x, along, isLow: step == 0, &site, &random)
        }
        for _ in 0..<3 {
          let (x, along, high) = (side * Double.random(in: 7...34, using: &random), z + .random(in: -6...6, using: &random), Double.random(in: 1.4...3.4, using: &random))
          guard site.isOwn(x, along), site.isEmpty(x, along, 2.5) else { continue }
          let isFern = Double.random(in: 0...1, using: &random) < 0.72, low = site.floor(x, along)
          site.put(isFern ? Coast.fern.mesh : Scenery.bush.mesh, [x, low + high * (isFern ? 0.3 : 0.25), along], [high * 1.7, high, high * 1.7], Self.leaves.randomElement(using: &random)! * 0.94, turn: high * 9)
        }
        if row % 4 == (side < 0 ? 0 : 2), !isByTemple { remains(side, z, kind: row / 4, &site, &random) }
      }
    }
  }

  private func tree(_ x: Double, _ z: Double, isLow: Bool, _ site: inout Site, _ random: inout SeededRandom) {
    let low = site.floor(x, z), high = Double.random(in: isLow ? 8...12 : 15...25, using: &random), turn = Double.random(in: 0...6, using: &random)
    let leaf = Self.leaves.randomElement(using: &random)! * Float.random(in: 0.84...1.04, using: &random)
    if isLow || Double.random(in: 0...1, using: &random) < 0.3 {
      let lean = Double.random(in: -0.14...0.14, using: &random), tall = high * 0.9
      site.put(Scenery.bole.mesh, [x, low + tall / 2 - 0.3, z], [tall * 0.07, tall + 0.6, tall * 0.07], Self.bark * 1.1, roll: lean)
      site.put(Coast.palm.mesh, [x - lean * tall * 0.5, low + tall + 0.2, z], [tall * 0.78, tall * 0.34, tall * 0.78], leaf, turn: turn)
    } else {
      let crown = high * .random(in: 0.56...0.74, using: &random)
      site.put(Coast.flare.mesh, [x, low + high * 0.36, z], [high * 0.26, high * 0.76, high * 0.26], Self.bark, turn: turn)
      site.put([Scenery.beech, .aspen].randomElement(using: &random)!.mesh, [x, low + high * 0.84, z], [crown, high * 0.44, crown], leaf, turn: turn)
    }
  }

  /// Terraces with stairs up to a small house, and trees on them.
  private func temple(_ side: Double, _ z: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let (x, low) = (side * 50, site.floor(side * 50, z)), steps = 6, high = 3.9
    for step in 0..<steps {
      let wide = 36 - Double(step) * 5.1, up = low + Double(step) * high, colour = stone(site, &random) * 0.94
      site.put(0, [x, up + high / 2 - 0.8, z], [wide, high, wide], colour)
      site.put(0, [x, up + high - 0.4, z], [wide + 0.9, 0.9, wide + 0.9], colour * 0.88)
      for edge in [-1.0, 1] { for _ in 0..<2 {
        let along = edge * Double.random(in: 4...(wide / 2 - 1), using: &random)
        if Double.random(in: 0...1, using: &random) < 0.55 { creeper([x - side * (wide / 2 + 0.4), up + high, z + along], long: 3.6, wide: 2.6, -side, &site, &random) }
      } }
      if step < 4, Double.random(in: 0...1, using: &random) < 0.6 {
        let wild = Double.random(in: 2.5...4.5, using: &random)
        site.put(Scenery.bush.mesh, [x - side * (wide / 2 - 1.2), up + high + 0.8, z - wide * 0.36], [wild, wild * 0.8, wild], Self.leaves.randomElement(using: &random)!)
      }
    }
    // The stairs, towards the road.
    let count = 18, all = Double(steps) * high, foot = 18.0 + 2.6
    for index in 0..<count {
      let share = (Double(index) + 0.5) / Double(count), out = foot - share * 15.2, up = low + share * all
      site.put(0, [x - side * (out - 1.4), up - 0.9, z], [2.9, all / Double(count) + 1.8, 5.4], site.palette.strata[0] * (index.isMultiple(of: 2) ? 0.92 : 0.86))
    }
    for edge in [-3.2, 3.2] { site.rod([x - side * (foot - 0.6), low + 0.4, z + edge], [x - side * 4.6, low + all + 0.6, z + edge], 1.2, site.palette.strata[1]) }
    let top = low + all
    for edge in [-2.9, 2.9] { site.put(0, [x - side * 2.6, top + 2, z + edge], [1.4, 4.4, 1.4], site.palette.strata[1]) }
    site.put(0, [x + side, top + 2, z], [5, 4.4, 7], site.palette.strata[1] * 0.9)
    site.put(0, [x - side * 1.56, top + 1.6, z], [0.2, 3.6, 2.6], Self.dark)
    site.put(0, [x, top + 4.6, z], [8.6, 1, 8.6], site.palette.strata[0] * 0.9)
    site.put(0, [x + side * 0.4, top + 6, z], [5.4, 2, 5.4], site.palette.strata[1] * 0.96)
  }

  /// Pillars that hold nothing, a stone with a point, or one who sits and has lost his head.
  private func remains(_ side: Double, _ z: Double, kind: Int, _ site: inout Site, _ random: inout SeededRandom) {
    let x = side * 17
    guard site.hasRoom(x, z, wide: 12, long: 12) else { return }
    let (low, stone) = (site.floor(x, z), site.palette.strata[0] * 0.92), post = Scenery.post.mesh
    switch kind % 3 {
    case 0:
      site.put(Blocks.stone, [x, low + 0.2, z], [9, 1.2, 17], site.palette.strata[2] * 1.15)
      for (index, high) in [9.0, 4.2, 10, 2.4].enumerated() {
        let along = z - 6.4 + Double(index) * 4.3
        site.put(post, [x, low + high / 2 + 0.6, along], [1.7, high, 1.7], stone)
        if high > 8 { site.put(0, [x, low + high + 0.9, along], [2.6, 0.8, 2.6], stone * 0.9) }
      }
      site.put(post, [x - side * 3, low + 1.5, z + 3], [1.7, 6, 1.7], stone * 0.94, turn: 0.5, pitch: .pi / 2)
      creeper([x - side * 0.8, low + 9.4, z - 6.4], long: 6, wide: 1.5, -side, &site, &random)
    case 1:
      site.put(0, [x, low + 0.9, z], [5.4, 2, 5.4], stone * 0.84)
      site.put(Scenery.crystal.mesh, [x, low + 7.2, z], [2.9, 11.6, 2.9], stone)
      creeper([x - side * 1.4, low + 6, z], long: 5, wide: 1.9, -side, &site, &random)
    default:
      // The knees are towards the road.
      func at(_ out: Double, _ up: Double, _ along: Double) -> SIMD3<Double> { [x + side * out, low + up, z + along] }
      site.put(0, at(0, 1.1, 0), [8, 2.4, 7], stone * 0.82)
      site.put(0, at(1.5, 4.2, 0), [3.4, 4, 5], stone * 0.88)
      for leg in [-1.3, 1.3] {
        site.put(0, at(-0.4, 5.4, leg), [5.4, 1.6, 1.7], stone)
        site.put(0, at(-2.4, 3.8, leg), [1.5, 3.4, 1.6], stone * 0.96)
        site.put(0, at(-3, 2.6, leg), [2.4, 0.7, 1.7], stone * 0.96)
        site.put(0, at(0.6, 7.9, leg * 1.9), [1.3, 4, 1.2], stone * 0.94, roll: side * 0.16)
      }
      site.put(0, at(1.6, 8, 0), [2.3, 4.4, 3.8], stone)
      // Broken off aslant, where the neck was.
      site.put(0, at(1.6, 10.3, 0.1), [1.3, 1, 1.5], stone * 0.9, pitch: 0.35)
      site.put(Scenery.bush.mesh, at(1.8, 10.2, -1.6), [1.8, 1, 1.5], Self.vine)
      creeper(at(0.5, 9.6, 1.5), long: 4, wide: 1.2, -side, &site, &random)
    }
  }
}
