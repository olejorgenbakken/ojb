/// What the player feels in the hand, and nothing else does it. It is only for what means something, and all of it is seen too.
public enum Haptic: Hashable, Sendable {
  // On the road.
  /// A fall took revs or nuts, or ended the run.
  case fell
  /// Something on the car took the fall.
  case caught
  /// The revs went up, and is screwed tight on the nut at the top.
  case timesUp
  /// It landed at the very edge.
  case closeCall
  /// A thumb the car waits for is there.
  case thumb
  /// How many strips before the edge the car has reached. It is bought for this.
  case strip(Int)

  // In the menus.
  /// The nut hit the ground in the workshop.
  case nutDown
  /// Something was bought and is screwed on, or it was there at once.
  case fastened, bought
  case welded
  case tooFew
  /// Something legendary came for sale.
  case legendary
  case trackChosen
  /// A sign was put up at a track, and is tapped into the ground.
  case signPutUp
  /// Something was achieved, and its plate is seen.
  case newPlate
  case switchedOn

  public init?(from old: Run, to new: Run) {
    let isNewShelf = old.stage != .workshop || new.timesRenewed > old.timesRenewed
    if new.number > old.number {
      self = .trackChosen
    } else if new.stage != .workshop {
      return nil
    } else if isNewShelf {
      guard new.hasLegendaryOffer else { return nil }
      self = .legendary
    } else if old.tool == .weld, new.tool == nil {
      self = .welded
    } else if new.offers.count < old.offers.count || new.tool != old.tool || new.model != old.model {
      self = new.changes != old.changes || new.levels != old.levels ? .fastened : .bought
    } else {
      return nil
    }
  }

  /// Without what moves there is nothing to wait for, so only the last and strongest is left.
  public func knocks(isStill: Bool = false) -> [Knock] {
    let all: [Knock] = switch self {
    case .fell: [Knock(.heavy, 1), Knock(.soft, 0.7, after: 0.07), Knock(.soft, 0.35, after: 0.15)]
    case .caught: [Knock(.soft, 0.5)]
    case .timesUp: [Knock(.rigid, 0.5, after: 0.36)]
    case .closeCall: [Knock(.soft, 0.6), Knock(.soft, 0.35, after: 0.06)]
    case .thumb: [Knock(.light, 0.5)]
    case .strip(let count): [Knock(.rigid, 0.3 + 0.15 * Double(count))]
    case .nutDown: [Knock(.rigid, 0.7)]
    case .fastened: [Knock(.light, 0.4, after: 0.28), Knock(.light, 0.4, after: 0.37), Knock(.medium, 1, after: 0.46)]
    case .bought: [Knock(.medium, 1)]
    case .welded: [Knock(.soft, 0.5), Knock(.medium, 1, after: 0.3)]
    case .tooFew: [Knock(.rigid, 0.35), Knock(.rigid, 0.35, after: 0.07)]
    case .legendary: [Knock(.heavy, 1, after: 0.144)]
    case .trackChosen: [Knock(.light, 1)]
    case .signPutUp: [Knock(.rigid, 0.4, after: 0.09), Knock(.rigid, 0.7, after: 0.23)]
    case .newPlate: [Knock(.medium, 0.8)]
    case .switchedOn: [Knock(.medium, 1)]
    }
    guard isStill, [.timesUp, .fastened, .welded, .legendary, .signPutUp].contains(self), let last = all.last else { return all }
    return [Knock(last.weight, last.strength)]
  }
}

/// One knock, in what an iPhone can do by itself.
public struct Knock: Equatable, Sendable {
  public enum Weight: Sendable { case soft, light, rigid, medium, heavy }
  public let weight: Weight
  /// From 0 to 1.
  public let strength: Double
  /// Seconds.
  public let after: Double

  init(_ weight: Weight, _ strength: Double, after: Double = 0) { (self.weight, self.strength, self.after) = (weight, strength, after) }

  /// How much is felt, to choose between two.
  var force: Double {
    let most = switch weight {
    case .soft: 0.45
    case .light: 0.5
    case .rigid: 0.75
    case .medium: 0.8
    case .heavy: 1.0
    }
    return most * strength
  }
}

/// All that is felt, one thing at a time. It reads the game and never changes it.
public struct Palm: Sendable {
  /// Two things nearer than this are one, and the strongest is felt.
  static let apart = 0.1
  /// Nothing else is felt for so long after a fall.
  static let afterFall = 0.4
  /// A landing nearer to the edge than this was nearly a fall, in metres.
  static let closeCall = 1.5

  private var clock = 0.0
  private var coming: [(haptic: Haptic, knock: Knock, at: Double)] = []
  private var last: (haptic: Haptic, force: Double, at: Double)?
  private var restsUntil = -Double.infinity
  private var driven: Game?
  /// Nothing when the car does not wait.
  private var thumbs: Int?

  public init() {}

  /// What is on its way, so that the phone can get ready.
  public var next: Knock.Weight? { coming.min { $0.at < $1.at }?.knock.weight }

  public mutating func feel(_ haptic: Haptic, isStill: Bool = false) {
    guard clock >= restsUntil || haptic == .fell else { return }
    var new = haptic.knocks(isStill: isStill).map { (haptic: haptic, knock: $0, at: clock + $0.after) }
    if haptic == .fell { (coming, last, restsUntil) = ([], nil, clock + Self.afterFall) }
    let strongest = new.map(\.knock.force).max() ?? 0
    if let last, last.haptic != haptic, last.force >= strongest { new.removeAll { $0.at - last.at < Self.apart } }
    func isNear(_ one: Double, _ others: [(haptic: Haptic, knock: Knock, at: Double)]) -> Bool {
      others.contains { abs($0.at - one) < Self.apart }
    }
    // The whole of one goes, and never a part of what makes a pattern.
    let near = coming.filter { isNear($0.at, new) }
    if near.contains(where: { $0.knock.force > strongest }) { return }
    let beaten = Set(near.map(\.haptic))
    coming.removeAll { beaten.contains($0.haptic) }
    coming += new
  }

  /// What is to be felt now, once for each frame.
  public mutating func knocks(after time: Double) -> [Knock] {
    clock += time
    let now = coming.filter { $0.at <= clock + 1e-6 }
    coming.removeAll { $0.at <= clock + 1e-6 }
    // At a slow frame rate a pattern can fall together, and is one knock.
    guard let most = now.max(by: { $0.knock.force < $1.knock.force }) else { return [] }
    last = (most.haptic, most.knock.force, clock)
    return [most.knock]
  }

  // MARK: The road

  /// Another track, or the same one from its start.
  public mutating func begin() { (driven, thumbs) = (nil, nil) }

  /// How many thumbs are there while the car waits for them.
  public mutating func wait(thumbs count: Int) {
    if count > thumbs ?? 0 { feel(.thumb) }
    thumbs = count
  }

  public mutating func drive(_ game: Game, isStill: Bool = false) {
    // The last one it waited for lets it go.
    if thumbs != nil { feel(.thumb) }
    defer { (driven, thumbs) = (game, nil) }
    guard let driven else { return }
    if game.tally.falls > driven.tally.falls { return feel(game.hasTowed == driven.hasTowed ? .fell : .caught) }
    if game.level(.rumble) > 0 {
      // It comes at each edge, and would hide the rest.
      if game.rumble > driven.rumble { feel(.strip(game.rumble)) }
      return
    }
    if game.tally.times > driven.tally.times { feel(.timesUp, isStill: isStill) }
    if game.landings > driven.landings, game.landedAfter < Self.closeCall { feel(.closeCall) }
  }
}
