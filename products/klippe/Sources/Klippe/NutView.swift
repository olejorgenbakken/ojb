import SwiftUI
import World

/// The nut from the road. What is gained and what it is multiplied by lie over its edge, as the marks on the muscles in Stabel.
struct NutView: View {
  let size: Double
  var gain: Int?
  var times: Double?
  /// More nuts just came. It turns around once, and the mark is larger for a while.
  var isGaining = false
  @Environment(\.accessibilityReduceMotion) private var isStill
  @State private var began: Date?

  private static let still = Nut.faces()
  private static let turning = 0.5

  var body: some View {
    Group {
      if let began {
        TimelineView(.animation) { time in
          let share = min(1, max(0, time.date.timeIntervalSince(began) / Self.turning))
          drawing(Nut.faces(turn: Float(share * share * (3 - 2 * share)) * 2 * .pi))
        }
      } else {
        drawing(Self.still)
      }
    }
    .frame(width: size, height: size)
    .overlay(alignment: .topLeading) {
      if let gain, gain > 0 {
        mark("+\(gain)").scaleEffect(isGaining ? 1.3 : 1, anchor: .leading).offset(x: size * 0.74, y: size * -0.14)
      }
    }
    .overlay(alignment: .bottomLeading) {
      if let times { mark("×\(times.formatted())").offset(x: size * 0.74, y: size * 0.14) }
    }
    .animation(isStill ? nil : .snappy(duration: 0.2), value: isGaining)
    .onChange(of: gain) { old, new in
      guard isGaining, !isStill, began == nil, (new ?? 0) > (old ?? 0) else { return }
      began = .now
      Task {
        try? await Task.sleep(for: .seconds(Self.turning))
        began = nil
      }
    }
    .accessibilityElement()
    .accessibilityLabel(gain.map { "\($0) nuts" } ?? "Nuts")
  }

  /// A circle, or as wide as the number is.
  private func mark(_ text: String) -> some View {
    Text(text)
      .font(.text(size * 0.33, nil, isStrong: true))
      .foregroundStyle(Color.paleStone)
      .padding(.horizontal, size * 0.13)
      .frame(minWidth: size * 0.54, minHeight: size * 0.54)
      .background(Color.deepWater, in: .capsule)
      .overlay { Capsule().strokeBorder(Color.paleStone, lineWidth: 1.5) }
      .fixedSize()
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
      for shape in shapes { context.stroke(shape, with: .color(rim), lineWidth: max(0.5, size * 0.03) * 2) }
      for (face, shape) in zip(faces, shapes) {
        let paint = GraphicsContext.Shading.color(
          Color(.sRGBLinear, red: Double(face.colour.x), green: Double(face.colour.y), blue: Double(face.colour.z)))
        context.fill(shape, with: paint)
        context.stroke(shape, with: paint, lineWidth: 0.4)
      }
    }
  }
}
