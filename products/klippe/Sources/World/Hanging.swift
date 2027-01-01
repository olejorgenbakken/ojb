import Driving
import Foundation
import Shapes

/// What hangs from the upper edge of the screen while driving: at the right a thread with a nut and a spark plug on it. The brass nut has the
/// number of nuts this track has given, and is as far up as that is of the most there is to get. The plug has the revs in its black body, and
/// is at the lower end. They are on a plate that the edge cuts through, so that they belong to the edge and not to the car.
///
/// The thread is right above the place the brass nut has in the workshop, as `Stand` says. At the finish the black one pushes it up, and
/// then it goes down, off the end, and straight down to its place, where it is for as long as the workshop is seen.
struct Hanging: Sendable {
  /// Seconds a spark plug takes from the road to the thread, and from it is lost until it is off, and until a new one is on.
  static let flying = 0.24
  static let (off, new) = (0.34, 0.62)
  /// How long the plug is sooty after a fall that cost something.
  static let sooty = 2.0
  /// After the car has stopped at the finish, until the nuts are counted.
  static let wait = 0.7
  /// The nuts as counted, seconds after that began: when they are multiplied, and when each leaves.
  private static let multiplying = (from: 0.35, long: 0.5)
  private static let running = (black: 1.1, brass: 1.18)
  /// The black one is off then, and the car goes on to the workshop.
  static let done = 1.42
  /// When the black one comes off the end.
  private static let ends = running.black + 0.3
  /// The brass one is at the end of the thread when the page comes, and is let go by that.
  private static let runs = done - running.brass + World.pageComes
  /// Seconds the nut takes in over the edge with the page of the workshop when it does not come from the road, and out again.
  private static let (comesIn, goesOut) = (0.28, 0.18)
  /// Metres to the signs of a choice where all of it begins to make room, and where it has done so.
  static let room = (from: 150.0, to: 95.0)

  /// The number that is cut in the front, or that comes there.
  private(set) var count = 0
  private(set) var times = 1.0
  /// How far the plug from the road is on its way up, from 0 to 1.
  private(set) var flight: Double?
  /// Seconds since a fall took revs, and the last plug fell off.
  private(set) var lost: Double?
  /// Seconds since a fall that cost something, for as long as the plug is sooty.
  private(set) var soot: Double?
  private var (falls, hasUsedSpare, isTorn) = (0, false, false)
  /// How much it makes room for the signs, from 0 to 1.
  private(set) var isAside: Float = 0
  /// Seconds since the nuts began to be counted at the finish. Below 0 it waits for that.
  private(set) var paying: Double?

  /// The place of the nut in the workshop, and how large it is there: from the middle of the screen, in halves of it, and in half heights.
  private var purse = Stand.phone.purse()
  /// An iPhone on its side, as `Stand.isLow` says.
  private var isLow = false
  /// The most nuts there are to get, and what will be paid.
  private var (most, owed) = (1, 0)
  /// How much of the way in over the edge to its place in the workshop the nut is.
  private var inPlace = 0.0
  /// How much of the way down the thread the brass one is, and how it falls from there, with the seconds since it was let go.
  private var run = 0.0
  /// And how much of it when the black one came off the end.
  private var released = 0.0
  // Not in one line, for the same reason as `turn`.
  private var tumble: Tumble?
  private var falling = 0.0
  private var isLetGo = false
  /// How much of what hangs is drawn up when there is no workshop after the road.
  private var gone = 0.0
  /// How hard the nut hit the ground since the last frame, from 0 to 1, or nothing.
  private(set) var hit: Double?
  private var hasBegun = false
  private var isStill = false
  /// How far down from the edge they have come, from 0 to 1.
  private var isThere = 0.0
  /// What `times` is going to be, which is not cut before the plug is there.
  private var due = 1.0
  /// In sides of each nut, and what is cut in each side.
  // Not in one line: Swift 6.4.4 stops with "Broken module found" in a debug build when a `Spring` is beside an `Int`.
  private var turn = Spring()
  private var goal = 0
  private var faces: [Int: String] = [:]
  private var other = Spring()
  private var otherGoal = 0
  private var others: [Int: String] = [:]
  /// How far up the thread the black one is, and the brass one. 1 is all the nuts there are, and `Self.top` as far as it can be pushed.
  /// `loose` is how it shakes when it is turned.
  private var (climb, carried, loose, knock) = (Spring(), Spring(), Spring(), Spring())
  /// What is felt of the drive: a little to the side, and down when the car lands.
  private var (sway, dip) = (Spring(), Spring())
  private var (lastCar, speed): (SIMD3<Double>?, SIMD3<Double>) = (nil, .zero)

