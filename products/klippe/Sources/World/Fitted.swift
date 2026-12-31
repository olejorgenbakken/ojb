import Driving
import Foundation
import Shapes

/// What each of the 17 upgrades is on the car. Those that were there under another name are drawn as they were, and the others have the
/// place of one that goes.
extension Car {
  mutating func add(_ upgrade: Upgrade, _ level: Int) {
    let count = Float(level)
    let (stone, metal, dark) = (Palette.stone, Palette.metal, Palette.tyre)
    let m = mounts
    /// From -1 to 1, or 0 when there is one only.
    func step(_ one: Int) -> Float { Float(one) - (count - 1) / 2 }
    switch upgrade {
    case .turbo: add(Change.turbo, level)
    case .hydraulics: add(Change.tripod, level)
    case .jets: add(Change.rocket, level)
    case .headlights: add(Change.lamps, level)
    case .spoiler: add(Change.spoiler, level)
    case .magnet: add(Change.magnet, level)
    case .satnav: add(Change.homing, level)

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
}
