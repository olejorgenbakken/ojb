import Media
import SwiftUI

extension View {
  /// Finds the part of the network that is around a page, and lets a pinch go into it.
  ///
  /// - Parameters:
  ///   - place: nothing when the page has no node.
  ///   - start: nothing while there is nothing to show.
  func network(_ place: NetworkPlace?, _ start: Binding<NetworkStart?>) -> some View {
    modifier(NetworkFinding(place: place, start: start))
      .modifier(NetworkPinching(start: place == .taste ? nil : start.wrappedValue))
  }
}

/// The page shrinks to its node, and the network comes into view around it.
struct NetworkZooming: ViewModifier, Animatable {
  let zoom: NetworkZoom?
  /// Fades in place of moving, for Reduce Motion.
  let isStill: Bool
  var progress: Double

  init(zoom: NetworkZoom?, isStill: Bool) {
    self.zoom = zoom
    self.isStill = isStill
    progress = zoom?.progress ?? 0
  }

  nonisolated var animatableData: Double {
    get { progress }
    set { progress = newValue }
  }

  @State private var size = CGSize.zero

  func body(content: Content) -> some View {
    let way = zoom.flatMap { Way($0, in: size) }
    let camera = way?.camera(at: isStill ? 1 : progress)
    let place = isStill ? nil : way?.place(at: progress)
    let scale = isStill ? 1 : way?.scale(at: progress) ?? 1
    content
      .scaleEffect(scale)
      .offset(
        x: place.map { $0.x - size.width / 2 } ?? 0, y: place.map { $0.y - size.height / 2 } ?? 0
      )
      // It is gone before it is as small as the node, which has the picture.
      .opacity(isStill ? 1 - progress : min(1, max(0, (0.8 - progress) / 0.5)))
      .background {
        ZStack {
          Color(.systemBackground)
          if let zoom, let camera {
            NetworkMap(
              plan: zoom.start.plan, chosen: zoom.start.chosen, images: zoom.start.images,
              camera: camera)
          }
        }
        .onGeometryChange(for: CGSize.self) {
          $0.size
        } action: {
          size = $0
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
      }
  }

  /// The way of the camera, from so near that the node is as wide as the screen.
  struct Way {
    private let node: Network.Point
    private let near: Double
    private let end: Camera
    private let size: CGSize

    init?(_ zoom: NetworkZoom, in size: CGSize) {
      let plan = zoom.start.plan
      guard size.width > 0, let place = plan.places[zoom.start.chosen],
        let node = plan.network[zoom.start.chosen]
      else { return nil }
      self.node = place
      self.size = size
      near = size.width / NetworkMap.width(ofChosen: node)
      end = zoom.end ?? plan.camera(around: zoom.start.chosen, in: size)
    }

    /// How much smaller all is at the end than at the start.
    private var whole: Double { end.zoom / near }

    /// How large the page is. The same step makes it the same share smaller all the way.
    func scale(at progress: Double) -> Double { pow(whole, progress) }

    /// How far the fingers have taken it.
    func progress(ofPinch magnification: Double) -> Double {
      guard whole < 1, magnification > 0 else { return 0 }
      return min(1, max(0, log(magnification) / log(whole)))
    }

    func place(at progress: Double) -> CGPoint {
      let last = end.screen(node, size)
      return CGPoint(
        x: size.width / 2 + (last.x - size.width / 2) * progress,
        y: size.height / 2 + (last.y - size.height / 2) * progress)
    }

    func camera(at progress: Double) -> Camera {
      let zoom = near * scale(at: progress)
      let place = place(at: progress)
      return Camera(
        x: node.x - (place.x - size.width / 2) / zoom,
        y: node.y - (place.y - size.height / 2) / zoom, zoom: zoom)
    }
  }
}

/// Two fingers together on a page take it out into the network.
private struct NetworkPinching: ViewModifier {
  @Environment(Model.self) private var model
  let start: NetworkStart?
  @State private var size = CGSize.zero
  /// The page follows these fingers, and not a zoom that is on its way already.
  @State private var isMine = false

  func body(content: Content) -> some View {
    content
      .scrollDisabled(isMine)
      .gesture(Pinch { follow($0) })
      .background {
        // Measured before it goes past the safe area, as in `NetworkZooming`, to get all of the screen.
        Color.clear
          .onGeometryChange(for: CGSize.self) {
            $0.size
          } action: {
            size = $0
          }
          .ignoresSafeArea()
      }
  }

