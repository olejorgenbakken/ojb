import SwiftUI

/// The same text that is published, so the two never differ.
struct PrivacyPage: View {
  private struct Part: Identifiable {
    var id: Int, title: String, lines: [String]
  }
  private let parts: [Part] = {
    let text = Bundle.main.url(forResource: "privacy", withExtension: "md")
      .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    return (text ?? "").components(separatedBy: "\n#").enumerated().map { at, part in
      var lines = part.split(separator: "\n").map(String.init)
      let title = lines.removeFirst().trimmingCharacters(in: ["#", " "])
      return Part(
        id: at, title: at == 0 ? "" : title,
        lines: lines.map { $0.hasPrefix("- ") ? String($0.dropFirst(2)) : $0 })
    }
  }()
  var body: some View {
    List(parts) { part in
      Section {
        ForEach(part.lines, id: \.self) { Text($0) }
      } header: {
        if !part.title.isEmpty { Text(part.title).foregroundStyle(.secondary) }
      }
    }.navigationTitle("Privacy").navigationBarTitleDisplayMode(.inline)
  }
}
