import Driving

/// Flat stones in layers above still water, between walls that were one rock once.
struct Canyon: Setting {
  let depth = 20.0
  let reach = 200.0
  let isWater = true
  let isClose = true
  /// Red dust.
  let carried = Carried(size: [0.5, 0.06, 0.1], colour: SIMD3(hex: 0xE0A084), high: 7, tumbles: false)

  func carry(_ platform: Platform, on site: inout Site) {
    // Every fourth or so is a bridge. The others are stacks that stand in the water.
    var random = site.random(platform.box.start, UInt64(platform.index))
    let isBridge = Double.random(in: 0...1, using: &random) < 0.25 && platform.index > 0
    let under = site.bands(&random, 1.0...2.3, out: -0.1...0.34)
    let (left, right, box) = (platform.left, platform.right, platform.box)
    if isBridge {
      // As wide as the deck, or it looks like it floats from where the car is.
      for z in platform.posts(about: 14, in: 1.2) {
        site.stack(
          (left + 0.4)...(right - 0.4), (z - 0.8)...(z + 0.8), top: platform.under, under, mesh: Blocks.stone, uneven: 0.1, ends: false,
          &random)
      }
    } else {
      let (middles, length) = platform.pieces(about: 6)
      for z in middles {
        // Each goes well into the next, and none is further out than the end of the platform.
        let from = max(box.start + 0.1, z - length / 2 - 0.3)
        let to = min(box.end - 0.1, z + length / 2 + 0.3)
        site.stack((left + 0.12)...(right - 0.12), from...to, top: platform.under, under, mesh: Blocks.stone, uneven: 0.12, ends: false, &random)
      }
    }
    for z in [box.start + 3, box.end - 3] { site.ring(box.centre.x, z, box.size.x * 0.8) }
  }

  /// Steps of rock on both sides, higher further out, and never near the way.
  func surround(_ site: inout Site) {
    let kind = Self.kinds[Nature.of(site.track, among: Self.kinds.count)]
    if kind == "buttes" { return buttes(&site) }
    if kind == "narrows" { return narrows(&site) }
    if kind == "riverside" { riverside(&site) }
    // The same layers go through all of it.
    var layering = site.random(0, 13)
    let deep = site.bands(&layering, 2.2...4.6, out: 0...0, growth: 0)
    for z in site.places(every: 16) {
      var random = site.random(z, 7)
      let top = site.top(z)
      for side in [-1.0, 1] {
        for step in 0..<(kind == "riverside" ? 2 : 3) {
          let high = top - 5 + Double(step) * 14 + .random(in: -3...3, using: &random)
          let below = site.track.below.filter { $0.start < z + 9 && $0.end > z - 9 }.map { side * $0.centre.x + $0.size.x / 2 }.max() ?? 0
          let near = max(below + 2, (kind == "riverside" ? 33 : 15) + Double(step) * 13 + .random(in: 0...4, using: &random))
          let x = side < 0 ? (-near - 16)...(-near) : near...(near + 16)
          // Only low rock where another way goes, until there is room for a wall between them.
          guard site.isFree(side * (near + 8), z, 24) else { continue }
          var (layers, from, low): ([Site.Band], Double, Double) = ([], high, 60)
          for one in deep {
            low -= one.high
            let ends = low + .random(in: -0.4...0.4, using: &random)
            guard from - ends > 1 else { continue }
            let out = layers.isEmpty ? 0 : Double.random(in: -0.7...0.7, using: &random)
            layers.append(Site.Band(high: from - ends, out: out, colour: layers.isEmpty ? site.palette.cap : one.colour))
            from = ends
          }
          // What is behind another is only seen above it.
          let seen = kind == "riverside" ? 3 : 4
          if layers.count > seen { layers[seen].high = 100 }
          site.stack(x, (z - 8.5)...(z + 8.5), top: high, layers, uneven: 0.3, &random)
          if step == 0, Int(z / 16).isMultiple(of: 2) { site.ring(x.lowerBound + 8, z, 11) }
        }
      }
    }
  }
}
