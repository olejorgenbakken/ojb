import SceneKit

/// What the equipment is made of. In dark the things stay dark, and their edges catch the light.
/// The pictures have a texture too, from `body/grain.swift`. A figure that moves goes without it,
/// since a squat took 28 ms a picture with it and 24 without.
enum Finish: Float {
  case plain, paint, rubber, leather, knurl, cast, cord

  init(_ shape: SCNGeometry, _ ink: V3, metal: Bool) {
    let far = ink.max() - ink.min()
    let box = shape as? SCNBox
    if metal {
      let round = (shape as? SCNCylinder)?.radius ?? (shape as? SCNCapsule)?.capRadius ?? 0
      self = round >= 0.1 && round < 0.3 ? .knurl : .plain
    } else if far > 0.2 {
      self = .cast
    } else if far > 0.1 {
      // A rope is laid, and an elastic band is smooth.
      self = shape is SCNCapsule ? .cord : .rubber
    } else if ink.x < 0.25 {
      self = box.map { min($0.width, $0.height, $0.length) > 0.2 } ?? false ? .leather : .rubber
    } else {
      self = ink.x < 0.6 ? .paint : .rubber
    }
  }
  private var roughness: CGFloat? {
    switch self {
    case .plain: nil
    case .paint: 0.5
    case .rubber: 0.8
    case .leather: 0.55
    case .knurl: 0.42
    case .cast: 0.62
    case .cord: 0.9
    }
  }

  /// SceneKit reads the text of a shader each time one is given, and a machine has up to a hundred
  /// parts. So it is given once, and every part has a copy.
  static var material: SCNMaterial { first.copy() as! SCNMaterial }
  private static let first: SCNMaterial = {
    let material = SCNMaterial()
    material.lightingModel = .physicallyBased
    material.shaderModifiers = [.surface: surface]
    return material
  }()

  /// What `put` sets besides the usual.
  static let keys = ["finish", "gleam", "wide"]
  func put(on material: SCNMaterial, _ shape: SCNGeometry) {
    if let roughness { material.roughness.contents = roughness }
    material.setValue(rawValue, forKey: "finish")
    material.setValue(Float(0), forKey: "gleam")
    Self.measure(shape, material)
  }
  /// Says how large a box is, so the light lies on its edges. Again when its size is changed.
  static func measure(_ shape: SCNGeometry, _ material: SCNMaterial) {
    let wide = (shape as? SCNBox).map {
      V3(Float($0.width), Float($0.height), Float($0.length)) / 2
    }
    material.setValue(
      NSValue(scnVector3: SCNVector3(wide ?? V3(repeating: 9))), forKey: "wide")
  }
  /// How much the edges of everything here catch the light.
  static func gleam(_ root: SCNNode, _ amount: Float) {
    root.enumerateHierarchy { node, _ in
      guard let material = node.geometry?.firstMaterial, material.shaderModifiers != nil else {
        return
      }
      material.setValue(
        amount * (material.metalness.contents as? CGFloat ?? 0 > 0 ? 0.5 : 1), forKey: "gleam")
    }
  }
  static let dark: Float = 0.34

  static let surface = surface()
  static func surface(shapes: String = "", grain: String = "") -> String {
    """
    #pragma arguments
    float finish;
    float gleam;
    float3 wide;

    #pragma declaration
    // How far it is to the edge of a box: along the face, to the nearest of its sides.
    float finishSide(float3 at, float3 size) {
      float3 e = size - abs(at);
      return e.x + e.y + e.z - min(e.x, min(e.y, e.z)) - max(e.x, max(e.y, e.z));
    }

    """ + shapes + """

    #pragma body
    float3 turnX = scn_node.modelViewTransform[0].xyz;
    float3 turnY = scn_node.modelViewTransform[1].xyz;
    float3 turnZ = scn_node.modelViewTransform[2].xyz;
    float3 grown = float3(length(turnX), length(turnY), length(turnZ));
    turnX /= grown.x;
    turnY /= grown.y;
    turnZ /= grown.z;
    float3 at = (scn_node.inverseModelViewTransform * float4(_surface.position, 1.0)).xyz * grown;
    float blur = length(fwidth(at));

    """ + grain + """
      if (gleam > 0.0) {
        float up = 0.55 + 0.45 * (scn_frame.inverseViewTransform * float4(_surface.normal, 0.0)).y;
        float away = 1.0 - clamp(dot(_surface.normal, _surface.view), 0.0, 1.0);
        float lit = pow(away, 2.6) * 0.9 * up;
        if (wide.x < 9.0) {
          // Never thinner than a pixel, and weaker the wider it is, so a small picture is calm.
          float line = max(0.05, blur * 1.1);
          float side = finishSide(at, wide) / line;
          lit += exp(-side * side) * 0.42 * (0.35 + 0.65 * up) * 0.05 / line;
        }
        _surface.emission.rgb += float3(0.95, 0.975, 1.0) * lit * gleam;
      }
      """
  }
}
