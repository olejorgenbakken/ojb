import Media
import OJBTokens
import SwiftUI

/// Puts a title in the diary, or saves it for later.
struct AddSheet: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  private let found: Work
  /// Then the diary is shown afterwards, and a title that is typed can be corrected.
  private let isFromSearch: Bool
  @State private var title: String
  @State private var date = Date.now
  @State private var season: Int?
  @State private var episode: Int?
  @State private var minutes: Int?
  @State private var isSaving = false
  @State private var problem: String?

  init(work: Work, isFromSearch: Bool = false) {
    found = work
    self.isFromSearch = isFromSearch
    _title = State(initialValue: work.name)
  }

  private var isTyped: Bool { isFromSearch && found.numbers.isEmpty }
  private var work: Work {
    if !isTyped { return found }
    return Work(
      id: found.id, kind: found.kind, title: title.trimmingCharacters(in: .whitespacesAndNewlines))
  }
  private var day: Day { Day(date, in: .current) }
  /// What is added: the title itself, or the episode of a series.
  private var watched: Work {
    work.kind == .series
      ? model.library.episode(episode ?? 1, season: season ?? 1, of: work) : work
  }
  private var isReady: Bool {
    if isTooLong || work.name.isEmpty { return false }
    return work.kind != .series
      || (0...9999).contains(season ?? -1) && (1...2000).contains(episode ?? -1)
  }
  private var isTooLong: Bool { (minutes ?? 0) > 1440 }
  private var action: String {
    if work.kind == .game {
      let days = model.library.lines(of: work).map(\.day)
      return days.contains(day) ? "Played again" : "Add to the diary"
    }
    return model.library.wasWatched(watched, on: day) ? "Watched again" : "Add to the diary"
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          if isTyped {
            TextField("Title", text: $title)
          } else {
            TitleRow(work: work, detail: model.library.detail(of: work))
          }
        } header: {
          if isTyped { Text(work.kind.name) }
        }
        Section {
          DatePicker(
            work.kind == .game ? "Played" : "Watched", selection: $date, in: ...Date.now,
            displayedComponents: .date
          )
          // The chosen day is filled with this, and has white text in dark mode.
          .tint(Color(.systemGray))
          if work.kind == .series {
            LabeledContent("Season") { NumberField("Season", $season) }
            LabeledContent("Episode") { NumberField("Episode", $episode) }
          }
          if work.kind == .game {
            LabeledContent("Minutes played") {
              NumberField("Optional", $minutes)
            }
          }
        } footer: {
          if isTooLong {
            Text("At most \(1440.formatted()) minutes in a day").foregroundStyle(Color.grey)
          }
        }
        if !model.library.isSavedForLater(work), model.library.lines(of: work).isEmpty {
          Section {
            Button("Save for later", systemImage: "bookmark") {
              save { await model.add(.wanted, to: work) }
            }
            .disabled(work.name.isEmpty)
          }
        }
        if let problem { Text(problem).foregroundStyle(Color("danger", bundle: .tokens)) }
      }
      // Again when a typed name is corrected to another series that is in the diary.
      .onChange(of: model.library.known(work)?.id, initial: true) {
        guard work.kind == .series else { return }
        let next = model.library.nextEpisode(of: work)
        season = next.season
        episode = next.number
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
      }
      .safeAreaBar(edge: .bottom) {
        MainButton(action) {
          save {
            let isAdded = await add()
            if isAdded {
              if isFromSearch { model.showHome() }
              AccessibilityNotification.Announcement("Added to the diary").post()
            }
            return isAdded
          }
        }
        .disabled(!isReady)
        .padding()
      }
      .disabled(isSaving)
    }
  }

  private func add() async -> Bool {
    if work.kind == .game {
      let time = minutes.flatMap { $0 > 0 ? $0 : nil }
      return await model.add(.played(minutes: time), to: work, on: day)
    }
    return await model.add(
      .watched(), to: watched, series: work.kind == .series ? work : nil, on: day)
  }

  /// Closes when it is saved, and stays when it is not.
  private func save(_ change: @escaping () async -> Bool) {
    isSaving = true
    problem = nil
    Task {
      if await change() {
        dismiss()
      } else {
        // An alert from the page behind is not shown on top of this one.
        problem = model.problem
        model.problem = nil
      }
      isSaving = false
    }
  }
}

private struct NumberField: View {
  let prompt: String
  @Binding var number: Int?

  init(_ prompt: String, _ number: Binding<Int?>) {
    self.prompt = prompt
    _number = number
  }

  var body: some View {
    // Read for each digit. With a format it can wait until the field is left, and a tap on the main
    // button does not leave it.
    TextField(
      prompt,
      text: Binding {
        number.map(String.init) ?? ""
      } set: {
        number = Int($0.prefix(5))
      }
    )
    .keyboardType(.asciiCapableNumberPad).multilineTextAlignment(.trailing)
  }
}
