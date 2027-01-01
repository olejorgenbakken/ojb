import Driving
import Foundation
import Shapes
import Sky

/// A part of the page, in shares of its width and height from the top left.
public struct Area: Equatable, Sendable {
  public static let all = Area(low: .zero, high: .one)
  public var low: SIMD2<Float>
  public var high: SIMD2<Float>
  public init(low: SIMD2<Float>, high: SIMD2<Float>) { (self.low, self.high) = (low, high) }
  public var size: SIMD2<Float> { high - low }
  public var middle: SIMD2<Float> { (low + high) / 2 }
}

/// One of those a page is made of. Each is in front of all of the one before it.
public struct Layer: Sendable {
  public var frame: Frame
  /// Nothing of it is seen beside this.
  public var window = Area.all
  /// It has no sky, and what is behind it is seen there.
  public var isClear = false
  /// In front of all else in it.
  public var boards: [Board] = []

  public init(_ frame: Frame, window: Area = .all, isClear: Bool = false, boards: [Board] = []) {
    (self.frame, self.window, self.isClear, self.boards) = (frame, window, isClear, boards)
  }
}

/// A picture on a board: a part of the page that `Outlook.pictures` gives.
public struct Board: Sendable {
  /// From a square of one metre with its middle where the others have it, seen along z.
  public var transform: Transform
  public var picture: Area
  /// How much light there is on it.
  public var shade: Float
}

/// The page where the next track is chosen. The car stands on its ledge, and each track is a picture over it. The one that is
/// chosen comes to the eye, the road there is built from far away to the car, and the ledge becomes a piece of that place, block by block.
/// It takes `lasts` seconds, and goes the same way back, from wherever it is. The eye and the car are the same all the time.
public struct Outlook: Sendable {
  public struct Place: Sendable {
    public var game: Game
    public var world: World
    /// How much of the night that a sign has brought has come, from 0 to 1, and seconds until it begins.
    fileprivate var night: (share: Double, wait: Double) = (0, 0)
    /// The nuts it pays, what the nut said before, and seconds since that changed.
    fileprivate var pay: (from: Int, to: Int, since: Double)

    public init(_ game: Game, in world: World, pay: Int = 0) {
      (self.game, self.world, self.pay) = (game, world, (pay, pay, .infinity))
      if hasNight { night.share = 1 }
    }
    fileprivate var hasNight: Bool { game.track.hasOwnDaytime }
  }

  public static let lasts = 0.85
  /// The sign is let go and stands still before the sun goes down.
  static let (nightWaits, nightLasts) = (0.42, 0.8)
  /// Where the pictures end, over the roof of the car.
  public static let foot: Float = 0.595

  /// Where the car came to.
  public var home: Place
  public private(set) var places: [Place]
  /// The one that is seen or on its way, and seconds since it was touched.
  public private(set) var open: Int?
  public private(set) var time = 0.0
  /// What was there before a sign made another place of the open one.
  private var gone: Place?
  private var since = 0.0
  /// What it was last drawn on.
  private var page = Page(size: [390, 844])
  /// What the wind moves by.
  private var clock = 0.0
  /// The snow and dust on the car where it came from and at the open one.
  private var coats = (from: SIMD2<Double>.zero, to: SIMD2<Double>.zero)

  public init(home: Place, places: [Place]) {
    (self.home, self.places) = (home, places)
    self.home.world.isReady = false
    self.home.world.isUnderPictures = places.count > 1
  }

  /// All of the open place is there.
  public var isThere: Bool { open != nil && gone == nil && time >= Self.lasts }
  /// Where the car is.
  public var seen: Place { open.map { places[$0] } ?? home }

  /// What the player has asked the system for, and what the clocks show.
  public mutating func follow(_ world: World) {
    home.world.follow(world)
    for index in places.indices { places[index].world.follow(world) }
  }

  // MARK: What is touched

  /// The signs at a track have changed. Only another hour is not another place.
  public mutating func renew(_ index: Int, _ place: Place) {
    let (old, new, pay) = (places[index].game.track, place.game.track, places[index].pay)
    // The nut turns to what it is now.
    defer { if pay.to != place.pay.to { places[index].pay = (pay.to, place.pay.to, 0) } }
    if old.platforms == new.platforms, old.choices == new.choices, (old.seed, old.biome, old.weather) == (new.seed, new.biome, new.weather) {
      if open != index { places[index].night = place.night } else if place.hasNight, !places[index].hasNight { places[index].night.wait = Self.nightWaits }
      return places[index].game = place.game
    }
    if open == index {
      (gone, time) = (places[index], 0)
    }
    places[index] = place
    if gone != nil, open == index { begin(index, as: gone!.world) }
  }

