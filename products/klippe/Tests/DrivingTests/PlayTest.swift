import Foundation
import Testing

@testable import Driving

private let environment = ProcessInfo.processInfo.environment

/// What is written down: one line for each jump and one for each run, with tabs between.
private struct Log: Sendable {
  var jumps: [String] = []
  var runs: [String] = []
}

/// One try to get from a platform to the next.
private struct Try {
  /// Before the jump, so that it can be done again.
  let game: Game
  let player: Player
  var from: Box { game.track.platforms[player.path[player.index]] }
  var to: Int { player.path[min(player.index + 1, player.path.count - 1)] }
}

private enum End: String { case landed, fell, none }

/// The same moment once more, without some of what went wrong, until the car is on the road again behind `goal`. What is
/// `forced` is only the first jump, and the next ones are as good as they get.
private func again(
  _ one: Try, to goal: Double, without: Player.Without = [], forced: (before: Double, aside: Double)? = nil, isStill: Bool = false
) -> Bool {
  var (game, player) = (one.game, one.player)
  (player.without, player.forced) = (without, forced)
  if isStill { game.track.winds = game.track.winds.map { _ in 0 } }
  let (falls, edge) = (game.tally.falls, one.from.end)
  for _ in 0..<900 {
    game.advance(by: 1.0 / 60, input: player.input(for: game))
    if game.tally.falls > falls || game.status == .over { return false }
    if forced != nil, game.isOnPlatform, game.car.z > edge { (player.forced, player.without) = (nil, .all) }
    if game.status == .finished || (game.isOnPlatform && game.car.z > goal) { return true }
  }
  return false
}

/// Whether any jump gets there from this moment, when nothing goes wrong.
private func canBeDone(_ one: Try, to goal: Double) -> Bool {
  if again(one, to: goal, without: .all) { return true }
  let half = one.game.track.platforms[one.to].size.x / 2
  for aside in [0, -0.7 * half, 0.7 * half] {
    for before in stride(from: -1.5, through: 13, by: 0.5) where again(one, to: goal, forced: (before, aside)) { return true }
  }
  return false
}

private func tenth(_ value: Double) -> String { String(format: "%.1f", value) }

private struct Setup: Sendable {
  var name = "main"
  var buying = Buying.sensible
  var carrying: [Change: Int] = [:]
  var human = 1.0
  var isLoose = false
  var greed = 1.0 / 3
  var daring = 0.25
  /// Whether falls are looked into, which takes time.
  var isDetailed = true
  var usesItems = false
  var isEndless = false
  var car: String?
}

