import Driving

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
}

func + (_ one: SIMD3<Double>, _ up: Double) -> SIMD3<Double> { [one.x, one.y + up, one.z] }