  /// Whether only the nut is left of it, in its place in the workshop or on its way there over the edge.
  private var isAlone: Bool { inPlace > 0 }
  /// Whether there is something of it to see when nobody drives.
  var isInWorkshop: Bool { inPlace > 0 || isLeaving }
  /// The road is behind it, and it has not come down yet.
  private var isLeaving = false
  /// Whether all has been counted.
  var isPaid: Bool { paying.map { $0 >= (isStill ? 0.8 : Self.done) } ?? false }

  /// How far up the number is, from 0 at the lowest to 1.
  private var share: Float { Float(min(1, Double(count) / Double(most))) }
  /// In sizes, how far down the thread is before the nut at its highest, how far it can be pushed past the most, and all of its way.
  private static let (first, push, travel): (Float, Float, Float) = (0.13, 0.1, 0.36)
  private static let top = 1 + push / travel

  /// `paid` is what the track paid, before and after it was multiplied. Until it is there, the nuts are those from the way.
  /// `hasPlace` is whether the page of the workshop is there, or is about to be, and `isOpen` whether what is on it comes into view.
  mutating func follow(
    _ game: Game, isDriving: Bool, hasPlace: Bool = false, isOpen: Bool = true, paid: (before: Int, after: Int)?, step: Double, isStill: Bool
  ) {
    (self.isStill, hit) = (isStill, nil)
    if !isDriving { return settle(hasPlace: hasPlace, isOpen: isOpen, step: step) }
    if !hasBegun || (paid == nil && paying != nil) {
      self = Hanging()
      // It is there already in a picture that has no time before it.
      (hasBegun, self.isStill, isThere) = (true, isStill, step == 0 ? 1 : 0)
      (count, times, due) = (game.tally.earned, game.tally.times, game.tally.times)
      most = max(1, game.mostNuts)
      (faces, others) = ([0: "\(count)"], [0: Nut.times(times)])
      (falls, hasUsedSpare) = (game.tally.falls, game.hasUsedSpare)
      carried = Spring(at: share)
    }
    isThere = isStill ? 1 : min(1, isThere + step / 0.7)
    if let paid { pay(paid, step: step) } else { set(game.tally.earned) }
    makeRoom(for: game, step: step)
    feel(game.car, step: step)
    multiply(game, step: step)
    move(step)
  }

  /// To the workshop, and away from it. A touch does not wait for the count, and then the nut runs down with the sum in it. It is let go when
  /// the page comes, whenever that is.
  private mutating func settle(hasPlace: Bool, isOpen: Bool, step: Double) {
    defer { isLeaving = paying != nil }
    guard hasPlace else {
      gone = min(1, gone + step / 0.4)
      // One that falls goes on with that while it goes out.
      if tumble != nil, inPlace == 0 { inPlace = 1 }
      if gone >= 1 || isStill || inPlace > 0 { paying = nil }
      (falling, inPlace) = (falling + step, isStill ? 0 : max(0, inPlace - step / Self.goesOut))
      if inPlace == 0 { tumble = nil }
      return
    }
    guard let now = paying, !isStill else {
      (paying, tumble) = (nil, nil)
      return inPlace = isOpen ? (isStill ? 1 : min(1, inPlace + step / Self.comesIn)) : inPlace
    }
    if now < Self.running.black {
      set(owed)
      (goal, turn) = (0, Spring())
      faces = [0: "\(count)"]
    }
    paying = max(now, Self.running.black) + step
    if isOpen, run >= 1 || tumble != nil {
      if let tumble {
        // The hardest one, if there are more than one in this frame.
        hit = tumble.hits.first { $0.at > falling && $0.at <= falling + step }?.force
        falling += step
        if falling >= tumble.lasts { (paying, self.tumble, inPlace) = (nil, nil, 1) }
      } else {
        (falling, isLetGo) = (0, true)
      }
    }
    run = min(1, run + step / (isOpen ? 0.12 : Self.runs))
    if let paying, paying <= Self.ends { released = run }
  }

