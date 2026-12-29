import Media
import SwiftUI

/// Puts a title in the diary, or saves it for later.
struct AddSheet: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  let work: Work
  @State private var date = Date.now
  @State private var season = 1
  @State private var episode = 1
  @State private var minutes: Int?
  @State private var isSaving = false

  private var day: Day { Day(date, in: .current) }
  /// What is added: the title itself, or the episode of a series.
  private var watched: Work {
    work.kind == .series ? model.library.episode(episode, season: season, of: work) : work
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
        Section { TitleRow(work: work, detail: work.detail) }
        Section {
          DatePicker(
            work.kind == .game ? "Played" : "Watched", selection: $date, in: ...Date.now,
            displayedComponents: .date
          )
          // The chosen day is filled with this, and has white text in dark mode.
          .tint(Color(.systemGray))
          if work.kind == .series {
            Stepper("Season \(season)", value: $season, in: 0...100)
            Stepper("Episode \(episode)", value: $episode, in: 1...2000)
          }
          if work.kind == .game {
            LabeledContent("Minutes played") {
              TextField("Optional", value: $minutes, format: .number)
                .keyboardType(.numberPad).multilineTextAlignment(.trailing)
            }
          }
        } footer: {
          if isTooLong { Text("At most \(1440.formatted()) minutes in a day") }
        }
        if !model.library.isSavedForLater(work), model.library.lines(of: work).isEmpty {
          Section {
            Button("Save for later", systemImage: "bookmark") {
              save { await model.add(.wanted, to: work) }
            }
          }
        }
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
      }
      .safeAreaBar(edge: .bottom) {
        MainButton(action) {
          save {
            let isAdded = await add()
            if isAdded {
              model.tab = .home
              AccessibilityNotification.Announcement("Added to the diary").post()
            }
            return isAdded
          }
        }
        .disabled(isTooLong)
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
    Task {
      if await change() { dismiss() }
      isSaving = false
    }
  }
}
