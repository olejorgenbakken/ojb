import Driving
import MetalKit
import Sky

/// Draws the sky, and every box as the same cube, moved and scaled. A pixel looks for a box between
/// itself and the sun, so there is no shadow map.
private let shader = """
  #include <metal_stdlib>
  using namespace metal;

  struct Scene {
    float4x4 camera;
    float4 eye;      // w: how many boxes
    float4 right;    // w: half the width of the view, one metre away
    float4 up;       // w: half the height
    float4 forward;
    float4 sun;      // Towards the sun
    float4 light;
    float4 ambient;
    float4 zenith;
    float4 horizon;
  };
  // centre.w: grey, size.w: light of its own, turn: cosine and sine of how far it is turned
  struct Box { float4 centre; float4 size; float4 turn; };

  static float3 turned(float3 from, float4 turn) {
    return float3(from.x * turn.x + from.z * turn.y, from.y, from.z * turn.x - from.x * turn.y);
  }
  static float3 turnedBack(float3 from, float4 turn) {
    return turned(from, float4(turn.x, -turn.y, 0, 0));
  }

  static float3 sky(float3 ray, constant Scene &scene) {
    float3 colour = mix(scene.horizon.rgb, scene.zenith.rgb, sqrt(saturate(ray.y)));
    colour *= mix(1.0, 0.45, saturate(-ray.y * 3));
    float near = saturate(dot(ray, scene.sun.xyz));
    float above = smoothstep(-0.01, 0.01, ray.y);
    colour += scene.light.rgb * pow(near, 60.0) * 0.4;
    colour += scene.light.rgb * smoothstep(0.9990, 0.9994, near) * 4 * above;
    return colour;
  }

  struct SkyCorner { float4 position [[position]]; float3 ray; };

  vertex SkyCorner skyCorner(uint vertexID [[vertex_id]], constant Scene &scene [[buffer(0)]]) {
    float2 at = float2(vertexID == 1 ? 3 : -1, vertexID == 2 ? 3 : -1);
    SkyCorner out;
    out.position = float4(at, 1, 1);
    out.ray = scene.forward.xyz + scene.right.xyz * at.x * scene.right.w
      + scene.up.xyz * at.y * scene.up.w;
    return out;
  }

  fragment float4 skyFill(SkyCorner in [[stage_in]], constant Scene &scene [[buffer(0)]]) {
    return float4(sky(normalize(in.ray), scene), 1);
  }

  struct Corner {
    float4 position [[position]];
    float3 place;
    float3 normal [[flat]];
    float shade [[flat]];
    float grey [[flat]];
    float glow [[flat]];
  };

  constant float3 normals[6] = {
    {0, 1, 0}, {0, -1, 0}, {1, 0, 0}, {-1, 0, 0}, {0, 0, 1}, {0, 0, -1}
  };
  constant float shades[6] = { 1, 0.4, 0.75, 0.75, 0.6, 0.6 };
  constant float2 square[6] = { {-1, -1}, {1, -1}, {1, 1}, {-1, -1}, {1, 1}, {-1, 1} };

  vertex Corner corner(uint vertexID [[vertex_id]], uint instance [[instance_id]],
                       constant Scene &scene [[buffer(0)]],
                       const device Box *boxes [[buffer(1)]]) {
    uint face = vertexID / 6;
    float2 at = square[vertexID % 6];
    float3 normal = normals[face];
    float3 across = normal.yzx;
    float3 point = (normal + across * at.x + cross(normal, across) * at.y) / 2;
    Box box = boxes[instance];
    Corner out;
    out.place = box.centre.xyz + turned(point * box.size.xyz, box.turn);
    out.position = scene.camera * float4(out.place, 1);
    out.normal = turned(normal, box.turn);
    out.shade = shades[face];
    out.grey = box.centre.w;
    out.glow = box.size.w;
    return out;
  }

  static bool isShaded(float3 from, constant Scene &scene, const device Box *boxes) {
    uint count = uint(scene.eye.w);
    for (uint i = 0; i < count; i++) {
      float3 reach = boxes[i].size.xyz / 2;
      float3 start = turnedBack(from - boxes[i].centre.xyz, boxes[i].turn);
      float3 ray = turnedBack(scene.sun.xyz, boxes[i].turn);
      float3 inverse = 1 / select(ray, float3(1e-5), abs(ray) < 1e-5);
      float3 one = (-reach - start) * inverse;
      float3 two = (reach - start) * inverse;
      float3 low = min(one, two);
      float3 high = max(one, two);
      float enter = max(max(low.x, low.y), max(low.z, 0.0));
      float leave = min(high.x, min(high.y, high.z));
      if (enter < leave) return true;
    }
    return false;
  }

  fragment float4 fill(Corner in [[stage_in]], constant Scene &scene [[buffer(0)]],
                       const device Box *boxes [[buffer(1)]]) {
    float3 light = scene.ambient.rgb * in.shade;
    float facing = dot(in.normal, scene.sun.xyz);
    if (facing > 0 && scene.light.r > 0
        && !isShaded(in.place + in.normal * 0.03, scene, boxes)) {
      // A low sun still has to light the floor enough to see where it ends.
      light += scene.light.rgb * sqrt(facing);
    }
    float3 colour = in.grey * light + in.glow;
    float far = saturate((distance(in.place, scene.eye.xyz) - 120) / 260);
    return float4(mix(colour, scene.horizon.rgb, far * far), 1);
  }
  """

