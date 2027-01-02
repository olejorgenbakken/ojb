import SwiftUI
import World

/// The one nut at the top, a brass hex seen a little from above, with the number on its front. It shows what it is given at once. It is
/// drawn 80 by 50 and chosen by the repo owner on 2027-01-02.
struct NutCounter: View {
  let amount: Int
  /// In degrees, when something costs more than there is.
  var shake = 0.0
  @Environment(\.fit) private var fit

  static let (wide, high) = (80.0, 50.0)

  var body: some View {
    ZStack(alignment: .topLeading) {
      Canvas { context, _ in Self.draw(in: &context, scale: fit.scale) }
        .frame(width: Self.wide * fit.scale, height: Self.high * fit.scale)
      Text(verbatim: "\(amount)")
        .font(.text(20 * fit.scale, nil, isStrong: true))
        .monospacedDigit()
        .foregroundStyle(Color(red: 0.15, green: 0.10, blue: 0.08))
        .lineLimit(1)
        .fixedSize()
        .frame(width: Self.wide * fit.scale, height: 30 * fit.scale)
        .offset(y: 17 * fit.scale)
    }
    .rotationEffect(.degrees(shake))
  }

  private static func draw(in context: inout GraphicsContext, scale: Double) {
    context.scaleBy(x: scale, y: scale)
    func colour(_ hex: Int) -> Color { Color(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255) }
    func shape(_ points: [(Double, Double)]) -> SwiftUI.Path {
      SwiftUI.Path { path in
        path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        path.closeSubpath()
      }
    }
    func face(_ points: [(Double, Double)], _ hex: Int) {
      context.fill(shape(points), with: .color(colour(hex)))
      context.stroke(shape(points), with: .color(colour(hex)), lineWidth: 0.45)
    }
    let outline = shape([(1, 10), (15, 1), (65, 1), (79, 10), (79, 40), (66, 49), (14, 49), (1, 40)])
    context.fill(outline, with: .color(colour(0x995611)))
    context.stroke(outline, with: .color(colour(0x48260c)), style: StrokeStyle(lineWidth: 1.8, lineJoin: .round))
    face([(1, 10), (15, 1), (65, 1), (79, 10), (66, 17), (14, 17)], 0xffd373)
    face([(1, 10), (14, 17), (14, 47), (1, 39)], 0xc58727)
    face([(66, 17), (79, 10), (79, 39), (66, 47)], 0x975916)
    face([(14, 17), (66, 17), (66, 47), (14, 47)], 0xffcf60)
    face([(14, 17), (66, 17), (66, 19), (14, 19)], 0xffe699)
    face([(14, 47), (66, 47), (65, 49), (15, 49)], 0xd39427)
    for (rect, hex) in [
      (CGRect(x: 20, y: 3, width: 40, height: 12), 0xe9a63b), (CGRect(x: 21, y: 3, width: 38, height: 10), 0x75430f),
      (CGRect(x: 24, y: 6, width: 32, height: 7), 0x39231a),
    ] {
      context.fill(SwiftUI.Path(ellipseIn: rect), with: .color(colour(hex)))
    }
  }
}

/// The counter in its place: 8 points under what the phone has over the top, and as far from the right edge as `Stand` says. It is laid
/// over a view that keeps to the safe area, and placed on all of the screen.
struct NutPlace<Content: View>: View {
  @ViewBuilder let content: Content
  @Environment(\.fit) private var fit

  var body: some View {
    GeometryReader { space in
      let insets = space.safeAreaInsets
      GeometryReader { screen in
        let centre = Double(Stand.nut(in: [Float(screen.size.width), Float(screen.size.height)], trailing: Float(insets.trailing)))
        content
          .padding(.trailing, centre - NutCounter.wide / 2 * fit.scale)
          .padding(.top, insets.top + 8)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
      }
      .ignoresSafeArea()
    }
  }
}
