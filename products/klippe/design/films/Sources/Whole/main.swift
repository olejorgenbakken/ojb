import Driving
import Foundation
import Shapes
import Sky
import World

// whole <scene> <folder>; W H FINE EVERY FROM TO in the environment
let args = CommandLine.arguments
let env = ProcessInfo.processInfo.environment
func num(_ k: String, _ f: Double) -> Double { env[k].flatMap(Double.init) ?? f }
let (scene, folder) = (args[1], args[2])
let (wide, high) = (Int(num("W", 780)), Int(num("H", 1688)))
let fine = Int(num("FINE", 2))
let step = 1.0 / 60
let size = SIMD2<Float>(390, 844)
let shape = size.x / size.y
let page = Outlook.Page(size: size, top: 59)
var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
(sun.altitude, sun.azimuth) = (num("ALT", 28), num("AZ", 150))
let daytime = Daytime(altitude: sun.altitude, azimuth: sun.azimuth)
try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)

var run = Run(seed: 1)
var game = Game(track: Track(seed: 1))
var world = World(track: game.track)
var orbit = Orbit(), counter = Counter(), crossing = Crossing()
var outlook: Outlook?
var isAtFront = false, isWaiting = false, thumbs = false
var time = 0.0, count = 0, picture: Painter.Page?
var opened = 0.0
var stage = ""
var bought: (change: Change, at: Double, index: Int)?
var ui: [[String: Any]] = [], signs: [String: String] = [:]
var isDrawing = env["DRY"] == nil
var stand = Stand(size: size)
var last: Alloy.Shine?
var spends: (from: Int, at: Double)?

func hex(_ c: SIMD3<Float>) -> String {
  "#" + (0..<3).map { i in let v = max(0, min(1, c[i])); let s = v <= 0.0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - 0.055; return String(format: "%02x", Int(s * 255 + 0.5)) }.joined()
}
func d(_ shapes: [[SIMD2<Float>]], _ share: Float = 1) -> String {
  shapes.map { "M" + $0.map { String(format: "%.2f %.2f", $0.x * 100 * share, -$0.y * 100 * share) }.joined(separator: "L") + "Z" }.joined()
}
@MainActor func svg(_ look: Signs.Look, _ shapes: [[SIMD2<Float>]], _ metal: Alloy? = nil) -> String {
  let share = look == .guide ? 1.3 : look == .warning ? 1.38 : 1.0
  var out = "<svg viewBox='\(-50 * share) -50 \(100 * share) 100' data-share='\(share)' style='overflow:visible;display:block'>"
  if let metal, let shine = last {
    let board = AlloyBoard(metal), night = Daytime(altitude: sun.altitude, azimuth: sun.azimuth) == .night
    let (rim, field) = board.shaded(in: shine, glow: (night ? 0.6 : 0.22) * (metal == .bronze ? 1.35 : 1))
    out += "<path d='\(d([board.outline]))' fill='none' stroke='#2C2440' stroke-width='3'/>"
    for f in rim { let c = hex(f.colour); out += "<path d='\(d([f.points]))' fill='\(c)' stroke='\(c)' stroke-width='.6'/>" }
    let id = "g\(metal.rawValue)"
    out += "<linearGradient id='\(id)' gradientUnits='userSpaceOnUse' x1='0' y1='-50' x2='0' y2='50'>" + field.enumerated().map { "<stop offset='\(Double($0) / Double(field.count - 1))' stop-color='\(hex($1))'/>" }.joined() + "</linearGradient>"
    out += "<path d='\(d([board.field]))' fill='url(#\(id))'/><path fill-rule='nonzero' d='\(d(shapes, board.share))' fill='\(hex(Signs.Look.metalInk))'/>"
  } else {
    out += "<path d='\(d([look.outline]))' fill='\(hex(look.edge))'/><path d='\(d([look.panel]))' fill='\(hex(look.board))'/><path d='\(d(shapes))' fill='\(hex(look.ink))'/>"
  }
  return out + "</svg>"
}
@MainActor func sign(_ change: Change, _ level: Int) -> String {
  let key = "\(change.rawValue)-\(level)"
  if signs[key] == nil { signs[key] = svg(Signs.Look(change), Pictures.shapes(of: change, level: level), Alloy(change, level: level)) }
  return key
}
@MainActor func sign(_ item: Item) -> String {
  let key = "item-\(item.rawValue)"; signs[key] = svg(Signs.Look(item), Pictures.shapes(of: item)); return key
}
@MainActor func facts(_ plan: Plan) -> [[String: String]] {
  var all: [[String: String]] = []
  func add(_ name: String, _ s: String) { signs["fact-" + name] = s; all.append(["name": name, "sign": "fact-" + name]) }
  if let t = plan.trait { add(t.title, svg([.road, .easy].contains(t.roadType) ? .guide : .warning, Pictures.shapes(of: t.roadType))) }
  for part in run.weather(of: plan).parts where ![.clear, .windy].contains(part) { add(part.title(in: plan.biome), svg(.warning, Pictures.shapes(of: part, in: plan.biome))) }
  if let b = plan.burden { add(b.title, svg(.loss, Pictures.shapes(of: b))) }
  for i in plan.notices.sorted(by: { $0.rawValue < $1.rawValue }) { add(i.title, svg(Signs.Look(i), Pictures.shapes(of: i))) }
  return all
}
@MainActor func shown() -> Game { var s = run.shown(on: game.track); if game.status != .driving { s.follow(game) }; return s }
@MainActor func shotNow() -> Shot {
  if isAtFront { return .edge }
  return switch run.stage { case .workshop: .workshop; case .won: .leap; case .over: .fall; case .tracks: .ledge; default: .driving }
}
func number(_ p: SIMD2<Float>) -> [Double] { [Double(p.x), Double(p.y)] }

