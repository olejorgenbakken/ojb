import Media
import SwiftUI

/// All that is liked and disliked, and what ties it together.
struct NetworkPage: View {
  @Environment(Model.self) private var model
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.accessibilityReduceMotion) private var isStill
  let start: NetworkStart
  @Binding var path: [Route]

  @State private var plan: NetworkPlan
  @State private var chosen: Network.Node.ID?
  @State private var images: [Network.Node.ID: UIImage]
  @State private var camera = Camera()
  @State private var lit = 0.0
  @State private var spread: Double
  @State private var size = CGSize.zero
  @State private var kinds: Set<Lead.Kind>
  /// Questions that are left.
  @State private var left = 0
  @State private var failure: String?
  @State private var tries = 0
  @State private var isList = false
  /// How far the fingers had come the last time, since a drag and a pinch come together.
  @State private var dragged = CGSize.zero
  @State private var pinched = 1.0
  /// The one that the fingers go apart on.
  @State private var pinchedNode: Network.Node.ID?
  /// The system sets these back also when it takes the fingers over, and `onEnded` never comes.
  @GestureState private var isDragging = false
  @GestureState private var isPinching = false

  init(start: NetworkStart, path: Binding<[Route]>) {
    self.start = start
    _path = path
    _plan = State(initialValue: start.plan)
    _chosen = State(initialValue: start.chosen)
    _images = State(initialValue: start.images)
    _kinds = State(initialValue: start.place.kinds)
    // From a page they are in their places already.
    _spread = State(initialValue: start.place == .taste ? 0.6 : 1)
  }

  /// How near the fingers can come when they are not on a node.
  private static let nearest = 3.0

  private nonisolated struct Need: Equatable {
    let kinds: Set<Lead.Kind>, tries: Int, isOnline: Bool
  }

  var body: some View {
    Group {
      if plan.network.nodes.isEmpty, left == 0 {
        ContentUnavailableView {
          Text(
            failure.map { "The names come from Trakt. \($0)" }
              ?? "Nothing ties the liked and disliked titles together yet."
          )
          .font(.body)
        } actions: {
          if failure != nil, model.isOnline { Button("Retry") { tries += 1 } }
        }
      } else if isList || textSize.isAccessibilitySize {
        list
      } else {
        map
      }
    }
    .navigationTitle("The network")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar { tools }
    .task(id: Need(kinds: kinds, tries: tries, isOnline: model.isOnline)) { await fill() }
    .task(id: chosen) { await fetchImages() }
  }

  // MARK: The map

  private var map: some View {
    let map = NetworkMap(
      plan: plan, chosen: chosen, images: images, camera: camera,
      spread: spread, turns: lit, lit: lit)
    return
      map
      .onGeometryChange(for: CGSize.self) {
        $0.size
      } action: {
        size = $0
        camera = fitting()
      }
      .contentShape(.rect)
      .gesture(
        SpatialTapGesture().onEnded { tap in
          guard let id = map.node(at: tap.location, size) else { return }
          if id == chosen {
            enter(id)
          } else {
            choose(id)
            model.feel(.choose)
          }
        }
      )
      .simultaneousGesture(
        DragGesture(minimumDistance: 6).updating($isDragging) { _, state, _ in state = true }
          .onChanged { drag in
            camera.x -= (drag.translation.width - dragged.width) / camera.zoom
            camera.y -= (drag.translation.height - dragged.height) / camera.zoom
            dragged = drag.translation
          }
      )
      .simultaneousGesture(
        MagnifyGesture().updating($isPinching) { _, state, _ in state = true }.onChanged { pinch in
          guard model.networkZoom == nil else { return }
          if pinched == 1 { pinchedNode = map.node(at: pinch.startLocation, size, room: 60) }
          let node = pinchedNode.flatMap { plan.network[$0] }.flatMap {
            route(to: $0) == nil ? nil : $0
          }
          // Half of the screen is so near that the page takes over.
          let whole = node.map { min(size.width, size.height) / NetworkMap.width(ofChosen: $0) / 2 }
          // What is between the fingers stays there.
          let still = camera.point(pinch.startLocation, size)
          camera.zoom = min(
            whole ?? Self.nearest, max(0.15, camera.zoom * pinch.magnification / pinched))
          pinched = pinch.magnification
          let moved = camera.point(pinch.startLocation, size)
          camera.x += still.x - moved.x
          camera.y += still.y - moved.y
          if let node, camera.zoom == whole, pinch.magnification > 1 { enter(node.id) }
        }
      )
      .onChange(of: isDragging) { if !isDragging { dragged = .zero } }
      .onChange(of: isPinching) {
        guard !isPinching else { return }
        pinched = 1
        if camera.zoom > Self.nearest, model.networkZoom == nil {
          withAnimation(isStill ? nil : .smooth) { camera.zoom = Self.nearest }
        }
      }
      .ignoresSafeArea()
      // The drawing has nothing to read, so VoiceOver gets the same as the list.
      .accessibilityRepresentation { list }
      .overlay(alignment: .bottom) { panel }
  }

  private var panel: some View {
    VStack(alignment: .leading) {
      if let node = chosen.flatMap({ plan.network[$0] }) {
        Button {
          enter(node.id)
        } label: {
          HStack {
            VStack(alignment: .leading) {
              Text(node.name).font(.title3.weight(.semibold))
              words(about: node)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(Color.grey)
          }
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(route(to: node) == nil)
      } else {
        Text("Tap a title or a name to see what it is tied to, and once more to open it.")
      }
      progress
    }
    .frame(maxWidth: 500, alignment: .leading)
    .padding(20)
    .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 34))
    .padding(8)
  }

  @ViewBuilder private var progress: some View {
    if left > 0 {
      Text("\(counted(left, "answer", "answers")) left to fetch").foregroundStyle(Color.grey)
        .monospacedDigit()
    } else if let failure {
      Text("Some titles are missing. \(failure)")
      if model.isOnline { Button("Retry") { tries += 1 } }
    }
  }

  @ViewBuilder private func words(about node: Network.Node) -> some View {
    let ties =
      node.isTitle
      ? counted(node.near.count, "name", "names") : counted(node.near.count, "title", "titles")
    switch node.thing {
    case .title(let work):
      Text("\(work.detail), \(ties)").font(.subheadline).foregroundStyle(Color.grey)
    case .name(let lead):
      Text("\(role(of: node) ?? lead.role), \(ties)").font(.subheadline)
        .foregroundStyle(Color.grey)
    }
  }

  /// All that a person did on the titles here, such as "Director, Actor".
  private func role(of node: Network.Node) -> String? {
    guard case .name(let lead) = node.thing, lead.isPerson else { return nil }
    var kinds: [Lead.Kind] = []
    for kind in plan.network.lines.filter({ $0.name == node.id }).flatMap(\.kinds)
    where !kinds.contains(kind) { kinds.append(kind) }
    return kinds.map { Lead($0, lead.number, lead.name).role }.joined(separator: ", ")
  }

  // MARK: The list

  /// The chosen one and what it is tied to, or all of the names.
  private var list: some View {
    let network = plan.network
    let node = chosen.flatMap { network[$0] }
    let ids =
      node?.near
      ?? network.nodes.filter { !$0.isTitle }.sorted { $0.near.count > $1.near.count }.map(\.id)
    return List {
      if let node {
        Section {
          VStack(alignment: .leading) {
            Text(node.name).font(.headline)
            words(about: node)
          }
          Button("Open page") { open(node) }
          Button("Show the whole network") { choose(nil) }
        }
      }
      Section {
        ForEach(ids.compactMap { network[$0] }) { other in
          Button {
            choose(other.id)
          } label: {
            HStack {
              switch other.thing {
              case .title(let work): TitleRow(work: work, detail: work.detail)
              case .name(let lead):
                LeadPicture(lead: lead)
                VStack(alignment: .leading) {
                  Text(other.name)
                  words(about: other)
                }
              }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
          }
          .buttonStyle(.plain)
        }
      } footer: {
        progress
      }
    }
  }

  // MARK: What can be done

  @ToolbarContentBuilder private var tools: some ToolbarContent {
    ToolbarItem(placement: .cancellationAction) {
      Button("Close", systemImage: "xmark") {
        model.closeNetwork(
          NetworkStart(
            place: start.place, plan: plan, chosen: start.chosen, images: images,
            sentence: start.sentence, origin: start.origin),
          from: camera)
      }
    }
    ToolbarItemGroup(placement: .topBarTrailing) {
      Button("Show the whole network", systemImage: "arrow.up.left.and.arrow.down.right") {
        choose(nil)
      }
      if !textSize.isAccessibilitySize {
        Button(
          isList ? "Show as map" : "Show as list",
          systemImage: isList ? "point.3.connected.trianglepath.dotted" : "list.bullet"
        ) { isList.toggle() }
      }
      Menu("What to show", systemImage: "line.3.horizontal.decrease") {
        toggle("People", "person.2", Lead.people)
        toggle("Series of films", Lead.Kind.series.symbol, [.series])
        toggle("Studios", Lead.Kind.studio.symbol, [.studio])
        toggle("Channels", Lead.Kind.channel.symbol, [.channel])
        toggle("Genres", Lead.Kind.genre.symbol, [.genre])
        toggle("Subgenres", Lead.Kind.subgenre.symbol, [.subgenre])
        toggle("Stories", Lead.Kind.subject.symbol, Lead.storyKinds)
        toggle("Awards", Lead.Kind.award.symbol, [.award])
        toggle("Decades", Lead.Kind.decade.symbol, [.decade])
        toggle("Countries", Lead.Kind.country.symbol, [.country])
        toggle("Languages", Lead.Kind.language.symbol, [.language])
      }
    }
  }

  private func toggle(_ name: String, _ symbol: String, _ some: Set<Lead.Kind>) -> some View {
    Toggle(
      name, systemImage: symbol,
      isOn: Binding {
        some.isSubset(of: kinds)
      } set: {
        if $0 { kinds.formUnion(some) } else { kinds.subtract(some) }
      })
  }

  private func route(to node: Network.Node) -> Route? {
    switch node.thing {
    case .title(let work): .title(work)
    case .name(let lead): lead.listing(in: model.library).map { .titles($0) }
    }
  }

  private func open(_ node: Network.Node) {
    if let route = route(to: node) { path.append(route) }
  }

  /// The page grows out of the node on the map.
  private func enter(_ id: Network.Node.ID) {
    // The fingers can go on after the page has taken over.
    guard path.isEmpty, let route = plan.network[id].flatMap(route(to:)) else { return }
    chosen = id
    model.enterPage(
      from: NetworkStart(
        place: start.place, plan: plan, chosen: id, images: images, sentence: start.sentence),
      at: camera
    ) { path.append(route) }
    // Under the page, so that the network is not too near when the page is closed.
    if pinched != 1 { camera = fitting() }
  }

  private func choose(_ id: Network.Node.ID?) {
    chosen = id
    withAnimation(isStill ? nil : .smooth(duration: 0.6)) {
      camera = fitting()
      lit += 1
    }
  }

  private func fitting() -> Camera { plan.camera(around: chosen, in: size) }

  // MARK: Fetching

  private func fill() async {
    failure = nil
    await place()
    do {
      try await model.fetchNetwork(of: kinds) { left = $0 }
    } catch {
      if Task.isCancelled { return }
      failure = Model.reason(error)
    }
    if Task.isCancelled { return }
    left = 0
    await place()
    await fetchImages()
  }

  /// Those that stand stay where they are, so that nothing moves away from a finger.
  private func place() async {
    let new = await NetworkPlan.make(
      model.library, model.allGroups, model.following, of: kinds,
      around: start.place.centre, keeping: plan.places)
    if Task.isCancelled { return }
    plan = new
    if chosen.map({ new.network[$0] == nil }) == true { choose(nil) }
    if spread < 1 {
      withAnimation(isStill ? nil : .smooth(duration: 0.7)) { spread = 1 }
    }
  }

  /// Around the chosen one Trakt is asked where the pictures are. For the rest only what is known.
  private func fetchImages() async {
    let network = plan.network
    let near = chosen.map { [$0] + (network[$0]?.near ?? []) } ?? []
    for (ids, isAsking) in [(near, true), (network.nodes.map(\.id), false)] {
      let missing = ids.filter { images[$0] == nil }.compactMap { network[$0] }
      await withTaskGroup(of: (Network.Node.ID, UIImage?).self) { group in
        var rest = missing[...]
        let posters = model.posters
        func next() {
          guard let node = rest.popFirst() else { return }
          group.addTask { (node.id, await node.image(from: posters, isAsking: isAsking)) }
        }
        for _ in 0..<6 { next() }
        for await (id, image) in group {
          if Task.isCancelled { return }
          if let image { images[id] = image }
          next()
        }
      }
    }
  }
}
