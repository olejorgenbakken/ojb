import SceneKit
import SwiftUI

/// The body in a page. A drag turns it, a tap picks a muscle, or pauses the exercise.
struct Stage: View {
  var move: Move?
  /// What it does when no exercise is shown. It stands without one.
  var idle: Move?
  var kg: Double?
  var colours: [String: Color] = [:]
  var edge: Swift.Set<String> = []
  var turn: Float = 0.35
  /// Shows only what is above this height, and lets the rest fade away.
  var above: Float?
  /// The room it is done in. Without one it is a studio.
  var place: Spot?
  /// What it has on.
  var wear: [Wear] = []
  /// Takes every tap, wherever on the body it is.
  var rouse: (() -> Void)?
  /// The time of day that lights the studio. A room has its own.
  var hour: Daylight?
  /// The part of the picture that nothing lies on top of, where the picture fills all it is given.
  /// Without it the picture has no edge, and light fades out around the body.
  var free: CGRect?
  /// Which one of the exercises in the session it is. The next one comes in as this one goes out.
  var row: Int?
  var tap: ((String, Bool) -> Void)?
  @Environment(\.accessibilityReduceMotion) private var calm
  @Environment(\.colorScheme) private var scheme
  @State private var end = false
  @State private var size = CGSize.zero

  init(_ move: Move, kg: Double? = nil, in place: Spot? = nil) {
    self.place = place
    self.move = move
    self.kg = kg
    turn = move.turn
    colours = Dictionary(
      uniqueKeysWithValues: move.main.map { ($0, Color.brand) }
        + move.helps.map { ($0, Color.helping) })
  }
  init(
    _ colours: [String: Color] = [:], edge: Swift.Set<String> = [], turn: Float = 0.35,
    above: Float? = nil, idle: Move? = nil,
    wear: [Wear] = [], hour: Daylight? = nil, in place: Spot? = nil,
    tap: ((String, Bool) -> Void)? = nil, rouse: (() -> Void)? = nil
  ) {
    self.place = place
    self.colours = colours
    self.idle = idle
    self.wear = wear
    self.rouse = rouse
    self.hour = hour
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
      if free == nil {
        LinearGradient(
          stops: fade(size.height, low: above != nil), startPoint: .top, endPoint: .bottom
        )
        .mask {
          LinearGradient(stops: fade(size.width), startPoint: .leading, endPoint: .trailing)
        }
      } else {
        Rectangle()
      }
    }
    .onGeometryChange(for: CGSize.self) {
      $0.size
    } action: {
      size = $0
    }
    .padding(free == nil ? -Self.spill : 0)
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
  /// Fills the page behind what is on it, and keeps the body inside the free part.
  func fills(_ free: CGRect, row: Int? = nil) -> some View {
    var all = self
    (all.free, all.row) = (free, row)
    return all.ignoresSafeArea()
  }
  fileprivate func fill(_ theatre: Theatre, _ size: CGSize) {
    let all = CGRect(origin: .zero, size: size)
    theatre.fill(size, free: free ?? all.insetBy(dx: Self.spill, dy: Self.spill), above: above)
  }
  fileprivate func set(_ theatre: Theatre, _ still: Float?, dark: Bool, _ ink: (Color) -> UIColor) {
    // Two bodies cost the most to draw, so a phone that is warm or saves power never has them.
    let device = ProcessInfo.processInfo
    let spares = row != nil && (device.isLowPowerModeEnabled || device.thermalState.rawValue >= 2)
    theatre.show(
      move ?? idle, still: move == nil && idle == nil ? 0 : still, kg: kg,
      calm: still != nil || spares, wear: wear, in: place?.daylight(at: .now, dark: dark),
      hour: hour, row: row)
    theatre.paint(colours.mapValues(ink), edge: edge, dark: dark)
  }
}

