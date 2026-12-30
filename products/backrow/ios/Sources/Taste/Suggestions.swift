import Foundation
import ManagedSettings
import Media

extension Model {
  /// Called when Taste is shown. Asks Trakt what is not known, at most 60 questions.
  func fetchSuggestions() async {
    suggestionsFailed = nil
    guard isOpen, isSuggesting else { return }
    isLooking = true
    defer { isLooking = false }
    // What was said before is shown until there is something newer.
    if followed.isEmpty { follow() }
    let turn = answersTurn
    var tried = Set<Question.ID>()
    while tried.count < 60 {
      let next = await Self.questions(library, answers, following, tried, limit)
        .prefix(min(5, 60 - tried.count))
      if Task.isCancelled || turn != answersTurn { return }
      if next.isEmpty { break }
      tried.formUnion(next.map(\.id))
      let found = await Self.ask(next)
      // It can be turned off, or everything deleted, while Trakt answers.
      if Task.isCancelled || turn != answersTurn { return }
      var isRefused = false
      for (id, answer) in found {
        do {
          let found = try answer.get()
          remember(found.titles)
          posters.remember(found.portraits)
          answers[id] = found.answer
        } catch {
          suggestionsFailed = Self.reason(error)
          if Self.isRefused(error) { isRefused = true }
        }
      }
      if isRefused { break }
    }
    follow()
    saveAnswers()
  }

  func saveAnswers() {
    if isExample { return }
    // Without the file they are fetched again the next time.
    try? JSONEncoder().encode(answers).write(to: Self.answersFile, options: .atomic)
  }

  /// Fetches the pages of what Taste suggests, one after the other, since those are the ones that
  /// are opened. The answers are kept, so it is seldom more than once a day for each.
  func preparePages() async {
    for suggestion in taste.next where pages[suggestion.id] == nil {
      if Task.isCancelled || !isSuggesting { return }
      let turn = answersTurn
      guard let found = try? await More.fetch(suggestion.work), found.missing == nil,
        turn == answersTurn
      else { return }
      keep(found, for: suggestion.work)
      _ = await posters.wide(suggestion.work, at: found.details?.picture)
    }
  }

  func keep(_ more: More, for work: Work) {
    remember(more.similar)
    posters.remember(more.portraits)
    if more.missing == nil { pages[work.id] = more }
  }

  /// Asks for the genres and countries of what is seen, at most 300 titles, while the filter for
  /// them is open. It has nothing to do with suggestions, so it is kept beside them.
  func fetchGroups() async {
    groupsFailed = nil
    guard isOpen else { return }
    let turn = groupsTurn
    var rest = library.groupsToAsk(allGroups).prefix(300)
    groupsLeft = rest.count
    while !rest.isEmpty {
      let next = rest.prefix(5)
      rest = rest.dropFirst(5)
      let found = await Self.ask(next)
      if turn != groupsTurn { return }
      // What came is kept, also when the filter was closed.
      var isRefused = Task.isCancelled
      for (id, answer) in found {
        do {
          groups[id] = try answer.get().answer
        } catch  where !Task.isCancelled {
          groupsFailed = Self.reason(error)
          if Self.isRefused(error) { isRefused = true }
        } catch {}
      }
      groupsLeft = rest.count
      if isRefused { break }
    }
    groupsLeft = 0
    if isExample { return }
    try? JSONEncoder().encode(groups).write(to: Self.groupsFile, options: .atomic)
  }

  /// With what is known from the suggestions.
  var allGroups: [Question.ID: Answer] { groups.merging(answers) { one, _ in one } }

  /// What Trakt said, and where the pictures are.
  nonisolated struct Told {
    var answer: Answer
    var titles: [Trakt.Listed] = []
    var portraits: [String: URL?] = [:]
  }

  nonisolated static func ask(
    _ questions: ArraySlice<Question>
  ) async -> [(Question.ID, Result<Told, any Error>)] {
    await withTaskGroup { group in
      for question in questions { group.addTask { (question.id, await ask(question)) } }
      var found: [(Question.ID, Result<Told, any Error>)] = []
      for await one in group { found.append(one) }
      return found
    }
  }

