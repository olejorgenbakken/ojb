import Metal
import QuartzCore
import Shapes
import World

/// Draws the sky and every mesh of the world, with one light and one shadow map. `Preview` does the same
/// on a machine without a graphics card, so a change here is made in its `Painter` too: the functions
/// have the same names.
private let shader = """
  #include <metal_stdlib>
  using namespace metal;

  struct Scene {
    float4x4 camera;
    float4x4 shadow;  // From the world to the shadow map
    float4 eye;       // w: how much of the world a pixel covers, one metre away
    float4 right;     // w: half the width of the view, one metre away
    float4 up;        // w: half the height
    float4 forward;   // w: how many metres away the haze is full
    float4 sun;       // Towards the sun. w: 1 when it shines
    float4 light;
    float4 ambient;   // w: from 0 in daylight to 1 at night
    float4 zenith;
    float4 horizon;
    float4 worldUp;   // The mountain is drawn flat, and the sky is tilted instead. w: haze
    float4 fog;       // The sea of fog: how high up it reaches, and how much it covers, from 0 to 1. z, w: `Frame.aurora`
    float4 water;     // What is seen below the edge of the sky, and how much lower that is
    float4 weather;   // Clouds, how far they have drifted, seconds, and how much it rains
    float4 earth;     // The ground nearby, as metal reflects it
    float4 beam;      // Where the light of the car is. w: how many metres it reaches
    float4 beamWay;   // Which way it goes. w: how strong it is
  };
  struct Vertex { float3 position; float3 normal; };
  // look: grey, light of its own, how much it is snow, and 1 when it casts a shadow. The third is also how wet it is, from
  // 0 to -1, and how rough a metal is, below -1
  struct Instance { float4x4 transform; float4 look; float4 colour; };

  // Bright light is pressed together, so that lit snow is never quite white and keeps its shapes.
  static float4 toned(float3 colour) {
    const float knee = 0.5;
    float3 pressed = 1 - (1 - knee) * exp((knee - colour) / (1 - knee));
    return float4(select(colour, pressed, colour > knee), 1);
  }

  // Three numbers from 0 to 1 that are always the same for the same square metre.
  static float3 scatter(float2 at) {
    int2 cell = int2(floor(at));
    uint mixed = uint(cell.x) * 374761393u + uint(cell.y) * 668265263u;
    mixed = (mixed ^ (mixed >> 13)) * 1274126177u;
    mixed ^= mixed >> 16;
    return float3(mixed & 1023, (mixed >> 10) & 1023, (mixed >> 20) & 1023) / 1023;
  }

  // Soft lumps from 0 to 1, one for each square metre.
  static float lumps(float2 at) {
    float2 share = at - floor(at);
    float2 soft = share * share * (3 - 2 * share);
    float near = mix(scatter(at).x, scatter(at + float2(1, 0)).x, soft.x);
    return mix(near, mix(scatter(at + float2(0, 1)).x, scatter(at + float2(1, 1)).x, soft.x), soft.y);
  }

  // How much of a cloud is there: few and large, with clear edges.
  static float clouds(float3 ray, float height, constant Scene &scene) {
    if (scene.weather.x <= 0 || height <= 0) return 0;
    float2 at = (ray.xz - scene.worldUp.xz * height) / (height + 0.12f) * 0.9f + float2(scene.weather.y, 0);
    float thick = 0.7f * lumps(at) + 0.3f * lumps(at * 2.7f + 9);
    return smoothstep(0.0f, 0.06f, thick - 0.75f + 0.35f * scene.weather.x) * smoothstep(0.02f, 0.06f, height);
  }

  static float3 air(float3 ray, constant Scene &scene) {
    float height = dot(ray, scene.worldUp.xyz);
    float3 colour = mix(scene.horizon.rgb, scene.zenith.rgb, sqrt(max(height, 0.0f)));
    // The water far away, from where the world that is drawn ends.
    colour = mix(colour, scene.water.rgb, smoothstep(0.02f, 0.3f, -ray.y - scene.water.w));
    return colour + scene.light.rgb * pow(saturate(dot(ray, scene.sun.xyz)), 60.0f) * 0.4f;
  }

  // A layer of fog that ends at one height, with nothing in the air above it. `far` is where the ray ends.
  static float3 fogged(float3 colour, float3 ray, float far, constant Scene &scene) {
    if (scene.fog.y <= 0 || ray.y >= 0) return colour;
    float first = max(0.0f, (scene.fog.x - scene.eye.y) / ray.y);
    float2 on = scene.eye.xz + ray.xz * first;
    float wave = 1.4f * sin(on.x * 0.11f + on.y * 0.05f) * sin(on.y * 0.07f) + 0.6f * sin(on.x * 0.31f - on.y * 0.19f);
    float into = far - first - max(0.0f, wave) * 1.5f;
    if (into <= 0) return colour;
    float3 bright = scene.horizon.rgb * (0.8f + 0.03f * wave) + scene.light.rgb * 0.1f;
    float3 seen = mix(bright, air(ray, scene), saturate(first / 500) * 0.6f);
    return mix(colour, seen, scene.fog.y * (1 - exp(-into * 0.16f)));
  }

  // Two curtains of northern lights, low between the mountains and gone further up, where the numbers are. They
  // move slowly and never blink.
  static float3 aurora(float3 ray, float height, constant Scene &scene) {
    if (scene.fog.z <= 0) return 0;
    float turn = (ray.x - scene.worldUp.x * height) / length(ray - scene.worldUp.xyz * height);
    float3 colour = 0;
    for (int curtain = 0; curtain < 2; curtain++) {
      float one = float(curtain);
      float time = scene.weather.z * (0.05f + 0.02f * one) + one * 4;
      float wide = 0.02f * sin(turn * 4 + time);
      float low = scene.fog.w - 0.06f + 0.03f * one + wide + 0.008f * sin(turn * 11 - time * 1.6f);
      float over = height - low;
      float folds = 0.4f + 0.6f * lumps(float2(turn * 26 + time, one * 7));
      float far = smoothstep(0.25f, 0.75f, lumps(float2(turn * 2.5f - time * 0.5f, one * 7 + 3)));
      float much = smoothstep(-0.005f, 0.01f, over) * exp(-max(0.0f, over) * 38) * folds * far;
      colour += mix(float3(0.1f, 0.62f, 0.36f), float3(0.36f, 0.2f, 0.6f), saturate(over * 14)) * much * (1 - 0.4f * one);
    }
    return colour * scene.fog.z * 0.45f;
  }

  static float3 sky(float3 ray, constant Scene &scene) {
    float height = dot(ray, scene.worldUp.xyz);
    float cloud = clouds(ray, height, scene);
    // Dark with rain in them, and otherwise a little lighter than the sky.
    float3 colour = air(ray, scene) * (1 + cloud * mix(0.2f, -0.3f, scene.weather.w));
    // Neither the sun nor a star is seen through clouds or dust.
    float open = (1 - cloud) * (1 - scene.weather.w) * saturate(1.3f - 1.6f * scene.worldUp.w);
    colour += scene.light.rgb * smoothstep(0.9965f, 0.9968f, dot(ray, scene.sun.xyz)) * 1.5f
      * smoothstep(-0.01f, 0.01f, height) * open;
    float night = saturate(1 - scene.zenith.b / 0.12f) * saturate(height * 4) * open;
    if (night > 0) {
      float3 across = ray - scene.worldUp.xyz * height;
      float2 at = across.xz / (1 + height) * 60;
      float3 star = scatter(at);
      if (star.z > 0.88f) {
        float2 away = at - floor(at) - 0.3f - 0.4f * star.xy;
        colour += night * (1 - smoothstep(0.03f, 0.1f, length(away))) * (star.z - 0.86f) * 7;
      }
    }
    return colour + aurora(ray, height, scene) * open;
  }

  struct SkyCorner { float4 position [[position]]; float3 ray; };

  // One triangle that covers the view, as far away as the depth goes.
  vertex SkyCorner skyCorner(uint vertexID [[vertex_id]], constant Scene &scene [[buffer(0)]]) {
    float2 at = float2(vertexID == 1 ? 3 : -1, vertexID == 2 ? 3 : -1);
    SkyCorner out;
    out.position = float4(at, 0, 1);
    out.ray = scene.forward.xyz + scene.right.xyz * at.x * scene.right.w
      + scene.up.xyz * at.y * scene.up.w;
    return out;
  }

  fragment float4 skyFill(SkyCorner in [[stage_in]], constant Scene &scene [[buffer(0)]]) {
    float3 ray = normalize(in.ray);
    return toned(fogged(sky(ray, scene), ray, 900, scene));
  }

  // How steep soft, random waves are, across and along.
  static float2 waves(float2 at) {
    float2 share = at - floor(at);
    float2 soft = share * share * (3 - 2 * share);
    float2 steep = 6 * share * (1 - share);
    float a = scatter(at).x;
    float b = scatter(at + float2(1, 0)).x;
    float c = scatter(at + float2(0, 1)).x;
    float d = scatter(at + float2(1, 1)).x;
    return steep * float2(mix(b - a, d - c, soft.y), mix(c - a, d - b, soft.x));
  }

  // Few grains, each a mirror that catches the sun for a moment as the eye passes.
  static float glitter(float2 on, float3 ray, float footprint) {
    const float size = 0.16;
    float3 grain = scatter(on / size);
    float turn = grain.z * 7 + dot(ray, float3(23, 17, 19));
    float shine = smoothstep(0.9f, 1.0f, abs(turn - floor(turn) - 0.5f) * 2);
    float2 away = on / size - floor(on / size) - 0.25f - 0.5f * grain.xy;
    float radius = max(0.1f, footprint / size);
    float spot = 1 - smoothstep(radius * 0.4f, radius, length(away));
    return 2.5f * shine * spot * saturate(1.5f - footprint / size * 3);
  }

  // Rings that spread where drops fall, one at a time in each small square.
  static float ripples(float2 on, float footprint, constant Scene &scene) {
    float2 at = on * 1.4f;
    float2 cell = floor(at);
    float age = scene.weather.z * 1.5f + scatter(cell).z * 7;
    float share = age - floor(age);
    float2 middle = 0.3f + 0.4f * scatter(cell + floor(age) * 13).xy;
    float away = abs(length(at - cell - middle) - 0.3f * share);
    return scene.weather.w * (1 - share) * (1 - smoothstep(0.02f, 0.05f + footprint * 1.4f, away)) * saturate(1.5f - footprint * 20);
  }

  // How much of the sun reaches a place, from 0 to 1.
  static float openness(float3 place, float3 normal, float facing, float softness,
                        constant Scene &scene, depth2d<float> map) {
    constexpr sampler nearer(filter::linear, address::clamp_to_edge, compare_func::less_equal);
    // Looked up a little above the surface, or it would shade itself. More so when the light only
    // brushes it, since each point of the map then covers a long part of it.
    float above = 0.04f + 0.16f * sqrt(saturate(1 - facing * facing));
    float3 at = (scene.shadow * float4(place + normal * above, 1)).xyz;
    float edge = max(abs(at.x), abs(at.y));
    if (edge >= 1) return 1;
    float2 middle = float2(at.x + 1, 1 - at.y) / 2;
    float open = 0;
    for (int x = -1; x <= 1; x++) {
      for (int y = -1; y <= 1; y++) {
        float2 point = middle + float2(x, y) * softness * 0.7f / float(map.get_width());
        open += map.sample_compare(nearer, point, at.z - 0.0002f) / 9;
      }
    }
    return mix(open, 1.0f, smoothstep(0.8f, 1.0f, edge));
  }

  static float haze(float3 place, float distance, float there, constant Scene &scene) {
    float thick = max(there, scene.worldUp.w);
    float ahead = distance / (420 - 300 * thick);
    float below = max(0.0f, scene.eye.y - 12 - place.y) / 30;
    // The mountains far away are never quite gone in clear weather.
    return saturate(0.75f + 0.25f * thick) * (1 - exp(-ahead * ahead) * (0.5f + 0.5f * exp(-below)));
  }

  // Where the haze is full there is only the sky, as if nothing was there.
  static float3 hazed(float3 own, float3 place, float3 ray, float distance, float there, constant Scene &scene) {
    float gone = smoothstep(0.65f * scene.forward.w, scene.forward.w, distance);
    float thick = haze(place, distance, there, scene);
    // The sun and the clouds only at the very end, or they would be seen through a hill.
    float share = gone * gone * gone * gone;
    float3 behind = gone > 0 ? mix(air(ray, scene), sky(ray, scene), share) : air(ray, scene);
    return fogged(mix(own, behind, thick + (1 - thick) * gone), ray, mix(distance, 900.0f, share), scene);
  }

  // The light of the car, from 0 to 1. It is lit from low down, so a road gets as much as what stands across it, and it falls
  // slower than a real one would.
  static float headlight(float3 place, float3 normal, constant Scene &scene) {
    if (scene.beam.w <= 0) return 0;
    float3 to = place - scene.beam.xyz;
    float ahead = dot(to, scene.beamWay.xyz);
    float aside = length(to - scene.beamWay.xyz * ahead);
    float wide = 2.7f + 0.13f * max(0.0f, ahead);
    float reach = 1 - smoothstep(0.55f * scene.beam.w, scene.beam.w, ahead);
    float across = 1 - smoothstep(0.7f * wide, 1.25f * wide, aside);
    float facing = max(normal.y, max(0.0f, -dot(normal, to / max(length(to), 0.01f))));
    return scene.beamWay.w * smoothstep(-1.0f, 5.0f, ahead) * reach * across * (0.3f + 0.7f * facing);
  }

  struct Corner {
    float4 position [[position]];
    float3 place;
    float3 normal;
    float depth;
    float4 look [[flat]];
    float4 colour [[flat]];
  };

  vertex Corner corner(uint vertexID [[vertex_id]], uint instanceID [[instance_id]],
                       constant Scene &scene [[buffer(0)]],
                       const device Vertex *vertices [[buffer(1)]],
                       const device Instance *instances [[buffer(2)]]) {
    Vertex from = vertices[vertexID];
    Instance instance = instances[instanceID];
    float3 x = instance.transform[0].xyz;
    float3 y = instance.transform[1].xyz;
    float3 z = instance.transform[2].xyz;
    Corner out;
    out.place = (instance.transform * float4(from.position, 1)).xyz;
    // For a scale that differs between the axes, a normal is divided by it twice.
    out.normal = normalize(x / max(dot(x, x), 1e-12f) * from.normal.x
      + y / max(dot(y, y), 1e-12f) * from.normal.y + z / max(dot(z, z), 1e-12f) * from.normal.z);
    out.position = scene.camera * float4(out.place, 1);
    out.depth = out.position.w;
    out.look = instance.look;
    out.colour = instance.colour;
    return out;
  }

  static float3 quiet(float3 colour) { return mix(colour, float3(dot(colour, float3(0.2126f, 0.7152f, 0.0722f))), 0.78f); }

  // The same as `Alloy.reflected`, which says why.
  static float3 reflected(float3 place, float3 normal, float3 ray, float4 look, float3 tint, constant Scene &scene, depth2d<float> map) {
    float rough = -look.z - 1;
    float3 back = reflect(ray, normal);
    float soft = 0.08f + 0.7f * rough;
    float3 above = mix(scene.horizon.rgb * 1.5f, scene.zenith.rgb * 0.9f, sqrt(saturate(back.y * 1.3f)));
    float3 seen = mix(quiet(scene.earth.rgb) * 0.7f, quiet(above), smoothstep(-soft, soft, back.y + 0.06f));
    float edge = back.y / (0.1f + 0.4f * rough);
    float line = exp(-edge * edge);
    seen += quiet(scene.horizon.rgb) * (1 - rough) * 0.9f * line;
    float facing = dot(normal, scene.sun.xyz);
    float open = scene.sun.w > 0 ? openness(place, normal, max(0.05f, facing), 1, scene, map) : 0;
    float sharp = 4 + 40 * (1 - rough) * (1 - rough);
    seen += scene.light.rgb * pow(saturate(dot(back, scene.sun.xyz)), sharp) * (3.4f - 2.6f * rough) * open;
    float3 paint = scene.ambient.rgb * (0.7f + 0.3f * normal.y) + scene.light.rgb * sqrt(saturate(facing)) * open;
    seen = mix(seen, paint, rough * 0.5f);
    float3 lamp = float3(-0.36f, 0.72f, -0.6f);
    float near = 0.25f + 0.6f * saturate(0.4f + 0.6f * dot(normal, lamp));
    float spot = pow(saturate(dot(back, lamp)), sharp * 0.5f) * (4 - 3 * rough);
    seen += float3(1, 0.9f, 0.76f) * look.y * (near + spot + 0.8f * line);
    float side = pow(saturate(1 - abs(dot(normal, ray))), 4.0f) * 0.5f;
    return mix(tint, float3(1), side) * seen;
  }

  // From 0 to 1, evenly spread over the pixels.
  static float grain(float2 at) { return fract(52.9829189f * fract(dot(at, float2(0.06711056f, 0.00583715f)))); }

  fragment float4 fill(Corner in [[stage_in]], constant Scene &scene [[buffer(0)]],
                       depth2d<float> map [[texture(0)]]) {
    float3 away = in.place - scene.eye.xyz;
    float3 ray = normalize(away);
    float3 surface = normalize(in.normal);
    // Below -1 it is metal, and tells how rough.
    if (in.look.z < -1) {
      float3 seen = reflected(in.place, surface, ray, in.look, in.colour.rgb, scene, map);
      return toned(hazed(seen, in.place, ray, length(away), in.colour.w, scene));
    }
    float snow = max(0.0f, in.look.z);
    float wet = surface.y > 0.9f ? max(0.0f, -in.look.z) : 0;
    // Sides have neither waves nor glitter, since the light only brushes them.
    float ground = snow * max(0.0f, surface.y);
    float2 on = in.place.xz + in.place.y * float2(0.7f, 0.4f);
    // How much of the world a pixel covers. What is smaller than that would only flicker.
    float footprint = in.depth * scene.eye.w;

    float3 normal = surface;
    if (ground > 0) {
      // The small waves lie across the large ones, so that no pattern is seen in them.
      float2 small = waves(float2(on.x * 0.8f - on.y * 0.6f, on.x * 0.6f + on.y * 0.8f) * 1.3f)
        * saturate(1.5f - footprint * 12);
      float2 slope = waves(on * 0.37f) * 0.07f
        + float2(small.x * 0.8f + small.y * 0.6f, small.y * 0.8f - small.x * 0.6f) * 0.04f;
      normal = normalize(surface - float3(slope.x, 0, slope.y) * ground);
    }

    float3 lit = scene.ambient.rgb * (0.7f + 0.3f * normal.y);
    float facing = dot(normal, scene.sun.xyz);
    if (scene.sun.w > 0 && facing > 0) {
      float open = openness(in.place, surface, facing, 1 + snow, scene, map);
      // A low sun still has to light the floor enough to see where it ends.
      lit += scene.light.rgb * sqrt(facing) * open;
      if (ground > 0) lit += scene.light.rgb * glitter(on, ray, footprint) * ground * open;
    }
    lit += float3(1, 0.86f, 0.62f) * (headlight(in.place, normal, scene) * 0.4f);
    // The sky on what turns away from the eye, so that dark things look round.
    float rim = pow(saturate(1 - abs(dot(normal, ray))), 3.0f) * (1 - max(0.0f, normal.y)) * (1 - snow);
    // At night there is little colour in what has no light of its own. That is weaker below, or a thing that
    // shines would be flat.
    float3 pale = mix(in.colour.rgb, float3(dot(in.colour.rgb, float3(0.2126f, 0.7152f, 0.0722f))), in.look.y > 0 ? 0.0f : scene.ambient.w);
    float3 own = pale * in.look.x * lit + in.colour.rgb * in.look.y * (0.65f + 0.35f * normal.y)
      + scene.horizon.rgb * rim * 0.16f;
    if (wet > 0) {
      // The sky in it, and most of it far ahead where the eye only brushes it. A dark one leaves the road as pale as it needs to be.
      float share = wet * (0.25f + 0.6f * pow(1 + min(0.0f, ray.y), 4.0f));
      own = mix(own, max(own * 0.85f, air(float3(ray.x, abs(ray.y), ray.z), scene) * 1.15f), share) * (1 + 0.25f * ripples(on, footprint, scene));
    }
    float4 seen = toned(hazed(own, in.place, ray, length(away), in.colour.w, scene));
    // How many of the samples of a pixel have it, where it fades. The grain evens out the steps between them.
    if (in.look.w < 0) seen.a = saturate(1 + in.look.w + (grain(in.position.xy) - 0.5f) / 4);
    return seen;
  }

  vertex float4 shadowCorner(uint vertexID [[vertex_id]], uint instanceID [[instance_id]],
                             constant Scene &scene [[buffer(0)]],
                             const device Vertex *vertices [[buffer(1)]],
                             const device Instance *instances [[buffer(2)]]) {
    float4 place = instances[instanceID].transform * float4(vertices[vertexID].position, 1);
    return scene.shadow * place;
  }

  // The part of the page of pictures that is on it, from the top left, and how much light there is on it.
  struct Board { float4x4 transform; float4 picture; float4 shade; };
  struct BoardCorner { float4 position [[position]]; float2 at; float shade [[flat]]; };

  vertex BoardCorner boardCorner(uint vertexID [[vertex_id]], uint instanceID [[instance_id]],
                                 constant Scene &scene [[buffer(0)]], const device Board *boards [[buffer(2)]]) {
    Board board = boards[instanceID];
    float2 at = float2(vertexID & 1, vertexID >> 1);
    BoardCorner out;
    out.position = scene.camera * (board.transform * float4(at.x - 0.5f, 0.5f - at.y, 0, 1));
    out.at = board.picture.xy + board.picture.zw * at;
    out.shade = board.shade.x;
    return out;
  }

  fragment float4 boardFill(BoardCorner in [[stage_in]], texture2d<float> page [[texture(1)]]) {
    constexpr sampler smooth(filter::linear, address::clamp_to_edge);
    return float4(page.sample(smooth, in.at).rgb * in.shade, 1);
  }

  // The page that was seen, over all of the one that takes its place.
  vertex BoardCorner veilCorner(uint vertexID [[vertex_id]], uint instanceID [[instance_id]], const device Board *boards [[buffer(2)]]) {
    float2 at = float2(vertexID == 1 ? 2 : 0, vertexID == 2 ? 2 : 0);
    BoardCorner out;
    out.position = float4(at.x * 2 - 1, 1 - at.y * 2, 1, 1);
    out.at = at;
    out.shade = boards[instanceID].shade.x;
    return out;
  }

  fragment float4 veilFill(BoardCorner in [[stage_in]], texture2d<float> page [[texture(1)]]) {
    constexpr sampler nearest;
    return float4(page.sample(nearest, in.at).rgb, in.shade);
  }

  // Soft cream streaks at the edges. The middle stays clear.
  vertex SkyCorner streakCorner(uint vertexID [[vertex_id]]) {
    float2 at = float2(vertexID == 1 ? 3 : -1, vertexID == 2 ? 3 : -1);
    SkyCorner out;
    out.position = float4(at, 0, 1);
    out.ray = float3(at, 0);
    return out;
  }

  fragment float4 streakFill(SkyCorner in [[stage_in]], constant Scene &scene [[buffer(0)]]) {
    float rush = scene.light.w;
    if (rush <= 0.02f) return 0;
    float2 d = float2(in.ray.x, in.ray.y - 0.22f);
    float radius = length(d);
    float angle = atan2(d.y, d.x);
    float spokes = 6 + 9 * rush;
    float line = pow(abs(sin(angle * spokes)), 12.0f);
    float edge = smoothstep(0.50f, 0.78f, radius) * (1 - smoothstep(1.12f, 1.52f, radius));
    float side = smoothstep(0.42f, 0.78f, abs(in.ray.x));
    float sky = max(smoothstep(-0.08f, 0.30f, in.ray.y), side * (0.28f + 0.32f * rush));
    float alpha = line * edge * sky * (0.07f + 0.09f * rush);
    return float4(0.93f, 0.86f, 0.72f, alpha);
  }
  """

