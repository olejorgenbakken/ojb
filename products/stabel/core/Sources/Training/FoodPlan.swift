import Foundation

/// What the need for energy is calculated from.
nonisolated struct Person: Codable, Hashable, Sendable {
  enum Sex: String, Codable, CaseIterable, Sendable { case female, male }
  /// As the National Academies divide it.
  enum Activity: Int, Codable, CaseIterable, Sendable { case inactive, low, active, very }
  /// What Health may know too.
  enum Fact: String, Codable, CodingKeyRepresentable, Sendable {
    case sex, birth, height
  }
  enum Origin: String, Codable, Sendable { case typed, health }
  /// Nothing gives the middle of the two formulas.
  var sex: Sex? { didSet { if sex != oldValue { origins[.sex] = .typed } } }
  var birth: Date? { didSet { if birth != oldValue { origins[.birth] = .typed } } }
  /// In cm.
  var height: Double? { didSet { if height != oldValue { origins[.height] = .typed } } }
  /// Only when it was chosen. Otherwise steps and training decide.
  var activity: Activity?
  /// Where each fact came from. Files from before this was kept do not say.
  private(set) var origins: [Fact: Origin] = [:]

  func age(at now: Date) -> Int? {
    birth.flatMap { Calendar.current.dateComponents([.year], from: $0, to: now).year }
  }
  /// The formulas and the limits are for adults.
  func isAdult(at now: Date) -> Bool { age(at: now).map { $0 >= 18 } ?? false }
  /// Old enough for the advice to be another.
  func isOlder(at now: Date) -> Bool { age(at: now).map { $0 >= 65 } ?? false }

  /// The energy used in a day: the equations of the National Academies, 2023, for adults.
  /// One person can be several hundred kcal away from it (10.1038/s41598-024-66767-7).
  func burns(_ kg: Double, _ activity: Activity, at now: Date) -> Double? {
    guard let height, let age = age(at: now).map({ Double(max(19, $0)) }) else { return nil }
    return ofSex { sex in
      switch (sex, activity) {
      case (.male, .inactive): 753.07 - 10.83 * age + 6.50 * height + 14.10 * kg
      case (.male, .low): 581.47 - 10.83 * age + 8.30 * height + 14.94 * kg
      case (.male, .active): 1004.82 - 10.83 * age + 6.52 * height + 15.91 * kg
      case (.male, .very): -517.88 - 10.83 * age + 15.61 * height + 19.11 * kg
      case (.female, .inactive): 584.90 - 7.01 * age + 5.72 * height + 11.71 * kg
      case (.female, .low): 575.77 - 7.01 * age + 6.60 * height + 12.14 * kg
      case (.female, .active): 710.25 - 7.01 * age + 6.54 * height + 12.34 * kg
      case (.female, .very): 511.83 - 7.01 * age + 9.07 * height + 12.56 * kg
      }
    }
  }
  /// The energy used at rest: Mifflin-St Jeor (10.1093/ajcn/51.2.241).
  func rests(_ kg: Double, at now: Date) -> Double? {
    guard let height, let age = age(at: now) else { return nil }
    return ofSex { 10 * kg + 6.25 * height - 5 * Double(age) + ($0 == .male ? 5 : -161) }
  }
  private func ofSex(_ value: (Sex) -> Double) -> Double {
    sex.map(value) ?? (value(.female) + value(.male)) / 2
  }
  /// What to drink in a day, in ml: four fifths of the water that is enough for most adults, as the
  /// rest is in the food (10.2903/j.efsa.2010.1459), and half a litre for each hour of training,
  /// which is our own judgement.
  /// How much is sweated differs much from one to another (10.1249/mss.0b013e31802ca597), so more
  /// than an extra litre is not advised without knowing it.
  func water(trained minutes: Double, needsCare: Bool, at now: Date) -> Int? {
    guard isAdult(at: now), !needsCare else { return nil }
    let extra = min(1000, max(0, minutes) / 60 * 500)
    return Int((((sex == .male ? 2000 : 1600) + extra) / 50).rounded()) * 50
  }
  /// The weight at a body mass index.
  func kg(index: Double) -> Double? { height.map { index * $0 * $0 / 10_000 } }
}

