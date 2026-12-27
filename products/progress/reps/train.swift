// Trains the network that says when repetitions are being done, on the GPU of a Mac.
// Run where steps.bin is. `train 1 8000` writes network.bin from everybody, and
// `train 4 8000` writes four, each without a quarter of the people, for check.swift.
import Foundation
import MetalPerformanceShadersGraph

struct Rec: Codable { var start, n, subject: Int }
struct Lift: Codable { var rec, i, j, n: Int, name: String, subject: Int }
struct Index: Codable { var recs: [Rec], sets: [Lift] }

setvbuf(stdout, nil, _IOLBF, 0)
let parts = Int(CommandLine.arguments[1])!, rounds = Int(CommandLine.arguments[2])!
let index = try JSONDecoder().decode(
  Index.self, from: Data(contentsOf: URL(filePath: "steps.json")))
var x = try Data(contentsOf: URL(filePath: "steps.bin")).withUnsafeBytes {
  Array($0.bindMemory(to: Float.self))
}

/// The same as in RepCounter.swift.
let width = 48, reach = 5, apart = [1, 2, 4, 8, 16, 32], late = 25
/// A minute at a time, 48 of them in a round.
let length = 750, batch = 48

let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!

func tensor(_ values: [Float], _ shape: [Int]) -> MPSGraphTensorData {
  MPSGraphTensorData(
    device: MPSGraphDevice(mtlDevice: device), data: values.withUnsafeBytes { Data($0) },
    shape: shape.map { $0 as NSNumber }, dataType: .float32)
}

func floats(_ data: MPSGraphTensorData, _ count: Int) -> [Float] {
  var values = [Float](repeating: 0, count: count)
  data.mpsndarray().readBytes(&values, strideBytes: nil)
  return values
}

/// The same numbers every time, so the network can be made again.
struct Dice: RandomNumberGenerator {
  var state: UInt64

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z >> 31)
  }

  mutating func turn() -> simd_float3x3 {
    func normal() -> Float {
      let size = Float.random(in: 1e-6...1, using: &self)
      return sqrt(-2 * log(size)) * cos(Float.random(in: 0...(2 * .pi), using: &self))
    }
    return simd_float3x3(simd_quatf(vector: [normal(), normal(), normal(), normal()]).normalized)
  }
}

final class Network {
  let graph = MPSGraph()
  var weights: [(tensor: MPSGraphTensor, shape: [Int])] = []
  var dice: Dice

  init(seed: UInt64) { dice = Dice(state: seed) }

  func number(_ value: Double) -> MPSGraphTensor { graph.constant(value, dataType: .float32) }

  func variable(_ shape: [Int], within limit: Float = 0) -> MPSGraphTensor {
    let values = (0..<shape.reduce(1, *)).map { _ in
      limit > 0 ? Float.random(in: -limit...limit, using: &dice) : 0
    }
    return graph.variable(
      with: values.withUnsafeBytes { Data($0) }, shape: shape.map { $0 as NSNumber },
      dataType: .float32, name: nil)
  }

  func layer(
    _ input: MPSGraphTensor, _ inputs: Int, _ outputs: Int, reach: Int, apart: Int, within: Float
  ) -> MPSGraphTensor {
    let shape = [outputs, inputs, 1, reach], bias = [1, outputs, 1, 1]
    weights.append((variable(shape, within: within), shape))
    weights.append((variable(bias), bias))
    let looksBack = MPSGraphConvolution2DOpDescriptor(
      strideInX: 1, strideInY: 1, dilationRateInX: apart, dilationRateInY: 1, groups: 1,
      paddingLeft: (reach - 1) * apart, paddingRight: 0, paddingTop: 0, paddingBottom: 0,
      paddingStyle: .explicit, dataLayout: .NCHW, weightsLayout: .OIHW)!
    let sum = graph.convolution2D(
      input, weights: weights[weights.count - 2].tensor, descriptor: looksBack, name: nil)
    return graph.addition(sum, weights[weights.count - 1].tensor, name: nil)
  }

