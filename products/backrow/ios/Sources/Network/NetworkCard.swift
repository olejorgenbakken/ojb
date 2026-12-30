import Media
import SwiftUI

/// A part of the network, which opens the whole. On the page of a title it is around that title, and
/// on Taste around the name that ties most of the liked titles together.
struct NetworkCard: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let start: NetworkStart

  var body: some View {
    Button {
      model.openNetwork(start)
    } label: {
      VStack(alignment: .leading, spacing: 0) {
        if !size.isAccessibilitySize { map }
        NetworkWords(
          name: start.sentence,
          detail: "\(start.plan.network.nodes.count.formatted()) titles and names in the network"
        )
        .padding()
      }
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .background(
      start.place == .taste ? Color.clear : Color(.secondarySystemBackground),
      in: .rect(cornerRadius: 26)
    )
    .clipShape(.rect(cornerRadius: 26))
  }

  private var map: some View {
    GeometryReader { space in
      NetworkMap(
        plan: start.plan, chosen: start.chosen, images: start.images,
        camera: start.plan.camera(around: start.chosen, in: space.size, below: 0))
    }
    .frame(height: 236)
    .clipped()
    .accessibilityHidden(true)
  }
}

/// The way into the network from the page of a name, where the posters are what matters.
struct NetworkRow: View {
  @Environment(Model.self) private var model
  /// Nothing until it is found, or when no title with an opinion has the name. The row has its place
  /// all the same, so that the posters under it stay where they are.
  let start: NetworkStart?

  var body: some View {
    Button {
      if let start { model.openNetwork(start) }
    } label: {
      NetworkWords(name: "The network", detail: start?.sentence ?? "Shows titles with an opinion")
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .disabled(start == nil)
  }
}

private struct NetworkWords: View {
  let name: String, detail: String

  var body: some View {
    HStack {
      VStack(alignment: .leading) {
        Text(name)
        Text(detail).font(.subheadline).foregroundStyle(Color.grey)
      }
      Spacer(minLength: 0)
      Image(systemName: "chevron.right").imageScale(.small).foregroundStyle(Color.grey)
        .accessibilityHidden(true)
    }
  }
}
