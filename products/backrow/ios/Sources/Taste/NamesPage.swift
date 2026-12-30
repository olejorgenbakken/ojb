import Media
import SwiftUI

/// The names that suggestions follow, by what they are.
nonisolated enum NameGroup: CaseIterable, Hashable {
  case people, titles, studios, genres, subgenres, stories, decades, countries

  var name: String {
    switch self {
    case .people: "People"
    case .titles: "Films and series"
    case .studios: "Studios and channels"
    case .genres: "Genres"
    case .subgenres: "Subgenres"
    case .stories: "Stories and awards"
    case .decades: "Decades"
    case .countries: "Countries and languages"
    }
  }
}

extension NameGroup {
  fileprivate var symbol: String {
    switch self {
    case .people: "person.2"
    case .titles: Work.Kind.film.symbol
    case .studios: Lead.Kind.studio.symbol
    case .genres: Lead.Kind.genre.symbol
    case .subgenres: Lead.Kind.subgenre.symbol
    case .stories: Lead.Kind.subject.symbol
    case .decades: Lead.Kind.decade.symbol
    case .countries: Lead.Kind.country.symbol
    }
  }

  fileprivate init(_ kind: Lead.Kind) {
    self =
      switch kind {
      case .director, .creator, .writer, .cinematographer, .composer, .actor, .person: .people
      case .series, .title: .titles
      case .studio, .channel: .studios
      case .genre: .genres
      case .subgenre: .subgenres
      case .place, .subject, .source, .award, .period: .stories
      case .decade: .decades
      case .country, .language: .countries
      }
  }
}

extension Taste {
  func rows(in group: NameGroup) -> [Row] { rows.filter { NameGroup($0.lead.kind) == group } }
}

/// A group on Taste, with a few of those that are in it.
struct NameGroupLine: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let group: NameGroup
  let rows: [Taste.Row]

  var body: some View {
    HStack {
      Label {
        VStack(alignment: .leading) {
          Text(group.name)
          if ![.people, .titles].contains(group) {
            Text(rows.prefix(3).map(\.lead.shownName).joined(separator: ", "))
              .font(.subheadline).foregroundStyle(Color.grey)
          }
        }
      } icon: {
        Image(systemName: group.symbol)
      }
      Spacer()
      if !size.isAccessibilitySize { pictures }
      Text(rows.count.formatted()).foregroundStyle(Color.grey)
    }
    .accessibilityElement(children: .combine)
  }

  @ViewBuilder private var pictures: some View {
    if group == .people {
      HStack(spacing: -8) {
        ForEach(rows.prefix(4)) { row in
          Portrait(person: row.lead.number, width: 32)
            // One is told from the next, also when both are dark.
            .background { Circle().fill(Color(.secondarySystemGroupedBackground)).padding(-2) }
        }
      }
    } else if group == .titles {
      HStack(spacing: 4) {
        ForEach(rows.prefix(4)) { row in
          // A series of films has no poster of its own.
          if let work = model.library.work(of: row.lead) ?? row.from.first?.work ?? row.works.first
          {
            Poster(work: work, width: 22)
          }
        }
      }
    }
  }
}

/// More from each name in a group.
struct NamesPage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let group: NameGroup
  /// Those that were here when the page was opened, so that no row goes when it is answered.
  @State private var rows: [Taste.Row]?

  var body: some View {
    List {
      ForEach(rows ?? model.taste.rows(in: group), content: row)
    }
    .navigationTitle(group.name)
    .navigationBarTitleDisplayMode(.inline)
    .onAppear { rows = rows ?? model.taste.rows(in: group) }
    .onChange(of: model.limit) { rows = model.taste.rows(in: group) }
  }

  private func row(_ row: Taste.Row) -> some View {
    Section {
      // Posters side by side have no room for the largest text.
      if size.isAccessibilitySize {
        ForEach(row.works.prefix(3)) { work in
          NavigationLink(value: Route.title(work)) { TitleRow(work: work, detail: work.detail) }
            .contextMenu { TitleMenu(work: work) }
        }
      } else {
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(spacing: 12) {
            ForEach(row.works) { work in
              // A list would make one link of them all.
              Button {
                model.open(.title(work))
              } label: {
                // A part of the fourth is seen on the smallest iPhone, so that there is more.
                SeenPoster(work: work, width: 100)
              }
              .buttonStyle(.plain)
              .contextMenu { TitleMenu(work: work) }
            }
          }
          .frame(height: 150)
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
      }
    } header: {
      header(row)
    }
  }

  /// The thumbs are on the page it opens, and behind a hold.
  private func header(_ row: Taste.Row) -> some View {
    let thumb = model.following[row.lead]
    return Button {
      if let listing = row.lead.listing(in: model.library) { model.open(.titles(listing)) }
    } label: {
      HStack {
        LeadPicture(lead: row.lead)
        VStack(alignment: .leading) {
          HStack(spacing: 4) {
            Text(row.lead.shownName).font(.headline)
            if let thumb {
              Image(systemName: thumb == .up ? "hand.thumbsup.fill" : "hand.thumbsdown.fill")
                .imageScale(.small).accessibilityHidden(true)
            }
            Image(systemName: "chevron.right").imageScale(.small)
              .foregroundStyle(Color.grey).accessibilityHidden(true)
          }
          RoleWords(lead: row.lead, liked: row.from.count { $0.opinion == .like })
        }
      }
      .foregroundStyle(Color.primary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .contextMenu { LeadMenu(lead: row.lead) }
    .accessibilityValue(thumb.map { $0 == .up ? "Liked" : "Disliked" } ?? "")
    .textCase(nil)
  }
}
