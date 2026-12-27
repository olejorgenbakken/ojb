import SceneKit
import SwiftUI

/// The body in a page. A drag turns it, a tap picks a muscle, or pauses the exercise.
struct Stage: View {
  var move: Move?
  var kg: Double?
  var colours: [String: Color] = [:]
  var edge: Swift.Set<String> = []
  var turn: Float = 0.35
  /// Shows only what is above this height, and lets the rest fade away.
  var above: Float?
  var tap: ((String, Bool) -> Void)?
  @Environment(\.accessibilityReduceMotion) private var calm
  @Environment(\.colorScheme) private var scheme
  @State private var end = false
  @State private var size = CGSize.zero

  init(_ move: Move, kg: Double? = nil) {
    self.move = move
    self.kg = kg
    turn = move.turn
    colours = Dictionary(
      uniqueKeysWithValues: move.main.map { ($0, Color.go) }
        + move.helps.map { ($0, Color.go.mix(with: .gray, by: 0.5)) })
  }
  init(
    _ colours: [String: Color] = [:], edge: Swift.Set<String> = [], turn: Float = 0.35,
    above: Float? = nil, tap: ((String, Bool) -> Void)? = nil
  ) {
    self.colours = colours
    self.edge = edge
    self.turn = turn
    self.above = above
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
    .mask {
      LinearGradient(
        stops: fade(size.height, low: above != nil), startPoint: .top, endPoint: .bottom
      )
      .mask {
        LinearGradient(stops: fade(size.width), startPoint: .leading, endPoint: .trailing)
      }
    }
    .onGeometryChange(for: CGSize.self) {
      $0.size
    } action: {
      size = $0
    }
    .padding(-Self.spill)
    .accessibilityElement().accessibilityLabel(move.map { "How to do \($0.name)" } ?? "Body")
    .accessibilityAddTraits(.isImage)
  }
  /// How far light and shadow reach outside the space the body was given.
  #if os(watchOS)
    fileprivate static let spill: CGFloat = 14
  #else
    fileprivate static let spill: CGFloat = 36
  #endif
  private func fade(_ length: CGFloat, low: Bool = false) -> [Gradient.Stop] {
    let edge = Self.spill / max(length, Self.spill * 3)
    return [
      .init(color: .clear, location: 0), .init(color: .black, location: edge),
      .init(color: .black, location: 1 - edge - (low ? 0.3 : 0)),
      .init(color: .clear, location: 1 - (low ? edge : 0)),
    ]
  }
  fileprivate func set(_ theatre: Theatre, _ still: Float?, dark: Bool, _ ink: (Color) -> UIColor) {
    theatre.show(move, still: move == nil ? 0 : still, kg: kg)
    theatre.paint(colours.mapValues(ink), edge: edge, dark: dark)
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
      .onGeometryChange(for: CGSize.self) {
        $0.size
      } action: {
        theatre.fill($0.width, $0.height, spill: Stage.spill, above: stage.above)
      }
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
      .onChange(of: stage.kg) { set() }
    }
    private func set() { stage.set(theatre, still, dark: true) { UIColor($0) } }
  }
#else
  private struct PhoneStage: UIViewRepresentable {
    var stage: Stage, still: Float?, dark: Bool, flip: () -> Void
    func makeCoordinator() -> Hands { Hands() }
    func makeUIView(context: Context) -> SCNView {
      let view = Screen()
      let hands = context.coordinator
      view.sized = { [weak hands] size in
        guard let hands, let stage = hands.stage else { return }
        hands.theatre.fill(size.width, size.height, spill: Stage.spill, above: stage.above)
      }
      view.backgroundColor = .clear
      view.antialiasingMode = .multisampling4X
      view.preferredFramesPerSecond = 60
      view.scene = hands.theatre.scene
      view.pointOfView = hands.theatre.camera
      view.isPlaying = true
      // The light of the room is made in the background. A body that stands still is drawn until
      // it is there, or it stays dark.
      Task { [weak view, weak hands] in
        try? await Task.sleep(for: .seconds(2))
        hands?.settled = true
        if let view, let hands { view.isPlaying = hands.moving }
      }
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
      stage.set(hands.theatre, still, dark: dark) { UIColor($0).resolvedColor(with: trait) }
      hands.moving = stage.move != nil && still == nil
      view.isPlaying = hands.moving || !hands.settled
    }
    static func dismantleUIView(_ view: SCNView, coordinator: Hands) {
      view.isPlaying = false
      view.scene = nil
    }

    final class Screen: SCNView {
      var sized: ((CGSize) -> Void)?
      override func layoutSubviews() {
        super.layoutSubviews()
        sized?(bounds.size)
      }
      override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: Stage.spill, dy: Stage.spill).contains(point)
      }
    }
    final class Hands: NSObject, UIGestureRecognizerDelegate {
      let theatre = Theatre()
      var settled = false, moving = false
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
