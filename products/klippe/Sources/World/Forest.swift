import Driving

/// A road on tree stumps, among trunks as high as houses.
struct Forest: Setting {
  let depth = 8.0
  let reach = 160.0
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
    let woods = Woods.of(site.track)
    for tree in woods.planted(on: site) { grow(tree, on: &site) }
    for z in site.places(every: 4.5) {
      var random = site.random(z, 24)
      for side in [-1.0, 1] { lay(woods.low(using: &random), beside: side, z, on: &site, &random) }
    }
  }

  /// Until each kind has a shape of its own, it has the nearest there is.
  private func grow(_ tree: Woods.Planted, on site: inout Site) {
    var random = tree.random
    let shade = Float.random(in: 0.8...1.12, using: &random)
    let turn = Double.random(in: 0...3, using: &random)
    let (from, wide) = (tree.kind.crown.from * tree.high, tree.kind.crown.wide * tree.high)
    let ground = site.floor(tree.x, tree.z)
    let look = tree.kind.colours
    // The trunk goes a little up into the crown.
    let bole = from + 0.2 * (tree.high - from)
    site.put(Scenery.trunk.mesh, [tree.x, ground + bole / 2 - 0.5, tree.z], [tree.trunk, bole + 1, tree.trunk], SIMD3(hex: look.bark) * shade)
    // The two meshes do not fill the metre they are in from top to bottom in the same way.
    let long = tree.high - from
    let (mesh, up, size) = tree.kind == .spruce
      ? (Scenery.spruce.mesh, tree.high - long / 4, SIMD3(wide, long * 2, wide)) : (Scenery.crown.mesh, from + long / 2, SIMD3(wide, long, wide))
    site.put(mesh, [tree.x, ground + up, tree.z], size, SIMD3(hex: look.leaves) * shade, turn: turn)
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
