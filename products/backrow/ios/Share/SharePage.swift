import Media
import SwiftUI
import Vision

/// What another app shared.
struct Given: Sendable {
  let texts: [String]
  let picture: Data?
}

/// Finds the title, and asks what to do with it. The app saves it the next time it is open.
struct SharePage: View {
  private enum Step {
    case looking
    case choosing([Trakt.Listed])
    case nothing(String)
  }

  let read: () async -> Given
  let close: () -> Void
  @State private var step = Step.looking
  @State private var problem: String?

  var body: some View {
    NavigationStack {
      Group {
        switch step {
        case .looking: Text("Searching").foregroundStyle(Color.grey)
        case .nothing(let why):
          ContentUnavailableView(
            "Not found", systemImage: "magnifyingglass", description: Text(why))
        case .choosing(let titles):
          if titles.count == 1 {
            TitleChoice(title: titles[0], choose: choose)
          } else {
            List {
              Section {
                ForEach(titles) { title in
                  NavigationLink {
                    TitleChoice(title: title, choose: choose)
                  } label: {
                    HStack {
                      Picture(address: title.poster, width: 44)
                      VStack(alignment: .leading) {
                        Text(title.work.name)
                        Text(title.work.detail).font(.subheadline).foregroundStyle(Color.grey)
                      }
                    }
                  }
                }
              } header: {
                Text("Which one?").textCase(nil)
              }
            }
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .navigationTitle("Backrow")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Close", systemImage: "xmark", action: close)
        }
      }
    }
    .tint(.primary)
    .alert(
      "Not saved",
      isPresented: Binding {
        problem != nil
      } set: {
        if !$0 { problem = nil }
      }
    ) {
    } message: {
      Text(problem ?? "")
    }
    .task { await look() }
  }

  private func choose(_ choice: Handover.Choice, _ work: Work) {
    do {
      guard let folder = Handover.folder else { throw CocoaError(.fileNoSuchFile) }
      try Handover(choice, work, date: .now).put(in: folder)
      close()
    } catch {
      problem = error.localizedDescription
    }
  }

  private func look() async {
    let given = await read()
    do {
      var questions = given.texts.compactMap { Shared(text: $0) }
      if questions.isEmpty, let picture = given.picture {
        questions = try await Self.names(in: picture).map(Shared.words)
      }
      // A number says exactly which one, and words can find several.
      questions = questions.filter(\.isExact) + questions.filter { !$0.isExact }
      for question in questions {
        let titles = try question.titles(in: await Web.data(for: question.request))
        if !titles.isEmpty {
          step = .choosing(Array(titles.prefix(10)))
          return
        }
      }
      step = .nothing(
        questions.isEmpty
          ? "Nothing in it names a film or a series."
          : "Trakt has no film or series with that name.")
    } catch let error as Web.Refused {
      step = .nothing("\(error.service) answered \(error.status).")
    } catch {
      step = .nothing(
        (error as? URLError)?.isOffline == true ? "Offline." : error.localizedDescription)
    }
  }

  /// The picture is read on the device, and never sent.
  @concurrent private static func names(in picture: Data) async throws -> [String] {
    let lines = try await RecognizeTextRequest().perform(on: picture)
      .sorted { $0.boundingBox.origin.y > $1.boundingBox.origin.y }
      .compactMap { line in
        line.topCandidates(1).first.map {
          (text: $0.string, height: Double(line.boundingBox.height))
        }
      }
    return Shared.names(in: lines)
  }
}

private struct TitleChoice: View {
  let title: Trakt.Listed
  let choose: (Handover.Choice, Work) -> Void

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        HStack(spacing: 16) {
          Picture(address: title.poster, width: 96)
          VStack(alignment: .leading) {
            Text(title.work.name).font(.title2.bold())
            Text(title.work.detail).foregroundStyle(Color.grey)
          }
          .accessibilityElement(children: .combine)
        }
        .padding(.bottom, 8)
        MainButton("Save for later", isWide: true) { choose(.later, title.work) }
        Button {
          choose(.seen, title.work)
        } label: {
          Text("Mark as seen").frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .controlSize(.large)
      }
      .padding()
    }
  }
}

/// The poster, or a still shape where it would be.
private struct Picture: View {
  let address: URL?
  let width: CGFloat
  @State private var image: UIImage?

  var body: some View {
    RoundedRectangle(cornerRadius: 8)
      .fill(Color(.secondarySystemFill))
      .overlay {
        if let image {
          Image(uiImage: image).resizable().scaledToFill().accessibilityIgnoresInvertColors()
        }
      }
      .aspectRatio(2 / 3, contentMode: .fit)
      .frame(width: width)
      .clipShape(.rect(cornerRadius: 8))
      .accessibilityHidden(true)
      .task {
        guard let address else { return }
        image = (try? await Web.data(for: URLRequest(url: address))).flatMap { UIImage(data: $0) }
      }
  }
}
