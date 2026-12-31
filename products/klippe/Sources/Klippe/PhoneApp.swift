#if os(iOS)
import AVFoundation
import Driving
import MetalKit
import SwiftUI
import UIKit.UIGestureRecognizerSubclass
import World

struct Phone: UIViewControllerRepresentable {
  let menu: Menu

  func makeUIViewController(context: Context) -> PhoneController { PhoneController(menu: menu) }
  func updateUIViewController(_ controller: PhoneController, context: Context) {}
}

/// The world, with the numbers and the menus over it, as `Desk` puts them together on a Mac.
final class PhoneController: UIViewController {
  private let menu: Menu
  private var drive: Drive?
  private var pauseTop: NSLayoutConstraint?
  private let silence = Silence()
  private var knockers: [Knock.Weight: UIImpactFeedbackGenerator] = [:]

  init(menu: Menu) {
    self.menu = menu
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) { nil }

  override func viewDidLoad() {
    super.viewDidLoad()
    let world = TouchView(frame: view.bounds, device: MTLCreateSystemDefaultDevice())
    let drive: Drive
    do {
      drive = try Drive(view: world, menu: menu)
    } catch {
      let text = VStack(spacing: 8) {
        Text("Klippe does not work on this device.")
        Text(String(describing: error)).font(.footnote)
      }
      .padding()
      return cover(with: UIHostingController(rootView: AnyView(text)))
    }
    // On a Mac there is only a pointer, which cannot hold two places at once, so it is driven with keys there.
    if !ProcessInfo.processInfo.isiOSAppOnMac { drive.hands = Hands(controls: menu.settings.controls) }
    self.drive = drive
    add(world)
    let top = Top()
    let numbers = UIHostingController(rootView: AnyView(TopView(top: top)))
    let menus = UIHostingController(rootView: AnyView(MenuView(menu: menu)))
    let early = EarlyThumbs(world: world) { [unowned self] in
      !menus.view.isHidden && (self.drive?.isGoing == true || self.menu.isDriving)
    }
    view.addGestureRecognizer(early)
    cover(with: numbers)
    let pause = pauseButton()
    cover(with: menus)
    numbers.view.isUserInteractionEnabled = false
    drive.announce = { top.announce($0) }
    drive.tellRaised = { top.tellRaised($0, to: $1) }
    drive.show = { [unowned self] game, run in
      let now = CACurrentMediaTime()
      top.show(game, run: run, waitsFor: self.drive?.waitsFor, missing: self.drive?.missing(in: self.view.bounds.width) ?? .init(), paying: self.drive?.paying)
      let isHidden = self.menu.hidesNumbers(isWide: self.view.bounds.width > self.view.bounds.height)
      if numbers.view.isHidden != isHidden { numbers.view.isHidden = isHidden }
      let isDriving = self.menu.isDriving
      if menus.view.isHidden != isDriving {
        menus.view.isHidden = isDriving
        // The screen does not go dark in a long straight, where nothing is touched.
        UIApplication.shared.isIdleTimerDisabled = isDriving
        if isDriving { early.drive() }
      }
      // It is always there for somebody who cannot lift a thumb to find it. With keys there are no thumbs.
      let isAlways = UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning
      let hidesPause = !isDriving || !isAlways && self.drive?.hands?.areResting(at: now) == false
      if pause.isHidden != hidesPause { pause.isHidden = hidesPause }
    }
    menu.leaving = { [unowned self] in
      // As it is now, since the page under it is already another.
      guard !menus.view.isHidden else { return }
      let page = menus.view.bounds
      let isStill = UIAccessibility.isReduceMotionEnabled
      let (upper, lower) = self.menu.parted(page)
      for (part, way) in [
        (upper, CGPoint(x: 0, y: -upper.maxY)),
        (lower, lower.minX > 0 ? CGPoint(x: lower.width, y: 0) : CGPoint(x: 0, y: lower.height)),
      ] {
        guard let last = menus.view.resizableSnapshotView(from: part, afterScreenUpdates: false, withCapInsets: .zero) else { continue }
        last.frame = part
        last.isUserInteractionEnabled = false
        self.view.addSubview(last)
        UIView.animate(withDuration: isStill ? 0.12 : 0.18, delay: 0, options: .curveEaseIn) {
          if isStill { last.alpha = 0 } else { last.frame = part.offsetBy(dx: way.x, dy: way.y) }
        } completion: { _ in
          last.removeFromSuperview()
        }
      }
    }
    drive.knock = { [unowned self] in self.knocker($0.weight).impactOccurred(intensity: $0.strength) }
    drive.prepareKnock = { [unowned self] in self.knocker($0).prepare() }
    menu.wrote = { [unowned self] in self.becomeFirstResponder() }
    world.drive = drive
    let centre = NotificationCenter.default
    centre.addObserver(self, selector: #selector(leave), name: UIApplication.willResignActiveNotification, object: nil)
    centre.addObserver(self, selector: #selector(comeBack), name: UIApplication.didBecomeActiveNotification, object: nil)
  }

  @objc private func leave() { drive?.leave() }
  @objc private func comeBack() { drive?.comeBack() }

  override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
    super.viewWillTransition(to: size, with: coordinator)
    drive?.rest()
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    pauseTop?.constant = World.pause(width: view.bounds.width, height: view.bounds.height)
  }

  /// At the edge, below the windsock, and on the other side from the thread, where the nut falls.
  private func pauseButton() -> UIButton {
    var look = UIButton.Configuration.filled()
    look.image = UIImage(systemName: "pause.fill")
    look.baseBackgroundColor = UIColor(Color.deepWater)
    look.baseForegroundColor = UIColor(Color.paleStone)
    look.cornerStyle = .fixed
    look.background.cornerRadius = 12
    look.background.strokeColor = UIColor(Color.paleStone)
    look.background.strokeWidth = 1.5
    let button = UIButton(configuration: look, primaryAction: UIAction { [unowned self] _ in self.menu.pause() })
    button.accessibilityLabel = "Pause"
    button.isHidden = true
    button.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(button)
    let safe = view.safeAreaLayoutGuide
    let pauseTop = button.topAnchor.constraint(equalTo: view.topAnchor)
    self.pauseTop = pauseTop
    NSLayoutConstraint.activate([
      button.widthAnchor.constraint(equalToConstant: 44),
      button.heightAnchor.constraint(equalToConstant: 44),
      button.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 12),
      pauseTop,
    ])
    return button
  }

