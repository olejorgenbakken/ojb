import Driving
import SwiftUI
import World

/// A small sign, with the shape, the colours and the picture it has on the road.
struct SignView: View {
  let look: Signs.Look
  let shapes: [[SIMD2<Float>]]
  /// Before it is scaled.
  let size: Double
  let name: String
  private var metal: Alloy?
  @Environment(\.shine) private var shine
  @Environment(\.colorScheme) private var scheme
  @Environment(\.fit) private var fit

  /// A rare one is of metal, and its level is how many there are of what the picture shows.
  init(change: Change, level: Int, size: Double) {
    (look, shapes, self.size, name) = (Signs.Look(change), Pictures.shapes(of: change, level: level), size, "\(change.title), level \(level)")
    metal = Alloy(change, level: level)
  }

  init(item: Item, size: Double) {
    (look, shapes, self.size, name) = (Signs.Look(item), Pictures.shapes(of: item), size, item.title)
  }

  init(road: RoadType, size: Double) {
    look = [.road, .easy].contains(road) ? .guide : .warning
    (shapes, self.size, name) = (Pictures.shapes(of: road), size, road.title)
  }

  init(weather: Weather, in biome: Biome, size: Double) {
    look = weather.isEmpty ? .guide : .warning
    (shapes, self.size, name) = (Pictures.shapes(of: weather, in: biome), size, weather.title(in: biome))
  }

  init(biome: Biome, size: Double) {
    (look, shapes, self.size, name) = (.guide, Pictures.shapes(of: biome), size, biome.title)
  }

  init(daytime: Daytime, size: Double) {
    (look, shapes, self.size, name) = (.guide, Pictures.shapes(of: daytime), size, daytime.title)
  }

  init(burden: Burden, size: Double) {
    (look, shapes, self.size, name) = (.loss, Pictures.shapes(of: burden), size, burden.title)
  }

  /// A sign that shows the way is wider than it is high, and so is a triangle.
  private var share: Double { look == .guide ? 1.3 : look == .warning ? 1.38 : 1 }

  var body: some View {
    let size = self.size * fit.scale
    Canvas { context, area in
      func path(_ shapes: [[SIMD2<Float>]], _ share: Float = 1) -> SwiftUI.Path {
        var path = SwiftUI.Path()
        for shape in shapes {
          path.addLines(shape.map { point in
            CGPoint(x: area.width / 2 + Double(point.x * share) * size, y: area.height / 2 - Double(point.y * share) * size)
          })
          path.closeSubpath()
        }
        return path
      }
      func fill(_ shapes: [[SIMD2<Float>]], _ colour: SIMD3<Float>, _ share: Float = 1) {
        context.fill(path(shapes, share), with: .color(Color(linear: colour)))
      }
      guard let metal else {
        fill([look.outline], look.edge)
        fill([look.panel], look.board)
        return fill(shapes, look.ink)
      }
      let board = AlloyBoard(metal)
      let (rim, field) = board.shaded(in: shine, glow: (scheme == .dark ? 0.6 : 0.22) * (metal == .bronze ? 1.35 : 1))
      // A thin dark line around it, or bronze would be lost on red rock.
      context.stroke(path([board.outline]), with: .color(.deepWater), lineWidth: max(1, size * 0.03))
      for face in rim {
        let shape = path([face.points])
        let paint = GraphicsContext.Shading.color(Color(linear: face.colour))
        context.fill(shape, with: paint)
        // So that nothing is seen between them.
        context.stroke(shape, with: paint, lineWidth: 0.4)
      }
      let (top, foot) = (area.height / 2 - size / 2, area.height / 2 + size / 2)
      context.fill(
        path([board.field]),
        with: .linearGradient(
          Gradient(colors: field.map { Color(linear: $0) }), startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: foot)))
      fill(shapes, Signs.Look.metalInk, board.share)
    }
    .frame(width: size * share, height: size)
    .accessibilityElement()
    .accessibilityLabel(name)
  }
}
