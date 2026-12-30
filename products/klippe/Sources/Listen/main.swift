import Driving
import Foundation
import Tones

// Plays each style into files, to listen to on any machine: the same drive for all of them, and then the
// single sounds after each other. It is not part of the app.
//
//   swift run -c release Listen out-directory [seed=8]

/// Everything that is played, one frame of the game after the other.
struct Recording {
  private let band: Band
  var cue = Cue()
  private var sides: [[Float]] = [[], []]
  /// When something happens, in seconds, and what.
  private(set) var notes: [(time: Double, text: String)] = []

  init(_ style: Style) { band = Band(style: style) }

  var time: Double { Double(sides[0].count) / Band.rate }
  mutating func note(_ text: String) { notes.append((time, text)) }

  mutating func play(seconds: Double = 1.0 / 60) {
    for _ in 0..<Int((seconds * 60).rounded()) {
      band.send(cue)
      var left = [Float](repeating: 0, count: 800)
      var right = left
      left.withUnsafeMutableBufferPointer { left in
        right.withUnsafeMutableBufferPointer { right in band.render(left: left, right: right) }
      }
      sides[0] += left
      sides[1] += right
    }
  }

  func write(to url: URL) throws {
    var file = Data("RIFF".utf8)
    func add(_ number: Int, bytes: Int) {
      for byte in 0..<bytes { file.append(UInt8(truncatingIfNeeded: number >> (8 * byte))) }
    }
    let size = sides[0].count * 4
    add(36 + size, bytes: 4)
    file.append(Data("WAVEfmt ".utf8))
    let rate = Int(Band.rate)
    for (number, bytes) in [(16, 4), (1, 2), (2, 2), (rate, 4), (4 * rate, 4), (4, 2), (16, 2)] {
      add(number, bytes: bytes)
    }
    file.append(Data("data".utf8))
    add(size, bytes: 4)
    for index in sides[0].indices {
      for side in sides { add(Int(side[index] * 32_767), bytes: 2) }
    }
    try file.write(to: url)
  }
}

/// A careful player, who does as the script says.
struct Script {
  var recording: Recording
  private var game: Game
  private var pilot = Pilot(takingLeft: true)
  private let seed: UInt64

  init(_ style: Style, seed: UInt64) {
    self.seed = seed
    recording = Recording(style)
    game = Game(track: Track(seed: seed, weather: .clear, trait: .bends))
  }

  private mutating func step(isAway: Bool = false, isHeard: Bool = true) {
    let old = recording.cue
    var input = isAway ? Input() : pilot.input(for: game)
    // The pilot stays in the middle of a bend, and the inside is what can be heard.
    let curvature = game.track.curvature(at: game.car.z)
    if curvature != 0, !isAway, game.isOnPlatform, !input.jump { input.steer = curvature > 0 ? 1 : -1 }
    game.advance(by: 1.0 / 60, input: input)
    recording.cue.follow(game)
    guard isHeard else { return }
    let new = recording.cue
    for (happened, text) in [
      (new.jumps != old.jumps, "jump"), (new.landings != old.landings, "land"),
      (new.boosts != old.boosts, "boost"), (new.falls != old.falls, "back on the road"),
      (new.parts < old.parts, "a part is torn off"), (new.signs != old.signs, "signs"),
      (new.gifts != old.gifts, "a way is taken"), (new.bend > 0 && old.bend <= 0, "the inside of a bend"),
    ] where happened { recording.note("  " + text) }
    recording.play()
  }

  private mutating func start(_ game: Game) {
    self.game = game
    pilot = Pilot(takingLeft: true)
    recording.cue.follow(game)
  }

  private mutating func drive(seconds: Double) {
    for _ in 0..<Int(seconds * 60) { step() }
  }

  private mutating func menu(_ text: String, _ action: Cue.Action, seconds: Double) {
    recording.note("  " + text)
    recording.cue.act(action)
    recording.play(seconds: seconds)
  }