  /// Where the nut is in the workshop. How far to the side is always the same, and only the page knows how far down. `half` is of the view, one
  /// metre away.
  mutating func aim(at new: SIMD3<Float>, half: SIMD2<Float>, isLow: Bool = false) {
    // Also while it falls, so that it comes down where the ground is when the screen has turned.
    (purse, self.isLow) = (new, isLow)
    guard isLetGo else { return }
    isLetGo = false
    let layout = layout(half)
    let (wide, k) = (Double(purse.z * half.y * Self.away), layout.size)
    let height = Double(layout.top - down(k).end + lift(layout) - purse.y * half.y * Self.away) / wide
    // In a window that is so low that there is nowhere to fall it is there at once.
    if height > 1 { tumble = Tumble(from: height, pull: 30 * Double(layout.upright) / wide) } else { (paying, inPlace) = (nil, 1) }
  }

  private mutating func pay(_ paid: (before: Int, after: Int), step: Double) {
    let now = paying.map { $0 + step } ?? (isStill ? -0.5 : -Self.wait)
    (paying, owed) = (now, paid.after)
    if now > Self.running.brass { run = min(1, run + step / Self.runs) }
    if now <= Self.ends { released = run }
    let share = max(0, min(1, (now - Self.multiplying.from) / Self.multiplying.long))
    if isStill {
      if now >= -0.2 { set(paid.after) }
    } else if now >= 0 {
      set(paid.before + Int((Double(paid.after - paid.before) * share * share * (3 - 2 * share)).rounded()))
    }
  }

  private mutating func set(_ new: Int) {
    guard new != count else { return }
    // Those that have not come round yet are cut anew, so that it is never more than two sides behind.
    let way = new > count ? 1 : -1
    if (Float(goal) - turn.x) * Float(way) < 1.6 { goal += way }
    faces[goal] = "\(new)"
    faces = faces.filter { abs($0.key - goal) < 4 }
    count = new
    knock.speed += 0.5
  }

  private mutating func makeRoom(for game: Game, step: Double) {
    let signs = game.track.nextChoice.map { game.track.platforms[$0.leftPlatform].start - game.car.z } ?? .infinity
    let near = max(0, min(1, (Self.room.from - signs) / (Self.room.from - Self.room.to)))
    // With Reduce Motion it is never larger, so that it stays where it is.
    isAside = isStill ? 1 : isAside + (Float(near * near * (3 - 2 * near)) - isAside) * Float(1 - exp(-2.5 * step))
  }

  private mutating func feel(_ car: SIMD3<Double>, step: Double) {
    defer { lastCar = car }
    guard let lastCar, step > 0 else { return }
    let now = (car - lastCar) / step
    // The car is put back after a fall, which is not felt.
    guard !isStill, abs(now.y) < 30, abs(now.x) < 30 else { return speed = .zero }
    let push = now - speed
    speed = now
    sway.speed -= Float(max(-3, min(3, push.x))) * 0.05
    dip.speed += Float(max(-8, min(8, push.y))) * 0.035
    sway.pull(to: 0, Spring.Kind(pace: 9, rest: 0.28), within: -0.09...0.09, step: step)
    dip.pull(to: 0, Spring.Kind(pace: 17, rest: 0.4), within: -0.05...0.05, step: step)
  }

