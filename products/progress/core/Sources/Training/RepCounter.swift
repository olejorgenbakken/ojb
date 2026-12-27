import Foundation

/// Counts repetitions from how the wrist moves, while a set is being done.
///
/// A small network says when repetitions are being done, since walking and picking up a weight
/// look like repetitions too. Within that time the tops of the movement are counted.
nonisolated struct RepCounter: Sendable {
  /// What the wrist does at one moment.
  struct Motion: Sendable {
    /// With gravity, in g.
    var pull: SIMD3<Float>
    /// Radians a second.
    var turn: SIMD3<Float>

    /// Reads a recorded set: six thousandths a step, `pull` and then `turn`.
    static func recorded(_ data: Data) -> [Motion] {
      let all = data.withUnsafeBytes { bytes in
        bytes.bindMemory(to: Int16.self).map { Float(Int16(littleEndian: $0)) / 1000 }
      }
      return stride(from: 0, to: all.count - 5, by: 6).flatMap { at in
        let motion = Motion(
          pull: [all[at], all[at + 1], all[at + 2]], turn: [all[at + 3], all[at + 4], all[at + 5]])
        return repeatElement(motion, count: RepCounter.perStep)
      }
    }
  }
  /// Motions a second that are to be added. Four make one step.
  static let rate = 50.0
  fileprivate static let perStep = 4
  /// How many steps after it happened the network says what it was, 2 seconds.
  private static let late = 25
  /// A stop shorter than this many steps, 1 second, is within the same movement.
  private static let stop = 12
  /// A set goes on after a pause of up to this many steps, 8 seconds.
  private static let pause = 100

  private(set) var reps = 0
  private var network: Network
  private var gathered = Motion(pull: .zero, turn: .zero), count = 0
  private var steps: [Motion] = []
  /// When repetitions were done, and how many.
  private var bursts: [(from: Int, to: Int, reps: Int)] = []

  /// Nothing when the file is not the network this is made for.
  init?(network data: Data) {
    guard let network = Network(data) else { return nil }
    self.network = network
  }

  mutating func add(_ motion: Motion) {
    gathered.pull += motion.pull
    gathered.turn += motion.turn
    count += 1
    guard count == Self.perStep else { return }
    let step = Motion(
      pull: gathered.pull / Float(Self.perStep), turn: gathered.turn / Float(Self.perStep))
    (gathered, count) = (Motion(pull: .zero, turn: .zero), 0)
    steps.append(step)
    let isDoing = network.isDoing(step)
    let then = steps.count - 1 - Self.late
    guard then >= 0 else { return }
    if isDoing {
      if let last = bursts.last, then - last.to <= Self.stop {
        bursts[bursts.count - 1].to = then
      } else {
        bursts.append((then, then, 0))
      }
    }
    // Twice a second is enough to look live. The last look is when the movement has ended.
    guard let last = bursts.last, then - last.to <= Self.stop, steps.count.isMultiple(of: 6) else {
      return
    }
    let end = isDoing ? steps.count : last.to + 1
    bursts[bursts.count - 1].reps = Self.tops(steps[last.from..<end]).count
    reps = bursts[Self.set(bursts)].reduce(0) { $0 + $1.reps }
  }

  /// What there is to keep of the set.
  ///
  /// The range is the angle the wrist turns and not the force, since a slow repetition has less
  /// force and the same range. There is none when the set is short, or the wrist turns too little
  /// or too unevenly to say.
  var felt: Felt {
    guard reps >= 6 else { return Felt(reps: reps) }
    // The last two are left out: they are where strength ends, and nothing to change.
    let turns = bursts[Self.set(bursts)].flatMap { Self.turns(steps[$0.from...$0.to]) }.dropLast(2)
    let third = turns.count / 3
    guard third > 0 else { return Felt(reps: reps) }
    func middle(_ part: ArraySlice<Float>) -> Float { part.sorted()[part.count / 2] }
    let (early, late) = (turns.prefix(third), turns.suffix(third))
    guard middle(early) > Self.least,
      [early, late].allSatisfy({ $0.max()! - $0.min()! < middle($0) / 2 })
    else { return Felt(reps: reps) }
    return Felt(reps: reps, early: Double(middle(early)), late: Double(middle(late)))
  }
  /// Less than 20 degrees is mostly noise.
  private static let least: Float = 0.35

  /// The longest run of bursts with only short pauses between. The rest was something else.
  private static func set(_ bursts: [(from: Int, to: Int, reps: Int)]) -> Range<Int> {
    var best = 0..<0
    var most = 0
    var from = 0
    var sum = 0
    var end = -pause * 2
    for (index, burst) in bursts.enumerated() where burst.reps > 1 {
      if burst.from - end > pause { (from, sum) = (index, 0) }
      sum += burst.reps
      end = burst.to
      if sum > most { (best, most) = (from..<index + 1, sum) }
    }
    return best
  }

  /// When the movement reached its top, along the direction it moves most.
  private static func tops(_ steps: ArraySlice<Motion>) -> [Int] {
    guard steps.count >= 20 else { return [] }
    let pull = Wave(steps.map(\.pull))
    let turn = Wave(steps.map(\.turn))
    let wave = pull.likeness >= turn.likeness ? pull : turn
    let (high, low) = (wave.tops(1), wave.tops(-1))
    return high.count >= low.count ? high : low
  }

  /// How far the wrist turned from each top to the next, in radians.
  private static func turns(_ steps: ArraySlice<Motion>) -> [Float] {
    let tops = tops(steps)
    let axis = Wave(steps.map(\.turn)).axis
    let speed = steps.map { ($0.turn * axis).sum() * Float(perStep) / Float(rate) }
    return zip(tops, tops.dropFirst()).map { from, to in
      let drift = speed[from..<to].reduce(0, +) / Float(to - from)
      var angle: Float = 0
      var low: Float = 0
      var high: Float = 0
      for turn in speed[from..<to] {
        angle += turn - drift
        (low, high) = (min(low, angle), max(high, angle))
      }
      return high - low
    }
  }
}

