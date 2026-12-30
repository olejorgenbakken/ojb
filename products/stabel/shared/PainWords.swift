#if OWN
  import SwiftUI

  /// What is said about pain. The words were checked against helsenorge.no and nhs.uk on 2026-12-29, and
  /// a doctor reads them before anyone but the owner gets them.
  enum PainWords {
    private static var isNorway: Bool { Locale.current.region == .norway }

    static let note =
      "Stabel cannot examine or treat pain, or say what causes it. It only changes the training from what is answered here. See a doctor about the pain."
    static let signs = [
      "Numb, tingling or weak",
      "A crack was heard, or it came from a fall or accident",
      "Changed shape, or at an odd angle",
      "Blue, grey, cold, or hot and red",
      "Badly swollen",
      "Cannot be moved, or cannot take weight",
      "Sudden and very strong, or getting worse",
      "Fever, or feeling unwell",
    ]
    static var stop: String {
      let call =
        isNorway
        ? "Call a doctor now, or 116 117 when the doctor is closed. If it seems dangerous, call 113."
        : "Get medical help now. If it seems dangerous, call the local emergency number."
      return
        "\(call) Exercises that use this place are left out until this is changed. Ask the doctor when training can start again."
    }
    /// Before a part is chosen, so that nobody has to look for one first.
    static var chestFirst: String {
      "Chest pain that does not go away: stop and call \(isNorway ? "113" : "the local emergency number") now."
    }
    static var chest: String {
      "Chest pain that does not go away, that spreads to an arm, the neck, jaw, stomach or back, or comes with sweating, nausea, light-headedness or breathlessness: stop and call \(isNorway ? "113" : "the local emergency number") now."
    }
    /// What comes before the list for the back and the neck.
    static func first(for part: String) -> [String] {
      var all: [String] = []
      if part == "lower-back" {
        all.append(
          "Numb around the genitals, anus or inner thighs, trouble with bladder or bowel, or pain, tingling, weakness or numbness in both legs: call \(isNorway ? "113" : "the local emergency number") now."
        )
      }
      if ["lower-back", "upper-back", "neck"].contains(part) {
        all.append(
          "After a fall or accident: keep still and call \(isNorway ? "113" : "the local emergency number")."
        )
      }
      return all
    }
    static func text(_ advice: Pain.Advice) -> String {
      switch advice {
      case .long: "No better after two weeks. See a doctor. Stabel cannot help with the pain."
      case .worse: "Worse again. See a doctor. Stabel cannot help with the pain."
      }
    }
  }

  /// Shown wherever pain is told or followed up.
  struct PainNote: View {
    var body: some View {
      Text(PainWords.note).font(.footnote).foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
  }
  /// The signs, each as a line of its own.
  struct PainSigns: View {
    var part: String
    var body: some View {
      VStack(alignment: .leading, spacing: 10) {
        ForEach(PainWords.first(for: part), id: \.self) { Text($0).fontWeight(.medium) }
        ForEach(PainWords.signs, id: \.self) { sign in
          HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "•").accessibilityHidden(true)
            Text(sign)
          }
        }
      }.fixedSize(horizontal: false, vertical: true)
    }
  }

  extension PainAnswers.Since.How {
    var name: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
  }
  extension Pain {
    /// In the middle of a sentence.
    var place: String { "the \(name.lowercased())" }
  }

  extension Store {
    var painToAsk: Pain? { log.painToAsk(at: .now) }
    var liftToAsk: Lift? { rest == nil ? nil : log.liftToAsk }
    func lifts(using pain: Pain) -> [Lift] { log.lifts(using: pain, in: Library.shared.byID) }

    func answer(_ pain: Pain, isWarned: Bool) {
      let old = pained?.pain.key == pain.key ? pained : nil
      tell(pain) { $0.answer(pain, isWarned: isWarned, at: .now) }
      pained?.whole = old?.whole
      // What Same or Worse did still stands, and the page that asks hangs on it.
      pained?.note = isWarned ? (nil, "Exercises that use \(pain.place) are left out.") : old?.note
    }
    /// What was taken out of the session when the pain was told comes back first, so that what does not
    /// hurt stays.
    func answer(_ pain: Pain, _ told: [String: PainAnswers.Said.How]) {
      let all = lifts(using: pain)
      let whole = pained?.pain.key == pain.key ? pained?.whole : nil
      tell(pain) { log in
        if let whole { log.putBack(whole, at: .now) }
        log.answer(pain, told, at: .now)
      }
      let stay = all.count { log.effect(on: $0, at: .now) != .out }
      pained?.note = (
        "\(stay) of \(all.count) exercises stay",
        "Exercises that were lighter stay at 90% next time."
      )
    }
    func answer(_ pain: Pain, _ since: PainAnswers.Since.How) {
      tell(pain) { $0.answer(pain, since, at: .now) }
      pained?.note = (
        since.name,
        since == .worse
          ? "Exercises that use \(pain.place) are left out."
          : "Nothing changes yet. What was left out stays out, and what was lighter stays lighter."
      )
    }
    func gone(_ pain: Pain) {
      var over = pain
      (over.isGone, over.at) = (true, .now)
      let effects = lifts(using: pain).map { log.effect(on: $0, at: .now) }
      tell(pain) { $0.hurts(over) }
      let all = [
        effects.contains(.out)
          ? "Exercises that were left out start at 80% of the weight from before." : nil,
        effects.contains(.lighter) ? "Exercises that were lighter stay at 90% next time." : nil,
      ].compactMap(\.self)
      pained?.note = (
        "Gone", all.isEmpty ? "The sessions go on as usual." : all.joined(separator: " ")
      )
    }
    func answer(_ lift: Lift, didHurt: Bool) {
      guard let pain = log.hurting.first(where: { $0.effect(on: lift) == .lighter }) else { return }
      tell(pain) { $0.answer(lift, didHurt: didHurt, at: .now) }
      let isDone = log.active?.entries.contains { $0.lift == lift && !$0.isDone } != true
      let isOut = log.effect(on: lift, at: .now) == .out
      pained?.note = (
        nil,
        isOut
          ? "\(lift.name) is left out" : isDone ? "Lighter next time" : "The next set is lighter"
      )
      pained?.isFromSet = true
      if !didHurt { pained = nil }
    }
  }
#endif