  /// `wanted` is the one that is chosen. With Reduce Motion it is there at once, and this says so.
  public mutating func advance(by step: Double, to wanted: Int?, isGoing: Bool = false) -> Bool {
    let (wanted, isStill, before) = (wanted.flatMap { places.indices.contains($0) ? $0 : nil }, home.world.isStill, (open, gone != nil, night))
    since += step
    if !isStill { clock += step }
    for index in places.indices { places[index].fall(by: step, isStill: isStill) }
    if isStill {
      (since, gone) = (.infinity, nil)
      if open != wanted { close() }
      if let wanted, open == nil { begin(wanted, as: home.world) }
      time = open == nil ? 0 : Self.lasts
      return before.0 != open || before.1 || before.2 != night
    }
    if gone != nil {
      time += wanted == open && !isGoing ? step : step * 4
      if time >= Self.lasts { gone = nil }
    } else if let open {
      // Faster when there is something else to come to.
      if wanted == open { time += isGoing ? step * 4 : step } else { time -= wanted == nil ? step : step * 2 }
      if time <= 0 { close() }
    } else if let wanted {
      if home.world.isSettled(at: .ledge) {
        begin(wanted, as: home.world)
      } else if places.count > 1 || isGoing {
        // The only one is chosen by nobody, and then there is no hurry.
        home.world.hasten(by: step * 2)
      }
    }
    time = max(0, min(Self.lasts, time))
    return false
  }

  /// What is seen changes at once with it.
  private var night: Double { open.map { places[$0].night.share } ?? 0 }

  private mutating func begin(_ index: Int, as last: World) {
    coats = (last.coat, places[index].world.coat)
    places[index].world.stand(as: last)
    places[index].world.isReady = true
    (open, time) = (index, 0)
  }

  private mutating func close() {
    if let open { home.world.stand(as: places[open].world) }
    (open, time) = (nil, 0)
  }

  // MARK: What is seen

  /// A page with all the pictures, each where it is on the page.
  public mutating func pictures(sun: Sun, on page: Page) -> [Layer] {
    let (areas, shape) = (page.areas(places.count), page.shape)
    return places.indices.map { index in
      // The open one goes on from how it is seen.
      var place = places[index]
      var frame = place.frame(step: 0, sun: sun, shape: shape)
      if open != index { places[index] = place }
      frame.batches = Opening(from: frame, to: frame, area: areas[index], time: 0).land
      Self.show(0, of: areas[index], through: &frame.camera)
      return Layer(frame, window: areas[index])
    }
  }

