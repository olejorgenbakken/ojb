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
      (road, strata) = (SIMD3(hex: 0xFFF1D2), colours([0xDD8650, 0xC2603F, 0x93424A, 0x6A2F48]))
      (cap, ground, ring) = (SIMD3(hex: 0xD07A4A), SIMD3(hex: 0x5C2A45), SIMD3(hex: 0x8F4A5C))
      sky = colours([0x241C38, 0xE79A5C, 0xDAA080, 0x8FBBBF])
    case .forest:
      (road, strata) = (SIMD3(hex: 0xF6F0DC), colours([0x9A8F6A, 0x6F7358, 0x4C5F52, 0x33474A]))
      (cap, ground, ring) = (SIMD3(hex: 0x6E8A5C), SIMD3(hex: 0x18323A), SIMD3(hex: 0x4A6E70))
      sky = colours([0x14233A, 0xD69A76, 0xA9B582, 0x88B4AD])
    case .peaks:
      (road, strata) = (SIMD3(hex: 0xFFF6E2), colours([0x8198A4, 0x5F7481, 0x465A68, 0x34454F]))
      (cap, ground, ring) = (SIMD3(hex: 0x9DB0BA), SIMD3(hex: 0x263B4A), SIMD3(hex: 0x587385))
      sky = colours([0x1A2138, 0xC795A2, 0xA3A6C8, 0x93A9B4])
    }
    edge = ground
  }

  /// What the car is made of, and the marks on it. The same in all places.
  static let lichen = SIMD3<Float>(hex: Brand.lichen)
  static let moss = SIMD3<Float>(hex: 0x6F7D2A)
  static let stone = SIMD3<Float>(hex: Brand.paleStone)
  static let metal = SIMD3<Float>(hex: 0x8C7C8E)
  static let tyre = SIMD3<Float>(hex: 0x25262B)
  static let lamp = SIMD3<Float>(hex: 0xB8252F)
  static let evening = SIMD3<Float>(hex: Brand.evening)
  /// What the air is full of in dust.
  static let sand = SIMD3<Float>(hex: 0xD9B384)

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
