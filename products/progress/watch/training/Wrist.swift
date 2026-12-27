import CoreMotion
import os

private let logger = Logger(subsystem: "party.lmfaole.progress", category: "wrist")

/// Where the number of repetitions comes from.
enum Count {
  /// What the plan says, until the watch has felt something.
  case planned
  case counted
  /// The hand has the last word for the rest of the set.
  case turned
}

enum Wrist {
  /// Tells what is felt of the set, each time there are more repetitions. Goes on until cancelled.
  ///
  /// When the watch slept it tells nil and stops, since a part of the set is not the set.
  static func count(_ tell: (Felt?) -> Void) async {
    guard let file = Bundle.main.url(forResource: "network", withExtension: "bin"),
      let data = try? Data(contentsOf: file), var counter = RepCounter(network: data)
    else { fatalError("network.bin is not the network the counter is made for") }
    func add(_ motion: RepCounter.Motion) {
      let before = counter.reps
      counter.add(motion)
      if counter.reps != before { tell(counter.felt) }
    }
    #if DEBUG
      if UserDefaults.standard.bool(forKey: "move") { return await replay(add) }
    #endif
    let manager = CMMotionManager()
    guard manager.isDeviceMotionAvailable else { return }
    let (motions, feed) = AsyncStream.makeStream(of: (TimeInterval, RepCounter.Motion).self)
    manager.deviceMotionUpdateInterval = 1 / RepCounter.rate
    manager.startDeviceMotionUpdates(to: .main) { motion, error in
      if let error { logger.error("No motion: \(error.localizedDescription, privacy: .public)") }
      guard let motion else { return }
      let (still, moved, turn) = (motion.gravity, motion.userAcceleration, motion.rotationRate)
      feed.yield(
        (
          motion.timestamp,
          RepCounter.Motion(
            pull: SIMD3<Float>(
              Float(still.x + moved.x), Float(still.y + moved.y), Float(still.z + moved.z)),
            turn: SIMD3<Float>(Float(turn.x), Float(turn.y), Float(turn.z)))
        ))
    }
    defer { manager.stopDeviceMotionUpdates() }
    var last: TimeInterval?
    for await (at, motion) in motions {
      if let last, at - last > 1 { return tell(nil) }
      last = at
      add(motion)
    }
  }

  #if DEBUG
    /// A recorded set, since a simulator has no wrist.
    private static func replay(_ add: (RepCounter.Motion) -> Void) async {
      guard let file = Bundle.main.url(forResource: "set", withExtension: "bin"),
        let data = try? Data(contentsOf: file)
      else { return }
      for motion in RepCounter.Motion.recorded(data) {
        try? await Task.sleep(for: .seconds(1 / RepCounter.rate))
        if Task.isCancelled { return }
        add(motion)
      }
    }
  #endif
}