@MainActor func state() -> [String: Any] {
  var s: [String: Any] = ["i": ui.count, "time": time, "page": stage, "t": time - opened, "night": world.isNight, "nuts": run.nuts]
  let shot = shotNow()
  switch shot {
  case .workshop:
    guard world.isSettled || true else { break }
    let isStill = world.isSettled && orbit.isAtRest
    if isStill {
      let a = world.around(shown(), on: Bench(view: orbit.view, stand: stand))
      s["size"] = Double(a.size)
      s["around"] = a.signs.map { one -> [String: Any] in
        ["sign": sign(one.change, run.level(one.change)), "at": number(one.at), "part": number(one.part), "seen": one.isSeen, "mark": "\(counter.mark(one.change, in: run))", "change": one.change.rawValue]
      }
    }
    s["edge"] = Double(stand.edge)
    s["goods"] = run.goods.map { good -> [String: Any] in
      guard let good else { return ["empty": true] }
      let p = run.price(of: good)
      let g = switch good { case .change(let c): sign(c, run.nextLevel(c)); case .tool(let i): sign(i); case .car: "car" }
      return ["sign": g, "price": p.nuts, "least": p.isLeast, "ring": counter.thing == .good(good)]
    }
    if let w = counter.words(in: run) { s["words"] = [w.title, w.kind ?? "", w.effect, w.note] }
    let deal = counter.deal(in: run)
    s["deal"] = ["kind": "\(deal.kind)", "words": deal.words, "price": deal.price ?? -1, "can": deal.option != nil, "least": deal.isLeast] as [String: Any]
    if let bought { s["bought"] = ["since": time - bought.at, "index": bought.index, "change": bought.change.rawValue, "sign": sign(bought.change, run.level(bought.change))] as [String: Any] }
    if let spends { s["spent"] = ["from": spends.from, "since": time - spends.at] as [String: Any] }
  case .ledge:
    s["open"] = crossing.track ?? -1
    s["moved"] = outlook?.time ?? 0
    s["shows"] = outlook?.open ?? -1
    s["goes"] = run.goesTo
    s["plans"] = run.plans.map { ["name": $0.biome.title, "facts": facts($0)] as [String: Any] }
    s["hand"] = crossing.hand(in: run).map { sign($0.item) }
  case .fall, .leap:
    s["code"] = run.code ?? ""
    s["reached"] = "\(run.number)/\(Run.tracks)"
    s["owned"] = run.owned.map { sign($0, run.level($0)) }
    s["record"] = [run.record.nuts, Int(run.record.jump)]
    s["times"] = run.record.times.formatted(.number.locale(Locale(identifier: "en")))
  case .driving:
    s["missing"] = isWaiting && !game.isArriving && !thumbs
    if let p = world.paying {
      s["paying"] = p
      let at = World.besideNuts(width: Double(size.x), height: Double(size.y)); s["beside"] = [at.x, at.y]
      let f = FloatingPointFormatStyle<Double>(locale: Locale(identifier: "en")).precision(.fractionLength(0...2))
      s["shares"] = game.shares.prefix(6).map { one -> [String: String] in
        switch one.gift { case .nuts(let n): ["sign": sign(one.change, game.level(one.change)), "number": "+\(n)", "nut": "1"]; case .times(let t): ["sign": sign(one.change, game.level(one.change)), "number": "+\(t.formatted(f))×"] }
      }
    }
  default: s["goes"] = run.goesTo
  }
  return s
}

