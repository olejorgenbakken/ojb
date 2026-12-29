import Foundation
import Media

extension Model {
  /// Called when Home is shown. Asks Trakt what is not known, at most 40 questions.
  func fetchSuggestions() async {
    suggestionsFailed = nil
    guard isOpen, isSuggesting else { return }
    isLooking = true
    defer { isLooking = false }
    // What was said before is shown until there is something newer.
    if followed.isEmpty { follow() }
    let turn = answersTurn
    var tried = Set<Question.ID>()
    while tried.count < 40 {
      let next = await Self.questions(library, answers, following, tried, thisYear)
        .prefix(min(5, 40 - tried.count))
      if Task.isCancelled || turn != answersTurn { return }
      if next.isEmpty { break }
      tried.formUnion(next.map(\.id))
      let found = await withTaskGroup { group in
        for question in next { group.addTask { (question.id, await Self.ask(question)) } }
        var found: [(Question.ID, Result<(Answer, [Trakt.Listed]), any Error>)] = []
        for await one in group { found.append(one) }
        return found
      }
      // It can be turned off, or everything deleted, while Trakt answers.
      if Task.isCancelled || turn != answersTurn { return }
      var isRefused = false
      for (id, answer) in found {
        do {
          let (answer, titles) = try answer.get()
          posters.remember(titles)
          answers[id] = answer
        } catch {
          suggestionsFailed = Self.reason(error)
          // Without a connection, or when Trakt has had enough, the others fail too.
          if error is URLError || (error as? Web.Refused)?.status == 429 { isRefused = true }
        }
      }
      if isRefused { break }
    }
    follow()
    if isExample { return }
    // Without the file they are fetched again the next time.
    try? JSONEncoder().encode(answers).write(to: Self.answersFile, options: .atomic)
  }

  /// Away from the main thread, since it goes through the whole library.
  @concurrent private static func questions(
    _ library: Library, _ answers: [Question.ID: Answer], _ following: Following,
    _ tried: Set<Question.ID>, _ year: Int
  ) async -> [Question] {
    library.questions(answers, following, tried: tried, year: year)
  }

  private nonisolated static func ask(
    _ question: Question
  ) async -> Result<(Answer, [Trakt.Listed]), any Error> {
    await Web.part(question.request) { try question.read($0, now: .now) }
      // One that Trakt does not know has nothing.
      .map { $0 ?? (.nothing(now: .now), []) }
  }

  /// The names change when Home is shown, and not under a finger.
  private func follow() {
    followed = library.follow(answers, following)
    suggest()
  }

  func suggest() {
    suggestions =
      isSuggesting
      ? library.suggestions(followed, answers, following, year: thisYear) : []
  }

  private var thisYear: Int {
    Calendar(identifier: .gregorian).component(.year, from: .now)
  }

  // MARK: What is kept

  func saveFollowing() {
    if isExample { return }
    UserDefaults.standard.set(try? JSONEncoder().encode(following), forKey: "following")
  }

  nonisolated static func savedFollowing() -> Following {
    UserDefaults.standard.data(forKey: "following")
      .flatMap { try? JSONDecoder().decode(Following.self, from: $0) } ?? Following()
  }

  /// In the cache of the device, so that they are there without a connection.
  private static let answersFile = URL.cachesDirectory.appending(path: "answers.json")

  /// Those that are older than 30 days are deleted, and asked for again.
  func readAnswers() {
    // From the versions before there were names to follow.
    try? FileManager.default.removeItem(at: .cachesDirectory.appending(path: "related.json"))
    guard isSuggesting, !isExample, let data = try? Data(contentsOf: Self.answersFile) else {
      return
    }
    let all = (try? JSONDecoder().decode([Question.ID: Answer].self, from: data)) ?? [:]
    answers = all.filter { $0.value.asked > .now - 30 * 24 * 60 * 60 }
    if answers.count == all.count { return }
    do {
      try JSONEncoder().encode(answers).write(to: Self.answersFile, options: .atomic)
    } catch {
      try? FileManager.default.removeItem(at: Self.answersFile)
    }
  }

  func forgetAnswers() throws {
    answersTurn += 1
    answers = [:]
    followed = []
    suggestions = []
    suggestionsFailed = nil
    if isExample { return }
    do {
      try FileManager.default.removeItem(at: Self.answersFile)
    } catch CocoaError.fileNoSuchFile {
      // It is gone, which is what was asked for.
    }
  }
}

extension Suggestion {
  /// It sounds like a friend, and says no more than what is known. The name it follows stands out.
  var reason: (before: String, name: String, after: String) {
    let liked = from.filter { $0.opinion == .like }
    let known = liked.isEmpty ? from : liked
    let start = liked.isEmpty ? "You have seen" : "You liked"
    let names = known.map(\.work.name)
    let name = lead.shownName
    let kinds = Set(known.map(\.work.kind))
    let many = kinds == [.film] ? "films" : kinds == [.series] ? "series" : "titles"
    let count = "\(start) \(spelled(names.count))"
    let which =
      switch names.count {
      case 0: ""
      case 1: "\(start) \(names[0]). "
      case 2: "\(start) \(names[0]) and \(names[1]). "
      default: "\(count) \(many). "
      }
    return switch lead.kind {
    // It was changed by hand, and what it came from is not here any more.
    case _ where known.isEmpty: ("This one follows ", name, ".")
    case .title:
      (which + (liked.isEmpty ? "Trakt lists this one as related." : "Try this one."), "", "")
    case .series where !isInSeries: (which + "This one is like ", name, ".")
    // The first film often has the name of them all.
    case .series where names == [name]: ("\(start) ", name, ". Here is one more.")
    case .series where names.count > 2: ("\(count) \(many) from ", name, ". Here is one more.")
    case .series: (which + "Here is one more from ", name, ".")
    case .director: (which, name, " directed this one too.")
    case .creator: (which, name, " created this one too.")
    case .composer: (which, name, " wrote the music here too.")
    // One that was changed by hand can have a single title left.
    case .genre where names.count == 1:
      (which + "This one is ", name.localizedLowercase, " too.")
    case .decade where names.count == 1: (which + "This one is from the ", name, " too.")
    case .genre: ("\(count) ", name.localizedLowercase, " \(many). Try this one.")
    case .decade: ("\(count) \(many) from the ", name, ". Try this one.")
    case .country: (which + "This one is from ", name, " too.")
    }
  }

  private func spelled(_ count: Int) -> String {
    let words = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
    return words.indices.contains(count - 1) ? words[count - 1] : count.formatted()
  }
}

nonisolated extension Lead {
  /// What a page calls it. Trakt has only its own short names for some.
  var shownName: String {
    switch kind {
    case .genre: Trakt.Group.name(ofSlug: number)
    case .country: Trakt.Group.name(ofCountry: number)
    default: name
    }
  }

  var role: String {
    switch kind {
    case .series: "Series of films"
    case .title: "Similar titles"
    case .director: "Director"
    case .creator: "Creator"
    case .composer: "Music"
    case .genre: "Genre"
    case .decade: "Decade"
    case .country: "Country"
    }
  }
}
