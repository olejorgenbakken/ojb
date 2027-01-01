/// A few platforms that belong together and have a rhythm of their own.
public enum Phrase: String, CaseIterable, Sendable {
  /// One like the next.
  case plain
  /// Many short ones in a row.
  case hops
  /// Long, short, long, short.
  case limp
  /// A long run-up, a long way down, and a wide place to land.
  case leap
  /// From side to side.
  case weave
  /// Steps up, and then far down.
  case climb
  /// Steps down.
  case drops
  /// Narrower and narrower.
  case taper
  /// Two small ones with nuts, beside a long one without.
  case islands
  /// Not written: the ways that have a rhythm of their own.
  case narrow, slope

  static let written: [Phrase] = [.hops, .limp, .leap, .weave, .climb, .drops, .taper, .islands]
  /// How much it asks of the player. After a 2 comes something calmer.
  var tension: Int {
    switch self {
    case .plain, .leap, .limp: 0
    case .islands, .climb, .drops: 1
    case .weave, .hops, .taper, .narrow, .slope: 2
    }
  }
}

/// How fast and how far one car goes. What it can lose on the track is counted, so that nothing is too short for it then.
public struct Ride: Equatable, Sendable {
  public init() {}
  var top = Feel.revved(Feel.topSpeed, at: Feel.mostTimes) + 2
  var jump = Feel.jump + 1.2
  var glide = 1.0
  var bend = Feel.bendSpeed
  var loss = Feel.bendLoss
  /// What a landing gives, and whether each one does.
  var landing = 0.0
  var isEach = false

  func isMore(than other: Ride) -> Bool {
    top > other.top + 0.01 || jump > other.jump + 0.01 || glide > other.glide + 0.01 || landing > other.landing + 0.01 || (isEach && !other.isEach)
  }
  func reach(rise: Double, fast: Double) -> Double {
    (top + fast) * (jump + max(0, jump * jump - 2 * Feel.gravity * rise).squareRoot()) / Feel.gravity * glide
  }
  func after(_ fast: Double, seconds: Double) -> Double {
    // It loses speed in the air too.
    let left = max(0, fast - loss * 0.7)
    return max(0, min(Feel.mostBoost, isEach ? left + landing : max(left, landing)) - loss * max(0, seconds - 0.7))
  }
}

extension Biome {
  /// What a place has more of than others.
  var phrases: [Phrase] {
    switch self {
    case .canyon: [.leap, .limp]
    case .desert: [.leap, .drops]
    case .forest: [.weave, .taper]
    case .peaks: [.climb, .drops]
    case .sea: [.hops, .islands]
    case .roofs: [.hops, .climb]
    case .sky: [.hops, .islands]
    case .mine: [.taper, .drops]
    case .nightCity: [.hops, .leap]
    case .moon: [.leap, .climb]
    case .harbour: [.hops, .climb]
    case .beach: [.weave, .islands]
    case .fjord: [.leap, .taper]
    case .swamp: [.weave, .limp]
    case .ruins: [.climb, .limp]
    }
  }
}

extension Track {
  /// Puts the phrases of a track together. It has its own random numbers, and none of them depend on the car.
  struct Writer {
    private var random: SeededRandom
    /// The one the track is about, and the one that answers it.
    private let theme: Phrase
    private let answer: Phrase
    private var last = Phrase.plain
    private var themes = 0
    private var way = 1.0
    /// Metres that were used too much or too little so far, so that the track is as long as before.
    private var left = 0.0

    init(seed: UInt64, biome: Biome) {
      random = SeededRandom(state: seed ^ 0x9A5E)
      let tickets = Phrase.written + biome.phrases + biome.phrases
      let one = tickets.randomElement(using: &random)!
      theme = one
      answer = tickets.filter { $0 != one && $0.tension + one.tension < 4 }.randomElement(using: &random)!
      way = random.happens(0.5) ? 1 : -1
    }

    mutating func turn(_ side: Side) { random = SeededRandom(state: random.next() ^ (side == .left ? 0x5EED : side == .right ? 0xF00D : 0xBEEF)) }

    /// As many metres as so many jumps take today.
    mutating func write(_ jumps: Int, on maker: inout Maker, hard: Double, easier: Double, isBumps: Bool, isFirst: Bool, hasSpot: Bool) {
      left += Double(jumps) * (31.8 - 2.9 * hard) * 0.9
      if hasSpot {
        way = -way
        left -= Self.add(.islands, count: 1, on: &maker, hard: hard, easier: easier, way: way, hasSpot: true, using: &random)
        last = .islands
        guard left > 45 else { return }
      }
      repeat {
        let phrase = next(isBumps: isBumps, isFirst: isFirst && maker.phrases.isEmpty)
        // Too little room for it: some of the plain road, or nothing.
        if left < 45, !maker.phrases.isEmpty {
          if left > 20 { left -= Self.add(.plain, count: 1, on: &maker, hard: hard, easier: easier, way: way, using: &random) }
          return
        }
        if phrase == theme { themes += 1 }
        // It comes back longer, and the other way around.
        way = -way
        // One less on an easy road.
        let more = (phrase == theme ? min(2, themes - 1) : 0) - (hard < 0.15 && Self.count(phrase) > 2 ? 1 : 0)
        left -= Self.add(phrase, count: Self.count(phrase) + more, on: &maker, hard: hard, easier: easier, way: way, using: &random)
        last = phrase
      } while left > 45
    }

