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

  private static func still(_ name: String, _ pose: Pose, _ parts: [Part], turn: Float, tilt: Float)
    -> Move
  {
    var move = Move(name: name, from: pose, to: pose, main: [], helps: [], turn: turn)
    (move.parts, move.tilt, move.isStill) = (parts, tilt, true)
    return move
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
    return still("On the back in bed", p, bed(head: -9.4, pillow: 0.9), turn: 1.05, tilt: 0.6)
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
    return still("On the front in bed", p, turned, turn: 1.05, tilt: 0.6)
  }()

  // MARK: At the office

  private static func atDesk(turn: Float) -> Move {
    var p = Room.sitting(4)
    p.head = 8
    p.fist = 0.3
    p.arm = Arm(
      hand: V3(1.3, -0.7, 5), elbow: V3(0.5, -1, -0.3), grip: V3(-0.1, 0, 1), palm: V3(0, -1, 0))
    let top: Float = -1.5
    return still(
      turn > 1.5 ? "At a desk, from behind" : "At a desk", p,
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
      ], turn: turn, tilt: 0.3)
  }
}
