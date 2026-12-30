import Driving
import Foundation
import Shapes

/// What each upgrade is on the car: a real thing, as many of them as its level, at the place where it works.
extension Car {
  mutating func add(_ change: Change, _ level: Int) {
    let count = Float(level)
    let (stone, metal, dark) = (Palette.stone, Palette.metal, Palette.tyre)
    let m = mounts
    let (doing, clock) = (doing, doing.clock)
    // From -1 to 1, to the right.
    let steer = stance.steer / 0.45
    switch change {
    // MARK: Wheels
    // More tyres are drawn with the wheels.
    case .steering: break
    case .splash:
      // Mudflaps, with a drop for each level.
      for wheel in m.wheels where wheel.z < 0 {
        let at: SIMD3<Float> = [wheel.x + (wheel.x < 0 ? -0.05 : 0.05), wheel.size * 0.42, wheel.z - wheel.size * 0.5 - 0.1]
        let wide = max(wheel.wide + 0.1, 0.4)
        let blown = 0.12 + 0.3 * doing.speed + 0.06 * doing.speed * sin(clock * 21 + wheel.x)
        // Below the tail lamps, which they would hide.
        group(Transform(at: at + [0, 0.1, 0], pitch: blown, scale: [1, 0.8, 1])) { car in
          car.put(.box, [0, 0, 0], [wide + 0.04, 0.06, 0.07], metal)
          car.put(.box, [0, -0.24, 0], [wide, 0.46, 0.035], dark, own: true)
          for drop in 0..<level {
            // Each lower than the last, as they fall.
            let step = Float(drop) - (count - 1) / 2
            car.put(.drop, [step * 0.12, -0.23 - step * 0.09, -0.035], [0.11, 0.18, 0.06], stone, trim: true, glow: doing.isWeather ? 0.5 : 0)
          }
        }
      }
    case .tripod:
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

    // MARK: Under and over the car
    case .springs:
      isSprung = false
      for wheel in m.wheels {
        let side: Float = wheel.x < 0 ? -1 : 1
        let x = wheel.x == 0 ? 0 : side * min(0.46, abs(wheel.x) - wheel.wide / 2 - 0.15)
        let from = wheel.size / 2 + 0.03, to = m.bumper.y + up + 0.12
        let coils = level + 1
        for coil in 0..<coils {
          let y = from + (to - from) * (Float(coil) + 0.5) / Float(coils)
          put(.drum, [x, y, wheel.z - 0.02], [0.3, 0.05, 0.3], stone, roll: 0.12 * side)
        }
        bar([x, from, wheel.z], [x, to, wheel.z], 0.1, dark, own: true, trim: true)
      }
      isSprung = true
    case .lamps:
      // One bar over the windscreen, with a piece that is lit for each level. Round ones beside each other would be two eyes.
      let (at, each) = (m.hoop * [0, 1, 1] + [0, 0.13, 0], min(0.34, m.hoop.x * 1.9 / 3))
      put(.box, at, [each * 3 + 0.08, 0.2, 0.12], metal)
      for side in [Float(-1), 1] { put(.box, at + [side * each, -0.12, -0.02], [0.07, 0.1, 0.08], metal, trim: true) }
      for lamp in 0..<level {
        let x = (Float(lamp) - (count - 1) / 2) * each
        put(.box, at + [x, 0, 0.055], [each - 0.02, 0.13, 0.04], Palette.light, own: true, trim: true, glow: 1.1 + 2 * (stance.parts[.lamps]?.shine ?? 0))
        // The light that comes out at the back, by which they are known from there.
        put(.box, at + [x, 0.02, -0.06], [each - 0.02, 0.045, 0.02], Palette.light, own: true, trim: true, glow: 0.8)
      }
    case .wings:
      // Feathers, spread as on a bird that is seen from behind. They are held up on the road, and out when the car glides.
      for side in [Float(-1), 1] {
        for feather in 0..<level {
          let fan = Float(feather) * 0.33 + 0.3 - (stance.parts[.wings]?.give ?? 0)
          let long = 1.25 - 0.16 * Float(feather)
          group(Transform(at: [side * m.wing.x, m.wing.y - 0.04, m.wing.z - 0.12 + 0.05 * Float(feather)], turn: side < 0 ? .pi : 0, pitch: side * 0.75)) { car in
            car.group(Transform(at: .zero, roll: fan)) { car in
              car.put(.feather, [long / 2, 0, 0], [long, 0.3, 0.045], stone)
              car.put(.box, [long * 0.42, 0, 0], [long * 0.8, 0.035, 0.07], metal, trim: true)
            }
          }
        }
      }
    case .sail:
      let at = roof(.sail) ?? m.hoop
      let lean = max(-0.5, min(0.5, doing.wind * 0.06))
      put(.box, at + [0, 0.03, 0], [0.34, 0.06, 0.34], metal)
      bar(at, at + [0, level > 2 ? 1.4 : 1.12, 0], 0.07, metal)
      for sail in 0..<level {
        // The first two are on each their side of the mast, and the third is a small one over them.
        let side: Float = sail == 1 ? -1 : 1
        let (wide, high, low): (Float, Float, Float) = [(0.62, 0.86, 0.16), (0.46, 0.7, 0.16), (0.36, 0.34, 1.02)][sail]
        group(Transform(at: at + [0, low, 0], turn: 0.25 + lean)) { car in
          car.put(.ramp, [side * (wide / 2 + 0.05), high / 2, 0], [wide, high, 0.04], stone, turn: side < 0 ? .pi : 0, own: true)
          car.put(.box, [side * (wide / 2 + 0.03), -0.02, 0], [wide, 0.05, 0.06], metal)
        }
      }
    case .camper:
      let at = (roof(.camper) ?? m.hoop) + [0, 0, -0.12]
      let wide = [0.8, 0.54, 0.4][min(level, 3) - 1] as Float
      put(.box, at + [0, 0.03, 0], [1.1, 0.05, 0.54], metal)
      for tent in 0..<level {
        let x = (Float(tent) - (count - 1) / 2) * (wide - 0.02)
        let high = 0.24 + wide * 0.3
        put(.gable, at + [x, 0.05 + high / 2, 0], [wide, high, 0.52], Self.sackcloth, own: true)
        put(.gable, at + [x, 0.05 + high * 0.33, -0.262], [wide * 0.36, high * 0.62, 0.02], Palette.light, own: true, trim: true, glow: 0.5)
        put(.box, at + [x, 0.05 + high, 0], [0.05, 0.05, 0.6], metal)
      }

    // MARK: Behind
    case .turbo:
      // Pipes under the bumper, with fire in them, each lower than the last. Two at one height would be eyes.
      for pipe in 0..<level {
        let at: SIMD3<Float> = [-0.2 - Float(pipe) * 0.165, m.bumper.y - 0.13 - 0.055 * Float(pipe), m.bumper.z]
        put(.drum, at + [0, 0, 0.02], [0.155, 0.42, 0.155], metal, pitch: .pi / 2)
        let long = 0.16 + 0.12 * doing.speed + 0.6 * doing.boost + 0.03 * sin(clock * 40 + Float(pipe) * 2)
        put(.flame, at + [0, 0, -0.17 - long / 2], [0.13, long, 0.13], Self.fire, pitch: -.pi / 2, own: true, trim: true, glow: 1.5)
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
          car.put(.box, .zero, [1.5, 0.055, 0.34], Palette.lichen, glow: doing.isInside ? 0.5 : 0)
        }
      }
    case .streak:
      // A board as the one behind those who mend roads: an arrow is lit for each landing in the row.
      let at = m.tail + [0, -0.13, -0.05]
      let apart = min(0.2, (m.tailLamps * 2 - 0.3) / count)
      put(.cut, at, [apart * count + 0.1, 0.27, 0.05], dark, own: true)
      put(.box, at + [0, -0.095, -0.03], [apart * count + 0.04, 0.035, 0.03], metal)
      let shown = max(doing.fresh(.streak, 1) > 0 ? count : 0, (doing.share(.streak) * count).rounded(.up))
      for arrow in 0..<level {
        let isLit = doing.shares[.streak] == nil || shown > Float(arrow)
        let x = (Float(arrow) - (count - 1) / 2) * apart
        put(.gable, at + [x, -0.02, -0.035], [apart * 0.72, 0.1, 0.03], isLit ? Palette.light : metal, roll: .pi, own: isLit, trim: true, glow: isLit ? 1.2 : 0)
        put(.box, at + [x, 0.065, -0.035], [apart * 0.26, 0.08, 0.03], isLit ? Palette.light : metal, own: isLit, trim: true, glow: isLit ? 1.2 : 0)
      }
    case .dynamo:
      // A battery, with a bar for each level that fills.
      let at = m.corner * [-1, 1, 1] + [0, 0.24, 0]
      arm(-1)
      put(.cut, at, [0.36, 0.3, 0.24], dark, own: true)
      put(.cut, at + [0, 0.15, 0], [0.38, 0.06, 0.26], metal)
      // One behind the other, so that they are not two eyes.
      for side in [Float(-1), 1] { put(.box, at + [-0.08, 0.21, side * 0.08], [0.09, 0.07, 0.07], side < 0 ? Palette.lamp : metal, own: side < 0, trim: true) }
      let fresh = doing.fresh(.dynamo, 1)
      for bar in 0..<level {
        let isFull = max(doing.share(.dynamo), fresh > 0 ? 1 : 0) * count > Float(bar) + 0.02
        put(
          .box, at + [(Float(bar) - (count - 1) / 2) * 0.1, -0.02, -0.125], [0.07, 0.17, 0.03], isFull ? Palette.lichen : metal, own: isFull,
          trim: true, glow: isFull ? 0.7 + fresh : 0)
      }
    case .priority:
      // Bags that lie folded in their covers behind the cab. At a fall they are full of air in a moment, and go down again.
      let apart = min(0.42, m.bedWide / 3)
      for one in 0..<level {
        let at = SIMD3<Float>((Float(one) - (count - 1) / 2) * apart, m.deck, m.bag)
        put(.cut, at + [0, 0.08, 0], [apart - 0.05, 0.16, 0.24], stone)
        put(.box, at + [0, 0.165, 0], [0.05, 0.02, 0.25], dark, own: true, trim: true)
        guard full > 0.02 else { continue }
        // With a seam around it, as in a pillow.
        let (wide, high) = ((apart + 0.03) * (0.6 + 0.4 * full), 0.56 * full)
        put(.pillow, at + [0, 0.15 + high / 2, 0], [wide, high, 0.32], Palette.stone, own: true, trim: true, glow: 0.35)
      }
    case .towing:
      // A chain with a hook behind the car. It is taut as long as it can take a fall.
      let from = m.hook
      let glow: Float = doing.isTowed ? 0.25 : 0
      put(.box, from + [0, 0, 0.04], [0.14, 0.1, 0.18], dark, own: true)
      // It hangs right under the bumper, where the eye behind still sees all of it.
      // While the car is let down in it, it is pulled up over the back, and then it falls down again.
      let pulled = stance.hook.map { max(0, 1 - $0 / 3.6) } ?? 0
      group(Transform(at: from, pitch: 0.4 + (.pi - 0.4) * pulled, roll: 0.14 * sin(clock * 3) * doing.speed * (1 - pulled))) { car in
        for link in 0..<level {
          let y = -0.05 - 0.085 * Float(link)
          if link.isMultiple(of: 2) { car.put(.ring, [0, y, 0], [0.11, 0.12, 0.05], stone) } else { car.put(.box, [0, y, 0], [0.04, 0.12, 0.1], stone) }
        }
        let low = -0.03 - 0.085 * count
        car.bar([0, low, 0], [0.12, low - 0.1, 0], 0.07, stone)
        car.put(.arch, [0.01, low - 0.17, 0], [0.28, 0.16, 0.08], stone, roll: .pi, glow: glow)
        car.put(.cone, [-0.105, low - 0.06, 0], [0.1, 0.1, 0.08], stone, trim: true)
      }

    // MARK: On the wheels and the sides
    case .rocket:
      // Wide square bells under the car, that point down and back, and a little out behind so that they are seen from there. They
      // are dark, and burn for a moment at a jump in the air: paler and much longer than what comes out of the pipes.
      let fresh = doing.fresh(.rocket, 0.5)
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
    case .airjump:
      // A bottle of air for each jump that can be made in the air. It is blown out under the car, and an empty one goes dark.
      let at = m.rear * [-1, 1, 1]
      let left = doing.airJumpsLeft ?? level
      let fresh = doing.fresh(.airjump, 0.5)
      let apart: Float = 0.2
      put(.box, at + [0, 0.05, 0], [apart * count + 0.06, 0.06, 0.26], dark, own: true)
      put(.box, at + [0, 0.33, 0], [apart * count + 0.04, 0.05, 0.22], metal)
      for one in 0..<level {
        let place = at + [(Float(one) - (count - 1) / 2) * apart, 0, 0]
        let isLeft = one < left
        put(.drum, place + [0, 0.32, 0], [0.18, 0.5, 0.18], stone)
        put(.drum, place + [0, 0.595, 0], [0.13, 0.06, 0.13], stone, trim: true)
        put(.drum, place + [0, 0.65, 0], [0.055, 0.08, 0.055], metal, trim: true)
        put(.box, place + [0, 0.69, 0], [0.14, 0.035, 0.045], Palette.lamp, own: true, trim: true)
        // Lit all the way around as long as there is air in it.
        put(.drum, place + [0, 0.46, 0], [0.187, 0.06, 0.187], isLeft ? Palette.light : dark, own: true, trim: true, glow: isLeft ? 0.7 : 0)
      }
      if fresh > 0 {
        let long = 1.1 * fresh
        put(.flame, at + [0, -0.1 - long / 2, -0.3], [0.4, long, 0.4], Palette.stone, roll: .pi, own: true, trim: true, glow: 0.8)
      }
    case .echo:
      // Horns that open to the back. Each calls once more.
      let at = m.front + [0.02, 0.16, 0]
      let fresh = doing.fresh(.echo, 0.9)
      // One over the other on a post. Beside each other they would be two eyes.
      bar(at + [0, -0.18, 0.17], at + [0, 0.29 * (count - 1), 0.17], 0.07, metal)
      for index in 0..<level {
        let size = 0.27 * (1 + 0.16 * fresh * abs(sin(clock * 9 + Float(index))))
        let place = at + [0, 0.29 * Float(index), 0]
        put(.cone, place, [size, 0.4, size], stone, pitch: .pi / 2)
        put(.drum, place + [0, 0, -0.205], [size * 0.7, 0.02, size * 0.7], dark, pitch: .pi / 2, own: true, trim: true)
        put(.drum, place + [0, 0, 0.17], [0.15, 0.16, 0.15], metal, pitch: .pi / 2, trim: true)
        if fresh > 0 {
          let far = 1 - fresh
          put(.arc, place + [0.1, 0, -0.3 - far * 0.7], [0.34 + far * 0.5, 0.34 + far * 0.5, 0.03], Palette.light, own: true, trim: true, glow: fresh * 1.2)
        }
      }
    case .piston:
      // An open engine. The next one goes down with each landing in the row, and all shoot up when it becomes a boost.
      let apart: Float = 0.24
      let at = m.side + [0.02, 0, 0]
      let share = doing.shares[.piston] ?? 0
      let shot = doing.fresh(.piston, 0.6)
      put(.cut, at + [0, -0.03, 0], [0.27, 0.2, apart * count + 0.06], metal)
      for one in 0..<level {
        let z = (Float(one) - (count - 1) / 2) * apart
        let idle = 0.035 * sin(clock * 9 + Float(one) * 2.1)
        let high = 0.24 - 0.14 * share + idle + 0.2 * shot
        put(.drum, at + [0, high * 0.6, z], [0.08, high, 0.08], dark, own: true, trim: true)
        put(.drum, at + [0, high + 0.07, z], [0.21, 0.15, 0.21], stone, glow: 0.6 * shot)
        put(.drum, at + [0, high + 0.08, z], [0.22, 0.03, 0.22], dark, own: true, trim: true)
      }
    case .brink:
      // Warning lights, as on a car that is in the way. They are dark, and turn as long as a part is lost, which is when they work.
      let at = m.side * [-1, 1, 1] - [0.02, 0, 0]
      let apart: Float = 0.27
      put(.box, at + [0, 0.22, 0], [0.16, 0.06, apart * count], metal)
      for end in level == 1 ? [Float(0)] : [Float(-1), 1] { put(.box, at + [0.02, 0.06, end * apart * (count - 1) / 2], [0.07, 0.3, 0.07], metal) }
      for lamp in 0..<level {
        let z = (Float(lamp) - (count - 1) / 2) * apart
        let turn = clock * 5 + Float(lamp) * 1.6
        put(.drum, at + [0, 0.27, z], [0.23, 0.06, 0.23], dark, own: true, trim: true)
        put(.drum, at + [0, 0.38, z], [0.2, 0.18, 0.2], Self.amber, own: true, glow: doing.isHurt ? 0.5 + 0.9 * max(0, sin(turn)) : 0)
        put(.cone, at + [0, 0.5, z], [0.2, 0.07, 0.2], Self.amber, own: true, trim: true, glow: doing.isHurt ? 0.5 : 0)
      }
    case .hopper:
      // It looks at the road for you: a drum on a foot for each level, with a window all around, where what is lit is where it
      // looks. When the car jumps by itself, all of it is lit, and a beam points at where it had to.
      let at = m.front * [-1, 1, 1]
      let seen = doing.fresh(.hopper, 0.6)
      put(.box, at + [0, 0.03, 0], [0.34, 0.06, 0.3], metal)
      put(.drum, at + [0, 0.1, 0], [0.12, 0.12, 0.12], metal, trim: true)
      for one in 0..<level {
        let middle = at + [0, 0.29 + 0.29 * Float(one), 0]
        let turn = clock * 5 * (one.isMultiple(of: 2) ? 1 : -1) + Float(one) * 2 + 0.8
        put(.drum, middle + [0, 0.1, 0], [0.34, 0.08, 0.34], stone)
        put(.drum, middle, [0.29, 0.13, 0.29], dark, own: true, trim: true)
        put(.drum, middle - [0, 0.1, 0], [0.34, 0.08, 0.34], stone)
        // One only: with two there would be one at each side now and then.
        group(Transform(at: middle, turn: turn)) { car in
          car.put(.box, [0, 0, 0.128], [0.16 + 0.1 * seen, 0.075, 0.05], Self.laser, own: true, trim: true, glow: 0.7 + seen)
        }
      }
      if seen > 0.3 {
        let from = at + [0, 0.29, 0.15]
        bar(from, from + [0.5, -1.1, 3.4], 0.035, Self.laser, own: true, trim: true, glow: 1.6)
      }

    // MARK: On the deck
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
    case .garage:
      // A toolbox with its lid off, and a tool for each level.
      let at = mounts.slot(2)
      let fresh = doing.fresh(.garage, 1.2)
      put(.cut, at + [0, 0.1, 0], [0.28, 0.2, 0.42], Self.rust, own: true)
      put(.box, at + [0, 0.205, 0], [0.29, 0.03, 0.43], metal)
      // A spanner, then a hammer, then a saw.
      let up = 0.22 * sin(fresh * .pi)
      for tool in 0..<level {
        group(Transform(at: at + [(Float(tool) - (count - 1) / 2) * 0.07, 0.12 + up, (Float(tool) - (count - 1) / 2) * -0.06], roll: (Float(tool) - (count - 1) / 2) * -0.13)) { car in
          car.put(.box, [0, 0.19, 0], [0.05, 0.36, 0.045], stone)
          switch tool {
          case 0:
            for side in [Float(-1), 1] { car.put(.box, [side * 0.06, 0.45, 0], [0.05, 0.12, 0.05], stone, trim: true) }
            car.put(.box, [0, 0.37, 0], [0.17, 0.07, 0.05], stone, trim: true)
          case 1: car.put(.cut, [0.02, 0.4, 0], [0.24, 0.1, 0.1], stone, trim: true)
          default: car.put(.ramp, [0.05, 0.32, 0], [0.16, 0.3, 0.03], stone, roll: .pi, trim: true)
          }
        }
      }
    case .hoarder:
      // Sacks with a nut on them. They are full when there is much in them.
      let at = mounts.slot(0)
      let full = 0.85 + 0.2 * min(1, doing.saved)
      for sack in 0..<level {
        let place = at + (sack < 2 ? [0, 0, (Float(sack) - (min(2, count) - 1) / 2) * -0.27] : [0, 0.26, 0])
        let high = 0.33 * full
        put(.sack, place + [0, high / 2, 0], [0.27 * full, high, 0.27 * full], Self.sackcloth, own: true)
        put(.drum, place + [0, high * 0.79, 0], [0.12, 0.04, 0.12], metal)
        put(.nut, place + [0, high * 0.4, -0.13 * full], [0.12, 0.12, 0.04], Nut.brass, own: true, trim: true)
      }
    case .scrap:
      // Weights of iron, that hold the car down. They glow as long as a part is lost, which is when they work.
      let at = mounts.slot(3) + [0.03, 0, 0]
      for one in 0..<level {
        let spot: SIMD2<Float> = level == 1 ? .zero : [0, (Float(one) - (count - 1) / 2) * -0.24]
        let size: Float = level == 1 ? 1.35 : 1
        let place = at + [spot.x, 0.05 * doing.landing, spot.y]
        for (step, wide) in [Float(0.27), 0.22, 0.16].enumerated() {
          put(.cut, place + [0, (0.045 + 0.075 * Float(step)) * size, 0], [wide * size, 0.09 * size, wide * 0.8 * size], stone, trim: step > 0, glow: doing.isHurt ? 0.4 : 0)
        }
        put(.arch, place + [0, 0.265 * size, 0], [0.13 * size, 0.1 * size, 0.05 * size], metal, trim: true)
      }

    // MARK: On poles
    case .junction:
      // A signpost.
      let at = pole(-1, high: 0.62 + 0.17 * count)
      for board in 0..<level {
        let side: Float = board.isMultiple(of: 2) ? -1 : 1
        let y = 0.6 + 0.17 * (count - 1 - Float(board))
        let place = at + [side * 0.06, y, -0.05]
        put(.box, place, [0.26, 0.13, 0.04], stone)
        put(.gable, place + [side * 0.18, 0, 0], [0.13, 0.1, 0.04], stone, roll: side * -.pi / 2, trim: true)
      }
    case .homing:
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
    case .monsoon:
      // What those who drive after storms have on the roof: cups that the wind turns, a row for each level.
      let at = pole(1, high: 0.56 + 0.24 * count)
      put(.cut, at + [0, 0.3, 0], [0.18, 0.24, 0.16], Palette.stone, own: true)
      for row in 0..<level {
        let turn = clock * (2 + 9 * doing.speed + abs(doing.wind)) * (row.isMultiple(of: 2) ? 1 : -1) + Float(row) * 0.6
        group(Transform(at: at + [0, 0.58 + 0.24 * Float(row), 0], turn: turn)) { car in
          car.put(.hex, .zero, [0.11, 0.08, 0.11], metal, trim: true)
          for arm in 0..<3 {
            car.group(Transform(at: .zero, turn: Float(arm) * 2 * .pi / 3)) { car in
              car.put(.box, [0.12, 0, 0], [0.22, 0.03, 0.03], metal, trim: true)
              car.put(.cone, [0.26, 0, 0], [0.17, 0.14, 0.17], stone, pitch: .pi / 2)
            }
          }
        }
      }

    // MARK: In front
    case .radar:
      // The box that stands by a road and looks at how fast one goes. It flashes when it is fast enough.
      let at = m.nose + [0.26, 0, 0.06]
      let fresh = doing.fresh(.radar, 0.4)
      bar(at - [0.26, 0, 0.02], at, 0.07, metal)
      bar(at, at + [0, 0.78, 0], 0.07, metal)
      put(.cut, at + [0, 0.9, 0], [0.3, 0.32, 0.2], stone, own: true)
      put(.drum, at + [0, 0.88, -0.105], [0.2, 0.03, 0.2], fresh > 0 ? Palette.light : dark, pitch: .pi / 2, own: true, trim: true, glow: 2 * fresh)
      put(.box, at + [0, 1.07, 0], [0.34, 0.05, 0.25], metal)
      // What it sends out, a wave for each level.
      for wave in 0..<level {
        let wide = 0.2 + 0.14 * Float(wave)
        put(.arc, at + [0, 1.13 + 0.09 * Float(wave), 0], [0.07, wide, 0.06], metal, roll: .pi / 2, glow: fresh)
      }
    case .toll:
      // A barrier, with a red band for each level. It goes up when there is something to take.
      let at = m.nose * [-1, 1, 1] + [-0.26, 0, 0.06]
      bar(at + [0.26, 0, -0.02], at, 0.07, metal)
      put(.cut, at + [0, 0.34, 0], [0.18, 0.72, 0.18], metal)
      let raised = 0.62 + 0.75 * sin(doing.fresh(.toll, 1) * .pi)
      group(Transform(at: at + [0, 0.66, -0.11], roll: -raised)) { car in
        let long = 0.36 + 0.19 * count
        car.put(.box, [-long / 2 + 0.1, 0, 0], [long, 0.1, 0.06], stone, own: true)
        for band in 0..<level { car.put(.box, [-0.2 - Float(band) * 0.19, 0, 0], [0.09, 0.105, 0.065], Palette.lamp, own: true, trim: true) }
        car.put(.hex, .zero, [0.15, 0.12, 0.15], metal, pitch: .pi / 2, trim: true)
      }
    case .rumble:
      // Feelers, that touch the edge before the wheels do.
      for feeler in 0..<level {
        let z = [m.bumper.z - 0.06, -m.bumper.z + 0.06, m.side.z][feeler]
        let isLit = doing.strips > 0
        let shake = isLit ? 0.05 * sin(clock * 60 + Float(feeler)) : 0
        for side in [Float(-1), 1] {
          let from: SIMD3<Float> = [side * m.wide * 0.44, m.bumper.y - 0.05, z]
          let knee = from + [side * 0.32, -0.02, 0]
          let tip = knee + [side * 0.2 + shake, -0.32 + shake, 0]
          bar(from, knee, 0.045, metal)
          bar(knee, tip, 0.04, metal, trim: true)
          put(.cut, tip, [0.11, 0.11, 0.11], isLit ? Palette.light : Palette.lamp, own: true, trim: true, glow: isLit ? 1 : 0.1)
        }
      }
    }
  }

  /// What holds a thing over a lamp, from the bumper.
  private mutating func arm(_ side: Float) {
    let foot: SIMD3<Float> = [side * (mounts.wide / 2 - 0.1), mounts.bumper.y, mounts.bumper.z]
    let top = SIMD3<Float>(foot.x, mounts.corner.y + 0.08, mounts.corner.z)
    bar(foot, top, 0.06, Palette.metal)
    bar(top, [side * (mounts.corner.x + 0.12), top.y, top.z], 0.06, Palette.metal)
  }

  /// A pole on the deck, to the left, in the middle or to the right.
  private mutating func pole(_ side: Float, high: Float) -> SIMD3<Float> {
    let at: SIMD3<Float> = [side * mounts.bedWide * 0.4, mounts.deck, mounts.poles]
    put(.box, at + [0, 0.02, 0], [0.16, 0.05, 0.16], Palette.metal)
    bar(at, at + [0, high, 0], 0.06, Palette.metal)
    return at
  }

  /// The place on the roof. A bus has two of them.
  private func roof(_ change: Change) -> SIMD3<Float>? {
    let all = Change.allCases.filter { $0.place == .roof && $0 != .wings && levels[$0] != nil }
    guard let index = all.firstIndex(of: change), !mounts.roofs.isEmpty else { return nil }
    return mounts.roofs[min(index, mounts.roofs.count - 1)]
  }
}