private func play(_ level: Player.Level, _ setup: Setup, seed: UInt64) -> Log {
  var log = Log()
  var run = Run(seed: seed)
  if !setup.carrying.isEmpty || setup.car != nil { run = with(setup.carrying, run, car: setup.car) }
  var random = SeededRandom(state: seed ^ 0xCAFE)
  let daytime = Daytime.allCases.randomElement(using: &random)!
  var extra: [String] = []
  var player = Player(level, human: setup.human, seed: random.next())
  (player.greed, player.daring, player.isLoose) = (setup.greed, setup.daring, setup.isLoose)
  var (falls, bought): ([Int], [String]) = ([], [])
  var (seconds, earned, spent, poor, fallsAtFirst) = (0.0, 0, 0, 0, 0)
  var (longest, passed, taken) = (0.0, 0, 0)
  var firstFall = -1.0
  var (finishedNuts, finishedTime, finishedBoosts) = (0, 0.0, 0)
  var wanted: Int?

  while run.stage == .ready {
    run.choose(.go)
    let plan = run.plan
    var game = run.game(at: daytime)
    player.start()
    var clock = 0.0
    var one: Try?
    /// The jump before, when it was landed.
    var last: Try?
    var lastFall = -1.0
    var row = 0
    var decided = 0.0
    var isUp = false
    var crossing: (x: Double, z: Double)?
    var jumped: Double?
    /// Off the side, long before the edge.
    var isOff = false

    func note(_ end: End, _ one: Try) {
      let track = one.game.track
      let (from, to) = (one.from, track.platforms[one.to])
      let entry = track.nextChoice.flatMap { choice -> String? in
        guard choice.approach == one.player.path[one.player.index] else { return nil }
        guard one.to == choice.middlePlatform else { return "side" }
        return choice.isEscape ? "escape" : to.top > from.top + 1 ? "high" : to.size.x < 2 ? "slim" : "far"
      }
      let way = Array(zip(track.choices, track.ways)).last.map { $0[$1] }
      let type = way.map { $0.weather?.contains(.windy) == true ? "windy" : $0.roadType.rawValue } ?? "road"
      let road = type == "road" ? (plan.trait?.roadType ?? .road).rawValue : type
      let isAfterBend = track.bends.contains { $0.end < from.end && $0.end > from.end - 20 }
      var (shape, cause, isPossible) = ("", "", "1")
      if end == .fell {
        shape =
          if isOff { "off" } else if one.player.isMissing, one.player.human > 0 { "missed" } else if jumped == nil { "late" } else if let crossing {
            crossing.z < to.start ? "short" : crossing.z > to.end ? "past" : "side"
          } else { "short" }
        if setup.isDetailed {
          // Off the side of a platform it was the landing that went wrong.
          let (tried, goal) = isOff ? (last ?? one, from.end - 1) : (one, from.end)
          // What it would have been saved by, each alone.
          if again(tried, to: goal, without: .mistimed) { cause += "T" }
          if again(tried, to: goal, without: .aside) { cause += "S" }
          if again(tried, to: goal, isStill: true) { cause += "W" }
          if again(tried, to: goal, without: .unknown) { cause += "K" }
          if again(tried, to: goal, without: .all) { cause += "A" }
          if again(tried, to: goal) { cause += "!" }
          isPossible = canBeDone(tried, to: goal) ? "1" : last.map { canBeDone($0, to: goal) } == true ? "before" : "0"
        }
      }
      let place: [String] = [
        setup.name, level.name, "\(seed)", "\(run.number)", plan.biome.rawValue, track.weather.parts.map { $0.title(in: .canyon) }.joined(separator: "+"),
        track.phenomena.map(\.rawValue).sorted().first ?? "-", track.daytime.rawValue, plan.trait?.rawValue ?? "-", plan.burden?.rawValue ?? "-", road, entry ?? "-",
      ]
      let jump: [String] = [
        tenth(abs(one.game.wind)), tenth(to.size.x), tenth(to.start - from.end), tenth(to.top - from.top), isAfterBend ? "1" : "0",
        "\(Int(100 * edgeSpeed / one.game.topSpeed))", "\(one.game.parts)", "\(row)", tenth(clock), tenth(lastFall < 0 ? -1 : clock - lastFall),
        run.changes.map(\.rawValue).sorted().joined(separator: ","),
      ]
      let result: [String] = [
        end.rawValue, shape, cause, isPossible,
        Player.situation(one.game).map { one.player.isKnown($0) ? $0 : "\($0)?" } ?? "-", tenth(from.end), "\(plan.seed)",
        track.ways.map { "\("\($0)".prefix(1))" }.joined(), tenth(jumped ?? -9), tenth(to.size.z),
        track.phrases[one.to]?.rawValue ?? "-", track.aside.contains(one.to) ? "1" : "0",
      ]
      log.jumps.append((place + jump + result).joined(separator: "\t"))
      if end == .fell {
        row += 1
        lastFall = clock
        if run.number == 1, clock < 20 { fallsAtFirst += 1 }
        if firstFall < 0 { firstFall = seconds + clock }
      } else {
        row = 0
      }
    }

    var edgeSpeed = 0.0
    while !game.isStopped {
      let before = game
      if game.status == .driving, game.isOnPlatform, one == nil, player.isOn(game) {
        let now = Try(game: game, player: player)
        if now.from.end - game.car.z < 15, player.index + 1 < player.path.count { one = now }
      }
      let input = player.input(for: game)
      game.advance(by: 1.0 / 60, input: input)
      if let from = environment["DEBUGZ"].flatMap(Double.init), run.number == Int(environment["DEBUGN"]!)!, game.car.z > from, game.car.z < from + 75 {
        print("DBG", game.isOnPlatform, tenth(game.speed), tenth(game.car.x), tenth(game.car.y), tenth(game.car.z), "aim", tenth(game.aim), "moved", input.moved ?? 0, input.jump, "i", player.index, player.path.count > player.index + 1 ? game.track.platforms[player.path[player.index]].end : 0, player.isMissing, game.tally.falls)
      }
      clock += 1.0 / 60
      let hasFallen = game.tally.falls > before.tally.falls
      if one == nil, before.isOnPlatform, !game.isOnPlatform || hasFallen, game.status == .driving {
        // Off the side long before the edge.
        isOff = true
        one = Try(game: before, player: player)
      }
      if let now = one {
        let to = now.game.track.platforms[now.to]
        if !isUp, !game.isOnPlatform { (isUp, edgeSpeed) = (true, game.speed) }
        if jumped == nil, game.climb > 5, before.climb <= 0 { jumped = now.from.end - before.car.z }
        if isUp, before.car.y >= to.top, game.car.y < to.top { crossing = (game.car.x, game.car.z) }
        let end: End = hasFallen ? .fell : isUp && game.isOnPlatform ? .landed : .none
        if end != .none {
          if !(end == .landed && game.car.z < now.from.end) { note(end, now) }
          last = end == .landed && !isOff ? now : nil
          (one, isUp, crossing, jumped, isOff) = (nil, false, nil, nil, false)
        }
      }
      // To choose a way, to go for a `×` or to take a bend on its inside is a decision. A plain jump is not.
      let isDeciding = game.track.ways.count > before.track.ways.count || game.track.curvature(at: game.car.z) != 0
        || game.track.pickups.contains { $0.kind == .times && $0.toll == 0 && $0.place.z > before.car.z && $0.place.z <= game.car.z }
      if isDeciding || game.status != .driving { decided = 0 } else { decided += 1.0 / 60 }
      longest = max(longest, decided)
    }
    let there = game.track.pickups.enumerated().filter { $1.kind == .times && $1.toll <= game.level(.toll) && $1.place.z < game.car.z }
    taken += there.count { game.taken.contains($0.offset) }
    passed += there.count
    seconds += clock
    let y = game.tally
    if game.status == .finished { (finishedNuts, finishedTime, finishedBoosts) = (finishedNuts + y.nuts, finishedTime + clock, finishedBoosts + y.boosts) }
    run.end(game)
    extra.append([run.pay(for: run.plan), run.collected(in: game), Int(y.times * 100), y.falls, y.found, y.boosts, y.fastBoosts, game.track.spot == nil ? 0 : 1, game.track.pickups.contains { $0.kind == .oldCar } ? 1 : 0, y.skips, y.mended, Int(clock), game.status == .finished ? 1 : 0, run.parts, run.nuts].map(String.init).joined(separator: ":"))
    falls.append(game.tally.falls)
    if game.status == .finished { earned += run.pay.reduce(0) { $0 + $1.nuts } }
    if setup.isEndless, run.stage == .won { run.choose(.endless) }
    guard run.stage == .workshop, falls.count < 40 else { break }
    let had = run.nuts
    for change in shop(&run, setup.buying) { bought.append("\(run.number):\(change)") }
    spent += had - run.nuts
    if had < 6 { poor += 1 }
    if setup.usesItems {
      let ways = run.options.filter { option in
        switch option {
        case .copy, .swap: run.canChoose(option)
        default: false
        }
      }
      if let way = ways.randomElement(using: &random) { run.choose(way); bought.append("\(run.number):tool") }
    }
    run.choose(.tracks)
    if setup.usesItems {
      while let way = run.options.filter({ if case .putUp(let item, _) = $0 { !run.plans.contains { $0.notices.contains(item) } } else { false } }).randomElement(using: &random) {
        run.choose(way)
        bought.append("\(run.number):\(way)")
        if case .putUp(_, let index) = way { wanted = index }
      }
    }
    run.choose(.track(wanted ?? Int.random(in: run.plans.indices, using: &random)))
    wanted = nil
  }
  let isWon = run.stage == .won
  let line: [String] = [
    setup.name, level.name, "\(seed)", isWon ? "1" : "0", "\(falls.count - (isWon ? 0 : 1))", tenth(seconds),
    falls.map(String.init).joined(separator: ","), "\(earned)", "\(spent)", "\(run.nuts)", "\(poor)", bought.joined(separator: ","),
    tenth(longest), "\(taken)", "\(passed)", "\(fallsAtFirst)", tenth(firstFall),
    extra.joined(separator: ","), run.owned.map { "\($0.rawValue):\(run.level($0))" }.joined(separator: ","),
    "\(finishedNuts)", tenth(finishedTime), "\(finishedBoosts)",
  ]
  log.runs.append(line.joined(separator: "\t"))
  return log
}

