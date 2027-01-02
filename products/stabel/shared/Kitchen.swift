import SwiftUI

/// What has been eaten and weighed, kept in a file on the device, and the foods there are.
@Observable final class Kitchen {
  static let shared = Kitchen()
  private(set) var diary = Diary()
  /// Why something was not read or saved, for the page to say.
  var problem: String?
  private(set) var table: [Edible] = []
  /// The year of the food table, as its licence wants it said.
  private(set) var year = 2026
  /// Read from Health each time, and never kept.
  private(set) var body = Health.Body()
  /// What goes together with strength, learned again after each session.
  private(set) var patterns = Findings()
  /// What each food is, for its icon and for the search.
  private(set) var kinds = FoodKinds()
  /// What was kept has been read, so a plan that is missing is missing.
  private(set) var isOpen = false
  /// The food files exist but cannot be opened yet, such as before the first unlock after a restart.
  private(set) var isUnread = false
  /// A corrupt saved answer needs to be given again before using food-plan advice.
  private(set) var careNeedsAnswer = false
  /// Kilos can do harm to somebody with an eating disorder, and an answer that was lost may be yes.
  var hidesWeight: Bool { careNeedsAnswer || diary.needsCare == true }
  var plan: FoodPlan? {
    guard !isUnread, !careNeedsAnswer,
      !(diary.needsCare == true && diary.plan?.course == .lose)
    else { return nil }
    return diary.plan
  }
  var targets: Nutrients? { plan?.targets }
  func remaining(at date: Date) -> Nutrients? {
    guard plan != nil else { return nil }
    return diary.left(at: date)
  }
  /// What has to be looked at first. Weight is left out when it is not part of the app.
  func signs(at date: Date) -> [Diary.Sign] {
    guard !isUnread, !careNeedsAnswer else { return [] }
    return diary.signs(at: date).filter { $0 == .little ? Shown.food.isOn : Shown.weight.isOn }
  }
  func arrival(at date: Date) -> Diary.Arrival? {
    guard plan != nil else { return nil }
    return diary.arrival(at: date)
  }
  private var starters: [Edible] = []
  private var known: [String: Edible] = [:]
  private let files = FoodFiles.own
  private var reading: Task<Void, Never>?
  private var storageProblem: String?
  /// The last thing that was sent to Health about the weight, so that they arrive in order.
  private var sending: Task<Void, Never>?
  /// A plan made from only some of the weighings would be wrong, so none is corrected before this.
  private(set) var isWeightRead = false

  init() {
    #if DEBUG
      // The first launch again, with what is kept left alone.
      if UserDefaults.standard.bool(forKey: "new") {
        isUnsaved = true
        return
      }
    #endif
    isUnread = true
    load()
    guard isUnread else { return }
    reading = Task { [weak self] in
      while self?.isUnread == true {
        try? await Task.sleep(for: .seconds(1))
        self?.read()
      }
    }
  }
  private func load() {
    do {
      let loaded = try files.read()
      diary = loaded.diary
      careNeedsAnswer = loaded.careNeedsAnswer
      isUnread = false
      #if os(iOS)
        Journal.shared.note(diary)
      #endif
      if problem == storageProblem { problem = nil }
      storageProblem = nil
      if let error = loaded.problem {
        problem =
          "Some food data could not be read and was deleted. \(error.localizedDescription)"
        storageProblem = problem
      }
    } catch {
      problem =
        "Food could not be read. Retrying. \(error.localizedDescription)"
      storageProblem = problem
    }
  }
  /// Tries again to read files that were unavailable, without moving or replacing them.
  func read() {
    #if DEBUG
      guard !isPretending else { return }
    #endif
    guard isUnread else { return }
    load()
  }
  func whenRead() async {
    if isUnread { await reading?.value }
  }
  @discardableResult private func save(isRead: Bool = false) -> Bool {
    #if DEBUG
      if isPretending || isUnsaved { return true }
    #endif
    guard !isUnread else {
      diary = Diary()
      problem = storageProblem
      return false
    }
    do {
      try files.write(diary)
      #if os(iOS)
        Journal.shared.note(diary, isRead: isRead)
      #endif
      return true
    } catch {
      problem = "The last change was not saved. \(error.localizedDescription)"
      return false
    }
  }

