import HealthKit

/// Apple Health. It is where weight, steps and sleep come from, and how the phone and the watch
/// tell each other what was eaten.
enum Health {
  /// Each is asked for when it is first needed.
  enum Part { case facts, recovery, cardio, food, weight }
  struct Body {
    /// Hours a night.
    var sleep = Vital()
    /// When the nights began, in hours after six in the evening.
    var bed = Vital()
    /// Whole days only.
    var steps = Vital()
    var pulse = Vital()
    /// In ms. One way of measuring it, never two.
    var variation = Vital()
    var isRecoveryAsked = false
    var cardio = Cardio()
    var isCardioAsked = false
  }
  /// Off in a build that does not say why it needs Health, since asking there ends the app.
  static let isThere =
    HKHealthStore.isHealthDataAvailable()
    && Bundle.main.object(forInfoDictionaryKey: "NSHealthShareUsageDescription") != nil
    && Bundle.main.object(forInfoDictionaryKey: "NSHealthUpdateUsageDescription") != nil
  private static let store = HKHealthStore()
  private static let own = "ojb.stabel."
  /// The phone's own id is the first part of the watch apps' ids.
  private static func isOurs(_ id: String) -> Bool { (id + ".").hasPrefix(own) }
  private static let eaten: [(HKQuantityType, HKUnit, (Nutrients) -> Double?)] = [
    (HKQuantityType(.dietaryEnergyConsumed), .kilocalorie(), { $0.kcal }),
    (HKQuantityType(.dietaryProtein), .gram(), { $0.protein }),
    (HKQuantityType(.dietaryCarbohydrates), .gram(), { $0.carbs }),
    (HKQuantityType(.dietaryFatTotal), .gram(), { $0.fat }),
    (HKQuantityType(.dietaryFiber), .gram(), { $0.fibre }),
  ]
  /// What Health has a place for of the rest. It wants sodium and not salt.
  private static let more: [(HKQuantityType, Nutrient, Double)] = [
    (HKQuantityType(.dietaryFatSaturated), .saturated, 1),
    (HKQuantityType(.dietaryFatMonounsaturated), .mono, 1),
    (HKQuantityType(.dietaryFatPolyunsaturated), .poly, 1),
    (HKQuantityType(.dietaryCholesterol), .cholesterol, 1),
    (HKQuantityType(.dietarySugar), .sugars, 1),
    (HKQuantityType(.dietarySodium), .salt, 0.4),
    (HKQuantityType(.dietaryVitaminA), .a, 1), (HKQuantityType(.dietaryVitaminD), .d, 1),
    (HKQuantityType(.dietaryVitaminE), .e, 1), (HKQuantityType(.dietaryThiamin), .b1, 1),
    (HKQuantityType(.dietaryRiboflavin), .b2, 1), (HKQuantityType(.dietaryNiacin), .niacin, 1),
    (HKQuantityType(.dietaryVitaminB6), .b6, 1), (HKQuantityType(.dietaryFolate), .folate, 1),
    (HKQuantityType(.dietaryVitaminB12), .b12, 1), (HKQuantityType(.dietaryVitaminC), .c, 1),
    (HKQuantityType(.dietaryCalcium), .calcium, 1), (HKQuantityType(.dietaryIron), .iron, 1),
    (HKQuantityType(.dietaryZinc), .zinc, 1), (HKQuantityType(.dietaryCopper), .copper, 1),
    (HKQuantityType(.dietaryPhosphorus), .phosphorus, 1),
    (HKQuantityType(.dietaryPotassium), .potassium, 1),
    (HKQuantityType(.dietaryMagnesium), .magnesium, 1),
    (HKQuantityType(.dietaryIodine), .iodine, 1), (HKQuantityType(.dietarySelenium), .selenium, 1),
  ]
  private static let weight = HKQuantityType(.bodyMass)
  private static let fitness = HKQuantityType(.vo2Max)

  /// What is known about the person.
  private static let about: Set<HKObjectType> = [
    HKQuantityType(.height), HKCharacteristicType(.biologicalSex),
    HKCharacteristicType(.dateOfBirth),
  ]

  // MARK: Access

