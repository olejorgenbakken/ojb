import Media
import SwiftUI

/// Which part of the network is seen.
nonisolated struct Camera: Equatable {
  /// What is in the middle of the view.
  var x = 0.0, y = 0.0
  var zoom = 1.0

  func screen(_ point: Network.Point, _ size: CGSize) -> CGPoint {
    CGPoint(
      x: (point.x - x) * zoom + size.width / 2, y: (point.y - y) * zoom + size.height / 2)
  }

  func point(_ place: CGPoint, _ size: CGSize) -> Network.Point {
    Network.Point(
      x: (place.x - size.width / 2) / zoom + x, y: (place.y - size.height / 2) / zoom + y)
  }

  /// All of the points, as large as there is room for.
  ///
  /// - Parameter below: what is covered at the bottom.
  static func showing(_ points: [Network.Point], in size: CGSize, below: Double = 0) -> Camera {
    guard let first = points.first, size.width > 0, size.height > below else { return Camera() }
    var low = first
    var high = first
    for point in points {
      low = Network.Point(x: min(low.x, point.x), y: min(low.y, point.y))
      high = Network.Point(x: max(high.x, point.x), y: max(high.y, point.y))
    }
    // Room for a poster and the name under it.
    let zoom = min(
      1.2, size.width / (high.x - low.x + 130), (size.height - below) / (high.y - low.y + 150))
    return Camera(
      x: (low.x + high.x) / 2, y: (low.y + high.y) / 2 + below / 2 / zoom, zoom: zoom)
  }
}

/// The network as it is drawn. The chosen one and those it has a line to are in colour and in
/// focus, and the rest is in black and white behind them.
struct NetworkMap: View, Animatable {
  @Environment(\.accessibilityReduceTransparency) private var isOpaque
  @Environment(\.colorSchemeContrast) private var contrast
  let plan: NetworkPlan
  let chosen: Network.Node.ID?
  let images: [Network.Node.ID: UIImage]
  var camera: Camera
  /// From a little nearer each other to their places.
  var spread = 1.0

  nonisolated var animatableData:
    AnimatablePair<AnimatablePair<Double, Double>, AnimatablePair<Double, Double>>
  {
    get { AnimatablePair(AnimatablePair(camera.x, camera.y), AnimatablePair(camera.zoom, spread)) }
    set {
      camera = Camera(
        x: newValue.first.first, y: newValue.first.second, zoom: newValue.second.first)
      spread = newValue.second.second
    }
  }

  var body: some View {
    let network = plan.network
    let near = chosen.map { Set([$0] + (network[$0]?.near ?? [])) }
    Canvas { context, size in
      let isSharp = { (id: Network.Node.ID) in near?.contains(id) ?? true }
      let isMine = { (line: Network.Line) in
        chosen == nil || line.title == chosen || line.name == chosen
      }
      if near != nil {
        context.drawLayer { behind in
          behind.addFilter(.grayscale(1))
          if isOpaque || contrast == .increased {
            behind.opacity = 0.35
          } else {
            behind.addFilter(.blur(radius: 5))
            behind.opacity = 0.5
          }
          draw(network.lines.filter { !isMine($0) }, in: behind, size, width: 1)
          for node in network.nodes where !isSharp(node.id) { draw(node, in: behind, size) }
        }
      }
      draw(network.lines.filter(isMine), in: context, size, width: chosen == nil ? 1 : 2)
      let sharp = network.nodes.filter { isSharp($0.id) }
      for node in sharp { draw(node, in: context, size) }
      names(sharp, in: context, size)
    }
  }

  private func place(_ id: Network.Node.ID, _ size: CGSize) -> CGPoint? {
    guard var point = plan.places[id] else { return nil }
    let middle = chosen.flatMap { plan.places[$0] } ?? Network.Point(x: 0, y: 0)
    point.x = middle.x + (point.x - middle.x) * spread
    point.y = middle.y + (point.y - middle.y) * spread
    return camera.screen(point, size)
  }

  private func draw(
    _ lines: [Network.Line], in context: GraphicsContext, _ size: CGSize, width: Double
  ) {
    var path = Path()
    for line in lines {
      guard let one = place(line.title, size), let other = place(line.name, size) else { continue }
      path.move(to: one)
      path.addLine(to: other)
    }
    context.stroke(path, with: .color(width > 1 ? .primary : .grey), lineWidth: width)
  }

  /// How wide the chosen one is before the camera.
  static func width(ofChosen node: Network.Node) -> Double {
    Network.radius(of: node) * 1.25 * (node.isTitle ? 4 / 3 : 2)
  }

