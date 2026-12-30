import SceneKit
import SwiftUI

extension MuscleState {
  /// What the muscle is painted with. One that is done is plain.
  var colour: Color? {
    switch self {
    case .ready: .brand
    case .done: nil
    case .resting: Color(red: 0.6, green: 0.545, blue: 0.8)
    case .pain: Color(red: 0.8, green: 0.16, blue: 0.15)
    }
  }
}

/// The body on Training. Each muscle has the colour of its state. One that is chosen is turned to
/// the camera and seen up close, and two fingers zoom anywhere.
struct MuscleStage: View {
  /// For a part, as "chest", or for one side of it, as "left deltoids". A part without one is plain.
  var states: [String: MuscleState]
  /// The parts that are chosen together, or one side of a part. The places in here are what `focus`
  /// and `marks` speak of. The first that a tap fits is the one.
  var groups: [[String]]
  @Binding var focus: Int?
  /// Where the icons go. None while the body turns, or is not seen whole.
  var marks: Binding<[MuscleMark]>?
  /// Seen from another place than the whole body, by hand. Set it to false to go back.
  @Binding var isZoomed: Bool
  /// How wide an icon is, and how much there is from the middle of one to the next.
  var icon: CGFloat = 30, apart: CGFloat = 44
  /// How much is hidden from the bottom while a muscle is chosen.
  var covered: CGFloat = 0
  /// True while something beside it is scrolled.
  var pause: Pause?
  final class Pause { var isOn = false }
  @Environment(\.accessibilityReduceMotion) private var calm
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    TimelineView(.everyMinute) { time in
      Screened(
        stage: self, calm: calm, dark: scheme == .dark, isNight: Self.isNight(time.date))
    }
    .accessibilityElement().accessibilityLabel("Body").accessibilityAddTraits(.isImage)
  }

  /// Goes by the clock, since the sun is up all night in summer.
  private static func isNight(_ date: Date) -> Bool {
    #if DEBUG
      // -asleep YES or NO, whatever the time.
      if let asked = UserDefaults.standard.string(forKey: "asleep") { return asked == "YES" }
    #endif
    let hour = Calendar.current.component(.hour, from: date)
    return hour >= 22 || hour < 7
  }

  private struct Screened: UIViewRepresentable {
    var stage: MuscleStage, calm: Bool, dark: Bool, isNight: Bool
    func makeCoordinator() -> Hands { Hands(self) }
    func makeUIView(context: Context) -> SCNView {
      let (view, hands) = (Screen(), context.coordinator)
      view.sized = { [weak hands] in hands?.fill($0) }
      hands.start(view)
      hands.ticked = { [weak hands] in hands?.follow() }
      hands.rests = { [weak hands] in hands?.now.stage.pause?.isOn == true }
      let pan = UIPanGestureRecognizer(target: hands, action: #selector(Hands.pan))
      // Two fingers are for zooming.
      pan.maximumNumberOfTouches = 1
      let pinch = UIPinchGestureRecognizer(target: hands, action: #selector(Hands.pinch))
      let tap = UITapGestureRecognizer(target: hands, action: #selector(Hands.tap))
      for gesture in [pan, pinch, tap] {
        gesture.delegate = hands
        view.addGestureRecognizer(gesture)
      }
      return view
    }
    func updateUIView(_ view: SCNView, context: Context) { context.coordinator.set(self) }
    static func dismantleUIView(_ view: SCNView, coordinator: Hands) { coordinator.stop() }
  }

  private final class Hands: Clock, UIGestureRecognizerDelegate {
    var now: Screened
    private var moved = CGPoint.zero
    /// What was chosen when the finger went down. A button over the body can change it before the tap
    /// is heard here.
    private var before: Int?
    private var isFilled = false, wasZoomed = false
    /// Nil when the icons have to be placed anew.
    private var isPlaced: Bool?
    init(_ now: Screened) {
      self.now = now
      super.init()
      theatre.face(0.35)
    }

    func set(_ next: Screened) {
      let old = now
      now = next
      let stage = next.stage
      // The list can be shorter than when the muscle was chosen.
      let chosen =
        stage.focus.flatMap { stage.groups.indices.contains($0) ? stage.groups[$0] : nil } ?? []
      theatre.lives = !next.calm
      theatre.show(nil, still: nil, calm: next.calm)
      theatre.sleep(next.isNight, glides: !next.calm && next.isNight != old.isNight)
      // The body is lit and not read, so it has the bright colours by day too.
      let trait = UITraitCollection(userInterfaceStyle: .dark)
      theatre.paint(
        stage.states.compactMapValues { state in
          state.colour.map { UIColor($0).resolvedColor(with: trait) }
        },
        edge: Swift.Set(chosen),
        hurt: Swift.Set(stage.states.filter { $0.value == .pain }.keys), dark: next.dark)
      theatre.covered = stage.covered
      theatre.focus(chosen.first, glides: !next.calm)
      if wasZoomed, !stage.isZoomed, old.stage.isZoomed { theatre.reset(glides: !next.calm) }
      if old.stage.groups != stage.groups || old.stage.icon != stage.icon { isPlaced = nil }
      wake()
    }
    func fill(_ size: CGSize) {
      guard size.width > 0, size.height > 0 else { return }
      // Room for the icons on both sides.
      let free = CGRect(origin: .zero, size: size).insetBy(dx: now.stage.icon + 10, dy: 16)
      theatre.fill(size, free: free, above: nil, glides: !now.calm && isFilled)
      (isFilled, isPlaced) = (true, nil)
      wake()
    }

    /// Tells the page what has changed since the last picture.
    func follow() {
      let stage = now.stage
      let isZoomed = theatre.isZoomed && stage.focus == nil
      if isZoomed != wasZoomed {
        wasZoomed = isZoomed
        stage.isZoomed = isZoomed
      }
      guard let marks = stage.marks else { return }
      let isCalm = isFilled && !isHeld && theatre.isCalm
      guard isCalm != isPlaced else { return }
      isPlaced = isCalm
      marks.wrappedValue =
        isCalm
        ? theatre.marks(stage.groups, radius: Float(stage.icon / 2), apart: Float(stage.apart)) : []
    }

    func gestureRecognizer(
      _ gesture: UIGestureRecognizer, shouldReceive touch: UITouch
    ) -> Bool {
      if gesture is UITapGestureRecognizer { before = now.stage.focus }
      return true
    }
    func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
      guard let pan = gesture as? UIPanGestureRecognizer else { return true }
      let speed = pan.velocity(in: pan.view)
      // Up and down scrolls the page, until the body is closer than it was.
      return theatre.isZoomed || abs(speed.x) > abs(speed.y)
    }
    @objc func pinch(_ pinch: UIPinchGestureRecognizer) {
      theatre.zoom(by: Float(pinch.scale), most: 1)
      pinch.scale = 1
      wake()
    }
    @objc func pan(_ pan: UIPanGestureRecognizer) {
      let speed: Float = -0.011
      switch pan.state {
      case .began:
        (moved, isHeld) = (.zero, true)
        theatre.hold()
      case .changed:
        let at = pan.translation(in: pan.view)
        theatre.turn(by: Float(at.x - moved.x) * speed)
        if theatre.isZoomed, let high = pan.view?.bounds.height {
          theatre.climb(by: Float((at.y - moved.y) / high))
        }
        moved = at
      default:
        isHeld = false
        theatre.spin(now.calm ? 0 : Float(pan.velocity(in: pan.view).x) * speed)
      }
      wake()
    }
    @objc func tap(_ tap: UITapGestureRecognizer) {
      guard let view else { return }
      let (p, stage) = (tap.location(in: view), now.stage)
      // An icon under the same finger has chosen already.
      guard stage.focus == before else { return }
      func at(_ z: Float) -> V3 { V3(view.unprojectPoint(SCNVector3(Float(p.x), Float(p.y), z))) }
      guard let (name, isLeft) = theatre.body.hit(from: at(0), to: at(1)) else {
        if before != nil { stage.focus = nil }
        return
      }
      let side = (isLeft ? "left " : "right ") + name
      if let group = stage.groups.firstIndex(where: { $0.contains(name) || $0.contains(side) }) {
        stage.focus = group == before ? nil : group
      }
    }
  }
}