/// The same layout as `Scene` in the shader.
private struct Scene {
  var camera: simd_float4x4
  var eye: SIMD4<Float>
  var right: SIMD4<Float>
  var up: SIMD4<Float>
  var forward: SIMD4<Float>
  var sun: SIMD4<Float>
  var light: SIMD4<Float>
  var ambient: SIMD4<Float>
  var zenith: SIMD4<Float>
  var horizon: SIMD4<Float>
}

/// The same layout as `Box` in the shader.
private struct DrawnBox {
  var centre: SIMD4<Float>
  var size: SIMD4<Float>
  var turn: SIMD4<Float>

  init(_ box: Box, on path: Path, grey: Float, glow: Float = 0) {
    let heading = path.heading(at: box.centre.z)
    centre = SIMD4(path.place(box.centre), grey)
    turn = [cos(heading), sin(heading), 0, 0]
    size = SIMD4(SIMD3<Float>(box.size), glow)
  }
}

/// Where the track goes in the world, with a point for each metre.
private struct Path {
  private static let start = -100.0
  private var points: [SIMD2<Float>] = []
  private var headings: [Float] = []

  init(_ track: Track) {
    var point = SIMD2<Float>(0, Float(Self.start))
    var heading: Float = 0
    for z in stride(from: Self.start, to: track.length + 400, by: 1) {
      points.append(point)
      headings.append(heading)
      heading += Float(track.curvature(at: z + 0.5))
      point += [sin(heading), cos(heading)]
    }
  }

  private func at(_ z: Double) -> (index: Int, share: Float) {
    let from = max(0, min(Double(points.count - 2), z - Self.start))
    return (Int(from), Float(from - from.rounded(.down)))
  }

  func heading(at z: Double) -> Float {
    let (index, share) = at(z)
    return headings[index] + (headings[index + 1] - headings[index]) * share
  }

  func place(_ onTrack: SIMD3<Double>) -> SIMD3<Float> {
    let (index, share) = at(onTrack.z)
    let middle = points[index] + (points[index + 1] - points[index]) * share
    let heading = heading(at: onTrack.z)
    let x = Float(onTrack.x)
    return [middle.x + cos(heading) * x, Float(onTrack.y), middle.y - sin(heading) * x]
  }
}

/// The floors as they are drawn: straight parts whole, and bends in short pieces.
private func pieces(of track: Track) -> [Box] {
  track.floors.flatMap { floor -> [Box] in
    guard let bend = track.bends.first(where: { floor.start < $0.start && $0.end < floor.end })
    else { return [floor] }
    let count = Int((bend.length / 3).rounded(.up))
    let step = bend.length / Double(count)
    var pieces = [part(of: floor, from: floor.start, to: bend.start)]
    for index in 0..<count {
      let start = bend.start + Double(index) * step
      // A little longer than its place, so that no gap opens on the outside.
      pieces.append(part(of: floor, from: start - 0.15, to: start + step + 0.15))
    }
    return pieces + [part(of: floor, from: bend.end, to: floor.end)]
  }
}