/// The same layout as `Scene` in the shader.
private struct Scene {
  var camera: Transform
  var shadow: Transform
  var eye: SIMD4<Float>
  var right: SIMD4<Float>
  var up: SIMD4<Float>
  var forward: SIMD4<Float>
  var sun: SIMD4<Float>
  var light: SIMD4<Float>
  var ambient: SIMD4<Float>
  var zenith: SIMD4<Float>
  var horizon: SIMD4<Float>
  var worldUp: SIMD4<Float>
  var fog: SIMD4<Float>
  var water: SIMD4<Float>
  var weather: SIMD4<Float>
  var earth: SIMD4<Float>
  var beam: SIMD4<Float>
  var beamWay: SIMD4<Float>

  init(_ frame: Frame, shadow view: ShadowView, height: Int) {
    let camera = frame.camera
    self.camera = camera.matrix
    shadow = view.matrix
    eye = SIMD4(camera.eye, camera.half.y * 2 / Float(height))
    right = SIMD4(camera.right, camera.half.x)
    up = SIMD4(camera.up, camera.half.y)
    // Only the sky needs it, and there it is what is in the middle of the screen.
    forward = SIMD4(camera.forward - camera.right * camera.shift.x * camera.half.x - camera.up * camera.shift.y * camera.half.y, frame.sight)
    sun = SIMD4(frame.sun, frame.hasSun ? 1 : 0)
    light = SIMD4(frame.light.sun, frame.rush)
    ambient = SIMD4(frame.light.ambient, frame.dark)
    zenith = SIMD4(frame.light.zenith, 0)
    horizon = SIMD4(frame.light.horizon, 0)
    worldUp = SIMD4(frame.worldUp, frame.haze)
    fog = [frame.fog.x, frame.fog.y, frame.aurora.x, frame.aurora.y]
    water = frame.water
    weather = [frame.clouds.x, frame.clouds.y, frame.clock, frame.rain]
    earth = SIMD4(frame.earth, 0)
    (beam, beamWay) = (frame.beam, frame.beamWay)
  }
}

