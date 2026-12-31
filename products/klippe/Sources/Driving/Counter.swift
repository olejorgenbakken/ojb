/// What is for sale in the workshop.
public enum Good: Hashable, Sendable {
  case change(Change)
  /// Used the moment it is bought.
  case tool(Item)
  case car(Model)

  public var title: String {
    switch self {
    case .change(let change): change.title
    case .tool(let item): item.title
    case .car(let model): model.title
    }
  }
}

/// What the player has touched in the workshop. A touch above only shows what a thing is, and the large button at the bottom
/// does something with it. All that is shown is worked out from this and from the run.
public struct Counter: Equatable, Sendable {
  public enum Thing: Hashable, Sendable {
    case good(Good)
    /// It is on the car.
    case owned(Change)
    /// The car itself, which tells how many parts are left.
    case car
  }

  /// The large button.
  public struct Deal: Equatable, Sendable {
    public enum Kind: Sendable { case newOffers, buy, remove }
    public let kind: Kind
    public let words: String
    public var price: Int?
    /// It costs at least that, and more for some.
    public var isLeast = false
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
    /// It can be touched for the tool that is chosen.
    case open
    case pale
  }

  public private(set) var thing: Thing?
  /// What a tool is to be used on, in the order they were touched.
  public private(set) var picked: [Change] = []
  /// Where the keys are among those a tool can be used on.
  public private(set) var focus: Change?

  public init() {}

  // MARK: What is touched

  /// The same one again is let go. While a tool is chosen, what is on the car is what it is used on.
  public mutating func touch(_ new: Thing, in run: Run) {
    focus = nil
    if tool != nil, case .owned(let change) = new {
      if let index = picked.firstIndex(of: change) {
        picked.removeSubrange(index...)
      } else if open(in: run).contains(change) {
        picked.append(change)
      }
      return
    }
    (thing, picked) = (thing == new ? nil : new, [])
  }

  public mutating func stepBack() {
    focus = nil
    if picked.isEmpty { thing = nil } else { picked.removeLast() }
  }

  /// After something was bought or taken off.
  public mutating func clear() { self = Counter() }

  // MARK: By keys

  public enum Way: Sendable { case left, right, up, down }

  /// `rows` is what is on the page, from the top. What the keys come to is chosen at once, except for a tool.
  public mutating func move(_ way: Way, among rows: [[Thing]], in run: Run) {
    let step = way == .left || way == .up ? -1 : 1
    let open = open(in: run)
    if !open.isEmpty {
      let all = rows.flatMap { $0 }.compactMap { if case .owned(let change) = $0, open.contains(change) { change } else { nil } }
      guard !all.isEmpty else { return }
      let now = focus.flatMap(all.firstIndex) ?? (step > 0 ? -1 : 0)
      focus = all[(now + step + all.count) % all.count]
      return
    }
    let rows = rows.filter { !$0.isEmpty }
    guard let last = rows.last else { return }
    guard let row = rows.firstIndex(where: { $0.contains { $0 == thing } }), let place = rows[row].firstIndex(where: { $0 == thing }) else {
      return touch(last[0], in: run)
    }
    switch way {
    case .left, .right: touch(rows[row][(place + step + rows[row].count) % rows[row].count], in: run)
    case .up, .down:
      guard rows.indices.contains(row + step) else { return }
      touch(rows[row + step][min(place, rows[row + step].count - 1)], in: run)
    }
  }

  /// Takes the one the keys are at, for a tool. Says whether there was one.
  public mutating func pickFocus(in run: Run) -> Bool {
    guard let focus else { return false }
    touch(.owned(focus), in: run)
    return true
  }

  // MARK: What is shown

  private var tool: Item? { if case .good(.tool(let item)) = thing { item } else { nil } }

  /// The upgrade for sale that is chosen.
  public var wanted: Change? { if case .good(.change(let change)) = thing { change } else { nil } }

  /// The part of the car that has a frame.
  public var framed: Change? {
    switch thing {
    case .good(.change(let change)), .owned(let change): change
    default: nil
    }
  }

  /// Those a tool can be used on now, that the player can pay for.
  public func open(in run: Run) -> [Change] {
    guard let tool else { return [] }
    let all = run.options.filter { run.canChoose($0) }.compactMap { option -> Change? in
      switch (tool, option) {
      case (.weld, .weld(let one, let lost)): picked.isEmpty ? one : picked == [one] ? lost : nil
      case (.swap, .swap(let one)), (.copy, .copy(let one)): picked.isEmpty ? one : nil
      default: nil
      }
    }
    return run.owned.filter(all.contains)
  }

  /// The tool with all it is to be used on.
  private var use: Run.Option? {
    switch (tool, picked.count) {
    case (.weld, 2): .weld(picked[0], losing: picked[1])
    case (.swap, 1): .swap(picked[0])
    case (.copy, 1): .copy(picked[0])
    default: nil
    }
  }

  public func deal(in run: Run) -> Deal {
    func buy(_ option: Run.Option?, _ good: Good) -> Deal {
      let price = run.price(of: good, on: picked.first)
      return Deal(
        kind: .buy, words: "\(price.nuts == 0 ? "Take" : "Buy") \(good.title)", price: price.nuts == 0 ? nil : price.nuts, isLeast: price.isLeast,
        option: option.flatMap { run.canChoose($0) ? $0 : nil })
    }
    switch thing {
    case .good(let good):
      switch good {
      case .change(let change): return buy(.buy(change), good)
      case .car(let model): return buy(.rebuild(model), good)
      case .tool: return buy(use, good)
      }
    case .owned(let change): return Deal(kind: .remove, words: "Remove \(change.title)", option: .remove(change))
    case .car, nil:
      return Deal(kind: .newOffers, words: "New offers", price: run.price(.newOffers), option: run.canChoose(.newOffers) ? .newOffers : nil)
    }
  }

