import SceneKit

/// What an exercise stands on during a session: a round platform of rubber with the mark pressed
/// into its front. It turns with the body, and moves in and out with the exercise.
enum Platform {
  static let wide: Float = 8.6, high: Float = 0.3
  private static let rubber = SCNMaterial(), mark = SCNMaterial()

  static func make() -> SCNNode {
    let disc = SCNCylinder(radius: CGFloat(wide), height: CGFloat(high))
    disc.radialSegmentCount = 96
    disc.materials = [rubber]
    let node = SCNNode(geometry: disc)
    node.simdPosition.y = Space.ground - high / 2
    let logo = logo(4)
    logo.simdEulerAngles.x = -.pi / 2
    logo.simdPosition = V3(0, high / 2 + 0.02, wide - 2.7)
    node.addChildNode(logo)
    return node
  }
  /// The edge nearest the camera when the body is turned this way, for it to keep in the picture.
  static func edge(_ turn: Float) -> V3 {
    Turn(angle: turn, axis: V3(0, 1, 0)).act(V3(0, Space.ground - high, wide))
  }
  static func paint(dark: Bool) {
    for (one, light) in [(rubber, dark ? 0.17 : 0.66), (mark, dark ? 0.27 : 0.55)] {
      one.lightingModel = .physicallyBased
      one.roughness.contents = 1
      one.metalness.contents = 0
      one.diffuse.contents = Ink(white: light, alpha: 1)
    }
    mark.transparent.contents = drawn
    // Pressed into what it lies on, so it is never in front of anything.
    mark.writesToDepthBuffer = false
  }
  private static let drawn = Theatre.draw(512, 512) { context in
    context.translateBy(x: 0, y: 512)
    context.scaleBy(x: 1, y: -1)
    context.addPath(Logo().path(in: CGRect(x: 16, y: 16, width: 480, height: 480)).cgPath)
    context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.fillPath()
  }
  /// The mark, this wide, facing the way its node does.
  private static func logo(_ wide: Float) -> SCNNode {
    let plane = SCNPlane(width: CGFloat(wide), height: CGFloat(wide))
    plane.materials = [mark]
    let node = SCNNode(geometry: plane)
    (node.name, node.castsShadow) = ("mark", false)
    return node
  }
  /// Shows the plate with the mark on the machines that have a place for it.
  static func sign(_ gear: Gear) {
    gear.root.enumerateHierarchy { node, _ in
      guard node.name == Machine.sign else { return }
      // As far out as the plate, so the picture is not made larger for it.
      let mark = logo(2)
      mark.categoryBitMask |= Machine.far
      node.addChildNode(mark)
      node.parent!.isHidden = false
    }
  }
}