/// The same as `Board` in the shader.
private struct Hanging {
  var transform: Transform
  var picture: SIMD4<Float>
  var shade: SIMD4<Float>

  init(transform: Transform = Transform(), picture: SIMD4<Float> = .zero, shade: Float) {
    (self.transform, self.picture, self.shade) = (transform, picture, [shade, 0, 0, 0])
  }
}

enum DrawingError: Error {
  case noMetal4
  case outOfMemory
}

/// Metal 4 keeps nothing alive for the graphics card and orders nothing by itself. So what a frame uses is
/// only replaced when all frames are done, and each pass says what it waits for.
@MainActor
final class Renderer {
  static let pixelFormat = MTLPixelFormat.bgra8Unorm_srgb
  private static let samples = 4
  private static let framesAtOnce = 3
  /// What the tests of `World` allow for one place, for three tracks to choose from and the place the car is in. More is left out.
  private static let mostInstances = 16000
  /// The scene of each layer is first in the buffer of a frame, then the boards, and the instances after them.
  private static let (sceneSize, mostLayers, mostBoards) = (512, 4, 8)
  private static let boardsStart = sceneSize * mostLayers
  private static let instancesStart = boardsStart + mostBoards * MemoryLayout<Hanging>.stride
  /// All layers but one have a sun.
  private static let shadowMaps = 3

