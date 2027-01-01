import Driving
import Foundation
import Shapes

/// The few colours of a place. The light of the hour changes them, and nothing large is as pale as the road.
struct Palette {
  let road: SIMD3<Float>
  /// The layers of the rock, from the lightest. The first is also what is painted on the road.
  let strata: [SIMD3<Float>]
  /// On top of the rock that nobody drives on.
  let cap: SIMD3<Float>
  /// The ground, which is water in most places.
  let ground: SIMD3<Float>
  /// Where to jump, and the shadow of the car: the darkest there is.
  let edge: SIMD3<Float>
  let ring: SIMD3<Float>
  /// Where it meets the water: at night, with the sun low, a little higher as in the morning, and high.
  private let sky: [SIMD3<Float>]

  init(_ biome: Biome) {
    func colours(_ all: [UInt32]) -> [SIMD3<Float>] { all.map { SIMD3(hex: $0) } }
    switch biome {
    case .canyon:
      (road, strata) = (SIMD3(hex: 0xFBF1E2), colours([0xDC8C72, 0xC06556, 0x984656, 0x5C3456]))
      (cap, ground, ring) = (SIMD3(hex: 0xCC7A62), SIMD3(hex: Brand.deepWater), SIMD3(hex: 0x6E5A82))
      sky = colours([0x1E1D3A, 0xE09A82, 0xD2A66C, 0x86BECD])
    case .desert:
      (road, strata) = (SIMD3(hex: 0xFFF3DA), colours([0xDD8650, 0x7A4A3A, 0x5C3A38, 0x8C5A40]))
      (cap, ground, ring) = (SIMD3(hex: 0xAE6838), SIMD3(hex: 0x9C5A34), SIMD3(hex: 0xC07C4C))
      sky = colours([0x241C38, 0xE79A5C, 0xDAA080, 0x8FBBBF])
    case .forest:
      (road, strata) = (SIMD3(hex: 0xF6F0DC), colours([0x9A8F6A, 0x6B4A3C, 0x4E3634, 0x7C5A44]))
      (cap, ground, ring) = (SIMD3(hex: 0x5E7A46), SIMD3(hex: 0x3E5A3C), SIMD3(hex: 0x5E7A46))
      sky = colours([0x14233A, 0xD69A76, 0xA9B582, 0x8FB496])
    case .peaks:
      (road, strata) = (SIMD3(hex: 0xFFF6E2), colours([0x5E7186, 0x566A7E, 0x47586C, 0x44566E]))
      // Snow in the shade of the hour, clouds, and the lightest of them.
      (cap, ground, ring) = (SIMD3(hex: 0x93A9BD), SIMD3(hex: 0x6B8298), SIMD3(hex: 0x7E95AA))
      sky = colours([0x1A2138, 0xD79AA0, 0xA3A6C8, 0x7FA9CC])
    case .sea:
      (road, strata) = (SIMD3(hex: 0xFBF1E2), colours([0xC06556, 0x6E5A82, 0x4A3E5C, 0x8C7C8E]))
      (cap, ground, ring) = (SIMD3(hex: 0x6E5A82), SIMD3(hex: 0x24485E), SIMD3(hex: 0x6C88A6))
      sky = colours([0x14183A, 0xE8A488, 0xC4AEB8, 0x8CB8CC])
    case .roofs:
      (road, strata) = (SIMD3(hex: 0xFBF1E2), colours([0xB8564A, 0x9A4450, 0xB56C50, 0x7C3C50]))
      (cap, ground, ring) = (SIMD3(hex: 0x7C6C80), SIMD3(hex: Brand.deepWater), SIMD3(hex: 0x6E5A82))
      sky = colours([0x1E1D3A, 0xE8A486, 0xD0AE98, 0x8FB6C4])
    case .sky:
      // Clouds with the evening in them, from the lightest, and at last what is far down.
      (road, strata) = (SIMD3(hex: 0xFFF6E8), colours([0xB49CB4, 0x9A90BA, 0x8E98C4, 0xA89EC0]))
      (cap, ground, ring) = (SIMD3(hex: 0xBAAEB2), SIMD3(hex: 0x3F78A8), SIMD3(hex: 0xA58CB4))
      sky = colours([0x1C1F4A, 0xF0A07C, 0xB9A4CC, 0x3E88BE])
    case .mine:
      // Rust, timber and rock.
      (road, strata) = (SIMD3(hex: 0xFBF1E2), colours([0xA8643A, 0x6E4A38, 0x4A3638, 0x7E5638]))
      (cap, ground, ring) = (SIMD3(hex: 0x82685E), SIMD3(hex: 0x1A151C), SIMD3(hex: 0x2A2430))
      sky = colours([0x0C090E, 0x0C090E, 0x0C090E, 0x0C090E])
    case .nightCity:
      (road, strata) = (SIMD3(hex: 0xFBF1E2), colours([0x6A5AA0, 0x46407A, 0x34305E, 0x5A3E78]))
      (cap, ground, ring) = (SIMD3(hex: 0x46407A), SIMD3(hex: 0x17152E), SIMD3(hex: 0x34305E))
      sky = colours([0x4A2458, 0x4A2458, 0x4A2458, 0x4A2458])
    case .moon:
      (road, strata) = (SIMD3(hex: 0xFFF8EC), colours([0x8E8C92, 0x6E6C76, 0x504E5A, 0x7C7A84]))
      (cap, ground, ring) = (SIMD3(hex: 0x8A8892), SIMD3(hex: 0x7A7884), SIMD3(hex: 0x504E5A))
      sky = colours([0x030308, 0x030308, 0x030308, 0x030308])
    case .harbour:
      // Concrete, steel, and water that oil has made dark.
      (road, strata) = (SIMD3(hex: 0xFBF1E2), colours([0x8C8686, 0x66666E, 0x484C56, 0x746E72]))
      (cap, ground, ring) = (SIMD3(hex: 0x77747A), SIMD3(hex: 0x22323E), SIMD3(hex: 0x4E6474))
      sky = colours([0x181B30, 0xDC9C80, 0xC0AEA8, 0x8CAFBC])
    case .beach:
      // Wood that the sun has worn, and shallow water.
      (road, strata) = (SIMD3(hex: 0xFFF5E2), colours([0x9A8068, 0x74604F, 0x5A4C46, 0x84705C]))
      (cap, ground, ring) = (SIMD3(hex: 0xB4905F), SIMD3(hex: 0x2C6474), SIMD3(hex: 0x6FA0A4))
      sky = colours([0x17203E, 0xE8A682, 0xCEB292, 0x86BCCC])
    case .fjord:
      // Wet rock, grass, and deep water.
      (road, strata) = (SIMD3(hex: 0xFBF3E2), colours([0x77808A, 0x646E78, 0x4E5862, 0x59636C]))
      (cap, ground, ring) = (SIMD3(hex: 0x64804A), SIMD3(hex: 0x1E3F4C), SIMD3(hex: 0x50727E))
      sky = colours([0x141E36, 0xD09C90, 0xA8B0B4, 0x86AABC])
    case .swamp:
      // Roots, moss, and water that leaves have made brown.
      (road, strata) = (SIMD3(hex: 0xF8F0D8), colours([0x85705C, 0x64524A, 0x4A3E3C, 0x74624C]))
      (cap, ground, ring) = (SIMD3(hex: 0x6C7C3E), SIMD3(hex: 0x2C3326), SIMD3(hex: 0x59624A))
      sky = colours([0x141F2A, 0xC89A70, 0xA8AC80, 0x93A88C])
    case .ruins:
      // Old stone with a little moss in it.
      (road, strata) = (SIMD3(hex: 0xFBF2DE), colours([0x9A8C70, 0x857860, 0x5C5648, 0x776C58]))
      (cap, ground, ring) = (SIMD3(hex: 0x66803C), SIMD3(hex: 0x40542C), SIMD3(hex: 0x66803C))
      sky = colours([0x17243A, 0xDC9C74, 0xBAB488, 0x8EB49C])
    }
    edge = biome == .canyon ? ground : strata[2] * 0.6
  }

