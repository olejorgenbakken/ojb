/// What the player has touched where the next track is chosen. A sign and a track are touched in any order, or the sign is
/// dragged there. It stands ready at the track, and is used when the player goes there.
public struct Crossing: Equatable, Sendable {
  public struct Held: Equatable, Sendable {
    public let item: Item
    /// The track it stands at, or nothing while it is in the hand.
    public let at: Int?
  }

  /// The one whose place is all there is, with its name and its conditions.
  public private(set) var track: Int?
  /// The place in the hand of the sign that waits for a track.
  public private(set) var sign: Int?
  /// The last one that was touched, which says what it does.
  public private(set) var told: Item?
  /// Where the keys are in the hand.
  public private(set) var focus: Int?
  /// One that shows something new stands ready only here, since it cannot be taken back when it is used.
  private var ready: Held?

  public init() {}

  /// All that are held, always at the same places.
  public func hand(in run: Run) -> [Held] {
    var up: [Item: [Int]] = [:]
    for index in run.plans.indices { for item in run.plans[index].putUp ?? [] { up[item, default: []].append(index) } }
    if let ready, let at = ready.at { up[ready.item, default: []].append(at) }
    return run.items.map { item in Held(item: item, at: up[item]?.isEmpty ?? true ? nil : up[item]?.removeFirst()) }
  }

  /// Those that stand at a track, with their places in the hand.
  public func signs(at track: Int, in run: Run) -> [Int] {
    let hand = hand(in: run)
    return hand.indices.filter { hand[$0].at == track }
  }

  /// There is no use for two of the same at one track, or for one that would change nothing.
  public func canPut(_ sign: Int, at track: Int, in run: Run) -> Bool {
    guard run.items.indices.contains(sign), run.plans.indices.contains(track) else { return false }
    let item = run.items[sign]
    return ready != Held(item: item, at: track) && !run.plans[track].notices.contains(item)
      && (!item.isUsedAtOnce || run.canChoose(.use(item, at: track)))
  }

  // MARK: What is touched

  /// Each gives what the run must know, if anything.
  public mutating func touch(sign index: Int, in run: Run) -> Run.Option? {
    focus = nil
    let hand = hand(in: run)
    guard hand.indices.contains(index) else { return nil }
    let held = hand[index]
    if let at = held.at {
      (told, sign) = (nil, nil)
      guard ready == held else { return .takeBack(held.item, at: at) }
      ready = nil
      return nil
    }
    if let track {
      if canPut(index, at: track, in: run) { return put(index, at: track, in: run) }
      // It cannot stand here, and only says what it does. With one track there is no other to wait for either.
      (sign, told) = (nil, held.item)
      return nil
    }
    let isAgain = sign == index
    (sign, told) = isAgain ? (nil, nil) : (index, held.item)
    return nil
  }

  /// Nothing when one is chosen already, so that a touch meant for that one never opens another. `goBack` is the way out of it.
  public mutating func touch(track index: Int, in run: Run) -> Run.Option? {
    guard track == nil else { return nil }
    focus = nil
    if let sign, canPut(sign, at: index, in: run) { return put(sign, at: index, in: run) }
    (track, sign, told) = (index, nil, nil)
    return nil
  }

  /// To all the tracks, at once.
  public mutating func goBack(in run: Run) {
    (sign, told, focus) = (nil, nil, nil)
    leave(in: run)
  }

  /// Back to all of them. When there is only one, it is always chosen.
  private mutating func leave(in run: Run) { track = run.plans.count == 1 ? 0 : nil }

  /// A sign that is let go over a track.
  public mutating func put(_ index: Int, at track: Int, in run: Run) -> Run.Option? {
    guard canPut(index, at: track, in: run) else { return nil }
    let item = run.items[index]
    (self.track, sign, told, focus) = (track, nil, item, nil)
    guard item.isUsedAtOnce else { return .putUp(item, at: track) }
    ready = Held(item: item, at: track)
    return nil
  }

  /// A sign that was used or is not held any more does not stand ready.
  public mutating func settle(in run: Run) {
    if let ready, !run.items.contains(ready.item) { (self.ready, told) = (nil, nil) }
    if run.plans.count == 1 || track.map(run.plans.indices.contains) == false { leave(in: run) }
  }

  // MARK: By keys

  public mutating func move(by step: Int, in run: Run) {
    guard !run.plans.isEmpty else { return }
    let now = track ?? (step > 0 ? -1 : 0)
    (track, sign, told, focus) = ((now + step + run.plans.count) % run.plans.count, nil, nil, nil)
  }

  /// To the next sign in the hand, and after the last one back to the tracks.
  public mutating func moveFocus(in run: Run) {
    let next = focus.map { $0 + 1 } ?? 0
    focus = run.items.indices.contains(next) ? next : nil
  }

  public mutating func stepBack(in run: Run) {
    if focus != nil { return focus = nil }
    if sign == nil { leave(in: run) }
    (sign, told) = (nil, nil)
  }

  // MARK: The large button

  /// What it does, or nothing when no track is chosen. A sign that shows something new is used before the player goes.
  public func act(in run: Run) -> Run.Option? {
    guard let track else { return nil }
    if let ready, ready.at == track { return .use(ready.item, at: track) }
    return .track(track)
  }

  /// What it says about the track.
  public func words(in run: Run) -> String? {
    switch act(in: run) {
    case .use(let item, _): "Use \(item.title)"
    case .track: run.goesTo
    default: nil
    }
  }
}

extension Run {
  /// "Go to track 4/8", also when it is not chosen yet.
  public var goesTo: String { "Go to track \(stage == .ready ? number : number + 1)" + (isEndless ? "" : "/\(Self.tracks)") }
}