  /// Without a connection, or when Trakt has had enough, the others fail too.
  static func isRefused(_ error: any Error) -> Bool {
    error is URLError || (error as? Web.Refused)?.status == 429
  }

  /// Away from the main thread, since it goes through the whole library.
  @concurrent private static func questions(
    _ library: Library, _ answers: [Question.ID: Answer], _ following: Following,
    _ tried: Set<Question.ID>, _ limit: AgeLimit
  ) async -> [Question] {
    library.questions(answers, following, tried: tried, within: limit)
  }

  private nonisolated static func ask(
    _ question: Question
  ) async -> Result<Told, any Error> {
    await Web.part(question.request) {
      let (answer, titles) = try question.read($0, now: .now)
      return Told(answer: answer, titles: titles, portraits: question.portraits(in: $0))
    }
    // One that Trakt does not know has nothing.
    .map { $0 ?? Told(answer: .nothing(now: .now)) }
  }

  /// The names change when Taste is shown, and not under a finger.
  private func follow() {
    followed = library.follow(answers, following)
    suggest()
  }

  func suggest() {
    taste =
      isSuggesting
      ? library.taste(followed, answers, following, year: thisYear, within: limit) : Taste()
  }

  /// Apple lets any app read these two. Being told when they change takes the entitlement for
  /// Family Controls: <https://developer.apple.com/documentation/managedsettings/readingmedia>
  func readLimit() {
    let settings = ManagedSettingsStore()
    let now = AgeLimit(
      film: settings.effectiveMaximumMovieRating, series: settings.effectiveMaximumTVShowRating)
    if now != limit { limit = now }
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
  private static let groupsFile = URL.cachesDirectory.appending(path: "groups.json")

  /// Those that are older than 30 days are deleted, and asked for again.
  func readAnswers() {
    // From the versions before there were names to follow.
    try? FileManager.default.removeItem(at: .cachesDirectory.appending(path: "related.json"))
    if isExample { return }
    groups = Self.read(Self.groupsFile)
    if isSuggesting { answers = Self.read(Self.answersFile) }
  }

  private static func read(_ file: URL) -> [Question.ID: Answer] {
    guard let data = try? Data(contentsOf: file) else { return [:] }
    // One from an older version that cannot be read is written over the next time.
    let all = (try? JSONDecoder().decode([Question.ID: Answer].self, from: data)) ?? [:]
    let new = all.filter { $0.value.asked > .now - 30 * 24 * 60 * 60 }
    if new.count == all.count { return all }
    do {
      try JSONEncoder().encode(new).write(to: file, options: .atomic)
    } catch {
      try? FileManager.default.removeItem(at: file)
    }
    return new
  }

  func forgetGroups() throws {
    groupsTurn += 1
    groups = [:]
    groupsLeft = 0
    groupsFailed = nil
    if !isExample { try Self.delete(Self.groupsFile) }
  }

  func forgetAnswers() throws {
    answersTurn += 1
    answers = [:]
    followed = []
    taste = Taste()
    suggestionsFailed = nil
    if !isExample { try Self.delete(Self.answersFile) }
  }

  private static func delete(_ file: URL) throws {
    do {
      try FileManager.default.removeItem(at: file)
    } catch CocoaError.fileNoSuchFile {
      // It is gone, which is what was asked for.
    }
  }
}

extension Suggestion {
  /// Beside a picture or a symbol. The whole reason is on the page of the title.
  var brief: String {
    let name = lead.nameInText
    return switch lead.kind {
    case .director, .creator: "By \(name)"
    case .writer: "Written by \(name)"
    case .cinematographer: "Filmed by \(name)"
    case .composer: "Music by \(name)"
    case .actor, .person: "With \(name)"
    case .title: "Like \(name)"
    case .series: isInSeries ? "More of \(name)" : "Like \(name)"
    case .studio, .channel: "From \(name)"
    case .language: "In \(name)"
    case .place: "Set in \(name)"
    case .period: "Set in the \(name)"
    case .subject: "About \(name)"
    case .source: "Based on \(name)"
    case .award: "Won the \(name)"
    case .genre, .subgenre, .decade, .country: name
    }
  }

