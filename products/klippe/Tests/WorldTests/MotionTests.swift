import Driving
import Foundation
import Sky
import Testing

@testable import World

private let step = 1.0 / 60

private func sun() -> Sun { Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10)) }

/// Drives with the pilot, and gives the game and how the car stands in each frame.
private func drive(_ game: Game, seconds: Double, isStill: Bool = false, step: Double = step) -> [(game: Game, stance: Stance)] {
  var (game, motion, pilot) = (game, Motion(), Pilot(takingLeft: true))
  return (0..<Int(seconds / step)).map { _ in
    game.advance(by: step, input: pilot.input(for: game))
    motion.drive(game, thumbs: nil, step: step, isStill: isStill)
    return (game, motion.stance)
  }
}

private func car(_ levels: [Change: Int] = [:]) -> Game { Game(track: Track(seed: 3), changes: Set(levels.keys), levels: levels) }

@Test func theSameDriveIsTheSameWithMovement() {
  for isStill in [false, true] {
    let start = car([.wings: 2, .airjump: 1, .springs: 1])
    var (alone, seen, one, other) = (start, start, Pilot(takingLeft: true), Pilot(takingLeft: true))
    var world = World(track: start.track)
    world.isStill = isStill
    for frame in 0..<1200 {
      alone.advance(by: step, input: one.input(for: alone))
      seen.advance(by: step, input: other.input(for: seen))
      if frame.isMultiple(of: 8) { _ = world.frame(seen, step: 8 * step, sun: sun(), shape: 0.5) }
    }
    #expect(alone == seen)
    #expect(alone.car.z > 100)
  }
}

@Test func theCarSettlesOnItsSprings() {
  let frames = drive(car(), seconds: 20)
  let landings = frames.indices.dropFirst().filter { frames[$0].game.isOnPlatform && !frames[$0 - 1].game.isOnPlatform }
  #expect(!landings.isEmpty)
  for landing in landings {
    let after = frames[landing...].prefix(Int(0.4 / step)).prefix { $0.game.isOnPlatform }
    #expect(after.map(\.stance.heave).min()! < -0.05)
  }
  #expect(frames.allSatisfy { (-0.2...0.12).contains($0.stance.heave) && $0.stance.hang >= 0 && $0.stance.hang < 0.14 })
  #expect(frames.contains { !$0.game.isOnPlatform && $0.stance.hang > 0.1 })
  // It is still when nothing has happened for a while.
  var (motion, game) = (Motion(), car())
  motion.drive(game, thumbs: nil, step: step, isStill: false)
  while game.isOnPlatform { game.advance(by: step, input: Input(jump: true)) }
  for _ in 0..<30 { motion.drive(game, thumbs: nil, step: step, isStill: false) }
  #expect(motion.stance != Stance())
  while !game.isOnPlatform { game.advance(by: step, input: Input()) }
  game.advance(by: 0, input: Input())
  let still = Game(track: game.track)
  for _ in 0..<50 { motion.drive(still, thumbs: nil, step: step, isStill: false) }
  #expect(motion.stance == Stance())
}

@Test func itIsTheSameAtAnyNumberOfFrames() {
  let few = drive(car(), seconds: 6, step: 1.0 / 30).last!.stance, many = drive(car(), seconds: 6, step: 1.0 / 120).last!.stance
  #expect(abs(few.heave - many.heave) < 0.03)
}

@Test func theCarPointsWhereItGoes() {
  for (steer, way) in [(-1.0, Float(-1)), (1, 1)] {
    var (game, motion) = (car(), Motion())
    for _ in 0..<60 { game.advance(by: step, input: Input()) }
    for _ in 0..<12 {
      game.advance(by: step, input: Input(steer: steer))
      motion.drive(game, thumbs: nil, step: step, isStill: true)
    }
    // Also with Reduce Motion, since it is steering.
    #expect(motion.stance.steer * way > 0.1 && motion.stance.steer * way <= 0.45)
    #expect(motion.stance.yaw * way > 0.05)
  }
}