  public mutating func layers(step: Double, sun: Sun, on page: Page) -> [Layer] {
    self.page = page
    let (areas, shape) = (page.areas(places.count), page.shape)
    guard let open else {
      let frame = home.frame(step: step, sun: sun, shape: shape)
      if places.count == 1 { return [Layer(frame)] }
      // They are let down over the place behind the car.
      let down = 1 - Self.settle(Float(since / 0.4), 0.8)
      let boards = areas.indices.map { Hung(areas[$0], up: down) }
      var layers = Self.stacked(frame, boards: boards)
      layers[layers.count - 1].frame.batches += areas.indices.flatMap { index in
        boards[index].board(before: frame.camera).map { hung in
          let hold = Tells.Hold(hung.board.transform, around: areas[index], of: page, from: frame.camera)
          return tells(index, on: page).drawn(on: hold, open: 0, clock: clock, dark: frame.dark, half: frame.camera.half)
        } ?? []
      }
      return layers
    }
    if time < Self.lasts { places[open].world.coat = coats.from + (coats.to - coats.from) * Double(Move.ease(time, 0.42...0.78)) }
    var frame = places[open].frame(step: step, sun: sun, shape: shape)
    // The only one is let down when it comes.
    let up = places.count == 1 && gone == nil ? (1 - Self.settle(Float(time / 0.4), 0.8)) * 200 * page.scale : 0
    let isNew = gone != nil || areas.count == 1
    let told = tells(open, on: page).drawn(
      on: Tells.Hold(frame.camera, of: page), open: isNew ? 1 : Move.ease(time, 0...0.34), up: up, clock: clock, dark: frame.dark, half: frame.camera.half)
    guard time < Self.lasts else {
      frame.batches += told
      return [Layer(frame)]
    }
    let last: Frame
    if gone != nil { last = gone!.frame(step: step, sun: sun, shape: shape) } else { last = home.frame(step: step, sun: sun, shape: shape) }
    // What a sign made was no picture, and comes from nothing.
    let area = isNew ? Area(low: [0.5, 0.3], high: [0.5, 0.3]) : areas[open]
    let opening = Opening(from: last, to: frame, area: area, time: Float(time))
    var layers: [Layer] = []
    if opening.come < 1 {
      let others = isNew ? [] : areas.indices.reversed().filter { $0 != open }
      let boards = others.enumerated().map { order, index in Hung(areas[index], since: max(0, Float(time) - 0.05 * Float(order))) }
      layers = Array(Self.stacked(last, boards: boards, window: opening.window, edge: opening.edge).prefix(2))
      // Those of the others fall with their boards.
      layers[1].frame.batches += zip(others, boards).flatMap { index, board in
        board.board(before: last.camera).map { hung in
          tells(index, on: page).drawn(
            on: Tells.Hold(hung.board.transform, around: areas[index], of: page, from: last.camera), open: 0, clock: clock, dark: last.dark, half: last.camera.half)
        } ?? []
      }
    }
    var near = opening.near
    near.batches += told
    frame.batches = opening.land
    Self.show(opening.come, of: area, through: &frame.camera)
    return layers + [Layer(frame, window: opening.window), Layer(near, isClear: true)]
  }

  private func tells(_ index: Int, on page: Page) -> Tells {
    let one = places[index]
    return Tells(
      page: page, index: index, count: places.count, area: page.areas(places.count)[index], wind: one.game.strongestWind,
      pay: (one.pay.from, one.pay.to, Self.settle(Float(one.pay.since / 0.45), 1.2)))
  }

  /// The place where the car is, for one that goes on from there. What hangs over it goes up as it leaves.
  public func start() -> Place {
    guard let open else { return home }
    var place = places[open]
    // The track has its own hour.
    place.world.lowered = nil
    if !home.world.isStill { place.world.leaving = (tells(open, on: page), 0) }
    return place
  }

  /// All of a picture is smaller than where the car stands, and has the way ahead in its middle.
  private static func show(_ share: Float, of area: Area, through camera: inout Camera) {
    let least = max(0.6, min(0.9, area.size.y / 0.3))
    let focus = SIMD2(0.5, min(0.41, foot - 0.01 - area.size.y / (2 * least)))
    camera.shift(scale: least + (1 - least) * share, focus: focus, to: area.middle + (focus - area.middle) * share)
  }

  /// The place, the boards in front of it, and the car in front of them.
  private static func stacked(_ frame: Frame, boards: [Hung], window: Area? = nil, edge: Float = 0) -> [Layer] {
    var (land, hung, car) = (frame, frame, frame)
    let ground = Opening(from: frame, to: frame, area: .all, time: 0)
    (land.batches, car.batches) = (ground.old, ground.stood)
    // No sun is needed on what has the same light all over, and so no shadows.
    hung.light.ambient = frame.light.ambient + frame.light.sun * max(0, frame.sun.y).squareRoot()
    hung.light.sun = .zero
    let hangs = boards.compactMap { $0.board(before: frame.camera) }
    var wood = hangs.map(\.wood)
    if let window, edge > 0 { wood += Hung.frame(around: window, edge, before: frame.camera) }
    hung.batches = [Batch(mesh: 0, instances: wood)]
    return [Layer(land), Layer(hung, isClear: true, boards: hangs.map(\.board)), Layer(car, isClear: true)]
  }

  /// It goes a little too far and settles.
  static func settle(_ share: Float, _ over: Float) -> Float {
    let left = max(0, min(1, share)) - 1
    return 1 + left * left * ((over + 1) * left + over)
  }
}