  mutating func run() {
    recording.cue.follow(game)
    recording.note("At the start")
    recording.play(seconds: 2)
    menu("go", .choose, seconds: 0.3)
    recording.note("Calm driving, jumps and a bend")
    drive(seconds: 13)

    recording.note("A fall")
    let falls = game.tally.falls
    while game.tally.falls == falls, game.status == .driving { step(isAway: true) }
    drive(seconds: 1.5)

    // The same track again without a fall, and only the end of it is heard.
    recording.cue.isOn = false
    recording.play(seconds: 0.2)
    start(Game(track: Track(seed: seed, weather: .clear, trait: .bends)))
    while game.status == .driving, game.track.nextChoice != nil || game.car.z < game.track.length - 45 { step(isHeard: false) }
    recording.cue.isOn = true
    recording.note("The finish")
    while !game.isStopped { step() }

    recording.note("The workshop")
    recording.play(seconds: 0.8)
    menu("move", .move, seconds: 0.35)
    menu("move", .move, seconds: 0.5)
    menu("buy", .buy, seconds: 1)
    menu("cannot afford it", .refuse, seconds: 0.8)
    menu("remove", .remove, seconds: 1)
    menu("choose a track", .choose, seconds: 0.6)

    recording.note("Rain, and a boost for each landing with Piston, Echo and Streak")
    let changes: Set<Change> = [.piston, .echo, .streak, .splash]
    start(
      Game(
        track: Track(seed: seed + 1, weather: .rain, room: 9), changes: changes,
        levels: [.piston: 2, .echo: 2, .streak: 3, .splash: 1]))
    drive(seconds: 14)

    // The start of a run is quiet and the end of it is not, and each biome has its own sound.
    for (biome, difficulty, from) in [(Biome.canyon, 0.0, 0.0), (.desert, 0.3, 0.3), (.forest, 0.6, 0.5), (.peaks, 0.8, 0.6), (.sea, 0.9, 0.7), (.roofs, 1, 0.75)] {
      recording.cue.isOn = false
      recording.play(seconds: 0.4)
      start(Game(track: Track(seed: seed + 2, weather: .clear, biome: biome, difficulty: difficulty)))
      while game.status == .driving, game.progress < from { step(isHeard: false) }
      recording.cue.isOn = true
      recording.note("The \(biome.rawValue), \(Int(from * 100)) % of the way on a track of difficulty \(difficulty)")
      drive(seconds: 11)
    }
    recording.cue.isOn = false
    recording.play(seconds: 0.3)
  }
}

