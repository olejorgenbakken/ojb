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
    case .training: .go
    case .food: .orange
    case .sleep: .indigo
    case .heart, .burned: .pink
    case .weight: .cyan
    case .pain: .red
    }
  }
  var ink: Color { [.sleep, .heart, .burned, .pain].contains(self) ? .white : .onGo }
}
/// Said with a shape as well as a colour.
enum Status {
  case good, near, less, more
  var symbol: String {
    switch self {
    case .good: "checkmark"
    case .near: "exclamationmark"
    case .less: "arrow.down"
    case .more: "arrow.up"
    }
  }
  var color: Color {
    switch self {
    case .good: .go
    case .near: .yellow
    case .less, .more: .white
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
  case food(String)
  /// A picture of a pack, with what it is until the picture is there.
  case pack(URL)
}

/// The one way an icon is drawn in content: a disc. Tinted is planned, solid is done.
struct Icon: View {
  var mark: Mark
  var size: CGFloat = 40
  var solid = false
  var status: Status?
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
        glyph(topic.symbol, solid ? topic.ink : topic.color, on: topic.color, side)
      case .symbol(let name, let color): glyph(name, solid ? .onGo : color, on: color, side)
      case .meal(let meal): glyph(meal.symbol, solid ? .onGo : .orange, on: .orange, side)
      case .muscle(let name):
        Circle().fill(.primary.opacity(0.1))
        if Shown.body.isOn {
          Image(uiImage: Picture.named("muscle-\(name)-\(status == .near ? "near" : "go")"))
            .resizable().scaledToFit().clipShape(.circle)
        } else {
          Text(name.prefix(2)).font(.system(size: side * 0.4, weight: .semibold, design: .rounded))
        }
      case .food(let icon):
        Circle().fill(.primary.opacity(0.1))
        Text(icon).font(.system(size: side * 0.55))
      case .pack(let url):
        AsyncImage(url: url) { image in
          // The whole pack, as the name on it is what is recognised.
          image.resizable().scaledToFit().padding(side * 0.1)
            .frame(width: side, height: side).background(.white, in: .circle)
        } placeholder: {
          glyph(Topic.food.symbol, .orange, on: .orange, side)
        }
      }
    }
    .frame(width: side, height: side)
    .overlay(alignment: .bottomTrailing) {
      if let status {
        Image(systemName: status.symbol).font(.system(size: side * 0.22, weight: .heavy))
          .foregroundStyle(Color.onGo)
          .frame(width: side * 0.4, height: side * 0.4).background(status.color, in: .circle)
          .offset(x: side * 0.08, y: side * 0.08)
      }
    }
    .accessibilityHidden(true)
  }
  private func glyph(_ name: String, _ ink: Color, on color: Color, _ side: CGFloat) -> some View {
    ZStack {
      Circle().fill(color.opacity(solid ? 1 : 0.2))
      Image(systemName: name).font(.system(size: side * 0.42, weight: .semibold)).foregroundStyle(
        ink
      ).contentTransition(.symbolEffect(.replace))
    }
  }
}