@Test func nothingSwingsWithReduceMotion() {
  for (_, stance) in drive(car([.airjump: 1, .wings: 1]), seconds: 20, isStill: true) {
    #expect(stance.heave == 0 && stance.nose == 0 && stance.lean == 0 && stance.hang == 0)
    #expect(stance.parts.values.allSatisfy { [0.62, 0.24].contains($0.give) })
  }
}

@Test func theLampsSayWhichThumbIsMissing() {
  func lamps(_ left: Bool, _ right: Bool, isStill: Bool = false, _ frames: Int = 60) -> [Stance] {
    var motion = Motion()
    return (0..<frames).map { _ in
      motion.drive(car(), thumbs: (left, right), step: step, isStill: isStill)
      return motion.stance
    }
  }
  let one = lamps(true, false).last!
  #expect(one.lamps.x > 0.95 && one.lamps.y < 0.5 && one.heave < 0)
  #expect(lamps(true, true).last!.lamps.y > 0.95)
  // They glow up and down until a thumb is there, and stand still with Reduce Motion.
  let waiting = lamps(false, false, 240).suffix(100).map(\.lamps.x)
  #expect(waiting.max()! > 0.3 && waiting.min()! < 0.15)
  #expect(Set(lamps(false, false, isStill: true, 240).suffix(100).map(\.lamps.x)).count == 1)
  // Down where the thumb is.
  let path = Path(car().track), side = path.transform(at: .zero, roll: one.lean)
  #expect(-side.x.y < 0)
  // And as they were when the car drives.
  var motion = Motion()
  for _ in 0..<30 { motion.drive(car(), thumbs: (true, true), step: step, isStill: false) }
  for _ in 0..<60 { motion.drive(car(), thumbs: nil, step: step, isStill: false) }
  #expect(motion.stance == Stance())
}