  #if os(iOS)
    /// A weighing changes the food plan, which needs all of them.
    func canUndo(_ deed: Deed) -> Bool {
      let isWeight = deed.turns.contains { if case .weight = $0 { true } else { false } }
      return !isUnread && (isWeightRead || !isWeight) && diary.canUndo(deed)
    }
    /// Takes back something from Log, or does it again.
    func undo(_ deed: Deed) {
      guard canUndo(deed) else { return }
      let before = diary
      diary.undo(deed, at: .now)
      var weighed: [UUID] = []
      for case .weight(_, let was, let now) in deed.turns {
        // Losing or gaining is followed on the scale, so without a weight the plan keeps it.
        if diary.weighings.isEmpty {
          diary.isKept = true
        } else if let one = was ?? now {
          if Shown.weight.isOn { diary.isKept = false }
          rework(from: one, by: was.flatMap { was in now.map { was.kg - $0.kg } })
        }
        weighed += [was?.id].compactMap(\.self)
      }
      guard save() else {
        diary = before
        return
      }
      // As it is now, since Health keeps the one that was changed last.
      for one in diary.weighings where weighed.contains(one.id) { change(one) }
      if diary.removedWeighings?.isEmpty == false {
        send("Weight was not removed from Apple Health.") { try await self.removeWeights() }
      }
      followWeight()
      review(Store.shared.log)
      Task { await share(asks: false) }
    }
    /// Deletes everything about food and weight. Health keeps what was saved there.
    func reset() -> Bool {
      guard !isUnread else { return false }
      guard Journal.shared.forget(food: true) else {
        problem = Journal.shared.problem
        return false
      }
      let before = diary
      diary.clear(at: .now)
      guard save() else {
        diary = before
        // One of the two files may have been written.
        try? files.write(before)
        Journal.shared.remember(nil, before)
        return false
      }
      #if DEBUG
        if isPretending || isUnsaved { return true }
      #endif
      UserDefaults.standard.removeObject(forKey: "foodLater")
      // Pictures of packs.
      URLCache.shared.removeAllCachedResponses()
      do {
        if problem == storageProblem { problem = nil }
        storageProblem = nil
        try files.removeCareAndUnread()
        careNeedsAnswer = false
      } catch {
        // The rest is deleted, so it is told as done with this beside it.
        problem = "Some old files were not deleted. \(error.localizedDescription)"
      }
      review(Store.shared.log)
      Task { await refresh() }
      return true
    }
  #endif

  // MARK: Eating

