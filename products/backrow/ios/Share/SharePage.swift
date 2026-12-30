import Media
import SwiftUI
import Vision

/// What another app shared.
struct Given: Sendable {
  let texts: [String]
  let picture: Data?
}

/// Finds the title, and asks what to do with it. The app saves it the next time it is open.
///
/// An address of a title is looked up at once. An article, a text and a picture can be about something private, so
/// the first time it is explained that Trakt gets the words from them. After that they are sent at once, and stand
/// in a field where they can be changed and searched for again.
struct SharePage: View {
  private enum Step: Equatable {
    case reading, explaining, asking, searching
    case found([Trakt.Listed])
    case nothing(String)
  }

  let read: () async -> Given
  let close: () -> Void
  @State private var step = Step.reading
  @State private var words = ""
  @State private var hasField = false
  @State private var isFromPicture = false
  @State private var problem: String?

  var body: some View {
    NavigationStack {
      Group {
        if step == .explaining {
          Explanation(allow: allow)
        } else if !hasField, case .found(let titles) = step, let title = titles.first, titles.count == 1 {
          TitleChoice(title: title, choose: choose)
        } else {
          List {
            if hasField { field }
            results
          }
        }
      }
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

  private var name: String { words.trimmingCharacters(in: .whitespacesAndNewlines) }

  private var field: some View {
    Section {
      TextField("Film or series", text: $words)
        .submitLabel(.search)
        .onSubmit(search)
      Button("Search Trakt", action: search).disabled(name.isEmpty || step == .searching)
    } footer: {
      if isFromPicture {
        Text("Read from the picture, which stays on this device.")
      }
    }
  }

  @ViewBuilder private var results: some View {
    switch step {
    case .explaining, .asking: EmptyView()
    case .reading: Text("Reading").foregroundStyle(Color.grey)
    case .searching: Text("Searching").foregroundStyle(Color.grey)
    case .nothing(let why): Text(why).foregroundStyle(Color.grey)
    case .found(let titles):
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
    switch Shared(text: given.texts.joined(separator: "\n")) {
    case .article(let name)?: words = name
    case let address?:
      step = .searching
      await find(address)
      return
    case nil:
      words = given.texts.lazy.compactMap { Shared.name(in: $0) }.first ?? ""
      if words.isEmpty, let picture = given.picture,
        let name = try? await Self.name(in: picture)
      {
        (words, isFromPicture) = (name, true)
      }
    }
    hasField = true
    if name.isEmpty {
      step = .asking
    } else if Handover.folder.map(Handover.maySearch) ?? false {
      search()
    } else {
      step = .explaining
    }
  }

  private func allow() {
    do {
      guard let folder = Handover.folder else { throw CocoaError(.fileNoSuchFile) }
      try Handover.setMaySearch(true, in: folder)
      search()
    } catch {
      problem = error.localizedDescription
    }
  }

  private func search() {
    guard !name.isEmpty, step != .searching else { return }
    let question = Shared.words(name)
    step = .searching
    Task { await find(question) }
  }

  private func find(_ question: Shared) async {
    do {
      let titles = try question.titles(in: await Web.data(for: question.request))
      step = titles.isEmpty ? .nothing("Not found.") : .found(Array(titles.prefix(10)))
    } catch let error as Web.Refused {
      step = .nothing("\(error.service) answered \(error.status).")
    } catch {
      step = .nothing(
        (error as? URLError)?.isOffline == true ? "Offline." : error.localizedDescription)
    }
    // Another name can be tried when an address leads nowhere.
    if case .nothing = step { hasField = true }
  }

  /// The picture is read on the device, and never sent.
  @concurrent private static func name(in picture: Data) async throws -> String? {
    let lines = try await RecognizeTextRequest().perform(on: picture)
      .sorted { $0.boundingBox.origin.y > $1.boundingBox.origin.y }
      .compactMap { line in
        line.topCandidates(1).first.map {
          (text: $0.string, height: Double(line.boundingBox.height))
        }
      }
    return Shared.name(in: lines)
  }
}

/// Stands there until it is allowed. Close sends nothing.
private struct Explanation: View {
  let allow: () -> Void

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        Text("Trakt gets the words").font(.title2.bold()).accessibilityAddTraits(.isHeader)
        Text(
          """
          When a picture, a Wikipedia article or a short text is shared to Backrow, also a text \
          beside a link, the words found are sent to Trakt at once, every time. They can be private, \
          such as the title of a page.
          """)
        Text("The picture stays on this device. More is in the privacy text in Backrow.")
          .padding(.bottom, 12)
        MainButton("Allow", isWide: true, action: allow)
      }
      .padding()
    }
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