@Test func aPartMovesWhileItWorks() {
  let frames = drive(car([.airjump: 1]), seconds: 30)
  let spent = frames.filter { !$0.game.isOnPlatform && $0.game.airJumpsLeft == 0 }
  if let last = spent.last { #expect(last.stance.parts[.airjump]!.give > 0.3) }
  var (game, motion) = (car([.wings: 1]), Motion())
  for _ in 0..<30 { game.advance(by: step, input: Input()) }
  while !game.isGliding, !game.isStopped { game.advance(by: step, input: Input(jump: game.isOnPlatform || game.climb < 0)) }
  for _ in 0..<30 { motion.drive(game, thumbs: nil, step: step, isStill: false) }
  #expect(abs(motion.stance.parts[.wings]!.give - 0.24) < 0.03)
  #expect(!car().isGliding)
}

// MARK: The workshop

/// How the car stands in each frame, with what is done at some of them.
private func stand(_ frames: Int, isStill: Bool = false, _ at: (Int) -> (Game, Bench)) -> [Stance] {
  var motion = Motion()
  return (0..<frames).map { index in
    let (game, bench) = at(index)
    motion.stand(game, on: bench, step: step, isStill: isStill)
    return motion.stance
  }
}

@Test func aPartIsScrewedOnAndTheOldOneFalls() {
  let (old, new) = (car([.wings: 2, .turbo: 1]), car([.camper: 1, .turbo: 1]))
  let frames = stand(80) { ($0 < 5 ? old : new, Bench()) }
  #expect(frames[..<5].allSatisfy { $0 == Stance() })
  let away = frames[5...].map { $0.parts[.camper]?.away ?? 0 }
  #expect(away[0] > 2 && zip(away, away.dropFirst()).allSatisfy { $0 >= $1 })
  let fast = 5 + Int((Motion.fast / step).rounded(.up))
  #expect(frames[fast - 3].parts[.camper] != nil && frames[fast].parts[.camper] == nil)
  // The nuts turn only when it is over its place.
  #expect(frames[10].parts[.camper]!.screws == 4 * .pi)
  // Then the car gives way, and is still soon after.
  #expect(frames[fast...].map(\.heave).min()! < -0.04)
  #expect(frames.last == Stance())
  #expect(frames[5].leaving.map(\.change) == [.wings] && frames[5].leaving[0].part.fallen == 0)
  #expect(frames[30].leaving[0].part.fallen > 0.8)
  #expect(!frames.contains { $0.leaving.contains { $0.change == .turbo } || $0.parts[.turbo] != nil })
  #expect(stand(80, isStill: true) { ($0 < 5 ? old : new, Bench()) }.allSatisfy { $0 == Stance() })
}

@Test func whatIsRemovedIsLiftedOff() {
  let frames = stand(60) { (car($0 < 5 ? [.sail: 1] : [:]), Bench()) }
  let away = frames.compactMap { $0.leaving.first?.part.away }
  #expect(away.first! < 0.1 && away.last! > 2 && frames.last!.leaving.isEmpty)
}

@Test func aNewTouchDoesNotWait() {
  let frames = stand(20) { (car($0 < 5 ? [:] : [.sail: 1]), Bench(selected: $0 < 10 ? nil : .sail)) }
  #expect(frames[9].parts[.sail]!.away > 0 && (frames[10].parts[.sail]?.away ?? 0) == 0)
}

@Test func aPartAnswersOnceWhenItIsTouched() {
  let levels = Dictionary(uniqueKeysWithValues: Change.allCases.map { ($0, 1) })
  for change in Change.allCases {
    let game = car(levels)
    let frames = stand(120) { (game, Bench(selected: $0 < 5 ? nil : change)) }
    #expect(frames[..<5].allSatisfy { $0 == Stance() })
    #expect(frames[5..<30].contains { $0 != Stance() }, "\(change)")
    // Nothing more while it is chosen.
    #expect(frames[70...].allSatisfy { $0 == Stance() }, "\(change)")
    #expect(stand(30, isStill: true) { (game, Bench(selected: $0 < 5 ? nil : change)) }.allSatisfy { $0 == Stance() })
  }
  #expect(stand(30) { (car(), Bench(isCarSelected: $0 >= 5)) }.contains { $0.lean != 0 })
}

/// The car has no face, so they are not eyes that blink.
@Test func theLampsLightAndFadeOnce() {
  let game = car([.lamps: 1])
  let shine = stand(60) { (game, Bench(selected: $0 < 5 ? nil : .lamps)) }.map { $0.parts[.lamps]?.shine ?? 0 }
  let top = shine.firstIndex(of: shine.max()!)!
  #expect(shine[top] > 0.9 && shine.last == 0)
  #expect(zip(shine[top...], shine[(top + 1)...]).allSatisfy { $0 >= $1 })
}

@Test func whatWillComeOffIsLoose() {
  let (game, wanted) = (car([.wings: 1, .turbo: 1]), car([.camper: 1, .turbo: 1]))
  let frames = stand(60) { $0 < 5 ? (game, Bench()) : (game, Bench(selected: .camper, wanted: wanted)) }
  #expect(frames.contains { ($0.parts[.wings]?.give ?? 0) > 0.03 } && !frames.contains { $0.parts[.turbo] != nil || $0.parts[.camper] != nil })
}

/// All that is drawn of the car goes where the numbers say, and no part leaves it when it stands still.
@Test func aCarThatIsReadyIsLower() {
  let track = Track(seed: 3)
  func body(_ isReady: Bool) -> Float {
    var world = World(track: track)
    world.isReady = isReady
    let game = Game(track: track), at = Path(track).place(game.car)
    let own = world.frame(game, step: 0, sun: sun(), shape: 1, shot: .preview).batches.flatMap(\.instances)
      .filter { ($0.transform.w.xyz - at).length < 2.5 && $0.colour.xyz == Palette.lichen }
    return own.map(\.transform.w.y).max()!
  }
  #expect(abs(body(false) - body(true) - 0.13) < 0.01)
}

// MARK: The pages

@Test func whatMovesOnAPageComesToRest() {
  for time in [Moves.offerLasts, .infinity] {
    #expect(Moves.offer(time) == (0, true, nil))
  }
  #expect(Moves.offer(0).degrees == 0 && !Moves.offer(0).isNew)
  let turning = stride(from: 0, to: 0.5, by: 0.005).map(Moves.offer)
  // It is on edge when it becomes the new one, and goes nine degrees too far.
  #expect(abs(turning.last { !$0.isNew }!.degrees) > 80 && abs(turning.first { $0.isNew }!.degrees) > 80)
  #expect(turning.suffix(48).map(\.degrees).max()! > 8 && turning.suffix(48).map(\.degrees).max()! < 10)
  #expect(turning.contains { $0.light != nil })
  #expect(Moves.tap(.infinity) == (0, 0) && Moves.tap(0).up == 40 && abs(Moves.tap(Moves.tapLasts).degrees) < 1)
  #expect((stride(from: 0.23, to: 0.6, by: 0.01).map { Moves.tap($0).degrees }.max()!) < 5)
  #expect(!Moves.offer(Moves.offerSeen - 0.01).isNew && Moves.offer(Moves.offerSeen).isNew)
  #expect(Moves.count(.infinity, of: 0) == 1 && Moves.count(0, of: 0.3) == 0)
  #expect(Moves.stuck(.infinity) == 0 && abs(Moves.stuck(Moves.stuckLasts)) < 1)
}

@Test func theNutTurnsAsFarAsTheSum() {
  #expect(Moves.nuts(from: 10, to: 11) == (180, 0.26))
  #expect(Moves.nuts(from: 20, to: 10).degrees == -240)
  #expect(Moves.nuts(from: 0, to: 90) == (360, 0.4))
  #expect(Moves.nuts(from: 4, to: 4) == (0, 0))
}

/// The car is seen all the way from one page to the next, so nothing on it may jump when the page changes.
@Test func whatMovesGoesOnWhenThePageChanges() {
  var motion = Motion()
  let (before, after) = (car(), car([.wings: 1]))
  // It lands hard as it crosses the finish.
  let frames = drive(before, seconds: 6)
  for frame in frames { motion.drive(frame.game, thumbs: (true, false), step: step, isStill: false) }
  var last = motion.stance
  func follows(_ now: Stance) -> Bool {
    defer { last = now }
    return abs(now.heave - last.heave) < 0.05 && abs(now.lean - last.lean) < 0.05 && abs(now.hang - last.hang) < 0.05 && abs(now.yaw - last.yaw) < 0.05
  }
  for _ in 0..<30 {
    motion.stand(before, on: Bench(), step: step, isStill: false)
    #expect(follows(motion.stance))
  }
  // Bought, and on to the tracks before it is fast.
  for _ in 0..<6 {
    motion.stand(after, on: Bench(), step: step, isStill: false)
    #expect(follows(motion.stance))
  }
  #expect(motion.stance.parts[.wings]?.away ?? 0 > 0)
  motion.wait(isReady: false, step: step, isStill: false)
  #expect(motion.stance.parts[.wings]?.away ?? 0 > 0)
  for _ in 0..<40 { motion.wait(isReady: true, step: step, isStill: false) }
  #expect(motion.stance.parts[.wings] == nil && motion.stance.heave < -0.1 && motion.stance.lamps == [1, 1])
  last = motion.stance
  motion.drive(after, thumbs: nil, step: step, isStill: false)
  #expect(follows(motion.stance))
}

@Test func whatWorksShinesInOrder() throws {
  let start = car([.piston: 3, .echo: 2, .rocket: 1, .airjump: 1])
  for (step, isStill) in [(1.0 / 30, false), (1.0 / 60, false), (1.0 / 120, true)] {
    let frames = drive(start, seconds: 40, isStill: isStill, step: step)
    func shine(_ change: Change, _ frame: Int) -> Float { frames[frame].stance.parts[change]?.shine ?? 0 }
    let lands = try #require(frames.indices.dropFirst().first { index in
      frames[index].game.tally.boosts > frames[index - 1].game.tally.boosts && frames[index].game.landings > frames[index - 1].game.landings
        && !frames[max(0, index - Int(0.7 / step))..<index].contains { $0.game.tally.boosts < frames[index - 1].game.tally.boosts }
    })
    let window = lands...min(frames.count - 1, lands + Int(0.5 / step))
    let first = try #require(window.first { shine(.piston, $0) > 0 }), then = try #require(window.first { shine(.echo, $0) > 0 })
    #expect(abs(Double(then - first) * step - 0.09) <= step + 0.001)
    #expect(window.contains { shine(.piston, $0) > 0.5 })
    #expect(shine(.piston, window.upperBound) == 0)
    #expect(frames.allSatisfy { ($0.stance.parts[.echo]?.give ?? 0) == 0 } == isStill)
  }
}