  /// One for each weight, made the first time it is needed.
  private func knocker(_ weight: Knock.Weight) -> UIImpactFeedbackGenerator {
    if let one = knockers[weight] { return one }
    let one = UIImpactFeedbackGenerator(style: weight.style, view: view)
    knockers[weight] = one
    return one
  }

  // MARK: Keys

  override var canBecomeFirstResponder: Bool { true }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    // As small as the window on a Mac. An iPhone has none.
    view.window?.windowScene?.sizeRestrictions?.minimumSize = CGSize(width: 400, height: 480)
    becomeFirstResponder()
  }

  override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
    let keys = presses.compactMap { $0.key }.filter { !$0.modifierFlags.contains(.command) }.compactMap(Key.init)
    if keys.isEmpty { return super.pressesBegan(presses, with: event) }
    for key in keys { drive?.press(key) }
  }

  override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
    for key in presses.compactMap({ $0.key.flatMap(Key.init) }) { drive?.release(key) }
    super.pressesEnded(presses, with: event)
  }

  override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
    drive?.held = []
    super.pressesCancelled(presses, with: event)
  }

  private func add(_ one: UIView) {
    one.frame = view.bounds
    one.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(one)
  }

  private func cover(with controller: UIViewController) {
    addChild(controller)
    controller.view.backgroundColor = .clear
    add(controller.view)
    controller.didMove(toParent: self)
  }
}

extension Knock.Weight {
  fileprivate var style: UIImpactFeedbackGenerator.FeedbackStyle {
    switch self {
    case .soft: .soft
    case .light: .light
    case .rigid: .rigid
    case .medium: .medium
    case .heavy: .heavy
    }
  }
}

/// The game is silent when the phone is, until the player changes the volume while it is open. Then it is heard until it
/// is left. It never stops the music of somebody else.
@MainActor
private final class Silence {
  private let session = AVAudioSession.sharedInstance()
  private var watch: NSKeyValueObservation?
  /// The volume also changes when headphones come or go, and may be changed in another app. Nil while the game is away.
  private var heedsAfter: ContinuousClock.Instant?