extension Outlook.Place {
  fileprivate mutating func fall(by step: Double, isStill: Bool) {
    pay.since = isStill ? .infinity : pay.since + step
    if isStill { return night = (hasNight ? 1 : 0, 0) }
    guard hasNight else { return night.share = max(0, night.share - step / (Outlook.nightLasts / 2)) }
    night.wait -= step
    if night.wait <= 0 { night.share = min(1, night.share + step / Outlook.nightLasts) }
  }

  fileprivate mutating func frame(step: Double, sun real: Sun, shape: Float) -> Frame {
    let down = night.share
    world.lowered = nil
    // Also while the sign stands still, or the world would go to the night by itself.
    if hasNight || down > 0, real.altitude > -16 {
      // Slowly while there is much colour in the sky.
      let low = min(real.altitude, 4)
      let altitude = down < 0.3 ? real.altitude + (low - real.altitude) * pow(down / 0.3, 0.8) : low - (low + 16) * pow((down - 0.3) / 0.7, 1.15)
      world.lowered = (altitude, real.azimuth + (330 - real.azimuth) * Double(Move.ease(down, 0...0.9)))
    }
    var frame = world.frame(game, step: step, sun: real, shape: shape, shot: .ledge)
    guard down > 0, down < 1, real.altitude > 15 else { return frame }
    // The nearest lamps are lit first.
    let ledge = Footing(frame.ledge)
    for batch in frame.batches.indices where frame.batches[batch].of != .car {
      for index in frame.batches[batch].instances.indices where frame.batches[batch].instances[index].look.y > 0.01 {
        let along = ledge.at(frame.batches[batch].instances[index]).z
        guard along > 0 else { continue }
        let lit = max(0, min(1, (Float(down * Outlook.nightLasts) - 0.3 - along / 700) / 0.04))
        frame.batches[batch].instances[index].look.y *= lit
        frame.batches[batch].instances[index].colour *= SIMD4(SIMD3(repeating: 0.25 + 0.75 * lit), 1)
      }
    }
    return frame
  }
}

/// The ledge the car is on, to know what is on it.
private struct Footing {
  static let (deep, wide) = (Float(Ledge.deep + Ledge.behind), Float(Ledge.wide))
  let edge: Transform
  init(_ edge: Transform) { self.edge = edge }

  /// To the right, up and ahead from the middle of its edge.
  func at(_ one: Instance) -> SIMD3<Float> {
    let from = one.transform.w.xyz - edge.w.xyz
    return [from.dot(edge.x.xyz), from.dot(edge.y.xyz), from.dot(edge.z.xyz)]
  }

  /// From what only turns and moves.
  var inside: Transform {
    let (x, y, z, w) = (edge.x.xyz, edge.y.xyz, edge.z.xyz, edge.w.xyz)
    return Transform([x.x, y.x, z.x, 0], [x.y, y.y, z.y, 0], [x.z, y.z, z.z, 0], [-x.dot(w), -y.dot(w), -z.dot(w), 1])
  }

  func isUnder(_ batch: Batch, _ one: Instance) -> Bool {
    guard batch.of == .ledge else { return false }
    let along = at(one).z
    // As far as it goes on under the pictures.
    return along > -Self.deep && along < Float(Ledge.ahead)
  }

  /// The road the car came on.
  func isBehind(_ one: Instance) -> Bool {
    let at = at(one)
    return at.z <= -Self.deep && at.z > -70 && abs(at.x) < 14 && at.y > -60
  }
}

/// How far one place has become another, and what there is then. Seconds are counted from the touch.
private struct Opening {
  let from: Frame
  let to: Frame
  let area: Area
  let time: Float
  private let (last, now): (Footing, Footing)
  /// From where the car stood to the same place on the other ledge.
  private let across: Transform

  /// The nearest metres are not in a picture, since they are built when the player is there.
  private static let built: Float = 48
  /// How much of the ledge is one block.
  private static let (rows, columns) = (8, 22)
  private static let size = SIMD2(Footing.wide / Float(columns), Footing.deep / Float(rows))
  private static let snow: SIMD3<Float> = [0.86, 0.92, 1]

  init(from: Frame, to: Frame, area: Area, time: Float) {
    (self.from, self.to, self.area, self.time) = (from, to, area, time)
    (last, now) = (Footing(from.ledge), Footing(to.ledge))
    across = now.edge * last.inside
  }

  private static func ease(_ share: Float) -> Float { Move.ease(Double(share), 0...1) }