  /// Where a mesh is in the two buffers that all of them share.
  private struct Place {
    var firstIndex: Int
    var indices: Int
    var firstVertex: Int
  }

  private struct Draw {
    var mesh: Place
    var firstInstance: Int
    var instances: Int
    /// How many of the first ones have a shadow in the map, and where those that are in the picture begin.
    var casting: Int
    var seen: Int
    var isFading: Bool
  }

  /// What is drawn of a layer, and where.
  private struct Drawing {
    var layer: Layer
    var scene: Int
    /// Its shadow map, when it has a sun.
    var shadow: Int?
    var draws: [Draw]
    var boards: Range<Int>
  }

  let device: any MTLDevice
  let queue: any MTL4CommandQueue
  private let commands: any MTL4CommandBuffer
  private let allocators: [any MTL4CommandAllocator]
  private let frames: [any MTLBuffer]
  private let table: any MTL4ArgumentTable
  private let residency: any MTLResidencySet
  private let meshPipeline: any MTLRenderPipelineState
  private let fadingPipeline: any MTLRenderPipelineState
  private let skyPipeline: any MTLRenderPipelineState
  private let shadowPipeline: any MTLRenderPipelineState
  private let boardPipeline: any MTLRenderPipelineState
  private let veilPipeline: any MTLRenderPipelineState
  private let streakPipeline: any MTLRenderPipelineState
  /// The largest is nearest in the picture, and the smallest in a shadow map.
  private let depth: any MTLDepthStencilState
  private let shadowDepth: any MTLDepthStencilState
  private let shadowMaps: [any MTLTexture]
  private let done: any MTLSharedEvent
  private var frame: UInt64 = 0