  private mutating func multiply(_ game: Game, step: Double) {
    let now = game.tally.times
    if let since = soot {
      soot = since + step < Self.sooty ? since + step : nil
      // It shakes the last of it off.
      if soot == nil { loose.speed += 5 }
    }
    if game.tally.falls > falls, game.status == .driving, game.hasUsedSpare == hasUsedSpare { (soot, isTorn) = (0, now < times) }
    (falls, hasUsedSpare) = (game.tally.falls, game.hasUsedSpare)
    if now > due, !isStill { flight = 0 }
    due = now
    flight = flight.map { $0 + step / Self.flying }
    if flight ?? 1 >= 1 { flight = nil }
    if let since = lost {
      lost = since + step
      // The new one is cut when the last one has fallen off.
      if since < Self.off, since + step >= Self.off {
        otherGoal += 4
        others = [otherGoal: Nut.times(times)]
      }
      if since > Self.tightened { lost = nil }
    }
    guard now != times, flight == nil, lost == nil else { return }
    if !isTorn || now > times || isStill {
      otherGoal += now > times ? 1 : -1
      loose.speed += 5
      others[otherGoal] = Nut.times(now)
      others = others.filter { abs($0.key - otherGoal) < 3 }
    } else {
      let last = others[otherGoal] ?? ""
      lost = 0
      otherGoal -= 5
      others = [otherGoal: last, otherGoal + 5: last]
      lostText = last
    }
    (times, isTorn) = (now, false)
  }
  /// When the new one is all the way up.
  private static let tightened = 1.1
  private var lostText = ""
  private(set) var left: Loose?

  /// The plug when a fall has taken it off the thread: a loose thing on the track, with the speed of the car. It is as far away as the car, and as
  /// large as it was seen on the thread.
  struct Loose: Sendable {
    let words: String
    let size: Double
    /// Along the track, as the car is.
    var place: SIMD3<Double>
    var speed: SIMD3<Double>
    /// How far it has turned over ahead, in radians, and how fast it does.
    var tip = 0.0, spin = 8.0

    /// From its middle down to its lowest point.
    var low: Double { size * (abs(sin(tip)) / 2 + abs(cos(tip)) * (Double(Nut.Body.times.high) / 2 + (cos(tip) > 0 ? 0.63 : 0))) }

    private static let weight = 40.0

    /// On a wide screen the thread hangs out past the road. The plug then goes in as it falls, just so far that it lands right inside the edge
    /// of the road the car is on. It falls past a road that has no room for it beside the car.
    mutating func comeIn(over platforms: [Box], from car: SIMD3<Double>) {
      let under = platforms.filter { abs(car.x - $0.centre.x) < $0.size.x / 2 && car.z > $0.start && car.z < $0.end && $0.top < car.y + 0.4 }
      guard let road = under.max(by: { $0.top < $1.top }) else { return }
      let goal = road.centre.x + road.size.x / 2 - size
      guard goal - size / 2 > car.x + 1 else { return }
      // It has the speed of the car, which can be on its way up or down.
      let falls = (speed.y + (speed.y * speed.y + 2 * Self.weight * max(0.1, place.y - road.top - size / 2)).squareRoot()) / Self.weight
      speed.x = min(speed.x, (goal - place.x) / falls)
    }

    mutating func fall(on platforms: [Box], step: Double) {
      let was = place.y - low
      speed.y -= Self.weight * step
      (place, tip) = (place + speed * step, tip + spin * step)
      let ground = platforms.filter { abs(place.x - $0.centre.x) < $0.size.x / 2 && place.z > $0.start && place.z < $0.end && was > $0.top - 0.4 }.map(\.top).max()
      guard let ground, place.y - low < ground else { return }
      place.y = ground + low
      guard speed.y < 0 else { return }
      // It holds on to the road at each touch, and tumbles as fast as it goes. A slow one lies still. To the side it stops at once, or it would
      // go on into the car.
      let hold = min(1, 0.3 + 4 * step)
      speed = [0, speed.y < -2 ? -0.42 * speed.y : 0, speed.z * (1 - hold)]
      spin = min(14, speed.z / size)
      // It rolls over on its side and lies there.
      if speed.y == 0, speed.z < 1 { spin = max(-14, min(14, ((tip / .pi - 0.5).rounded() * .pi + .pi / 2 - tip) * 12)) }
    }
  }