  /// How much the picture has come to the eye.
  var come: Float { Self.ease(time / 0.4) }
  /// It grows until it is outside the page.
  var window: Area {
    guard come < 1 else { return .all }
    return Area(low: area.low + (SIMD2(-0.1, -0.09) - area.low) * come, high: area.high + (SIMD2(1.1, 1.09) - area.high) * come)
  }
  /// How wide the wood around it is, in shares of the least of the two sides of the page.
  var edge: Float { 0.033 * (1 + 1.2 * come) * Self.ease(time / 0.08) }

  private func sorted(_ frame: Frame, _ isWanted: (Batch, Instance) -> Instance?) -> [Batch] {
    frame.batches.compactMap { batch in
      var some = batch
      some.instances = batch.instances.compactMap { isWanted(batch, $0) }
      return some.instances.isEmpty ? nil : some
    }
  }

  // MARK: The old place

  /// All of it but the ledge and the car.
  var old: [Batch] {
    sorted(from) { batch, one in batch.of == .car || last.isUnder(batch, one) || last.isBehind(one) ? nil : one }
  }
  var stood: [Batch] {
    sorted(from) { batch, one in batch.of == .car || last.isUnder(batch, one) || last.isBehind(one) ? one : nil }
  }

  // MARK: The new place

  /// The far of it is in the picture, and the near comes up from below, the furthest first.
  var land: [Batch] {
    sorted(to) { batch, one in
      guard batch.of != .car, !now.isUnder(batch, one), !now.isBehind(one) else { return nil }
      let along = now.at(one).z
      if batch.of == .floor || along > Self.built { return one }
      // What stands together goes together.
      let row = (along / 9).rounded() * 9
      let share = (time - 0.16 - 0.27 * (1 - max(0, min(1, row / Self.built)))) / 0.24
      return share > 0 ? Self.lifted(one, -34 * (1 - Outlook.settle(share, 0.7))) : nil
    }
  }

  private static func lifted(_ one: Instance, _ up: Float) -> Instance {
    var one = one
    one.transform.w.y += up
    return one
  }

  // MARK: The ledge and the car

  /// When a block there goes. The first are at the edge, and the last lie still when it is over.
  private static func start(_ x: Float, _ behind: Float) -> Float { min(0.42 + 0.024 * hypot(x * 0.55, behind), Float(Outlook.lasts) - 0.27) }

  /// The car is lifted by the blocks when they come to it, and lands on its springs.
  private var hop: Float {
    let (since, air, high) = (time - Self.start(0, 3.1) - 0.05, Float(0.26), Float(0.3))
    if since < 0 { return 0 }
    if since < air { return 4 * high * since / air * (1 - since / air) }
    let left = since - air
    // It is still before the last of the ledge is.
    return -high * 0.32 * exp(-9 * left) * sin(19 * left) * max(0, 1 - left / (Float(Outlook.lasts) - Self.start(0, 3.1) - 0.05 - air))
  }

  /// What the car stands on and the car, in the light on its way from one place to the other.
  var near: Frame {
    var near = light(Self.ease((time - 0.08) / 0.42))
    near.batches = sorted(to) { batch, one in batch.of == .car ? Self.lifted(one, hop) : nil } + blocks
    // Under the page, and so it can change at once.
    let isDone = time > Self.start(0, Footing.deep) + 0.1
    near.batches += isDone ? sorted(to) { batch, one in batch.of != .car && now.isBehind(one) ? one : nil } : sorted(from) { batch, one in batch.of != .car && last.isBehind(one) ? moved(one) : nil }
    return near
  }

  private func moved(_ one: Instance) -> Instance {
    var one = one
    one.transform = across * one.transform
    return one
  }