  private var places: [Place] = []
  private var vertices: (any MTLBuffer)?
  private var indices: (any MTLBuffer)?
  /// The picture and its depth before the samples of each pixel become one.
  private var colours: (any MTLTexture)?
  private var depths: (any MTLTexture)?
  /// The page of the pictures that hang on boards, and the page that goes away.
  private var pictures: (any MTLTexture)?
  private var kept: (any MTLTexture)?

  init(device: (any MTLDevice)?) throws {
    guard let device, device.supportsFamily(.metal4), let queue = device.makeMTL4CommandQueue(),
      let commands = device.makeCommandBuffer(), let done = device.makeSharedEvent()
    else { throw DrawingError.noMetal4 }

    let library = try device.makeLibrary(source: shader, options: nil)
    let compiler = try device.makeCompiler(descriptor: MTL4CompilerDescriptor())
    func pipeline(_ vertexName: String, _ fragmentName: String?, isVeil: Bool = false, isFading: Bool = false) throws
      -> any MTLRenderPipelineState
    {
      func function(_ name: String) -> MTL4LibraryFunctionDescriptor {
        let function = MTL4LibraryFunctionDescriptor()
        function.library = library
        function.name = name
        return function
      }
      let drawing = MTL4RenderPipelineDescriptor()
      drawing.vertexFunctionDescriptor = function(vertexName)
      if let fragmentName {
        drawing.fragmentFunctionDescriptor = function(fragmentName)
        drawing.colorAttachments[0].pixelFormat = Self.pixelFormat
        drawing.rasterSampleCount = Self.samples
        if isFading { (drawing.alphaToCoverageState, drawing.alphaToOneState) = (.enabled, .enabled) }
        if isVeil {
          drawing.colorAttachments[0].blendingState = .enabled
          drawing.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
          drawing.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        }
      }
      return try compiler.makeRenderPipelineState(descriptor: drawing)
    }
    meshPipeline = try pipeline("corner", "fill")
    fadingPipeline = try pipeline("corner", "fill", isFading: true)
    skyPipeline = try pipeline("skyCorner", "skyFill")
    shadowPipeline = try pipeline("shadowCorner", nil)
    boardPipeline = try pipeline("boardCorner", "boardFill")
    veilPipeline = try pipeline("veilCorner", "veilFill", isVeil: true)
    streakPipeline = try pipeline("streakCorner", "streakFill", isVeil: true)

    let nearest = MTLDepthStencilDescriptor()
    nearest.depthCompareFunction = .greaterEqual
    nearest.isDepthWriteEnabled = true
    let toTheSun = MTLDepthStencilDescriptor()
    toTheSun.depthCompareFunction = .lessEqual
    toTheSun.isDepthWriteEnabled = true
    let bindings = MTL4ArgumentTableDescriptor()
    bindings.maxBufferBindCount = 3
    bindings.maxTextureBindCount = 2
    table = try device.makeArgumentTable(descriptor: bindings)
    residency = try device.makeResidencySet(descriptor: MTLResidencySetDescriptor())

    let map = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .depth32Float, width: ShadowView.size, height: ShadowView.size, mipmapped: false)
    map.storageMode = .private
    map.usage = [.renderTarget, .shaderRead]
    let size = Self.instancesStart + Self.mostInstances * MemoryLayout<Instance>.stride
    let frames = (0..<Self.framesAtOnce).compactMap { _ in device.makeBuffer(length: size) }
    let allocators = (0..<Self.framesAtOnce).compactMap { _ in device.makeCommandAllocator() }
    let shadowMaps = (0..<Self.shadowMaps).compactMap { _ in device.makeTexture(descriptor: map) }
    guard let depth = device.makeDepthStencilState(descriptor: nearest), let shadowDepth = device.makeDepthStencilState(descriptor: toTheSun), shadowMaps.count == Self.shadowMaps,
      frames.count == Self.framesAtOnce, allocators.count == Self.framesAtOnce
    else { throw DrawingError.outOfMemory }