  /// It comes off the thread, falls on the road, and is left behind.
  mutating func lose(from camera: Camera, beside game: Game, on path: Path, step: Double) {
    let comesOff = (lost ?? 0) >= Self.off && !lostText.isEmpty && !isStill
    guard comesOff || left != nil else { return }
    let platforms = game.track.platforms + game.track.below
    if comesOff {
      let (layout, standing) = (layout(camera.half), path.transform(at: game.car))
      let k = layout.size
      let hung = (Self.view(camera) * SIMD4(layout.thread, layout.top - down(k).end - knock.x * 0.1 * k - dip.x * k, 0, 1)).xyz - camera.eye
      let share = (standing.w.xyz - camera.eye).dot(camera.forward) / Self.away
      let off = camera.eye + hung * share - standing.w.xyz
      let place = SIMD3<Double>(Double(off.dot(standing.x.xyz)), Double(off.y), Double(off.dot(standing.z.xyz)))
      var loose = Loose(words: lostText, size: Double(0.47 * k * share), place: game.car + place, speed: speed)
      loose.comeIn(over: platforms, from: game.car)
      left = loose
      lostText = ""
    }
    left?.fall(on: platforms, step: step)
    // Behind the eye, or far down.
    if let one = left, one.place.z < game.car.z - 14 || one.place.y < game.car.y - 30 || isStill { left = nil }
  }

  private mutating func move(_ step: Double) {
    let isPaying = (paying ?? -1) > Self.multiplying.from - 0.05
    let up = isPaying ? Self.top : 0
    guard !isStill else {
      (turn, other) = (Spring(at: Float(goal)), Spring(at: Float(otherGoal)))
      if paying == nil { carried = Spring(at: share) }
      (climb, loose) = (Spring(at: up), Spring())
      if isPaying { carried = climb }
      (knock, sway, dip, lost) = (Spring(), Spring(), Spring(), nil)
      return
    }
    turn.pull(to: Float(goal), Spring.Kind(pace: 25, rest: 0.5), step: step)
    other.pull(to: Float(otherGoal), Spring.Kind(pace: lost == nil ? 15 : 13, rest: lost == nil ? 0.6 : 0.9), step: step)
    climb.pull(to: up, Spring.Kind(pace: isPaying ? 8 : 15, rest: isPaying ? 1 : 0.65), step: step)
    // It goes to its number, and further when the black one comes from below.
    if paying == nil { carried.pull(to: share, Spring.Kind(pace: 6, rest: 1), step: step) }
    if carried.x < climb.x {
      if carried.speed < climb.speed - 0.6 { knock.speed -= 0.9 }
      carried = climb
    }
    let was = loose.x
    loose.pull(to: 0, Spring.Kind(pace: 13, rest: 0.75), step: step)
    if loose.x < 0 {
      if was > 0.02 { knock.speed -= 0.8 }
      loose = Spring()
    }
    knock.pull(to: 0, Spring.Kind(pace: 20, rest: 0.4), step: step)
  }

  // MARK: What is drawn

  /// Where all of it is, in metres `Self.away` before the eye, with 0 in the middle of the screen. `size` is what everything is
  /// a share of.
  struct Layout: Equatable {
    var size: Float
    /// Where the edges are that it is fastened to.
    var left: Float, top: Float
    /// The axis of the thread.
    var thread: Float
    /// An iPhone on its side, and the size when it is held upright.
    var isLow: Bool, upright: Float

    /// `nut` is how far to the side the workshop has its nut, in halves of the screen.
    init(half: SIMD2<Float>, nut: Float, isAside: Float, isLow: Bool) {
      let shape = half.x / half.y
      // On its side an iPhone has its island at one end.
      let edge: Float = shape < 1 ? 0 : shape > 1.9 ? 0.33 : 0.06
      size = Self.size(half) * (1 - 0.18 * isAside)
      (left, top, thread) = (edge * half.y - half.x, half.y, nut * half.x)
      self.isLow = isLow
      upright = isLow ? Self.size([half.y, half.x]) : size
    }