  private static func types(_ part: Part) -> (write: Set<HKSampleType>, read: Set<HKObjectType>) {
    switch part {
    case .facts:
      (
        [],
        // What is turned off is neither asked for nor read.
        // Only the food needs the height, the sex and the age.
        Set(Shown.weight.isOn ? [weight] : []).union([HKQuantityType(.stepCount)]).union(
          Shown.food.isOn ? about : [])
      )
    case .recovery:
      (
        [],
        [
          HKCategoryType(.sleepAnalysis), HKQuantityType(.restingHeartRate),
          HKQuantityType(.heartRateVariabilitySDNN), HKQuantityType(.heartRateVariabilityRMSSD),
        ]
      )
    case .cardio: ([], [HKObjectType.workoutType(), fitness])
    case .food: (Set(eaten.map(\.0) + more.map(\.0)), Set(eaten.map(\.0)))
    case .weight: ([weight], [weight])
    }
  }
  static func isAsked(_ part: Part) async throws -> Bool {
    let (write, read) = types(part)
    return try await store.statusForAuthorizationRequest(toShare: write, read: read) == .unnecessary
  }
  /// One kind alone, so that turning on more does not stop what was allowed before.
  static func isAsked(_ id: HKQuantityTypeIdentifier) async throws -> Bool {
    try await store.statusForAuthorizationRequest(toShare: [], read: [HKQuantityType(id)])
      == .unnecessary
  }
  static func ask(_ part: Part) async throws {
    let (write, read) = types(part)
    try await store.requestAuthorization(toShare: write, read: read)
  }
  static func mayWrite(_ part: Part, asks: Bool) async throws -> Bool {
    if asks, try await !isAsked(part) { try await ask(part) }
    // The vitamins and minerals can be left out without stopping the rest.
    let needed = part == .food ? Set(eaten.map(\.0)) : types(part).write
    return needed.allSatisfy(isAllowed)
  }
  private static func isAllowed(_ type: HKSampleType) -> Bool {
    store.authorizationStatus(for: type) == .sharingAuthorized
  }

  // MARK: The person