/// One movement as a curve, and how long it takes before it comes again.
nonisolated private struct Wave {
  var line: [Float], period = 8, likeness: Float = 0, spread: Float
  var axis: SIMD3<Float>

  init(_ all: [SIMD3<Float>]) {
    let count = all.count
    var smooth = all.indices.map { index in
      let near = all[max(0, index - 3)...min(count - 1, index + 3)]
      return near.reduce(.zero, +) / Float(near.count)
    }
    let mean = smooth.reduce(.zero, +) / Float(count)
    for index in smooth.indices { smooth[index] -= mean }
    var axis = SIMD3<Float>(1, 0.7, 0.4)
    for _ in 0..<40 {
      let next = smooth.reduce(into: SIMD3<Float>.zero) { $0 += $1 * ($1 * axis).sum() }
      axis = next / (((next * next).sum()).squareRoot() + 1e-12)
    }
    self.axis = axis
    let line = smooth.map { ($0 * axis).sum() }
    self.line = line
    let power = line.reduce(0) { $0 + $1 * $1 } + 1e-9
    spread = (power / Float(count)).squareRoot()
    // Compared with itself a little later: it is most alike one repetition on, up to 8 seconds.
    let alike = (0..<min(count / 2, 100)).map { lag -> Float in
      guard lag >= 8 else { return 0 }
      var sum: Float = 0
      for index in lag..<count { sum += line[index] * line[index - lag] }
      return sum / power * Float(count) / Float(count - lag)
    }
    for lag in alike.indices.dropFirst(9).dropLast()
    where alike[lag] > alike[lag - 1] && alike[lag] >= alike[lag + 1]
      && alike[lag] > likeness * 1.15
    {
      (likeness, period) = (alike[lag], lag)
    }
  }

  func tops(_ sign: Float) -> [Int] {
    var tops: [Int] = []
    for index in line.indices.dropFirst().dropLast() {
      let here = sign * line[index]
      guard here > sign * line[index - 1], here >= sign * line[index + 1], here > 0.3 * spread
      else { continue }
      if let last = tops.last, Double(index - last) <= Double(period) * 0.6 {
        if here > sign * line[last] { tops[tops.count - 1] = index }
      } else {
        tops.append(index)
      }
    }
    // A low one at either end is the weight being picked up or put down.
    let heights = tops.map { sign * line[$0] }
    guard heights.count > 3 else { return tops }
    let low = heights.sorted()[heights.count / 2] * 0.5
    let first = heights.firstIndex { $0 >= low }!
    let last = heights.lastIndex { $0 >= low }!
    return Array(tops[first...last])
  }
}

/// Convolutions that only look back, so each step is answered as it comes.
nonisolated private struct Network: Sendable {
  private struct Layer: Sendable {
    var weights: [Float], bias: [Float], apart: Int, inputs: Int
    /// The last inputs, written over in turn.
    var past: [Float], at = 0

    mutating func step(_ values: [Float]) -> [Float] {
      let length = past.count / inputs
      let reach = weights.count / bias.count / inputs
      past.replaceSubrange(at * inputs..<(at + 1) * inputs, with: values)
      let rows = (0..<reach).map { (at + length - (reach - 1 - $0) * apart) % length * inputs }
      at = (at + 1) % length
      return bias.indices.map { output in
        var sum = bias[output]
        for input in 0..<inputs {
          let from = (output * inputs + input) * reach
          for back in 0..<reach { sum += weights[from + back] * past[rows[back] + input] }
        }
        return max(0, sum) + (inputs == bias.count ? values[output] : 0)
      }
    }
  }
  private static let width = 48, reach = 5
  private var layers: [Layer] = []
  private let answer: [Float], base: Float

  init?(_ data: Data) {
    let sizes = [1, 2, 4, 8, 16, 32].map { ($0, $0 == 1 ? 6 : Self.width) }
    let count =
      sizes.reduce(0) { $0 + Self.width * ($1.1 * Self.reach + 1) } + Self.width + 1
    guard data.count == count * MemoryLayout<Float16>.size else { return nil }
    let all = data.withUnsafeBytes { bytes in
      (0..<count).map {
        Float(
          Float16(
            bitPattern: UInt16(
              littleEndian: bytes.loadUnaligned(
                fromByteOffset: $0 * 2, as: UInt16.self))))
      }
    }
    var rest = all[...]
    func take(_ count: Int) -> [Float] {
      defer { rest = rest.dropFirst(count) }
      return Array(rest.prefix(count))
    }
    for (apart, inputs) in sizes {
      layers.append(
        Layer(
          weights: take(Self.width * inputs * Self.reach), bias: take(Self.width), apart: apart,
          inputs: inputs,
          past: Array(repeating: 0, count: ((Self.reach - 1) * apart + 1) * inputs)))
    }
    answer = take(Self.width)
    base = take(1)[0]
  }

  mutating func isDoing(_ motion: RepCounter.Motion) -> Bool {
    let (pull, turn) = (motion.pull, motion.turn / 2)
    var values = [pull.x, pull.y, pull.z, turn.x, turn.y, turn.z]
    for index in layers.indices { values = layers[index].step(values) }
    return zip(values, answer).reduce(base) { $0 + $1.0 * $1.1 } > 0
  }
}
