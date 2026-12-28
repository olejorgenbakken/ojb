import Foundation
import simd

/// What the body does when it does not train.
enum Resting: CaseIterable {
  case bed, desk

  /// Nil when it stands. Night goes by the clock, since the sun is up all night in summer.
  static func now(_ date: Date, atOffice: Bool) -> Resting? {
    #if DEBUG
      // -resting bed, desk or none, whatever the time and place.
      if let asked = UserDefaults.standard.string(forKey: "resting") {
        return allCases.first { "\($0)" == asked }
      }
    #endif
    let hour = Calendar.current.component(.hour, from: date)
    return hour >= 22 || hour < 7 ? .bed : atOffice ? .desk : nil
  }

  /// Placed so the muscles on that side are seen.
  func pose(isBehind: Bool) -> Move {
    switch self {
    case .bed: isBehind ? Self.onFront : Self.onBack
    case .desk: isBehind ? Self.atDesk(turn: 2.5) : Self.atDesk(turn: 0.75)
    }
  }

  /// Every pose there is, for body/fit.sh.
  static let all = allCases.flatMap { [$0.pose(isBehind: false), $0.pose(isBehind: true)] }

  /// Asleep, and breathing slowly.
  private static func asleep(_ name: String, _ pose: Pose, _ parts: [Part]) -> Move {
    var full = pose
    (full.reach, full.head) = (0.09, pose.head - 2)
    var move = Move(name: name, from: pose, to: full, main: [], helps: [], turn: 1.05, tilt: 0.6)
    (move.lower, move.lift, move.stay, move.parts) = (2.2, 2.8, 0.1, parts)
    move.sleeps = true
    return move
  }
  /// Soft, and beside the pillow.
  private static func bear(_ at: V3) -> [Part] {
    let ball = { (x: Float, y: Float, z: Float, radius: Float, look: Part.Look) in
      Part(form: .ball(radius), at: at + V3(x, y, z), look: look)
    }
    return [
      ball(0, 0.6, 0, 0.66, .band), ball(0, 1.55, 0, 0.52, .band), ball(0, 1.45, 0.42, 0.2, .white),
      ball(0, 1.55, 0.6, 0.08, .dark), ball(0.2, 1.75, 0.45, 0.07, .dark),
      ball(-0.2, 1.75, 0.45, 0.07, .dark),
    ]
      + [-1, 1].flatMap { side in
        [
          ball(0.4 * side, 1.98, 0, 0.2, .band), ball(0.62 * side, 0.85, 0.25, 0.26, .band),
          ball(0.4 * side, 0.25, 0.62, 0.29, .band),
        ]
      }
  }

  // MARK: In bed

  /// How high the mattress is.
  private static let soft: Float = -4.6
  private static func bed(head: Float, pillow: Float) -> [Part] {
    let middle = head + 10.2
    return [
      Part(form: .box(V3(10, 1.9, 21)), at: V3(0, soft - 0.95, middle), look: .cloth),
      Part(
        form: .box(V3(6, pillow, 3.6)), at: V3(0, soft + pillow / 2 - 0.1, head + 1.9), look: .cloth
      ),
      Part(form: .box(V3(10.4, 0.7, 21.4)), at: V3(0, soft - 2.2, middle), look: .frame),
      Part(
        form: .box(V3(0.6, 1.2, 0.6)), at: V3(4.4, soft - 3, middle + 9.6), look: .frame, pair: true
      ),
      Part(
        form: .box(V3(0.6, 1.2, 0.6)), at: V3(4.4, soft - 3, middle - 9.6), look: .frame, pair: true
      ),
    ]
  }
  private static let onBack: Move = {
    var p = Pose()
    p.lean = -90
    p.hips = V3(0, soft - 0.1, 0)
    p.rests = (soft - 0.1, on: [""])
    p.head = 14
    p.fist = 0.2
    p.leg = Leg(flex: -3, out: 7, turn: 14, knee: 1, ankle: 25)
    p.arm = Arm(
      upper: V3(0.42, -0.14, 1), fore: V3(0.2, -0.02, 1), elbow: V3(1, -0.4, 0),
      grip: V3(0.1, 0, 1), palm: V3(-0.3, -1, 0))
    return asleep(
      "On the back in bed", p, bed(head: -9.4, pillow: 0.9))
  }()
  private static let onFront: Move = {
    var p = Pose()
    p.lean = 90
    p.hips = V3(0, soft, 0)
    p.rests = (soft - 0.1, on: [""])
    p.head = -8
    p.look = 60
    p.fist = 0.2
    p.leg = Leg(flex: 6, out: 7, turn: 8, knee: 5, ankle: 45)
    p.arm = Arm(
      upper: V3(0.42, -0.08, -1), fore: V3(0.2, -0.1, -1), elbow: V3(1, 0.4, 0),
      grip: V3(0.1, 0, -1), palm: V3(-0.3, 1, 0))
    let turned = bed(head: -9.4, pillow: 0.4).map {
      var part = $0
      part.at.z = -part.at.z
      return part
    }
    return asleep("On the front in bed", p, turned + bear(V3(3.9, soft, 7.6)))
  }()

  // MARK: At the office

  private static func atDesk(turn: Float) -> Move {
    var p = Room.sitting(4)
    p.head = 8
    p.fist = 0.3
    // One hand down and the other up, a few times, and then it thinks.
    let types = { (up: Float) in
      Arm(
        hand: V3(1.3, -0.72 + up, 5), elbow: V3(0.5, -1, -0.3), grip: V3(-0.1, 0, 1),
        palm: V3(0, -1, 0))
    }
    p.arm = types(0)
    p.other { $0.arm = types(0.22) }
    var q = p
    q.arm = types(0.22)
    q.other { $0.arm = types(0) }
    let top: Float = -1.5
    var move = Move(
      name: turn > 1.5 ? "At a desk, from behind" : "At a desk", from: p, to: q, main: [], helps: [],
      turn: turn, tilt: 0.3)
    move.keys = [(0.2, q), (0.4, p), (0.6, q), (0.8, p)]
    (move.lower, move.stay, move.lift) = (1.5, 0.9, 0.35)
    move.parts =
      Room.chair(back: -6) + [
        Part(form: .box(V3(14, 0.4, 7)), at: V3(0, top - 0.2, 7), look: .frame),
        Part(
          form: .box(V3(0.5, top - 0.4 - Room.floor, 0.5)),
          at: V3(6.4, (top - 0.4 + Room.floor) / 2, 9.8), look: .frame, pair: true),
        Part(
          form: .box(V3(0.5, top - 0.4 - Room.floor, 0.5)),
          at: V3(6.4, (top - 0.4 + Room.floor) / 2, 4.2), look: .frame, pair: true),
        Part(form: .box(V3(3.6, 0.14, 2.4)), at: V3(0, top + 0.07, 5.6), look: .steel),
        Part(form: .box(V3(3.6, 2.4, 0.12)), at: V3(0, top + 1.3, 7.1), tilt: 14, look: .steel),
        Part(
          form: .stick(0.45, to: .room, V3(3.6, top + 1, 6)), at: V3(3.6, top, 6), look: .yellow),
        Part(
          form: .stick(0.37, to: .room, V3(3.6, top + 1.02, 6)), at: V3(3.6, top + 0.9, 6),
          look: .dark, rests: true),
      ]
    return move
  }
}
