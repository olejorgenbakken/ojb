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
      float4 rise = finishRise(at, finish, blur);
      if (finish == 3.0) {
        float seam = finishSeam(at, wide, blur);
        float3 slope = float3(
          finishSeam(at + float3(0.012, 0, 0), wide, blur),
          finishSeam(at + float3(0, 0.012, 0), wide, blur),
          finishSeam(at + float3(0, 0, 0.012), wide, blur)) - seam;
        rise.xyz += slope / 0.012 * 0.045;
        _surface.diffuse.rgb *= 1.0 + 0.55 * seam;
      }
      float3 lean = turnX * rise.x + turnY * rise.y + turnZ * rise.z;
      _surface.normal = normalize(
        _surface.normal - (lean - dot(lean, _surface.normal) * _surface.normal));
      _surface.diffuse.rgb *= rise.w;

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
    // Noise, with which way it rises, so it is worked out once and not four times.
    float4 finishNoise(float3 x) {
      float3 i = floor(x);
      float3 f = fract(x);
      float3 u = f * f * (3.0 - 2.0 * f);
      float3 du = 6.0 * f * (1.0 - f);
      float a = finishHash(i);
      float b = finishHash(i + float3(1, 0, 0));
      float c = finishHash(i + float3(0, 1, 0));
      float d = finishHash(i + float3(1, 1, 0));
      float e = finishHash(i + float3(0, 0, 1));
      float g = finishHash(i + float3(1, 0, 1));
      float h = finishHash(i + float3(0, 1, 1));
      float k = finishHash(i + float3(1, 1, 1));
      float ab = a - b - c + d;
      float ac = a - c - e + h;
      float ae = a - b - e + g;
      float all = b + c + e + k - a - d - g - h;
      float3 rise = du * float3(
        b - a + ab * u.y + ae * u.z + all * u.y * u.z,
        c - a + ab * u.x + ac * u.z + all * u.x * u.z,
        e - a + ac * u.y + ae * u.x + all * u.x * u.y);
      float high = a + (b - a) * u.x + (c - a) * u.y + (e - a) * u.z
        + ab * u.x * u.y + ac * u.y * u.z + ae * u.x * u.z + all * u.x * u.y * u.z;
      return float4(rise, high);
    }
    // How far it is to the edge of a box: along the face, to the nearest of its sides.
    float finishSide(float3 at, float3 size) {
      float3 e = size - abs(at);
      return e.x + e.y + e.z - min(e.x, min(e.y, e.z)) - max(e.x, max(e.y, e.z));
    }
    // Never thinner than a pixel, and weaker the wider it is.
    float finishSeam(float3 at, float3 size, float pixel) {
      float3 e = size - abs(at);
      if (min(e.x, min(e.y, e.z)) > 0.1 || min(size.x, min(size.y, size.z)) > 0.5) { return 0.0; }
      float line = max(0.042, pixel);
      float g = (finishSide(at, size) - 0.34) / line;
      return -exp(-g * g) * 0.042 / line;
    }
    // Which way the surface leans, and how light it is.
    float4 finishRise(float3 at, float kind, float pixel) {
      float4 flat_ = float4(0, 0, 0, 1);
      if (kind == 1.0 || kind == 2.0 || kind == 5.0) {
        float size = kind == 1.0 ? 14.0 : kind == 2.0 ? 22.0 : 11.0;
        float high = kind == 1.0 ? 0.004 : kind == 2.0 ? 0.0042 : 0.006;
        float a = 1.0 - smoothstep(0.25, 0.9, pixel * size * 0.6);
        if (a <= 0.0) { return flat_; }
        float4 big = finishNoise(at * size);
        float4 small = finishNoise(at * size * 2.1);
        return float4(
          (big.xyz + small.xyz * 1.1) * size * high * a, 1.0 + (big.w - 0.5) * 0.1 * a);
      }
      if (kind == 3.0) {
        float a = 1.0 - smoothstep(0.25, 0.9, pixel * 11.0);
        if (a <= 0.0) { return flat_; }
        float4 big = finishNoise(at * 11.0);
        float4 small = finishNoise(at * 21.0 + 3.0);
        return float4(
          (big.xyz * sign(big.w - 0.5) * 11.0 + small.xyz * sign(small.w - 0.5) * 12.6) * 0.012 * a, 1);
      }
      if (kind == 4.0 || kind == 6.0) {
        float a = kind == 4.0
          ? 1.0 - smoothstep(0.12, 0.45, pixel * 4.2) : 1.0 - smoothstep(0.12, 0.5, pixel * 2.6);
        if (a <= 0.0) { return flat_; }
        float3 round = float3(-at.z, 0, at.x) / max(at.x * at.x + at.z * at.z, 0.0001);
        float angle = atan2(at.z, at.x);
        if (kind == 6.0) {
          float turn = at.y * 8.2 + angle * 2.0;
          return float4(sign(sin(turn)) * cos(turn) * (float3(0, 8.2, 0) + round * 2.0) * 0.05 * a, 1);
        }
        float one = 13.2 * at.y + 8.0 * angle;
        float two = 13.2 * at.y - 8.0 * angle;
        bool first = abs(sin(one)) > abs(sin(two));
        float turn = first ? one : two;
        return float4(
          sign(sin(turn)) * cos(turn) * (float3(0, 13.2, 0) + round * (first ? 8.0 : -8.0)) * 0.012 * a,
          1);
      }
      return flat_;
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
          // Never thinner than a pixel, and weaker the wider it is, so a small picture is calm.
          float line = max(0.05, blur * 1.1);
          float side = finishSide(at, wide) / line;
          lit += exp(-side * side) * 0.42 * (0.35 + 0.65 * up) * 0.05 / line;
        }
        _surface.emission.rgb += float3(0.95, 0.975, 1.0) * lit * gleam;
      }
      """
}
