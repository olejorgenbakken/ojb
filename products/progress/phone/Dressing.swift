import Foundation

/// What the body on the Recovery page is up to. A new one is made for each visit.
struct Company {
  private(set) var pose = Move.standing
  /// Stands still without clothes, so the muscles are seen.
  var isUp = false
  /// Chooses between clothes for the same weather.
  private var taste = Int.random(in: 0..<2)

  init(rested: Double) { change(rested: rested) }
  mutating func change(rested: Double, at date: Date = .now) {
    #if DEBUG
      // -pose "Waving", for a picture of that one.
      if let asked = UserDefaults.standard.string(forKey: "pose"),
        let one = Move.idle.first(where: { $0.name == asked })
      {
        pose = one
        return
      }
    #endif
    let isAwake = 9..<20 ~= Calendar.current.component(.hour, from: date)
    pose = .idle(rested: isAwake ? rested : 0, after: pose.name)
  }
  mutating func startOver(rested: Double) {
    self = Company(rested: rested, after: pose)
  }
  private init(rested: Double, after last: Move) {
    pose = last
    change(rested: rested)
  }

  func clothes(for outfit: Outfit, inSun: Bool) -> [Wear] {
    let all: [[Wear]] =
      switch outfit {
      case .bed: [[.pyjamaTrousers, .pyjamaShirt, .nightcap], [.pyjamaTrousers, .tee]]
      case .morning: [[.pyjamaTrousers, .pyjamaShirt], [.pyjamaTrousers, .tee]]
      case .office: [[.shirt, .tie, .trousers, .shoes], [.shirt, .trousers, .shoes]]
      case .gym: [[.shorts, .tank, .headband, .shoes], [.shorts, .tee, .shoes]]
      case .pool: [[.swimShorts, .sunglasses], [.swimShorts, .tee, .cap, .sunglasses]]
      case .rain: [[.trousers, .shoes, .raincoat, .rainHat]]
      case .cold:
        [[.trousers, .shoes, .sweater, .scarf, .beanie], [.trousers, .shoes, .sweater, .beanie]]
      case .mild: [[.trousers, .shoes, .sweater], [.trousers, .tee, .cap, .shoes]]
      case .hot:
        [[.shorts, .tee, .cap, .sunglasses, .shoes], [.shorts, .tank, .sunglasses, .shoes]]
      }
    return all[taste % all.count].filter { inSun || $0 != .sunglasses }
  }
}

extension Outfit {
  @MainActor init(at date: Date, _ resting: Resting?, _ here: Spot.Point?, _ log: Log) {
    #if DEBUG
      // -outfit cold, whatever the weather.
      if let asked = UserDefaults.standard.string(forKey: "outfit").flatMap(Outfit.init) {
        self = asked
        return
      }
    #endif
    self.init(
      hour: Calendar.current.component(.hour, from: date), isAtOffice: resting == .desk,
      near: here.flatMap { log.near($0)?.kind }, Outside.shared.climate,
      Season(at: date, latitude: here?.latitude))
  }
}
