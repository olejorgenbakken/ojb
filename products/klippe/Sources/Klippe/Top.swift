import Driving
import Observation
import SwiftUI
import World

/// What stands at the top while driving. Only what is new is shown, except for the speed and the nuts.
@MainActor @Observable
final class Top {
  /// In km/h.
  private(set) var speed = 0
  private(set) var topSpeed = 0
  /// In whole metres a second, to the right.
  private(set) var wind = 0
  private(set) var blowsLeft = false
  /// The wind as the sock shows it, which goes evenly from one jump to the next. It is read when the sock is drawn.
  @ObservationIgnored private(set) var blown = 0.0
  @ObservationIgnored private var last: Double?
  private(set) var nuts = 0
  private(set) var collected = 0
  /// What the collected nuts are multiplied by.
  private(set) var times = 1.0
  /// The nuts that just came, until they have been seen.
  private(set) var gained = 0
  private(set) var parts = 0
  private(set) var areLostPartsShown = false
  /// What began to work on the speed just now.
  private(set) var effects: [SpeedEffect] = []
  /// Of the choices ahead, for a car with lamps.
  private(set) var scouted = ""
  private(set) var news = ""
  /// What the car stands still for, in the middle of the screen.
  private(set) var waitsFor: String?

  @ObservationIgnored private var begun: [SpeedEffect: Double] = [:]
  @ObservationIgnored private var gainedUntil = 0.0
  @ObservationIgnored private var partsUntil = 0.0
  @ObservationIgnored private var newsUntil = 0.0
  /// How long something new is shown, in seconds.
  private static let time = 2.0

  func show(_ game: Game, run: Run, waitsFor: String? = nil, now: Double) {
    let isDriving = run.stage == .driving
    set(\.speed, Int((game.speed * 3.6).rounded()))
    set(\.topSpeed, Int((game.topSpeed * 3.6).rounded()))
    set(\.wind, Int(game.wind.rounded()))
    if abs(game.wind) > 0.1 { set(\.blowsLeft, game.wind < 0) }
    blown += (game.wind - blown) * (last.map { 1 - exp(-4 * max(0, now - $0)) } ?? 1)
    last = now
    set(\.nuts, run.nuts)

    let nowCollected = isDriving || run.stage == .ready ? run.collected(in: game) : 0
    if isDriving, nowCollected > collected {
      gained = (now < gainedUntil ? gained : 0) + nowCollected - collected
      gainedUntil = now + Self.time
    }
    if now >= gainedUntil { set(\.gained, 0) }
    set(\.collected, nowCollected)
    set(\.times, isDriving ? game.tally.times : 1)

    if isDriving, game.parts != parts { partsUntil = now + Self.time * 1.5 }
    set(\.parts, game.parts)
    set(\.areLostPartsShown, isDriving && (now < partsUntil || game.parts == 1))

    let working = isDriving ? game.speedEffects : []
    begun = begun.filter { working.contains($0.key) }
    for effect in working where begun[effect] == nil { begun[effect] = now }
    set(\.effects, Array(working.filter { now - (begun[$0] ?? now) < Self.time }.prefix(3)))

    let left = game.choicesLeft.map { "Choices left: \($0)" }
    let ahead = game.toChoice.map { "\(Int($0 / 10) * 10) m to the next" }
    set(\.scouted, isDriving ? [left, ahead].compactMap { $0 }.joined(separator: "\n") : "")
    if now >= newsUntil { set(\.news, "") }
    if let waitsFor, waitsFor != self.waitsFor { AccessibilityNotification.Announcement(waitsFor).post() }
    set(\.waitsFor, waitsFor)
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
    AccessibilityNotification.Announcement(news).post()
  }

  /// Writes only what is different, so that nothing is drawn again for no reason.
  private func set<Value: Equatable>(_ path: ReferenceWritableKeyPath<Top, Value>, _ value: Value) {
    if self[keyPath: path] != value { self[keyPath: path] = value }
  }
}

struct TopView: View {
  let top: Top
  /// In points on a phone.
  private static let dial = 76.0
  private static let margin = 20.0

  /// Below the speed, from the top.
  static func underDial(in size: CGSize) -> Double { (margin + dial + 56) * Fit(width: size.width, height: size.height).scale }

  var body: some View {
    GeometryReader { space in
      let fit = Fit(width: space.size.width, height: space.size.height)
      let size = Self.dial * fit.scale
      let margin = Self.margin * fit.scale
      // The sock has room on both sides of its window, whichever way it blows.
      let edge = size * Windsock.reach
      let isLeft = top.blowsLeft
      Group {
        WindsockView(size: size) { top.blown } around: {
          SpeedRing(speed: top.speed, topSpeed: top.topSpeed, wind: top.wind)
        }
        .position(x: space.size.width - edge, y: margin + size / 2)
        // On the side the wind comes from, where the sock never is.
        Text("\(top.speed)")
          .textFont(top.speed > top.topSpeed + 1 ? 26 : 20, nil, isStrong: true)
          .plate()
          .accessibilityHidden(true)
          .position(x: space.size.width - edge + (isLeft ? 0.45 : -0.45) * size, y: margin + size + 18 * fit.scale)
        left
          .padding(margin)
          .frame(maxWidth: max(0, space.size.width - edge - size), alignment: .leading)
        if let waitsFor = top.waitsFor {
          Text(waitsFor)
            .textFont(20, nil, isStrong: true)
            .multilineTextAlignment(.center)
            .plate()
            .frame(maxWidth: 300 * fit.scale)
            .position(x: space.size.width / 2, y: space.size.height * 0.4)
        }
      }
      .environment(\.fit, fit)
    }
    .monospacedDigit()
    .allowsHitTesting(false)
  }

