import AppKit
import Driving
import Observation
import SwiftUI
import World

/// What stands at the top while driving. Only what is new is shown, except for the speed and the nuts.
@MainActor @Observable
final class Top {
  private(set) var isDark = false
  /// In km/h.
  private(set) var speed = 0
  private(set) var topSpeed = 0
  /// In whole metres a second, to the right.
  private(set) var wind = 0
  private(set) var nuts = 0
  private(set) var collected = 0
  /// What the collected nuts are multiplied by.
  private(set) var times = 0.5
  /// The nuts that just came, until they have been seen.
  private(set) var gained = 0
  private(set) var parts = 0
  private(set) var areLostPartsShown = false
  /// What began to work on the speed just now.
  private(set) var effects: [SpeedEffect] = []
  /// Of the choices ahead, for a car with a scout.
  private(set) var scouted = ""
  private(set) var news = ""

  @ObservationIgnored private var begun: [SpeedEffect: Double] = [:]
  @ObservationIgnored private var gainedUntil = 0.0
  @ObservationIgnored private var partsUntil = 0.0
  @ObservationIgnored private var newsUntil = 0.0
  /// How long something new is shown, in seconds.
  private static let time = 2.0

  func show(_ game: Game, run: Run, isDark: Bool, now: Double) {
    let isDriving = run.stage == .driving
    set(\.isDark, isDark)
    set(\.speed, Int((game.speed * 3.6).rounded()))
    set(\.topSpeed, Int((game.topSpeed * 3.6).rounded()))
    set(\.wind, Int(game.wind.rounded()))
    set(\.nuts, run.nuts)

    let nowCollected = isDriving || run.stage == .ready ? run.collected(in: game) : 0
    if isDriving, nowCollected > collected {
      gained = (now < gainedUntil ? gained : 0) + nowCollected - collected
      gainedUntil = now + Self.time
    }
    if now >= gainedUntil { set(\.gained, 0) }
    set(\.collected, nowCollected)
    set(\.times, isDriving ? game.tally.times : 0.5)

    if isDriving, game.parts != parts { partsUntil = now + Self.time * 1.5 }
    set(\.parts, game.parts)
    set(\.areLostPartsShown, isDriving && (now < partsUntil || game.parts == 1))

    let working = isDriving ? game.speedEffects : []
    begun = begun.filter { working.contains($0.key) }
    for effect in working where begun[effect] == nil { begun[effect] = now }
    set(\.effects, Array(working.filter { now - (begun[$0] ?? now) < Self.time }.prefix(4)))

    let left = game.choicesLeft.map { "Choices left: \($0)" }
    let ahead = game.toChoice.map { "\(Int($0 / 10) * 10) m to the next" }
    set(\.scouted, isDriving ? [left, ahead].compactMap { $0 }.joined(separator: "\n") : "")
    if now >= newsUntil { set(\.news, "") }
  }

  /// Something that was achieved for the first time.
  func announce(_ achievement: Achievement, now: Double) {
    tell("New achievement: \(achievement.title). \(achievement.effect)", for: 6, now: now)
  }

  func tellRaised(_ change: Change, to level: Int, now: Double) {
    tell("\(change.title) is now level \(level)", for: 3, now: now)
  }

  private func tell(_ text: String, for seconds: Double, now: Double) {
    news = text
    newsUntil = now + seconds
    NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [.announcement: news])
  }

  /// Writes only what is different, so that nothing is drawn again for no reason.
  private func set<Value: Equatable>(_ path: ReferenceWritableKeyPath<Top, Value>, _ value: Value) {
    if self[keyPath: path] != value { self[keyPath: path] = value }
  }
}

struct TopView: View {
  let top: Top

  var body: some View {
    GeometryReader { space in
      // The same place as the round window with the windsock, which is drawn with the world.
      let whole = min(space.size.width, space.size.height / 2)
      let window = whole * Double(Windsock.window.size)
      let edge = whole * Double(Windsock.window.margin) + window / 2
      SpeedRing(speed: top.speed, topSpeed: top.topSpeed, wind: top.wind)
        .frame(width: window * 1.26, height: window * 1.26)
        .position(x: space.size.width - edge, y: edge)
      left
        .padding(whole * Double(Windsock.window.margin))
        .frame(maxWidth: max(0, space.size.width - edge - window), alignment: .leading)
    }
    .foregroundStyle(top.isDark ? Color.white : Color(white: 0.08))
    .monospacedDigit()
    .allowsHitTesting(false)
  }

  private var left: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 8) {
        Image(systemName: "hexagon.fill").accessibilityHidden(true)
        Text("\(top.nuts)").accessibilityLabel("\(top.nuts) nuts")
        if top.collected > 0 {
          Text("+\(top.collected)").accessibilityLabel("\(top.collected) nuts collected on this track")
        }
        if top.collected > 0 || top.times > 0.5 {
          Text("× \(top.times.formatted())").accessibilityLabel("times \(top.times.formatted())")
        }
      }
      .font(.system(size: 18, weight: .medium))
      if !top.effects.isEmpty || top.gained > 0 {
        HStack(spacing: 10) {
          ForEach(top.effects, id: \.self) { effect in
            if case .change(let change) = effect {
              SignView(change: change, size: 40)
            } else if let symbol = effect.symbol {
              Image(systemName: symbol).font(.system(size: 28, weight: .medium)).accessibilityLabel(effect.title)
            }
          }
          if top.gained > 0 {
            Text("+\(top.gained)").font(.system(size: 30, weight: .semibold)).accessibilityHidden(true)
          }
        }
        .frame(height: 40)
      }
      if top.areLostPartsShown { PartsView(parts: top.parts) }
      if !top.scouted.isEmpty { Text(top.scouted).font(.system(size: 15, weight: .medium)) }
      if !top.news.isEmpty { Text(top.news).font(.system(size: 15, weight: .medium)) }
    }
  }
}

