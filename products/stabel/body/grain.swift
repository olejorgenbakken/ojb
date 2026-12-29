import SceneKit

/// The texture of the equipment in the pictures. It is worked out from where a point is on the thing
/// itself, so there are no pictures to load and nothing is stretched. It fades out before it is
/// smaller than a pixel.
extension Finish {
  static func grain(_ root: SCNNode) {
    root.enumerateHierarchy { node, _ in
      guard let material = node.geometry?.firstMaterial,
        material.shaderModifiers?[.surface] == surface
      else { return }
      material.shaderModifiers![.surface] = textured
    }
  }
  private static let textured = surface(
    shapes: """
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

    """,
    grain: """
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

      """)
}