    private mutating func next(isBumps: Bool, isFirst: Bool) -> Phrase {
      if isBumps { return last == .climb ? .drops : .climb }
      if isFirst { return theme }
      let isTense = last.tension == 2
      let pool = ([theme, theme, theme, answer, answer, .plain] + Phrase.written).filter { $0 != last && !(isTense && $0.tension == 2) }
      return pool.randomElement(using: &random)!
    }

    private static func count(_ phrase: Phrase) -> Int {
      switch phrase {
      case .plain: 2
      case .hops, .weave: 4
      case .limp, .leap, .islands: 1
      case .climb, .drops, .taper: 3
      case .narrow, .slope: 0
      }
    }

    /// Adds it, and says how many metres it took for a new car.
    private static func add(
      _ phrase: Phrase, count: Int, on maker: inout Maker, hard: Double, easier: Double, way: Double,
      hasSpot: Bool = false, using random: inout SeededRandom
    ) -> Double {
      var used = 0.0
      // The first tracks are a little kinder, since there is more to read.
      let (slack, wide, long) = (9 + easier + max(0, 1.2 - 4 * hard) - 7.1 * hard, 6 + easier - 3 * hard, 24 - 10 * hard)
      let heat = maker.isHot ? Feel.airTime(lift: Feel.heatLift) : 1
      // It stays on a line of its own, one jump closer to the middle of the road than the last one.
      let before = maker.platforms.last?.centre.x ?? 0
      let line = before - max(-3.5, min(3.5, before))
      /// `length` is nothing for the shortest that can be landed on and left again.
      func add(_ length: Double?, slack: Double, rise: Double = 0, x: Double = 0, width: Double) {
        // Shorter than this, a car that does not jump gets up by the front of the next one.
        let gap = max(7.6 + Feel.topSpeed * (max(0, -rise) / 20).squareRoot(), Feel.jumpLength(rise: rise) - slack)
        maker.phrases[maker.platforms.count] = phrase
        maker.add(length: length ?? slack + 2.5, gap: gap, rise: rise, x: line + x, width: width, isShort: length == nil)
        used += gap + (length ?? slack + 2.5)
      }
      // Pieces of a broken road are never quite level.
      func uneven() -> Double { .random(in: -0.8...0.7, using: &random) }
      switch phrase {
      case .plain, .narrow, .slope:
        for _ in 0..<count {
          add(long + .random(in: -2...2, using: &random), slack: slack, rise: .random(in: -1...0.8, using: &random), x: .random(in: -2...2, using: &random), width: wide)
        }
      case .hops:
        // Short and straight, with more room to jump than elsewhere, since they come so fast.
        for _ in 0..<count { add(nil, slack: max(5.5, slack - 1), rise: uneven() / 2, width: wide + 1.4) }
        add(long, slack: slack, width: wide + 1)
      case .limp:
        for _ in 0...count {
          add(34, slack: slack, rise: uneven(), x: way * 1.5, width: wide)
          add(nil, slack: max(5, slack - 0.5), x: -way * 0.5, width: wide + 0.8)
        }
      case .leap:
        add(38 + 4 * Double(count), slack: slack + 1, rise: uneven(), width: wide + 1)
        // Lower than this, the edge of the run-up hides it.
        add(long + 8, slack: slack + 0.5, rise: -2.4, width: wide + 1)
      case .weave:
        for step in 0..<count { add(long * 0.85, slack: slack + 0.5, rise: uneven(), x: (step.isMultiple(of: 2) ? way : -way) * (1.2 + 0.55 * min(1, 2 * hard)), width: wide + 0.3) }
      case .climb:
        for _ in 0..<count { add(long * 0.7, slack: slack, rise: 1.2, width: wide) }
        add(long + 2, slack: slack, rise: -1.2 * Double(count), width: wide + 1)
      case .drops:
        for step in 0..<count { add(long * 0.7, slack: slack + 0.7, rise: -1.2, x: way * Double(step) * 0.8, width: wide) }
      case .taper:
        let from = wide + 2
        let to = max(2.6, wide - 1.3)
        for step in 0...count { add(long * 0.9, slack: slack + 0.5, rise: uneven(), width: from + (to - from) * Double(step) / Double(count)) }
      case .islands:
        for _ in 0..<count {
          add(long, slack: slack, rise: uneven(), width: wide + 1.5)
          let start = maker.platforms.count
          let gap = Feel.jumpLength(rise: 0) - slack - 0.5
          let (z, top) = (maker.z, maker.top)
          // The two small ones say how long the one beside them is.
          let small = max(slack + 3, maker.ride.reach(rise: 0, fast: max(maker.fast, maker.ride.landing)) * heat - gap + 1)
          let across = max(2.8, wide - 1.8)
          for step in [0.0, 1.0] {
            // Room beside the car for what stands there.
            let more = hasSpot && step == 1 ? 2.0 : 0
            maker.platforms.append(
              Box(centre: [line + way * (2.9 + more / 2), top - 0.5, z + gap + step * (small + gap) + small / 2], size: [across + more, 1, small]))
            if more > 0 { maker.hasSpot = true }
            maker.phrases[maker.platforms.count - 1] = phrase
            maker.aside.insert(maker.platforms.count - 1)
          }
          let whole = 2 * small + gap
          maker.phrases[start + 2] = phrase
          maker.platforms.append(Box(centre: [line - way * 2.4, top - 0.5, z + gap + whole / 2], size: [max(3.2, wide - 1), 1, whole]))
          maker.z = z + gap + whole
          used += gap + 3 * gap / 3 + 2 * (slack + 3)
        }
        add(long, slack: slack, width: wide + 1.5)
      }
      return used
    }
  }
}
