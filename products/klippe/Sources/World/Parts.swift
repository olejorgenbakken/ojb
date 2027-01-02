import Driving
import Foundation
import Shapes

/// What each upgrade is on the car: a real thing, more of it for each level, at the place where it works.
extension Car {
  mutating func add(_ upgrade: Upgrade, _ level: Int) {
    let count = Float(level)
    let (stone, metal, dark) = (Palette.stone, Palette.metal, Palette.tyre)
    let m = mounts
    let (doing, clock) = (doing, doing.clock)
    // From -1 to 1, to the right.
    let steer = stance.steer / 0.45
    /// From -1 to 1, or 0 when there is one only.
    func step(_ one: Int) -> Float { Float(one) - (count - 1) / 2 }
    switch upgrade {
    case .turbo:
      // Pipes under the bumper, with fire in them, each lower than the last. Two at one height would be eyes.
      for pipe in 0..<level {
        let at: SIMD3<Float> = [-0.2 - Float(pipe) * 0.165, m.bumper.y - 0.13 - 0.055 * Float(pipe), m.bumper.z]
        put(.drum, at + [0, 0, 0.02], [0.155, 0.42, 0.155], metal, pitch: .pi / 2)
        let long = 0.16 + 0.12 * doing.speed + 0.6 * doing.boost + 0.03 * sin(clock * 40 + Float(pipe) * 2)
        put(.flame, at + [0, 0, -0.17 - long / 2], [0.13, long, 0.13], Self.fire, pitch: -.pi / 2, own: true, trim: true, glow: 1.5)
      }
    case .jets:
      // Wide square bells under the car, that point down and back, and a little out behind so that they are seen from there. They
      // are dark, and burn for a moment at a jump: paler and much longer than what comes out of the pipes.
      let fresh = doing.fresh(.jets, 0.5)
      let room = m.wide / 1.42
      let apart = room * [0, 0.5, 0.36][min(level, 3) - 1]
      let wide = room * [0.42, 0.38, 0.33][min(level, 3) - 1]
      for one in 0..<level {
        let at = SIMD3<Float>((Float(one) - (count - 1) / 2) * apart, m.bumper.y - 0.22, m.bumper.z - 0.02)
        // Its axle goes up and ahead.
        group(Transform(at: at, pitch: 1.0)) { car in
          car.put(.drum, [0, 0.24, 0], [wide * 0.5, 0.36, wide * 0.5], metal, trim: true)
          car.put(.bell, [0, -0.08, 0], [wide, 0.34, wide], stone)
          car.put(.box, [0, -0.215, 0], [wide * 0.8, 0.05, wide * 0.8], fresh > 0 ? Self.jet : dark, own: true, trim: true, glow: fresh > 0 ? 1.4 : 0)
          guard fresh > 0 else { return }
          // All of it at once, and gone at once. A flame that shrinks in a dark mouth is an eye.
          let long = 1.6 + 0.12 * sin(clock * 50 + Float(one) * 2)
          car.put(.flame, [0, -0.2 - long / 2, 0], [wide * 0.86, long, wide * 0.86], Self.jet, roll: .pi, own: true, trim: true, glow: 1.5)
        }
      }
    case .spoiler:
      // Its back edge is up, so that from the eye behind it is thin and what is ahead is seen.
      let base: SIMD3<Float> = [0, m.tail.y, m.tail.z + 0.08]
      let (low, apart): (Float, Float) = (0.94, 0.14)
      for side in [Float(-1), 1] {
        bar(base + [side * 0.36, -0.02, 0.08], base + [side * 0.36, low + apart * (count - 1), 0], 0.07, metal)
        group(Transform(at: base + [0, low + apart * (count - 1) / 2, 0], roll: -0.12 * steer)) { car in
          car.put(.cut, [side * 0.76, 0.02, 0], [0.05, apart * (count - 1) + 0.26, 0.38], metal)
        }
      }
      for blade in 0..<level {
        group(Transform(at: base + [0, low + apart * Float(blade), 0], pitch: 0.42, roll: -0.12 * steer)) { car in
          car.put(.box, .zero, [1.5, 0.055, 0.34], Palette.lichen, glow: min(0.5, 0.1 * abs(doing.wind)))
        }
      }
    case .magnet:
      let at = mounts.slot(1)
      let fresh = doing.fresh(.magnet, 0.5)
      for one in 0..<level {
        let step = Float(one)
        let place = at + [0, 0.09 * step, (step - (count - 1) / 2) * 0.2]
        if one > 0 { put(.box, place + [0, -0.045 * step, 0], [0.2, 0.09 * step, 0.1], metal, trim: true) }
        // It lies on its back, and the ends that pull are up.
        put(.arch, place + [0, 0.12, 0], [0.27, 0.14, 0.12], Palette.lamp, roll: .pi, own: true)
        for side in [Float(-1), 1] {
          put(.box, place + [side * 0.108, 0.23, 0], [0.055, 0.12, 0.12], Palette.lamp, own: true, trim: true)
          put(.box, place + [side * 0.108, 0.33, 0], [0.06, 0.09, 0.125], stone, glow: fresh)
        }
        put(.nut, place + [0, 0.4 + 0.12 * fresh, 0], [0.15, 0.15, 0.06], Nut.brass, turn: 0.3 + clock * 1.5, own: true, trim: true, glow: 0.3 + fresh)
      }
    case .satnav:
      // Dishes that look for the way. They turn as it steers.
      let at = pole(0, high: 0.62 + 0.3 * (count - 1))
      for dish in 0..<level {
        group(Transform(at: at + [0, 0.66 + 0.3 * Float(dish), -0.04], turn: .pi + (doing.isInAir ? steer * 0.8 : 0), pitch: -0.7)) { car in
          car.put(.cone, [0, 0, 0.05], [0.4, 0.13, 0.4], stone, pitch: -.pi / 2)
          car.put(.drum, [0, 0, 0.12], [0.33, 0.012, 0.33], Palette.stone, pitch: .pi / 2, own: true, trim: true)
          car.bar([0, 0, 0.1], [0, 0, 0.3], 0.03, metal, trim: true)
          car.put(.box, [0, 0, 0.31], [0.07, 0.07, 0.07], metal, trim: true)
        }
      }

    case .tuneUp:
      // Spark plugs in a row, as on an open engine.
      let at = m.side + [0.02, 0, 0]
      put(.cut, at + [0, -0.03, 0], [0.24, 0.16, 0.22 * count + 0.06], metal)
      for one in 0..<level {
        let place = at + [0, 0.05, step(one) * 0.22]
        put(.hex, place + [0, 0.05, 0], [0.19, 0.1, 0.19], metal, trim: true)
        put(.cone, place + [0, 0.23, 0], [0.15, 0.3, 0.15], stone, own: true)
        put(.drum, place + [0, 0.34, 0], [0.06, 0.12, 0.06], metal, trim: true)
      }
    case .noLimit:
      // The round sign that says a limit is over, on a post, with a line for each level.
      let at = m.front + [0.02, 0, 0]
      bar(at, at + [0, 0.5, 0], 0.06, metal)
      put(.drum, at + [0, 0.68, 0], [0.46, 0.05, 0.46], stone, pitch: .pi / 2, own: true)
      put(.ring, at + [0, 0.68, 0], [0.5, 0.5, 0.07], metal)
      for one in 0..<level {
        put(.box, at + [step(one) * 0.075, 0.68 - step(one) * 0.075, -0.03], [0.05, 0.38, 0.02], dark, roll: -0.8, own: true, trim: true)
      }

    case .wings:
      // Those of a plane: longer for each level, with a flap behind and an end that stands up.
      for side in [Float(-1), 1] {
        let long = 0.75 + 0.25 * count
        group(Transform(at: [side * (m.wing.x - 0.06), m.wing.y - 0.04, m.wing.z], roll: side * 0.1)) { car in
          car.put(.cut, [side * long / 2, 0, 0], [long, 0.07, 0.56], stone)
          car.put(.box, [side * long / 2, -0.005, -0.34], [long * 0.8, 0.04, 0.14], metal, trim: true)
          car.put(.cut, [side * long, 0.1, -0.04], [0.05, 0.28, 0.5], Palette.lamp, own: true, trim: true)
        }
      }
    case .spareWheel:
      // On the back, as on a car that goes far from the road.
      let at = m.tail + [0, 0.02, -0.1]
      put(.tyre, at, [0.66, 0.2, 0.66], dark, pitch: .pi / 2, own: true)
      put(.hub, at + [0, 0, -0.03], [0.42, 0.16, 0.42], stone, pitch: -.pi / 2)
      put(.hex, at + [0, 0, -0.13], [0.14, 0.06, 0.14], metal, pitch: .pi / 2, trim: true)

    case .taximeter:
      // The meter, with a digit that is lit for each level, and the lamp of a taxi on it.
      let at = (m.slot(2) + m.slot(3)) / 2
      put(.cut, at + [0, 0.17, 0], [0.46, 0.34, 0.3], stone)
      put(.box, at + [0, 0.16, -0.152], [0.38, 0.2, 0.02], dark, own: true, trim: true)
      for one in 0..<level { put(.box, at + [step(one) * 0.11, 0.16, -0.165], [0.06, 0.13, 0.02], Palette.lamp, own: true, trim: true, glow: 0.9) }
      put(.cut, at + [0, 0.42, 0], [0.34, 0.16, 0.16], Palette.light, own: true, trim: true, glow: 0.7)
    }
  }

  /// A pole on the deck, to the left, in the middle or to the right.
  private mutating func pole(_ side: Float, high: Float) -> SIMD3<Float> {
    let at: SIMD3<Float> = [side * mounts.bedWide * 0.4, mounts.deck, mounts.poles]
    put(.box, at + [0, 0.02, 0], [0.16, 0.05, 0.16], Palette.metal)
    bar(at, at + [0, high, 0], 0.06, Palette.metal)
    return at
  }
}
