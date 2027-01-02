import Foundation
import Testing

@testable import Training

private let now = Date(timeIntervalSince1970: 1_790_000_000)
private let day: TimeInterval = 86_400
private let byID: [String: Exercise] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/exercises.json")
    .standardized
  let all = try! JSONDecoder().decode([Exercise].self, from: Data(contentsOf: file))
  return Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
}()
private let bench = Lift(byID["barbell-bench-press"]!)

@Suite struct AnswersAboutPain {
  /// A session with bench press, three sets or as many as are said.
  private func session(
    _ kg: Double, sets: Int = 3, done: Int = 3, _ left: Int? = 3, at date: Date
  ) -> Workout {
    var workout = Workout(
      name: "Chest", plan: 0, began: date, changed: date,
      entries: [
        .init(
          lift: bench, sets: sets,
          start: .init(kg: kg, reps: 8, isFirst: false, warmups: 0, gain: 0))
      ])
    workout.entries[0].done = (0..<done).map {
      Done(kg: kg, reps: 8, left: left, at: date + Double($0) * 60)
    }
    return workout
  }
  private func log() -> Log { Log(workouts: [session(80, at: now)]) }
  private func pain(_ level: Pain.Level, _ days: Double, isGone: Bool = false) -> Pain {
    Pain(part: "chest", level: level, at: now + days * day, isGone: isGone)
  }

  #if OWN
    private func effect(_ log: Log, _ days: Double) -> Pain.Effect {
      log.effect(on: bench, at: now + days * day)
    }
    private func start(_ log: Log, _ days: Double) -> Double {
      log.start(bench, now: now + days * day).kg
    }

    @Test func withoutAnAnswerItIsAsCarefulAsBeforeAndDoesNotEnd() {
      var log = log()
      log.hurts(pain(.moderate, 1))
      #expect(effect(log, 2) == .out && effect(log, 40) == .out)
      // One from before there were answers ends after a week.
      var old = pain(.moderate, 1)
      old.since = old.at
      #expect(effect(Log(pains: [old]), 9) == .none)
    }
    @Test func undoOfAnAnswerAfterASetTakesItBackForBothPains() throws {
      var log = log()
      log.hurts(pain(.mild, 1))
      log.hurts(Pain(part: "triceps", level: .mild, at: now + 1.1 * day))
      log.active = session(70, done: 1, at: now + 2 * day)
      let (old, before) = (log.pains, log.active)
      log.answer(bench, didHurt: true, at: now + 2 * day + 10)
      let asked = try #require(log.pains.first { $0.part == "chest" })
      log.undo(asked, to: old.first { $0.part == "chest" }, before, at: now + 2 * day + 20)
      #expect(log.liftToAsk == bench)
      log.answer(bench, didHurt: true, at: now + 2 * day + 30)
      #expect(effect(log, 2.1) == .lighter && log.active?.entries[0].isDone == false)
    }
    @Test func undoOfTheAnswerGivesEachPainBackWhatItHad() throws {
      var log = log()
      log.hurts(pain(.mild, 1))
      log.hurts(Pain(part: "triceps", level: .mild, at: now + 1.1 * day))
      let chest = try #require(log.pains.firstIndex { $0.part == "chest" })
      log.pains[chest].answers?.lifts[bench.id] = .init(how: .kept, at: now + 1.2 * day)
      log.active = session(70, done: 1, at: now + 2 * day)
      let (old, before) = (log.pains, log.active)
      log.answer(bench, didHurt: true, at: now + 2 * day + 10)
      let asked = try #require(log.pains.first { $0.part == "triceps" })
      log.undo(asked, to: old.first { $0.part == "triceps" }, before, at: now + 2 * day + 20)
      #expect(log.pains[chest].answers?.lifts[bench.id]?.how == .kept)
    }
    @Test func whatHurtsIsLeftOutAndWhatDoesNotIsLighter() {
      var log = log()
      log.hurts(pain(.mild, 1))
      #expect(log.lifts(using: log.pains[0], in: byID).contains { $0.id == bench.id })
      log.answer(log.pains[0], [bench.id: .hurts], at: now + 1.1 * day)
      #expect(effect(log, 2) == .out)
      log.answer(log.pains[0], [bench.id: .kept], at: now + 1.2 * day)
      #expect(effect(log, 2) == .lighter && start(log, 2) == 70)
      log.hurts(pain(.strong, 1.3))
      #expect(effect(log, 2) == .out)
      // It does not make something of what the pain does not reach.
      let curl = Lift(byID["barbell-curl"] ?? byID.values.first { $0.main == ["biceps"] }!)
      log.answer(log.pains[0], [curl.id: .hurts], at: now + 1.4 * day)
      #expect(log.effect(on: curl, at: now + 2 * day) == .none)
    }
    @Test func aWarningSignLeavesOutAllUntilItIsSaidToBeGone() {
      var log = log()
      log.hurts(pain(.mild, 1))
      log.answer(log.pains[0], isWarned: true, at: now + day)
      log.answer(log.pains[0], [bench.id: .kept], at: now + 1.1 * day)
      #expect(effect(log, 90) == .out)
      #expect(log.painToAsk(at: now + 30 * day) == nil)
      log.answer(log.pains[0], isWarned: false, at: now + 1.2 * day)
      #expect(effect(log, 90) == .lighter)
    }

