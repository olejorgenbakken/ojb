import Driving

/// A road from one mountain top to the next, with the clouds below it.
struct Peaks: Setting {
  let depth = 34.0
  let reach = 240.0
  let isWater = false
  /// Snow from the ground.
  let carried = Carried(size: [0.6, 0.06, 0.12], colour: SIMD3(hex: 0xDCE8F2), high: 5, tumbles: false)

  func carry(_ platform: Platform, on site: inout Site) {
    let (box, left, right, under, rock) = (platform.box, platform.left, platform.right, platform.under, site.palette.strata)
    var random = site.random(box.start, 24)
    // Three layers of rock that narrow down towards the tops.
    for (index, (less, down)) in [(0.1, 1.3), (0.7, 3), (1.4, 5)].enumerated() {
      let high = index == 0 ? under : under - [1.3, 3][index - 1]
      let (middles, length) = platform.pieces(about: 3)
      for z in middles {
        let (from, to) = (max(box.start + less, z - length / 2 - 0.1), min(box.end - less, z + length / 2 + 0.1))
        if from < to { site.add([left + less, under - down, from], [right - less, high, to], rock[index + 1]) }
      }
    }
    for z in platform.posts(about: 12, in: 3) {
      let low = site.floor(box.centre.x, z) - 5
      let (high, x) = (under - 2 - low, box.centre.x)
      let size = SIMD3(platform.isAside ? min(high * 0.9, platform.wide * 2) : high * 0.9, high, high * 0.8)
      let colour = rock[0] * Float.random(in: 0.94...1.05, using: &random)
      site.add(
        [x - size.x / 2, low, z - size.z / 2], [x + size.x / 2, low + high, z + size.z / 2], colour, mesh: Scenery.mountain.mesh,
        turn: .random(in: 0...3, using: &random))
    }
  }

  func surround(_ site: inout Site) {
    switch Self.kinds[Nature.of(site.track, among: Self.kinds.count)] {
    case "glacier": return glacier(&site)
    case "fells": return fells(&site)
    case "towers": return towers(&site)
    default: break
    }
    for z in site.places(every: 26) {
      var random = site.random(z, 25)
      for side in [-1.0, 1] {
        for (step, (near, high)) in [(30.0, 40.0), (58, 66), (100, 104)].enumerated() {
          let x = side * (near + .random(in: 0...12, using: &random))
          let up = high * .random(in: 0.7...1.1, using: &random)
          let shade = Float.random(in: 0.92...1.06, using: &random)
          let turn = Double.random(in: 0...6, using: &random)
          guard site.isEmpty(x, z, up * 0.5 + 4), step < 2 || Int(z / 26).isMultiple(of: 2) else { continue }
          let (at, size) = (SIMD3(x, site.floor(x, z) - 6 + up / 2, z), SIMD3(up * 1.35, up, up * 1.35))
          site.put(Scenery.mountain.mesh, at, size, site.palette.strata[3] * shade, turn: turn)
          site.put(Scenery.snow.mesh, at, size, site.palette.cap, turn: turn)
        }
      }
      for _ in 0..<4 {
        let (x, z) = (Double.random(in: -75...75, using: &random), z + .random(in: 0...20, using: &random))
        let wide = Double.random(in: 22...40, using: &random)
        site.put(
          Scenery.crown.mesh, [x, site.floor(x, z) + 1, z], [wide, 7, wide * 0.8], site.palette.ring,
          turn: .random(in: 0...3, using: &random), casts: false)
      }
    }
  }
}