  private func follow(_ pinch: UIPinchGestureRecognizer) {
    switch pinch.state {
    case .began, .changed:
      if !isMine {
        // Fingers that go apart are not for this.
        guard let start, model.networkZoom == nil, pinch.scale < 0.97 else { return }
        model.beginZoom(start)
        isMine = true
      }
      guard let zoom = model.networkZoom, let way = NetworkZooming.Way(zoom, in: size)
      else { return }
      model.networkZoom?.progress = way.progress(ofPinch: pinch.scale)
    default:
      guard isMine else { return }
      isMine = false
      // A quick one goes on by itself, and one that has turned, or was cut off, goes back.
      model.settleZoom(
        isOpening: pinch.state == .ended
          && (pinch.velocity < -0.5 || pinch.scale < 0.7 && pinch.velocity < 0.5))
    }
  }
}

/// The one from UIKit, since it measures on the screen. The page that the fingers are on becomes
/// smaller under them, and `MagnifyGesture` does not say what it measures in.
private struct Pinch: UIGestureRecognizerRepresentable {
  let follow: (UIPinchGestureRecognizer) -> Void

  final class Coordinator: NSObject, UIGestureRecognizerDelegate {
    /// The page can be on its way up or down when the second finger comes.
    func gestureRecognizer(
      _ one: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool { true }
  }

  func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

  func makeUIGestureRecognizer(context: Context) -> UIPinchGestureRecognizer {
    let pinch = UIPinchGestureRecognizer()
    pinch.delegate = context.coordinator
    return pinch
  }

  func handleUIGestureRecognizerAction(_ pinch: UIPinchGestureRecognizer, context: Context) {
    follow(pinch)
  }
}

private struct NetworkFinding: ViewModifier {
  @Environment(Model.self) private var model
  let place: NetworkPlace?
  @Binding var start: NetworkStart?

  /// What can change it.
  private nonisolated struct Need: Equatable {
    let opinions: Int, place: NetworkPlace?, following: Following, isLooking: Bool
    let isSuggesting: Bool
  }

  private var need: Need {
    Need(
      opinions: model.library.titles.count { $0.isSeen && $0.opinion != nil }, place: place,
      following: model.following, isLooking: model.isLooking, isSuggesting: model.isSuggesting)
  }

  func body(content: Content) -> some View { content.task(id: need) { await find() } }

  private func find() async {
    guard let place, model.isSuggesting, !need.isLooking else {
      if place == nil || !model.isSuggesting { start = nil }
      return
    }
    let plan = await NetworkPlan.make(
      model.library, model.allGroups, model.following, of: place.kinds, around: place.centre)
    if Task.isCancelled { return }
    guard let (chosen, sentence) = tie(place, in: plan.network) else {
      start = nil
      return
    }
    start = NetworkStart(
      place: place, plan: plan, chosen: chosen, images: start?.images ?? [:], sentence: sentence)
    // Those that are seen first. A genre can have a hundred titles.
    for id in [chosen] + (plan.network[chosen]?.near ?? []).prefix(24)
    where start?.images[id] == nil {
      let image = await plan.network[id]?.image(from: model.posters, isAsking: true)
      if Task.isCancelled { return }
      if let image { start?.images[id] = image }
    }
  }

  private func tie(_ place: NetworkPlace, in network: Network) -> (Network.Node.ID, String)? {
    switch place {
    case .title(let work, _):
      let id = model.library.known(work)?.id ?? work.id
      let ties = (network[id]?.near ?? []).compactMap { network[$0] }.filter { $0.near.count > 1 }
      guard let first = ties.first else { return nil }
      let titles = Set(ties.flatMap(\.near)).count - 1
      let others = ties.count > 1 ? " and \(counted(ties.count - 1, "other", "others"))" : ""
      return (
        id,
        "\(first.name)\(others) \(ties.count > 1 ? "tie" : "ties") it to "
          + "\(counted(titles, "title", "titles")) with an opinion."
      )
    case .name(let lead):
      guard let node = network[lead.key] else { return nil }
      return (node.id, "\(counted(node.near.count, "title", "titles")) with an opinion")
    case .taste:
      guard let best = model.library.bestTie(in: network) else { return nil }
      let name = best.lead.shownName
      let many = "\(best.titles.formatted()) of the liked titles"
      let sentence =
        switch best.lead.kind {
        case .director: "\(name) directed \(many)."
        case .creator: "\(name) created \(many)."
        case .writer: "\(name) wrote \(many)."
        case .cinematographer: "\(name) filmed \(many)."
        case .composer: "\(name) wrote the music for \(many)."
        default: "\(many) are in \(name)."
        }
      return (best.lead.key, sentence)
    }
  }
}
