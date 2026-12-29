import Media
import SwiftUI
import UniformTypeIdentifiers

struct SettingsPage: View {
  @Environment(Model.self) private var model
  @State private var isConnecting = false
  @State private var isAsking = false
  @State private var file: ExportFile?
  @State private var isExporting = false

  var body: some View {
    Form {
      Section {
        if model.trakt == .off {
          Button("Connect Trakt", systemImage: "link") { isConnecting = true }
            .disabled(model.isChangingAccount)
        } else {
          NavigationLink("Trakt", value: Route.trakt)
        }
      } header: {
        Text("Accounts")
      } footer: {
        // Trakt asks for these words: https://developer.trakt.tv/docs/api-use-policy
        Text("Backrow uses Trakt but is not endorsed or certified by Trakt.")
          .foregroundStyle(Color.grey)
      }
      Section("Data") {
        Button("Export", systemImage: "square.and.arrow.up") { Task { await export() } }
        Button("Delete everything", role: .destructive) { isAsking = true }
          .disabled(model.isChangingAccount)
          .confirmationDialog(
            "Delete everything", isPresented: $isAsking, titleVisibility: .visible
          ) {
            Button("Delete everything", role: .destructive) {
              Task { await model.deleteEverything() }
            }
          } message: {
            Text(
              """
              The diary and the library are deleted from this \(UIDevice.current.model), and Trakt \
              is disconnected. Not reversible.
              """)
          }
      }
    }
    .navigationTitle("Settings")
    .sheet(isPresented: $isConnecting) { ConnectSheet() }
    .fileExporter(
      isPresented: $isExporting, document: file, contentType: .json, defaultFilename: "Backrow"
    ) { result in
      file = nil
      if case .failure(let error) = result {
        model.problem = "Not exported. \(Model.reason(error))"
      }
    }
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