  func isDoing(_ input: MPSGraphTensor) -> MPSGraphTensor {
    var values = input
    for (number, apart) in apart.enumerated() {
      let inputs = number == 0 ? 6 : width
      let next = graph.reLU(
        with: layer(
          values, inputs, width, reach: reach, apart: apart,
          within: sqrt(6 / Float(inputs * reach)) * 0.7), name: nil)
      values = number == 0 ? next : graph.addition(next, values, name: nil)
    }
    return layer(values, width, 1, reach: 1, apart: 1, within: 0.1)
  }

  /// How wrong it is, where the answer is known.
  func loss(_ said: MPSGraphTensor, _ truth: MPSGraphTensor) -> MPSGraphTensor {
    let doing = graph.sliceTensor(truth, dimension: 1, start: 0, length: 1, name: nil)
    let known = graph.sliceTensor(truth, dimension: 1, start: 1, length: 1, name: nil)
    let size = graph.negative(with: graph.absolute(with: said, name: nil), name: nil)
    let soft = graph.logarithm(
      with: graph.addition(number(1), graph.exponent(with: size, name: nil), name: nil), name: nil)
    let hard = graph.subtraction(
      graph.reLU(with: said, name: nil), graph.multiplication(said, doing, name: nil), name: nil)
    return graph.mean(
      of: graph.multiplication(graph.addition(hard, soft, name: nil), known, name: nil),
      axes: [0, 1, 2, 3], name: nil)
  }

  /// Adam, with the size of a step held down.
  func improve(_ loss: MPSGraphTensor, rate: MPSGraphTensor) -> [MPSGraphOperation] {
    let slopes = graph.gradients(of: loss, with: weights.map(\.tensor), name: nil)
    func mix(_ old: MPSGraphTensor, _ new: MPSGraphTensor, _ keep: Double) -> MPSGraphTensor {
      graph.addition(
        graph.multiplication(old, number(keep), name: nil),
        graph.multiplication(new, number(1 - keep), name: nil), name: nil)
    }
    let squares = weights.map {
      graph.reductionSum(
        with: graph.square(with: slopes[$0.tensor]!, name: nil), axes: [0, 1, 2, 3], name: nil)
    }
    let size = graph.squareRoot(
      with: squares.dropFirst().reduce(squares[0]) { graph.addition($0, $1, name: nil) }, name: nil)
    let hold = graph.minimum(
      number(1),
      graph.division(number(1), graph.addition(size, number(1e-6), name: nil), name: nil), name: nil)
    return weights.flatMap { weight, shape in
      let mean = variable(shape), square = variable(shape)
      let slope = graph.multiplication(slopes[weight]!, hold, name: nil)
      let nextMean = mix(mean, slope, 0.9)
      let nextSquare = mix(square, graph.square(with: slope, name: nil), 0.99)
      let step = graph.division(
        graph.multiplication(nextMean, rate, name: nil),
        graph.addition(graph.squareRoot(with: nextSquare, name: nil), number(1e-6), name: nil),
        name: nil)
      return [
        graph.assign(mean, tensor: nextMean, name: nil),
        graph.assign(square, tensor: nextSquare, name: nil),
        graph.assign(weight, tensor: graph.subtraction(weight, step, name: nil), name: nil),
      ]
    }
  }
}

/// One minute, turned, mirrored and sped up at random. The watch can sit in any way, on either
/// arm, and people move at different speeds.
func example(_ rec: Rec, from start: Int, _ dice: inout Dice) -> (motion: [Float], truth: [Float]) {
  var motion = [Float](repeating: 0, count: 6 * length)
  var truth = [Float](repeating: 0, count: 2 * length)
  let turn = dice.turn()
  let sign: Float = Bool.random(using: &dice) ? 1 : -1
  let mirror: Float = Bool.random(using: &dice) ? 1 : -1
  let pullScale = Float.random(in: 0.85...1.15, using: &dice)
  let turnScale = Float.random(in: 0.85...1.15, using: &dice)
  let speed = Float.random(in: 0.75...1.3, using: &dice)
  for step in 0..<length {
    let from = Int(Float(start) + Float(step) * speed)
    guard from < rec.n else { break }
    let o = (rec.start + from) * 8
    let pull = sign * pullScale * (turn * SIMD3(mirror * x[o], x[o + 1], x[o + 2]))
    let spin = turnScale * speed / 2 * (turn * SIMD3(x[o + 3], mirror * x[o + 4], mirror * x[o + 5]))
    for axis in 0..<3 {
      motion[axis * length + step] = pull[axis]
      motion[(axis + 3) * length + step] = spin[axis]
    }
    truth[step] = x[o + 6]
    truth[length + step] = x[o + 7]
  }
  return (motion, truth)
}