  /// What the watch is told. With food turned off it is empty, so nothing stays there.
  var left: FoodLeft? {
    guard isOpen, !isUnread, isReal else { return nil }
    let left = FoodLeft(
      diary, at: .now, calories: Shown.calories.isOn, nutrients: Shown.nutrients.isOn)
    return plan == nil ? left.withoutTargets() : left
  }
  /// The foods that give much protein, for one who has not eaten any here yet.
  var protein: [Bite] { diary.protein(from: starters, at: .now) }
  /// Single foods that are likely now.
  /// A copy of a food that was logged before may lack this.
  func outer(_ id: String) -> Edible.Outer? { known[id]?.outer }
  func likely(_ count: Int) -> [Edible] {
    var seen: Set<String> = []
    let mine = diary.usual(at: .now, 6).flatMap(\.bites).map(\.food)
    let old = diary.bites.reversed().filter { !$0.isGone }.map(\.food)
    return Array((mine + old + starters).filter { seen.insert($0.id).inserted }.prefix(count))
  }
  var favourites: [Edible] {
    let foods = diary.foods + table + diary.bites.reversed().map(\.food)
    let byID = Dictionary(foods.map { ($0.id, $0) }) { first, _ in first }
    return diary.favourites.compactMap { byID[$0] }
  }
  func again(at date: Date) -> [Again] { diary.again(at: date, favourites: favourites) }
  func favourite(_ food: Edible) {
    guard !isUnread else { return }
    guard !food.isPlainWater else {
      problem = "Water is logged under Water on the Food page."
      return
    }
    let before = diary
    if !diary.favourites.contains(food.id) { diary.favourites.append(food.id) }
    if !save() { diary = before }
  }
  func unfavourite(_ food: Edible) {
    guard !isUnread else { return }
    let before = diary
    diary.favourites.removeAll { $0 == food.id }
    if !save() { diary = before }
  }
  func chooseWaterAmount(_ ml: Int) {
    guard !isUnread, ml > 0 else { return }
    let before = diary
    diary.waterAmount = ml
    if !save() { diary = before }
  }
  @discardableResult func logWater(_ ml: Int, at: Date = .now) -> Diary.Water? {
    guard !isUnread, ml > 0 else { return nil }
    let before = diary
    let water = Diary.Water(at: at, ml: ml)
    diary.water.append(water)
    guard save() else {
      diary = before
      return nil
    }
    return water
  }
  func removeWater(_ id: UUID) {
    guard !isUnread else { return }
    let before = diary
    diary.water.removeAll { $0.id == id }
    if !save() { diary = before }
  }
  /// The ones that were kept, and the table.
  var foods: [Edible] {
    let kept = Set(diary.foods.map(\.id))
    return diary.foods + table.filter { !kept.contains($0.id) }
  }
  func find(_ text: String) -> [Edible] {
    foods.search(text, before: Set(diary.bites.map(\.food.id)), kinds)
  }
  /// The icon for what it is, or else what stands for food.
  func mark(_ food: Edible) -> Mark {
    kinds.kind(of: food).map { .food($0) } ?? .topic(.food)
  }
  /// A meal is shown as what there is most of in it.
  func mark(_ plate: Serving) -> Mark {
    plate.bites.sorted { $0.nutrients.kcal > $1.nutrients.kcal }.lazy
      .compactMap { self.kinds.kind(of: $0.food) }.first.map { .food($0) }
      ?? (plate.bites[0].approximate == nil ? .meal(Meals(at: plate.at)) : .topic(.food))
  }
  /// What a meal is called: what it was saved as, or else what is in it.
  func name(_ plate: Serving) -> String { diary.dish(plate)?.name ?? plate.name }
  @discardableResult func log(
    _ food: Edible, _ grams: Double, at date: Date = .now, approximate: Bite.Approximate? = nil
  ) -> Bite {
    var bite = Bite(food, grams, at: date)
    bite.approximate = approximate
    put([bite])
    return bite
  }
  func log(_ plate: Serving, at date: Date = .now) {
    put(plate.bites.map { Bite($0.food, $0.grams, at: date) })
  }
  @discardableResult func log(
    _ dish: Dish, share: Double = 1, at date: Date = .now, approximate: Bite.Approximate? = nil
  ) -> [Bite] {
    let bites = dish.served(share, at: date).map { bite in
      var bite = bite
      bite.approximate = approximate
      return bite
    }
    put(bites, for: dish.id)
    return bites
  }
  /// Changes what was logged, or takes it away or back.
  func put(_ bites: [Bite], for dish: UUID? = nil) {
    diary.put(bites, at: .now)
    if let dish { diary.remember(bites.map(\.id), for: dish) }
    save()
    Task { await share(asks: true) }
  }
  /// Takes it away on both devices. It is kept as gone, so it can come back.
  func remove(_ bites: [Bite]) {
    put(
      bites.map {
        var bite = $0
        bite.isGone = true
        return bite
      })
  }
  /// The foods with most of a nutrient, for one page.
  func rich(in nutrient: Nutrient) -> [Edible] {
    (diary.foods + table).rich(in: nutrient, before: Set(diary.bites.map(\.food.id)))
  }
  /// Keeps a product that was scanned or a food that was typed in.
  func keep(_ food: Edible) {
    var food = food
    food.kind = kinds.kind(of: food)?.id
    diary.foods.removeAll { $0.id == food.id }
    diary.foods.append(food)
    save()
  }
  /// Puts new figures in the place of a food's old ones, and in earlier meals when that is wanted.
  func correct(_ old: Edible, _ new: Edible, earlier: Bool) {
    var new = new
    new.kind = kinds.kind(of: new)?.id
    let bites = diary.correct(old.id, new)
    if earlier { put(bites) } else { save() }
  }
  /// Takes a food out of the search. What was eaten of it stays.
  func forget(_ food: Edible) {
    diary.foods.removeAll { $0.id == food.id }
    diary.servings[food.id] = nil
    diary.favourites.removeAll { $0 == food.id }
    save()
  }
  func set(_ portions: [Edible.Portion], for food: Edible) {
    diary.set(portions, for: food)
    save()
  }
  func save(_ dish: Dish) {
    diary.save(dish)
    save()
  }
  func remove(_ dish: Dish) {
    diary.dishes.removeAll { $0.id == dish.id }
    save()
  }