    @Test func itIsAskedTheDayAfterASessionThatUsedItOrAfterAWeek() {
      var log = log()
      log.hurts(pain(.mild, 1))
      #expect(log.painToAsk(at: now + 7.9 * day) == nil)
      #expect(log.painToAsk(at: now + 8 * day) != nil)
      log.workouts.append(session(70, at: now + 2 * day))
      #expect(log.painToAsk(at: now + 2 * day + 600) == nil)
      #expect(log.painToAsk(at: now + 3 * day) != nil)
      log.answer(log.pains[0], .same, at: now + 3 * day)
      #expect(log.painToAsk(at: now + 4 * day) == nil)
      #expect(effect(log, 4) == .lighter)
    }
    @Test func worseLeavesOutAllUntilItIsSaidWhatHurts() {
      var log = log()
      log.hurts(pain(.mild, 1))
      log.answer(log.pains[0], [bench.id: .kept], at: now + day + 60)
      log.answer(log.pains[0], .worse, at: now + 3 * day)
      #expect(effect(log, 4) == .out && log.pains[0].advice(at: now + 4 * day) == nil)
      // Better a week later brings nothing back that nobody was asked about.
      var later = log
      later.answer(later.pains[0], .better, at: now + 10 * day)
      #expect(effect(later, 11) == .out)
      log.answer(log.pains[0], [bench.id: .kept], at: now + 3 * day + 60)
      #expect(effect(log, 4) == .lighter)
      log.answer(log.pains[0], .worse, at: now + 5 * day)
      #expect(log.pains[0].advice(at: now + 5 * day) == .worse)
      log.answer(log.pains[0], .better, at: now + 6 * day)
      #expect(log.pains[0].advice(at: now + 7 * day) == nil)
      // It is not said without an answer.
      #expect(log.pains[0].advice(at: now + 20 * day) == nil)
      log.answer(log.pains[0], .same, at: now + 20 * day)
      #expect(log.pains[0].advice(at: now + 20 * day) == .long)
    }
    @Test func theSignsAreAskedAgainWhenItIsWorse() {
      var log = log()
      log.hurts(pain(.mild, 1))
      log.answer(log.pains[0], isWarned: false, at: now + day + 60)
      log.hurts(pain(.mild, 1.1))
      #expect(log.pains[0].answers?.warning?.isTrue == false)
      log.hurts(pain(.strong, 1.2))
      #expect(log.pains[0].answers?.warning?.isTrue == nil)
      log.answer(log.pains[0], isWarned: false, at: now + 1.3 * day)
      log.answer(log.pains[0], .worse, at: now + 3 * day)
      #expect(log.pains[0].answers?.warning?.isTrue == nil)
      // A yes on the other device stands.
      var other = log
      other.pains[0].answers?.warning = .init(isTrue: true, at: now + 2 * day)
      other.merge(log)
      #expect(other.pains[0].answers?.isWarned == true)
    }