nonisolated extension Person {
  init(from decoder: any Decoder) throws {
    let all = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      sex: try all.decodeIfPresent(Sex.self, forKey: .sex),
      birth: try all.decodeIfPresent(Date.self, forKey: .birth),
      height: try all.decodeIfPresent(Double.self, forKey: .height),
      activity: try all.decodeIfPresent(Activity.self, forKey: .activity),
      origins: try all.decodeIfPresent([Fact: Origin].self, forKey: .origins) ?? [:])
  }
  /// The same facts are the same person, wherever they came from.
  static func == (a: Self, b: Self) -> Bool {
    a.sex == b.sex && a.birth == b.birth && a.height == b.height && a.activity == b.activity
  }
  func hash(into hasher: inout Hasher) {
    hasher.combine(sex)
    hasher.combine(birth)
    hasher.combine(height)
    hasher.combine(activity)
  }

  /// Takes what came from Health before as it is there now. What was typed in stays. A fact of
  /// unknown origin that is the same in Health is counted as read from there.
  mutating func reread(_ found: Person) { take(found, isFilling: false) }
  /// Takes all that Health knows. What was typed in and is the same there is still typed in.
  mutating func fill(from found: Person) { take(found, isFilling: true) }

  private mutating func take(_ found: Person, isFilling: Bool) {
    take(found.sex, .sex, \.sex, isFilling, ==)
    take(found.height, .height, \.height, isFilling, ==)
    // The date picker keeps a time of day too.
    take(found.birth, .birth, \.birth, isFilling) {
      Calendar.current.isDate($0, inSameDayAs: $1)
    }
  }
  private mutating func take<Value>(
    _ new: Value?, _ fact: Fact, _ path: WritableKeyPath<Self, Value?>, _ isFilling: Bool,
    _ isSame: (Value, Value) -> Bool
  ) {
    guard let new else { return }
    let isKnown = self[keyPath: path].map { isSame($0, new) } ?? false
    switch origins[fact] {
    case .health: break
    case .typed: guard isFilling, !isKnown else { return }
    case nil: guard isFilling || isKnown else { return }
    }
    self[keyPath: path] = new
    origins[fact] = .health
  }

  /// What goes in the file: what was read from Health is left out, but not that it came from there.
  var kept: Self {
    var kept = self
    if origins[.sex] == .health { kept.sex = nil }
    if origins[.birth] == .health { kept.birth = nil }
    if origins[.height] == .health { kept.height = nil }
    kept.origins = origins
    return kept
  }
  private var missing: [Fact] {
    [(Fact.sex, sex == nil), (.birth, birth == nil), (.height, height == nil)]
      .filter { $0.1 && origins[$0.0] == .health }.map(\.0)
  }
  /// Something that came from Health has not been read again.
  var isWaiting: Bool { !missing.isEmpty }
  /// Goes on without what is missing.
  mutating func settle() { for fact in missing { origins[fact] = nil } }
}

