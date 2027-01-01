import Foundation

/// Everything that was eaten and weighed, and the plan for it.
nonisolated struct Diary: Codable, Hashable, Sendable {
  struct Water: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var at: Date
    var ml: Int
  }
  var person = Person()
  var bites: [Bite] = []
  var water: [Water] = []
  var waterAmount: Int?
  var weighings: [Weighing] = []
  /// Those that were removed here and may still be in Health.
  var removedWeighings: [UUID]?
  /// Products that were scanned and foods that were typed in.
  var foods: [Edible] = []
  /// Meals that were saved.
  var dishes: [Dish] = []
  /// One's own serving sizes, by the food's id.
  var servings: [String: [Edible.Portion]] = [:]
  var favourites: [String] = []
  /// The plan as it was accepted. The shifts after it are what the app changed.
  var chosen: FoodPlan?
  var shifts: [Shift] = []
  /// The training goal the food follows. Nothing when it was chosen to do something else.
  var aim: Goal?
  /// Set while the weight is not followed. The plan then keeps it, whatever was chosen, and what
  /// was chosen comes back after.
  var isKept: Bool?
  /// Pregnant, breastfeeding, or an eating disorder now or before. Nothing until it is answered.
  /// It is kept apart from the file, as a backup may not hold it.
  var needsCare: Bool?
  /// The version of each bite that was logged on this device. The others may have come from Health.
  private(set) var own: [UUID: Date] = [:]
  /// When everything was deleted. Health still has it, and it is not taken from there again.
  private(set) var cleared: Date?
  static let day: TimeInterval = 86_400

  /// The plan that is followed now.
  var plan: FoodPlan? {
    guard let chosen else { return nil }
    let plan = shifts.last { !$0.isOff && $0.date >= chosen.since }?.to ?? chosen
    return isKept == true ? plan.kept : plan
  }

  /// Deletes everything.
  mutating func clear(at now: Date) {
    self = Self()
    cleared = now
  }
  /// Whether food is in use: there is a plan, or something was logged.
  var isBegun: Bool { chosen != nil || bites.contains { !$0.isGone } }
  var targets: Nutrients? { plan?.targets }

  // MARK: What was eaten

  mutating func log(_ bite: Bite) {
    if let at = bites.firstIndex(where: { $0.id == bite.id }) {
      guard bite.changed >= bites[at].changed else { return }
      bites.remove(at: at)
    }
    let at = bites.lastIndex { $0.at <= bite.at }.map { $0 + 1 } ?? 0
    bites.insert(bite, at: at)
  }
  /// Logs or changes what was eaten, on this device. What came from Health stays from there, also
  /// when it is changed here.
  mutating func put(_ new: [Bite], at now: Date) {
    let known = Set(bites.map(\.id)).subtracting(own.keys)
    for var bite in new {
      bite.changed = now
      log(bite)
      if !known.contains(bite.id) { own[bite.id] = now }
    }
    own = own.filter { $0.value > now - 60 * Self.day }
  }
  /// Only what was logged on this device, for what may not show anything from Health. The plan is
  /// left out too, as it is made from the weight and the person.
  var apart: Self {
    var apart = Self()
    apart.bites = bites.filter { own[$0.id] == $0.changed }
    (apart.foods, apart.dishes, apart.servings, apart.own) = (foods, dishes, servings, own)
    return apart
  }
  func eaten(on date: Date) -> [Bite] {
    bites.filter { !$0.isGone && Calendar.current.isDate($0.at, inSameDayAs: date) }
  }
  func total(on date: Date) -> Nutrients {
    eaten(on: date).reduce(Nutrients()) { $0 + $1.nutrients }
  }
  func water(on date: Date) -> [Water] {
    water.filter { Calendar.current.isDate($0.at, inSameDayAs: date) }
  }
  /// The days before today that seem to be written down whole. The others are unknown and are left
  /// out, never counted as little food. Two meals and half the energy that is needed: our judgement.
  /// `from` is the least energy such a day has, when it is not half of what is burned.
  func wholeDays(
    _ count: Int, before now: Date, from kcal: Double? = nil, _ calendar: Calendar = .current
  ) -> [(date: Date, eaten: Nutrients)] {
    let today = calendar.startOfDay(for: now)
    guard let early = calendar.date(byAdding: .day, value: -count, to: today) else { return [] }
    // Today begins at one where the clock skips midnight, and the first day does not.
    let first = calendar.startOfDay(for: early)
    let least = kcal ?? (plan?.burned).map { Double($0) / 2 } ?? 1000
    let days = Dictionary(
      grouping: bites.filter { !$0.isGone && $0.at >= first && $0.at < today }
    ) { calendar.startOfDay(for: $0.at) }
    return days.compactMap { date, bites in
      let total = bites.reduce(Nutrients()) { $0 + $1.nutrients }
      // Water or another drink without energy is not a meal.
      let meals = Serving.all(bites.filter { $0.nutrients.kcal > 0 })
      return total.kcal >= least && meals.count >= 2 ? (date, total) : nil
    }.sorted { $0.date < $1.date }
  }
  /// Whether some food on an earlier day is probably not written down. It is not said to somebody
  /// who figures can do harm, or to somebody who is not known to be an adult.
  func isPartial(_ day: Date, before now: Date, _ calendar: Calendar = .current) -> Bool {
    let (day, today) = (calendar.startOfDay(for: day), calendar.startOfDay(for: now))
    guard needsCare != true, person.isAdult(at: now), day < today,
      bites.contains(where: {
        !$0.isGone && $0.nutrients.kcal > 0 && calendar.isDate($0.at, inSameDayAs: day)
      }), let next = calendar.date(byAdding: .day, value: 1, to: day)
    else { return false }
    return wholeDays(1, before: next, calendar).isEmpty
  }
  /// A usual day in the last week. Four whole days are the least that say it.
  func average(at now: Date) -> Nutrients? {
    let days = wholeDays(7, before: now)
    return days.count < 4
      ? nil : days.reduce(Nutrients()) { $0 + $1.eaten } * (1 / Double(days.count))
  }

  // MARK: What to eat

  /// What is left of the day, and less than nothing when it is passed.
  func left(at now: Date) -> Nutrients? {
    guard let targets else { return nil }
    let eaten = total(on: now)
    return Nutrients(
      kcal: targets.kcal - eaten.kcal, protein: targets.protein - eaten.protein,
      carbs: targets.carbs - eaten.carbs, fat: targets.fat - eaten.fat,
      fibre: (targets.fibre ?? 0) - (eaten.fibre ?? 0))
  }
  /// The meals that are usual at this hour, as they were last. What fits the rest of the day comes
  /// first. How much each part counts is our own judgement.
  func usual(at now: Date, _ count: Int = 3) -> [Serving] {
    let left = left(at: now)
    let just = Set(
      eaten(on: now).filter { $0.approximate == nil && now.timeIntervalSince($0.at) < 4 * 3600 }
        .map(\.food.id))
    let old = Serving.all(
      bites.filter { !$0.isGone && $0.approximate == nil && $0.at > now - 42 * Self.day }
    ).filter {
      !Calendar.current.isDate($0.at, inSameDayAs: now)
    }
    var found: [Set<String>: (score: Double, plate: Serving)] = [:]
    for plate in old {
      let apart = abs(Self.hour(plate.at) - Self.hour(now))
      let hours = min(apart, 24 - apart)
      guard hours <= 2.5, plate.foods.isDisjoint(with: just) else { continue }
      let score = exp(-now.timeIntervalSince(plate.at) / Self.day / 14) * (1 - hours / 4)
      found[plate.foods] = ((found[plate.foods]?.score ?? 0) + score, plate)
    }
    func worth(_ one: (score: Double, plate: Serving)) -> Double {
      guard let left else { return one.score }
      let isTooMuch = one.plate.nutrients.kcal > max(0, left.kcal) + 100
      let share = left.protein > 0 ? min(1, one.plate.nutrients.protein / left.protein) : 0
      return one.score * (isTooMuch ? 0.4 : 1) * (1 + share)
    }
    return found.values.sorted { (worth($0), $0.plate.at) > (worth($1), $1.plate.at) }
      .prefix(count).map(\.plate)
  }
  private static func hour(_ date: Date) -> Double {
    let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
    return Double(parts.hour ?? 0) + Double(parts.minute ?? 0) / 60
  }
  /// How much of a food was eaten last.
  func grams(of food: Edible) -> Double {
    bites.last { $0.food.id == food.id && !$0.isGone }?.grams
      ?? servings[food.id]?.first?.grams ?? food.helping
  }
  /// The foods that give most of the protein that is left, without passing the energy that is left.
  /// Those that are eaten already come before the others.
  func protein(from others: [Edible], at now: Date, _ count: Int = 3) -> [Bite] {
    guard let left = left(at: now), left.protein >= 15, left.kcal >= 80 else { return [] }
    let mine = bites.reversed().filter { !$0.isGone && $0.at > now - 42 * Self.day }.map(\.food)
    var seen: Set<String> = []
    func good(_ foods: [Edible]) -> [Bite] {
      foods.filter { food in
        food.per100.protein >= 8 && food.per100.protein * 4 >= food.per100.kcal * 0.35
          && seen.insert(food.id).inserted
      }
      .map { Bite($0, grams(of: $0), at: now) }
      .filter { $0.nutrients.protein >= 10 && $0.nutrients.kcal <= left.kcal + 50 }
      .sorted { $0.nutrients.protein > $1.nutrients.protein }
    }
    return Array((good(mine) + good(others)).prefix(count))
  }

  // MARK: Weight

  /// The weight without the noise of water and food: each weighing counts less the older it is.
  var trend: [Vital.Day] {
    var days: [Vital.Day] = []
    for one in weighings {
      guard let last = days.last else {
        days.append(.init(date: one.at, value: one.kg))
        continue
      }
      let share = 1 - exp(-one.at.timeIntervalSince(last.date) / Self.day / 7)
      days.append(.init(date: one.at, value: last.value + share * (one.kg - last.value)))
    }
    return days
  }
  /// The trend in pieces. Nothing is known of a time without a weighing for 14 days, our own
  /// judgement, so no line goes through it.
  static func pieces(_ trend: [Vital.Day]) -> [[Vital.Day]] {
    trend.reduce(into: []) { pieces, one in
      if let last = pieces.last?.last, one.date.timeIntervalSince(last.date) <= 14 * day {
        pieces[pieces.count - 1].append(one)
      } else {
        pieces.append([one])
      }
    }
  }
  var kg: Double? { trend.last?.value }
  /// Kilos a day, as the straight line that fits best. Four weighings over ten days are the least.
  func slope(from: Date, to: Date) -> (perDay: Double, error: Double)? {
    let all = weighings.filter { $0.at >= from && $0.at <= to }
    guard all.count >= 4, let first = all.first?.at, let last = all.last?.at,
      last.timeIntervalSince(first) >= 10 * Self.day
    else { return nil }
    let days = all.map { $0.at.timeIntervalSince(first) / Self.day }
    let x = days.reduce(0, +) / Double(all.count)
    let y = all.reduce(0) { $0 + $1.kg } / Double(all.count)
    var (up, down) = (0.0, 0.0)
    for (day, one) in zip(days, all) {
      up += (day - x) * (one.kg - y)
      down += (day - x) * (day - x)
    }
    let left = zip(days, all).reduce(0) { sum, one in
      let off = one.1.kg - y - (one.0 - x) * up / down
      return sum + off * off
    }
    // Few weighings can lie on a line by chance, so 0.6 kg of water and food counts as four more.
    let noise = (left + 4 * 0.6 * 0.6) / Double(all.count + 2)
    return (up / down, (noise / down).squareRoot())
  }
  /// Kilos a week, over the last four weeks.
  func pace(at now: Date) -> Double? {
    slope(from: now - 28 * Self.day, to: now).map { $0.perDay * 7 }
  }
  struct Balance: Hashable, Sendable {
    var eaten: Int, burned: Int
    /// Kilos a week.
    var pace: Double
    /// Each is an estimate until it is known.
    var isEatenKnown: Bool, isBurnedKnown: Bool, isPaceMeasured: Bool
  }
  /// What was eaten and burned on a usual day, and what the weight did. The pace is measured over four
  /// weeks when there is a weighing in the last one, and until then it follows from the food. Nothing
  /// with fewer than four whole days, or when food is probably not written down.
  func balance(_ activity: Person.Activity, at now: Date) -> Balance? {
    guard needsCare != true, person.isAdult(at: now), let plan,
      burned(activity, at: now)?.isShort != true
    else { return nil }
    let isRecent = weighings.contains { $0.at <= now && $0.at >= now - 7 * Self.day }
    let measured = isRecent ? pace(at: now) : nil
    // The same time for both, so that they fit together.
    let count = measured == nil ? 7 : 28
    let days = wholeDays(count, before: now)
    guard days.count >= 4 else { return nil }
    let eaten = days.reduce(0) { $0 + $1.eaten.kcal } / Double(days.count)
    return Balance(
      eaten: Int(eaten.rounded()), burned: plan.burned,
      pace: measured ?? (eaten - Double(plan.burned)) * 7 / FoodPlan.perKg,
      // Two of three days, as for what is burned. Our own judgement.
      isEatenKnown: days.count * 3 >= count * 2, isBurnedKnown: plan.isLearned, isPaceMeasured: measured != nil)
  }
  /// When the goal is reached.
  enum Arrival: Hashable, Sendable {
    /// Too little is known, or it is too far away.
    case early
    case between(Date, Date)
  }
  /// When the goal is reached if it goes on as it does. Nothing without a goal. It takes three weeks
  /// with the plan, six weighings over two weeks and one in the last, and a weight that moves
  /// towards the goal beyond chance. All of these are our own judgement.
  func arrival(at now: Date) -> Arrival? {
    guard needsCare != true, let chosen, let plan, let goal = plan.goal, let kg else { return nil }
    // Most of what the first week does is water.
    let from = max(now - 28 * Self.day, chosen.since + 7 * Self.day)
    let recent = weighings.filter { $0.at >= from && $0.at <= now }
    guard now.timeIntervalSince(chosen.since) >= 21 * Self.day, recent.count >= 6,
      let first = recent.first?.at, let last = recent.last?.at,
      last.timeIntervalSince(first) >= 14 * Self.day, now.timeIntervalSince(last) <= 7 * Self.day,
      let slope = slope(from: from, to: now)
    else { return .early }
    let left = goal - kg
    // Towards the goal is more than nothing, whichever way that is.
    let speed = left < 0 ? -slope.perDay : slope.perDay
    let chance = 2 * slope.error
    guard left != 0, speed > chance else { return .early }
    let (soon, late) = (abs(left) / (speed + chance), abs(left) / (speed - chance))
    guard late <= 182, late - soon <= 56 else { return .early }
    return .between(now + soon * Self.day, now + late * Self.day)
  }
  mutating func weigh(_ weighing: Weighing) {
    weighings.removeAll { $0.id == weighing.id }
    removedWeighings?.removeAll { $0 == weighing.id }
    weighings.append(weighing)
    weighings.sort { $0.at < $1.at }
  }
  mutating func unweigh(_ weighing: Weighing) {
    weighings.removeAll { $0.id == weighing.id }
    removedWeighings = (removedWeighings ?? []).filter { $0 != weighing.id } + [weighing.id]
  }
  /// The weighing nearest in time, when it is near enough to compare with and far from `kg`.
  func farFrom(_ kg: Double, _ weighing: Weighing) -> Weighing? {
    let others = weighings.filter {
      $0.id != weighing.id && abs($0.at.timeIntervalSince(weighing.at)) <= 14 * Self.day
    }
    let near = others.min {
      abs($0.at.timeIntervalSince(weighing.at)) < abs($1.at.timeIntervalSince(weighing.at))
    }
    return near.flatMap { abs($0.kg - kg) > $0.kg * 0.05 ? $0 : nil }
  }
  /// What Health has from a date takes the place of what it had.
  mutating func read(_ others: [Weighing], from: Date) {
    let own = weighings.filter { !$0.isFromHealth || $0.at < from }
    let known = Set(own.map(\.id) + (removedWeighings ?? []))
    weighings = (own + others.filter { !known.contains($0.id) && isNew($0.at) }).sorted {
      $0.at < $1.at
    }
  }

  /// What goes in the files. What was read from Health is left out and read again.
  var kept: Self {
    var kept = self
    kept.weighings.removeAll(where: \.isFromHealth)
    kept.person = person.kept
    kept.needsCare = nil
    return kept
  }
  /// The person, the weight, and the plan made from them, and nothing of what was eaten. A backup
  /// takes a file to iCloud, where Apple does not allow health information, so they have their own.
  var body: Self {
    get {
      var body = Self()
      body.takeBody(from: self)
      return body
    }
    set { takeBody(from: newValue) }
  }
  private mutating func takeBody(from other: Self) {
    (person, weighings) = (other.person, other.weighings)
    removedWeighings = other.removedWeighings
    (chosen, shifts, aim, isKept) = (other.chosen, other.shifts, other.aim, other.isKept)
  }

  // MARK: Two devices

  /// Joins what another device has eaten. The one changed last wins.
  /// Only what is newer, as the same version comes back without all that is known of the food.
  mutating func merge(_ other: [Bite]) {
    let had = Dictionary(bites.map { ($0.id, $0.changed) }) { max($0, $1) }
    for bite in other where bite.changed > had[bite.id] ?? .distantPast && isNew(bite.changed) {
      log(bite)
    }
  }
  private func isNew(_ date: Date) -> Bool { cleared.map { date > $0 } ?? true }
}

nonisolated extension Diary {
  /// What an older version did not write is empty.
  init(from decoder: any Decoder) throws {
    let all = try decoder.container(keyedBy: CodingKeys.self)
    func read<T: Decodable>(_ key: CodingKeys, _ none: T) throws -> T {
      try all.decodeIfPresent(T.self, forKey: key) ?? none
    }
    self.init(
      person: try read(.person, Person()), bites: try read(.bites, []),
      water: try read(.water, []),
      waterAmount: try all.decodeIfPresent(Int.self, forKey: .waterAmount),
      weighings: try read(.weighings, []),
      removedWeighings: try all.decodeIfPresent([UUID].self, forKey: .removedWeighings),
      foods: try read(.foods, []),
      dishes: try read(.dishes, []), servings: try read(.servings, [:]),
      favourites: try read(.favourites, []),
      chosen: try all.decodeIfPresent(FoodPlan.self, forKey: .chosen),
      shifts: try read(.shifts, []), aim: try all.decodeIfPresent(Goal.self, forKey: .aim),
      own: try read(.own, [:]),
      cleared: try all.decodeIfPresent(Date.self, forKey: .cleared))
  }
}