    @Test func aFirstSetThatDoesNotHurtGivesTheUsualWeightNextTime() {
      var log = log()
      log.hurts(pain(.mild, 1))
      log.active = session(70, done: 1, at: now + 2 * day)
      #expect(log.liftToAsk == bench)
      log.answer(bench, didHurt: false, at: now + 2 * day + 10)
      #expect(log.liftToAsk == nil)
      // The rest of the session is as it was.
      #expect(log.active?.target.kg == 70)
      log.active = nil
      log.workouts.append(session(70, at: now + 2 * day))
      #expect(effect(log, 4) == .none && start(log, 4) == 80)
      #expect(log.strong(for: bench).map(\.kg) == [80])
      log.answer(log.pains[0], .worse, at: now + 4 * day)
      #expect(effect(log, 5) == .out)
    }
    @Test func aSetThatHurtsMakesTheNextLighterAndTwoLeaveItOut() {
      var log = log()
      log.hurts(pain(.mild, 1))
      var workout = session(70, done: 1, at: now + 2 * day)
      let row = Lift(byID["barbell-curl"] ?? byID.values.first { $0.main == ["biceps"] }!)
      workout.entries.append(
        .init(
          lift: row, sets: 2,
          start: .init(kg: 20, reps: 10, isFirst: false, warmups: 0, gain: 0)))
      log.active = workout
      log.answer(bench, didHurt: true, at: now + 2 * day + 10)
      let next = log.active!.target.kg
      #expect(next < 70 && log.liftToAsk == nil)
      var again = log
      log.active!.log(kg: next, reps: 8, left: 3, at: now + 2 * day + 90)
      #expect(log.liftToAsk == bench)
      again = log
      log.answer(bench, didHurt: true, at: now + 2 * day + 100)
      #expect(log.active?.current.lift == row && log.active?.entries[0].isDone == true)
      #expect(effect(log, 4) == .out)
      again.answer(bench, didHurt: false, at: now + 2 * day + 100)
      #expect(effect(again, 4) == .lighter && again.active?.target.kg == next)
    }
    @Test func whatWasLeftOutComesBackInThreeSteps() {
      var log = log()
      log.hurts(pain(.moderate, 1))
      log.hurts(pain(.moderate, 9, isGone: true))
      #expect(start(log, 10) == 62.5)
      log.workouts.append(session(62.5, at: now + 10 * day))
      #expect(start(log, 13) == 70)
      // Too few left, so it is done again.
      var short = log
      short.workouts.append(session(70, 1, at: now + 13 * day))
      #expect(start(short, 16) == 70)
      log.workouts.append(session(70, at: now + 13 * day))
      #expect(start(log, 16) == 80)
      // Without an answer to how many were left, the repetitions are enough.
      log.workouts.append(session(80, nil, at: now + 16 * day))
      #expect(start(log, 19) >= 80)
    }
    @Test func oneThatWasLighterAndThenLeftOutHasTheStepsToo() {
      var log = log()
      log.hurts(pain(.mild, 1))
      log.workouts.append(session(70, at: now + 2 * day))
      var gone = log
      gone.hurts(pain(.mild, 5, isGone: true))
      // One that was only lighter has 90% once more.
      #expect(start(gone, 6) == 70)
      gone.workouts.append(session(70, nil, at: now + 6 * day))
      #expect(start(gone, 9) == 80)
      log.answer(log.pains[0], [bench.id: .hurts], at: now + 3 * day)
      log.hurts(pain(.mild, 9, isGone: true))
      #expect(start(log, 10) == 62.5)
    }

