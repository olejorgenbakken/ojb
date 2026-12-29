import Charts
import PhotosUI
import SceneKit
import SwiftUI
import UniformTypeIdentifiers

/// What a picture tells, whether it is about a session, an exercise or a month.
struct Story {
  struct Row {
    var name: String, text: String
    /// With the weights that were lifted.
    var weighed: String?
  }
  var name: String, note: String
  var rows: [Row] = []
  /// The times one exercise was done, for the line.
  var times: [Exposure] = []
  var hasWeights = false
  var colours: [String: Color], isBehind: Bool

  /// The way from the first time to the last, by the dates it really was.
  var gain: (more: String, time: String)? {
    guard let gain = times.gain, let first = times.first, let last = times.last else { return nil }
    let days = max(1, Int((last.date.timeIntervalSince(first.date) / 86_400).rounded()))
    let weeks = Int((Double(days) / 7).rounded())
    return (
      "+\(gain) \(last.body == 0 ? "kg" : gain == 1 ? "rep" : "reps")",
      days < 14 ? (days == 1 ? "in 1 day" : "in \(days) days") : "in \(weeks) weeks"
    )
  }
}
extension Story {
  /// A session that is over.
  init(_ workout: Workout) {
    name = workout.name
    note = workout.length
    rows = workout.entries.map {
      Row(name: $0.lift.name, text: $0.text(weights: false), weighed: $0.text(weights: true))
    }
    hasWeights = workout.entries.contains { $0.working.contains { $0.kg > 0 } }
    colours = workout.colours
    isBehind = workout.seenFromBehind
  }
  /// Eight weeks of one exercise. There is nothing to share before it has gone up.
  init?(strength exercise: Exercise, in log: Log) {
    guard let last = log.history(of: exercise.id).last else { return nil }
    let lift = Lift(exercise, last.way)
    times = log.progress(of: lift, until: .now)
    guard let gain = times.gain, gain > 0 else { return nil }
    name = lift.name
    let isBody = times.contains { $0.body > 0 }
    note = isBody ? "Estimated repetitions, without a weight" : "Estimated one-rep max"
    // The name of a place is never on a picture.
    if log.site(of: exercise.id, until: .now) != nil { note += ", at one place" }
    hasWeights = !isBody
    colours = Dictionary(
      lift.main.map { ($0, .brand) } + lift.helps.map { ($0, .brand.mix(with: .gray, by: 0.6)) },
      uniquingKeysWith: { main, _ in main })
    isBehind = lift.seenFromBehind
  }
  /// The muscles that got the most sets are first, and brightest on the body.
  init(_ month: Month) {
    let isNow = Calendar.current.isDate(month.start, equalTo: .now, toGranularity: .year)
    name = month.start.formatted(
      isNow ? .dateTime.month(.wide) : .dateTime.month(.wide).year())
    let sessions = month.workouts.count
    let sets = month.workouts.reduce(0) { $0 + $1.sets }
    note =
      (sessions == 1 ? "1 session" : "\(sessions) sessions")
      + (sets == 0 ? "" : sets == 1 ? ", 1 set" : ", \(sets) sets")
    let muscles = Muscle.all.map { (muscle: $0, sets: month.sets(of: $0.parts)) }
      .filter { $0.sets >= 1 }.sorted { $0.sets > $1.sets }
    rows = muscles.map {
      let sets = Int($0.sets.rounded())
      return Row(name: $0.muscle.name, text: sets == 1 ? "1 set" : "\(sets) sets")
    }
    let most = muscles.first?.sets ?? 1
    colours = Dictionary(
      muscles.flatMap { one in
        one.muscle.parts.map { ($0, .brand.mix(with: .gray, by: 0.8 * (1 - one.sets / most))) }
      }, uniquingKeysWith: { first, _ in first })
    isBehind = muscles.first?.muscle.isBehind ?? false
  }
}

