import SceneKit

/// What the equipment is made of. The texture is worked out from where a point is on the thing
/// itself, so there are no pictures to load and nothing is stretched. It fades out before it is
/// smaller than a pixel. In dark the things stay dark, and their edges catch the light.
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

  func put(on material: SCNMaterial, _ shape: SCNGeometry) {
    if let roughness { material.roughness.contents = roughness }
    material.shaderModifiers = [.surface: Self.surface]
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

  #if os(watchOS)
    /// The watch draws the edges only.
    private static let grain = ""
  #else
    private static let grain = """
      float fine = max(0.012, blur * 0.6);
      float flat_ = finishHeight(at, finish, blur, wide);
      float3 rise = float3(
        finishHeight(at + float3(fine, 0, 0), finish, blur, wide),
        finishHeight(at + float3(0, fine, 0), finish, blur, wide),
        finishHeight(at + float3(0, 0, fine), finish, blur, wide)) - flat_;
      rise = (turnX * rise.x + turnY * rise.y + turnZ * rise.z) / fine;
      _surface.normal = normalize(
        _surface.normal - (rise - dot(rise, _surface.normal) * _surface.normal));
      if (finish == 3.0) { _surface.diffuse.rgb *= 1.0 + 0.55 * finishSeam(at, wide); }
      if (finish == 1.0 || finish == 2.0 || finish == 5.0) {
        _surface.diffuse.rgb *= 0.93 + 0.14 * finishNoise(at * 3.0);
      }

      """
  #endif

  private static let surface =
    """
    #pragma arguments
    float finish;
    float gleam;
    float3 wide;

    #pragma declaration
    float finishHash(float3 p) {
      p = fract(p * 0.3183 + 0.1) * 17.0;
      return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
    }
    float finishNoise(float3 x) {
      float3 i = floor(x);
      float3 f = fract(x);
      f = f * f * (3.0 - 2.0 * f);
      float a = mix(finishHash(i), finishHash(i + float3(1, 0, 0)), f.x);
      float b = mix(finishHash(i + float3(0, 1, 0)), finishHash(i + float3(1, 1, 0)), f.x);
      float c = mix(finishHash(i + float3(0, 0, 1)), finishHash(i + float3(1, 0, 1)), f.x);
      float d = mix(finishHash(i + float3(0, 1, 1)), finishHash(i + float3(1, 1, 1)), f.x);
      return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
    }
    // How far it is to the edge of a box: along the face, to the nearest of its sides.
    float finishSide(float3 at, float3 size) {
      float3 e = size - abs(at);
      return e.x + e.y + e.z - min(e.x, min(e.y, e.z)) - max(e.x, max(e.y, e.z));
    }
    float finishSeam(float3 at, float3 size) {
      float3 e = size - abs(at);
      if (min(e.x, min(e.y, e.z)) > 0.1 || min(size.x, min(size.y, size.z)) > 0.5) { return 0.0; }
      float g = finishSide(at, size) - 0.34;
      return -exp(-g * g / 0.0018);
    }
    float finishHeight(float3 at, float kind, float pixel, float3 size) {
      if (kind == 1.0) {
        float a = 1.0 - smoothstep(0.25, 0.9, pixel * 9.0);
        return (finishNoise(at * 14.0) + 0.5 * finishNoise(at * 29.0)) * 0.004 * a;
      }
      if (kind == 2.0) {
        float a = 1.0 - smoothstep(0.25, 0.9, pixel * 13.0);
        return (finishNoise(at * 22.0) + 0.6 * finishNoise(at * 43.0)) * 0.0042 * a;
      }
      if (kind == 3.0) {
        float a = 1.0 - smoothstep(0.25, 0.9, pixel * 11.0);
        float skin = abs(finishNoise(at * 11.0) - 0.5) + 0.6 * abs(finishNoise(at * 21.0 + 3.0) - 0.5);
        return skin * 0.012 * a + finishSeam(at, size) * 0.045;
      }
      if (kind == 4.0) {
        float a = 1.0 - smoothstep(0.12, 0.45, pixel * 4.2);
        float round = atan2(at.z, at.x) * 8.0;
        return max(abs(sin(13.2 * at.y + round)), abs(sin(13.2 * at.y - round))) * 0.012 * a;
      }
      if (kind == 5.0) {
        float a = 1.0 - smoothstep(0.25, 0.9, pixel * 6.0);
        return (finishNoise(at * 11.0) + 0.5 * finishNoise(at * 23.0)) * 0.006 * a;
      }
      if (kind == 6.0) {
        float a = 1.0 - smoothstep(0.12, 0.5, pixel * 2.6);
        return abs(sin(at.y * 8.2 + atan2(at.z, at.x) * 2.0)) * 0.05 * a;
      }
      return 0.0;
    }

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
          float side = finishSide(at, wide) / max(0.05, blur * 1.1);
          lit += exp(-side * side) * 0.42 * (0.35 + 0.65 * up);
        }
        _surface.emission.rgb += float3(0.95, 0.975, 1.0) * lit * gleam;
      }
      """
}