func train(without isLeftOut: (Int) -> Bool, seed: UInt64) -> [Float] {
  let network = Network(seed: seed), graph = network.graph
  func input(_ shape: [Int]) -> MPSGraphTensor {
    graph.placeholder(shape: shape.map { $0 as NSNumber }, name: nil)
  }
  let motion = input([batch, 6, 1, length]), truth = input([batch, 2, 1, length]), rate = input([1])
  let loss = network.loss(network.isDoing(motion), truth)
  let improve = network.improve(loss, rate: rate)
  var dice = Dice(state: seed &* 31), sum: Float = 0
  // Its repetitions are not one movement that comes again.
  let sets = index.sets.filter { !isLeftOut($0.subject) && $0.name != "Russian Twist" }
  let recs = index.recs.filter { !isLeftOut($0.subject) && $0.n > length }
  for round in 0..<rounds {
    var motions: [Float] = [], truths: [Float] = []
    for number in 0..<batch {
      var rec = recs.randomElement(using: &dice)!
      var start = Int.random(in: 0..<rec.n - length, using: &dice)
      // Four of five have a set in them, with its start or its end.
      if number % 5 < 4 {
        let set = sets.randomElement(using: &dice)!
        rec = index.recs[set.rec]
        let first = set.i - length * 2 / 3
        start = Int.random(in: first...max(first, set.j - length / 3), using: &dice)
      }
      let one = example(rec, from: max(0, min(start, rec.n - length)), &dice)
      motions += one.motion
      truths += one.truth
    }
    let warm = min(1, Float(round) / 100)
    let now = 0.003 * warm * 0.5 * (1 + cos(.pi * Float(round) / Float(rounds)))
    autoreleasepool {
      let result = graph.run(
        with: queue,
        feeds: [
          motion: tensor(motions, [batch, 6, 1, length]),
          truth: tensor(truths, [batch, 2, 1, length]), rate: tensor([now], [1]),
        ], targetTensors: [loss], targetOperations: improve)
      sum += floats(result[loss]!, 1)[0]
    }
    if (round + 1).isMultiple(of: 500) {
      print("round", round + 1, "loss", sum / 500)
      sum = 0
    }
  }
  let result = graph.run(
    with: queue, feeds: [:], targetTensors: network.weights.map(\.tensor), targetOperations: nil)
  return network.weights.flatMap { floats(result[$0.tensor]!, $0.shape.reduce(1, *)) }
}

// The answer comes late, so the network has seen what follows. Half a second around the start
// and the end of a set is left out, since nobody can say exactly when it began.
let given = x
for rec in index.recs {
  for step in 0..<rec.n {
    let o = (rec.start + step) * 8, before = (rec.start + max(0, step - late)) * 8
    (x[o + 6], x[o + 7]) = (given[before + 6], given[before + 7])
  }
}
for set in index.sets {
  let rec = index.recs[set.rec]
  for edge in [set.i + late, set.j + late] {
    for step in max(0, edge - 6)..<max(0, min(rec.n, edge + 6)) {
      x[(rec.start + step) * 8 + 7] = 0
    }
  }
}
for part in 0..<parts {
  let weights = train(without: { parts > 1 && $0 % parts == part }, seed: UInt64(11 + part))
  let data = weights.map { Float16($0).bitPattern.littleEndian }.withUnsafeBytes { Data($0) }
  try data.write(to: URL(filePath: parts > 1 ? "part\(part).bin" : "network.bin"))
}