/// What it does in the workshop, and what it bought.
private func shop(_ run: inout Run, _ buying: Buying) -> [String] {
  var bought: [String] = []
  func buy() {
    while let one = useful.first(where: { run.canChoose(.buy($0)) }) {
      run.choose(.buy(one))
      bought.append(one.rawValue)
    }
  }
  if buying == .sensible || buying == .spends { buy() }
  while buying == .spends {
    if let one = run.offers.first(where: { !$0.isLoss && $0 != .monsoon && run.replaced(by: $0) == nil && run.canChoose(.buy($0)) }) {
      run.choose(.buy(one))
      bought.append(one.rawValue)
    } else if run.nuts >= run.price(.newOffers) + 6 {
      run.choose(.newOffers)
      bought.append("newOffers")
      buy()
    } else {
      break
    }
  }
  return bought
}

/// Whole runs, written to the directory in `PLAYTEST`. `SEEDS=1-250` is which runs, and `LEVEL` only one of the three.
/// `SET` is `main`, or words with `/` between: `kind` and `harsh` for less and more human players, `loose`, `perfect`, a
/// way to buy, `hard` or `soft` for always or never into a hard way, `greedy` or `never` for the `×`, `quick` without the
/// causes, and changes from the start as in `MEASURE`, after a `+`: `repairs/quick/+springs:1`.
@Test(.enabled(if: environment["PLAYTEST"] != nil))
func playTest() async throws {
  let name = environment["SET"] ?? "main"
  var setup = Setup(name: name)
  for word in name.split(separator: "/") {
    switch word {
    case "kind", "perfect": setup.human = 0
    case "harsh": setup.human = 2
    case "loose": setup.isLoose = true
    case "hard": setup.daring = 1
    case "soft": setup.daring = 0
    case "greedy": setup.greed = 1
    case "never": setup.greed = 0
    case "quick": setup.isDetailed = false
    case _ where word.hasPrefix("car-"): setup.car = String(word.dropFirst(4))
    case "items": setup.usesItems = true
    case "endless": setup.isEndless = true
    default:
      if let buying = Buying.allCases.first(where: { "\($0)" == word }) { setup.buying = buying }
      if word.hasPrefix("+") { setup.carrying = changes(in: String(word.dropFirst())) }
    }
  }
  let seeds = (environment["SEEDS"] ?? "1-100").split(separator: "-").map { UInt64($0)! }
  let made = setup
  var log = Log()
  for level in name.contains("perfect") ? [.perfect] : Player.Level.all where environment["LEVEL"].map({ $0 == level.name }) ?? true {
    for one in await inParallel(Int(seeds[1] - seeds[0] + 1), { play(level, made, seed: $0 + seeds[0] - 1) }) {
      log.jumps += one.jumps
      log.runs += one.runs
    }
  }
  let directory = URL(filePath: environment["PLAYTEST"]!)
  let file = "\(name.replacing("/", with: "_"))-\(environment["LEVEL"] ?? "")\(seeds[0])"
  try log.jumps.joined(separator: "\n").write(to: directory.appending(path: "\(file).jumps.tsv"), atomically: true, encoding: .utf8)
  try log.runs.joined(separator: "\n").write(to: directory.appending(path: "\(file).runs.tsv"), atomically: true, encoding: .utf8)
}
