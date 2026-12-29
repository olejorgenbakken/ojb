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

  // How a material takes the light: see `Finish` in Material.swift.
  struct Finish { float tint, rim, gloss, size, blur, mirror, softness, unused; };
  // place: its middle, and its radius. light: its colour, and how far it reaches.
  struct Lamp { float4 place; float4 light; };
  struct Scene {
    float4x4 camera;
    float4x4 shadow;  // From the world to the shadow map
    float4 eye;       // w: how much of the world a pixel covers, one metre away
    float4 right;     // w: half the width of the view, one metre away
    float4 up;        // w: half the height
    float4 forward;   // w: how many lamps light what is around them
    float4 shine;     // Towards what lights the mountain. w: how much of it gives shadows
    float4 sun;       // Towards the sun. w: from 0 in daylight to 1 at night
    float4 light;
    float4 ambient;
    float4 zenith;
    float4 horizon;
    float4 hazy;      // The colour of haze
    float4 worldUp;   // The mountain is drawn flat, and the sky is tilted instead. w: haze
    Finish finish[16];
    Lamp lamps[64];
  };
  // paint: its own colour, in light, in shade and in spots. finish: the material, and light of its own
  struct Vertex { float3 position; float3 normal; uint4 paint; float2 uv; float value; uchar4 finish; };
  // look: how much it keeps its own colours, how light its paint is, and 1 when it casts a shadow
  struct Instance { float4x4 transform; uint4 paint; float4 look; };

  // Bright light is pressed together, so that lit snow is never quite white and keeps its shapes.
  static float4 toned(float3 colour) {
    const float knee = 0.9;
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

  constexpr sampler brushes(filter::linear, mip_filter::linear, address::repeat, max_anisotropy(4));

  static float3 sky(float3 ray, constant Scene &scene, texture2d_array<float> paintings) {
    float height = dot(ray, scene.worldUp.xyz);
    float3 colour = mix(scene.horizon.rgb, scene.zenith.rgb, smoothstep(-0.05f, 0.17f, height));
    // A few wide strokes of what is above in what is below, and the other way round.
    float2 around = float2(atan2(ray.x, ray.z) * 1.1f, height * 3);
    float stroke = paintings.sample(brushes, around, \(Material.air.rawValue), level(0)).r * 2 - 1;
    colour = mix(colour, stroke > 0 ? scene.horizon.rgb : scene.zenith.rgb,
                 abs(stroke) * 0.22f * saturate(height * 12));
    // The valley below, in haze.
    colour = mix(colour, scene.hazy.rgb, 1 - smoothstep(-0.04f, 0.02f, height));
    float near = dot(ray, scene.sun.xyz);
    float day = 1 - scene.sun.w;
    float3 warm = mix(scene.horizon.rgb, float3(1, 0.93f, 0.75f), 0.6f);
    colour = mix(colour, warm,
                 day * (0.35f * pow(saturate(near), 14.0f) + 0.4f * pow(saturate(near), 160.0f)));
    // Large, with a clear edge.
    return mix(colour, float3(1, 0.96f, 0.82f),
               day * smoothstep(0.9986f, 0.9988f, near) * smoothstep(-0.01f, 0.01f, height));
  }

  struct SkyCorner { float4 position [[position]]; float3 ray; };

  // One triangle that covers the view, as far away as the depth goes.
  vertex SkyCorner skyCorner(uint vertexID [[vertex_id]], constant Scene &scene [[buffer(0)]]) {
    float2 at = float2(vertexID == 1 ? 3 : -1, vertexID == 2 ? 3 : -1);
    SkyCorner out;
    out.position = float4(at, 1, 1);
    out.ray = scene.forward.xyz + scene.right.xyz * at.x * scene.right.w
      + scene.up.xyz * at.y * scene.up.w;
    return out;
  }

  fragment float4 skyFill(SkyCorner in [[stage_in]], constant Scene &scene [[buffer(0)]],
                          texture2d_array<float> paintings [[texture(1)]]) {
    return toned(sky(normalize(in.ray), scene, paintings));
  }

  // Few grains, each a mirror that catches the sun for a moment as the eye passes.
  static float glitter(float2 on, float3 ray, float footprint) {
    float3 grain = scatter(on);
    float turn = grain.z * 7 + dot(ray, float3(23, 17, 19));
    float shine = smoothstep(0.8f, 1.0f, abs(turn - floor(turn) - 0.5f) * 2);
    float2 away = on - floor(on) - 0.1f - 0.8f * grain.xy;
    float radius = max(0.02f, footprint);
    float spot = 1 - smoothstep(radius * 0.4f, radius, length(away));
    return 1.5f * shine * spot * saturate(1.5f - footprint * 18);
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
        float2 point = middle + float2(x, y) * softness / float(map.get_width());
        open += map.sample_compare(nearer, point, at.z - 0.0002f) / 9;
      }
    }
    return mix(open, 1.0f, smoothstep(0.8f, 1.0f, edge));
  }

  // None on the next two floors, and never so much that the mountains far away are gone.
  static float haze(float3 place, float distance, constant Scene &scene) {
    float ahead = max(0.0f, distance - 45) / (260 - 170 * scene.worldUp.w);
    float below = max(0.0f, scene.eye.y - 14 - place.y) / 30;
    return (0.33f + 0.5f * scene.worldUp.w) * (1 - exp(-ahead * ahead - below));
  }

  struct Corner {
    float4 position [[position]];
    float3 place;
    float3 normal;
    float depth;
    float2 uv;
    half3 base;
    half3 light;
    half3 shade;
    half3 spot;
    half value;
    half glow;
    half2 look [[flat]];
    ushort material [[flat]];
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
    out.uv = from.uv;
    // A mesh without a paint of its own takes the one of the copy.
    uint4 paint = from.paint.x >> 24 == 0 ? instance.paint : from.paint;
    out.base = half3(unpack_unorm4x8_srgb_to_float(paint.x).rgb);
    out.light = half3(unpack_unorm4x8_srgb_to_float(paint.y).rgb);
    out.shade = half3(unpack_unorm4x8_srgb_to_float(paint.z).rgb);
    out.spot = half3(unpack_unorm4x8_srgb_to_float(paint.w).rgb);
    out.value = from.value + instance.look.y;
    out.glow = from.finish.y / 255.0f;
    out.look = half2(instance.look.xy);
    out.material = from.finish.x;
    return out;
  }

  // What a surface looks like in the light: see "Places and light" and "Materials" in `STYLE.md`.
  fragment float4 fill(Corner in [[stage_in]], constant Scene &scene [[buffer(0)]],
                       depth2d<float> map [[texture(0)]],
                       texture2d_array<float> paintings [[texture(1)]]) {
    Finish finish = scene.finish[in.material];
    float3 away = in.place - scene.eye.xyz;
    float3 ray = normalize(away);
    float3 normal = normalize(in.normal);
    // How much of the world a pixel covers. What is smaller than that would only flicker.
    float footprint = in.depth * scene.eye.w;
    // The strokes: from -1 for shade to 1 for light, and how much of the spot.
    float2 brush = paintings.sample(brushes, in.uv, in.material).rg * float2(2, 1) - float2(1, 0);
    float direct = scene.shine.w;
    float keeps = in.look.x;
    float own = in.glow;

    // A flat floor in the sun always gets all of the light, however low the sun is.
    float facing = dot(normal, scene.shine.xyz);
    float share = max(0.0f, facing / scene.shine.y);
    float strong = share < 1 ? sqrt(share) : 1.15f - 0.15f / share;
    float open = 1;
    if (direct > 0 && facing > 0) {
      open = openness(in.place, normal, facing, 0.7f + 0.35f * finish.softness, scene, map);
    }
    float sunny = 1 - direct + direct * strong * open;

    // Where the paint goes: above 0 towards its light, and below towards its shade.
    float value = in.value + brush.x;
    // Brass mirrors a light sky, a dark line where the mountain begins, and light snow.
    float mirrored = dot(ray - normal * 2 * dot(ray, normal), scene.worldUp.xyz);
    value += finish.mirror * (0.7f * smoothstep(0.05f, 0.12f, mirrored)
      - 1.1f * (1 - smoothstep(0.1f, 0.35f, abs(mirrored + 0.2f))));
    // What is not lit goes towards its own shade colour and is not only darker. What keeps its own
    // colours has a light that follows the camera instead, so it always has a side in light and one in
    // shade.
    float side = dot(normal, scene.right.xyz * -0.44f + scene.up.xyz * 0.75f - scene.forward.xyz * 0.5f);
    float lightness = mix(min(sunny, 1.0f), saturate(0.55f + 0.55f * side), keeps);
    value += (1 - finish.softness) * (1 - own) * (0.5f * lightness - 0.4f);
    value = clamp(value, -1.0f, 1.0f);

    // On snow, shade is the sunlight that does not get there.
    float3 sun = scene.light.rgb * sunny * (1 - finish.softness * max(0.0f, -value));
    float3 below = (scene.ambient.rgb + scene.light.rgb) * 0.15f * (0.5f - 0.5f * normal.y);
    float3 lit = scene.ambient.rgb * (0.8f + 0.2f * normal.y) + sun + below;
    // Only what is pale takes all of the colour of the light, or turquoise would be grey at sunset. And
    // the pale would be grey in shade without it.
    float strength = dot(lit, float3(0.2126f, 0.7152f, 0.0722f));
    float3 base = float3(in.base);
    float pale = min3(base.r, base.g, base.b) / max(max3(base.r, base.g, base.b), 0.001f);
    float3 shown = mix(float3(strength), lit, max(finish.tint, pale));
    shown = mix(shown, float3(0.8f + 0.25f * side), keeps);
    shown = mix(shown, float3(1), own);

    float3 light = float3(in.light);
    float3 colour = value > 0 ? mix(base, light, value) : mix(base, float3(in.shade), -value);
    colour = mix(colour, float3(in.spot), brush.y) * shown;
    for (int index = 0; index < int(scene.forward.w); index++) {
      Lamp one = scene.lamps[index];
      float3 to = one.place.xyz - in.place;
      float far = length(to);
      float near = saturate(1 - far / one.light.w);
      colour += base * one.light.rgb
        * (scene.sun.w * near * near * (0.6f + 0.6f * max(0.0f, dot(normal, to) / far)));
    }

    // A highlight has an edge, and snow has single grains of it when the sun is low.
    float3 middle = normalize(scene.shine.xyz - ray);
    float shine = finish.gloss * smoothstep(finish.size, finish.size + finish.blur, dot(normal, middle));
    colour = mix(colour, light * max(strength, keeps), shine * direct * open);
    if (finish.softness > 0 && direct > 0) {
      float low = (1 - smoothstep(0.25f, 0.5f, scene.shine.y)) * direct * open;
      colour += scene.light.rgb * glitter(in.place.xz, ray, footprint) * low * max(0.0f, normal.y);
    }
    float edge = pow(saturate(1 - abs(dot(normal, ray))), 3.0f) * (1 - max(0.0f, normal.y));
    colour = mix(colour, scene.horizon.rgb, edge * finish.rim * (1 - own));
    // What shines is seen through it.
    return toned(mix(colour, scene.hazy.rgb, haze(in.place, length(away), scene) * (1 - max(own, keeps))));
  }

  struct Glow { float4 position [[position]]; float2 at; float3 light [[flat]]; };

  // A square in front of each lamp, three times as wide.
  vertex Glow glowCorner(uint vertexID [[vertex_id]], uint instanceID [[instance_id]],
                         constant Scene &scene [[buffer(0)]]) {
    Lamp lamp = scene.lamps[instanceID];
    float3 from = lamp.place.xyz - scene.eye.xyz;
    float deep = dot(from, scene.forward.xyz);
    float far = deep - lamp.place.w;
    Glow out;
    out.at = float2(vertexID & 1 ? 1 : -1, vertexID & 2 ? 1 : -1);
    float3 aside = (scene.right.xyz * out.at.x + scene.up.xyz * out.at.y) * 3 * lamp.place.w;
    out.position = scene.camera * float4(scene.eye.xyz + from * (far / deep) + aside, 1);
    out.light = lamp.light.rgb * (0.3f * (1 - haze(lamp.place.xyz, length(from), scene)));
    // Behind the camera there is none.
    if (far <= 0.1f) out.position = float4(0, 0, -1, 1);
    return out;
  }

  // The soft light around a lamp, on top of all else.
  fragment float4 glowFill(Glow in [[stage_in]]) {
    float near = saturate(1 - length(in.at));
    return float4(in.light * near * near, 1);
  }

  vertex float4 shadowCorner(uint vertexID [[vertex_id]], uint instanceID [[instance_id]],
                             constant Scene &scene [[buffer(0)]],
                             const device Vertex *vertices [[buffer(1)]],
                             const device Instance *instances [[buffer(2)]]) {
    float4 place = instances[instanceID].transform * float4(vertices[vertexID].position, 1);
    return scene.shadow * place;
  }
  """

/// The first part of `Scene` in the shader. The table of `Finish` comes after it, and then the lamps.
private struct Scene {
  var camera: Transform
  var shadow: Transform
  var eye: SIMD4<Float>
  var right: SIMD4<Float>
  var up: SIMD4<Float>
  var forward: SIMD4<Float>
  var shine: SIMD4<Float>
  var sun: SIMD4<Float>
  var light: SIMD4<Float>
  var ambient: SIMD4<Float>
  var zenith: SIMD4<Float>
  var horizon: SIMD4<Float>
  var haze: SIMD4<Float>
  var worldUp: SIMD4<Float>

  static let mostMaterials = 16
  static let finishes = Material.allCases.map(\.finish)

  init(_ frame: Frame, shadow view: ShadowView, height: Int) {
    let (camera, light) = (frame.camera, frame.light)
    self.camera = camera.matrix
    shadow = view.matrix
    eye = SIMD4(camera.eye, camera.half.y * 2 / Float(height))
    right = SIMD4(camera.right, camera.half.x)
    up = SIMD4(camera.up, camera.half.y)
    // By day a lamp does not light anything, so then no time is spent on it.
    forward = SIMD4(camera.forward, light.dark > 0 ? Float(min(frame.lamps.count, Frame.lit)) : 0)
    shine = SIMD4(frame.shine, light.direct)
    sun = SIMD4(frame.sun, light.dark)
    self.light = SIMD4(light.sun, 0)
    ambient = SIMD4(light.ambient, 0)
    zenith = SIMD4(light.zenith, 0)
    horizon = SIMD4(light.horizon, 0)
    haze = SIMD4(light.haze, 0)
    worldUp = SIMD4(frame.worldUp, frame.haze)
  }

  func write(to place: UnsafeMutableRawPointer, lamps: [Lamp]) {
    place.storeBytes(of: self, as: Scene.self)
    let finishes = place + MemoryLayout<Scene>.stride
    Self.finishes.withUnsafeBytes {
      UnsafeMutableRawBufferPointer(start: finishes, count: $0.count).copyMemory(from: $0)
    }
    lamps.withUnsafeBytes {
      UnsafeMutableRawBufferPointer(
        start: finishes + Self.mostMaterials * MemoryLayout<Finish>.stride, count: $0.count
      ).copyMemory(from: $0)
    }
  }
}

enum SketchError: Error {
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
  /// Twice what the tests of `World` allow. More than this is left out.
  private static let mostInstances = 8000
  /// The scene is first in the buffer of a frame, and the instances after it.
  private static let instancesStart = 4096

  /// Where a mesh is in the two buffers that all of them share.
  private struct Place {
    var firstIndex: Int
    var indices: Int
    var firstVertex: Int
    var bounds: (middle: SIMD3<Float>, radius: Float)
  }

  private struct Draw {
    var mesh: Place
    var firstInstance: Int
    var instances: Int
    /// How many of the first ones have a shadow in the map.
    var casting: Int
  }

  let device: any MTLDevice
  let queue: any MTL4CommandQueue
  private let commands: any MTL4CommandBuffer
  private let allocators: [any MTL4CommandAllocator]
  private let frames: [any MTLBuffer]
  private let table: any MTL4ArgumentTable
  private let residency: any MTLResidencySet
  private let meshPipeline: any MTLRenderPipelineState
  private let skyPipeline: any MTLRenderPipelineState
  private let shadowPipeline: any MTLRenderPipelineState
  private let glowPipeline: any MTLRenderPipelineState
  private let depth: any MTLDepthStencilState
  /// For what is seen through: hidden by what is in front of it, and hides nothing.
  private let seenThrough: any MTLDepthStencilState
  private let shadowMap: any MTLTexture
  /// The strokes of every material, one behind the other.
  private let paintings: any MTLTexture
  private let done: any MTLSharedEvent
  private var frame: UInt64 = 0

  private var places: [Place] = []
  private var vertices: (any MTLBuffer)?
  private var indices: (any MTLBuffer)?
  /// The picture and its depth before the samples of each pixel become one.
  private var colours: (any MTLTexture)?
  private var depths: (any MTLTexture)?

  init(device: (any MTLDevice)?) throws {
    guard let device, device.supportsFamily(.metal4), let queue = device.makeMTL4CommandQueue(),
      let commands = device.makeCommandBuffer(), let done = device.makeSharedEvent()
    else { throw SketchError.noMetal4 }

    let library = try device.makeLibrary(source: shader, options: nil)
    let compiler = try device.makeCompiler(descriptor: MTL4CompilerDescriptor())
    func pipeline(_ vertexName: String, _ fragmentName: String?, adds: Bool = false) throws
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
        if adds {
          drawing.colorAttachments[0].blendingState = .enabled
          drawing.colorAttachments[0].sourceRGBBlendFactor = .one
          drawing.colorAttachments[0].destinationRGBBlendFactor = .one
        }
      }
      return try compiler.makeRenderPipelineState(descriptor: drawing)
    }
    meshPipeline = try pipeline("corner", "fill")
    skyPipeline = try pipeline("skyCorner", "skyFill")
    glowPipeline = try pipeline("glowCorner", "glowFill", adds: true)
    shadowPipeline = try pipeline("shadowCorner", nil)

    let nearest = MTLDepthStencilDescriptor()
    nearest.depthCompareFunction = .lessEqual
    nearest.isDepthWriteEnabled = true
    let through = MTLDepthStencilDescriptor()
    through.depthCompareFunction = .lessEqual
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
    guard let depth = device.makeDepthStencilState(descriptor: nearest),
      let seenThrough = device.makeDepthStencilState(descriptor: through),
      let shadowMap = device.makeTexture(descriptor: map),
      let paintings = Self.paintings(for: device),
      frames.count == Self.framesAtOnce, allocators.count == Self.framesAtOnce
    else { throw SketchError.outOfMemory }

    self.device = device
    self.queue = queue
    self.commands = commands
    self.done = done
    self.depth = depth
    self.seenThrough = seenThrough
    self.shadowMap = shadowMap
    self.paintings = paintings
    self.frames = frames
    self.allocators = allocators
    for buffer in frames { residency.addAllocation(buffer) }
    residency.addAllocation(shadowMap)
    residency.addAllocation(paintings)
    residency.commit()
    queue.addResidencySet(residency)
  }

  private static func paintings(for device: any MTLDevice) -> (any MTLTexture)? {
    let all = Painting.all
    let descriptor = MTLTextureDescriptor()
    descriptor.textureType = .type2DArray
    descriptor.pixelFormat = .rg8Unorm
    descriptor.width = Painting.size
    descriptor.height = Painting.size
    descriptor.arrayLength = all.count
    descriptor.mipmapLevelCount = all[0].levels.count
    descriptor.storageMode = .shared
    descriptor.usage = .shaderRead
    guard let texture = device.makeTexture(descriptor: descriptor) else { return nil }
    for (slice, painting) in all.enumerated() {
      for (level, points) in painting.levels.enumerated() {
        let size = Painting.size >> level
        texture.replace(
          region: MTLRegionMake2D(0, 0, size, size), mipmapLevel: level, slice: slice, withBytes: points,
          bytesPerRow: size * MemoryLayout<SIMD2<UInt8>>.stride, bytesPerImage: 0)
      }
    }
    return texture
  }

  /// Puts the meshes of a new track in place of the last ones.
  func load(_ meshes: [Mesh]) throws {
    var all = (vertices: [Vertex](), indices: [UInt32]())
    var places: [Place] = []
    for mesh in meshes {
      places.append(
        Place(
          firstIndex: all.indices.count, indices: mesh.indices.count, firstVertex: all.vertices.count,
          bounds: mesh.bounds))
      all.vertices += mesh.vertices
      all.indices += mesh.indices
    }
    guard
      let vertices = device.makeBuffer(
        bytes: all.vertices, length: all.vertices.count * MemoryLayout<Vertex>.stride),
      let indices = device.makeBuffer(
        bytes: all.indices, length: all.indices.count * MemoryLayout<UInt32>.stride)
    else { throw SketchError.outOfMemory }
    replace([self.vertices, self.indices], with: [vertices, indices])
    self.vertices = vertices
    self.indices = indices
    self.places = places
  }

  /// Writes the commands that draw a frame in `target`, which has to be resident. The caller commits them,
  /// unless there was no memory for them.
  private func encode(_ frame: Frame, into target: any MTLTexture) -> Bool {
    guard let vertices, let indices, let samples = samples(for: target) else { return false }

    self.frame += 1
    waitUntilDone(self.frame - min(self.frame, UInt64(Self.framesAtOnce)))
    let slot = Int(self.frame % UInt64(Self.framesAtOnce))
    let draws = fill(frames[slot], with: frame, height: target.height)
    table.setAddress(frames[slot].gpuAddress, index: 0)
    table.setAddress(vertices.gpuAddress, index: 1)
    table.setAddress(frames[slot].gpuAddress + UInt64(Self.instancesStart), index: 2)
    table.setTexture(shadowMap.gpuResourceID, index: 0)
    table.setTexture(paintings.gpuResourceID, index: 1)

    allocators[slot].reset()
    commands.beginCommandBuffer(allocator: allocators[slot])
    if frame.hasShadows, let encoder = commands.makeRenderCommandEncoder(descriptor: shadowPass()) {
      start(encoder)
      // What is closer to the sun than the map reaches still casts its shadow.
      encoder.setDepthClipMode(.clamp)
      encoder.setRenderPipelineState(shadowPipeline)
      for one in draws where one.casting > 0 { draw(one, one.casting, in: encoder, from: indices) }
      encoder.endEncoding()
    }
    let pass = pass(into: target, colours: samples.colours, depths: samples.depths)
    if let encoder = commands.makeRenderCommandEncoder(descriptor: pass) {
      start(encoder)
      encoder.setRenderPipelineState(meshPipeline)
      for one in draws { draw(one, one.instances, in: encoder, from: indices) }
      // Last, so that only the sky that is seen costs time.
      encoder.setRenderPipelineState(skyPipeline)
      encoder.drawPrimitives(primitiveType: .triangle, vertexStart: 0, vertexCount: 3)
      if !frame.lamps.isEmpty {
        encoder.setRenderPipelineState(glowPipeline)
        encoder.setDepthStencilState(seenThrough)
        encoder.drawPrimitives(
          primitiveType: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: frame.lamps.count)
      }
      encoder.endEncoding()
    }
    commands.endCommandBuffer()
    return true
  }

  func draw(_ frame: Frame, into drawable: any CAMetalDrawable) {
    guard encode(frame, into: drawable.texture) else { return }
    queue.waitForDrawable(drawable)
    queue.commit([commands])
    queue.signalDrawable(drawable)
    queue.signalEvent(done, value: self.frame)
    drawable.present()
  }

  /// Draws a frame and waits for it. `target` can be read when this returns.
  func draw(_ frame: Frame, into target: any MTLTexture) {
    replace([], with: [target])
    guard encode(frame, into: target) else { return }
    queue.commit([commands])
    queue.signalEvent(done, value: self.frame)
    replace([target], with: [])
  }

  private func start(_ encoder: any MTL4RenderCommandEncoder) {
    // Every pass writes to what the pass before it, or the last frame, may still read or write.
    encoder.barrier(afterQueueStages: .fragment, beforeStages: .fragment, visibilityOptions: .device)
    encoder.setDepthStencilState(depth)
    encoder.setArgumentTable(table, stages: [.vertex, .fragment])
  }

  private func draw(
    _ one: Draw, _ instances: Int, in encoder: any MTL4RenderCommandEncoder,
    from indices: any MTLBuffer
  ) {
    let start = one.mesh.firstIndex * MemoryLayout<UInt32>.stride
    encoder.drawIndexedPrimitives(
      primitiveType: .triangle, indexCount: one.mesh.indices, indexType: .uint32,
      indexBuffer: indices.gpuAddress + UInt64(start), indexBufferLength: indices.length - start,
      instanceCount: instances, baseVertex: one.mesh.firstVertex, baseInstance: one.firstInstance)
  }

  /// Writes the scene and the instances, and returns what to draw.
  private func fill(_ buffer: any MTLBuffer, with frame: Frame, height: Int) -> [Draw] {
    let shadow = ShadowView(frame)
    Scene(frame, shadow: shadow, height: height).write(to: buffer.contents(), lamps: frame.lamps)
    let instances = (buffer.contents() + Self.instancesStart)
      .bindMemory(to: Instance.self, capacity: Self.mostInstances)
    var count = 0
    var draws: [Draw] = []
    for batch in frame.batches {
      let shown = batch.instances.prefix(Self.mostInstances - count)
      let mesh = places[batch.mesh]
      guard !shown.isEmpty, mesh.indices > 0 else { continue }
      // The ones with a shadow first and the others from the back, so that the shadow map leaves them out.
      var (casting, last) = (0, shown.count)
      for instance in shown {
        if instance.look.z > 0, shadow.reaches(mesh.bounds, at: instance.transform) {
          instances[count + casting] = instance
          casting += 1
        } else {
          last -= 1
          instances[count + last] = instance
        }
      }
      draws.append(Draw(mesh: mesh, firstInstance: count, instances: shown.count, casting: casting))
      count += shown.count
    }
    return draws
  }

  // MARK: Passes

  private func shadowPass() -> MTL4RenderPassDescriptor {
    let pass = MTL4RenderPassDescriptor()
    pass.depthAttachment.texture = shadowMap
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
    pass.depthAttachment.clearDepth = 1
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

  private func waitUntilDone(_ frame: UInt64) {
    _ = done.wait(untilSignaledValue: frame, timeoutMS: 5000)
  }

  private func replace(_ old: [(any MTLAllocation)?], with new: [any MTLAllocation]) {
    waitUntilDone(frame)
    for case let one? in old { residency.removeAllocation(one) }
    for one in new { residency.addAllocation(one) }
    residency.commit()
  }
}
