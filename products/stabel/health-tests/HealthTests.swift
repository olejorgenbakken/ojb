import HealthKit
import Testing

// Health's presentation gates are fixed here; these tests never open a Health store.
enum Shown {
  case weight, food, recovery
  var isOn: Bool { true }
}

@Suite struct FoodHealth {
  private let date = Date(timeIntervalSince1970: 1_800_000_000)
  private var bite: Bite {
    Bite(
      Edible(
        id: "own:test", name: "Test food",
        per100: Nutrients(kcal: 200, protein: 10, carbs: 20, fat: 8, fibre: 3),
        more: [.salt: 1]),
      100, at: date)
  }
  private func correlation(
    _ bite: Bite, allows: @MainActor (HKSampleType) -> Bool = { _ in true }
  ) throws -> HKCorrelation {
    let sample = Health.sample(bite, allows: allows)
    return try #require(sample)
  }
  private final class Exchange {
    var saved: [HKCorrelation] = []
    var deleted: [HKObject] = []
    var owned: Set<UUID> = []
    var allows: @MainActor (HKSampleType) -> Bool = { _ in true }
    var failure: (any Error)?
    var afterSave: () -> Void = {}
    func own(_ correlation: HKCorrelation) {
      owned.formUnion([correlation.uuid] + correlation.objects.map(\.uuid))
    }
    var access: Health.FoodAccess {
      Health.FoodAccess(
        owns: { self.owned.contains($0.uuid) }, allows: allows,
        save: {
          if let failure = self.failure { throw failure }
          self.saved += $0
          self.afterSave()
        },
        delete: { self.deleted += $0 })
    }
  }