    /// Upright, on its side, and in a window. In a narrow one there must be room for both.
    static func size(_ half: SIMD2<Float>) -> Float {
      let shape = half.x / half.y
      return shape < 1 ? min(0.4 * half.y, 0.87 * half.x) : half.y * (shape > 1.9 ? 0.68 : 0.42)
    }
  }
  /// `half` is of the view, one metre away.
  private func layout(_ half: SIMD2<Float>) -> Layout { Layout(half: half * Self.away, nut: purse.x, isAside: isAside, isLow: isLow) }
  /// How far the plate of the thread and the nuts reach to the side, in sizes. The place in the workshop is never nearer to the edge. A wide
  /// view stretches what is far to the side.
  static func reach(_ half: SIMD2<Float>) -> Float { half.x < half.y ? 0.31 : 0.42 }
  private static let away: Float = 3

  private static func view(_ camera: Camera) -> Transform {
    Transform(
      SIMD4(camera.right, 0), SIMD4(camera.up, 0), SIMD4(camera.forward, 0), SIMD4(camera.eye + camera.forward * away, 1))
  }

  /// The plug on its way from the car to the thread, or nothing.
  func sign(from start: SIMD3<Float>, to camera: Camera) -> Transform? {
    guard let flight, !isInWorkshop else { return nil }
    let (share, layout) = (Float(flight), layout(camera.half))
    let goal = (Self.view(camera) * SIMD4(layout.thread, layout.top - down(layout.size).black, 0, 1)).xyz
    // Straight on the screen, so it slows down as it comes closer.
    let (one, two) = (start - camera.eye, goal - camera.eye)
    let way = (one.normalized * (1 - share) + two.normalized * share).normalized
    let size = 0.62 * (1 - share) + 0.087 * camera.half.y * Self.away * share
    let at = camera.eye + way / (1 / one.length + (1 / two.length - 1 / one.length) * share)
    return Transform(SIMD4(camera.right * size, 0), SIMD4(camera.up * size, 0), SIMD4(camera.forward * size, 0), SIMD4(at, 1))
      * Transform(roll: 2 * .pi * share)
  }

  /// How far down the brass one is when there is none, the black one at rest, and the end of the thread, and how far there is to the most.
  private func down(_ k: Float) -> (brass: Float, black: Float, end: Float, travel: Float) {
    let room = 1 - 0.7 * isAside
    let (high, otherHigh) = (0.51 * k * Nut.Body.brass.high, 0.47 * k * Nut.Body.times.high)
    let low = (Self.first + (Self.push + Self.travel) * room) * k + high
    return (low - high / 2, low + otherHigh / 2 + 0.004 * k, low + otherHigh + 0.1 * k, Self.travel * room * k)
  }

  /// How far the thread is drawn up through the brass one while that comes off it. On an iPhone on its side the end of the thread is so near
  /// the ground that the nut would not be seen to fall, so there it is let go from as high as the black one pushed it.
  private func lift(_ layout: Layout) -> Float {
    let on = down(layout.size)
    return layout.isLow ? on.end - on.brass + on.travel * Self.top : 0
  }

  /// Where the nut is while it falls: how far up from the middle of the screen, in half heights, and how wide it is.
  func fall(on half: SIMD2<Float>) -> SIMD2<Float>? {
    guard tumble != nil else { return nil }
    let layout = layout(half)
    let place = dropped(from: layout.top - down(layout.size).end + lift(layout), x: layout.thread, wide: 0.51 * layout.size, half: half, roll: 0)
    return [place.w.y, place.x.xyz.length] / (half.y * Self.away)
  }