  private var blocks: [Batch] {
    var boxes: [Instance] = []
    /// `at` is the middle of its top.
    func box(_ at: SIMD3<Float>, _ size: SIMD3<Float>, as one: Instance, pitch: Float = 0, roll: Float = 0) {
      var one = one
      one.transform = now.edge * Transform(at: at - [0, size.y / 2, 0], pitch: pitch, roll: roll, scale: size)
      boxes.append(one)
    }
    // Which block each thing on it lies on.
    func place(_ at: SIMD3<Float>) -> Int {
      let column = max(0, min(Self.columns - 1, Int(((at.x + Footing.wide / 2) / Self.size.x).rounded(.down))))
      return max(0, min(Self.rows - 1, Int((-at.z / Self.size.y).rounded(.down)))) * Self.columns + column
    }
    func isSlab(_ one: Instance) -> Bool { one.transform.x.xyz.length > Footing.wide - 1 }
    var (sunk, lift) = ([Float](), [Float]())
    // The thin one is what its top is made of.
    func slabs(_ frame: Frame, _ ground: Footing) -> [Instance] {
      sorted(frame) { batch, one in ground.isUnder(batch, one) && isSlab(one) ? one : nil }.flatMap(\.instances)
        .sorted { $0.transform.y.xyz.length < $1.transform.y.xyz.length }
    }
    let (old, new) = (slabs(from, last), slabs(to, now))
    for row in 0..<Self.rows {
      for column in 0..<Self.columns {
        let (x, z) = ((Float(column) + 0.5) * Self.size.x - Footing.wide / 2, -(Float(row) + 0.5) * Self.size.y)
        let begins = time - Self.start(x, -z)
        let (down, up) = (max(0, min(1, begins / 0.09)), max(0, min(1, (begins - 0.08) / 0.18)))
        let y = up > 0 ? -2.2 * (1 - Outlook.settle(up, 1.6)) : -2.2 * down * down
        sunk.append(up > 0 ? .infinity : y)
        lift.append(up > 0 ? y : .infinity)
        let slab = up > 0 ? new : old
        // There is no ledge where the car still rolls towards it.
        guard let thin = slab.first, let deep = slab.dropFirst().first else { continue }
        box([x, y + 0.03, z], [Self.size.x, 0.16, Self.size.y], as: thin)
        box([x, y - 0.13, z], [Self.size.x, 2.7, Self.size.y], as: deep)
      }
    }
    // What went on under the pictures, and beside the ledge, falls out of the page before the blocks go.
    let dropped = -16 * pow(max(0, time - 0.12) / 0.24, 2)
    for (index, slab) in old.enumerated() {
      let front = last.at(slab).z + slab.transform.z.xyz.length / 2
      if front > 0.5, time < 0.36 { box([0, dropped + (index == 0 ? 0.03 : -0.13), front / 2], [Footing.wide, index == 0 ? 0.16 : 2.7, front], as: slab) }
    }
    // Under them all, so that nothing is seen through where one is on its way.
    if let slab = (time > 0.6 ? new : old).dropFirst().first { box([0, -2.5, -Footing.deep / 2], [Footing.wide - 0.4, 20, Footing.deep - 0.3], as: slab) }
    if to.place == .peaks, to.rain > 0.3 {
      var random = SeededRandom(state: 70)
      for _ in 0..<70 {
        let some = (0..<4).map { _ in Float.random(in: 0...1, using: &random) }
        let share = (time - 0.3 - 0.34 * some[0]) / 0.2
        guard share > 0, share < 1 else { continue }
        let (x, z, size) = ((some[1] - 0.5) * 3, -3.1 + (some[2] - 0.5) * 4.6, 0.07 + 0.08 * some[3])
        let floor: Float = abs(x) < 0.8 && abs(z + 3.1) < 1.6 ? 1.6 : 0.05
        box([x, floor + 5 * (1 - share), z], SIMD3(repeating: size), as: Instance(Transform(), grey: 1, colour: Self.snow), pitch: 9 * share, roll: 5 * share)
      }
    }
    func laid(_ frame: Frame, _ ground: Footing, _ lifts: [Float], ahead: Float, _ turned: (Instance) -> Instance) -> [Batch] {
      sorted(frame) { batch, one in
        guard ground.isUnder(batch, one), !isSlab(one) else { return nil }
        let at = ground.at(one)
        // What is beside it falls with what is ahead, and comes with the nearest blocks.
        let up = at.z > 0.35 || ahead < .infinity && abs(at.x) > Footing.wide / 2 ? ahead : lifts[place(at)]
        return up < .infinity ? Self.lifted(turned(one), up) : nil
      }
    }
    return [Batch(mesh: 0, instances: boxes)] + laid(from, last, sunk, ahead: time < 0.36 ? dropped : .infinity, moved) + laid(to, now, lift, ahead: .infinity) { $0 }
  }

