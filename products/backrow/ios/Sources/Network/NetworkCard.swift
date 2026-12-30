import Media
import SwiftUI

/// A part of the network, which opens the whole. On the page of a title it is around that title, and
/// on Taste around the name that ties most of the liked titles together. It is not there when there
/// is nothing to show.
struct NetworkCard: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  var centre: (work: Work, leads: [Lead])?
  @State private var shown: Shown?

  private struct Shown {
    let plan: NetworkPlan
    let chosen: Network.Node.ID
    let sentence: String
    var images: [Network.Node.ID: UIImage] = [:]
  }

  /// What can change it.
  private nonisolated struct Need: Equatable {
    let opinions: Int, leads: [Lead], isLooking: Bool, isSuggesting: Bool
  }

  private var need: Need {
    Need(
      opinions: model.library.titles.count { $0.isSeen && $0.opinion != nil },
      leads: centre?.leads ?? [], isLooking: model.isLooking, isSuggesting: model.isSuggesting)
  }

  var body: some View {
    // A view with nothing in it would never start the task.
    VStack(spacing: 0) {
      if let shown {
        Button {
          model.networkStart = NetworkStart(
            work: centre?.work, leads: centre?.leads ?? [], chosen: shown.chosen)
        } label: {
          VStack(alignment: .leading, spacing: 0) {
            if !size.isAccessibilitySize { map(shown) }
            HStack {
              VStack(alignment: .leading) {
                Text(shown.sentence)
                Text(
                  "\(shown.plan.network.nodes.count.formatted()) titles and names in the network"
                )
                .font(.subheadline).foregroundStyle(Color.grey)
              }
              Spacer(minLength: 0)
              Image(systemName: "chevron.right").imageScale(.small).foregroundStyle(Color.grey)
                .accessibilityHidden(true)
            }
            .padding()
          }
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .background(
          centre == nil ? Color.clear : Color(.secondarySystemBackground),
          in: .rect(cornerRadius: 26)
        )
        .clipShape(.rect(cornerRadius: 26))
      }
    }
    .task(id: need) { await find() }
  }

  private func map(_ shown: Shown) -> some View {
    GeometryReader { space in
      let near = [shown.chosen] + (shown.plan.network[shown.chosen]?.near ?? [])
      NetworkMap(
        plan: shown.plan, chosen: shown.chosen, images: shown.images,
        camera: .showing(near.compactMap { shown.plan.places[$0] }, in: space.size))
    }
    .frame(height: 236)
    .clipped()
    .accessibilityHidden(true)
  }

  private func find() async {
    guard model.isSuggesting, !need.isLooking else {
      if !model.isSuggesting { shown = nil }
      return
    }
    let plan = await NetworkPlan.make(
      model.library, model.allGroups, model.following, of: NetworkPlan.kinds, around: centre)
    if Task.isCancelled { return }
    guard let (chosen, sentence) = start(in: plan.network) else {
      shown = nil
      return
    }
    var new = Shown(plan: plan, chosen: chosen, sentence: sentence)
    new.images = shown?.images ?? [:]
    shown = new
    for id in [chosen] + (plan.network[chosen]?.near ?? []) where new.images[id] == nil {
      let image = await plan.network[id]?.image(from: model.posters, isAsking: true)
      if Task.isCancelled { return }
      if let image { shown?.images[id] = image }
    }
  }

  private func start(in network: Network) -> (Network.Node.ID, String)? {
    if let centre {
      let id = model.library.known(centre.work)?.id ?? centre.work.id
      let ties = (network[id]?.near ?? []).compactMap { network[$0] }.filter { $0.near.count > 1 }
      guard let first = ties.first else { return nil }
      let titles = Set(ties.flatMap(\.near)).count - 1
      let others = ties.count > 1 ? " and \(counted(ties.count - 1, "other", "others"))" : ""
      return (
        id,
        "\(first.name)\(others) \(ties.count > 1 ? "tie" : "ties") it to "
          + "\(counted(titles, "title", "titles")) with an opinion."
      )
    }
    guard let best = model.library.bestTie(in: network) else { return nil }
    let name = best.lead.shownName
    let many = "\(best.titles.formatted()) of the liked titles"
    let sentence =
      switch best.lead.kind {
      case .director: "\(name) directed \(many)."
      case .creator: "\(name) created \(many)."
      case .composer: "\(name) wrote the music for \(many)."
      default: "\(many) are in \(name)."
      }
    return (best.lead.key, sentence)
  }
}
