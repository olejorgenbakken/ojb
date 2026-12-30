import Media
import SwiftUI
import UniformTypeIdentifiers

struct SettingsPage: View {
  @Environment(Model.self) private var model
  @State private var isAsking = false
  @State private var file: ExportFile?
  @State private var isExporting = false

  var body: some View {
    ScrollViewReader { rows in
      form.onAppear {
        // The share sheet can have changed it beside the app.
        model.readMaySearchShared()
        guard let row = model.rowInSettings else { return }
        model.rowInSettings = nil
        rows.scrollTo(row)
      }
    }
  }

  @ViewBuilder private var form: some View {
    @Bindable var model = model
    Form {
      Section {
        // The tint of the app is white in dark mode, as the knob is.
        Toggle("Suggestions", systemImage: "movieclapper", isOn: $model.isSuggesting).tint(.green)
          .id("backrow:suggestions")
        if model.isSuggesting {
          Picker("From", systemImage: "clock", selection: $model.following.reach) {
            ForEach(Following.Reach.allCases, id: \.self) { Text($0.name) }
          }
          Picker("How known", systemImage: "star", selection: $model.following.fame) {
            ForEach(Following.Fame.allCases, id: \.self) { Text($0.name) }
          }
        }
        if let asked = PrivacyText.inApp.asked {
          NavigationLink(value: Route.privacy(asked)) {
            Label(asked.name, systemImage: asked.symbol)
          }
        }
      } footer: {
        Text(about).foregroundStyle(Color.grey)
      }
      Section {
        Toggle(
          "Search at once for what is shared", systemImage: "magnifyingglass",
          isOn: Binding {
            model.maySearchShared
          } set: {
            model.setMaySearchShared($0)
          }
        )
        .tint(.green)
        .id("backrow:shared")
      } footer: {
        Text(
          """
          When it is on, words from pictures, texts and articles shared to Backrow are sent to Trakt. \
          They can be private.
          """
        )
        .foregroundStyle(Color.grey)
      }
      Section {
        Toggle("Haptics", systemImage: "iphone.radiowaves.left.and.right", isOn: $model.hasHaptics)
          .tint(.green)
      }
      if PrivacyText.inApp.isWhole {
        Section {
          NavigationLink(value: Route.privacy(.inApp)) {
            Label("Privacy", systemImage: "hand.raised")
          }
        }
      }
      Section {
        Button("Export", systemImage: "square.and.arrow.up") { Task { await export() } }
          .id("backrow:export")
        Button("Delete everything", systemImage: "trash", role: .destructive) { isAsking = true }
          .id("backrow:delete")
          .confirmationDialog(
            "Delete everything", isPresented: $isAsking, titleVisibility: .visible
          ) {
            Button("Delete everything", role: .destructive) {
              Task { await model.deleteEverything() }
            }
          } message: {
            Text(
              """
              Everything here is deleted from this \(UIDevice.current.model). Not reversible.
              """)
          }
      } footer: {
        // Trakt asks for these words: https://developer.trakt.tv/docs/api-use-policy
        Text(
          """
          Backrow uses Trakt but is not endorsed or certified by Trakt. Places, subjects, \
          sources, awards, times and the pages of studios are from Wikidata. "Describe a film or series" \
          is made from Wikipedia articles by their contributors, \
          [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). The text was changed into \
          numbers and word counts. Its language model is bge-small-en-v1.5 by BAAI, MIT. The articles \
          and licences are [listed at GitHub](https://github.com/olejorgenbakken/ojb/releases/tag/stories-1).
          """
        )
        .foregroundStyle(Color.grey)
      }
    }
    .navigationTitle("Settings")
    .fileExporter(
      isPresented: $isExporting, document: file, contentType: .json, defaultFilename: "Backrow"
    ) { result in
      file = nil
      if case .failure(let error) = result {
        model.problem = "Not exported. \(Model.reason(error))"
      }
    }
  }

  private var about: String {
    let asked =
      "To find suggestions, Trakt is asked about titles that are liked, not liked or seen."
    guard model.isSuggesting, model.limit.isSet else { return asked }
    return """
      \(asked) Suggestions stay within the limits in Screen Time, and titles without an age rating \
      are left out.
      """
  }

  private func export() async {
    do {
      file = ExportFile(data: try await model.export())
      isExporting = true
    } catch {
      model.problem = "Not exported. \(Model.reason(error))"
    }
  }
}

extension Following.Reach {
  var name: String {
    switch self {
    case .lately: "Liked lately"
    case .mixed: "Old and new"
    case .whole: "Everything liked"
    }
  }
}

extension Following.Fame {
  var name: String {
    switch self {
    case .wellKnown: "Well known"
    case .mixed: "Known or not"
    case .lesserKnown: "Lesser known"
    }
  }
}

private nonisolated struct ExportFile: FileDocument {
  static let readableContentTypes = [UTType.json]
  let data: Data

  init(data: Data) { self.data = data }

  init(configuration: ReadConfiguration) throws {
    data = configuration.file.regularFileContents ?? Data()
  }

  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: data)
  }
}
