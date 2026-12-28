import Driving
import MetalKit

/// Draws every box as the same cube, moved and scaled.
private let shader = """
  #include <metal_stdlib>
  using namespace metal;

  struct Box { float4 centre; float4 size; };
  struct Corner { float4 position [[position]]; float grey; };

  constant float3 normals[6] = {
    {0, 1, 0}, {0, -1, 0}, {1, 0, 0}, {-1, 0, 0}, {0, 0, 1}, {0, 0, -1}
  };
  constant float shades[6] = { 1, 0.5, 0.8, 0.8, 0.6, 0.7 };
  constant float2 square[6] = { {-1, -1}, {1, -1}, {1, 1}, {-1, -1}, {1, 1}, {-1, 1} };

  vertex Corner corner(uint vertexID [[vertex_id]], uint instance [[instance_id]],
                       constant float4x4 &camera [[buffer(0)]],
                       const device Box *boxes [[buffer(1)]]) {
    uint face = vertexID / 6;
    float2 at = square[vertexID % 6];
    float3 normal = normals[face];
    float3 across = normal.yzx;
    float3 point = (normal + across * at.x + cross(normal, across) * at.y) / 2;
    Box box = boxes[instance];
    Corner out;
    out.position = camera * float4(box.centre.xyz + point * box.size.xyz, 1);
    out.grey = box.centre.w * shades[face];
    return out;
  }

  fragment float4 fill(Corner in [[stage_in]]) { return float4(float3(in.grey), 1); }
  """

/// The same layout as `Box` in the shader. The grey is in `centre.w`.
private struct DrawnBox {
  var centre: SIMD4<Float>
  var size: SIMD4<Float>

  init(_ box: Box, grey: Float) {
    centre = SIMD4(SIMD3<Float>(box.centre), grey)
    size = SIMD4(SIMD3<Float>(box.size), 0)
  }
}

@MainActor
final class Renderer: NSObject, MTKViewDelegate {
  var input = Input()
  /// Called for every frame, to show the state of the kart.
  var show: (Game) -> Void = { _ in }

  private static let framesAtOnce = 3
  private static let mostBoxes = 256

  private var game = Game(track: .first)
  private var lastTime = CACurrentMediaTime()
  private var eye = SIMD3<Float>(0, 5, -7)

  private let queue: any MTL4CommandQueue
  private let commands: any MTL4CommandBuffer
  private let allocators: [any MTL4CommandAllocator]
  private let buffers: [any MTLBuffer]
  private let table: any MTL4ArgumentTable
  private let residency: any MTLResidencySet
  private let pipeline: any MTLRenderPipelineState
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
    view.clearColor = MTLClearColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1)

    let library = try device.makeLibrary(source: shader, options: nil)
    let vertex = MTL4LibraryFunctionDescriptor()
    vertex.library = library
    vertex.name = "corner"
    let fragment = MTL4LibraryFunctionDescriptor()
    fragment.library = library
    fragment.name = "fill"
    let drawing = MTL4RenderPipelineDescriptor()
    drawing.vertexFunctionDescriptor = vertex
    drawing.fragmentFunctionDescriptor = fragment
    drawing.colorAttachments[0].pixelFormat = view.colorPixelFormat
    pipeline = try device.makeCompiler(descriptor: MTL4CompilerDescriptor())
      .makeRenderPipelineState(descriptor: drawing)

    let nearest = MTLDepthStencilDescriptor()
    nearest.depthCompareFunction = .less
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

  /// The camera is first in the buffer, and the boxes after it.
  private static let boxesStart = 256

  func restart() {
    let hadDoubleJump = game.hasDoubleJump
    game = Game(track: .first)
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
    show(game)

    guard let drawable = view.currentDrawable, let pass = view.currentMTL4RenderPassDescriptor
    else { return }
    keepDepthResident(view.depthStencilTexture)

    frame += 1
    if frame > UInt64(Self.framesAtOnce) {
      _ = done.wait(untilSignaledValue: frame - UInt64(Self.framesAtOnce), timeoutMS: 1000)
    }
    let slot = Int(frame % UInt64(Self.framesAtOnce))
    let boxes = fill(buffers[slot], view: view, time: Float(time))
    table.setAddress(buffers[slot].gpuAddress, index: 0)
    table.setAddress(buffers[slot].gpuAddress + UInt64(Self.boxesStart), index: 1)

    allocators[slot].reset()
    commands.beginCommandBuffer(allocator: allocators[slot])
    if let encoder = commands.makeRenderCommandEncoder(descriptor: pass) {
      encoder.setRenderPipelineState(pipeline)
      encoder.setDepthStencilState(depth)
      encoder.setArgumentTable(table, stages: .vertex)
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

  /// Writes the camera and the boxes, and returns how many boxes there are.
  private func fill(_ buffer: any MTLBuffer, view: MTKView, time: Float) -> Int {
    let size = Game.kartSize
    var kart = Box(centre: game.kart, size: size)
    kart.centre.y += size.y / 2
    let floor = game.track.floors.last { $0.start <= game.chaser } ?? game.track.floors[0]
    // Low, so that it never hides the kart from the camera behind.
    let chaser = Box(centre: [0, floor.top + 0.5, game.chaser - 0.5], size: [8, 1, 1])

    var boxes = game.track.floors.map { DrawnBox($0, grey: 0.7) }
    // A shadow straight below, which shows where the kart will land.
    let below = game.track.floors.last {
      $0.start <= game.kart.z && $0.end >= game.kart.z && $0.top <= game.kart.y
        && abs($0.centre.x - game.kart.x) <= $0.size.x / 2
    }
    if let below {
      let centre = SIMD3(game.kart.x, below.top + 0.02, game.kart.z)
      boxes.append(DrawnBox(Box(centre: centre, size: [size.x, 0.04, size.z]), grey: 0.3))
    }
    boxes += [DrawnBox(kart, grey: 0.03), DrawnBox(chaser, grey: 0.1)]
    buffer.contents().advanced(by: Self.boxesStart)
      .copyMemory(from: boxes, byteCount: boxes.count * MemoryLayout<DrawnBox>.stride)

    let at = SIMD3<Float>(game.kart)
    let follow = 1 - exp(-8 * time)
    eye.x += (at.x * 0.7 - eye.x) * follow
    eye.y += (at.y + 5 - eye.y) * follow
    eye.z = at.z - 7
    let target = SIMD3<Float>(eye.x, eye.y - 4, at.z + 12)
    let shape = Float(view.drawableSize.width / max(view.drawableSize.height, 1))
    var camera = perspective(shape: shape) * look(from: eye, to: target)
    buffer.contents().copyMemory(from: &camera, byteCount: MemoryLayout<simd_float4x4>.size)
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
