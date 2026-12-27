import SceneKit
import SwiftUI

/// The body on its own floor, seen by one camera. It stands still, or shows how an exercise is done.
final class Theatre {
  let scene = SCNScene(), body = Body(), camera = SCNNode()
  private let holder = SCNNode(), floor = SCNNode()
  private var gear: Gear?, shown: String?, painted = ""
  private(set) var turn: Float = 0
  init() {
    camera.camera = SCNCamera()
    camera.camera!.usesOrthographicProjection = true
    camera.camera!.zFar = 200
    scene.rootNode.addChildNode(camera)
    scene.rootNode.addChildNode(holder)
    holder.addChildNode(body.root)
    scene.background.contents = UIColor.clear
    Body.light(scene)
    let disc = SCNPlane(width: 14, height: 14)
    let paint = SCNMaterial()
    paint.lightingModel = .constant
    paint.diffuse.contents = Self.glow
    paint.writesToDepthBuffer = false
    disc.materials = [paint]
    floor.geometry = disc
    floor.simdOrientation = Turn(angle: -.pi / 2, axis: V3(1, 0, 0))
    floor.simdPosition.y = -8.3
    floor.renderingOrder = -1
    holder.addChildNode(floor)
  }
  private static let glow: UIImage = {
    let size = 128
    let space = CGColorSpaceCreateDeviceRGB()
    let context = CGContext(
      data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let shade = CGGradient(
      colorsSpace: space,
      colors: [CGColor(gray: 0.5, alpha: 0.34), CGColor(gray: 0.5, alpha: 0)] as CFArray,
      locations: [0, 1])!
    context.drawRadialGradient(
      shade, startCenter: .init(x: 64, y: 64), startRadius: 0, endCenter: .init(x: 64, y: 64),
      endRadius: 64, options: [])
    return UIImage(cgImage: context.makeImage()!)
  }()
  func see(_ look: V3, _ size: Float) {
    holder.simdPivot.columns.3 = SIMD4(0, 0, look.z, 1)
    camera.camera!.orthographicScale = Double(size)
    camera.simdPosition = V3(0, look.y + 7, 40)
    camera.simdOrientation = Turn(ix: 0, iy: 0, iz: 0, r: 1)
    camera.simdLook(at: V3(0, look.y, 0), up: V3(0, 1, 0), localFront: V3(0, 0, -1))
  }
  func face(_ angle: Float, over seconds: Double = 0) {
    turn = angle
    SCNTransaction.begin()
    SCNTransaction.animationDuration = seconds
    #if !os(watchOS)
      SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeOut)
    #endif
    holder.simdEulerAngles.y = -angle
    SCNTransaction.commit()
  }
  func show(_ move: Move?, still: Float?) {
    let key = "\(move?.name ?? "") \(still ?? -1)"
    guard key != shown else { return }
    shown = key
    if let gear {
      body.stop(gear)
      gear.root.removeFromParentNode()
    }
    let next = move ?? .standing
    let tools = Gear(next)
    gear = tools
    holder.addChildNode(tools.root)
    body.stand(next, at: still ?? 0, gear: tools)
    #if !os(watchOS)
      if move != nil, still == nil { body.play(next, gear: tools) }
    #endif
  }
  func step(_ move: Move, _ seconds: Double) {
    if let gear { body.stand(move, after: seconds, gear: gear) }
  }
  func paint(_ colours: [String: UIColor], edge: Swift.Set<String>) {
    let key = colours.map { "\($0)\($1)" }.sorted().joined() + edge.sorted().joined()
    guard key != painted else { return }
    painted = key
    body.paint(colours, edge: edge)
  }
}

/// The body in a page. A drag turns it, a tap picks a muscle, or pauses the exercise.
struct Stage: View {
  var move: Move?
  var colours: [String: Color] = [:]
  var edge: Swift.Set<String> = []
  var turn: Float = 0.35
  var look = V3(0, 0.5, 0)
  var size: Float = 9.4
  var tap: ((String, Bool) -> Void)?
  @Environment(\.accessibilityReduceMotion) private var calm
  @Environment(\.colorScheme) private var scheme
  @State private var end = false

  init(_ move: Move) {
    self.move = move
    turn = move.turn
    look = move.look
    size = move.size
    colours = Dictionary(
      uniqueKeysWithValues: move.main.map { ($0, Color.go) }
        + move.helps.map { ($0, Color.go.mix(with: .gray, by: 0.5)) })
  }
  init(
    _ colours: [String: Color] = [:], edge: Swift.Set<String> = [], turn: Float = 0.35,
    look: V3 = V3(0, 0.5, 0), size: Float = 9.4, tap: ((String, Bool) -> Void)? = nil
  ) {
    self.colours = colours
    self.edge = edge
    self.turn = turn
    self.look = look
    self.size = size
    self.tap = tap
  }
  var body: some View {
    Group {
      #if os(watchOS)
        WatchStage(stage: self, still: calm ? (end ? 1 : 0) : nil).onTapGesture { end.toggle() }
      #else
        PhoneStage(
          stage: self, still: calm ? (end ? 1 : 0) : nil, dark: scheme == .dark,
          flip: { end.toggle() })
      #endif
    }
    .accessibilityElement().accessibilityLabel(move.map { "How to do \($0.name)" } ?? "Body")
    .accessibilityAddTraits(.isImage)
  }
  fileprivate func set(_ theatre: Theatre, _ still: Float?, _ ink: (Color) -> UIColor) {
    theatre.see(look, size)
    theatre.show(move, still: move == nil ? 0 : still)
    theatre.paint(colours.mapValues(ink), edge: edge)
  }
}