#if os(watchOS)
  private struct WatchStage: View {
    var stage: Stage, still: Float?
    @State private var theatre = Theatre()
    @State private var crown = 0.0
    @State private var moves = true
    /// The wrist is down.
    @Environment(\.isLuminanceReduced) private var isDown
    var body: some View {
      SceneView(
        scene: theatre.scene, pointOfView: theatre.camera,
        options: moves && !isDown ? [.rendersContinuously] : [],
        preferredFramesPerSecond: 30
      )
      .onGeometryChange(for: CGSize.self) {
        $0.size
      } action: {
        stage.fill(theatre, $0)
      }
      .focusable().digitalCrownRotation(
        $crown, from: 0, through: 42, sensitivity: .low, isContinuous: true
      )
      .onChange(of: crown) { old, new in
        // Past the end the crown starts over.
        let step = remainder(new - old, 42)
        theatre.turn(by: Float(step) / 42 * 2 * .pi, exactly: false)
      }
      .task(id: isDown) {
        guard !isDown else { return }
        var last = Date.now
        while !Task.isCancelled {
          let now = Date.now
          let moves = theatre.tick(now.timeIntervalSince(last))
          if moves != self.moves { self.moves = moves }
          last = now
          try? await Task.sleep(for: .milliseconds(moves ? 33 : 100))
        }
      }
      .onChange(of: stage.turn) { theatre.face(stage.turn, glides: true) }
      .onAppear {
        theatre.face(stage.turn)
        set()
      }.onChange(of: still) { set() }.onChange(of: (stage.move ?? stage.idle)?.name) { set() }
      .onChange(of: stage.kg) { set() }.onChange(of: stage.place) { set() }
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
      hands.stage = stage
      view.edge = stage.free == nil ? Stage.spill : 0
      view.sized = { [weak hands] size in
        guard let hands, let stage = hands.stage else { return }
        stage.fill(hands.theatre, size)
      }
      hands.start(view)
      let pan = UIPanGestureRecognizer(target: hands, action: #selector(Hands.pan))
      pan.delegate = hands
      view.addGestureRecognizer(pan)
      let pinch = UIPinchGestureRecognizer(target: hands, action: #selector(Hands.pinch))
      pinch.delegate = hands
      view.addGestureRecognizer(pinch)
      view.addGestureRecognizer(UITapGestureRecognizer(target: hands, action: #selector(Hands.tap)))
      return view
    }
    func updateUIView(_ view: SCNView, context: Context) {
      let hands = context.coordinator
      hands.stage = stage
      hands.flip = still == nil ? nil : flip
      if view.bounds.width > 0 { stage.fill(hands.theatre, view.bounds.size) }
      if hands.asked != stage.turn {
        hands.theatre.face(stage.turn, glides: hands.asked != nil)
        hands.asked = stage.turn
      }
      // The body is lit and not read, so it has the bright colours by day too, as the stills have.
      let trait = UITraitCollection(userInterfaceStyle: .dark)
      stage.set(hands.theatre, still, dark: dark) { UIColor($0).resolvedColor(with: trait) }
      hands.wake()
    }
    static func dismantleUIView(_ view: SCNView, coordinator: Hands) { coordinator.stop() }

    final class Hands: Clock, UIGestureRecognizerDelegate {
      var stage: Stage?, flip: (() -> Void)?, asked: Float?
      private var moved = CGPoint.zero
      private var isAlone: Bool {
        var above = view?.superview
        while let one = above {
          if one is UIScrollView { return false }
          above = one.superview
        }
        return stage?.place != nil
      }

      func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
        if gesture is UIPinchGestureRecognizer { return stage?.place != nil }
        guard let pan = gesture as? UIPanGestureRecognizer else { return true }
        let speed = pan.velocity(in: pan.view)
        // Up and down scrolls the page it is on, if it is on one that scrolls.
        return isAlone || abs(speed.x) > abs(speed.y)
      }
      @objc func pinch(_ pinch: UIPinchGestureRecognizer) {
        theatre.zoom(by: Float(pinch.scale))
        pinch.scale = 1
        wake()
      }
      @objc func pan(_ pan: UIPanGestureRecognizer) {
        let speed: Float = -0.011
        switch pan.state {
        case .began:
          moved = .zero
          theatre.hold()
        case .changed:
          let now = pan.translation(in: pan.view)
          theatre.turn(by: Float(now.x - moved.x) * speed)
          if stage?.place != nil { theatre.tilt(by: Float(now.y - moved.y) * 0.006) }
          moved = now
        default:
          // With Reduce Motion the body stops where the finger lets go.
          theatre.spin(flip == nil ? Float(pan.velocity(in: pan.view).x) * speed : 0)
        }
        wake()
      }
      @objc func tap(_ tap: UITapGestureRecognizer) {
        guard let view = tap.view as? SCNView, let stage else { return }
        if let rouse = stage.rouse { return rouse() }
        if stage.move != nil {
          if let flip { flip() } else { theatre.isPaused.toggle() }
          wake()
          return
        }
        let p = tap.location(in: view)
        func at(_ z: Float) -> V3 { V3(view.unprojectPoint(SCNVector3(Float(p.x), Float(p.y), z))) }
        if let (name, left) = theatre.body.hit(from: at(0), to: at(1)) { stage.tap?(name, left) }
      }
    }
  }

  /// A view that says when its size changes, and takes no touches near its edge.
  final class Screen: SCNView {
    var sized: ((CGSize) -> Void)?, edge: CGFloat = 0
    override func layoutSubviews() {
      super.layoutSubviews()
      sized?(bounds.size)
    }
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
      bounds.insetBy(dx: edge, dy: edge).contains(point)
    }
  }

  /// One clock moves both the body and the camera, and stops when neither moves.
  class Clock: NSObject {
    let theatre = Theatre()
    /// What else is done each time.
    var ticked: (() -> Void)?
    /// A finger turns the body.
    var isHeld = false
    private(set) weak var view: SCNView?
    private var link: CADisplayLink?, last: CFTimeInterval?, settled = false
    /// How many pictures a second. Half as many on a phone that is warm or saves power, and while only
    /// the breath moves.
    private var rate = 60

    func start(_ view: SCNView) {
      self.view = view
      view.backgroundColor = .clear
      view.antialiasingMode = .multisampling4X
      view.preferredFramesPerSecond = 60
      view.scene = theatre.scene
      view.pointOfView = theatre.camera
      view.isPlaying = true
      let link = CADisplayLink(target: self, selector: #selector(tick))
      link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
      link.add(to: .main, forMode: .common)
      self.link = link
      // The light of the room is made in the background. A body that stands still is drawn until
      // it is there, or it stays dark.
      Task { [weak self] in
        try? await Task.sleep(for: .seconds(2))
        self?.settled = true
        self?.wake()
      }
    }
    func stop() {
      link?.invalidate()
      view?.isPlaying = false
      view?.scene = nil
    }
    func wake() {
      guard let link, link.isPaused else { return }
      last = nil
      link.isPaused = false
      view?.isPlaying = true
    }
    /// Not on another tab or scrolled away.
    private var isSeen: Bool {
      guard let view, let window = view.window else { return false }
      return window.bounds.intersects(view.convert(view.bounds, to: window))
    }
    @objc private func tick(_ link: CADisplayLink) {
      guard isSeen else {
        last = nil
        view?.isPlaying = false
        return
      }
      if view?.isPlaying == false { view?.isPlaying = true }
      let moves = theatre.tick(last.map { link.targetTimestamp - $0 } ?? 0)
      last = link.targetTimestamp
      ticked?()
      let device = ProcessInfo.processInfo
      let isSpared = device.isLowPowerModeEnabled || device.thermalState.rawValue >= 2
      let wanted = isSpared || theatre.lives && theatre.isCalm && !isHeld ? 30 : 60
      if wanted != rate {
        rate = wanted
        view?.preferredFramesPerSecond = wanted
        link.preferredFrameRateRange = CAFrameRateRange(
          minimum: 30, maximum: Float(wanted), preferred: Float(wanted))
      }
      if !moves, settled {
        link.isPaused = true
        view?.isPlaying = false
      }
    }
  }
#endif

/// The movement when there is a picture of it, or else the muscle.
struct ExercisePicture: View {
  var lift: Lift, width: CGFloat, isFilled: Bool
  init(_ lift: Lift, _ width: CGFloat, isFilled: Bool = true) {
    self.lift = lift
    self.width = width
    self.isFilled = isFilled
  }
  var body: some View {
    if let move = lift.move {
      Still(name: move, width: width, isFilled: isFilled)
    } else {
      Icon(.muscle(lift.group), size: width * 0.8).frame(width: width, height: width)
        .background(.primary.opacity(isFilled ? 0.07 : 0), in: .rect(cornerRadius: width * 0.24))
    }
  }
}

/// A still of an exercise, taken from the same body.
struct Still: View {
  var name: String, width: CGFloat = 92, isFilled = true
  var body: some View {
    Image(uiImage: Picture.named("move-" + name.lowercased().replacing(" ", with: "-"))).resizable()
      .scaledToFit().frame(width: width, height: width)
      .background(.primary.opacity(isFilled ? 0.07 : 0), in: .rect(cornerRadius: width * 0.24))
      .accessibilityHidden(true)
  }
}
