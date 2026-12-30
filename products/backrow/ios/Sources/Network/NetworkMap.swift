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

/// The two colours that a picture gives light in.
private final class Light {
  let first: Color, second: Color

  init(first: Color, second: Color) {
    self.first = first
    self.second = second
  }

  /// For what has no picture, such as a genre.
  static let plain = Light(first: .grey, second: .grey)
  private static let known = NSCache<UIImage, Light>()

  /// It is asked for in every frame, and is worked out once.
  static func of(_ image: UIImage?) -> Light {
    guard let image else { return plain }
    if let light = known.object(forKey: image) { return light }
    let light = found(in: image) ?? plain
    known.setObject(light, forKey: image)
    return light
  }

  /// The strongest colour, and the strongest of those that are not like it.
  private static func found(in image: UIImage) -> Light? {
    let width = 4
    let height = 6
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    let isDrawn = bytes.withUnsafeMutableBytes { bytes in
      guard let picture = image.cgImage,
        let context = CGContext(
          data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8,
          bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
      else { return false }
      context.interpolationQuality = .medium
      context.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
      return true
    }
    guard isDrawn else { return nil }
    let colours = stride(from: 0, to: bytes.count, by: 4).map { place -> SIMD3<Double> in
      let whole = SIMD3<UInt8>(bytes[place], bytes[place + 1], bytes[place + 2])
      return SIMD3<Double>(whole) / 255
    }
    let strength = { (colour: SIMD3<Double>) in colour.max() - colour.min() }
    guard let first = colours.max(by: { strength($0) < strength($1) }) else { return nil }
    let apart = { (colour: SIMD3<Double>) in
      let step = colour - first
      return strength(colour) * (step * step).sum()
    }
    let second = colours.max { apart($0) < apart($1) } ?? first
    return Light(first: bright(first), second: bright(second))
  }

  private static func bright(_ colour: SIMD3<Double>) -> Color {
    let lit = colour * (0.92 / max(colour.max(), 0.01))
    return Color(red: lit.x, green: lit.y, blue: lit.z)
  }
}

/// The network as it is drawn. The chosen one and those it has a line to are in colour and in
/// focus, and the rest is in black and white behind them. The chosen one gives a soft light in its
/// own colours, which runs out along its lines.
struct NetworkMap: View, Animatable {
  @Environment(\.accessibilityReduceTransparency) private var isOpaque
  @Environment(\.colorScheme) private var scheme
  @Environment(\.colorSchemeContrast) private var contrast
  let plan: NetworkPlan
  let chosen: Network.Node.ID?
  let images: [Network.Node.ID: UIImage]
  var camera: Camera
  /// From a little nearer each other to their places.
  var spread = 1.0
  /// How many times the light has run out. It is one more for each.
  var turns = 0.0
  /// The same number, but on its way there.
  var lit = 0.0

  nonisolated var animatableData:
    AnimatablePair<
      AnimatablePair<Double, Double>, AnimatablePair<Double, AnimatablePair<Double, Double>>
    >
  {
    get {
      AnimatablePair(
        AnimatablePair(camera.x, camera.y),
        AnimatablePair(camera.zoom, AnimatablePair(spread, lit)))
    }
    set {
      camera = Camera(
        x: newValue.first.first, y: newValue.first.second, zoom: newValue.second.first)
      spread = newValue.second.second.first
      lit = newValue.second.second.second
    }
  }

  /// How far out the light is, from 0 to 1.
  private var reach: Double { min(1, max(0, lit - turns + 1)) }

