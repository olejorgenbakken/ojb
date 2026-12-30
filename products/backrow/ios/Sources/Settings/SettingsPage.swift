import Media
import SwiftUI
import UniformTypeIdentifiers

struct SettingsPage: View {
  @Environment(Model.self) private var model
  @State private var isAsking = false
  @State private var file: ExportFile?
  @State private var isExporting = false

  var body: some View {
    @Bindable var model = model
    Form {
      Section {
        // The tint of the app is white in dark mode, as the knob is.
        Toggle("Suggestions", systemImage: "movieclapper", isOn: $model.isSuggesting).tint(.green)
        if model.isSuggesting {
          Picker("From", systemImage: "clock", selection: $model.following.reach) {
            ForEach(Following.Reach.allCases, id: \.self) { Text($0.name) }
          }
          Picker("How known", systemImage: "star", selection: $model.following.fame) {
            ForEach(Following.Fame.allCases, id: \.self) { Text($0.name) }
          }
        }
        NavigationLink(value: Route.asked) {
          Label("What Trakt is asked", systemImage: "questionmark.circle")
        }
      } footer: {
        Text(about).foregroundStyle(Color.grey)
      }
      Section {
        Toggle("Haptics", systemImage: "iphone.radiowaves.left.and.right", isOn: $model.hasHaptics)
          .tint(.green)
      }
      Section {
        Button("Export", systemImage: "square.and.arrow.up") { Task { await export() } }
        Button("Delete everything", systemImage: "trash", role: .destructive) { isAsking = true }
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
          sources, awards, times and the pages of studios are from Wikidata.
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

struct AskedPage: View {
  var body: some View {
    Form {
      Section {
        Text(
          """
          Trakt is asked up to 60 questions at a time, about films and series that are liked, not \
          liked, seen without an opinion, or marked "More like this", and about the people, \
          studios, genres, subgenres, decades, countries, languages, channels and lists they lead \
          to. People, studios and series of films that are disliked are asked about too. Up to 12 \
          of the questions are about titles with the same place, subject, source, award or time, \
          by their numbers at IMDb. Trakt can guess an interest from them. The pages of suggested \
          titles are fetched before they are opened. The network asks up to 100 more each time it \
          is opened or changed, about titles that are liked or disliked. In the posters to choose \
          from, Trakt is sometimes asked for a genre or a decade that much is marked in.
          """)
      } header: {
        Heading(name: "To find suggestions")
      }
      Section {
        Text(
          """
          Trakt still gets searches, filters, the pages that are opened, and which \
          posters and pictures of people are fetched. The filters for genre, subgenre, \
          country, language and channel in History ask Trakt about seen titles, up to \
          300 at a time. The page of a place, a subject, a source, an award or a time \
          asks for its titles by their numbers at IMDb, 24 at a time as it is scrolled.
          """)
      } header: {
        Heading(name: "When suggestions are off")
      }
      Section {
        Text("Trakt gets no name, but the internet address of this \(UIDevice.current.model).")
      } header: {
        Heading(name: "Who is asking")
      }
    }
    .navigationTitle("What Trakt is asked")
    .navigationBarTitleDisplayMode(.inline)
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