#if os(watchOS)
  private struct WatchStage: View {
    var stage: Stage, still: Float?
    @State private var theatre = Theatre()
    @State private var crown = 0.0
    var body: some View {
      SceneView(
        scene: theatre.scene, pointOfView: theatre.camera, options: [.rendersContinuously],
        preferredFramesPerSecond: 30
      )
      .focusable().digitalCrownRotation(
        $crown, from: 0, through: 42, sensitivity: .low, isContinuous: true
      )
      .onChange(of: crown) { theatre.face(stage.turn + Float(crown) / 42 * 2 * .pi) }
      .task(id: "\(stage.move?.name ?? "")\(still ?? -1)") {
        guard let move = stage.move, still == nil else { return }
        let start = Date.now
        while !Task.isCancelled {
          theatre.step(move, -start.timeIntervalSinceNow)
          try? await Task.sleep(for: .milliseconds(33))
        }
      }
      .onAppear {
        theatre.face(stage.turn)
        set()
      }.onChange(of: still) { set() }.onChange(of: stage.move?.name) { set() }
    }
    private func set() { stage.set(theatre, still) { UIColor($0) } }
  }
#else
  private struct PhoneStage: UIViewRepresentable {
    var stage: Stage, still: Float?, dark: Bool, flip: () -> Void
    func makeCoordinator() -> Hands { Hands() }
    func makeUIView(context: Context) -> SCNView {
      let view = SCNView()
      let hands = context.coordinator
      view.backgroundColor = .clear
      view.antialiasingMode = .multisampling4X
      view.preferredFramesPerSecond = 60
      view.scene = hands.theatre.scene
      view.pointOfView = hands.theatre.camera
      view.isPlaying = stage.move != nil
      let pan = UIPanGestureRecognizer(target: hands, action: #selector(Hands.pan))
      pan.delegate = hands
      view.addGestureRecognizer(pan)
      view.addGestureRecognizer(UITapGestureRecognizer(target: hands, action: #selector(Hands.tap)))
      return view
    }
    func updateUIView(_ view: SCNView, context: Context) {
      let hands = context.coordinator
      hands.stage = stage
      hands.flip = still == nil ? nil : flip
      if hands.asked != stage.turn {
        hands.theatre.face(stage.turn, over: hands.asked == nil ? 0 : 0.6)
        hands.asked = stage.turn
      }
      let trait = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
      stage.set(hands.theatre, still) { UIColor($0).resolvedColor(with: trait) }
      view.isPlaying = stage.move != nil && still == nil
    }
    static func dismantleUIView(_ view: SCNView, coordinator: Hands) {
      view.isPlaying = false
      view.scene = nil
    }

    final class Hands: NSObject, UIGestureRecognizerDelegate {
      let theatre = Theatre()
      var stage: Stage?, flip: (() -> Void)?, asked: Float?
      private var start: Float = 0
      func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
        guard let pan = gesture as? UIPanGestureRecognizer else { return true }
        let speed = pan.velocity(in: pan.view)
        return abs(speed.x) > abs(speed.y)
      }
      @objc func pan(_ pan: UIPanGestureRecognizer) {
        if pan.state == .began { start = theatre.turn }
        let moved = Float(pan.translation(in: pan.view).x) * 0.011
        if pan.state == .ended {
          theatre.face(start - moved - Float(pan.velocity(in: pan.view).x) * 0.0018, over: 0.6)
        } else {
          theatre.face(start - moved)
        }
      }
      @objc func tap(_ tap: UITapGestureRecognizer) {
        guard let view = tap.view as? SCNView, let stage else { return }
        if stage.move != nil {
          if let flip { flip() } else { theatre.scene.isPaused.toggle() }
          return
        }
        let p = tap.location(in: view)
        func at(_ z: Float) -> V3 { V3(view.unprojectPoint(SCNVector3(Float(p.x), Float(p.y), z))) }
        if let (name, left) = theatre.body.hit(from: at(0), to: at(1)) { stage.tap?(name, left) }
      }
    }
  }
#endif

/// A still of an exercise, taken from the same body.
struct Still: View {
  var name: String, width: CGFloat = 92
  var body: some View {
    Image(uiImage: Picture.named("move-" + name.lowercased().replacing(" ", with: "-"))).resizable()
      .scaledToFit().frame(width: width, height: width)
      .background(.primary.opacity(0.07), in: .rect(cornerRadius: width * 0.24))
      .accessibilityHidden(true)
  }
}
enum Picture {
  static func named(_ name: String) -> UIImage {
    Bundle.main.url(forResource: name, withExtension: "png").flatMap {
      UIImage(contentsOfFile: $0.path)
    } ?? UIImage()
  }
}
