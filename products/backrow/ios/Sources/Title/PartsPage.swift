import Media
import SwiftUI

/// What a title is made of, in groups: to say what stood out, or to go on to more like it.
struct PartsPage: View {
  @Environment(Model.self) private var model
  let work: Work
  let leads: [Lead]
  let isAnswering: Bool

  private struct Part: Identifiable {
    var id: String { name }
    let name: String, symbol: String
    let leads: [Lead]
  }

  var body: some View {
    List {
      ForEach(parts) { part in
        Section {
          ForEach(part.leads, content: row)
        } header: {
          Heading(name: part.name, symbol: part.symbol)
        }
      }
      if isAnswering {
        Section {
        } footer: {
          Text("A like suggests more of it, a dislike less. It counts for every title.")
            .foregroundStyle(Color.grey)
        }
      }
    }
    .navigationTitle(isAnswering ? "What stood out" : "More like this")
    .navigationSubtitle(work.name)
    .navigationBarTitleDisplayMode(.inline)
  }

  private var parts: [Part] {
    // One who did two things has one row, since the thumb is the same.
    let rows = leads.filter { lead in leads.first { $0.key == lead.key } == lead }
    let part = { (name: String, symbol: String, kinds: Set<Lead.Kind>) in
      Part(name: name, symbol: symbol, leads: rows.filter { kinds.contains($0.kind) })
    }
    return [
      part("Made by", "person.2", Lead.people.subtracting([.actor])),
      part("Cast", Lead.Kind.actor.symbol, [.actor]),
      part("Series of films", Lead.Kind.series.symbol, [.series]),
      part("Genres", Lead.Kind.genre.symbol, [.genre]),
      part("Subgenres", Lead.Kind.subgenre.symbol, [.subgenre]),
      part("Story", Lead.Kind.subject.symbol, Lead.storyKinds),
      part("Awards", Lead.Kind.award.symbol, [.award]),
      part("Studios", Lead.Kind.studio.symbol, [.studio]),
      part("When and where", Lead.Kind.decade.symbol, [.decade, .country, .language, .channel]),
    ].filter { !$0.leads.isEmpty }
  }

  @ViewBuilder private func row(_ lead: Lead) -> some View {
    if isAnswering {
      LeadRow(lead: lead, place: .group(roles: roles(of: lead)))
    } else if let listing = lead.listing(in: model.library) {
      NavigationLink(value: Route.titles(listing)) {
        if let role = roles(of: lead) {
          ValueRow(lead.shownName, role)
        } else if lead.isGenre {
          Label(lead.shownName, systemImage: lead.symbol)
        } else {
          Text(lead.shownName)
        }
      }
      .contextMenu { LeadMenu(lead: lead) }
    }
  }

  /// "Director, Writer", or "Place". The heading says it for the rest.
  private func roles(of lead: Lead) -> String? {
    if Lead.storyKinds.contains(lead.kind) { return lead.role }
    guard lead.isPerson, lead.kind != .actor else { return nil }
    return leads.filter { $0.key == lead.key }.map(\.role).joined(separator: ", ")
  }
}