  init() {
    keep()
    // It can be told of on any thread, where a closure on the main actor would stop the app.
    watch = session.observe(\.outputVolume) { @Sendable [weak self] _, _ in Task { @MainActor in self?.end() } }
    let centre = NotificationCenter.default
    centre.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
      MainActor.assumeIsolated { self?.wake() }
    }
    centre.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
      MainActor.assumeIsolated { self?.leave() }
    }
    // A call can come and go while the game is still on the screen.
    centre.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
      let hasEnded = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.ended.rawValue
      MainActor.assumeIsolated { hasEnded ? self?.wake() : self?.leave() }
    }
    centre.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
      let reason = (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt).flatMap { AVAudioSession.RouteChangeReason(rawValue: $0) }
      // It is also told when the game itself begins to be heard.
      guard reason == .newDeviceAvailable || reason == .oldDeviceUnavailable else { return }
      MainActor.assumeIsolated { self?.keep() }
    }
  }

  private func keep() {
    if heedsAfter != nil { heedsAfter = .now + .seconds(1) }
    try? session.setCategory(.ambient)
  }

  private func leave() {
    heedsAfter = nil
    keep()
  }

  /// The volume is only told of while the session is active.
  private func wake() {
    try? session.setActive(true)
    heedsAfter = .now + .seconds(1)
  }

  private func end() {
    guard let heedsAfter, .now > heedsAfter, session.outputVolume > 0, session.category != .playback else { return }
    try? session.setCategory(.playback, options: .mixWithOthers)
  }
}

extension Key {
  fileprivate init?(_ key: UIKey) {
    switch key.keyCode {
    case .keyboardLeftArrow: self = .left
    case .keyboardRightArrow: self = .right
    case .keyboardUpArrow: self = .up
    case .keyboardDownArrow: self = .down
    case .keyboardA: self = .a
    case .keyboardD: self = .d
    case .keyboardW: self = .w
    case .keyboardM: self = .m
    case .keyboardN: self = .n
    case .keyboardR: self = .r
    case .keyboardTab: self = .tab
    case .keyboardSpacebar: self = .space
    case .keyboardReturnOrEnter: self = .enter
    case .keyboardDeleteOrBackspace: self = .delete
    case .keyboardEscape: self = .escape
    default: return nil
    }
  }
}

/// Takes the fingers that drive. The menus lie over it, so it gets nothing while they are shown.
private final class TouchView: MTKView {
  weak var drive: Drive? { didSet { isMultipleTouchEnabled = true } }

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
    // Two that land at the same moment come in no order of their own. Then the left one steers.
    for one in touches.sorted(by: { ($0.timestamp, $0.location(in: self).x) < ($1.timestamp, $1.location(in: self).x) }) {
      let place = one.location(in: self)
      drive?.hands?.touch(one.hash, x: place.x, y: place.y, at: one.timestamp)
    }
    drive?.skipCount()
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
    for one in touches {
      // All that the screen has seen since the last frame, so that a quick flick is not cut short.
      for part in event?.coalescedTouches(for: one) ?? [one] {
        let place = part.location(in: self)
        drive?.hands?.move(one.hash, x: place.x, y: place.y, at: part.timestamp)
      }
    }
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    for one in touches { drive?.hands?.lift(one.hash, at: one.timestamp) }
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { touchesEnded(touches, with: event) }
}

/// The thumbs that are put down on the menu when the next track is chosen and before the menu is gone. A touch stays with the view it began in,
/// so they are handed to the world from here. The one that pressed the button came before that, and is not among them.
private final class EarlyThumbs: UIGestureRecognizer {
  private let world: TouchView
  private let takes: () -> Bool
  private var (waiting, driving): ([UITouch], Set<UITouch>) = ([], [])

  init(world: TouchView, takes: @escaping () -> Bool) {
    (self.world, self.takes) = (world, takes)
    super.init(target: nil, action: nil)
    (cancelsTouchesInView, delaysTouchesEnded) = (false, false)
  }

  /// The car goes now.
  func drive() {
    for one in waiting {
      let place = one.location(in: world)
      world.drive?.hands?.hold(one.hash, x: place.x, y: place.y, at: one.timestamp)
    }
    (waiting, driving) = ([], driving.union(waiting))
  }

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
    if takes() { waiting += touches.sorted { ($0.timestamp, $0.location(in: world).x) < ($1.timestamp, $1.location(in: world).x) } }
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) { world.touchesMoved(touches.intersection(driving), with: event) }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
    world.touchesEnded(touches.intersection(driving), with: event)
    waiting.removeAll(where: touches.contains)
    driving.subtract(touches)
    if event.touches(for: self)?.allSatisfy({ [.ended, .cancelled].contains($0.phase) }) ?? true { state = .failed }
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { touchesEnded(touches, with: event) }

  // It only looks, and no button or scroll stops it.
  override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
  override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
}
#endif
