import Foundation

/// Finds the food that a package is about, from what the camera reads on it. Nothing is chosen by
/// hand, so it waits until one food, or a few that are close, stand out over several frames.
nonisolated struct Package: Sendable {
  /// A line as it was read. The height is compared with the other lines in the same frame.
  struct Line: Hashable, Sendable { var text: String, height: Double }
  struct Match: Equatable, Sendable {
    /// One when it is certain, or else the ones it can be, the likeliest first.
    var foods: [Edible]
    /// The words that led to them, in the order they were read.
    var words: String
  }

  private struct Name { var words: Set<String>, head: Set<String>, others: Set<String> }
  /// The English and the Norwegian name apart, so a package in two languages does not count twice.
  private let foods: [(food: Edible, names: [Name])]
  private let rarity: [String: Double]
  /// By length, for the ones that are read a little wrong.
  private let known: [Int: [[Character]]]
  /// How the words are written in the table, since they are compared without accents.
  private let spelling: [String: String]
  private var meaning: [String: [[(word: String, sure: Double)]]] = [:]
  /// The words with their height. Those up to `small` are ingredients.
  private struct Frame {
    var words: [(word: String, shown: String, weight: Double)] = []
    var small = 0.0
  }
  private var frames: [Frame] = []
  private var steady: (ids: [String], times: Int) = ([], 0)

  init(_ foods: [Edible]) {
    self.foods = foods.map { food in
      // Not the comma in "1,0 %".
      let parts = food.name.split(separator: /,(?!\d)/)
      let english = parts.count
      let other = (food.words ?? "").split(separator: /,(?!\d)/)
      func name(_ parts: ArraySlice<Substring>, _ more: ArraySlice<Substring>) -> Name {
        Name(
          words: Set(Self.words(parts.joined(separator: " , ")).map(\.word)),
          head: Set(Self.words(String(parts.first ?? "")).map(\.word)),
          others: Set(Self.words(more.joined(separator: " , ")).map(\.word)))
      }
      return (food, [name(parts[...], []), name(other.prefix(english), other.dropFirst(english))])
    }
    var counts: [String: Int] = [:]
    for (_, names) in self.foods {
      for word in names.reduce(into: Set<String>(), { $0.formUnion($1.words.union($1.others)) }) {
        counts[word, default: 0] += 1
      }
    }
    spelling = foods.reduce(into: [:]) { result, food in
      let text = food.name + " , " + (food.words ?? "")
      for word in text.lowercased().split(whereSeparator: { !$0.isLetter }) {
        let key = Self.stem(Self.plain(String(word)))
        result[key] = result[key] ?? String(word)
      }
    }
    let all = Double(max(foods.count, 1))
    rarity = counts.reduce(into: [:]) { result, one in
      // A share is the same for many foods and says little alone.
      result[one.key] = one.key.hasSuffix("%") ? 1.5 : log(1 + all / Double(one.value))
    }
    known = Dictionary(grouping: counts.keys.filter { $0.allSatisfy(\.isLetter) }.sorted()) {
      $0.count
    }.mapValues { $0.map(Array.init) }
  }

  /// Takes in one frame. The answer is nothing until it has held for a while.
  mutating func read(_ lines: [Line]) -> Match? {
    let frame = weighed(lines)
    guard !frame.words.isEmpty else { return nil }
    frames.append(frame)
    // The camera may have been on something else first.
    if frames.count > 10 { frames.removeFirst() }
    let (ranked, isCertain, text) = rank()
    let ids = ranked.map(\.id)
    steady = !ids.isEmpty && ids == steady.ids ? (ids, steady.times + 1) : (ids, 1)
    guard !ids.isEmpty, frames.count >= 4, steady.times >= (isCertain ? 3 : 6) else { return nil }
    return Match(foods: ranked, words: text)
  }
  /// Whether there is anything to look for.
  static func hasText(_ lines: [Line]) -> Bool {
    lines.contains { $0.text.contains(where: \.isLetter) }
  }
  /// What a new food could be called when nothing was found: the largest text there was.
  static func title(_ lines: [Line]) -> String {
    let largest = lines.map(\.height).max() ?? 0
    return lines.filter { $0.height > largest * 0.7 && $0.text.contains(where: \.isLetter) }
      .prefix(3).map(\.text).joined(separator: " ")
      .split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }

  // MARK: Reading

  private static let small: Set<String> = [
    "med", "with", "og", "and", "av", "i", "of", "in", "from", "fra", "the", "for", "eller", "or",
    "til", "pa", "per", "a", "en", "et", "fett", "fat", "etc", "mv", "max", "maks", "type", "typ",
    "och", "tilsatt", "added", "som", "at", "kg", "g", "l", "ml", "dl", "cl", "stk", "cm", "mnd",
    "liter", "gram", "pack", "pk",
  ]
  /// How a food in the table was prepared, which a package seldom says.
  private static let silent = stems([
    "ra", "raw", "uncooked", "torr", "dry", "unspecified", "uspesifisert", "industrially", "made",
    "kjopt", "norsk", "norwegian", "imported", "importert", "naturell", "plain", "vitamin",
    // Said about anything, so it finds nothing alone.
    "vegansk", "vegan", "vegetar", "vegetarian", "okologisk", "organic",
  ])
  private static let prepared = stems([
    "kokt", "cooked", "boiled", "stekt", "fried", "roasted", "ovnsstekt", "simmered", "prepared",
    "tilberedt", "baby", "barnemat", "hjemmebakt", "hjemmelaget", "home", "grilled", "grillet",
    "trukket", "restaurant",
  ])
  private static func stems(_ words: [String]) -> Set<String> { Set(words.map(stem)) }
  private static func plain(_ text: String) -> String {
    text.lowercased().replacing(/[æä]/, with: "e").replacing("ø", with: "o")
      .folding(options: .diacriticInsensitive, locale: nil)
  }
  /// The same word in one form, so that "grovt" and "grove" are one.
  private static func stem(_ word: String) -> String {
    guard word.count >= 5 else { return word }
    let endings = ["ene", "es", "er", "et", "en", "e", "t", "r", "s"]
    let ending =
      endings.first { ending in
        // The last letter belongs to "gulrot", and not to "grovt".
        word.hasSuffix(ending) && word.count - ending.count >= 4
          && (ending != "t" || !"aeiou".contains(word.dropLast().last!))
      } ?? ""
    return String(word.dropLast(ending.count))
  }
  /// The words, with a share as "1.5%" and what is left out as "!sukker", and as they were written.
  private static func words(_ text: String) -> [(word: String, shown: String)] {
    var words: [(word: String, shown: String)] = []
    var without: String?
    let split = text.lowercased().replacing(/(\d),(\d)/) { "\($0.1).\($0.2)" }
      .replacing(/(\d)\s*%/) { "\($0.1)% " }
      .matches(of: /\d+(?:\.\d+)?%?|\p{L}+|,/).map { String($0.0) }
    for shown in split {
      var word = plain(shown)
      if ["uten", "utan", "uden", "without"].contains(word) {
        without = shown
      } else if word == "," {
        without = nil
      } else if word.first?.isNumber == true {
        guard word.hasSuffix("%"), let share = Double(word.dropLast()) else { continue }
        words.append(("\(share)%", share.formatted() + " %"))
      } else if ["free", "fri", "fritt", "frie"].contains(word), let last = words.popLast() {
        words.append(("!" + last.word, last.shown + " " + shown))
      } else if word.count == 1 || small.contains(word) {
        continue
      } else {
        let ending = ["fritt", "frie", "fri"].first {
          word.hasSuffix($0) && word.count > $0.count + 3
        }
        word = stem(String(word.dropLast(ending?.count ?? 0)))
        words.append(
          ending != nil
            ? ("!" + word, shown) : without.map { ("!" + word, $0 + " " + shown) } ?? (word, shown))
        without = nil
      }
    }
    return words
  }
  /// What is worth reading on a package, by size. Ingredients, addresses and slogans are small, long
  /// or full of commas.
  private func weighed(_ lines: [Line]) -> Frame {
    var frame = Frame()
    for line in lines {
      let plain = Self.plain(line.text)
      if ["ingredi", "neringsinnhold", "neringsdeklar", "nutrition", "innehall"].contains(
        where: plain.contains)
      {
        frame.small = line.height * 1.2
      }
      guard line.text.count { $0 == "," } < 3, line.text.split(separator: " ").count <= 7,
        !plain.contains("www"), !plain.contains("@")
      else { continue }
      frame.words += Self.words(line.text).map { ($0.word, $0.shown, line.height) }
    }
    return frame
  }

  /// What a word that was read can stand for: itself, its two parts, or one that is nearly the same.
  private func meanings(of word: String, written: String) -> [[(word: String, sure: Double)]] {
    let isWithout = word.hasPrefix("!")
    let letters = Array(isWithout ? word.dropFirst() : word[...])
    var all: [[(word: String, sure: Double)]] = rarity[word] == nil ? [] : [[(word, 1)]]
    guard letters.count >= 5, !word.hasSuffix("%") else { return all }
    if isWithout {
      if all.isEmpty, let near = near(letters), rarity["!" + near] != nil {
        all.append([("!" + near, 0.8)])
      }
      return all
    }
    func real(_ part: ArraySlice<Character>) -> String? {
      let part = Self.stem(String(part))
      guard part.count >= 3, !Self.small.contains(part) else { return nil }
      return rarity[part] == nil ? nil : part
    }
    let whole = Array(written)
    if whole.count >= 7 {
      cuts: for cut in (3...whole.count - 3).reversed() {
        guard let first = real(whole[..<cut]) else { continue }
        // "Kylling-filet", and "skog-s-bær" with a letter between.
        for skip in 0...1 where skip == 0 || "se".contains(whole[cut]) {
          if let last = real(whole[(cut + skip)...]) {
            all.append([(first, 0.9), (last, 0.9)])
            break cuts
          }
        }
      }
    }
    if all.isEmpty {
      if letters.count >= 6, let near = near(letters) { return [[(near, 0.8)]] }
      // The end of a Norwegian word says what it is.
      for cut in 3..<max(3, whole.count - 3) {
        if let last = real(whole[cut...]), last.count >= 4 { return [[(last, 0.5)]] }
      }
    }
    return all
  }
  /// The commonest of those that are one letter away is the likeliest.
  private func near(_ letters: [Character]) -> String? {
    (letters.count - 1...letters.count + 1).flatMap { known[$0] ?? [] }
      .filter { Self.isNear(letters, $0) }.map { String($0) }
      .min { (rarity[$0]!, $0) < (rarity[$1]!, $1) }
  }
  /// One letter wrong, missing or too many.
  private static func isNear(_ a: [Character], _ b: [Character]) -> Bool {
    let start = zip(a, b).prefix { $0 == $1 }.count
    let (left, right) = (a.dropFirst(start), b.dropFirst(start))
    let end = zip(left.reversed(), right.reversed()).prefix { $0 == $1 }.count
    return max(left.count, right.count) - end <= 1
  }

  // MARK: Choosing

  private mutating func rank() -> ([Edible], isCertain: Bool, words: String) {
    // How large a word is and how often it was read, over the frames there are.
    var seen: [String: Double] = [:]
    var order: [String] = []
    var written: [String: String] = [:]
    // Compared over all the frames, since the name itself is missing from some of them.
    let highest = frames.flatMap(\.words).map(\.weight).max() ?? 1
    let small = max(frames.map(\.small).max() ?? 0, highest * 0.2)
    for frame in frames.map({ $0.words.filter { $0.weight > small } }) {
      var here: [String: Double] = [:]
      var index = 0
      while index < frame.count {
        var one = frame[index]
        index += 1
        // A name can be broken in two, by a line or by how it was read.
        if index < frame.count, rarity[one.word + frame[index].word] != nil {
          one = (
            one.word + frame[index].word, one.shown + frame[index].shown,
            min(one.weight, frame[index].weight)
          )
          index += 1
        }
        here[one.word] = max(here[one.word] ?? 0, one.weight)
        if written.updateValue(one.shown, forKey: one.word) == nil { order.append(one.word) }
      }
      for (word, weight) in here {
        seen[word, default: 0] += weight / highest / Double(frames.count)
      }
    }
    let largest = seen.values.max() ?? 0
    // What was read in few of the frames is a slip.
    let read = order.compactMap { word -> Read? in
      guard let weight = seen[word], weight > 0.1 else { return nil }
      let all = meaning[word] ?? meanings(of: word, written: Self.plain(written[word]!))
      meaning[word] = all
      let worth = all.map { $0.reduce(0) { $0 + rarity[$1.word]! * $1.sure } }.max()
      return worth.map {
        // One that was read a little wrong is shown as it is in the table.
        let isRight = all.count > 1 || all[0].count > 1 || all[0][0].word == word
        let shown = isRight ? written[word]! : spelling[all[0][0].word] ?? written[word]!
        return Read(word: word, shown: shown, weight: weight, meanings: all, worth: $0 * weight)
      }
    }
    let hasShare = read.contains { $0.isShare }
    let told = read.filter { !$0.isShare }.reduce(0) { $0 + $1.worth }
    let without = read.flatMap(\.meanings).joined().map(\.word).filter { $0.hasPrefix("!") }
      .map { String($0.dropFirst()) }

    var ranks: [Rank] = []
    for (food, names) in foods {
      // One with sugar is not the one without.
      if names.contains(where: { !$0.words.isDisjoint(with: without) }) { continue }
      var best: Rank?
      for name in names {
        var (hits, held, words): (Set<String>, Set<String>, Set<String>) = ([], [], [])
        var (score, explained, main) = (0.0, 0.0, 0.0)
        for one in read {
          var value = 0.0
          for meaning in one.meanings {
            let found = meaning.filter {
              name.words.contains($0.word) || name.others.contains($0.word)
            }
            let all = meaning.reduce(0) { $0 + rarity[$1.word]! }
            let part = found.reduce(0) { $0 + rarity[$1.word]! * $1.sure } / all
            // "Juice" alone is not much of "appelsinjuice".
            let worth = one.worth * part * (found.count == meaning.count ? 1 : 0.5)
            hits.formUnion(found.map(\.word))
            // A word that was read once is not what makes it certain.
            if one.weight > largest * 0.3 { held.formUnion(found.map(\.word)) }
            value = max(value, worth)
          }
          guard value > 0 else { continue }
          words.insert(one.word)
          score += value
          if !one.isShare, !Self.silent.contains(one.word) {
            explained += value
            main = max(main, one.weight)
          }
        }
        guard explained > 0 else { continue }
        var missing = 0.0
        for word in name.words where !hits.contains(word) {
          let part =
            Self.silent.contains(word)
            ? 0.02
            : Self.prepared.contains(word) ? 0.5 : word.hasSuffix("%") && hasShare ? 1.5 : 0.3
          missing += part * rarity[word]! * largest
        }
        score *= score / (score + missing)
        // The order the words are added in must not decide between two that are equal.
        score = (score * 10_000).rounded() / 10_000
        let isSpecial = names.contains {
          $0.words.subtracting(hits).contains { $0.hasPrefix("!") || Self.prepared.contains($0) }
        }
        if score > best?.score ?? 0 {
          best = Rank(
            food: food, score: score, words: words, size: main / largest,
            isWhole: !name.head.isDisjoint(with: held) && !isSpecial && missing < explained * 0.25
              && explained > told * 0.8,
            isNamed: (name.head.isDisjoint(with: hits)
              || name.head.subtracting(hits).isSubset(of: Self.silent))
              && read.contains { one in
                // "Gulrøtter" has a letter more than "gulrot".
                let last = one.word.suffix(2)
                let single = Set(last).count == 1 ? String(one.word.dropLast()) : one.word
                return words.contains(one.word) && one.weight > largest * 0.5
                  && [one.word, single].contains {
                    name.words.contains($0) || name.others.contains($0)
                  }
              })
        }
      }
      if let best { ranks.append(best) }
    }
    ranks.sort {
      ($1.score, $0.food.name.count, $0.food.id) < ($0.score, $1.food.name.count, $1.food.id)
    }
    // A small word on a package that is about something else, such as the scent of a soap.
    guard let first = ranks.first, first.size > 0.51 else { return ([], false, "") }
    let isCertain =
      first.isWhole && first.size > 0.64
      && (ranks.dropFirst().first?.score ?? 0) < first.score * 0.8
    let main = read.filter { first.words.contains($0.word) }.max { $0.worth < $1.worth }?.word
    let close = ranks.prefix { $0.score > first.score * 0.55 }
      .filter { food in main.map(food.words.contains) == true }.prefix(5)
    // A brand on its own finds the one food in the table that names it. A part of a word, or of the
    // name of the food, is not enough: "hvitløksbaguett" is no garlic, and "Dove" no Dover sole.
    if !isCertain, close.count == 1 {
      guard first.isNamed else { return ([], false, "") }
      let words = frames.flatMap(\.words).filter { first.words.contains($0.word) }
      guard (words.map(\.weight).max() ?? 0) > highest * 0.85 else { return ([], false, "") }
    }
    var text = ""
    for one in read where first.words.contains(one.word) && !text.contains(one.shown) {
      text += (text.isEmpty ? "" : " ") + one.shown
    }
    return (
      isCertain ? [first.food] : close.map(\.food), isCertain,
      text.prefix(1).uppercased() + text.dropFirst()
    )
  }
  /// A word on the package, with what it can mean and how much it says.
  private struct Read {
    var word: String, shown: String, weight: Double
    var meanings: [[(word: String, sure: Double)]], worth: Double
    var isShare: Bool { word.hasSuffix("%") }
  }
  private struct Rank {
    var food: Edible, score: Double, words: Set<String>, size: Double
    /// Nothing much on the package or in the name of the food is left over.
    var isWhole: Bool
    /// A word was read as it stands in the table, and it is not a part of what the food is called.
    var isNamed: Bool
  }
}