/// Shows the picture before it is shared.
struct ShareButton: View {
  var title: String, stories: [Story]
  /// The name of the story to begin with.
  var first: String?
  init(title: String, stories: [Story], first: String? = nil) {
    (self.title, self.stories, self.first) = (title, stories, first)
  }
  init(workout: Workout) { self.init(title: "Share session", stories: [Story(workout.trained)]) }
  @State private var sharing = false
  var body: some View {
    Button("Share", systemImage: "square.and.arrow.up") { sharing = true }.tint(.primary)
      .sheet(isPresented: $sharing) {
        ShareSheet(title: title, stories: stories, name: first ?? stories.first?.name ?? "")
      }
      .onAppear {
        if ProcessInfo.processInfo.arguments.contains("-sharing") { sharing = true }
      }
  }
}

private struct ShareSheet: View {
  var title: String, stories: [Story]
  @State var name: String
  @Environment(\.dismiss) private var dismiss
  @State private var trained: UIImage?
  @State private var picture: PosterImage?
  /// Asked each time, so that weights are never shared because they were once before.
  @State private var weights = false
  /// Remembered, since it is a matter of taste and tells nothing about the person.
  @AppStorage("sharesBody") private var showsBody = true
  @State private var chosen: PhotosPickerItem?
  @State private var photo: UIImage?
  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 20) {
          Group {
            if let picture {
              Image(uiImage: picture.image).resizable().scaledToFit()
                .clipShape(.rect(cornerRadius: 24))
                .accessibilityLabel("Picture to share").accessibilityValue(said)
            } else {
              Color.clear
            }
          }.containerRelativeFrame(.vertical) { height, _ in height * 0.6 }
          if stories.count > 1 {
            Menu {
              Picker("Month", selection: $name) {
                ForEach(stories, id: \.name) { Text($0.name) }
              }
            } label: {
              Label(name, systemImage: "calendar").frame(maxWidth: .infinity, minHeight: 32)
            }.buttonStyle(.glass).accessibilityLabel("Month").accessibilityValue(name)
          }
          if photo == nil {
            PhotosPicker(selection: $chosen, matching: .images) {
              Label("Add photo", systemImage: "photo").frame(maxWidth: .infinity, minHeight: 32)
            }.buttonStyle(.glass)
          } else {
            Button {
              (chosen, photo) = (nil, nil)
            } label: {
              Label("Remove photo", systemImage: "xmark").frame(maxWidth: .infinity, minHeight: 32)
            }.buttonStyle(.glass)
          }
          if trained != nil { Toggle("Show body", isOn: $showsBody).tint(.brandText) }
          if story.hasWeights { Toggle("Show weights", isOn: $weights).tint(.brandText) }
          if let picture {
            ShareLink(
              item: picture,
              preview: SharePreview(story.name, image: Image(uiImage: picture.image))
            ) {
              Label("Share", systemImage: "square.and.arrow.up")
                .font(.sans(19, .headline, bold: true))
                .frame(maxWidth: .infinity).padding(.vertical, 6)
            }.mainButton(.glassProminent)
          }
        }.padding(.horizontal, 20).padding(.bottom, 20)
      }
      .scrollBounceBehavior(.basedOnSize)
      .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
      .onChange(of: weights) { draw() }
      .onChange(of: showsBody) { draw() }
      .onChange(of: photo) { draw() }
      .task(id: chosen) {
        guard let data = try? await chosen?.loadTransferable(type: Data.self),
          let whole = UIImage(data: data)
        else { return }
        // Smaller first, since a photo can be many times the size of the picture.
        photo = await whole.byPreparingThumbnail(ofSize: Poster.room(for: whole))
      }
      .onChange(of: name, initial: true) {
        if Shown.body.isOn {
          trained = Poster.photograph(story.colours, fromBehind: story.isBehind)
        }
        draw()
      }
    }
  }
  private var story: Story { stories.first { $0.name == name } ?? stories[0] }
  private var poster: Poster {
    Poster(story: story, trained: showsBody ? trained : nil, photo: photo, weights: weights)
  }
  private func draw() { picture = PosterImage(poster) }
  private var said: String {
    let poster = poster
    return
      ([story.name, story.note]
      + (story.gain.map { ["\($0.more) \($0.time)"] } ?? [])
      + (weights ? poster.ends.map { "\($0.kg), \($0.day)" } : [])
      + poster.rows.map { "\($0.name), \(poster.text($0))" }
      + (poster.rest > 0 ? ["And \(poster.rest) more"] : [])
      + (poster.trained == nil ? [] : ["With the body"])
      + (photo == nil ? [] : ["On the chosen photo"])).joined(separator: ". ")
  }
}

