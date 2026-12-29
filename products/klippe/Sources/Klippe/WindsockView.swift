import SwiftUI
import World

/// The windsock in its round window, moving in the wind. The sock is in front of all, also of what is around the window,
/// and larger than the room it takes.
struct WindsockView<Around: View>: View {
  let size: Double
  /// Asked for each time it is drawn, since the wind changes all the time.
  let wind: () -> Double
  @ViewBuilder let around: Around
  @Environment(\.accessibilityReduceMotion) private var isStill

  var body: some View {
    TimelineView(.animation(paused: isStill)) { time in
      let wind = wind()
      let clock = isStill ? 0 : time.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000)
      ZStack {
        Canvas { context, area in
          context.fill(SwiftUI.Path(ellipseIn: CGRect(origin: .zero, size: area)), with: .color(Color(red: 0.94, green: 0.76, blue: 0.68)))
          context.fill(path(Windsock.pole(wind: wind), in: area), with: .color(Color(red: 0.44, green: 0.37, blue: 0.46)))
        }
        around
      }
      .overlay {
        Canvas { context, area in
          for face in Windsock.faces(wind: wind, clock: clock) {
            let shape = path(face.points, in: area)
            let paint = GraphicsContext.Shading.color(
              Color(red: Double(face.colour.x), green: Double(face.colour.y), blue: Double(face.colour.z)))
            context.fill(shape, with: paint)
            // Closes the thin lines between the faces.
            context.stroke(shape, with: paint, lineWidth: 0.6)
          }
        }
        .frame(width: size * 4, height: size * 4)
      }
    }
    .frame(width: size, height: size)
    .allowsHitTesting(false)
  }

  private func path(_ points: [SIMD2<Float>], in area: CGSize) -> SwiftUI.Path {
    var path = SwiftUI.Path()
    path.addLines(points.map { CGPoint(x: area.width / 2 + Double($0.x) * size, y: area.height / 2 - Double($0.y) * size) })
    path.closeSubpath()
    return path
  }
}
