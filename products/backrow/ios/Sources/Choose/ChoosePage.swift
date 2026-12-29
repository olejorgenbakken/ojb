import Media
import OJBTokens
import SwiftUI

/// Where what is already seen is marked, many in a row. It never asks for an opinion.
struct ChoosePage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  @AppStorage("hasClosedTraktHint") private var hasClosedTrakt = false
  @State private var chooser = Chooser()
  @State private var isConnecting = false

  private var columns: [GridItem] {
    size.isAccessibilitySize
      ? [GridItem()] : [GridItem(.adaptive(minimum: 104), spacing: 8, alignment: .top)]
  }

  private var seen: Int { model.library.seenCount }
  private var hasMarked: Bool { seen > (chooser.before?.seenCount ?? seen) }

  var body: some View {
    let choices = chooser.choices
    ScrollView {
      if model.trakt == .off, !hasClosedTrakt { trakt }
      LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
        ForEach(choices.batches) { batch in
          Section {
            ForEach(batch.titles) { ChoiceCell(work: $0.work) }
          } header: {
            Text(chooser.name(of: batch.group)).font(.title2.weight(.semibold))
              .padding(.top).accessibilityAddTraits(.isHeader)
          }
        }
        if chooser.failure == nil, !choices.isAtEnd { waiting(after: choices.batches.count) }
      }
      .padding(.horizontal)
      end(choices)
    }
    // Another filter begins at the top.
    .id(chooser.question)
    .safeAreaBar(edge: .top) { filters }
    .navigationTitle("What is seen")
    .navigationSubtitle("\(seen.formatted()) seen")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        if hasMarked {
          Button {
            model.homePath = model.library.unanswered.isEmpty ? [] : [.chosen]
          } label: {
            Text("Done").foregroundStyle(Color("backrow/on-brand", bundle: .tokens))
          }
          .buttonStyle(.glassProminent)
          .tint(Color("backrow/brand", bundle: .tokens))
        } else {
          Button("Done") { model.homePath = [] }
        }
      }
    }
    .sheet(isPresented: $isConnecting) { ConnectSheet() }
    .onAppear { chooser.open(model.library) }
    .task { await chooser.fetchGenres() }
  }

  private var trakt: some View {
    HStack {
      Text("Seen titles can be fetched from Trakt.").font(.subheadline)
      Spacer()
      Button("Connect") { isConnecting = true }.buttonStyle(.glass)
      Button("Close", systemImage: "xmark") { hasClosedTrakt = true }
        .labelStyle(.iconOnly).buttonStyle(.plain).frame(minWidth: 44, minHeight: 44)
    }
    .padding(.horizontal)
  }

  /// Still shapes where the next ones will be. The first of them to be seen asks for more.
  private func waiting(after count: Int) -> some View {
    ForEach((0..<12).map { "\(count) \($0)" }, id: \.self) { _ in
      RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemFill))
        .aspectRatio(size.isAccessibilitySize ? 5 : 2 / 3, contentMode: .fit)
        .onAppear { chooser.grow(for: model) }
        .accessibilityHidden(true)
    }
  }

  @ViewBuilder private func end(_ choices: Choices) -> some View {
    if let failure = chooser.failure {
      VStack(alignment: .leading) {
        Text("The posters come from Trakt. \(failure)")
        HStack {
          Button("Retry") { chooser.retry(for: model) }
          Button("Add by hand") { model.tab = .search }
        }
        .buttonStyle(.glass)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding()
    } else if choices.isAtEnd {
      VStack(alignment: .leading) {
        Text(choices.batches.isEmpty ? "No titles match." : "No more titles.")
        if chooser.question.filter != Trakt.Group() {
          Button("Clear filters") { chooser.question.filter = Trakt.Group() }.buttonStyle(.glass)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding()
    }
  }

  private var filters: some View {
    HStack {
      Picker("Kind", selection: $chooser.question.kinds) {
        ForEach(Chooser.Kinds.allCases, id: \.self) { Text($0.name) }
      }
      .pickerStyle(.segmented)
      Menu {
        Picker("Genre", selection: $chooser.question.filter.genre) {
          Text("Any genre").tag(String?.none)
          ForEach(chooser.genres, id: \.slug) { Text($0.name).tag(Optional($0.slug)) }
        }
        .pickerStyle(.menu)
        Picker("Decade", selection: $chooser.question.filter.decade) {
          Text("Any decade").tag(Int?.none)
          ForEach(decades, id: \.self) { Text(verbatim: "\($0)s").tag(Optional($0)) }
        }
        .pickerStyle(.menu)
        Picker("Country", selection: $chooser.question.filter.country) {
          Text("Any country").tag(String?.none)
          ForEach(countries, id: \.self) {
            Text(Chooser.name(ofCountry: $0)).tag(Optional($0))
          }
        }
        .pickerStyle(.menu)
        if isFiltered {
          Button("Clear filters", systemImage: "xmark") {
            chooser.question.filter = Trakt.Group()
          }
        }
      } label: {
        Label(
          "Filter",
          systemImage: isFiltered
            ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease"
        )
        .labelStyle(.iconOnly)
        .frame(minWidth: 32, minHeight: 32)
      }
      .buttonStyle(.glass)
      .accessibilityValue(isFiltered ? chooser.name(of: chooser.question.filter) : "Off")
    }
    .padding(.horizontal)
  }

  private var isFiltered: Bool { chooser.question.filter != Trakt.Group() }

  private var decades: [Int] {
    let last = Calendar(identifier: .gregorian).component(.year, from: .now) / 10 * 10
    return Array(stride(from: last, through: 1920, by: -10))
  }

  /// The country of the device first, and then some that make many films and series.
  private var countries: [String] {
    let here = Locale.current.region?.identifier.lowercased()
    let others = [
      "us", "gb", "fr", "de", "es", "it", "no", "se", "dk", "jp", "kr", "in", "ca", "au",
    ]
    .filter { $0 != here }
    .sorted { Chooser.name(ofCountry: $0) < Chooser.name(ofCountry: $1) }
    return [here].compactMap(\.self).filter { $0.count == 2 } + others
  }
}

private struct ChoiceCell: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var size
  let work: Work

  var body: some View {
    let isSeen = model.library.known(work)?.isSeen == true
    Button {
      Task { await model.mark(work, seen: !isSeen) }
    } label: {
      if size.isAccessibilitySize {
        HStack {
          TitleRow(work: work, detail: work.detail)
          Spacer()
          if isSeen { check }
        }
        .contentShape(.rect)
      } else {
        Poster(work: work, width: nil, isOnShelf: true)
          .overlay {
            if isSeen {
              // Two lines, so that it is seen on a dark poster and on a pale one.
              RoundedRectangle(cornerRadius: 8).strokeBorder(Color(.systemBackground), lineWidth: 5)
              RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary, lineWidth: 3)
            }
          }
          .overlay(alignment: .topTrailing) { if isSeen { check.padding(8) } }
      }
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(work.name). \(work.detail)")
    .accessibilityValue(isSeen ? "Seen" : "Not seen")
    .accessibilityAddTraits(isSeen ? [.isButton, .isSelected] : .isButton)
  }

  private var check: some View {
    Image(systemName: "checkmark").font(.system(size: 13, weight: .bold))
      .foregroundStyle(Color(.systemBackground))
      .frame(width: 28, height: 28)
      .background(Color.primary, in: .circle)
      .overlay { Circle().stroke(Color(.systemBackground), lineWidth: 2) }
  }
}