@MainActor func tick(_ input: Input = Input()) throws {
  let was = stage
  if run.stage == .driving, !isAtFront {
    if isWaiting || game.isArriving && !thumbs { world.thumbs = (thumbs, thumbs); game.wait(by: step) } else {
      world.thumbs = nil
      if !game.isStopped { game.advance(by: step, input: input) }
      if game.isDone, game.status == .finished, world.paid == nil {
        let pay = run.pay(for: game)
        world.paid = (pay.filter { $0.reason != .times }.reduce(0) { $0 + $1.nuts }, pay.reduce(0) { $0 + $1.nuts })
      }
      if game.isDone, game.status != .finished || world.isPaid { run.end(game) }
    }
  }
  let shot = shotNow()
  let drawn = shot == .driving ? game : shown()
  var layers: [Layer]
  if shot == .ledge {
    var now = outlook ?? Outlook(home: Outlook.Place(shown(), in: world), places: run.plans.indices.map { let g = run.preview(of: $0, at: daytime); return Outlook.Place(g, in: World(track: g.track), pay: run.pay(for: run.plans[$0])) })
    outlook = nil
    now.home.game = shown(); now.follow(world)
    _ = now.advance(by: step, to: crossing.track)
    if picture == nil || isDrawing && now.open == nil && now.time == 0 && stage != "tracks" { picture = isDrawing ? Painter.draw(now.pictures(sun: sun, on: page), width: wide, height: high, fine: fine, picture: nil) : nil }
    layers = now.layers(step: step, sun: sun, on: page)
    outlook = now
  } else {
    outlook = nil
    var bench = Bench()
    if shot == .workshop {
      orbit.advance(by: step, isStill: false)
      bench = Bench(view: orbit.view, stand: stand, selected: counter.framed, isCarSelected: counter.thing == .car)
      if let w = counter.wanted { bench.wanted = run.shown(with: w, on: game.track) }
    }
    layers = [Layer(world.frame(drawn, step: step, sun: sun, shape: shape, shot: shot, bench: bench))]
  }
  last = layers.last!.frame.shine
  stage = "\(shot)"
  if stage != was { opened = time }
  let every = Int(num("EVERY", 2))
  if count % every == 0 {
    if time >= num("FROM", 0), time <= num("TO", 999) {
      let s = state()
      if isDrawing {
        let one = layers.count == 1
        var painter: Painter
        if one { painter = Painter(width: wide, height: high, fine: fine, frame: layers[0].frame, meshes: World.meshes); painter.paint() }
        else {
          let drawnPage = Painter.draw(layers, width: wide, height: high, fine: fine, picture: picture)
          painter = Painter(width: wide, height: high, fine: 1, frame: layers[0].frame, meshes: World.meshes); painter.take(drawnPage)
        }
        try painter.png().write(to: URL(fileURLWithPath: String(format: "%@/%04d.png", folder, ui.count)))
      }
      ui.append(s)
    }
  }
  (time, count) = (time + step, count + 1)
}
@MainActor func wait(_ seconds: Double, _ input: () -> Input = { Input() }) throws { for _ in 0..<Int(seconds * 60) { try tick(input()) } }
@MainActor func quiet(_ work: () throws -> Void) rethrows {
  let (d, u, c, t) = (isDrawing, ui, count, time); isDrawing = false; try work(); (isDrawing, ui, count, time, opened) = (d, u, c, t, t)
}
@MainActor func enter(_ next: Run) { run = next; game = run.game(at: daytime); world = World(track: game.track) }
@MainActor func finish() throws {
  var nut = "<svg viewBox='-53 -53 106 106' style='display:block'>"
  let faces = Nut.faces()
  for f in faces { nut += "<path d='\(d([f.points]))' fill='#30170 3' stroke='#301703' stroke-width='6'/>".replacingOccurrences(of: "#30170 3", with: "#301703") }
  for f in faces { let c = hex(f.colour); nut += "<path d='\(d([f.points]))' fill='\(c)' stroke='\(c)' stroke-width='1'/>" }
  signs["nut"] = nut + "</svg>"
  let all: [String: Any] = ["pause": World.pause(width: 390, height: 844), "frames": ui, "signs": signs]
  try JSONSerialization.data(withJSONObject: all, options: [.sortedKeys]).write(to: URL(fileURLWithPath: folder + "/ui.json"))
  print(scene, ui.count, "frames", String(format: "%.1f s", time))
}
@MainActor func drivesToEnd(_ change: Set<Change>, seed: UInt64) throws {
  enter(Run(seed: seed, trying: change)); run.choose(.go); game.stop()
}
func trying(_ text: String) -> Set<Change> { Set(text.split(separator: ",").map { Change(rawValue: String($0))! }) }

