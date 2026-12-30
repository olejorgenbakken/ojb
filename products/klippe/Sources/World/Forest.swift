import Driving

/// A road on tree stumps, among trunks as high as houses.
struct Forest: Setting {
  let depth = 8.0
  let reach = 160.0
  // Chosen by the repo owner on 2026-12-30.
  let haze: Float = 0.85
  let isWater = false
  let isClose = true
  /// Leaves.
  let carried = Carried(size: [0.24, 0.05, 0.16], colour: SIMD3(hex: 0xB9A83C), high: 10, tumbles: true)

  func carry(_ platform: Platform, on site: inout Site) {
    let (box, under) = (platform.box, platform.under)
    var random = site.random(box.start, 22)
    // So wide that the road lies on them, and close enough that they look like one wall from the car.
    let wide = platform.wide * 0.94
    let long = min(5, wide)
    for z in platform.posts(about: 5.5, in: 0.2 + long / 2) {
      let bark = site.palette.strata[1] * Float.random(in: 0.88...1.1, using: &random)
      let x = box.centre.x
      site.pole((x - wide / 2)...(x + wide / 2), (z - long / 2)...(z + long / 2), top: under, bark, mesh: Scenery.post.mesh)
      for side in [-1.0, 1] {
        let root = x + side * wide * 0.45
        site.put(0, [root, site.floor(root, z) + 0.4, z], [2.6, 1, 0.8], bark * 0.8, roll: -side * 0.5)
      }
    }
  }

  func surround(_ site: inout Site) {
    let palette = site.palette
    let leaves = [palette.cap, SIMD3(hex: 0x4A6B44), SIMD3(hex: 0x7C8A4C)]
    for z in site.places(every: 4.5) {
      var random = site.random(z, 23)
      for side in [-1.0, 1] {
        for (near, share) in [(9.5, 0.6), (18, 0.75), (30, 0.75)] {
          let x = side * (near + .random(in: 0...9, using: &random))
          let isThere = Double.random(in: 0...1, using: &random) < share
          let (high, wide) = (Double.random(in: 24...38, using: &random), Double.random(in: 1.1...2.4, using: &random))
          let kind = Double.random(in: 0...1, using: &random)
          let shade = Float.random(in: 0.75...1.1, using: &random)
          let turn = Double.random(in: 0...3, using: &random)
          guard isThere, site.isEmpty(x, z, 6) else { continue }
          let ground = site.floor(x, z)
          // Every sixth is a birch, two of six have leaves too, and the others are spruces.
          let isBirch = kind < 0.17
          let bark = isBirch ? Self.birch * shade : palette.strata[1] * shade
          let across = isBirch ? 0.9 : wide
          site.put(Scenery.trunk.mesh, [x, ground + high / 2 - 0.5, z], [across, high, across], bark)
          if kind < 0.5 {
            let crown = 9 + 4 * kind * 2
            site.put(
              Scenery.crown.mesh, [x, ground + high * 0.92, z], [crown, crown * 0.8, crown],
              (isBirch ? SIMD3(hex: 0x8E9A4A) : SIMD3(hex: 0x5A8248)) * shade, turn: turn)
          } else {
            for (up, size) in [(0.63, 11.0), (0.93, 7.4)] {
              site.put(
                Scenery.spruce.mesh, [x, ground + high * up, z], [size, high * 0.42, size], SIMD3(hex: 0x3F6A4C) * shade, turn: turn)
            }
          }
        }
        // Bushes and stones with moss.
        let x = side * .random(in: 6...24, using: &random)
        let wide = Double.random(in: 2...4.8, using: &random)
        let colour = leaves.randomElement(using: &random)! * Float.random(in: 0.86...1.1, using: &random)
        if site.isEmpty(x, z + 2, 3) {
          site.put(Scenery.bush.mesh, [x, site.floor(x, z + 2) + wide * 0.12, z + 2], [wide, wide * 0.62, wide], colour)
        }
      }
    }
  }
  private static let birch = SIMD3<Float>(hex: 0xA59D88)
}