    self.device = device
    self.queue = queue
    self.commands = commands
    self.done = done
    (self.depth, self.shadowDepth) = (depth, shadowDepth)
    self.shadowMaps = shadowMaps
    self.frames = frames
    self.allocators = allocators
    for buffer in frames { residency.addAllocation(buffer) }
    for map in shadowMaps { residency.addAllocation(map) }
    residency.commit()
    queue.addResidencySet(residency)
    try load(World.meshes)
  }

  /// Once, since they are the same for all tracks.
  private func load(_ meshes: [Mesh]) throws {
    var all = (vertices: [Vertex](), indices: [UInt32]())
    var places: [Place] = []
    for mesh in meshes {
      places.append(
        Place(firstIndex: all.indices.count, indices: mesh.indices.count, firstVertex: all.vertices.count))
      all.vertices += mesh.vertices
      all.indices += mesh.indices
    }
    guard
      let vertices = device.makeBuffer(
        bytes: all.vertices, length: all.vertices.count * MemoryLayout<Vertex>.stride),
      let indices = device.makeBuffer(
        bytes: all.indices, length: all.indices.count * MemoryLayout<UInt32>.stride)
    else { throw DrawingError.outOfMemory }
    replace([self.vertices, self.indices], with: [vertices, indices])
    self.vertices = vertices
    self.indices = indices
    self.places = places
  }

  /// Writes the commands that draw a page in `target`, which has to be resident. The caller commits them,
  /// unless there was no memory for them. `veil` is how much of the page that was kept is still over it.
  private func encode(_ layers: [Layer], veil: Double = 0, into target: any MTLTexture) -> Bool {
    guard let vertices, let indices, let samples = samples(for: target) else { return false }

    // What the card still reads is never written to. This frame is left out in place of that.
    guard waitUntilDone(self.frame + 1 - min(self.frame + 1, UInt64(Self.framesAtOnce))) else { return false }
    self.frame += 1
    let slot = Int(self.frame % UInt64(Self.framesAtOnce))
    let buffer = frames[slot]
    let drawings = fill(buffer, with: layers.suffix(Self.mostLayers), veil: veil, height: target.height)
    table.setAddress(vertices.gpuAddress, index: 1)

    allocators[slot].reset()
    commands.beginCommandBuffer(allocator: allocators[slot])
    for one in drawings {
      guard let map = one.shadow, let encoder = commands.makeRenderCommandEncoder(descriptor: shadowPass(into: shadowMaps[map])) else { continue }
      start(encoder)
      bind(one, in: buffer)
      // What is closer to the sun than the map reaches still casts its shadow.
      encoder.setDepthClipMode(.clamp)
      encoder.setDepthStencilState(shadowDepth)
      encoder.setRenderPipelineState(shadowPipeline)
      for mesh in one.draws where mesh.casting > 0 { draw(mesh, 0..<mesh.casting, in: encoder, from: indices) }
      encoder.endEncoding()
    }
    let pass = pass(into: target, colours: samples.colours, depths: samples.depths)
    if let encoder = commands.makeRenderCommandEncoder(descriptor: pass) {
      start(encoder)
      let (wide, high) = (Double(target.width), Double(target.height))
      for (index, one) in drawings.enumerated() {
        // Each has its own part of the depth, so that nothing of one is in front of the next.
        let (far, near) = (Double(index) / Double(drawings.count), Double(index + 1) / Double(drawings.count))
        encoder.setViewport(MTLViewport(originX: 0, originY: 0, width: wide, height: high, znear: far, zfar: near))
        let window = one.layer.window
        func edge(_ share: Float, of all: Int) -> Int { max(0, min(all, Int((share * Float(all)).rounded()))) }
        let (left, top) = (edge(window.low.x, of: target.width), edge(window.low.y, of: target.height))
        let (right, bottom) = (edge(window.high.x, of: target.width), edge(window.high.y, of: target.height))
        guard right > left, bottom > top else { continue }
        encoder.setScissorRect(MTLScissorRect(x: left, y: top, width: right - left, height: bottom - top))
        bind(one, in: buffer)
        for mesh in one.draws where mesh.seen < mesh.instances {
          encoder.setRenderPipelineState(mesh.isFading ? fadingPipeline : meshPipeline)
          draw(mesh, mesh.seen..<mesh.instances, in: encoder, from: indices)
        }
        if !one.boards.isEmpty, let pictures {
          bindPage(pictures, in: buffer)
          encoder.setRenderPipelineState(boardPipeline)
          encoder.drawPrimitives(primitiveType: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: one.boards.count, baseInstance: one.boards.lowerBound)
        }
        // Last, so that only the sky that is seen costs time.
        if !one.layer.isClear {
          encoder.setRenderPipelineState(skyPipeline)
          encoder.drawPrimitives(primitiveType: .triangle, vertexStart: 0, vertexCount: 3)
        }
        if one.layer.frame.rush > 0.02 {
          encoder.setRenderPipelineState(streakPipeline)
          encoder.drawPrimitives(primitiveType: .triangle, vertexStart: 0, vertexCount: 3)
        }
      }
      if veil > 0, let kept {
        encoder.setViewport(MTLViewport(originX: 0, originY: 0, width: wide, height: high, znear: 0, zfar: 1))
        encoder.setScissorRect(MTLScissorRect(x: 0, y: 0, width: target.width, height: target.height))
        bindPage(kept, in: buffer)
        encoder.setRenderPipelineState(veilPipeline)
        encoder.drawPrimitives(primitiveType: .triangle, vertexStart: 0, vertexCount: 3, instanceCount: 1, baseInstance: Self.mostBoards - 1)
      }
      encoder.endEncoding()
    }
    commands.endCommandBuffer()
    return true
  }

  /// What the next that is drawn reads.
  private func bind(_ one: Drawing, in buffer: any MTLBuffer) {
    table.setAddress(buffer.gpuAddress + UInt64(one.scene), index: 0)
    table.setAddress(buffer.gpuAddress + UInt64(Self.instancesStart), index: 2)
    table.setTexture(shadowMaps[one.shadow ?? 0].gpuResourceID, index: 0)
  }

  private func bindPage(_ page: any MTLTexture, in buffer: any MTLBuffer) {
    table.setAddress(buffer.gpuAddress + UInt64(Self.boardsStart), index: 2)
    table.setTexture(page.gpuResourceID, index: 1)
  }

  func draw(_ layers: [Layer], veil: Double = 0, into drawable: any CAMetalDrawable) {
    guard encode(layers, veil: veil, into: drawable.texture) else { return }
    queue.waitForDrawable(drawable)
    queue.commit([commands])
    queue.signalDrawable(drawable)
    queue.signalEvent(done, value: self.frame)
    drawable.present()
  }

  /// Draws a frame and waits for it. `target` can be read when this returns.
  func draw(_ frame: Frame, into target: any MTLTexture) {
    replace([], with: [target])
    guard encode([Layer(frame)], into: target) else { return }
    queue.commit([commands])
    queue.signalEvent(done, value: self.frame)
    replace([target], with: [])
  }

  /// The pictures that hang on boards, on a page as large as what is drawn next. Says whether they are there.
  func hang(_ layers: [Layer], width: Int, height: Int) -> Bool {
    pictures = page(pictures, width: width, height: height)
    return pictures?.width == width && pictures?.height == height && draw(layers, on: pictures)
  }

  /// What a veil shows.
  func keep(_ layers: [Layer], width: Int, height: Int) {
    kept = page(kept, width: width, height: height)
    draw(layers, on: kept)
  }

  /// The same one when it has the size. Never `inout`: `encode` reads both pages, in a release build also when it uses none, and Swift
  /// stops the app when that is while one of them is changed.
  private func page(_ old: (any MTLTexture)?, width: Int, height: Int) -> (any MTLTexture)? {
    if let old, old.width == width, old.height == height { return old }
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: Self.pixelFormat, width: width, height: height, mipmapped: false)
    descriptor.storageMode = .private
    descriptor.usage = [.renderTarget, .shaderRead]
    guard let new = device.makeTexture(descriptor: descriptor) else { return old }
    replace([old], with: [new])
    return new
  }

  @discardableResult private func draw(_ layers: [Layer], on page: (any MTLTexture)?) -> Bool {
    guard let page, encode(layers, into: page) else { return false }
    queue.commit([commands])
    queue.signalEvent(done, value: self.frame)
    return true
  }

  private func start(_ encoder: any MTL4RenderCommandEncoder) {
    // Every pass writes to what the pass before it, or the last frame, may still read or write.
    encoder.barrier(afterQueueStages: .fragment, beforeStages: .fragment, visibilityOptions: .device)
    encoder.setDepthStencilState(depth)
    encoder.setArgumentTable(table, stages: [.vertex, .fragment])
  }

  private func draw(
    _ one: Draw, _ instances: Range<Int>, in encoder: any MTL4RenderCommandEncoder,
    from indices: any MTLBuffer
  ) {
    let start = one.mesh.firstIndex * MemoryLayout<UInt32>.stride
    encoder.drawIndexedPrimitives(
      primitiveType: .triangle, indexCount: one.mesh.indices, indexType: .uint32,
      indexBuffer: indices.gpuAddress + UInt64(start), indexBufferLength: indices.length - start,
      instanceCount: instances.count, baseVertex: one.mesh.firstVertex, baseInstance: one.firstInstance + instances.lowerBound)
  }

  /// Writes the scenes, the boards and the instances, and returns what to draw.
  private func fill(_ buffer: any MTLBuffer, with layers: ArraySlice<Layer>, veil: Double, height: Int) -> [Drawing] {
    let instances = (buffer.contents() + Self.instancesStart)
      .bindMemory(to: Instance.self, capacity: Self.mostInstances)
    let boards = (buffer.contents() + Self.boardsStart).bindMemory(to: Hanging.self, capacity: Self.mostBoards)
    boards[Self.mostBoards - 1] = Hanging(shade: Float(veil))
    var (count, hung, maps) = (0, 0, 0)
    return layers.enumerated().map { index, layer in
      let (frame, shadow) = (layer.frame, ShadowView(layer.frame))
      var scene = Scene(frame, shadow: shadow, height: height)
      (buffer.contents() + index * Self.sceneSize).copyMemory(from: &scene, byteCount: MemoryLayout<Scene>.size)
      var draws: [Draw] = []
      for batch in frame.drawn(shadow) {
        let shown = batch.instances.prefix(Self.mostInstances - count)
        let mesh = places[batch.mesh]
        guard !shown.isEmpty, mesh.indices > 0 else { continue }
        for (index, instance) in shown.enumerated() { instances[count + index] = instance }
        draws.append(Draw(mesh: mesh, firstInstance: count, instances: shown.count, casting: min(batch.casting, shown.count), seen: batch.seen, isFading: shown[0].look.w < 0))
        count += shown.count
      }
      let first = hung
      for board in layer.boards where hung < Self.mostBoards - 1 {
        boards[hung] = Hanging(transform: board.transform, picture: SIMD4(lowHalf: board.picture.low, highHalf: board.picture.size), shade: board.shade)
        hung += 1
      }
      let map = frame.hasSun && maps < Self.shadowMaps ? maps : nil
      if map != nil { maps += 1 }
      return Drawing(layer: layer, scene: index * Self.sceneSize, shadow: map, draws: draws, boards: first..<hung)
    }
  }

  // MARK: Passes

  private func shadowPass(into map: any MTLTexture) -> MTL4RenderPassDescriptor {
    let pass = MTL4RenderPassDescriptor()
    pass.depthAttachment.texture = map
    pass.depthAttachment.loadAction = .clear
    pass.depthAttachment.clearDepth = 1
    pass.depthAttachment.storeAction = .store
    return pass
  }

  private func pass(
    into target: any MTLTexture, colours: any MTLTexture, depths: any MTLTexture
  ) -> MTL4RenderPassDescriptor {
    let pass = MTL4RenderPassDescriptor()
    pass.colorAttachments[0].texture = colours
    pass.colorAttachments[0].resolveTexture = target
    // The sky covers all of it.
    pass.colorAttachments[0].loadAction = .dontCare
    pass.colorAttachments[0].storeAction = .multisampleResolve
    pass.depthAttachment.texture = depths
    pass.depthAttachment.loadAction = .clear
    pass.depthAttachment.clearDepth = 0
    pass.depthAttachment.storeAction = .dontCare
    return pass
  }

  /// Textures of the same size as `target`, made again when that changes.
  private func samples(
    for target: any MTLTexture
  ) -> (colours: any MTLTexture, depths: any MTLTexture)? {
    if let colours, let depths, colours.width == target.width, colours.height == target.height {
      return (colours, depths)
    }
    func texture(_ format: MTLPixelFormat) -> (any MTLTexture)? {
      let descriptor = MTLTextureDescriptor()
      descriptor.textureType = .type2DMultisample
      descriptor.pixelFormat = format
      descriptor.width = target.width
      descriptor.height = target.height
      descriptor.sampleCount = Self.samples
      descriptor.storageMode = .private
      descriptor.usage = .renderTarget
      return device.makeTexture(descriptor: descriptor)
    }
    guard let newColours = texture(Self.pixelFormat), let newDepths = texture(.depth32Float)
    else { return nil }
    replace([colours, depths], with: [newColours, newDepths])
    colours = newColours
    depths = newDepths
    return (newColours, newDepths)
  }

  // MARK: What the graphics card uses

  /// All that is sent is drawn when this returns.
  func finish() { waitUntilDone(frame) }

  /// Whether it is, or the card has not answered for a second.
  @discardableResult private func waitUntilDone(_ frame: UInt64) -> Bool {
    done.wait(untilSignaledValue: frame, timeoutMS: 1000)
  }

  private func replace(_ old: [(any MTLAllocation)?], with new: [any MTLAllocation]) {
    waitUntilDone(frame)
    for case let one? in old { residency.removeAllocation(one) }
    for one in new { residency.addAllocation(one) }
    residency.commit()
  }
}