/// What leaves the app: only a picture, so nothing goes along that is not seen.
private struct PosterImage {
  let image: UIImage, png: Data
  init?(_ poster: Poster) {
    let renderer = ImageRenderer(content: poster)
    renderer.scale = 1080 / Poster.size.width
    renderer.isOpaque = true
    guard let image = renderer.uiImage, let png = image.pngData() else { return nil }
    (self.image, self.png) = (image, png)
  }
}
extension PosterImage: nonisolated Transferable {
  /// A file, since Mail and Messages take that from more apps than they take data.
  nonisolated static var transferRepresentation: some TransferRepresentation {
    FileRepresentation(exportedContentType: .png) { picture in
      let file = URL.temporaryDirectory.appending(path: "Stabel.png")
      try picture.png.write(to: file, options: .atomic)
      return SentTransferredFile(file)
    }.suggestedFileName("Stabel.png")
  }
}

/// The picture itself, in the shape of a story. It is always dark and has one size of
/// text, since it is seen on the phones of others.
///
/// Everything that matters is inside `edge`, so one picture does for stories, where the top is
/// covered by the name of who shares, and for a feed, which cuts it to 4:5.
private struct Poster: View {
  static let size = CGSize(width: 360, height: 640)
  private static let edge: CGFloat = 96
  private static let stage = CGSize(width: 150, height: 336)
  var story: Story, trained: UIImage?, photo: UIImage?, weights: Bool
  var body: some View {
    VStack(alignment: .leading, spacing: photo == nil ? 24 : 14) {
      if photo != nil { Spacer(minLength: 0) }
      HStack(alignment: .top, spacing: 14) {
        VStack(alignment: .leading, spacing: 0) {
          Text(story.name).font(.system(size: 34, weight: .semibold)).lineLimit(1)
            .minimumScaleFactor(0.6)
          Text(story.note).font(.system(size: 18))
        }.fixedSize(horizontal: false, vertical: true)
          .frame(maxWidth: .infinity, alignment: .leading)
        // Small and quiet: the picture is about the one who trained, not about the app.
        Logo().fill(.white.opacity(0.7)).frame(width: 18, height: 18).padding(.top, 13)
      }.layoutPriority(1)
      if let gain = story.gain { change(gain) } else { list }
      if photo == nil { Spacer(minLength: 0) }
    }
    .padding(.horizontal, 28).padding(.vertical, Self.edge)
    .frame(width: Self.size.width, height: Self.size.height)
    .foregroundStyle(.white)
    .background {
      if let photo {
        Image(uiImage: photo).resizable().scaledToFill()
          .frame(width: Self.size.width, height: Self.size.height).clipped()
          .overlay {
            LinearGradient(
              stops: [
                .init(color: .clear, location: 0.1),
                .init(color: .onBrand.opacity(0.2), location: 0.28),
                .init(color: .onBrand.opacity(0.65), location: 0.45),
                .init(color: .onBrand.opacity(0.8), location: 0.6),
              ], startPoint: .top, endPoint: .bottom)
          }
      } else {
        Color.onBrand
      }
    }
    .environment(\.colorScheme, .dark).environment(\.dynamicTypeSize, .large)
  }
  private var list: some View {
    HStack(alignment: photo == nil ? .top : .bottom, spacing: 8) {
      VStack(alignment: .leading, spacing: photo == nil ? 14 : 8) {
        ForEach(rows, id: \.name) { row in
          VStack(alignment: .leading, spacing: 0) {
            Text(row.name).fontWeight(.semibold).lineLimit(photo == nil ? 2 : 1)
            Text(text(row)).monospacedDigit().lineLimit(1)
          }.minimumScaleFactor(0.7)
        }
        if rest > 0 { Text("And \(rest) more") }
      }.font(.system(size: photo == nil && trained == nil ? 20 : 17))
        .frame(maxWidth: .infinity, alignment: .leading)
      figure(photo == nil ? Self.stage.height : 170)
    }
  }
  @ViewBuilder private func figure(_ height: CGFloat) -> some View {
    if let trained { Image(uiImage: trained).resizable().scaledToFit().frame(height: height) }
  }
  private func change(_ gain: (more: String, time: String)) -> some View {
    VStack(spacing: photo == nil ? 20 : 10) {
      HStack(alignment: photo == nil ? .top : .bottom, spacing: 8) {
        VStack(alignment: .leading, spacing: 0) {
          Text(gain.more).font(.system(size: 56, weight: .semibold)).lineLimit(1)
            .minimumScaleFactor(0.6)
          Text(gain.time).font(.system(size: 20))
        }.frame(maxWidth: .infinity, alignment: .leading)
        figure(photo == nil ? 210 : 130)
      }
      VStack(spacing: 6) {
        let all = story.times.map(\.best)
        Chart {
          ForEach(story.times, id: \.date) {
            LineMark(x: .value("Day", $0.date), y: .value("Strength", $0.best))
          }.lineStyle(.init(lineWidth: 4, lineCap: .round, lineJoin: .round))
          if let last = story.times.last {
            PointMark(x: .value("Day", last.date), y: .value("Strength", last.best))
              .symbolSize(130)
          }
        }
        .foregroundStyle(Color.brand)
        .chartXScale(range: .plotDimension(startPadding: 2, endPadding: 7))
        .chartYScale(
          domain: (all.min() ?? 0)...(all.max() ?? 1),
          range: .plotDimension(startPadding: 7, endPadding: 7)
        )
        .chartXAxis(.hidden).chartYAxis(.hidden)
        .frame(height: photo != nil ? 56 : trained == nil ? 170 : 74)
        HStack {
          ForEach(ends, id: \.day) { end in
            VStack(alignment: end.day == ends.first?.day ? .leading : .trailing, spacing: 0) {
              if weights { Text(end.kg).fontWeight(.semibold) }
              Text(end.day)
            }
            if end.day == ends.first?.day { Spacer() }
          }
        }.font(.system(size: 17)).monospacedDigit()
      }
    }
  }
  /// The first and the last time, which are what the line goes between.
  var ends: [(kg: String, day: String)] {
    [story.times.first, story.times.last].compactMap(\.self).map {
      (
        "\(Int($0.best.rounded())) kg",
        $0.date.formatted(.dateTime.day().month(.abbreviated))
      )
    }
  }
  func text(_ row: Story.Row) -> String { weights ? row.weighed ?? row.text : row.text }
  /// As many as can be read at a glance. The line about the rest takes the place of one.
  var rows: ArraySlice<Story.Row> {
    let most = photo != nil ? 3 : trained == nil ? 7 : 5
    return story.rows.prefix(story.rows.count > most ? most - 1 : most)
  }
  var rest: Int { story.rows.count - rows.count }