  // MARK: The plan

  func activity(_ log: Log, for diary: Diary? = nil) -> Person.Activity {
    let diary = diary ?? self.diary
    let from = Date.now - 28 * Diary.day
    let done = log.workouts.filter { $0.began > from }
    let weeks = done.first.map { max(1, $0.began.distance(to: .now) / Diary.day / 7) } ?? 1
    return diary.activity(
      steps: body.steps.average(28, at: .now),
      sessions: Int(
        (Double(done.count) / weeks + body.cardio.besides(log, at: .now).sessions).rounded()))
  }
  func follow(_ plan: FoodPlan, _ person: Person, kg: Double?) {
    guard !isUnread, !careNeedsAnswer else { return }
    diary.chosen = plan
    diary.person = person
    if let kg { diary.weigh(weighing(kg)) }
    diary.isKept = !Shown.weight.isOn
    diary.aim = nil
    diary.follow(Store.shared.log.aim.goal, at: .now)
    save()
  }
  /// The food plan another training goal would give, when it changes the food.
  func refitted(for goal: Goal, _ log: Log) -> FoodPlan? {
    guard !isUnread, !careNeedsAnswer else { return nil }
    return diary.refitted(for: goal, activity(log), training: training(log), at: .now)
  }
  func mayMove(at date: Date) -> Bool {
    !isUnread && !careNeedsAnswer && diary.mayMove(at: date)
  }
  /// The steps to go for in a day now.
  func stepGoal(at date: Date) -> Int? {
    guard mayMove(at: date) else { return nil }
    return diary.stepGoal(body.steps, at: date)
  }
  /// What to drink today, with the training that is done so far.
  func water(_ log: Log) -> Int? {
    guard !isUnread, !careNeedsAnswer else { return nil }
    let cardio = body.cardio.efforts.filter { Calendar.current.isDateInToday($0.at) }
      .reduce(0) { $0 + $1.minutes }
    let lifting = log.workouts.filter { Calendar.current.isDateInToday($0.began) }
      .reduce(0) { $0 + $1.seconds / 60 }
    return diary.person.water(
      trained: cardio + lifting, needsCare: diary.needsCare == true, at: .now)
  }
  /// The energy that goes to training in a day.
  func training(_ log: Log) -> Double {
    let others = body.cardio.besides(log, at: .now).energy
    return diary.kg.map { log.energy(kg: $0, at: .now) + others * $0 } ?? 0
  }
  /// The answer to what is asked before losing weight. A yes ends a plan for it at once, and hides
  /// calories until they are turned on again.
  func answer(needsCare: Bool, _ log: Log) {
    guard !isUnread else { return }
    #if DEBUG
      if isPretending || isUnsaved {
        applyCareAnswer(needsCare, using: log)
        careNeedsAnswer = false
        return
      }
    #endif
    do {
      try files.writeCare(needsCare)
    } catch {
      problem = "The answer was not saved. \(error.localizedDescription)"
      return
    }
    applyCareAnswer(needsCare, using: log)
    careNeedsAnswer = false
    if problem == storageProblem {
      problem = nil
      storageProblem = nil
    }
    save()
  }
  private func applyCareAnswer(_ needsCare: Bool, using log: Log) {
    if needsCare { Shown.calories.isOn = false }
    diary.answer(needsCare: needsCare, activity(log), training: training(log), at: .now)
  }
  func set(_ shift: Shift, isOff: Bool) {
    diary.set(shift, isOff: isOff, at: .now)
    save()
  }
  /// Lets the plan follow what has happened. The app does it itself, says it and can undo it.
  func review(_ log: Log) {
    guard !isUnread, !careNeedsAnswer else { return }
    let before = (diary.shifts, diary.aim)
    if Shown.food.isOn {
      diary.decide(
        activity(log), training: training(log), isWeaker: log.isEasy(at: .now),
        for: log.aim.goal, at: .now)
    }
    if (diary.shifts, diary.aim) != before { save() }
    patterns = Findings(log, diary, sleep: body.sleep, among: Findings.Factor.shown, at: .now)
  }