/// Each sound alone, without music and with a quiet car under it.
func singles(_ style: Style) -> Recording {
  var recording = Recording(style)
  var driving = Cue()
  driving.stage = .driving
  driving.speed = 1
  driving.parts = 4
  driving.hasMusic = false
  recording.cue = driving
  recording.play(seconds: 1)

  func play(_ text: String, seconds: Double = 1.2, _ change: (inout Cue) -> Void) {
    recording.note(text)
    change(&recording.cue)
    recording.play(seconds: seconds)
  }
  /// What is always there, from nothing to all of it and back.
  func hold(_ text: String, seconds: Double = 1.6, _ change: (inout Cue, Float) -> Void) {
    recording.note(text)
    let before = recording.cue
    for frame in 0..<Int(seconds * 60) {
      change(&recording.cue, Float(frame) / Float(seconds * 60))
      recording.play()
    }
    recording.cue = before
    recording.play(seconds: 0.4)
  }

  hold("the edge comes closer", seconds: 0.45) { $0.edge = $1 }
  play("jump", seconds: 0.7) { cue in cue.jumps &+= 1; cue.isInAir = true }
  play("clean landing") { cue in cue.landings &+= 1; cue.landing = 1; cue.clean = 1; cue.isInAir = false }
  play("poor landing") { cue in cue.landings &+= 1; cue.clean = 0 }
  play("helped jump", seconds: 0.7) { cue in cue.jumps &+= 1; cue.isHelped = true; cue.isInAir = true }
  play("helped landing") { cue in cue.landings &+= 1; cue.clean = 1; cue.isInAir = false }
  play("jump in the air") { cue in cue.airJumps &+= 1; cue.isHelped = false }
  play("ten landings in a row", seconds: 0) { _ in }
  for row in 1...10 { play("  \(row)", seconds: 0.35) { cue in cue.landings &+= 1; cue.row = row } }
  play("small boost") { cue in cue.row = 0; cue.boosts &+= 1; cue.boost = 0.15 }
  play("big boost") { cue in cue.boosts &+= 1; cue.boost = 1 }
  play("the same with Echo, after ten landings", seconds: 1.6) { cue in
    cue.boosts &+= 1
    cue.row = 10
    cue.times = 4
  }
  hold("inside of a bend") { $0.bend = 1; $0.speed = 1 + 0.2 * $1 }
  hold("outside of a bend") { $0.bend = -1; $0.speed = 1 - 0.2 * $1 }
  hold("wind from the left") { cue, _ in cue.wind = 5 }
  hold("wind from the right") { cue, _ in cue.wind = -5 }
  for biome in Biome.allCases { hold("wheels in the \(biome.rawValue)") { cue, _ in cue.biome = biome } }
  for biome in Biome.allCases {
    for weather in biome.kinds + [[.rain, .windy]] {
      hold("\(weather.title(in: biome).lowercased()) in the \(biome.rawValue)", seconds: 3) { cue, _ in
        (cue.biome, cue.weather, cue.strength, cue.wind) = (biome, weather, 1, weather.contains(.windy) ? 6 : 1.5)
      }
    }
  }
  for lost in 0...3 { hold("the car with \(4 - lost) parts") { cue, _ in cue.parts = 4 - lost } }
  play("a fall tears off a part", seconds: 2) { cue in cue.parts -= 1 }
  play("Towing takes it") { cue in cue.shields &+= 1 }
  hold("missing the road", seconds: 0.5) { $0.isInAir = true; $0.depth = 10 * $1 }
  play("back on the road after a fall") { cue in cue.falls &+= 1; cue.row = 0 }
  play("a nut", seconds: 0.6) { cue in cue.nuts &+= 1 }
  play("one more time for all nuts") { cue in cue.multiplier += 1 }
  play("signs, common on the left and rare on the right") { cue in cue.signs &+= 1; (cue.left, cue.right) = (1, 3) }
  let gifts: [(String, Cue.Gift, Int)] = [
    ("Turbo", .speed, 1), ("Weld", .safety, 1),
    ("Quarry", .nuts, 1), ("another road", .road, 0),
  ]
  for (name, gift, rarity) in gifts {
    play("take " + name) { cue in cue.gifts &+= 1; cue.gift = gift; cue.rarity = rarity }
  }
  play("the finish", seconds: 2.4) { $0.stage = .finished }
  let actions: [(String, Cue.Action)] = [
    ("move in the workshop", .move), ("choose", .choose), ("buy", .buy), ("cannot afford it", .refuse),
    ("remove", .remove), ("put a sign up", .putUp), ("new offers", .newOffers), ("run finished", .win),
    ("the nut hits the stone", .nut(1)),
  ]
  for (text, action) in actions { play(text, seconds: action == .win ? 2.6 : 1) { $0.act(action) } }
  recording.cue.stage = .driving
  recording.play(seconds: 0.5)
  play("run over", seconds: 4) { $0.stage = .over }
  return recording
}

let arguments = CommandLine.arguments.dropFirst()
guard let folder = arguments.first.map({ URL(filePath: $0, directoryHint: .isDirectory) }) else {
  print("Listen out-directory [seed=8]")
  exit(1)
}
let seed = arguments.compactMap { $0.hasPrefix("seed=") ? UInt64($0.dropFirst(5)) : nil }.first ?? 8
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
var list = ""
for (index, style) in Style.allCases.enumerated() {
  var script = Script(style, seed: seed)
  script.run()
  for (name, recording) in [("", script.recording), ("-singles", singles(style))] {
    try recording.write(to: folder.appending(path: "direction-\(index + 1)-\(style.rawValue)\(name).wav"))
    guard index == 0 else { continue }
    list += name.isEmpty ? "The drive\n" : "\nSingle sounds\n"
    for note in recording.notes { list += String(format: "%7.2f  ", note.time) + note.text + "\n" }
  }
}
try Data(list.utf8).write(to: folder.appending(path: "what-comes-when.txt"))
print(list)
