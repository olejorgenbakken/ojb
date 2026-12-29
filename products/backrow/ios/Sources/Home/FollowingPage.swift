import Media
import SwiftUI

/// Everything that suggestions follow, and how much of each.
struct FollowingPage: View {
  @Environment(Model.self) private var model
  /// Those that were here when the page was opened, so that no row goes when it is changed.
  @State private var rows: [Followed] = []

  var body: some View {
    @Bindable var model = model
    Form {
      Section("Lean towards") {
        Picker("Liked", selection: $model.following.reach) {
          Text("Lately").tag(Following.Reach.lately)
          Text("Mixed").tag(Following.Reach.mixed)
          Text("Whole library").tag(Following.Reach.whole)
        }
        Picker("Suggested", selection: $model.following.fame) {
          Text("Well known").tag(Following.Fame.wellKnown)
          Text("Mixed").tag(Following.Fame.mixed)
          Text("Lesser known").tag(Following.Fame.lesserKnown)
        }
      }
      if !rows.isEmpty {
        Section {
          ForEach(rows) { LevelPicker(followed: $0) }
          Button("Set all to Normal") { model.following.setAllToNormal() }
            .disabled(model.following.changes.isEmpty)
        } header: {
          Text("Names")
        } footer: {
          Text(
            """
            Of five suggestions, More gives up to three, Normal up to two, Less at most one and \
            Off none. This is worked out on this \(UIDevice.current.model) from what is marked. \
            Trakt is asked about these names, but not about those that are off.
            """
          )
          .foregroundStyle(Color.grey)
        }
      }
    }
    .navigationTitle("What suggestions follow")
    .navigationBarTitleDisplayMode(.inline)
    .onAppear(perform: fill)
    .onChange(of: model.followed) { fill() }
  }

  private func fill() {
    let changed = model.following.changes.map { Followed(lead: $0.lead, from: []) }
    for one in model.followed + changed where !rows.contains(where: { $0.id == one.id }) {
      rows.append(one)
    }
  }
}

/// A name, and how much suggestions follow it.
struct LevelPicker: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let followed: Followed

  var body: some View {
    @Bindable var model = model
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    layout {
      VStack(alignment: .leading) {
        Text(followed.lead.shownName)
        Text(detail).font(.subheadline).foregroundStyle(Color.grey)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      // It is read with the choice.
      .accessibilityHidden(true)
      // Outside a form it would show no name of its own.
      Picker(
        "\(followed.lead.shownName). \(detail)", selection: $model.following[followed.lead]
      ) {
        ForEach(Following.Level.allCases, id: \.self) { Text($0.name).tag($0) }
      }
      .pickerStyle(.menu)
      .labelsHidden()
      .fixedSize()
    }
  }

  private var detail: String {
    let titles = followed.from.compactMap { model.library[$0] }
    let liked = titles.count { $0.opinion == .like }
    let count = liked > 0 ? "\(liked.formatted()) liked" : "\(titles.count.formatted()) seen"
    return titles.isEmpty ? followed.lead.role : "\(followed.lead.role). \(count)"
  }
}

extension Text {
  /// The reason, with the name that it follows in bold.
  init(_ suggestion: Suggestion) {
    let reason = suggestion.reason
    let name = Text(reason.name).bold().foregroundStyle(Color.primary)
    self.init("\(reason.before)\(name)\(reason.after)")
  }
}

extension Following.Level {
  var name: String {
    switch self {
    case .more: "More"
    case .normal: "Normal"
    case .less: "Less"
    case .off: "Off"
    }
  }
}