  /// It sounds like a friend, and says no more than what is known. The name it follows stands out.
  var reason: (before: String, name: String, after: String) {
    let liked = from.filter { $0.opinion == .like }
    let known = liked.isEmpty ? from : liked
    let start = liked.isEmpty ? "You have seen" : "You liked"
    let names = known.map(\.work.name)
    let name = lead.nameInText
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
    case .title where known.isEmpty: ("This one is like ", name, ".")
    // It has a thumb up, and nothing that is liked leads to it.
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
    case .writer: (which, name, " wrote this one too.")
    case .cinematographer: (which, name, " filmed this one too.")
    case .composer: (which, name, " wrote the music here too.")
    // One with a thumb up can have a single title.
    case .actor: (which, name, " is in this one too.")
    case .person: (which, name, " worked on this one too.")
    case .genre where names.count == 1:
      (which + "This one is ", name.localizedLowercase, " too.")
    case .subgenre where names.count == 1:
      (which + "Trakt has this one under ", name, " too.")
    case .decade where names.count == 1: (which + "This one is from the ", name, " too.")
    case .genre, .subgenre: ("\(count) ", name.localizedLowercase, " \(many). Try this one.")
    case .decade: ("\(count) \(many) from the ", name, ". Try this one.")
    // Not that it is there to be seen now, which is not known.
    case .channel: (which + "This one was first shown on ", name, " too.")
    case .language: (which + "This one is in ", name, " too.")
    case .place: (which + "This one is set in ", name, " too.")
    case .period: (which + "This one is set in the ", name, " too.")
    case .subject: (which + "This one is about ", name, " too.")
    case .source: (which + "This one is based on ", name, " too.")
    case .award: (which + "This one won the ", name, " too.")
    case .country, .studio: (which + "This one is from ", name, " too.")
    }
  }

  private func spelled(_ count: Int) -> String {
    let words = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
    return words.indices.contains(count - 1) ? words[count - 1] : count.formatted()
  }
}

nonisolated extension Lead {
  /// In a sentence, such as "the Alps". What comes from Wikidata has a small letter there.
  var nameInText: String { Self.openKinds.contains(kind) ? name : shownName }

  /// What a page calls it. Trakt has only its own short names for some.
  var shownName: String {
    switch kind {
    case .genre, .subgenre: Trakt.Group.name(ofSlug: number)
    case .country: Trakt.Group.name(ofCountry: number)
    case .language: Trakt.Group.name(ofLanguage: number)
    // "1940s" is also the name of the films from then.
    case .period: "Set in the \(name)"
    case .place, .subject: name.prefix(1).localizedUppercase + name.dropFirst()
    default: name
    }
  }

  var role: String {
    switch kind {
    case .series: "Series of films"
    case .title: "Similar titles"
    case .director: "Director"
    case .creator: "Creator"
    case .writer: "Writer"
    case .cinematographer: "Cinematographer"
    case .composer: "Composer"
    case .actor: "Actor"
    case .person: "Person"
    case .studio: "Studio"
    case .channel: "Channel"
    case .genre: "Genre"
    case .subgenre: "Subgenre"
    case .decade: "Decade"
    case .country: "Country"
    case .language: "Language"
    case .place: "Place"
    case .subject: "Subject"
    case .source: "Based on"
    case .award: "Award"
    case .period: "Time"
    }
  }

  /// The page with its titles.
  func listing(in library: Library) -> Listing? {
    switch kind {
    case .director, .creator, .writer, .cinematographer, .composer, .actor, .person:
      Int(number).map { .person(Trakt.Person(id: $0, name: name)) }
    case .genre, .subgenre, .decade, .country, .language, .channel: group.map { .group($0) }
    case .studio: .studio(self)
    case .series: .series(self)
    case .place, .subject, .source, .award, .period: .open(self)
    case .title: library.work(of: self).map { .similar($0) }
    }
  }
}