  /// How large a photo has to be to cover the picture.
  static func room(for photo: UIImage) -> CGSize {
    let scale = min(1, max(1080 / photo.size.width, 1920 / photo.size.height))
    return CGSize(width: photo.size.width * scale, height: photo.size.height * scale)
  }

  /// ImageRenderer cannot draw a scene, so the body is taken first. This is the only place that
  /// needs SceneKit for sharing.
  static func photograph(_ colours: [String: Color], fromBehind: Bool) -> UIImage {
    let theatre = Theatre()
    theatre.lit = false
    // There is no floor in the picture for a shadow to fall on.
    theatre.scene.rootNode.enumerateHierarchy { node, _ in node.light?.castsShadow = false }
    let dark = UITraitCollection(userInterfaceStyle: .dark)
    theatre.fill(
      // Wider than the picture, since room is kept for turning the body and it stands still here.
      stage, free: CGRect(origin: .zero, size: stage).insetBy(dx: -40, dy: 4), above: nil)
    theatre.face(fromBehind ? 2.75 : 0.35)
    theatre.show(nil, still: 0)
    theatre.paint(
      colours.mapValues { UIColor($0).resolvedColor(with: dark) }, edge: [], dark: true)
    let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
    renderer.scene = theatre.scene
    renderer.pointOfView = theatre.camera
    SCNTransaction.flush()
    return renderer.snapshot(
      atTime: 0, with: CGSize(width: stage.width * 3, height: stage.height * 3),
      antialiasingMode: .multisampling4X)
  }
}