  private var left: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 8) {
        Text("\(top.nuts)").displayFont(20, nil).plate().accessibilityHidden(true)
        NutView(
          size: 38, gain: top.collected, times: top.collected > 0 || top.times != 1 ? top.times : nil,
          isGaining: top.gained > 0)
      }
      .accessibilityElement()
      .accessibilityLabel("\(top.nuts) nuts, \(top.collected) collected on this track, times \(top.times.formatted())")
      if !top.effects.isEmpty {
        HStack(spacing: 10) {
          ForEach(top.effects, id: \.self) { effect in
            if case .change(let change) = effect {
              SignView(change: change, size: 40)
            } else if let symbol = effect.symbol {
              Image(systemName: symbol).textFont(22, nil, isStrong: true).plate().accessibilityLabel(effect.title)
            }
          }
        }
      }
      if top.areLostPartsShown { PartsView(parts: top.parts).padding(.vertical, 3).plate() }
      if !top.scouted.isEmpty { Text(top.scouted).textFont(15, nil, isStrong: true).plate() }
      if !top.news.isEmpty { Text(top.news).textFont(15, nil, isStrong: true).plate() }
    }
  }
}

/// How fast the car is, around the windsock. The colours go from calm to hot at its top speed, wherever that is now, and all
/// past it is a boost.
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

  private var colours: AngularGradient {
    let top = share(topSpeed)
    return AngularGradient(
      stops: [
        .init(color: Color(red: 0, green: 0.55, blue: 0.6), location: 0),
        .init(color: Color(red: 0.2, green: 0.68, blue: 0.3), location: top * 0.55),
        .init(color: Color(red: 0.96, green: 0.68, blue: 0), location: top * 0.85),
        .init(color: Color(red: 0.95, green: 0.4, blue: 0), location: top),
        .init(color: Color(red: 0.86, green: 0, blue: 0.3), location: min(1, top + 0.02)),
      ], center: .center, startAngle: .zero, endAngle: .degrees(360 * Self.round))
  }

  private func arc(to share: Double, width: Double, from: Double = 0) -> some View {
    Circle().inset(by: 5).trim(from: Self.round * from, to: Self.round * share)
      .stroke(colours, lineWidth: width)
      .rotationEffect(.degrees(Self.start))
  }

  var body: some View {
    let top = share(topSpeed)
    GeometryReader { space in
      ZStack {
        // What the car can reach by itself, and fainter what only a boost can.
        arc(to: top, width: 4).opacity(0.35)
        arc(to: 1, width: 4, from: top).opacity(0.15)
        arc(to: min(share(speed), top), width: 5)
        if speed > topSpeed { arc(to: share(speed), width: 10, from: top) }
        Rectangle()
          .fill(Color.deepWater)
          .frame(width: 12, height: 2.5)
          .offset(x: space.size.width / 2 - 5)
          .rotationEffect(.degrees(Self.start + 360 * Self.round * top))
      }
      .frame(width: space.size.width, height: space.size.height)
    }
    .accessibilityElement()
    .accessibilityLabel("Speed and wind")
    .accessibilityValue("\(speed) km/h, top speed \(topSpeed), \(windText)")
  }

  private var windText: String {
    wind == 0 ? "no wind" : "wind \(abs(wind)) metres a second to the \(wind > 0 ? "right" : "left")"
  }
}

/// One block for each part, as on the roof of the car. Those that are lost are empty.
struct PartsView: View {
  let parts: Int
  @Environment(\.fit) private var fit

  var body: some View {
    HStack(spacing: 4) {
      ForEach(0..<max(parts, 4), id: \.self) { index in
        Rectangle()
          .fill(index < parts ? AnyShapeStyle(.primary) : AnyShapeStyle(.clear))
          .overlay { Rectangle().strokeBorder(lineWidth: 1.5) }
          .frame(width: 11 * fit.scale, height: 18 * fit.scale)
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
  /// Before it is scaled.
  let size: Double
  let name: String
  @Environment(\.fit) private var fit

  init(change: Change, size: Double) {
    (look, shapes, self.size, name) = (Signs.Look(change), Pictures.shapes(of: change), size, change.title)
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
      func fill(_ shapes: [[SIMD2<Float>]], _ colour: SIMD3<Float>) {
        var path = SwiftUI.Path()
        for shape in shapes {
          path.addLines(shape.map { point in
            CGPoint(x: area.width / 2 + Double(point.x) * size, y: area.height / 2 - Double(point.y) * size)
          })
          path.closeSubpath()
        }
        context.fill(path, with: .color(Color(linear: colour)))
      }
      fill([look.outline], look.edge)
      fill([look.panel], look.board)
      fill(shapes, look.ink)
    }
    .frame(width: size * share, height: size)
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