  /// What the car is made of, and the marks on it. The same in all places.
  static let lichen = SIMD3<Float>(hex: Brand.lichen)
  static let moss = SIMD3<Float>(hex: 0x6F7D2A)
  static let stone = SIMD3<Float>(hex: Brand.paleStone)
  static let rock = SIMD3<Float>(hex: Brand.rock)
  static let metal = SIMD3<Float>(hex: 0x8C7C8E)
  static let tyre = SIMD3<Float>(hex: 0x25262B)
  static let lamp = SIMD3<Float>(hex: 0xB8252F)
  static let evening = SIMD3<Float>(hex: Brand.evening)
  /// What shines when it gets dark: lamps and windows.
  static let light = SIMD3<Float>(hex: 0xF0C070)
  /// What shines in the sea.
  static let seaglow = SIMD3<Float>(hex: 0x3FD0C0)
  /// What the air is full of in dust.
  static let sand = SIMD3<Float>(hex: 0xD9B384)

  /// What is beside the road keeps a trace of its colour at night, so that no place looks like another. The road does not.
  static func atNight(_ colour: SIMD3<Float>, dark: Float) -> SIMD3<Float> {
    colour + (SIMD3(repeating: colour.brightness) - colour) * 0.5 * dark
  }

  /// `altitude` is that of the sun.
  func sky(at altitude: Double) -> SIMD3<Float> {
    var now = sky[0]
    for (next, (from, to)) in zip(sky.dropFirst(), [(-10.0, 0.0), (7, 12), (14, 28)]) {
      now += (next - now) * Float(max(0, min(1, (altitude - from) / (to - from))))
    }
    return now
  }
}

extension SIMD3 where Scalar == Float {
  /// Red, green and blue as on a screen, given without its curve.
  init(hex: UInt32) {
    self.init()
    for channel in 0..<3 {
      let one = Float((hex >> (16 - 8 * UInt32(channel))) & 255) / 255
      self[channel] = one <= 0.04045 ? one / 12.92 : Float(pow(Double((one + 0.055) / 1.055), 2.4))
    }
  }

  /// How bright the eye finds it.
  var brightness: Float { dot([0.2126, 0.7152, 0.0722]) }
}