  // MARK: Weight

  /// One a day is enough, so a second one today corrects the first.
  func weighing(_ kg: Double) -> Weighing {
    let old = diary.weighings.last {
      !$0.isFromHealth && Calendar.current.isDateInToday($0.at)
    }
    return Weighing(id: old?.id ?? UUID(), at: .now, kg: kg)
  }
  func weigh(_ kg: Double) {
    guard !isUnread else { return }
    let new = weighing(kg)
    // A change to the plan earlier today may be from a figure that was wrong.
    let old = diary.weighings.first { $0.id == new.id }
    let since = max(diary.chosen?.since ?? .distantPast, diary.shifts.last?.date ?? .distantPast)
    let isAgain = old != nil && Calendar.current.isDateInToday(since)
    let wasKept = diary.isKept == true
    diary.weigh(new)
    followWeight()
    if isAgain || (wasKept && diary.isKept != true) {
      rework(from: old ?? new, by: old.map { new.kg - $0.kg })
    }
    save()
    send("Weight was not saved in Apple Health.") {
      guard Shown.weight.isOn, try await Health.mayWrite(.weight, asks: true) else { return }
      try await Health.write(new)
    }
  }
  /// A weighing was corrected or removed.
  struct Reweighed {
    var isGone: Bool
    /// The plan before it.
    var plan: FoodPlan?
  }
  /// Corrects an earlier weighing, or removes it when there is no figure. The food plan is worked
  /// out again.
  func reweigh(_ old: Weighing, _ kg: Double?) -> Reweighed? {
    guard !isUnread, isWeightRead, old.canChange, diary.weighings.contains(old) else { return nil }
    let was = Reweighed(isGone: kg == nil, plan: plan)
    if let kg {
      var new = old
      // It is typed in now, wherever it came from.
      (new.kg, new.changed, new.isFromHealth, new.isOurs) = (kg, .now, false, nil)
      diary.weigh(new)
      rework(from: old, by: kg - old.kg)
      change(new)
    } else {
      diary.unweigh(old)
      // Losing or gaining is followed on the scale, so without a weight the plan keeps it.
      if diary.weighings.isEmpty { diary.isKept = true } else { rework(from: old) }
      send("Weight was not removed from Apple Health.") { try await self.removeWeights() }
    }
    save()
    review(Store.shared.log)
    return was
  }
  private func change(_ weighing: Weighing) {
    send("Weight was not changed in Apple Health.") {
      guard try await self.mayChangeWeight([weighing.id]) else { return }
      try await Health.write(weighing)
    }
  }
  /// `kilos` is how much a figure was corrected by, and nothing when it was removed.
  private func rework(from weighing: Weighing, by kilos: Double? = nil) {
    guard isWeightRead, Shown.food.isOn, !careNeedsAnswer else { return }
    let log = Store.shared.log
    diary.correct(
      weighedAt: weighing.at, by: kilos, activity(log), training: training(log),
      isWeaker: log.isEasy(at: .now), at: .now)
  }
  /// Off while weight is not shown, and while there is none left.
  private func followWeight() {
    let isKept = !Shown.weight.isOn || (diary.isKept == true && diary.weighings.isEmpty)
    if (diary.isKept ?? false) != isKept {
      diary.isKept = isKept
      save()
    }
  }
  /// Removes from Health what was removed here. One that fails is tried again at the next reading.
  private func removeWeights() async throws {
    let gone = diary.removedWeighings ?? []
    guard !gone.isEmpty, try await mayChangeWeight(gone) else { return }
    for id in gone {
      try await Health.remove(id)
      // It may have come back while this waited.
      diary.removedWeighings?.removeAll { $0 == id }
    }
    save()
  }
  /// It never asks. Without leave it is only a problem when Health has one of them.
  private func mayChangeWeight(_ ids: [UUID]) async throws -> Bool {
    guard isReal, Shown.weight.isOn else { return false }
    if try await Health.mayWrite(.weight, asks: false) { return true }
    if try await Health.isAsked(.bodyMass),
      try await Health.weighings().0.contains(where: { ids.contains($0.id) })
    {
      throw Health.WeightError.notAllowed
    }
    return false
  }
  private func send(_ failed: String, _ work: @escaping () async throws -> Void) {
    let before = sending
    sending = Task {
      await before?.value
      await health(failed, work)
    }
  }

