#if os(iOS)
import AVFoundation
import Driving
import MetalKit
import SwiftUI
import World

struct PhoneApp: App {
  var body: some Scene {
    WindowGroup {
      Phone()
        .ignoresSafeArea()
        .persistentSystemOverlays(.hidden)
        // A thumb near the bottom must not leave the game by one swipe.
        .defersSystemGestures(on: .bottom)
        .statusBarHidden()
    }
  }
}

private struct Phone: UIViewControllerRepresentable {
  func makeUIViewController(context: Context) -> PhoneController { PhoneController() }
  func updateUIViewController(_ controller: PhoneController, context: Context) {}
}

/// The world, with the numbers and the menus over it, as `Delegate` puts them together on a Mac.
final class PhoneController: UIViewController {
  private var drive: Drive?

  override func viewDidLoad() {
    super.viewDidLoad()
    // It is silent when the phone is, and does not stop the music of somebody else.
    try? AVAudioSession.sharedInstance().setCategory(.ambient)
    let world = TouchView(frame: view.bounds, device: MTLCreateSystemDefaultDevice())
    let drive: Drive
    do {
      drive = try Drive(view: world)
    } catch {
      let text = Text("The game cannot be drawn on this device: \(String(describing: error))").padding()
      return cover(with: UIHostingController(rootView: AnyView(text)))
    }
    drive.thumb = Thumb()
    self.drive = drive
    add(world)
    let top = Top()
    let numbers = UIHostingController(rootView: AnyView(TopView(top: top)))
    let menus = UIHostingController(rootView: AnyView(MenuView(menu: drive.menu)))
    for one in [numbers, menus] { cover(with: one) }
    numbers.view.isUserInteractionEnabled = false
    drive.announce = { top.announce($0, now: CACurrentMediaTime()) }
    drive.tellRaised = { top.tellRaised($0, to: $1, now: CACurrentMediaTime()) }
    drive.show = { [unowned self] game, run, light in
      top.show(game, run: run, isDark: light.isDark, isResting: self.drive?.isResting == true, now: CACurrentMediaTime())
      // Nothing about the track is there in the workshop.
      let isInWorkshop = run.stage == .workshop || run.stage == .tracks
      // The logo is there before the first track.
      let isHidden = isInWorkshop || (run.stage == .ready && run.number == 1)
      if numbers.view.isHidden != isHidden { numbers.view.isHidden = isHidden }
      let isDriving = run.options.isEmpty
      if menus.view.isHidden != isDriving {
        menus.view.isHidden = isDriving
        // The screen does not go dark in a long straight, where nothing is touched.
        UIApplication.shared.isIdleTimerDisabled = isDriving
      }
    }
    world.drive = drive
    world.delegate = drive
    NotificationCenter.default.addObserver(self, selector: #selector(rest), name: UIApplication.willResignActiveNotification, object: nil)
  }

  @objc private func rest() { drive?.rest() }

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

/// Takes the thumb that drives. The menus lie over it, so it gets nothing while they are shown.
private final class TouchView: MTKView {
  weak var drive: Drive?
  private var thumb: UITouch?

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard thumb == nil, let first = touches.first else { return }
    thumb = first
    drive?.goOn()
    let place = first.location(in: self)
    drive?.thumb?.touch(x: place.x, y: place.y, at: first.timestamp)
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let thumb, touches.contains(thumb) else { return }
    // All that the screen has seen since the last frame, so that a quick flick is not cut short.
    for one in event?.coalescedTouches(for: thumb) ?? [thumb] {
      let place = one.location(in: self)
      drive?.thumb?.move(x: place.x, y: place.y, at: one.timestamp)
    }
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let thumb, touches.contains(thumb) else { return }
    self.thumb = nil
    drive?.thumb?.lift()
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
    thumb = nil
    drive?.thumb?.lift()
  }
}
#endif