private func part(of floor: Box, from start: Double, to end: Double) -> Box {
  Box(
    centre: [floor.centre.x, floor.centre.y, (start + end) / 2],
    size: [floor.size.x, floor.size.y, end - start])
}

@MainActor
final class Renderer: NSObject, MTKViewDelegate {
  var input = Input()
  /// Called for every frame, to show the state of the kart.
  var show: (Game, UInt64, Date, Light) -> Void = { _, _, _, _ in }
  /// Moves the clock, to see another time of the day.
  var hoursAhead = 0

  private static let framesAtOnce = 3
  private static let mostBoxes = 256

  /// Shown on the screen, so that a track can be talked about.
  private(set) var seed: UInt64
  private var game: Game
  private var path: Path
  private var floors: [Box]
  private var lastTime = CACurrentMediaTime()
  /// Where the camera is on the track: across and up.
  private var eye = SIMD2<Double>(0, 5)

  private let place: Place = {
    let zone = TimeZone.current
    let table = (try? String(contentsOfFile: "/usr/share/zoneinfo/zone.tab", encoding: .utf8)) ?? ""
    return Place(timeZone: zone.identifier, table: table)
      ?? Place(latitude: 45, longitude: Double(zone.secondsFromGMT()) / 240)
  }()

  private let queue: any MTL4CommandQueue
  private let commands: any MTL4CommandBuffer
  private let allocators: [any MTL4CommandAllocator]
  private let buffers: [any MTLBuffer]
  private let table: any MTL4ArgumentTable
  private let residency: any MTLResidencySet
  private let boxPipeline: any MTLRenderPipelineState
  private let skyPipeline: any MTLRenderPipelineState
  private let depth: any MTLDepthStencilState
  private let done: any MTLSharedEvent
  private var frame: UInt64 = 0
  private var depthTexture: (any MTLTexture)?

  init(view: MTKView) throws {
    guard let device = view.device, device.supportsFamily(.metal4),
      let queue = device.makeMTL4CommandQueue(),
      let commands = device.makeCommandBuffer(),
      let done = device.makeSharedEvent()
    else { throw SketchError.noMetal4 }

    view.colorPixelFormat = .bgra8Unorm_srgb
    view.depthStencilPixelFormat = .depth32Float

    let library = try device.makeLibrary(source: shader, options: nil)
    let compiler = try device.makeCompiler(descriptor: MTL4CompilerDescriptor())
    func pipeline(_ vertexName: String, _ fragmentName: String) throws
      -> any MTLRenderPipelineState
    {
      let vertex = MTL4LibraryFunctionDescriptor()
      vertex.library = library
      vertex.name = vertexName
      let fragment = MTL4LibraryFunctionDescriptor()
      fragment.library = library
      fragment.name = fragmentName
      let drawing = MTL4RenderPipelineDescriptor()
      drawing.vertexFunctionDescriptor = vertex
      drawing.fragmentFunctionDescriptor = fragment
      drawing.colorAttachments[0].pixelFormat = view.colorPixelFormat
      return try compiler.makeRenderPipelineState(descriptor: drawing)
    }
    boxPipeline = try pipeline("corner", "fill")
    skyPipeline = try pipeline("skyCorner", "skyFill")

    let nearest = MTLDepthStencilDescriptor()
    nearest.depthCompareFunction = .lessEqual
    nearest.isDepthWriteEnabled = true
    let bindings = MTL4ArgumentTableDescriptor()
    bindings.maxBufferBindCount = 2
    table = try device.makeArgumentTable(descriptor: bindings)
    residency = try device.makeResidencySet(descriptor: MTLResidencySetDescriptor())

    let size = Self.boxesStart + Self.mostBoxes * MemoryLayout<DrawnBox>.stride
    let buffers = (0..<Self.framesAtOnce).compactMap { _ in device.makeBuffer(length: size) }
    let allocators = (0..<Self.framesAtOnce).compactMap { _ in device.makeCommandAllocator() }
    guard let depth = device.makeDepthStencilState(descriptor: nearest),
      buffers.count == Self.framesAtOnce, allocators.count == Self.framesAtOnce
    else { throw SketchError.noMetal4 }

    let seed = UInt64.random(in: 1...9999)
    let track = Track(seed: seed)
    self.seed = seed
    game = Game(track: track)
    path = Path(track)
    floors = pieces(of: track)
    self.queue = queue
    self.commands = commands
    self.done = done
    self.depth = depth
    self.buffers = buffers
    self.allocators = allocators

    for buffer in buffers { residency.addAllocation(buffer) }
    residency.commit()
    queue.addResidencySet(residency)
    if let layer = view.layer as? CAMetalLayer { queue.addResidencySet(layer.residencySet) }
    super.init()
  }