@Test func whatIsWeldedGoesIntoTheOther() {
  #expect(Moves.weld(0) == (0, 0) && Moves.weld(Moves.weldHits) == (1, 0) && Moves.weld(.infinity) == (1, 0))
  #expect(abs(stride(from: 0, to: 0.3, by: 0.001).map { Moves.weld($0).up }.max()! - 46) < 0.1)
  let sizes = stride(from: 0, to: Moves.weldLasts, by: 0.002).map(Moves.hit)
  #expect(sizes.max()! > 1.1 && sizes.max()! <= 1.2 && sizes.min()! > 0.9)
  #expect(Moves.hit(0.2) == 1 && Moves.hit(.infinity) == 1 && abs(Moves.hit(Moves.weldLasts) - 1) < 0.02)
}

/// Off the road until it falls, and then as long as asked.
private func fallen(_ levels: [Change: Int], step: Double, isStill: Bool) throws -> [(since: Double, stance: Stance, game: Game)] {
  var (game, motion, frames, since) = (car(levels), Motion(), [(since: Double, stance: Stance, game: Game)](), 0.0)
  while since < 1.3 {
    let falls = game.tally.falls
    game.advance(by: step, input: falls == 0 && since == 0 ? Input(steer: 1) : Input())
    motion.drive(game, thumbs: nil, step: step, isStill: isStill)
    if falls > 0 { since += step }
    if game.tally.falls == 1 { frames.append((since, motion.stance, game)) }
    try #require(game.status == .driving)
  }
  return frames
}