  /// As the sun goes from one place to the other.
  private func light(_ share: Float) -> Frame {
    var one = to
    func mix(_ from: SIMD3<Float>, _ to: SIMD3<Float>) -> SIMD3<Float> { from + (to - from) * share }
    func mix(_ from: Float, _ to: Float) -> Float { from + (to - from) * share }
    (one.light.sun, one.light.ambient) = (mix(from.light.sun, to.light.sun), mix(from.light.ambient, to.light.ambient))
    (one.light.zenith, one.light.horizon) = (mix(from.light.zenith, to.light.zenith), mix(from.light.horizon, to.light.horizon))
    one.sun = mix((across * SIMD4(from.sun, 0)).xyz, to.sun).normalized
    one.water = from.water + (to.water - from.water) * share
    one.earth = mix(from.earth, to.earth)
    (one.haze, one.rain, one.dark) = (mix(from.haze, to.haze), mix(from.rain, to.rain), mix(from.dark, to.dark))
    one.sight = from.sight + (to.sight - from.sight) * share
    one.clouds = from.clouds + (to.clouds - from.clouds) * share
    one.fog = from.fog + (to.fog - from.fog) * share
    return one
  }
}

/// A picture that hangs in front of the eye. Without what holds it, it tips away from the car about its lower edge and falls.
private struct Hung {
  /// Behind the car, and in front of the land.
  private static let (away, thick): (Float, Float) = (13.5, 0.5)
  private static let (wood, lip) = (SIMD3<Float>(hex: 0x926C4C), SIMD3<Float>(hex: 0x523A2C))
  let area: Area
  let since: Float
  /// How far over its place it is, in heights of the page.
  let up: Float

  init(_ area: Area, since: Float = 0, up: Float = 0) { (self.area, self.since, self.up) = (area, since, up) }

  private static func place(_ at: SIMD2<Float>, before camera: Camera, away: Float = away) -> SIMD3<Float> {
    let (x, y) = ((at.x * 2 - 1) * camera.half.x, (1 - at.y * 2) * camera.half.y)
    return camera.eye + (camera.forward + camera.right * x + camera.up * y) * away
  }

  private static func box(_ middle: SIMD3<Float>, _ right: SIMD3<Float>, _ up: SIMD3<Float>, _ out: SIMD3<Float>) -> Transform {
    Transform(SIMD4(right, 0), SIMD4(up, 0), SIMD4(out, 0), SIMD4(middle, 1))
  }

  func board(before camera: Camera) -> (wood: Instance, board: Board)? {
    let (tip, fallen) = (min(1.45, 26 * since * since), 75 * since * since)
    guard fallen < 40, up < 1 else { return nil }
    let size = area.size * camera.half * 2 * Self.away
    let (raised, out) = (camera.up * cos(tip) + camera.forward * sin(tip), camera.up * sin(tip) - camera.forward * cos(tip))
    let foot = Self.place([area.middle.x, area.high.y - up * Outlook.foot], before: camera) - SIMD3(0, fallen, 0)
    let middle = foot + raised * (size.y / 2)
    let (right, high) = (camera.right * size.x, raised * size.y)
    let wood = Instance(Self.box(middle - out * (Self.thick / 2 + 0.01), right, high, out * Self.thick), grey: 1, colour: Self.wood, castsShadow: false)
    return (wood, Board(transform: Self.box(middle, right, high, out), picture: area, shade: 1 - 0.45 * sin(tip)))
  }

  /// The front of the board that comes to the eye: wood around the picture, with a dark lip.
  static func frame(around window: Area, _ edge: Float, before camera: Camera) -> [Instance] {
    // As wide on all sides.
    let least = min(camera.half.x, camera.half.y)
    return [(wide: edge, colour: wood, back: Float(0.02)), (edge * 0.3, lip, 0)].map { band in
      let wide = band.wide * least / camera.half
      let (low, high, away) = (window.low - wide, window.high + wide, away - 0.5 + band.back)
      let size = (high - low) * camera.half * 2 * away
      let middle = place((low + high) / 2, before: camera, away: away)
      // Its middle is not seen, since the place is in front of it.
      return Instance(box(middle, camera.right * size.x, camera.up * size.y, camera.forward * 0.01), grey: 1, colour: band.colour, castsShadow: false)
    }
  }
}

extension World {
  fileprivate mutating func follow(_ other: World) { (isStill, isEdged, hour) = (other.isStill, other.isEdged, other.hour) }
}