  @Test func correctionReplacesEveryNutrientAndRetriesKeepTheVersion() throws {
    let original = bite
    var corrected = original
    corrected.grams = 50
    corrected.changed = date + 1
    let first = try correlation(original)
    let next = try correlation(corrected)
    let retry = try correlation(corrected)
    func versions(_ correlation: HKCorrelation) throws -> [String: Int] {
      try Dictionary(uniqueKeysWithValues: correlation.objects.map {
        (
          try #require($0.metadata?[HKMetadataKeySyncIdentifier] as? String),
          try #require($0.metadata?[HKMetadataKeySyncVersion] as? Int)
        )
      })
    }
    let before = try versions(first)
    let after = try versions(next)
    #expect(before.count == first.objects.count)
    #expect(before.keys.sorted() == after.keys.sorted())
    #expect(after == before.mapValues { $0 + 1000 })
    #expect(try versions(retry) == after)
    let energy = try #require(next.objects(for: HKQuantityType(.dietaryEnergyConsumed)).first
      as? HKQuantitySample)
    #expect(energy.quantity.doubleValue(for: .kilocalorie()) == 100)
  }

  @Test func removalZerosTheSameNutrientIdentitiesAndRestoreKeepsThem() throws {
    let original = bite
    var removed = original
    removed.isGone = true
    removed.changed = date + 1
    let first = try correlation(original)
    let gone = try correlation(removed)
    for sample in gone.objects {
      let quantity = try #require(sample as? HKQuantitySample)
      let unit: HKUnit =
        quantity.quantityType == HKQuantityType(.dietaryEnergyConsumed) ? .kilocalorie() : .gram()
      #expect(quantity.quantity.doubleValue(for: unit) == 0)
      let previous = try #require(
        first.objects.first { $0.sampleType == sample.sampleType })
      #expect(previous.metadata?[HKMetadataKeySyncIdentifier] as? String
        == sample.metadata?[HKMetadataKeySyncIdentifier] as? String)
    }
    #expect(gone.objects.count == first.objects.count)
    removed.isGone = false
    removed.changed = date + 2
    let restored = try correlation(removed)
    #expect(restored.objects.count == first.objects.count)
  }

  @Test func partialPermissionWritesOnlyAllowedNutrientsAndRefusalWritesNothing() throws {
    let energy = HKQuantityType(.dietaryEnergyConsumed)
    let partial = try correlation(bite, allows: { $0 == energy })
    #expect(partial.objects.count == 1)
    #expect(partial.objects.first?.sampleType == energy)
    let refused = Health.sample(bite, allows: { _ in false })
    let unrelated = Health.sample(bite, allows: { $0 == HKQuantityType(.dietaryWater) })
    #expect(refused == nil)
    #expect(unrelated == nil)
  }

  @Test func workoutRetryUsesTheSameSyncIdentityAndVersion() throws {
    let id = UUID()
    let first = Health.mark(id, changed: date)
    let retry = Health.mark(id, changed: date)
    #expect(first[HKMetadataKeySyncIdentifier] as? String == id.uuidString)
    #expect(first[HKMetadataKeySyncIdentifier] as? String
      == retry[HKMetadataKeySyncIdentifier] as? String)
    #expect(first[HKMetadataKeySyncVersion] as? Int
      == retry[HKMetadataKeySyncVersion] as? Int)
  }

  @Test(arguments: [false, true])
  func companionCorrectionAndRemovalDeleteOnlyTheOldOwnedVersion(removed: Bool) async throws {
    let original = bite
    var updated = original
    updated.grams = 50
    updated.isGone = removed
    updated.changed = date + 1
    let old = try correlation(original)
    let companion = try correlation(updated)
    let exchange = Exchange()
    exchange.own(old)
    // The companion's older version must never be deleted by this device.
    let foreignOld = try correlation(original)
    _ = try await Health.trade(
      [updated], found: [old, foreignOld, companion], access: exchange.access)
    #expect(exchange.saved.isEmpty)
    #expect(Set(exchange.deleted.map(\.uuid))
      == Set([old.uuid] + old.objects.map(\.uuid)))
    let energy = try #require(companion.objects(for: HKQuantityType(.dietaryEnergyConsumed)).first
      as? HKQuantitySample)
    #expect(energy.quantity.doubleValue(for: .kilocalorie()) == (removed ? 0 : 100))
  }

  @Test func failedSaveAndRefusedWriteDeleteNothing() async throws {
    let original = bite
    var updated = original
    updated.changed = date + 1
    let old = try correlation(original)
    let failed = Exchange()
    failed.own(old)
    failed.failure = HKError(.errorDatabaseInaccessible)
    do {
      _ = try await Health.trade([updated], found: [old], access: failed.access)
      Issue.record("Expected the save error")
    } catch {
      #expect(error is HKError)
    }
    #expect(failed.deleted.isEmpty)
    let refused = Exchange()
    refused.own(old)
    refused.allows = { _ in false }
    let result = try await Health.trade([updated], found: [old], access: refused.access)
    #expect(!result.isIncomplete)
    #expect(refused.saved.isEmpty)
    #expect(refused.deleted.isEmpty)
  }

  @Test func partialReplacementPreservesOldNutrientsAndReportsTheCause() async throws {
    let original = bite
    var updated = original
    updated.changed = date + 1
    let old = try correlation(original)
    let exchange = Exchange()
    exchange.own(old)
    exchange.allows = { $0 == HKQuantityType(.dietaryEnergyConsumed) }
    let result = try await Health.trade([updated], found: [old], access: exchange.access)
    #expect(result.isIncomplete)
    #expect(exchange.saved.count == 1)
    #expect(exchange.deleted.isEmpty)
  }

  @Test func incompleteCompanionReplacementStillReturnsTheNewerBite() async throws {
    let original = bite
    var updated = original
    updated.grams = 50
    updated.changed = date + 1
    let old = try correlation(original)
    let companion = try correlation(
      updated, allows: { $0 == HKQuantityType(.dietaryEnergyConsumed) })
    let exchange = Exchange()
    exchange.own(old)
    let result = try await Health.trade(
      [original], found: [old, companion], access: exchange.access)
    #expect(result.isIncomplete)
    #expect(result.bites.contains { $0.id == updated.id && $0.changed == updated.changed })
    var diary = Diary()
    diary.put([original], at: original.changed)
    diary.merge(result.bites)
    #expect(diary.bites.count == 1)
    #expect(diary.bites.first?.grams == updated.grams)
    #expect(exchange.saved.isEmpty)
    #expect(exchange.deleted.isEmpty)
  }

  @Test func interruptedSaveCanBeRetriedWithoutDeletingUnconfirmedData() async throws {
    let original = bite
    var updated = original
    updated.changed = date + 1
    let old = try correlation(original)
    let exchange = Exchange()
    exchange.own(old)
    exchange.afterSave = { withUnsafeCurrentTask { $0?.cancel() } }
    let interrupted = Task {
      try await Health.trade([updated], found: [old], access: exchange.access)
    }
    do {
      _ = try await interrupted.value
      Issue.record("Expected cancellation before deletion")
    } catch {
      #expect(error is CancellationError)
    }
    #expect(exchange.deleted.isEmpty)
    let saved = try #require(exchange.saved.first)
    _ = try await Health.trade([updated], found: [saved], access: exchange.access)
    #expect(exchange.saved.count == 1)
    #expect(exchange.deleted.isEmpty)
  }

  @Test func cleanupPreservesSharedSamplesAndFoodOutsideTheLog() async throws {
    let original = bite
    var updated = original
    updated.changed = date + 1
    let next = try correlation(updated)
    let oldMetadata = try #require(try correlation(original).metadata)
    let old = HKCorrelation(
      type: HKCorrelationType(.food), start: date, end: date,
      objects: next.objects, metadata: oldMetadata)
    let exchange = Exchange()
    exchange.own(old)
    _ = try await Health.trade([], found: [old, next], access: exchange.access)
    #expect(exchange.deleted.isEmpty)
    _ = try await Health.trade([updated], found: [old, next], access: exchange.access)
    #expect(exchange.deleted.map(\.uuid) == [old.uuid])
  }

  @Test func sameSourceReplacementDeletesOnlyUnmarkedLegacyNutrients() async throws {
    let original = bite
    var updated = original
    updated.changed = date + 1
    let marked = try correlation(original)
    let unmarked = Set(try marked.objects.map { sample in
      let quantity = try #require(sample as? HKQuantitySample)
      return HKQuantitySample(
        type: quantity.quantityType, quantity: quantity.quantity, start: date, end: date)
    })
    let old = HKCorrelation(
      type: HKCorrelationType(.food), start: date, end: date,
      objects: unmarked, metadata: marked.metadata)
    let exchange = Exchange()
    exchange.own(old)
    _ = try await Health.trade([updated], found: [old], access: exchange.access)
    #expect(exchange.saved.count == 1)
    #expect(Set(exchange.deleted.map(\.uuid)) == Set(unmarked.map(\.uuid)))
  }

  @Test func ignoredSyncVersionDoesNotConfirmAReplacement() async throws {
    let original = bite
    var updated = original
    updated.changed = date + 0.0001
    let old = try correlation(original)
    let exchange = Exchange()
    exchange.own(old)
    _ = try await Health.trade([updated], found: [old], access: exchange.access)
    #expect(exchange.deleted.isEmpty)
  }
}