  var body: some View {
    let network = plan.network
    let near = chosen.map { Set([$0] + (network[$0]?.near ?? [])) }
    let isPlain = isOpaque || contrast == .increased
    let light = isPlain || chosen == nil ? nil : Light.of(chosen.flatMap { images[$0] })
    Canvas { context, size in
      let isSharp = { (id: Network.Node.ID) in near?.contains(id) ?? true }
      let isMine = { (line: Network.Line) in
        chosen == nil || line.title == chosen || line.name == chosen
      }
      if near != nil {
        context.drawLayer { behind in
          behind.addFilter(.grayscale(1))
          if isPlain {
            behind.opacity = 0.35
          } else {
            behind.addFilter(.blur(radius: 5))
            behind.opacity = 0.5
          }
          draw(network.lines.filter { !isMine($0) }, in: behind, size, width: 1)
          for node in network.nodes where !isSharp(node.id) { draw(node, in: behind, size) }
        }
      }
      if let light { glow(light, in: context, size) }
      draw(
        network.lines.filter(isMine), in: context, size,
        width: chosen == nil || light != nil ? 1 : 2)
      if let light { shine(light, in: context, size) }
      let sharp = network.nodes.filter { isSharp($0.id) }
      for node in sharp { draw(node, in: context, size, light: light) }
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

  /// Behind the chosen one, each colour to its own side.
  private func glow(_ light: Light, in context: GraphicsContext, _ size: CGSize) {
    guard let middle = chosen.flatMap({ place($0, size) }) else { return }
    let far = 135 * camera.zoom
    let strength = (scheme == .dark ? 0.32 : 0.24) * reach
    for (colour, side) in [(light.first, -0.3), (light.second, 0.3)] {
      let centre = CGPoint(x: middle.x + far * side, y: middle.y + far * side * 1.15)
      context.fill(
        Path(
          ellipseIn: CGRect(
            x: centre.x - far, y: centre.y - far, width: far * 2, height: far * 2)),
        with: .radialGradient(
          Gradient(stops: [
            .init(color: colour.opacity(strength), location: 0),
            .init(color: colour.opacity(strength * 0.4), location: 0.45),
            .init(color: colour.opacity(0), location: 1),
          ]), center: centre, startRadius: 0, endRadius: far))
    }
  }

  /// Along the lines from the chosen one.
  private func shine(_ light: Light, in context: GraphicsContext, _ size: CGSize) {
    guard let chosen, let start = place(chosen, size) else { return }
    let colours = Gradient(colors: [light.first, light.second])
    for end in (plan.network[chosen]?.near ?? []).compactMap({ place($0, size) }) {
      var path = Path()
      path.move(to: start)
      path.addLine(
        to: CGPoint(
          x: start.x + (end.x - start.x) * reach, y: start.y + (end.y - start.y) * reach))
      context.stroke(
        path, with: .linearGradient(colours, startPoint: start, endPoint: end), lineWidth: 2)
    }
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

  private func draw(
    _ node: Network.Node, in context: GraphicsContext, _ size: CGSize, light: Light? = nil
  ) {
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
    } else if let light {
      // When the light has reached it.
      context.stroke(
        shape, with: .color(light.second.opacity(max(0, reach - 0.8) * 5)), lineWidth: 3)
    }
    // Nothing of the lines is seen through it.
    context.fill(shape, with: .color(Color(.systemBackground)))
    context.fill(shape, with: .color(Color(.secondarySystemFill)))
    if let image = images[node.id] {
      context.drawLayer { inside in
        inside.clip(to: shape)
        // To fill it, with the face in the middle.
        let scale = max(frame.width / image.size.width, frame.height / image.size.height)
        let width = image.size.width * scale
        let height = image.size.height * scale
        inside.draw(
          Image(uiImage: image),
          in: CGRect(
            x: frame.midX - width / 2, y: frame.minY - (height - frame.height) * Portrait.above,
            width: width, height: height))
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

  /// The one under a finger.
  ///
  /// - Parameter room: how far from the middle of it a finger can be at least.
  func node(at place: CGPoint, _ size: CGSize, room: Double = 24) -> Network.Node.ID? {
    let point = camera.point(place, size)
    return plan.network.nodes.compactMap { node -> (id: Network.Node.ID, away: Double)? in
      guard let other = plan.places[node.id] else { return nil }
      let away = hypot(other.x - point.x, other.y - point.y)
      return away < max(Network.radius(of: node), room / camera.zoom) ? (node.id, away) : nil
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