    @Test func twoDevicesKeepWhatBothWereTold() {
      var phone = log()
      phone.hurts(pain(.mild, 1))
      var watch = phone
      phone.answer(phone.pains[0], isWarned: true, at: now + 1.1 * day)
      watch.answer(watch.pains[0], .same, at: now + 1.2 * day)
      let sent = phone
      phone.merge(watch)
      watch.merge(sent)
      #expect(phone.pains == watch.pains)
      #expect(phone.pains[0].answers?.isWarned == true && effect(watch, 3) == .out)
      #expect(phone.pains[0].answers?.since.count == 1)
    }
    @Test func undoReachesTheOtherDevice() {
      var phone = log()
      phone.hurts(pain(.mild, 1))
      let before = phone.pains[0]
      phone.answer(phone.pains[0], .worse, at: now + 2 * day)
      phone.answer(phone.pains[0], [bench.id: .hurts], at: now + 2.1 * day)
      var watch = phone
      phone.undo(phone.pains[0], to: before, nil, at: now + 2.2 * day)
      #expect(effect(phone, 3) == .lighter)
      watch.merge(phone)
      phone.merge(watch)
      #expect(effect(watch, 3) == .lighter && effect(phone, 3) == .lighter)
      // Gone is taken back too.
      let old = phone.pains[0]
      phone.hurts(pain(.mild, 4, isGone: true))
      phone.undo(phone.pains[0], to: old, nil, at: now + 4 * day + 60)
      #expect(effect(phone, 30) == .lighter)
    }
    /// Merged both ways, and the same on both.
    private func meet(_ a: Log, _ b: Log) -> Log {
      var (one, two) = (a, b)
      one.merge(b)
      two.merge(a)
      #expect(one.pains == two.pains)
      return one
    }
    @Test func aYesIsKeptWhenEachDeviceWasToldBeforeTheyMet() {
      var (phone, watch) = (log(), log())
      phone.hurts(pain(.mild, 1))
      phone.answer(phone.pains[0], isWarned: true, at: now + 1.01 * day)
      watch.hurts(pain(.mild, 1.1))
      #expect(effect(meet(phone, watch), 3) == .out)
      // The other has a build without the answers.
      for index in watch.pains.indices {
        (watch.pains[index].answers, watch.pains[index].toldAt) = (nil, nil)
        watch.pains[index].levelAt = nil
      }
      #expect(effect(meet(phone, watch), 30) == .out)
      var older = phone
      (older.pains[0].answers, older.pains[0].toldAt, older.pains[0].levelAt) = (nil, nil, nil)
      #expect(effect(meet(phone, older), 30) == .out)
    }
    @Test func aStrongerLevelIsNotLostToALaterAnswer() {
      var phone = log()
      phone.hurts(pain(.mild, 1))
      var watch = phone
      let before = watch.pains[0]
      watch.hurts(pain(.strong, 2))
      let told = watch.pains[0]
      phone.answer(phone.pains[0], .same, at: now + 2.1 * day)
      let both = meet(phone, watch)
      #expect(both.pains[0].level == .strong && effect(both, 3) == .out)
      watch = both
      watch.undo(told, to: before, nil, at: now + 2.2 * day)
      #expect(meet(both, watch).pains[0].level == .mild)
    }
    @Test func aStrongerLevelFromAnOlderBuildIsNotLost() {
      var phone = log()
      phone.hurts(pain(.mild, 1))
      var watch = log()
      watch.pains = [pain(.strong, 1.1)]
      let both = meet(phone, watch)
      #expect(both.pains[0].level == .strong && effect(both, 3) == .out)
    }
    @Test func aCopyFromAnOlderBuildMakesNoAnswerOld() {
      var phone = log()
      phone.hurts(pain(.mild, 1))
      phone.answer(phone.pains[0], [bench.id: .fine], at: now + 1.2 * day)
      var watch = phone
      (watch.pains[0].answers, watch.pains[0].toldAt, watch.pains[0].levelAt) = (nil, nil, nil)
      let both = meet(phone, watch)
      #expect(both.pains[0].toldAt == phone.pains[0].toldAt && both.pains[0].isFine(bench))
      #expect(effect(both, 3) == effect(phone, 3) && start(both, 3) == start(phone, 3))
    }
    @Test func undoLeavesALevelToldOnTheOtherDevice() {
      var phone = log()
      phone.hurts(pain(.mild, 1))
      let before = phone.pains[0]
      var watch = phone
      phone.answer(phone.pains[0], .better, at: now + 2 * day)
      let after = phone.pains[0]
      watch.hurts(pain(.strong, 2.1))
      phone.merge(watch)
      phone.undo(after, to: before, nil, at: now + 2.2 * day)
      let both = meet(phone, watch)
      #expect(both.pains[0].level == .strong && effect(both, 3) == .out)
    }
    @Test func undoOfSomethingElseTakesBackNoYes() {
      for isWorse in [true, false] {
        var phone = log()
        phone.hurts(pain(.mild, 1))
        var watch = phone
        let before = watch.pains[0]
        phone.answer(phone.pains[0], isWarned: true, at: now + 1.1 * day)
        if isWorse {
          watch.answer(watch.pains[0], .worse, at: now + 1.2 * day)
        } else {
          watch.answer(watch.pains[0], isWarned: false, at: now + 1.2 * day)
        }
        watch.undo(watch.pains[0], to: before, nil, at: now + 1.3 * day)
        #expect(meet(phone, watch).pains[0].answers?.isWarned == true)
      }
      // The yes itself is taken back.
      var phone = log()
      phone.hurts(pain(.mild, 1))
      let before = phone.pains[0]
      phone.answer(phone.pains[0], isWarned: true, at: now + 1.1 * day)
      let watch = phone
      phone.undo(phone.pains[0], to: before, nil, at: now + 1.2 * day)
      #expect(meet(phone, watch).pains[0].answers?.isWarned == false)
    }
    @Test func undoLeavesWhatCameFromTheOtherDevice() {
      var phone = log()
      phone.hurts(pain(.mild, 1))
      let before = phone.pains[0]
      var watch = phone
      phone.answer(phone.pains[0], .better, at: now + 2 * day)
      let after = phone.pains[0]
      watch.answer(watch.pains[0], isWarned: true, at: now + 2.1 * day)
      phone.merge(watch)
      phone.undo(after, to: before, nil, at: now + 2.2 * day)
      #expect(phone.pains[0].answers?.since.isEmpty == true)
      #expect(effect(meet(phone, watch), 3) == .out)
    }
    @Test func undoDoesNotMakeAnOldAnswerNew() {
      var log = log()
      log.hurts(pain(.mild, 1))
      log.answer(log.pains[0], [bench.id: .kept], at: now + 1.1 * day)
      log.answer(log.pains[0], .worse, at: now + 2 * day)
      let worse = log.pains[0]
      log.answer(log.pains[0], [bench.id: .hurts], at: now + 2.1 * day)
      log.undo(log.pains[0], to: worse, nil, at: now + 2.2 * day)
      #expect(log.pains[0].answers?.isWorse == true && effect(log, 3) == .out)
      // One that was fine, before the pain was told anew.
      var fine = self.log()
      fine.hurts(pain(.mild, 1))
      fine.answer(fine.pains[0], [bench.id: .fine], at: now + 1.1 * day)
      fine.hurts(pain(.mild, 2))
      let again = fine.pains[0]
      fine.answer(fine.pains[0], [bench.id: .kept], at: now + 2.1 * day)
      fine.undo(fine.pains[0], to: again, nil, at: now + 2.2 * day)
      #expect(effect(fine, 3) == .lighter)
    }
    @Test func anOldPainToldAgainAndUndoneStillEnds() {
      var old = pain(.mild, 1)
      old.since = old.at
      var log = log()
      log.pains = [old]
      log.hurts(pain(.mild, 2))
      let other = log
      log.undo(log.pains[0], to: old, nil, at: now + 2.1 * day)
      #expect(effect(log, 9) == .none && effect(meet(log, other), 9) == .none)
    }
    @Test func theAnswersAreInTheFile() throws {
      var log = log()
      log.hurts(pain(.mild, 1))
      log.answer(log.pains[0], [bench.id: .hurts], at: now + 2 * day)
      let back = try JSONDecoder().decode(Log.self, from: JSONEncoder().encode(log))
      #expect(back.pains == log.pains && effect(back, 3) == .out)
    }
  #else
    /// What everyone else gets has none of it, also when the file is from the owner's build.
    @Test func noAnswerIsReadOrWritten() throws {
      var log = log()
      log.hurts(pain(.mild, 1))
      let plain = String(decoding: try JSONEncoder().encode(log.pains), as: UTF8.self)
      #expect(!plain.contains("answers") && !plain.contains("toldAt"))
      let own = plain.replacing(
        "\"part\"",
        with: #""answers":{"lifts":{"barbell-bench-press":{"how":"hurts","at":0}},"all":[]},"part""#
      )
      log.pains = try JSONDecoder().decode([Pain].self, from: Data(own.utf8))
      #expect(log.effect(on: bench, at: now + 2 * day) == .lighter)
      #expect(log.effect(on: bench, at: now + 9 * day) == .none)
    }
  #endif
}