extension Run {
  /// As in the app.
  func shown(with wanted: Change? = nil, on track: Track) -> Game {
    guard let wanted else { return Game(track: track, changes: changes, levels: levels, parts: parts, model: model) }
    var levels = levels
    levels[wanted] = nextLevel(wanted)
    let lost = replaced(by: wanted)
    if let lost { levels[lost] = nil }
    return Game(track: track, changes: changes.filter { $0 != lost }.union([wanted]), levels: levels, parts: parts, model: model)
  }
}

switch scene {
case "seek":
  // Where within some seconds there is most of what a film of driving shows.
  for biome in Biome.allCases { for seed in UInt64(1)...40 {
    let track = Track(seed: seed, weather: .clear, daytime: daytime, trait: nil, biome: biome)
    var g = Game(track: track, changes: [.wings, .springs], levels: [.wings: 1, .springs: 2], parts: 3), pilot = Pilot(takingLeft: true)
    var log: [(t: Double, times: Double, nuts: Int, z: Double, bend: Double, up: Bool)] = [], t = 0.0
    while !g.isDone, t < 60 { g.advance(by: step, input: pilot.input(for: g)); t += step; log.append((t, g.tally.times, g.tally.earned, g.car.z, abs(g.track.curvature(at: g.car.z)), !g.isOnPlatform)) }
    guard g.status == .finished, g.tally.falls == 0 else { continue }
    var best = (0.0, "")
    for a in stride(from: 0, to: log.count - 420, by: 30) {
      let (x, y) = (log[a], log[a + 420]), slice = log[a...(a + 420)]
      let jumps = zip(slice, slice.dropFirst()).filter { !$0.up && $1.up }.count
      let bend = slice.map(\.bend).max()!
      let score = min(4, (y.times - x.times) * 2) + min(4, Double(y.nuts - x.nuts) / 4) + min(4, Double(jumps)) + min(3, bend * 300)
      if score > best.0 { best = (score, String(format: "t %.1f z %.0f times %.1f>%.1f nuts %d>%d jumps %d bend %.4f", x.t, x.z, x.times, y.times, x.nuts, y.nuts, jumps, bend)) }
    }
    print(biome, seed, String(format: "%.1f", best.0), best.1)
  } }
case "drive":
  let track = Track(seed: UInt64(num("SEED", 3)), weather: .clear, daytime: daytime, trait: nil, biome: Biome(rawValue: env["BIOME"] ?? "canyon")!)
  run.choose(.go)
  game = Game(track: track, changes: [.wings, .springs], levels: [.wings: 1, .springs: 2], parts: 3); world = World(track: track)
  var pilot = Pilot(takingLeft: true)
  try quiet { while time < num("AT", 5) { try tick(pilot.input(for: game)) } }
  try wait(num("LASTS", 7)) { pilot.input(for: game) }
  // Then it is steered off the road.
  var off = 0.0
  while game.tally.falls == 0, off < 4 { off += step; try tick(Input(steer: num("SIDE", 1), jump: false)) }
  pilot = Pilot(takingLeft: true)
  try wait(num("AFTER", 3)) { pilot.input(for: game) }
case "still":
  // One picture while driving, in a kind of weather, before a find, or in fog.
  let biome = Biome(rawValue: env["BIOME"] ?? "canyon")!
  func made(_ seed: Int) -> Track {
    Track(seed: UInt64(seed), weather: Weather(rawValue: UInt8(num("WEATHER", 0))), daytime: daytime, trait: nil, biome: biome, difficulty: env["FIND"] != nil ? 0.5 : 0, hasOldCar: env["FIND"] != nil)
  }
  func fits(_ track: Track) -> Bool {
    if env["FIND"] != nil { return track.pickups.contains { $0.kind == .oldCar } }
    if let wanted = env["FOG"] { return track.phenomena.contains(Phenomenon(rawValue: wanted)!) }
    return true
  }
  let seed = (Int(num("SEED", 1))..<400).first { fits(made($0)) }
  guard let seed else { print("none"); break }
  let track = made(seed), find = track.pickups.first { $0.kind == .oldCar }
  let goal = find.map { $0.place.z - num("BACK", 35) } ?? num("Z", 180)
  run.choose(.go)
  game = Game(track: track, changes: [.wings, .springs], levels: [.wings: 1, .springs: 2], parts: 3); world = World(track: track)
  var pilot = Pilot(takingLeft: true)
  var left = 0.0
  try quiet { while game.car.z < goal, left < 90 { try tick(pilot.input(for: game)); left += step } }
  print("still", biome, seed, game.car.z, game.status, track.phenomena, game.tally.falls)
  try wait(0.034) { pilot.input(for: game) }
case "run":
  // From the last seconds of a track, through the workshop and the choice, to the next road.
  enter(Run(seed: UInt64(num("SEED", 5)), trying: trying(env["ON"] ?? "springs,lamps,steering"))); run.choose(.go)
  var pilot = Pilot(takingLeft: true)
  try quiet {
    let end = num("BEFORE", 2)
    var probe = game, p = pilot, t = 0.0
    while !probe.isDone, t < 90 { probe.advance(by: step, input: p.input(for: probe)); t += step }
    print("ends", probe.status, t, "earned", probe.tally.earned, probe.tally.times, "falls", probe.tally.falls)
    var u = 0.0
    while u < t - end { try tick(pilot.input(for: game)); u += step }
  }
  while run.stage == .driving { try tick(pilot.input(for: game)) }
  print("workshop", ui.count, run.nuts, run.goods.map { $0.map { "\($0.title) \(run.price(of: $0).nuts)" } ?? "-" }, run.parts)
  try wait(2.6)
  let isBuying = env["BUY"].flatMap(Int.init) ?? run.goods.firstIndex { if case .change(let c)? = $0 { run.canChoose(.buy(c)) && run.level(c) == 0 } else { false } } ?? 0
  if case .change(let change)? = run.goods[isBuying] {
    print("part", ui.count, change, isBuying)
    counter.touch(.good(.change(change)), in: run)
    try wait(1.6)
    let nuts = run.nuts
    run.choose(.buy(change)); counter.clear()
    (bought, spends) = ((change, time, isBuying), (nuts, time))
    try wait(2.4)
  }
  print("tracks", ui.count)
  counter.clear(); run.choose(.tracks)
  print(run.plans.map { "\($0.biome) \(String(describing: $0.trait)) \($0.weather) pay \(run.pay(for: $0))" }, run.items)
  // The plates of the workshop leave, and the camera goes to the ledge.
  try wait(2.2)
  let (one, two) = (Int(num("ONE", 1)), Int(num("TWO", 0)))
  _ = crossing.touch(track: one, in: run); try wait(1.8)
  _ = crossing.touch(track: one, in: run); try wait(1.3)
  _ = crossing.touch(track: two, in: run); try wait(1.8)
  print("goes", ui.count)
  let there = outlook!.start()
  run.choose(.track(two)); (game, world) = (there.game, there.world); run.choose(.go)
  game.arrive(rolling: false); isWaiting = true
  while game.isArriving { try tick() }
  thumbs = true; try wait(0.35); isWaiting = false; pilot = Pilot(takingLeft: true)
  try wait(2.4) { pilot.input(for: game) }
case "front":
  enter(Run(seed: UInt64(num("SEED", 9)))); isAtFront = true
  try quiet { try wait(0.5) }
  try wait(1.4)
  isAtFront = false; run.choose(.go); game.arrive(rolling: false); isWaiting = true
  print("drive", ui.count)
  while game.isArriving { try tick() }
  try wait(0.9); thumbs = true; try wait(0.3); isWaiting = false
  var pilot = Pilot(takingLeft: true)
  try wait(3) { pilot.input(for: game) }
case "end":
  // Some tracks are driven to the end, and then it is steered off the road until there is nothing left.
  enter(Run(seed: UInt64(num("SEED", 9)), trying: trying(env["ON"] ?? "springs,lamps,steering,wings")))
  try quiet {
    while run.number < Int(num("TRACK", 4)) {
      run.choose(.go)
      var pilot = Pilot(takingLeft: true), t = 0.0
      while !game.isDone, t < 120 { game.advance(by: step, input: pilot.input(for: game)); t += step }
      run.end(game)
      guard run.stage == .workshop else { print("stopped", run.stage, run.number); break }
      if let c = run.offers.first(where: { run.canChoose(.buy($0)) && run.hasRoom(for: $0) }) { run.choose(.buy(c)) }
      run.choose(.tracks); run.choose(.track(0)); enter(run)
    }
    if run.stage == .ready { run.choose(.go) }
    var pilot = Pilot(takingLeft: true), t = 0.0
    while !game.isDone, t < 120 { game.advance(by: step, input: t > 14 ? Input(steer: 1, jump: false) : pilot.input(for: game)); _ = world.frame(game, step: step, sun: sun, shape: shape); t += step }
    run.end(game)
  }
  print("over", run.number, run.stage, run.owned, run.record)
  try wait(3)
default: print("?")
}
try finish()
