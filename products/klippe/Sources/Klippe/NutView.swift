import SwiftUI
import World

/// The nut from the road.
struct NutView: View {
  /// Before it is scaled.
  let size: Double
  /// How far it is turned around its hole, in degrees and to the right.
  var roll = 0.0
  @Environment(\.fit) private var fit

  private static let still = Nut.faces()

  private var wide: Double { size * fit.scale }

  var body: some View {
    drawing(roll == 0 ? Self.still : Nut.faces(roll: -Float(roll * .pi / 180)))
      .frame(width: wide, height: wide)
      .accessibilityElement()
      .accessibilityLabel("Nuts")
  }

  private func drawing(_ faces: [Windsock.Face]) -> some View {
    Canvas { context, area in
      let shapes = faces.map { face in
        var path = SwiftUI.Path()
        // A little smaller than the room, so that the rim is inside it.
        path.addLines(face.points.map {
          CGPoint(x: area.width * (0.5 + Double($0.x) * 0.94), y: area.height * (0.5 - Double($0.y) * 0.94))
        })
        path.closeSubpath()
        return path
      }
      let rim = Color(red: 0.19, green: 0.09, blue: 0.01)
      for shape in shapes { context.stroke(shape, with: .color(rim), lineWidth: max(0.5, wide * 0.03) * 2) }
      for (face, shape) in zip(faces, shapes) {
        let paint = GraphicsContext.Shading.color(
          Color(.sRGBLinear, red: Double(face.colour.x), green: Double(face.colour.y), blue: Double(face.colour.z)))
        context.fill(shape, with: paint)
        context.stroke(shape, with: paint, lineWidth: 0.4)
      }
    }
  }
}