  /// The nut on its way from the thread, `start` up, to the ground of the workshop, or there. Its hole is towards the eye then, as on the road
  /// and in the menus, and the ground is seen from a little above. It is never moved to the side.
  private func dropped(from start: Float, x: Float, wide: Float, half: SIMD2<Float>, roll: Double) -> Transform {
    let (spot, small) = (purse.y * half.y * Self.away, purse.z * half.y * Self.away)
    let pose = tumble?.pose(at: falling) ?? Tumble.Pose(tip: .pi / 2)
    // How far down it is. What it does on the ground does not change how large it is.
    let share = tumble.map { falling >= $0.falls ? 1 : 1 - max(0, min(1, Float(pose.up) * small / max(0.01, start - spot))) } ?? 1
    let (size, over) = (wide + (small - wide) * share, Nut.over * share)
    var at = SIMD3<Float>(x, spot + (Float(pose.up) * cos(over) + Float(pose.ahead) * sin(over)) * small, 0)
    if inPlace < 1, tumble == nil || inPlace > 0 {
      // Down with the page.
      let out = Float(1 - inPlace * inPlace * (3 - 2 * inPlace))
      at.y -= out * (half.y * Self.away + size + at.y)
    }
    let spin = Nut.turned * (tumble.map { Float(min(1, falling / $0.falls)) } ?? 1)
    return Transform(at: at, turn: atan2(at.x, Self.away), pitch: -share * atan2(at.y, hypot(at.x, Self.away)), scale: SIMD3(repeating: size))
      * Transform(pitch: -over) * Transform(turn: spin) * Transform(pitch: Float(pose.tip)) * Transform(turn: Float(roll) * .pi / 180)
  }

  /// It is right before the eye, so that nothing in the world is in front of it. `roll` is how far the nut is turned around its hole in the
  /// workshop, in degrees.
  func drawn(from camera: Camera, dark: Float, roll: Double = 0) -> [Batch] {
    func ease(_ value: Double) -> Float {
      let share = Float(max(0, min(1, value)))
      return share * share * (3 - 2 * share)
    }
    let layout = layout(camera.half)
    let (k, top, view) = (layout.size, layout.top, Self.view(camera))
    let (wide, other) = (0.51 * k, 0.47 * k)
    if isAlone {
      let place = view * dropped(from: top - down(k).end + lift(layout), x: layout.thread, wide: wide, half: camera.half, roll: roll)
      return Nut.drawn(faces, at: place, size: 1, turn: turn.x, goal: goal, dark: dark)
    }
    let pays = isStill ? -1 : paying ?? -1
    let comes = 1 - ease(isThere)
    // Up again when the nut is off, or when there is no workshop.
    let (run, lift) = (ease(self.run), lift(layout))
    let pull = (comes + ease(max(gone, tumble == nil ? 0 : falling / 0.4))) * 1.6 * k + run * lift

    // The way up and down is on the thread between the plate and the black one.
    let (high, otherHigh) = (wide * Nut.Body.brass.high, other * Nut.Body.times.high)
    let (lowest, low, long, travel) = down(k)
    let sag = knock.x * 0.1 * k + dip.x * k
    let x = layout.thread
    let hold = view * Transform(at: [x, top + pull, 0], roll: sway.x * 0.5)
    // Their fronts towards the eye, or the number would be seen from the side.
    let front = Transform(turn: atan2(x, Self.away))
    /// All the way around, so that what is cut in the front ends there too.
    func round(_ turns: Float) -> Transform { Transform(turn: turns * 2 * .pi) }

    let rests = lowest - carried.x * travel
    let brassAt = rests + run * (long - rests) + sag
    let rise = climb.x
    var blackAt: Float? = low - rise * travel
    if pays > Self.running.black, let at = blackAt { blackAt = at + ease((pays - Self.running.black) / 0.3) * (long - at) }
    /// Seconds since the black one came off its end.
    var thrown: Double?
    if pays > Self.ends { (blackAt, thrown) = (nil, pays - Self.ends) }
    if let lost, let at = blackAt {
      if lost < Self.off {
        blackAt = at + (long - at) * pow(Float(lost / Self.off), 1.7)
      } else {
        let below = long + otherHigh
        blackAt = lost < Self.new ? nil : below - (below - at) * ease((lost - Self.new) / (Self.tightened - Self.new))
      }
    }

    var batches = Self.plate(view * Transform(at: [x, top + pull, 0]), size: k, dark: dark)
    var covered = [-pull...0]
    if tumble == nil { covered.append(brassAt - high / 2...brassAt + high / 2) }
    if let blackAt { covered.append(blackAt + sag - otherHigh / 2...blackAt + sag + otherHigh / 2) }
    // It is the thread of the plug, so it ends in it.
    batches += Self.thread(hold, long: blackAt.map { min(long, $0 + sag + otherHigh / 2 + 0.1 * k) } ?? long, wide: 0.335 * k, under: covered, size: k, dark: dark)
    if tumble != nil {
      let place = view * dropped(from: top - long + lift, x: x, wide: wide, half: camera.half, roll: roll)
      batches += Nut.drawn(faces, at: place, size: 1, turn: turn.x, goal: goal, dark: dark)
    } else {
      let place = hold * Transform(at: [0, -brassAt - comes * (long - brassAt), 0]) * front * round(3 * run + comes)
      batches += Nut.drawn(faces, at: place, size: wide, turn: turn.x, goal: goal, dark: dark)
    }
    if let blackAt {
      batches += Nut.times(
        others, at: hold * Transform(at: [0, -blackAt - sag - comes * (long - blackAt), 0], roll: loose.x * 0.05) * front
          * round(ease((pays - Self.multiplying.from) / 0.6) + comes),
        size: other, turn: self.other.x, goal: otherGoal, isSooty: soot != nil && lost ?? Self.off >= Self.off, dark: dark)
    }
    if let thrown {
      let time = Float(thrown)
      // Where the end of the thread was when it came off.
      let end = top - long + ease(released) * lift
      let place = Transform(
        at: [x + 0.25 * k * time, end - (1.2 + 4.5 * time) * k * time, 9 * k * time * time], turn: 5 * time, pitch: 4 * time,
        roll: 2 * time)
      batches += Nut.times([0: others[otherGoal] ?? ""], at: view * place * front, size: other, dark: dark)
    }
    return batches
  }

