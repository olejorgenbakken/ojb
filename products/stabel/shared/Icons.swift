import SwiftUI

/// What something is about. Each has one symbol and one colour, on every screen and on the watch.
enum Topic: String, CaseIterable {
  case training, food, sleep, heart, burned, weight, pain
  var symbol: String {
    switch self {
    case .training: "dumbbell.fill"
    case .food: "fork.knife"
    case .sleep: "bed.double.fill"
    case .heart: "heart.fill"
    case .burned: "flame.fill"
    case .weight: "scalemass.fill"
    case .pain: "bandage.fill"
    }
  }
  var color: Color {
    switch self {
    case .training: .brand
    case .food: .food
    case .sleep: .recovery
    case .heart, .burned: .heart
    case .weight: .weight
    case .pain: .danger
    }
  }
}
extension Color {
  /// Yellow and orange are too bright to be read on a white page, so what is drawn beside them is
  /// dark there. The rest are read as they are.
  var isFill: Bool { self == .brand || self == .near }
  fileprivate init(linear: SIMD3<Double>) {
    self.init(.sRGBLinear, red: linear.x, green: linear.y, blue: linear.z)
  }
  /// What stands on this colour.
  var ink: Color { isFill ? .onBrand : .onArea }
}
extension View {
  /// The one thing to press on a page.
  func mainButton(_ style: some PrimitiveButtonStyle) -> some View {
    buttonStyle(style).tint(.brand).foregroundStyle(Color.onBrand)
  }
}
/// Said with a shape as well as a colour.
enum Status: Equatable {
  case good, near, less, more
  case muscle(MuscleState)
  var symbol: String {
    switch self {
    case .good: "checkmark"
    case .near: "exclamationmark"
    case .less: "arrow.down"
    case .more: "arrow.up"
    case .muscle(.ready): "dumbbell.fill"
    case .muscle(.done): "checkmark"
    case .muscle(.resting): "bed.double.fill"
    case .muscle(.pain): "bandage.fill"
    }
  }
  var color: Color {
    switch self {
    case .good, .muscle(.ready): .brand
    case .near: .near
    case .less, .more, .muscle(.done): .primary
    case .muscle(.resting): .recovery
    case .muscle(.pain): .danger
    }
  }
}
enum Meals: String {
  case breakfast, lunch, snack, dinner, evening
  var symbol: String {
    switch self {
    case .breakfast: "cup.and.saucer.fill"
    case .lunch: "takeoutbag.and.cup.and.straw.fill"
    case .snack: "carrot.fill"
    case .dinner: "frying.pan.fill"
    case .evening: "mug.fill"
    }
  }
}
enum Mark {
  case topic(Topic)
  case muscle(String)
  case meal(Meals)
  case symbol(String, Color)
  /// One food, as in library/kinds.json.
  case food(FoodKind)
  /// A picture of a pack, with what it is until the picture is there.
  case pack(URL)
}

/// The one way an icon is drawn in content: a disc. Tinted is planned, solid is done.
struct Icon: View {
  var mark: Mark
  var size: CGFloat = 40
  var solid = false
  var status: Status?
  @Environment(\.colorScheme) private var scheme
  @ScaledMetric(relativeTo: .body) private var scale = 1.0
  init(_ mark: Mark, size: CGFloat = 40, solid: Bool = false, status: Status? = nil) {
    self.mark = mark
    self.size = size
    self.solid = solid
    self.status = status
  }
  var body: some View {
    let side = size * min(scale, 1.6)
    ZStack {
      switch mark {
      case .topic(let topic):
        glyph(topic.symbol, on: topic.color, side)
      case .symbol(let name, let color): glyph(name, on: color, side)
      case .meal(let meal): glyph(meal.symbol, on: .food, side)
      case .muscle(let name):
        Circle().fill(.primary.opacity(0.1))
        if Shown.body.isOn {
          Image(uiImage: Picture.named("muscle-\(name)-\(status == .near ? "near" : "go")"))
            .resizable().scaledToFit().clipShape(.circle).grayscale(isQuiet ? 1 : 0)
        } else {
          Text(name.prefix(2)).font(.system(size: side * 0.4, weight: .semibold, design: .rounded))
        }
      case .food(let kind):
        let colors = kind.colors(isDark: scheme == .dark)
        Circle().fill(Color(linear: colors.disc))
        Image(systemName: kind.icon).font(.system(size: side * 0.42, weight: .semibold))
          .foregroundStyle(Color(linear: colors.symbol))
      case .pack(let url):
        AsyncImage(url: url) { image in
          // The whole pack, as the name on it is what is recognised.
          image.resizable().scaledToFit().padding(side * 0.1)
            .frame(width: side, height: side).background(.white, in: .circle)
        } placeholder: {
          glyph(Topic.food.symbol, on: .food, side)
        }
      }
    }
    .frame(width: side, height: side)
    .overlay(alignment: .bottomTrailing) {
      if let status {
        Image(systemName: status.symbol).font(.system(size: side * 0.22, weight: .heavy))
          .foregroundStyle(status.color.ink)
          .frame(width: side * 0.4, height: side * 0.4).background(status.color, in: .circle)
          .offset(x: side * 0.08, y: side * 0.08)
      }
    }
    .accessibilityHidden(true)
  }
  /// Yellow is for a muscle that can be trained now.
  private var isQuiet: Bool {
    if case .muscle(let state) = status { state != .ready } else { false }
  }
  private func glyph(_ name: String, on color: Color, _ side: CGFloat) -> some View {
    let ink = solid ? color.ink : color.isFill ? .brandText : color
    return ZStack {
      Circle().fill(color.opacity(solid ? 1 : color.isFill ? 0.45 : 0.2))
      Image(systemName: name).font(.system(size: side * 0.42, weight: .semibold)).foregroundStyle(
        ink
      ).contentTransition(.symbolEffect(.replace))
    }
  }
}

/// The mark being stacked, from the plate at the bottom. It says that something is finished.
struct Stacked: View {
  @Environment(\.accessibilityReduceMotion) private var isStill
  @State private var isDown = false
  var body: some View {
    ZStack {
      ForEach(0..<3) { plate in
        let isThere = isDown || isStill
        Logo(which: plate..<plate + 1).fill(Color.brandText)
          .offset(y: isThere ? 0 : -24).opacity(isThere ? 1 : 0)
          .animation(
            .timingCurve(0.2, 0, 0, 1, duration: 0.42).delay(Double(2 - plate) * 0.14),
            value: isDown)
      }
    }
    .aspectRatio(1, contentMode: .fit).onAppear { isDown = true }.accessibilityHidden(true)
  }
}
