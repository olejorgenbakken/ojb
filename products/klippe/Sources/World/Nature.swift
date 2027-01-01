import Driving
import Shapes

/// A SKETCH for #555: which kind of nature a track has in its place. The first is as it is today. Nothing of this is in `main`.
public enum Nature {
  /// What `Preview` asks for, to draw the same road through another.
  public nonisolated(unsafe) static var asked: Int?

  /// From a draw of its own, as `Woods`, so that the road, the signs and the nuts are the same.
  static func of(_ track: Track, among count: Int) -> Int {
    if let asked { return min(asked, count - 1) }
    var random = SeededRandom(state: track.seed ^ 0xBA5E)
    return Int.random(in: 0..<count, using: &random)
  }
}

extension Site {
  /// The same for the same place on the same track, and not on another track.
  func wild(_ place: Double, _ kind: UInt64) -> SeededRandom {
    SeededRandom(state: place.bitPattern &* 31 &+ track.seed &* 0x9E37_79B9_7F4A_7C15 &+ kind)
  }

  /// Whether this way is the nearest one, so that what grows between two ways is there once.
  func isOwn(_ x: Double, _ z: Double) -> Bool {
    let place = path.place([x, 0, z])
    let near = taken.filter { $0.piece == nil }.map { (($0.place - place) * [1, 0, 1]).length }.min() ?? .infinity
    return near > Float(abs(x)) || (isFirst && near > Float(abs(x)) - 4)
  }

  /// Whether it covers the car or the camera somewhere. One point in the middle is checked when a long piece is put down, and
  /// another way can go through its end.
  func isInTheWay(_ one: Rock.Still) -> Bool {
    guard [.canyon, .desert, .peaks, .harbour, .beach, .fjord, .swamp, .ruins].contains(biome) else { return false }
    let block = one.block.transform, middle = block.w.xyz
    let reach = (block.x.xyz.length + block.z.xyz.length) / 2
    return driven.contains { place in
      let away = (place - middle) * [1, 0, 1]
      guard away.length < reach else { return false }
      return Blocks.meshes[one.mesh].covers(place, as: block)
    }
  }
}

extension Mesh {
  /// Whether a line straight up from the place goes out through it. It can be open below.
  func covers(_ place: SIMD3<Float>, as block: Transform) -> Bool {
    let away = place - block.w.xyz
    func share(_ side: SIMD3<Float>) -> Float { (away * side * [1, 0, 1]).sum() / max(1e-6, (side * side * [1, 0, 1]).sum()) }
    let (across, along) = (share(block.x.xyz), share(block.z.xyz))
    let up = (away.y - across * block.x.y - along * block.z.y) / block.y.y
    guard abs(across) < 0.5, abs(along) < 0.5, abs(up) < 0.5 else { return false }
    var count = 0
    for first in stride(from: 0, to: indices.count, by: 3) {
      let corners = (0..<3).map { vertices[Int(indices[first + $0])].position }
      func share(_ one: Int, _ two: Int) -> Float {
        let (from, to) = (corners[one], corners[two])
        return (to.x - from.x) * (along - from.z) - (to.z - from.z) * (across - from.x)
      }
      let shares = [share(1, 2), share(2, 0), share(0, 1)]
      guard shares.allSatisfy({ $0 > 0 }) || shares.allSatisfy({ $0 < 0 }) else { continue }
      if (corners[0].y * shares[0] + corners[1].y * shares[1] + corners[2].y * shares[2]) / (shares[0] + shares[1] + shares[2]) > up { count += 1 }
    }
    return !count.isMultiple(of: 2)
  }
}

func + (_ one: SIMD3<Double>, _ up: Double) -> SIMD3<Double> { [one.x, one.y + up, one.z] }
