import SceneKit
import simd

/// Z rises from the head while it sleeps, one after the other. Each grows, sways and fades.
final class Snore {
  let root = SCNNode()
  private let nodes: [SCNNode]
  private static let count = 3, long: Float = 5
  /// Where it comes out, from the head and in the directions of the room, and how far it goes.
  private static let out = V3(0.9, 1.5, 0.4), way = V3(1.1, 2.9, 0)
  /// A body that stands has less room above it, so they go beside its head.
  private let isBeside: Bool
  /// A time when all of them are seen, for somebody who does not want motion.
  static let still = long * 1.2

  /// So the picture has room for all of it.
  static func room(from head: V3) -> [V3] {
    [V3(-0.6, 0, 0), V3(0.6, 0, 0), V3(0, 0.6, 0)].map { head + out + way + $0 }
  }

  init(isBeside: Bool = false) {
    self.isBeside = isBeside
    nodes = (0..<Self.count).map { _ in
      // Text this small is drawn with too few corners, so it is made large first.
      let text = SCNText(string: "Z", extrusionDepth: 1)
      text.font = .systemFont(ofSize: 16, weight: .semibold)
      text.flatness = 0.1
      text.materials = [SCNMaterial()]
      text.firstMaterial!.lightingModel = .constant
      let (low, high) = (V3(text.boundingBox.min), V3(text.boundingBox.max))
      let glyph = SCNNode(geometry: text)
      glyph.simdPivot.columns.3 = SIMD4((low + high) / 2, 1)
      glyph.simdScale = V3(repeating: 1.1 / (high.y - low.y))
      glyph.castsShadow = false
      let node = SCNNode()
      node.addChildNode(glyph)
      node.constraints = [SCNBillboardConstraint()]
      node.opacity = 0
      return node
    }
    nodes.forEach(root.addChildNode)
  }

  func rise(from head: V3, after clock: Float) {
    let (out, way) = isBeside ? (V3(1.3, -0.5, 0.4), V3(1.9, 1.3, 0)) : (Self.out, Self.way)
    for (i, node) in nodes.enumerated() {
      let age = clock / Self.long - Float(i) / Float(Self.count)
      let x = age - age.rounded(.down)
      let sway = sin(x * 2 * .pi)
      node.simdPosition = head + out + way * x + V3(0.25 * sway, 0, 0)
      node.simdScale = V3(repeating: (0.35 + 0.65 * x) * (isBeside ? 0.72 : 1))
      node.childNodes[0].simdOrientation = about(V3(0, 0, 1), 12 * sway)
      node.opacity = age < 0 ? 0 : CGFloat(min(1, x / 0.15, (1 - x) / 0.35))
    }
  }
  func paint(dark: Bool) {
    for node in nodes {
      node.childNodes[0].geometry!.firstMaterial!.diffuse.contents = Ink(
        white: dark ? 0.85 : 0.35, alpha: 1)
    }
  }
  func leave(_ share: Float) {
    root.opacity = CGFloat(1 - share)
    if share >= 1 { root.removeFromParentNode() }
  }
}
