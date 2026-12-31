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
    case .hydraulics:
      // The rams of a car that hops: one more beside each wheel behind, from the axle to the body, which hangs low on them.
      isSprung = false
      for wheel in m.wheels where wheel.z < 0 {
        let side: Float = wheel.x < 0 ? -1 : 1
        let z = wheel.z - wheel.size * 0.3, top = min(m.deck, wheel.size * 0.8 + 0.4) + up + 0.06 + stance.hang
        for ram in 0..<level {
          let x = side * (abs(wheel.x) + wheel.wide / 2 + 0.09 + 0.135 * Float(ram))
          put(.drum, [x, wheel.size * 0.52, z], [0.12, wheel.size * 0.62, 0.12], metal)
          put(.drum, [x, wheel.size * 0.8, z], [0.135, 0.05, 0.135], dark, own: true, trim: true)
          bar([x, wheel.size * 0.8, z], [x, top, z], 0.075, stone)
          put(.hex, [x, top, z], [0.12, 0.06, 0.12], metal, trim: true)
        }
        let out = side * (abs(wheel.x) + wheel.wide / 2 + 0.11 + 0.135 * (count - 1))
        bar([side * (abs(wheel.x) - 0.1), top - 0.06, z], [out, top - 0.06, z], 0.07, metal)
        bar([side * (abs(wheel.x) - 0.1), wheel.size / 2, z], [out, wheel.size / 2, z], 0.07, metal)
      }
      isSprung = true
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
    case .headlights:
      // One bar over the windscreen, with a piece that is lit for each level. Round ones beside each other would be two eyes.
      let (at, each) = (m.hoop * [0, 1, 1] + [0, 0.13, 0], min(0.34, m.hoop.x * 1.9 / 3))
      put(.box, at, [each * 3 + 0.08, 0.2, 0.12], metal)
      for side in [Float(-1), 1] { put(.box, at + [side * each, -0.12, -0.02], [0.07, 0.1, 0.08], metal, trim: true) }
      for lamp in 0..<level {
        let x = (Float(lamp) - (count - 1) / 2) * each
        put(.box, at + [x, 0, 0.055], [each - 0.02, 0.13, 0.04], Palette.light, own: true, trim: true, glow: 1.1 + 2 * (stance.parts[.headlights]?.shine ?? 0))
        // The light that comes out at the back, by which they are known from there.
        put(.box, at + [x, 0.02, -0.06], [each - 0.02, 0.045, 0.02], Palette.light, own: true, trim: true, glow: 0.8)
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

    case .nitro:
      // Bottles of gas that lie behind each other over the wheel, with a band around each.
      let at = m.rear * [-1, 1, 1]
      put(.box, at + [0, 0.05, 0], [0.3, 0.06, 0.4], dark, own: true)
      for one in 0..<level {
        group(Transform(at: at + [step(one) * 0.2, 0.36, 0], pitch: -0.4)) { car in
          car.put(.drum, .zero, [0.19, 0.5, 0.19], stone)
          car.put(.drum, [0, 0.06, 0], [0.197, 0.1, 0.197], Palette.lamp, own: true, trim: true)
          car.put(.drum, [0, 0.3, 0], [0.07, 0.12, 0.07], metal, trim: true)
          car.put(.box, [0.04, 0.35, 0], [0.16, 0.05, 0.06], metal, trim: true)
        }
      }
    case .gearbox:
      // A lever in its plate, and a longer one for each level.
      let at = m.slot(0)
      put(.cut, at + [0, 0.07, 0], [0.28, 0.14, 0.4], stone)
      for x in [Float(-0.08), 0, 0.08] { put(.box, at + [x, 0.142, 0], [0.03, 0.01, 0.3], dark, own: true, trim: true) }
      let high = 0.3 + 0.12 * count
      bar(at + [0, 0.12, 0], at + [-0.06, high, -0.06], 0.05, metal)
      put(.drum, at + [-0.06, high + 0.05, -0.06], [0.15, 0.14, 0.15], dark, own: true, trim: true)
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
    case .airBrake:
      // Flaps on the roof that stand up against the wind, one behind the other.
      guard let at = m.roofs.first else { break }
      put(.box, at + [0, 0.02, -0.06], [0.7, 0.04, 0.5], metal)
      for one in 0..<level {
        let z = -0.06 - step(one) * 0.2
        group(Transform(at: at + [0, 0.04, z], pitch: -0.45)) { car in
          car.put(.cut, [0, 0.17, 0], [0.84, 0.34, 0.045], stone)
          for x in [Float(-0.2), 0, 0.2] { car.put(.drum, [x, 0.18, -0.026], [0.11, 0.012, 0.11], dark, pitch: .pi / 2, own: true, trim: true) }
        }
      }

    case .chains:
      // Around each wheel, closer for each level.
      isSprung = false
      let links = 4 + 2 * level
      for wheel in m.wheels {
        for link in 0..<links {
          let turn = Float(link) / Float(links) * 2 * .pi
          group(Transform(at: [wheel.x, wheel.size / 2, wheel.z], pitch: turn)) { car in
            car.put(.box, [0, wheel.size / 2 + 0.005, 0], [wheel.wide + 0.05, 0.045, 0.06], stone, trim: link > 0)
            for side in [Float(-1), 1] { car.put(.box, [side * (wheel.wide / 2 + 0.015), wheel.size * 0.44, 0], [0.035, wheel.size * 0.13, 0.05], metal, trim: true) }
          }
        }
      }
      isSprung = true
    case .gps:
      // The pin from a map, on a pole. One more ring around its foot for each level.
      let at: SIMD3<Float> = [-m.bedWide * 0.4, m.deck, m.poles]
      bar(at, at + [0, 0.62, 0], 0.05, metal)
      put(.gable, at + [0, 0.74, 0], [0.34, 0.34, 0.1], Palette.lamp, roll: .pi, own: true)
      put(.drum, at + [0, 0.97, 0], [0.42, 0.12, 0.42], Palette.lamp, pitch: .pi / 2, own: true)
      put(.drum, at + [0, 0.97, 0], [0.17, 0.14, 0.17], stone, pitch: .pi / 2, own: true, trim: true)
      for one in 0..<level { put(.drum, at + [0, 0.03 + 0.09 * Float(one), 0], [0.3 - 0.06 * Float(one), 0.05, 0.3 - 0.06 * Float(one)], stone, trim: one > 0) }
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