  // MARK: Apple Health

  /// Reads what has been allowed. It never asks.
  func refresh() async {
    guard !isUnread else { return }
    // A plan for another weight is only safe while the weight is followed.
    followWeight()
    guard isReal else {
      isWeightRead = true
      return
    }
    await health("Apple Health could not be read.") {
      if Shown.weight.isOn, try await Health.isAsked(.bodyMass) {
        let (weighings, from) = try await Health.weighings()
        diary.read(weighings, from: from)
        save()
        followWeight()
      }
      isWeightRead = true
      if Shown.food.isOn, try await Health.isPersonAsked() {
        diary.person.reread(try await Health.person())
        save()
      }
      body = try await Health.body()
    }
    if Shown.weight.isOn, diary.removedWeighings?.isEmpty == false {
      send("Weight was not removed from Apple Health.") { try await self.removeWeights() }
    }
    await share(asks: false)
  }
  /// Asks for one part of Health and reads it.
  func connect(_ part: Health.Part) async {
    guard isReal else { return }
    await health("Apple Health could not be opened.") { try await Health.ask(part) }
    await refresh()
  }
  /// Fills in what Health knows and leaves the rest.
  func facts(filling person: Person) async -> Person {
    guard !isUnread, isReal, Shown.food.isOn else { return person }
    var new = person
    await health("Apple Health could not be read.") {
      new.fill(from: try await Health.person())
    }
    return new
  }
  /// Sends what was eaten here to the other device through Health, and takes what it has.
  private func share(asks: Bool) async {
    guard !isUnread, isReal, Shown.food.isOn else { return }
    await health("What you ate was not saved in Apple Health.") {
      let writes = try await Health.mayWrite(.food, asks: asks)
      guard try await Health.isAsked(.food) else { return }
      let bites = writes ? diary.bites.filter { $0.at > .now - 30 * Diary.day } : []
      let result = try await Health.trade(bites)
      diary.merge(result.bites)
      diary.fill(from: known)
      guard save(isRead: true) else { return }
      if result.isIncomplete { throw Health.FoodError.incompleteReplacement }
    }
  }
  private func health(_ failed: String, _ work: () async throws -> Void) async {
    do {
      try await work()
    } catch is CancellationError {
    } catch {
      problem = "\(failed) \(error.localizedDescription)"
    }
  }
  private var isReal: Bool {
    #if DEBUG
      if isPretending { return false }
    #endif
    return Health.isThere
  }

  // MARK: The food table