  public func words(in run: Run) -> Words? {
    switch thing {
    case nil: return nil
    case .car: return Words(title: run.model.title, effect: "\(run.parts) of \(run.mostParts) parts left")
    case .owned(let change):
      let level = run.level(change)
      return Words(
        title: change.title, kind: Self.kind(change.rarity(at: level)), effect: change.effect(at: level),
        note: "Level \(level) of \(change.levels). Gives no nuts back")
    case .good(let good):
      let short = run.price(of: good, on: picked.first).nuts - run.nuts
      let tooFew = short > 0 ? "You need \(short) more \(short == 1 ? "nut" : "nuts")" : nil
      switch good {
      case .change(let change):
        let level = run.nextLevel(change)
        let old = run.replaced(by: change).map { ". \($0.title) comes off" } ?? ""
        let isFull = run.hasRoom(for: change) ? nil : "The car is full. Remove one first"
        return Words(
          title: change.title, kind: Self.kind(run.rarity(of: change)), effect: change.effect(at: level),
          note: tooFew ?? isFull ?? "Level \(level) of \(change.levels)\(old)")
      case .car(let model):
        let lost = run.lost(in: model).map(\.title)
        let comes = lost.isEmpty ? "All that is on the car comes along" : "\(lost.joined(separator: ", ")) \(lost.count == 1 ? "comes" : "come") off"
        return Words(title: model.title, kind: "Another car", effect: model.effect, note: tooFew ?? comes)
      case .tool(let item): return words(for: item, tooFew: tooFew, in: run)
      }
    }
  }

  /// What is chosen costs more than there is.
  public func isShort(in run: Run) -> Bool {
    if case .good(let good) = thing { run.price(of: good, on: picked.first).nuts > run.nuts } else { false }
  }

  private func words(for item: Item, tooFew: String?, in run: Run) -> Words {
    guard let one = picked.first else {
      let asks = switch item {
      case .swap: "Choose the upgrade to swap"
      default: "Choose the upgrade to raise"
      }
      return Words(title: item.title, effect: item.effect, note: tooFew ?? (open(in: run).isEmpty ? "There is nothing to use it on" : asks))
    }
    if item == .swap { return Words(title: item.title, effect: "\(one.title) becomes \(Self.one(above: one.rarity))") }
    let rises = "\(one.title) goes to level \(level(of: one, in: run))"
    guard item == .weld else { return Words(title: item.title, effect: rises) }
    return Words(title: item.title, effect: rises, note: picked.count == 2 ? "\(picked[1].title) is lost" : "Choose the upgrade to give up")
  }

  /// Most are common, so that is not said.
  private static func kind(_ rarity: Change.Rarity) -> String? { rarity == .common ? nil : rarity.title }

  private static func one(above rarity: Change.Rarity) -> String {
    switch rarity {
    case .common: "an uncommon one"
    case .uncommon: "a rare one"
    case .rare, .legendary: "a legendary one"
    }
  }

  /// What a tool will make of the sign it is used on.
  public enum Coming: Equatable, Sendable {
    /// The same with a higher level, which `level(of:in:)` gives.
    case higher
    /// Another one that is this rare. Which one is not known before it is paid.
    case another(Change.Rarity)
  }

  /// What comes off then goes into the other.
  public var isWelding: Bool { tool == .weld }

  /// Nothing for what no tool is used on.
  public func coming(_ change: Change, in run: Run) -> Coming? {
    guard let tool, picked.first == change else { return nil }
    return tool == .swap ? Change.Rarity(rawValue: change.rarity.rawValue + 1).map(Coming.another) : .higher
  }

  /// The level on a sign beside the car: what it gets, when it is chosen to rise.
  public func level(of change: Change, in run: Run) -> Int {
    if wanted == change { return run.nextLevel(change) }
    guard picked.first == change else { return run.level(change) }
    return switch tool {
    case .weld: min(Change.highestLevel, run.level(change) + 2)
    case .copy: run.nextLevel(change)
    default: run.level(change)
    }
  }

  public func mark(_ change: Change, in run: Run) -> Mark {
    switch thing {
    case .owned(change): return .ring
    case .good(.change(let new)): return new == change ? .ring : run.replaced(by: new) == change ? .struck : .none
    case .good(.car(let model)): return run.lost(in: model).contains(change) ? .struck : .none
    case .good(.tool):
      if let index = picked.firstIndex(of: change) { return index == 0 ? .ring : .struck }
      return use != nil ? .none : open(in: run).contains(change) ? .open : .pale
    default: return .none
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

extension Change {
  /// How far it can go.
  var levels: Int { Self.highestLevel + (hasFourthLevel ? 1 : 0) }
}

extension Run {
  /// Three places from the left, where a tool or a car is first. What is bought leaves its place empty.
  public var goods: [Good?] {
    let other = otherModel.map(Good.car) ?? tool.map(Good.tool)
    let changes = shelf.map { $0.map(Good.change) }
    return (0..<max(0, Self.places - changes.count)).map { $0 == 0 ? other : nil } + changes
  }

  /// `isLeast` when it depends on what a tool is used on, and that is not chosen.
  public func price(of good: Good, on change: Change? = nil) -> (nuts: Int, isLeast: Bool) {
    switch good {
    case .change(let one): return (price(.buy(one)), false)
    case .car(let model): return (price(.rebuild(model)), false)
    case .tool(.copy):
      if let change { return (price(.copy(change)), false) }
      let all = options.compactMap { if case .copy = $0 { price($0) } else { nil } }
      return (all.min() ?? price(.copy(.turbo)), Set(all).count > 1)
    case .tool: return (Self.toolPrice, false)
    }
  }
}
