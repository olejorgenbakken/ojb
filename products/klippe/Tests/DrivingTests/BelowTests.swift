import Foundation
import Testing

@testable import Driving

/// Whole tracks with a road below, as many ways as it takes to come to it.
private func tracks(_ seeds: ClosedRange<UInt64>, _ biome: Biome = .canyon, reach: Track.Reach = Track.Reach(), room: Double = 0) -> [Track] {
  seeds.compactMap { seed in
    var track = Track(seed: seed, weather: .clear, biome: biome, room: room, reach: reach, difficulty: 0.5)
    while track.below.isEmpty, track.nextChoice != nil { track = track.taking(seed.isMultiple(of: 2) ? .left : .right) }
    return track.below.isEmpty ? nil : track
  }
}

/// Off the edge above it at top speed, with the thumb towards it or not, and then along the road below.
private func fall(_ track: Track, _ levels: [Change: Int] = [:], towards: Double = 1, isJumping: Bool = false) -> Game {
  var game = Game(track: track, changes: Set(levels.keys), levels: levels)
  let low = track.below[0]
  let edge = track.platforms.lastIndex { $0.end < low.start }!
  let up = track.platforms[(edge + 1)...].first { $0.start > track.below.last!.end }!
  game.place(on: edge)
  var isDown = false
  for _ in 0..<(120 * 30) {
    var input = Input()
    let place = game.platform
    if !game.isBelow, game.car.z > place.end - 1 {
      // The piece it will come down on, and the thumb is still when it is over it.
      let under = track.below.last { $0.start < game.car.z + 6 } ?? low
      let far = under.centre.x - game.car.x - game.slide / 10
      input.steer = towards < 0 ? (far > 0 ? -1 : 1) : max(-1, min(1, far))
    }
    if isJumping, !game.isBelow, game.car.z > place.end - 2 { input.jump = true }
    if game.isBelow {
      isDown = true
      let next = game.isOnPlatform ? place : game.road.first { $0.start > place.start }!
      input.steer = max(-1, min(1, next.centre.x - game.car.x - game.slide / 10))
      // Not on the ramp.
      input.jump = place != track.below.last && place.end - game.car.z < 4
    }
    game.advance(by: 1.0 / 120, input: input)
    // Fast enough to drive over a short gap, so it never came down.
    if !isDown, !game.isBelow, game.isOnPlatform, game.car.z > low.start { break }
    if isDown, !game.isBelow || game.tally.falls > 0 || game.car.z > up.end { break }
    if game.tally.falls > 0 { break }
  }
  return game
}

@Test func aRoadBelowIsOnSomeTracksAndNeverTheFirst() {
  let seeds = 1...400 as ClosedRange<UInt64>
  let all = tracks(seeds)
  #expect((35...80).contains(all.count), "\(all.count)")
  #expect((0.35...0.65).contains(Double(all.filter(\.hasMarks).count) / Double(all.count)))
  for seed in seeds {
    var first = Track(seed: seed)
    while first.nextChoice != nil { first = first.taking(.left) }
    #expect(first.below.isEmpty)
  }
  for track in all {
    #expect(track.below.count >= 2)
    for (here, next) in zip(track.below, track.below.dropFirst()) {
      #expect(abs(next.start - here.end - 9) < 0.01 && abs(next.top - here.top) < 1 && abs(next.centre.x - here.centre.x) < 5)
    }
    for low in track.below {
      #expect(low.size.z > 18)
      for platform in track.platforms where platform.start < low.end && platform.end > low.start {
        // There is room for the car under it, and for what carries it beside the road.
        #expect(platform.top - low.top > 5.5)
        #expect(abs(low.centre.x - platform.centre.x) >= low.size.x / 2 + 0.4)
      }
      #expect(track.lowest(near: low.centre.z) <= low.top)
    }
    // The same when more of the track is made.
    if let side = track.nextChoice?.sides.first {
      let more = track.taking(side)
      #expect(more.below == track.below && Array(more.pickups.prefix(track.pickups.count)) == track.pickups)
    }
  }
  // Not where it could not be seen.
  #expect(!all.contains { track in track.fog.contains { $0.overlaps(track.below[0].start...track.below.last!.end) } })
}

@Test(arguments: Biome.allCases)
func aCarThatFallsOnTheRoadBelowLosesNothing(biome: Biome) {
  let cars: [[Change: Int]] = [
    [:], [.turbo: 3], [.springs: 3], [.springs: 3, .airjump: 3], [.wings: 3], [.piston: 3, .turbo: 3],
    [.homing: 3], [.rocket: 3, .airjump: 1],
  ]
  for car in cars {
    let whole = Game(track: Track(seed: 1, biome: biome), changes: Set(car.keys), levels: car)
    for track in tracks(1...50, biome, reach: whole.reach, room: whole.extraReach) {
      // From a short one, where it is put down, it is not up to speed at the edge.
      guard track.platforms.last(where: { $0.end < track.below[0].start })!.size.z > 20 else { continue }
      let game = fall(track, car)
      if game.isOnPlatform, game.car.z < track.below.last!.end {
        // Downwards any car can be.
        #expect(car[.turbo] != nil || track.steepness(at: game.car.z) > 0, "seed \(track.seed) \(car)")
        continue
      }
      #expect(game.tally.falls == 0 && game.parts == Feel.parts && !game.isBelow, "seed \(track.seed) \(car) \(game.speed)")
      #expect(game.isOnPlatform && game.car.z > track.below.last!.end && game.tally.nuts > 0 && game.achievements.contains(.basement), "seed \(track.seed) \(car) \(game.speed)")
      // The ramp and not the front of the platform, which would take its speed.
      #expect(game.tally.bounces == 0 && game.speed > Feel.speedAfterEdge + 3, "seed \(track.seed) \(car) \(game.speed)")
    }
  }
}

@Test func aFallAwayFromTheRoadBelowIsAFall() {
  let all = tracks(1...100)
  for track in all { 
    let game = fall(track, towards: -1)
    #expect(game.tally.falls == 1 && !game.achievements.contains(.basement))
  }
  // And so is one from the road below.
  for track in all {
    var game = fall(track)
    game.place(on: track.platforms.lastIndex { $0.end < track.below[0].start }!)
    while !game.isBelow, game.tally.falls == 0 {
      let isOff = game.car.z > game.platform.end - 1
      game.advance(by: 1.0 / 120, input: Input(steer: isOff ? (track.below[0].centre.x > game.platform.centre.x ? 1 : -1) : 0))
    }
    while game.isBelow, game.tally.falls == 0 { game.advance(by: 1.0 / 120, input: Input()) }
    #expect(game.tally.falls == 1 && !game.isBelow && game.parts == Feel.parts - 1)
  }
}