/// What the food is for, and what it comes to in a day.
nonisolated struct FoodPlan: Codable, Hashable, Sendable {
  enum Course: String, Codable, CaseIterable, Sendable { case lose, keep, gain }
  var course: Course
  /// The weight it goes towards.
  var goal: Double?
  var kcal: Int, protein: Int, carbs: Int, fat: Int, fibre: Int
  /// What it counts on being used in a day, and whether that was learned from what was eaten.
  var burned: Int, isLearned: Bool
  var since: Date
  /// What was chosen instead of what the app suggests. Nothing is as suggested.
  var wishes: Wishes?

  /// What someone wants of the plan. Each stays until it is changed, also when the energy changes.
  struct Wishes: Codable, Hashable, Sendable {
    enum Tempo: String, Codable, CaseIterable, Sendable { case slower, faster }
    /// How fast the weight should move. Nothing is what is suggested.
    var tempo: Tempo?
    /// Grams of protein for each kg that counts.
    var protein: Double?
    /// The part of the energy that comes from fat. Carbohydrate is what is left.
    var fat: Double?
    /// Grams.
    var fibre: Int?
    /// When the goal should be reached. It never changes the food, only what is said about it.
    var by: Date?
    var isEmpty: Bool { self == Self() }
    /// Whether what the energy is made of was chosen. Fat then has limits, as carbohydrate is what is left.
    var hasOwn: Bool { protein != nil || fat != nil }
  }
  /// What can be chosen, in grams. The limits are our own judgement, near those for people who
  /// lift (10.1186/s12970-017-0177-8) and the Nordic ones (10.6027/nord2023-003). A diet with next
  /// to no carbohydrate is not offered, as those who lift lost more fat-free mass on it
  /// (10.1080/10408398.2021.1890689).
  struct Room: Hashable, Sendable {
    var protein: ClosedRange<Int>, fat: ClosedRange<Int>
    static let fibre = 15...50
    /// `counted` is the weight that protein is counted for.
    init(kcal: Double, counted: Double, protein chosen: Int? = nil) {
      let leastFat = max(kcal * 0.2 / 9, counted * 0.6)
      let leastCarbs = 50.0
      let room = (kcal - leastFat * 9 - leastCarbs * 4) / 4
      let low = Int((counted * 0.8).rounded(.up))
      protein = low...max(low, Int(min(counted * 3, room)))
      let taken = Double(min(max(chosen ?? low, protein.lowerBound), protein.upperBound))
      let most = min(kcal * 0.6, kcal - taken * 4 - leastCarbs * 4) / 9
      let least = Int(leastFat.rounded(.up))
      fat = least...max(least, Int(most))
    }
  }
  /// The weight that protein is counted for. What is over a body mass index of 30 is left out, as
  /// fat needs little protein. Our own judgement.
  static func counted(_ kg: Double, _ person: Person) -> Double {
    min(kg, person.kg(index: 30) ?? kg)
  }

  /// The energy in a kilo of body weight. It fits people with more than about 30 kg of body fat, and
  /// is too high for lean ones (10.1038/sj.ijo.0803720). The app does not know the body fat.
  static let perKg = 7700.0
  /// How much the weight should move in a week.
  var pace: Double { Double(kcal - burned) * 7 / Self.perKg }

  var targets: Nutrients {
    Nutrients(
      kcal: Double(kcal), protein: Double(protein), carbs: Double(carbs), fat: Double(fat),
      fibre: Double(fibre))
  }

  /// - Protein: 1.6 g for each kg gives most of what it can for muscle
  ///   (10.1136/bjsports-2017-097608). When losing weight it is 2 g, as those who lift kept their
  ///   fat-free mass at about 1.9 g (10.1519/SSC.0000000000000888). That is exploratory, and for
  ///   others it is our own judgement, though more protein helps a little with overweight too
  ///   (10.1016/j.ajcnut.2026.101542).
  /// - Fat: 30 % of the energy, inside the Nordic range of 25 to 40 (10.6027/nord2023-003).
  /// - Fibre: 25 g for women and 35 g for men (10.6027/nord2023-003).
  /// - Carbohydrate: what is left. It has no clear effect on muscle (10.1007/s40279-025-02341-z).
  init(
    _ course: Course, goal: Double?, kcal: Double, burned: Double, isLearned: Bool, kg: Double,
    person: Person, since: Date, wishes: Wishes? = nil
  ) {
    (self.course, self.goal, self.isLearned, self.since) = (course, goal, isLearned, since)
    self.kcal = Int((kcal / 10).rounded()) * 10
    self.burned = Int((burned / 10).rounded()) * 10
    let counted = Self.counted(kg, person)
    let grams = counted * (wishes?.protein ?? (course == .lose ? 2 : 1.6))
    let room = Room(kcal: kcal, counted: counted)
    protein =
      wishes?.protein == nil
      ? Int((grams / 5).rounded()) * 5
      : min(max(Int(grams.rounded()), room.protein.lowerBound), room.protein.upperBound)
    (fat, carbs) = Self.rest(
      of: kcal, protein, fat: wishes?.fat,
      in: wishes?.hasOwn == true ? Room(kcal: kcal, counted: counted, protein: protein).fat : nil)
    fibre =
      wishes?.fibre.map { min(max($0, Room.fibre.lowerBound), Room.fibre.upperBound) }
      ?? (person.sex == .male ? 35 : person.sex == .female ? 25 : 30)
    self.wishes = wishes?.isEmpty == false ? wishes : nil
  }
  private static func rest(
    of kcal: Double, _ protein: Int, fat share: Double? = nil, in room: ClosedRange<Int>? = nil
  ) -> (fat: Int, carbs: Int) {
    var fat = Int((kcal * (share ?? 0.3) / 9).rounded())
    if let room { fat = min(max(fat, room.lowerBound), room.upperBound) }
    return (fat, max(0, Int(((kcal - Double(protein * 4 + fat * 9)) / 4).rounded())))
  }
  /// The same plan with as much food as is used, for one who does not follow the weight.
  var kept: FoodPlan {
    guard course != .keep else { return self }
    var new = self
    (new.course, new.goal, new.kcal) = (.keep, nil, burned)
    new.wishes?.by = nil
    if course == .lose, wishes?.protein == nil {
      new.protein = Int((Double(protein) * 0.8 / 5).rounded()) * 5
    }
    let kcal = Double(burned)
    let counted = Double(protein) / (wishes?.protein ?? (course == .lose ? 2 : 1.6))
    (new.fat, new.carbs) = Self.rest(
      of: kcal, new.protein, fat: wishes?.fat,
      in: wishes?.hasOwn == true
        ? Room(kcal: kcal, counted: counted, protein: new.protein).fat : nil)
    return new
  }
}

/// A change the app made to the food plan. It can be taken back.
nonisolated struct Shift: Codable, Hashable, Identifiable, Sendable {
  enum Reason: Codable, Hashable, Sendable {
    /// Kilos a week, as it went and as it was meant to.
    case pace(was: Double, wanted: Double)
    case reached(Double)
    /// Losing weight while most exercises get weaker.
    case weaker
    /// Losing weight much faster than planned, in kilos a week.
    case fast(Double)
    /// The plan was to lose weight, and the weight is under where underweight begins.
    case underweight
    /// The training got another goal.
    case goal(Goal)
    /// An earlier weighing was corrected.
    case corrected
  }
  var id = UUID()
  var date: Date, from: FoodPlan, to: FoodPlan, reason: Reason
  var isOff = false
  var changed: Date
}