  // A new name when what is read from the table changes, since an unchanged table is not sent again.
  nonisolated private static let copy = URL.cachesDirectory.appending(path: "table.json")
  func open() async {
    await whenRead()
    #if DEBUG
      if UserDefaults.standard.bool(forKey: "example") { pretend() }
    #endif
    if let list = Bundle.main.url(forResource: "kinds", withExtension: "json"),
      let all = try? FoodKinds(from: list)
    {
      kinds = all
    }
    await load(Self.copy)
    if table.isEmpty, let bundled = Bundle.main.url(forResource: "foods", withExtension: "json") {
      await load(bundled)
    }
    #if DEBUG
      if isPretending, diary.favourites.isEmpty,
        let food = table.first(where: { !$0.isPlainWater })
      {
        diary.favourites = [food.id]
      }
    #endif
    isOpen = true
    await refresh()
    #if os(iOS)
      await update()
    #endif
  }
  private func load(_ url: URL) async {
    guard let foods = await Self.read(url), !foods.isEmpty else { return }
    table = foods
    let byID = Dictionary(foods.map { ($0.id, $0) }) { first, _ in first }
    known = byID
    diary.fill(from: byID)
    // Cottage cheese, chicken, salmon, egg, tuna, quark, yoghurt, tofu, lentils.
    starters = [
      "01.028", "03.481", "04.342", "02.026", "04.108", "01.036", "01.334", "06.704", "06.105",
    ].compactMap { byID[$0] }
  }
  @concurrent private static func read(_ url: URL) async -> [Edible]? {
    try? JSONDecoder().decode([Edible].self, from: Data(contentsOf: url))
  }
  /// The table is made anew about once a year. Once a month the app asks whether it has changed,
  /// and only then is it fetched. When that fails, the one it has is used and it asks next time.
  private func update() async {
    let kept = UserDefaults.standard
    let hasCopy = FileManager.default.fileExists(atPath: Self.copy.path)
    if hasCopy { year = max(year, kept.integer(forKey: "tableYear")) }
    let asked = Date(timeIntervalSince1970: kept.double(forKey: "tableAsked"))
    guard !hasCopy || asked < .now - 30 * Diary.day else { return }
    guard let new = try? await Self.fetch(hasCopy ? kept.string(forKey: "tableTag") : nil, kinds)
    else {
      return
    }
    kept.set(Date.now.timeIntervalSince1970, forKey: "tableAsked")
    guard new.isNew else { return }
    kept.set(new.tag, forKey: "tableTag")
    kept.set(new.year, forKey: "tableYear")
    year = max(year, new.year)
    await load(Self.copy)
  }
  @concurrent private static func fetch(_ tag: String?, _ kinds: FoodKinds) async throws -> (
    isNew: Bool, tag: String?, year: Int
  ) {
    var request = URLRequest(url: FoodTable.url, cachePolicy: .reloadIgnoringLocalCacheData)
    // Only over Wi-Fi, and not in Low Data Mode.
    request.allowsExpensiveNetworkAccess = false
    request.allowsConstrainedNetworkAccess = false
    if let tag { request.setValue(tag, forHTTPHeaderField: "If-None-Match") }
    let (data, answer) = try await URLSession.shared.data(for: request)
    guard let answer = answer as? HTTPURLResponse else { throw URLError(.badServerResponse) }
    if answer.statusCode == 304 { return (false, tag, 0) }
    guard answer.statusCode == 200 else { throw URLError(.badServerResponse) }
    request.url = FoodTable.norwegian
    request.setValue(nil, forHTTPHeaderField: "If-None-Match")
    let (norwegian, _) = try await URLSession.shared.data(for: request)
    let foods = try FoodTable.read(data, norwegian: norwegian, kinds)
    // Half the table is more likely a mistake there than a new table.
    guard foods.count >= 1000 else { throw URLError(.cannotParseResponse) }
    try JSONEncoder().encode(foods).write(to: copy, options: .atomic)
    let year = answer.value(forHTTPHeaderField: "Last-Modified")?.split(separator: " ")
      .compactMap { Int($0) }.first { $0 > 2000 }
    return (true, answer.value(forHTTPHeaderField: "ETag"), year ?? 0)
  }

  #if DEBUG
    private var isPretending = false
    private var isUnsaved = false
    /// Shows food that was never eaten. It is never saved.
    private func pretend() {
      isPretending = true
      diary = .example(until: .now)
      diary.waterAmount = 250
      diary.water = [.init(at: .now, ml: 250)]
      diary.favourites = diary.bites.prefix(1).map(\.food.id)
      body = .example
    }
  #endif
}

extension Findings.Factor {
  /// Energy is counted for each kg, so it needs the weight too.
  static var shown: [Self] {
    allCases.filter {
      switch $0 {
      case .sleep: Shown.recovery.isOn
      // More of it over days or weeks did not make people stronger in most studies
      // (10.3390/nu14040856).
      case .carbs: false
      case .energy: Shown.calories.isOn && Shown.weight.isOn
      case .gap: Shown.food.isOn
      }
    }
  }
}
extension Meals {
  init(at date: Date) {
    self =
      switch Calendar.current.component(.hour, from: date) {
      case 4..<10: .breakfast
      case 10..<14: .lunch
      case 14..<17: .snack
      case 17..<20: .dinner
      default: .evening
      }
  }
}
