/// What is for sale in the workshop.
public enum Good: Hashable, Sendable {
  case upgrade(Upgrade)
  case car(Model)

  public var title: String {
    switch self {
    case .upgrade(let upgrade): upgrade.title
    case .car(let model): model.title
    }
  }

  /// What buys it.
  public var option: Run.Option {
    switch self {
    case .upgrade(let upgrade): .buy(upgrade)
    case .car(let model): .rebuild(model)
    }
  }
}

/// What the player has touched in the workshop. A touch above only shows what a thing is, and the large button at the bottom
/// does something with it. All that is shown is worked out from this and from the run.
public struct Counter: Equatable, Sendable {
  public enum Thing: Hashable, Sendable {
    case good(Good)
    /// It is on the car.
    case owned(Upgrade)
    /// The car itself, which tells what it is.
    case car
  }

  /// The large button.
  public struct Deal: Equatable, Sendable {
    public enum Kind: Sendable { case newOffers, buy, remove }
    public let kind: Kind
    public let words: String
    public var price: Int?
    /// What it does with one touch. Without it there is only the text, and no button.
    public var option: Run.Option?
  }

  public struct Words: Equatable, Sendable {
    public let title: String
    public var kind: String?
    public let effect: String
    public var note = ""
  }

  /// How a sign beside the car is shown.
  public enum Mark: Sendable {
    case none, ring
    /// It comes off, or is lost.
    case struck
  }

  public private(set) var thing: Thing?
  public init() {}

  // MARK: What is touched

  /// The same one again is let go.
  public mutating func touch(_ new: Thing) { thing = thing == new ? nil : new }

  public mutating func stepBack() { thing = nil }

  /// After something was bought or taken off.
  public mutating func clear() { self = Counter() }

  // MARK: By keys

  public enum Way: Sendable { case left, right, up, down }

  /// `rows` is what is on the page, from the top. What the keys come to is chosen at once.
  public mutating func move(_ way: Way, among rows: [[Thing]]) {
    let step = way == .left || way == .up ? -1 : 1
    let rows = rows.filter { !$0.isEmpty }
    guard let last = rows.last else { return }
    guard let row = rows.firstIndex(where: { $0.contains { $0 == thing } }), let place = rows[row].firstIndex(where: { $0 == thing }) else {
      return touch(last[0])
    }
    switch way {
    case .left, .right: touch(rows[row][(place + step + rows[row].count) % rows[row].count])
    case .up, .down:
      guard rows.indices.contains(row + step) else { return }
      touch(rows[row + step][min(place, rows[row + step].count - 1)])
    }
  }

  // MARK: What is shown

  /// The upgrade for sale that is chosen.
  public var wanted: Upgrade? { if case .good(.upgrade(let upgrade)) = thing { upgrade } else { nil } }

  /// The part of the car that has a frame.
  public var framed: Upgrade? {
    switch thing {
    case .good(.upgrade(let upgrade)), .owned(let upgrade): upgrade
    default: nil
    }
  }

  public func deal(in run: Run) -> Deal {
    switch thing {
    case .good(let good):
      let option = good.option
      return Deal(kind: .buy, words: "Buy \(good.title)", price: run.price(option), option: run.canChoose(option) ? option : nil)
    case .owned(let upgrade): return Deal(kind: .remove, words: "Remove \(upgrade.title)", option: .remove(upgrade))
    case .car, nil:
      return Deal(kind: .newOffers, words: "New offers", price: run.price(.newOffers), option: run.canChoose(.newOffers) ? .newOffers : nil)
    }
  }

  public func words(in run: Run) -> Words? {
    switch thing {
    case nil: return nil
    case .car: return Words(title: run.model.title, effect: run.model.effect)
    case .owned(let upgrade):
      let level = run.level(upgrade)
      return Words(
        title: upgrade.title, kind: Self.kind(upgrade.rarity), effect: upgrade.effect(at: level, withWings: run.level(.wings) > 0),
        note: "Level \(level) of \(upgrade.highestLevel). Gives no nuts back")
    case .good(let good):
      let short = run.price(good.option) - run.nuts
      let tooFew = short > 0 ? "You need \(short) more \(short == 1 ? "nut" : "nuts")" : nil
      switch good {
      case .upgrade(let upgrade):
        let level = run.nextLevel(upgrade)
        let isFull = run.hasRoom(for: upgrade) ? nil : "The car is full. Remove one first"
        return Words(
          title: upgrade.title, kind: Self.kind(upgrade.rarity), effect: upgrade.effect(at: level, withWings: run.level(.wings) > 0),
          note: tooFew ?? isFull ?? "Level \(level) of \(upgrade.highestLevel)")
      case .car(let model):
        let lost = run.lost(in: model).map(\.title)
        let comes = lost.isEmpty ? "All that is on the car comes along" : "\(lost.joined(separator: ", ")) \(lost.count == 1 ? "comes" : "come") off"
        return Words(title: model.title, kind: "Another car", effect: model.effect, note: tooFew ?? comes)
      }
    }
  }

  /// What is chosen costs more than there is.
  public func isShort(in run: Run) -> Bool {
    if case .good(let good) = thing { run.price(good.option) > run.nuts } else { false }
  }

  /// Most are common, so that is not said.
  private static func kind(_ rarity: Rarity) -> String? { rarity == .common ? nil : rarity.title }

  /// The level on a sign beside the car: what it gets, when it is chosen to rise.
  public func level(of upgrade: Upgrade, in run: Run) -> Int { wanted == upgrade ? run.nextLevel(upgrade) : run.level(upgrade) }

  public func mark(_ upgrade: Upgrade, in run: Run) -> Mark {
    switch thing {
    case .owned(upgrade), .good(.upgrade(upgrade)): .ring
    case .good(.car(let model)): run.lost(in: model).contains(upgrade) ? .struck : .none
    default: .none
    }
  }
}

/// A button whose meaning changes under the finger. A touch counts only for what it said when the finger came down, and after
/// something was done it rests, so that quick touches in a row do one thing.
public struct Press: Sendable {
  public static let afterAct = 0.5
  public static let afterChoice = 0.3
  private var down: Run.Option?
  /// In seconds, on any clock.
  public private(set) var restsUntil = -Double.infinity
  private var isAfterAct = false

  public init() {}

  public mutating func chose(at now: Double) {
    down = nil
    if now + Self.afterChoice > restsUntil { (restsUntil, isAfterAct) = (now + Self.afterChoice, false) }
  }

  public mutating func acted(at now: Double) { (down, restsUntil, isAfterAct) = (nil, now + Self.afterAct, true) }

  public mutating func begin(on option: Run.Option?, at now: Double) {
    guard now >= restsUntil else {
      // Half a second from the last touch, and not from the first.
      if isAfterAct { restsUntil = now + Self.afterAct }
      return down = nil
    }
    down = option
  }

  /// What to do, when it still says the same.
  public mutating func end(on option: Run.Option?) -> Run.Option? {
    defer { down = nil }
    return down == option ? option : nil
  }
}

extension Run {
  /// Three places from the left, where a car is first. What is bought leaves its place empty.
  public var goods: [Good?] {
    let upgrades = shelf.map { $0.map(Good.upgrade) }
    return (0..<max(0, Self.places - upgrades.count)).map { $0 == 0 ? otherModel.map(Good.car) : nil } + upgrades
  }
}