  /// The scene is first in the buffer, and the boxes after it.
  private static let boxesStart = 256

  func restart() {
    let hadDoubleJump = game.hasDoubleJump
    seed = .random(in: 1...9999)
    game = Game(track: Track(seed: seed))
    path = Path(game.track)
    floors = pieces(of: game.track)
    game.hasDoubleJump = hadDoubleJump
  }

  func toggleDoubleJump() {
    game.hasDoubleJump.toggle()
  }

  func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

  func draw(in view: MTKView) {
    let now = CACurrentMediaTime()
    if now - lastTime > 0.25 { lastTime = now - 0.25 }
    // Whole steps, so that a small difference between frames is not seen as a stutter.
    let time = ((now - lastTime) * 120).rounded() / 120
    lastTime += time
    game.advance(by: time, input: input)
    let date = Date.now.addingTimeInterval(Double(hoursAhead) * 3600)
    let sun = Sun(at: date, from: place)
    let light = Light(altitude: sun.altitude)
    show(game, seed, date, light)

    guard let drawable = view.currentDrawable, let pass = view.currentMTL4RenderPassDescriptor
    else { return }
    keepDepthResident(view.depthStencilTexture)

    frame += 1
    if frame > UInt64(Self.framesAtOnce) {
      _ = done.wait(untilSignaledValue: frame - UInt64(Self.framesAtOnce), timeoutMS: 1000)
    }
    let slot = Int(frame % UInt64(Self.framesAtOnce))
    let boxes = fill(buffers[slot], view: view, time: Float(time), sun: sun, light: light)
    table.setAddress(buffers[slot].gpuAddress, index: 0)
    table.setAddress(buffers[slot].gpuAddress + UInt64(Self.boxesStart), index: 1)

    allocators[slot].reset()
    commands.beginCommandBuffer(allocator: allocators[slot])
    if let encoder = commands.makeRenderCommandEncoder(descriptor: pass) {
      encoder.setDepthStencilState(depth)
      encoder.setArgumentTable(table, stages: [.vertex, .fragment])
      encoder.setRenderPipelineState(skyPipeline)
      encoder.drawPrimitives(primitiveType: .triangle, vertexStart: 0, vertexCount: 3)
      encoder.setRenderPipelineState(boxPipeline)
      encoder.drawPrimitives(
        primitiveType: .triangle, vertexStart: 0, vertexCount: 36, instanceCount: boxes)
      encoder.endEncoding()
    }
    commands.endCommandBuffer()

    queue.waitForDrawable(drawable)
    queue.commit([commands])
    queue.signalDrawable(drawable)
    queue.signalEvent(done, value: frame)
    drawable.present()
  }

  private func keepDepthResident(_ texture: (any MTLTexture)?) {
    guard let texture, texture !== depthTexture else { return }
    // The old one stays in the set, because a frame may still be using it. This is a sketch.
    residency.addAllocation(texture)
    residency.commit()
    depthTexture = texture
  }

