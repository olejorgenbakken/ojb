import Driving
import SwiftUI
import World

/// The board of an upgrade or a car, or a small sign with the shape, the colours and the picture it has on the road.
struct SignView: View {
  private struct Layer {
    let shapes: [[SIMD2<Float>]]
    let colour: Color
    /// Metal goes on to this one, from the upper left to the lower right.
    var end: Color?
  }

  /// From behind.
  private let layers: [Layer]
  /// How large it is when `size` is 1, and how much of that the drawing is.
  private let (area, share): (CGSize, Double)
  /// Before it is scaled.
  private let size: Double
  private let name: String
  @Environment(\.fit) private var fit

  /// A picture can be asked for once more when it has come off the car. Then it has no bolts.
  init(upgrade: Upgrade, level: Int, size: Double) {
    // The boards go a little past one metre, with the dark edge around them.
    self.init(Badge(upgrade, level: level), area: CGSize(width: 1, height: 1), share: 1 / 1.16, size: size, name: "\(upgrade.title), level \(level)")
  }

  /// As wide as the board of an upgrade.
  init(model: Model, size: Double) {
    let (wide, high) = (Double(Badge.ofCar.x), Double(Badge.ofCar.y))
    self.init(Badge(model), area: CGSize(width: 1, height: high / wide), share: 1 / (wide + 0.08), size: size, name: model.title)
  }

  private init(_ badge: Badge, area: CGSize, share: Double, size: Double, name: String) {
    layers = badge.layers.map { Layer(shapes: $0.shapes, colour: Color(hex: $0.colour), end: $0.end.map { Color(hex: $0) }) }
    (self.area, self.share, self.size, self.name) = (area, share, size, name)
  }

  init(road: RoadType, size: Double) {
    self.init([.road, .easy].contains(road) ? .guide : .warning, Pictures.shapes(of: road), size: size, name: road.title)
  }

  init(weather: Weather, in biome: Biome, size: Double) {
    self.init(weather.isEmpty ? .guide : .warning, Pictures.shapes(of: weather, in: biome), size: size, name: weather.title(in: biome))
  }

  private init(_ look: Signs.Look, _ picture: [[SIMD2<Float>]], size: Double, name: String) {
    layers = [([look.outline], look.edge), ([look.panel], look.board), (picture, look.ink)].map { Layer(shapes: $0, colour: Color(linear: $1)) }
    // One that shows the way is wider than it is high, and so is a triangle.
    (area, share) = (CGSize(width: look == .guide ? 1.3 : 1.38, height: 1), 1)
    (self.size, self.name) = (size, name)
  }

  var body: some View {
    let size = self.size * fit.scale
    Canvas { context, area in
      let (middle, metre) = (CGPoint(x: area.width / 2, y: area.height / 2), size * share)
      for layer in layers {
        var path = SwiftUI.Path()
        for shape in layer.shapes {
          path.addLines(shape.map { CGPoint(x: middle.x + Double($0.x) * metre, y: middle.y - Double($0.y) * metre) })
          path.closeSubpath()
        }
        // One path, so that where two shapes meet there is no line between them.
        guard let end = layer.end else {
          context.fill(path, with: .color(layer.colour))
          continue
        }
        let stops = Gradient(stops: [.init(color: layer.colour, location: 0.35), .init(color: end, location: 1)])
        context.fill(
          path,
          with: .linearGradient(
            stops, startPoint: CGPoint(x: middle.x - metre / 2, y: middle.y - metre / 2), endPoint: CGPoint(x: middle.x + metre / 2, y: middle.y + metre / 2)))
      }
    }
    .frame(width: area.width * size, height: area.height * size)
    .accessibilityElement()
    .accessibilityLabel(name)
  }
}