  static func isPersonAsked() async throws -> Bool {
    try await store.statusForAuthorizationRequest(toShare: [], read: about) == .unnecessary
  }
  static func person() async throws -> Person {
    var person = Person()
    person.sex =
      switch try? store.biologicalSex().biologicalSex {
      case .female: .female
      case .male: .male
      default: nil
      }
    person.birth = try? store.dateOfBirthComponents().date
    let height = try await HKSampleQueryDescriptor(
      predicates: [.quantitySample(type: HKQuantityType(.height))],
      sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1
    ).result(for: store).first
    person.height = height?.quantity.doubleValue(for: .meterUnit(with: .centi)).rounded()
    return person
  }
  /// The weighings of the last year, and the date they are complete from. He may have allowed
  /// only the newest, and then the older ones are unknown and not removed.
  static func weighings() async throws -> ([Weighing], from: Date) {
    var from = Date.now - 365 * Diary.day
    if let first = try await store.earliestAuthorizedSampleDate(for: [weight])[weight] {
      from = max(from, first)
    }
    let samples = try await HKSampleQueryDescriptor(
      predicates: [
        .quantitySample(
          type: weight, predicate: HKQuery.predicateForSamples(withStart: from, end: nil))
      ], sortDescriptors: [SortDescriptor(\.endDate)]
    ).result(for: store)
    return (
      samples.map {
        Weighing(
          id: id(of: $0) ?? $0.uuid, at: $0.endDate,
          kg: $0.quantity.doubleValue(for: .gramUnit(with: .kilo)), isFromHealth: true)
      }, from
    )
  }
  static func write(_ weighing: Weighing) async throws {
    try await store.save(
      HKQuantitySample(
        type: weight, quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: weighing.kg),
        start: weighing.at, end: weighing.at, metadata: mark(weighing.id, changed: weighing.at)))
  }

  // MARK: The body

  static func body() async throws -> Body {
    var body = Body()
    if try await isAsked(.stepCount) {
      body.steps = try await days(.stepCount, .cumulativeSum, .count()) { $0.sumQuantity() }
    }
    body.isCardioAsked = try await isAsked(.cardio)
    if body.isCardioAsked { body.cardio = try await cardio() }
    guard Shown.recovery.isOn else { return body }
    body.isRecoveryAsked = try await isAsked(.recovery)
    guard body.isRecoveryAsked else { return body }
    (body.sleep, body.bed) = try await sleep()
    body.pulse = try await days(
      .restingHeartRate, .discreteAverage, .count().unitDivided(by: .minute())
    ) { $0.averageQuantity() }
    // The two ways give different figures for the same night, so the one there is most of is used.
    let sdnn = try await days(
      .heartRateVariabilitySDNN, .discreteAverage, .secondUnit(with: .milli)
    ) { $0.averageQuantity() }
    let rmssd = try await days(
      .heartRateVariabilityRMSSD, .discreteAverage, .secondUnit(with: .milli)
    ) { $0.averageQuantity() }
    body.variation = rmssd.days.count > sdnn.days.count ? rmssd : sdnn
    return body
  }
  /// The five weeks before today, by day. Today is not over, and a day without a figure is left out.
  private static func days(
    _ id: HKQuantityTypeIdentifier, _ options: HKStatisticsOptions, _ unit: HKUnit,
    _ value: (HKStatistics) -> HKQuantity?
  ) async throws -> Vital {
    let today = Calendar.current.startOfDay(for: .now)
    let from = Calendar.current.date(byAdding: .day, value: -35, to: today)!
    let all = try await HKStatisticsCollectionQueryDescriptor(
      predicate: .quantitySample(
        type: HKQuantityType(id),
        predicate: HKQuery.predicateForSamples(withStart: from, end: today)),
      options: options, anchorDate: today, intervalComponents: DateComponents(day: 1)
    ).result(for: store)
    return Vital(
      days: all.statistics().compactMap { day in
        value(day).map { .init(date: day.startDate, value: $0.doubleValue(for: unit)) }
      })
  }
  /// Sessions that are not training for the heart and lungs. The app has the strength itself.
  private static let still: Set<HKWorkoutActivityType> = [
    .traditionalStrengthTraining, .functionalStrengthTraining, .coreTraining, .flexibility,
    .preparationAndRecovery, .cooldown, .yoga, .pilates, .mindAndBody, .taiChi,
  ]
  private static func cardio() async throws -> Cardio {
    let workouts = try await HKSampleQueryDescriptor(
      predicates: [
        .workout(HKQuery.predicateForSamples(withStart: .now - 28 * Diary.day, end: nil))
      ], sortDescriptors: []
    ).result(for: store)
    let last = try await HKSampleQueryDescriptor(
      predicates: [.quantitySample(type: fitness)],
      sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1
    ).result(for: store).first
    let perHour = HKUnit(from: "kcal/(kg*hr)")
    return Cardio(
      workouts.compactMap { one in
        guard !still.contains(one.workoutActivityType),
          !isOurs(one.sourceRevision.source.bundleIdentifier)
        else { return nil }
        let mets = (one.metadata?[HKMetadataKeyAverageMETs] as? HKQuantity)?
          .doubleValue(for: perHour)
        // No one runs at less than 6.
        return Effort(
          at: one.startDate, minutes: one.duration / 60,
          mets: mets ?? (one.workoutActivityType == .running ? 6 : nil))
      },
      fitness: last.map {
        .init(
          date: $0.endDate, value: $0.quantity.doubleValue(for: HKUnit(from: "ml/(kg*min)")))
      })
  }
  /// The nights for as long as patterns are looked for.
  private static func sleep() async throws -> (Vital, Vital) {
    let today = Calendar.current.startOfDay(for: .now)
    let from = Calendar.current.date(byAdding: .day, value: -Findings.window, to: today)!
    let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
    let samples = try await HKSampleQueryDescriptor(
      predicates: [
        .categorySample(
          type: HKCategoryType(.sleepAnalysis),
          predicate: HKQuery.predicateForSamples(withStart: from, end: nil))
      ], sortDescriptors: []
    ).result(for: store)
    let nights = Vital.nights(
      samples.filter { asleep.contains($0.value) }.map {
        Slept(
          from: $0.startDate, to: $0.endDate,
          zone: ($0.metadata?[HKMetadataKeyTimeZone] as? String).flatMap {
            TimeZone(identifier: $0)
          })
      })
    return (nights.hours, nights.bed)
  }

  // MARK: What was eaten

  /// Saves what Health lacks and gives back what the other device has put there. An app can only
  /// change its own samples. When the other device has a newer version, this one removes its own.
  static func trade(_ bites: [Bite]) async throws -> [Bite] {
    let found = try await HKSampleQueryDescriptor(
      predicates: [
        .correlation(
          type: HKCorrelationType(.food),
          predicate: HKQuery.predicateForSamples(withStart: .now - 31 * Diary.day, end: nil))
      ], sortDescriptors: []
    ).result(for: store)
    let known = found.compactMap { sample in
      read(Bite.self, sample, "bite").map { (sample: sample, bite: $0) }
    }
    var newest: [UUID: Date] = [:]
    for bite in known.map(\.bite) + bites {
      newest[bite.id] = max(newest[bite.id] ?? .distantPast, bite.changed)
    }
    let there = Set(known.map { Version(id: $0.bite.id, changed: $0.bite.changed) })
    let knownIDs = Set(known.map(\.bite.id))
    let new = bites.filter {
      $0.changed == newest[$0.id] && !there.contains(Version(id: $0.id, changed: $0.changed))
        && (!$0.food.isPlainWater || knownIDs.contains($0.id))
    }
    if !new.isEmpty { try await store.save(new.map(sample)) }
    let sent = Set(new.map(\.id))
    let old = known.filter {
      $0.sample.sourceRevision.source == .default() && !sent.contains($0.bite.id)
        && $0.bite.changed < newest[$0.bite.id]!
    }
    if !old.isEmpty { try await store.delete(old.map(\.sample)) }
    return known.map(\.bite)
  }
  private struct Version: Hashable { var id: UUID, changed: Date }

  /// One that was removed stays as nothing eaten, so the other device removes it too.
  private static func sample(_ bite: Bite) -> HKCorrelation {
    var bite = bite
    if bite.isGone { bite.food = Edible(id: "", name: "Removed", per100: Nutrients()) }
    var metadata = mark(bite.id, changed: bite.changed)
    metadata[HKMetadataKeyFoodType] = bite.food.name
    // The rest of what is in it is found again by its id.
    var short = bite
    short.food.more = nil
    metadata[own + "bite"] = text(short)
    func part(_ type: HKQuantityType, _ unit: HKUnit, _ value: Double) -> HKSample {
      HKQuantitySample(
        type: type, quantity: HKQuantity(unit: unit, doubleValue: value), start: bite.at,
        end: bite.at)
    }
    let parts: [HKSample] =
      eaten.compactMap { type, unit, value in value(bite.nutrients).map { part(type, unit, $0) } }
      + more.compactMap { type, nutrient, share in
        guard isAllowed(type), let one = bite.food.more?[nutrient] else { return nil }
        return part(type, .gram(), one * bite.grams / 100 / nutrient.perGram * share)
      }
    return HKCorrelation(
      type: HKCorrelationType(.food), start: bite.at, end: bite.at, objects: Set(parts),
      metadata: metadata)
  }

  // MARK: Marks

  /// Health replaces what this app saved before with the same mark.
  private static func mark(_ id: UUID, changed: Date) -> [String: Any] {
    [
      HKMetadataKeySyncIdentifier: id.uuidString,
      HKMetadataKeySyncVersion: Int(changed.timeIntervalSince1970 * 1000),
    ]
  }
  private static func id(of sample: HKSample) -> UUID? {
    guard isOurs(sample.sourceRevision.source.bundleIdentifier) else { return nil }
    return (sample.metadata?[HKMetadataKeySyncIdentifier] as? String).flatMap(UUID.init)
  }
  private static func text(_ value: some Encodable) -> String? {
    (try? JSONEncoder().encode(value)).map { String(decoding: $0, as: UTF8.self) }
  }
  private static func read<T: Decodable>(_ type: T.Type, _ sample: HKSample, _ key: String) -> T? {
    (sample.metadata?[own + key] as? String).flatMap {
      try? JSONDecoder().decode(type, from: Data($0.utf8))
    }
  }
}

#if DEBUG
  extension Health.Body {
    /// Nights and days that never were.
    static var example: Self {
      let today = Calendar.current.startOfDay(for: .now)
      func days(_ value: (Double) -> Double) -> Vital {
        Vital(
          days: (1...35).reversed().map {
            .init(date: today - Double($0 - 1) * Diary.day, value: value(Double($0)))
          })
      }
      var body = Self()
      body.sleep = .nights(until: .now)
      body.steps = days { 7600 + sin($0 * 1.7) * 2400 }
      body.pulse = days { 54 + sin($0 * 1.1) * 2 }
      body.variation = days { 62 + sin($0 * 0.9) * 8 }
      body.bed = days { 5.2 + sin($0 * 1.3) * 0.7 }
      body.isRecoveryAsked = true
      body.cardio = Cardio(
        [(1, 35, 4.5), (3, 25, 8), (9, 40, 4)].compactMap {
          Effort(at: .now - $0 * Diary.day, minutes: $1, mets: $2)
        }, fitness: .init(date: .now - 3 * Diary.day, value: 41.2))
      body.isCardioAsked = true
      return body
    }
  }
#endif
