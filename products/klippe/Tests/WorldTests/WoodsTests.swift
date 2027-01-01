import Driving
import Foundation
import Shapes
import Testing

@testable import World

/// Each type on the same track, with the ways that are seen from its first part.
private func sites(_ track: Track) -> [Site] {
  let path = Path(track)
  var stretches = [Stretch(track: track, path: path, from: -.infinity, to: .infinity, biome: .forest)]
  if let choice = track.nextChoice {
    for side in choice.sides {
      let way = track.taking(side)
      stretches.append(Stretch(track: way, path: Path(way), from: choice.end, to: choice.end + Track.seen, biome: .forest))
    }
  }
  let ground = Ground(stretches, in: .forest)
  return stretches.indices.map { index in
    Site(stretches[index], beside: stretches.indices.filter { $0 != index }.map { stretches[$0] }, on: ground, Palette(.forest))
  }
}

/// Where a tree is in the world, seen from above.
private func place(_ tree: Woods.Planted, _ site: Site) -> SIMD2<Double> {
  let at = site.path.place([tree.x, 0, tree.z])
  return [Double(at.x), Double(at.z)]
}

private func away(_ one: SIMD2<Double>, _ two: SIMD2<Double>) -> Double { ((one - two) * (one - two)).sum().squareRoot() }

@Test func everyTypeIsWhole() {
  for woods in Woods.all {
    #expect(abs(woods.trees.reduce(0) { $0 + $1.share } - 1) < 1e-9)
    #expect(abs(woods.low.reduce(0) { $0 + $1.share } - 1) < 1e-9)
  }
}