/// How fast the car is, around the windsock. The mark is its top speed, so that all past it is a boost.
private struct SpeedRing: View {
  let speed: Int
  let topSpeed: Int
  let wind: Int
  /// In km/h, as far as the ring goes.
  private static let most = 160.0
  /// How much of a circle it is, and where it starts: at the lower left, in degrees with the clock from the right.
  private static let round = 0.72
  private static let start = 140.0

  private func share(_ speed: Int) -> Double { min(1, max(0, Double(speed) / Self.most)) }

  var body: some View {
    let isFast = speed > topSpeed + 1
    GeometryReader { space in
      let radius = space.size.width / 2
      ZStack {
        Circle().trim(from: 0, to: Self.round)
          .stroke(lineWidth: 2.5)
          .opacity(0.25)
          .rotationEffect(.degrees(Self.start))
        Circle().trim(from: 0, to: Self.round * share(speed))
          .stroke(lineWidth: isFast ? 6 : 2.5)
          .rotationEffect(.degrees(Self.start))
        Rectangle()
          .frame(width: 9, height: 2)
          .offset(x: radius)
          .rotationEffect(.degrees(Self.start + 360 * Self.round * share(topSpeed)))
        Text("\(speed)")
          .font(.system(size: isFast ? 24 : 19, weight: .medium))
          .offset(y: radius + 6)
      }
      .frame(width: space.size.width, height: space.size.height)
    }
    .accessibilityElement()
    .accessibilityLabel("Speed and wind")
    .accessibilityValue("\(speed) km/h, \(windText)")
  }

  private var windText: String {
    wind == 0 ? "no wind" : "wind \(abs(wind)) metres a second to the \(wind > 0 ? "right" : "left")"
  }
}

/// One block for each part, as on the roof of the car. Those that are lost are empty.
struct PartsView: View {
  let parts: Int

  var body: some View {
    HStack(spacing: 4) {
      ForEach(0..<max(parts, 4), id: \.self) { index in
        Rectangle()
          .fill(index < parts ? AnyShapeStyle(.primary) : AnyShapeStyle(.clear))
          .overlay { Rectangle().strokeBorder(lineWidth: 1.5) }
          .frame(width: 11, height: 18)
      }
    }
    .accessibilityElement()
    .accessibilityLabel("Parts left")
    .accessibilityValue("\(parts)")
  }
}

/// A small sign, with the shape, the colours and the picture it has on the road.
struct SignView: View {
  let look: Signs.Look
  let shapes: [[SIMD2<Float>]]
  let size: Double
  let name: String

  init(change: Change, size: Double) {
    (look, shapes, self.size, name) = (Signs.Look(change), Pictures.shapes(of: change), size, change.title)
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

  init(wind: Double, size: Double) {
    (look, shapes, self.size, name) = (.guide, Pictures.shapes(ofWind: wind), size, "Wind to the \(wind < 0 ? "left" : "right")")
  }

  init(burden: Burden, size: Double) {
    (look, shapes, self.size, name) = (.loss, Pictures.shapes(of: burden), size, burden.title)
  }

  /// A sign that shows the way is wider than it is high, and so is a triangle.
  private var width: Double { look == .guide ? size * 1.3 : look == .warning ? size * 1.38 : size }

  var body: some View {
    Canvas { context, area in
      func fill(_ shapes: [[SIMD2<Float>]], _ colour: SIMD3<Float>) {
        var path = SwiftUI.Path()
        for shape in shapes {
          path.addLines(shape.map { point in
            CGPoint(x: area.width / 2 + Double(point.x) * size, y: area.height / 2 - Double(point.y) * size)
          })
          path.closeSubpath()
        }
        let shade = Color(.sRGBLinear, red: Double(colour.x), green: Double(colour.y), blue: Double(colour.z))
        context.fill(path, with: .color(shade))
      }
      fill([look.outline], look.edge)
      fill([look.panel], look.board)
      fill(shapes, look.ink)
    }
    .frame(width: width, height: size)
    .accessibilityElement()
    .accessibilityLabel(name)
  }
}

extension SpeedEffect {
  /// None for a change, which has a sign.
  var symbol: String? {
    switch self {
    case .change: nil
    case .boost: "bolt.fill"
    case .inside: "arrowshape.up.fill"
    case .slope: "arrow.down.forward"
    case .outside: "arrowshape.down.fill"
    }
  }

  var title: String {
    switch self {
    case .change(let change): change.title
    case .boost: "Boost"
    case .inside: "Inside of a bend"
    case .slope: "Slope"
    case .outside: "Outside of a bend"
    }
  }
}