  /// Around a node, on the screen.
  private func frame(_ node: Network.Node, _ size: CGSize) -> CGRect? {
    guard let place = place(node.id, size) else { return nil }
    let radius = Network.radius(of: node) * camera.zoom * (node.id == chosen ? 1.25 : 1)
    let width = node.isTitle ? radius * 2 / 3 : radius
    return CGRect(
      x: place.x - width, y: place.y - radius, width: width * 2, height: radius * 2)
  }

  private func draw(_ node: Network.Node, in context: GraphicsContext, _ size: CGSize) {
    guard let frame = frame(node, size),
      frame.intersects(CGRect(origin: .zero, size: size).insetBy(dx: -20, dy: -20))
    else { return }
    let shape =
      node.isTitle
      ? Path(roundedRect: frame, cornerRadius: 5 * camera.zoom) : Path(ellipseIn: frame)
    if node.id == chosen {
      // Two lines, so that it is seen on a dark poster and on a pale one.
      context.stroke(shape, with: .color(.primary), lineWidth: 10)
      context.stroke(shape, with: .color(Color(.systemBackground)), lineWidth: 5)
    }
    // Nothing of the lines is seen through it.
    context.fill(shape, with: .color(Color(.systemBackground)))
    context.fill(shape, with: .color(Color(.secondarySystemFill)))
    if let image = images[node.id] {
      context.drawLayer { inside in
        inside.clip(to: shape)
        // To fill it. The face is in the upper part.
        let scale = max(frame.width / image.size.width, frame.height / image.size.height)
        let width = image.size.width * scale
        inside.draw(
          Image(uiImage: image),
          in: CGRect(
            x: frame.midX - width / 2, y: frame.minY, width: width,
            height: image.size.height * scale))
      }
    } else {
      let height = frame.height * 0.4
      var symbol = context.resolve(Image(systemName: node.symbol))
      symbol.shading = .color(.grey)
      let width = symbol.size.width / max(1, symbol.size.height) * height
      context.draw(
        symbol,
        in: CGRect(
          x: frame.midX - width / 2, y: frame.midY - height / 2, width: width, height: height))
    }
  }

  /// The chosen one first, and then those with most lines. One without room is left out.
  private func names(
    _ nodes: [Network.Node], in context: GraphicsContext, _ size: CGSize
  ) {
    var taken = nodes.compactMap { frame($0, size) }
    let order = nodes.sorted {
      ($0.id == chosen ? 1 : 0, $0.near.count) > ($1.id == chosen ? 1 : 0, $1.near.count)
    }
    for node in order {
      guard let frame = frame(node, size) else { continue }
      let name = context.resolve(
        Text(node.name).font(node.id == chosen ? .headline : .footnote.weight(.semibold))
          .foregroundStyle(Color.primary))
      let room = name.measure(in: CGSize(width: node.id == chosen ? 240 : 110, height: 60))
      let box = CGRect(
        x: frame.midX - room.width / 2, y: frame.maxY + 6, width: room.width, height: room.height)
      if taken.contains(where: { $0.intersects(box) }) { continue }
      taken.append(box)
      context.fill(
        Path(roundedRect: box.insetBy(dx: -4, dy: -1), cornerRadius: 5),
        with: .color(Color(.systemBackground).opacity(0.85)))
      context.draw(name, in: box)
    }
  }

  /// The one under a finger, and with some room around it.
  func node(at place: CGPoint, _ size: CGSize) -> Network.Node.ID? {
    let point = camera.point(place, size)
    return plan.network.nodes.compactMap { node -> (id: Network.Node.ID, away: Double)? in
      guard let other = plan.places[node.id] else { return nil }
      let away = hypot(other.x - point.x, other.y - point.y)
      return away < max(Network.radius(of: node), 24 / camera.zoom) ? (node.id, away) : nil
    }.min { $0.away < $1.away }?.id
  }
}

extension Network.Node {
  var name: String {
    switch thing {
    case .title(let work): work.name
    case .name(let lead): lead.shownName
    }
  }

  var symbol: String {
    switch thing {
    case .title(let work): work.kind.symbol
    case .name(let lead): lead.kind.symbol
    }
  }

  /// The picture, when it is on the device or Trakt has said where it is.
  ///
  /// - Parameter isAsking: if Trakt can be asked where it is.
  func image(from posters: Posters, isAsking: Bool) async -> UIImage? {
    switch thing {
    case .title(let work): await posters.image(for: work, isAsking: isAsking)
    case .name(let lead) where lead.isPerson:
      await posters.image(ofPerson: lead.number, isAsking: isAsking)
    case .name: nil
    }
  }
}
