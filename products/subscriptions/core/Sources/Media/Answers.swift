extension Fact {
  /// What the person thinks of each work now, which is the newest answer. The older ones are kept,
  /// so that two devices never write to the same record, and undoing one brings back the one before.
  public static func answers(in facts: [Fact], of works: [Work]) -> [Work.ID: Answer] {
    let same = Work.same(in: works)
    var newest: [Work.ID: (fact: Fact, answer: Answer)] = [:]
    for fact in facts {
      guard case .answered(let answer) = fact.event else { continue }
      let work = same[fact.work] ?? fact.work
      if let known = newest[work]?.fact, (known.added, known.id) > (fact.added, fact.id) {
        continue
      }
      newest[work] = (fact, answer)
    }
    return newest.mapValues(\.answer)
  }
}