  /// On the edge of the screen, which cuts through it, and a welded ring around what goes through it.
  private static func plate(_ place: Transform, size k: Float, dark: Float) -> [Batch] {
    let plate = place * Transform(at: [0, 0.03 * k, 0], scale: [0.62 * k, 0.17 * k, 0.4 * k])
    let ring = place * Transform(at: [0, -0.07 * k, 0], scale: [0.44 * k, 0.045 * k, 0.44 * k])
    return [
      Nut.block(.plate, Nut.metal(plate, Nut.steel * 0.8, rough: 0.6, glow: 0.1, dark: dark)),
      Nut.block(.washer, Nut.metal(ring, Nut.steel * 0.95, rough: 0.5, glow: 0.14, dark: dark)),
    ]
  }

  /// Down along y. It is darker right under what is on it, where no light comes in.
  static func thread(_ place: Transform, long: Float, wide: Float, under covered: [ClosedRange<Float>], size k: Float, dark: Float) -> [Batch] {
    let pitch = wide * 0.2
    let turns = Int((long / pitch).rounded())
    return (0..<turns).compactMap { index in
      let y = Float(index) * pitch
      // What is inside a nut is not seen.
      guard !covered.contains(where: { $0.contains(y) && $0.contains(y + pitch) && $0.contains(y - pitch) }) else { return nil }
      let near = covered.map { y - $0.upperBound }.filter { $0 > -0.02 * k }.min() ?? 9
      let shade = 0.35 + 0.65 * min(1, max(0, near) / (0.13 * k))
      return Nut.block(
        .screw, Nut.metal(place * Transform(at: [0, -y, 0], scale: [wide, pitch, wide]), Nut.steel * shade, rough: 0.42, glow: 0.16 * shade, dark: dark))
    } + [
      Nut.block(
        .tip, Nut.metal(place * Transform(at: [0, -Float(turns) * pitch, 0], scale: SIMD3(repeating: wide)), Nut.steel, rough: 0.42, glow: 0.16, dark: dark))
    ]
  }
}