@Test func whatTookTheFallIsSeen() throws {
  for step in [1.0 / 30, 1.0 / 120] {
    let bag = try fallen([.priority: 2], step: step, isStill: false)
    #expect(bag.contains { $0.stance.airbag == 1 } && bag.allSatisfy { $0.stance.hook == nil })
    #expect(bag.allSatisfy { ($0.stance.airbag > 0) == ($0.since > 0 && $0.since < 0.28 - 1e-6) })
    #expect(bag[0].stance.parts[.priority] != nil || bag[1].stance.parts[.priority] != nil)
    let still = try fallen([.priority: 2], step: step, isStill: true)
    #expect(still.allSatisfy { $0.stance.airbag == 0 && $0.stance.lift == 0 })
    #expect(still.filter { $0.since < 0.95 }.allSatisfy { $0.stance.parts[.priority]?.shine == 1 })
    #expect(still.last!.stance.parts[.priority] == nil)
    // It takes no fall before × is high enough, so nothing hangs in it.
    #expect(try fallen([.towing: 1], step: step, isStill: false).allSatisfy { $0.stance.hook == nil || $0.game.parts == car().parts })
  }
}

@Test func theSignsThatPaidAreAwayBeforeTheNutFalls() {
  #expect(Moves.paid(0) == 90 && Moves.paid(Moves.paidLasts) == 90 && Moves.paid(.infinity) == 90 && Moves.paid(-1) == 90)
  #expect(stride(from: 0.4, to: 0.9, by: 0.01).allSatisfy { abs(Moves.paid($0)) < 6 })
}
