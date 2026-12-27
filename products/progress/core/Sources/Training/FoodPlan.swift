import Foundation

/// What the need for energy is calculated from.
nonisolated struct Person: Codable, Hashable, Sendable {
  enum Sex: String, Codable, CaseIterable, Sendable { case female, male }
  /// As the National Academies divide it.
  enum Activity: Int, Codable, CaseIterable, Sendable { case inactive, low, active, very }
  /// Nothing gives the middle of the two formulas.
  var sex: Sex?
  var birth: Date?
  /// In cm.
  var height: Double?
  /// Only when it was chosen. Otherwise steps and training decide.
  var activity: Activity?

  func age(at now: Date) -> Int? {
    birth.flatMap { Calendar.current.dateComponents([.year], from: $0, to: now).year }
  }
  /// The formulas and the limits are for adults.
  func isAdult(at now: Date) -> Bool { age(at: now).map { $0 >= 18 } ?? false }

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
  /// The weight at a body mass index.
  func kg(index: Double) -> Double? { height.map { index * $0 * $0 / 10_000 } }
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

  /// The energy in a kilo of body weight (10.1038/sj.ijo.0803720).
  static let perKg = 7700.0
  /// How much the weight should move in a week.
  var pace: Double { Double(kcal - burned) * 7 / Self.perKg }

  /// Whether a day went as planned: near enough on energy, and nearly all of the protein. How near
  /// is our own judgement.
  func isMet(by eaten: Nutrients) -> Bool {
    abs(eaten.kcal - Double(kcal)) <= Double(kcal) * 0.1 && eaten.protein >= Double(protein) * 0.9
  }

  var targets: Nutrients {
    Nutrients(
      kcal: Double(kcal), protein: Double(protein), carbs: Double(carbs), fat: Double(fat),
      fibre: Double(fibre))
  }

  /// - Protein: 1.6 g for each kg gives most of what it can for muscle
  ///   (10.1136/bjsports-2017-097608), and more keeps muscle when losing weight
  ///   (10.1016/j.ajcnut.2026.101542).
  /// - Fat: 30 % of the energy, inside the Nordic range of 25 to 40 (10.6027/nord2023-003).
  /// - Fibre: 25 g for women and 35 g for men (10.6027/nord2023-003).
  /// - Carbohydrate: what is left. It has no clear effect on muscle (10.1007/s40279-025-02341-z).
  init(
    _ course: Course, goal: Double?, kcal: Double, burned: Double, isLearned: Bool, kg: Double,
    person: Person, since: Date
  ) {
    (self.course, self.goal, self.isLearned, self.since) = (course, goal, isLearned, since)
    self.kcal = Int((kcal / 10).rounded()) * 10
    self.burned = Int((burned / 10).rounded()) * 10
    // Weight over a body mass index of 30 is left out, as fat needs little protein. Our judgement.
    let counted = min(kg, person.kg(index: 30) ?? kg)
    protein = Int((counted * (course == .lose ? 2 : 1.6) / 5).rounded()) * 5
    (fat, carbs) = Self.rest(of: kcal, protein)
    fibre = person.sex == .male ? 35 : person.sex == .female ? 25 : 30
  }
  private static func rest(of kcal: Double, _ protein: Int) -> (fat: Int, carbs: Int) {
    let fat = Int((kcal * 0.3 / 9).rounded())
    return (fat, max(0, Int(((kcal - Double(protein * 4 + fat * 9)) / 4).rounded())))
  }
  /// The same plan with as much food as is used, for one who does not follow the weight.
  var kept: FoodPlan {
    guard course != .keep else { return self }
    var new = self
    (new.course, new.goal, new.kcal) = (.keep, nil, burned)
    if course == .lose { new.protein = Int((Double(protein) * 0.8 / 5).rounded()) * 5 }
    (new.fat, new.carbs) = Self.rest(of: Double(burned), new.protein)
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
  }
  var id = UUID()
  var date: Date, from: FoodPlan, to: FoodPlan, reason: Reason
  var isOff = false
  var changed: Date
}