  /// Writes the scene and the boxes, and returns how many boxes there are.
  private func fill(
    _ buffer: any MTLBuffer, view: MTKView, time: Float, sun: Sun, light: Light
  ) -> Int {
    let size = Game.kartSize
    var kart = Box(centre: game.kart, size: size)
    kart.centre.y += size.y / 2
    let floor = game.track.floors.last { $0.start <= game.chaser } ?? game.track.floors[0]
    // Low, so that it never hides the kart from the camera behind.
    let chaser = Box(centre: [floor.centre.x, floor.top + 0.5, game.chaser - 0.5], size: [8, 1, 1])

    // Only what is near, since each pixel looks through all of them for its shadow.
    var boxes =
      floors
      .filter { $0.end > game.kart.z - 30 && $0.start < game.kart.z + 250 }
      .map { DrawnBox($0, on: path, grey: 0.7) }
    // A shadow straight below, which shows where the kart will land.
    let below = game.track.floors.last {
      $0.start <= game.kart.z && $0.end >= game.kart.z && $0.top <= game.kart.y
        && abs($0.centre.x - game.kart.x) <= $0.size.x / 2
    }
    if let below {
      let centre = SIMD3(game.kart.x, below.top + 0.02, game.kart.z)
      boxes.append(DrawnBox(Box(centre: centre, size: [size.x, 0.04, size.z]), on: path, grey: 0.3))
    }
    // Both shine by themselves in the dark, so that they are never lost against the sky.
    let dark = Float(max(0, min(1, (4 - sun.altitude) / 10)))
    boxes += [
      DrawnBox(kart, on: path, grey: 0.03, glow: 0.6 * dark), DrawnBox(chaser, on: path, grey: 0.1, glow: 0.3 * dark),
    ]
    buffer.contents().advanced(by: Self.boxesStart)
      .copyMemory(from: boxes, byteCount: boxes.count * MemoryLayout<DrawnBox>.stride)

    let at = game.kart
    let follow = Double(1 - exp(-8 * time))
    self.eye.x += (at.x * 0.7 - self.eye.x) * follow
    self.eye.y += (at.y + 5 - self.eye.y) * follow
    // Both follow the track, so the camera turns into a bend ahead of the kart.
    let eye = path.place([self.eye.x, self.eye.y, at.z - 7])
    let target = path.place([self.eye.x, self.eye.y - 4, at.z + 12])
    let shape = Float(view.drawableSize.width / max(view.drawableSize.height, 1))
    let forward = normalize(target - eye)
    let right = normalize(cross([0, 1, 0], forward))
    let half = tan(Float.pi / 6)
    // The track starts to the south, so the sun rises on the left and is ahead in the middle of the day.
    let altitude = Float(sun.altitude) * .pi / 180
    let azimuth = Float(sun.azimuth) * .pi / 180
    let towards = SIMD3(
      -sin(azimuth) * cos(altitude), sin(altitude), -cos(azimuth) * cos(altitude))
    var scene = Scene(
      camera: perspective(shape: shape) * look(from: eye, to: target),
      eye: SIMD4(eye, Float(boxes.count)), right: SIMD4(right, half * shape),
      up: SIMD4(cross(forward, right), half), forward: SIMD4(forward, 0), sun: SIMD4(towards, 0),
      light: SIMD4(light.sun, 0), ambient: SIMD4(light.ambient, 0),
      zenith: SIMD4(light.zenith, 0), horizon: SIMD4(light.horizon, 0))
    buffer.contents().copyMemory(from: &scene, byteCount: MemoryLayout<Scene>.size)
    return boxes.count
  }
}

enum SketchError: Error {
  case noMetal4
}

/// Left-handed, with x to the right and z forward, and depth from 0 to 1.
private func perspective(shape: Float) -> simd_float4x4 {
  let near: Float = 0.1
  let far: Float = 400
  let up = 1 / tan(Float.pi / 6)
  let depth = far / (far - near)
  return simd_float4x4(
    [up / shape, 0, 0, 0], [0, up, 0, 0], [0, 0, depth, 1], [0, 0, -near * depth, 0])
}

private func look(from eye: SIMD3<Float>, to target: SIMD3<Float>) -> simd_float4x4 {
  let forward = normalize(target - eye)
  let right = normalize(cross([0, 1, 0], forward))
  let up = cross(forward, right)
  return simd_float4x4(
    [right.x, up.x, forward.x, 0], [right.y, up.y, forward.y, 0], [right.z, up.z, forward.z, 0],
    [-dot(right, eye), -dot(up, eye), -dot(forward, eye), 1])
}