/// One type for each code, whatever way is taken, and all of them are about as common.
@Test func theCodeChoosesTheForest() {
  let all = (0..<600 as Range<UInt64>).map { Woods.of(Track(seed: $0, biome: .forest)) }
  for woods in Woods.all { #expect((60...140).contains(all.count { $0 == woods })) }
  let track = Track(seed: 5, biome: .forest)
  #expect(Woods.of(track) == Woods.of(track.taking(.left)) && Woods.of(track) == Woods.of(track.taking(.right)))
}

@Test(arguments: Woods.all.indices)
func treesKeepTheirDistance(type: Int) {
  let woods = Woods.all[type]
  for seed in 1...3 as ClosedRange<UInt64> {
    let sites = sites(Track(seed: seed, biome: .forest))
    let trees = sites.flatMap { site in woods.planted(on: site).map { (site: site, tree: $0, at: place($0, site)) } }
    #expect(trees.count > 60, "seed \(seed)")
    for (index, one) in trees.enumerated() {
      for two in trees[(index + 1)...] { #expect(away(one.at, two.at) > woods.apart - 0.05, "seed \(seed), \(one.tree) \(two.tree)") }
    }
  }
}

/// A wide page widens the ledge to over where the trees stand.
@Test func noTreeRisesThroughALedge() {
  for seed in 1...5 as ClosedRange<UInt64> {
    var track = Track(seed: seed, biome: .forest)
    while track.nextChoice != nil { track = track.taking(.left) }
    let site = sites(track)[0]
    for tree in Woods.of(track).planted(on: site) {
      for edge in [track.before.edge, track.after!.edge] where tree.z > edge.z - Ledge.deep - Ledge.behind && tree.z < edge.z + Ledge.ahead {
        #expect(site.floor(tree.x, tree.z) + tree.high <= edge.y, "seed \(seed), \(tree)")
      }
    }
  }
}

/// Neither a branch nor a trunk is where the car or the eye can be, on any of the ways or over a gap between two platforms.
@Test(arguments: Woods.all.indices)
func treesLeaveTheRoadOpen(type: Int) {
  let woods = Woods.all[type]
  for seed in 1...4 as ClosedRange<UInt64> {
    let sites = sites(Track(seed: seed, biome: .forest))
    for site in sites {
      for tree in woods.planted(on: site) {
        let up = site.top(tree.z) - site.floor(tree.x, tree.z)
        let reach = tree.kind.reach(tree.high, tree.trunk, between: up, and: up + 8)
        let before = site.track.platforms.last { $0.start <= tree.z }
        let after = site.track.platforms.first { $0.end >= tree.z }
        for platform in [before, after].compactMap({ $0 }) {
          #expect(abs(tree.x - platform.centre.x) - platform.size.x / 2 - reach > 1, "seed \(seed), \(tree)")
        }
        let at = place(tree, site)
        for other in sites {
          for platform in other.track.platforms where platform.start >= other.from && platform.end <= other.last {
            for z in stride(from: platform.start, through: platform.end, by: 2) {
              let there = other.path.place([platform.centre.x, 0, z])
              #expect(away(at, [Double(there.x), Double(there.z)]) > platform.size.x / 2 + reach + 0.5, "seed \(seed), \(tree)")
            }
          }
        }
      }
    }
  }
}

/// At a choice the car can leap to any of the ways, and not only to the one that is built first.
@Test(arguments: [24, 27] as [UInt64]) func treesLeaveTheJumpToEachWayOpen(seed: UInt64) {
  var tracks = [Track(seed: seed, biome: .forest)]
  while let track = tracks.popLast() {
    guard let choice = track.nextChoice else { continue }
    let site = sites(track)[0]
    let trees = Woods.of(track).planted(on: site)
    for side in choice.sides {
      let to = track.platforms[choice.platform(side)]
      let from = track.platforms.map(\.end).filter { $0 < to.start }.max()!
      for tree in trees where tree.z > from && tree.z < to.start {
        let up = site.top(tree.z) - site.floor(tree.x, tree.z)
        let reach = tree.kind.reach(tree.high, tree.trunk, between: up, and: up + 8)
        #expect(abs(tree.x - to.centre.x) - to.size.x / 2 - reach > 1, "\(track.ways) to the \(side), \(tree)")
      }
      tracks.append(track.taking(side))
    }
  }
}

/// From seven metres behind the car, no tree hides the road before the landing after the next jump, or the sign between two ways.
@Test(arguments: Woods.all.indices)
func theRoadAheadIsSeen(type: Int) {
  let woods = Woods.all[type]
  for seed in 1...4 as ClosedRange<UInt64> {
    let site = sites(Track(seed: seed, biome: .forest))[0]
    let trees = woods.planted(on: site).map { tree in
      let up = site.top(tree.z) - site.floor(tree.x, tree.z)
      return (at: place(tree, site), reach: tree.kind.reach(tree.high, tree.trunk, between: up, and: up + 8))
    }
    func middle(_ z: Double) -> SIMD2<Double> {
      let at = site.path.place([0, 0, z])
      return [Double(at.x), Double(at.z)]
    }
    for z in stride(from: 0.0, to: site.end - Woods.sight, by: 5) {
      for ahead in stride(from: 10.0, through: Woods.sight, by: 10) {
        let (eye, goal) = (middle(z - 7), middle(z + ahead))
        for share in stride(from: 0.0, through: 1, by: 0.05) {
          let point = eye + (goal - eye) * share
          #expect(!trees.contains { away($0.at, point) < $0.reach }, "seed \(seed), z \(z) to \(z + ahead)")
        }
      }
    }
  }
}

/// When a way is taken more of the track is made, and what is seen already stands where it stood.
@Test(arguments: Woods.all.indices)
func theForestStaysWhenAWayIsTaken(type: Int) throws {
  let woods = Woods.all[type]
  for seed in 1...4 as ClosedRange<UInt64> {
    let track = Track(seed: seed, biome: .forest)
    let choice = try #require(track.nextChoice)
    let (before, after) = (sites(track)[0], sites(track.taking(.left))[0])
    func trees(_ site: Site) -> [Woods.Planted] { woods.planted(on: site).filter { $0.z < choice.end - 40 } }
    let (one, two) = (trees(before), trees(after))
    #expect(one == two && !one.isEmpty, "seed \(seed): \(one.count) and \(two.count)")
  }
}

/// They stand as the type says: as many of each kind, as high and as thick.
@Test(arguments: Woods.all.indices)
func theSharesAreKept(type: Int) {
  let woods = Woods.all[type]
  let trees = (1...12 as ClosedRange<UInt64>).flatMap { woods.planted(on: sites(Track(seed: $0, biome: .forest))[0]) }
  for tree in woods.trees {
    let own = trees.filter { $0.kind == tree.kind }
    #expect(abs(Double(own.count) / Double(trees.count) - tree.share) < 0.1, "\(tree.kind): \(own.count) of \(trees.count)")
    #expect(own.allSatisfy { tree.high.contains($0.high) && tree.trunk.contains($0.trunk) })
  }
}

/// In the wind all of a tree leans as much, from where it goes into the ground.
@Test func aTreeBendsAsOne() {
  for seed in 1...12 as ClosedRange<UInt64> {
    let track = Track(seed: seed, biome: .forest)
    let (path, game) = (Path(track), Game(track: track))
    let blocks = Blocks(track: track, path: path)
    var site = sites(track)[0]
    Forest().surround(&site)
    var moment = Moment(game: game, path: path, clock: 0, step: 0, camera: Camera(), dark: 0)
    (moment.air.wind, moment.air.windy) = (8, 1)
    let still = site.still
    for tree in Woods.of(track).planted(on: site) {
      let foot = site.path.place([tree.x, site.floor(tree.x, tree.z), tree.z])
      let parts = still.filter { $0.mesh != Scenery.bush.mesh && ($0.block.transform.w.xyz - foot).length < 20 }
        .filter { (($0.block.transform.w.xyz - foot) * [1, 0, 1]).length < 0.01 }
      #expect(parts.count > 1)
      let leans = parts.map { part in
        var block = part.block
        if let life = part.life { blocks.live(&block, life, part.z, moment) }
        let lean = block.transform.y.xyz / block.transform.y.y
        #expect((block.transform.w.xyz - lean * (block.transform.w.y - foot.y) - foot).length < 0.01)
        return lean
      }
      #expect(leans.allSatisfy { ($0 - leans[0]).length < 0.001 && $0.x != 0 })
    }
  }
}

/// All that is built when a way is taken. It takes 5 to 10 ms on Linux, and the limit has room for a slow machine.
@Test func theForestIsBuiltQuickly() {
  let track = Track(seed: 3, biome: .forest).taking(.left)
  let all = sites(track)
  let clock = ContinuousClock()
  for woods in Woods.all {
    var count = 0
    let time = (0..<5).map { _ in clock.measure { count = all.reduce(0) { $0 + woods.planted(on: $1).count } } }.min()!
    #expect(count > 0 && time < .milliseconds(100), "\(count) trees in \(time)")
  }
}
