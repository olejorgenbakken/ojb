import SwiftUI

/// The spark plug that stands for revs in the menus, tilted, in the colour of the words beside it. It was drawn 24 by 24, and chosen by
/// the repo owner on 2026-12-31.
struct PlugShape: Shape {
  nonisolated func path(in area: CGRect) -> SwiftUI.Path {
    // Straight up, 14 wide and 26 high.
    let path = CGMutablePath()
    /// Around corners that are a little round.
    func add(_ corners: [(x: Double, y: Double, round: Double)]) {
      let points = corners.map { CGPoint(x: $0.x, y: $0.y) }
      let last = points[points.count - 1]
      path.move(to: CGPoint(x: (last.x + points[0].x) / 2, y: (last.y + points[0].y) / 2))
      for (index, corner) in corners.enumerated() {
        path.addArc(tangent1End: points[index], tangent2End: points[(index + 1) % points.count], radius: corner.round)
      }
      path.closeSubpath()
    }
    add([
      (5.2, 0, 0.7), (8.8, 0, 0.7), (8.8, 2.4, 0), (10.4, 2.4, 0.8), (11.4, 9.4, 0), (2.6, 9.4, 0), (3.6, 2.4, 0.8), (5.2, 2.4, 0),
    ])
    add([(0.4, 10.8, 0.9), (13.6, 10.8, 0.9), (13.6, 15.8, 0.9), (0.4, 15.8, 0.9)])
    add([(3, 17.2, 0), (11, 17.2, 0), (11, 26, 0.9), (4.6, 26, 0), (4.6, 24, 0), (8.9, 24, 0), (8.9, 21.8, 0), (3, 21.8, 0)])
    let size = min(area.width, area.height) / 24
    let place = CGAffineTransform(translationX: area.midX, y: area.midY).scaledBy(x: size, y: size)
      .rotated(by: 42 * .pi / 180).scaledBy(x: 0.93, y: 0.93).translatedBy(x: -7, y: -13)
    return SwiftUI.Path(path).applying(place)
  }
}

struct PlugView: View {
  /// Before it is scaled.
  let high: Double
  @Environment(\.fit) private var fit

  var body: some View {
    PlugShape().frame(width: high * fit.scale, height: high * fit.scale).accessibilityElement().accessibilityLabel("Revs")
  }
}

/// A number of revs.
struct RevsView: View {
  let revs: Double

  var body: some View {
    HStack(spacing: 4) {
      PlugView(high: 17)
      Text(revs.formatted())
    }
  }
}

/// What a thing does, with the spark plug in place of the word rev or revs. VoiceOver says the word.
struct EffectText: View {
  private let words: String
  @Environment(\.fit) private var fit
  @ScaledMetric(relativeTo: .callout) private var letters = 1.0

  init(_ words: String) { self.words = words }

  var body: some View {
    // The plug can be the first word, and is said as one.
    text.textFont(16, .callout).accessibilityLabel(words.prefix(1).uppercased() + words.dropFirst())
  }

  private var text: Text {
    guard let revs = words.range(of: #"\brevs?\b"#, options: [.regularExpression, .caseInsensitive]), let picture = Self.picture else { return Text(words) }
    // As high as the letters with what goes below them.
    let high = 18 * fit.scale * letters
    let plug = Text(Image(decorative: picture, scale: Double(picture.height) / high).renderingMode(.template)).baselineOffset(-0.2 * high)
    return Text("\(String(words[..<revs.lowerBound]))\(plug)\(String(words[revs.upperBound...]))")
  }

  /// A picture can stand in a line of text, and a shape cannot. It is larger than it is ever shown.
  private static let picture: CGImage? = {
    let size = 192
    let context = CGContext(
      data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    // Its zero is at the bottom, and that of a shape at the top.
    context?.translateBy(x: 0, y: Double(size))
    context?.scaleBy(x: 1, y: -1)
    context?.addPath(PlugShape().path(in: CGRect(x: 0, y: 0, width: size, height: size)).cgPath)
    context?.fillPath()
    return context?.makeImage()
  }()
}
