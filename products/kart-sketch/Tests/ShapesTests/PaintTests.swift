import Foundation
import Testing

@testable import Shapes

/// The hue in degrees and the chroma of a colour in OKLab, which is how the eye sees them.
private func seen(_ bytes: SIMD4<UInt8>) -> (hue: Float, chroma: Float) {
  let light = linear(UInt32(bytes.x) << 16 | UInt32(bytes.y) << 8 | UInt32(bytes.z))
  let cones = SIMD3<Float>(
    light.dot([0.41222, 0.53633, 0.05145]), light.dot([0.2119, 0.6807, 0.1074]),
    light.dot([0.0883, 0.28172, 0.62998]))
  let roots = SIMD3(cbrt(cones.x), cbrt(cones.y), cbrt(cones.z))
  let (a, b) = (roots.dot([1.97800, -2.42859, 0.45059]), roots.dot([0.0259, 0.78277, -0.80868]))
  return (atan2(b, a) * 180 / .pi, (a * a + b * b).squareRoot())
}

/// `STYLE.md`: shade moves in hue and keeps its chroma, and nothing is grey.
@Test(arguments: [0xF48FB0, 0xFFAE92, 0x8E6BD1, 0x5BC7C0, 0x2BB5C4, 0x3464B8, 0xF2A65A, 0xE583AE] as [UInt32])
func shadeIsAnotherColour(hex: UInt32) {
  let paint = Paint(hex)
  let (base, shade) = (seen(paint.base), seen(paint.shade))
  #expect(shade.chroma > 0.06 && base.chroma > 0.06)
  #expect(shade.chroma > base.chroma * 0.6)
}

@Test func paintsGoOverInEachOther() {
  #expect(Paint.mix([.enamel, .robe, .cream], [0, 1, 0]) == .robe)
  let between = Paint.mix([Paint(0x000000), Paint(0xFFFFFF), .cream], [0.5, 0.5, 0])
  #expect(between.base == [128, 128, 128, 255])
}

/// Most of each surface is calm, and it still has light and shade in it.
@Test(arguments: Material.allCases) func paintingsHaveThreeValues(material: Material) throws {
  let painting = Painting.all[Int(material.rawValue)]
  #expect(painting.levels.count == 10)
  #expect(painting.levels.last?.count == 1)
  guard material != .plain else { return }
  let values = try #require(painting.levels.first).map { Float($0.x) / 127.5 - 1 }
  let share = 1 / Float(values.count)
  #expect(Float(values.count { abs($0) < 0.35 }) * share >= 0.6)
  if material != .hem, material != .lamp { #expect(values.contains { $0 > 0.25 }) }
  #expect(values.contains { $0 < -0.1 })
}

@Test func aCornerIsDarkerThanAFreeSide() {
  var step = Mesh.roundedBox(size: [4, 0.2, 4])
  step.add(.roundedBox(), at: Transform(at: [0, 0.6, 0]))
  let baked = step.baked()
  func value(near place: SIMD3<Float>) -> Float {
    baked.vertices.min { ($0.position - place).length < ($1.position - place).length }?.value ?? 0
  }
  #expect(value(near: [0, 0.2, -0.5]) < value(near: [0, 1, -0.5]) - 0.2)
}
