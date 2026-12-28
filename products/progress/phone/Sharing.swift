import PhotosUI
import SceneKit
import SwiftUI
import UniformTypeIdentifiers

/// Shows the picture of a session before it is shared.
struct ShareButton: View {
  var workout: Workout
  @State private var sharing = false
  var body: some View {
    Button("Share", systemImage: "square.and.arrow.up") { sharing = true }.tint(.primary)
      .sheet(isPresented: $sharing) { ShareSheet(workout: workout.trained) }
      .onAppear {
        if ProcessInfo.processInfo.arguments.contains("-sharing") { sharing = true }
      }
  }
}

private struct ShareSheet: View {
  var workout: Workout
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
          if workout.entries.contains(where: { $0.working.contains { $0.kg > 0 } }) {
            Toggle("Show weights", isOn: $weights).tint(.brandText)
          }
          if let picture {
            ShareLink(
              item: picture,
              preview: SharePreview(workout.name, image: Image(uiImage: picture.image))
            ) {
              Label("Share", systemImage: "square.and.arrow.up")
                .font(.sans(19, .headline, bold: true))
                .frame(maxWidth: .infinity).padding(.vertical, 6)
            }.mainButton(.glassProminent)
          }
        }.padding(.horizontal, 20).padding(.bottom, 20)
      }
      .scrollBounceBehavior(.basedOnSize)
      .navigationTitle("Share session").navigationBarTitleDisplayMode(.inline)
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
      .onAppear {
        if Shown.body.isOn { trained = Poster.photograph(workout) }
        draw()
      }
    }
  }
  private var poster: Poster {
    Poster(workout: workout, trained: showsBody ? trained : nil, photo: photo, weights: weights)
  }
  private func draw() { picture = PosterImage(poster) }
  private var said: String {
    let poster = poster
    return
      ([workout.name, workout.length]
      + poster.entries.map { "\($0.lift.name), \($0.text(weights: weights))" }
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

/// A finished session as a picture, in the shape of a story. It is always dark and has one size of
/// text, since it is seen on the phones of others.
///
/// Everything that matters is inside `edge`, so one picture does for stories, where the top is
/// covered by the name of who shares, and for a feed, which cuts it to 4:5.
private struct Poster: View {
  static let size = CGSize(width: 360, height: 640)
  private static let edge: CGFloat = 96
  private static let stage = CGSize(width: 150, height: 336)
  var workout: Workout, trained: UIImage?, photo: UIImage?, weights: Bool
  var body: some View {
    VStack(alignment: .leading, spacing: photo == nil ? 24 : 14) {
      if photo != nil { Spacer(minLength: 0) }
      HStack(alignment: .top, spacing: 14) {
        VStack(alignment: .leading, spacing: 0) {
          Text(workout.name).font(.system(size: 34, weight: .semibold)).lineLimit(1)
            .minimumScaleFactor(0.6)
          Text(workout.length).font(.system(size: 18))
        }.fixedSize(horizontal: false, vertical: true)
          .frame(maxWidth: .infinity, alignment: .leading)
        // Small and quiet: the picture is about the one who trained, not about the app.
        Logo().fill(.white.opacity(0.7)).frame(width: 18, height: 18).padding(.top, 13)
      }.layoutPriority(1)
      HStack(alignment: photo == nil ? .top : .bottom, spacing: 8) {
        VStack(alignment: .leading, spacing: photo == nil ? 14 : 8) {
          ForEach(entries, id: \.lift.id) { entry in
            VStack(alignment: .leading, spacing: 0) {
              Text(entry.lift.name).fontWeight(.semibold).lineLimit(photo == nil ? 2 : 1)
              Text(entry.text(weights: weights)).monospacedDigit().lineLimit(1)
            }.minimumScaleFactor(0.7)
          }
          if rest > 0 { Text("And \(rest) more") }
        }.font(.system(size: photo == nil && trained == nil ? 20 : 17))
          .frame(maxWidth: .infinity, alignment: .leading)
        if let trained {
          let height = photo == nil ? Self.stage.height : 170
          Image(uiImage: trained).resizable().scaledToFit().frame(height: height)
        }
      }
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
  /// As many exercises as can be read at a glance. The line about the rest takes the place of one.
  var entries: ArraySlice<Workout.Entry> {
    let most = photo != nil ? 3 : trained == nil ? 7 : 5
    return workout.entries.prefix(workout.entries.count > most ? most - 1 : most)
  }
  var rest: Int { workout.entries.count - entries.count }

  /// How large a photo has to be to cover the picture.
  static func room(for photo: UIImage) -> CGSize {
    let scale = min(1, max(1080 / photo.size.width, 1920 / photo.size.height))
    return CGSize(width: photo.size.width * scale, height: photo.size.height * scale)
  }

  /// ImageRenderer cannot draw a scene, so the body is taken first.
  static func photograph(_ workout: Workout) -> UIImage {
    let theatre = Theatre()
    theatre.lit = false
    // There is no floor in the picture for a shadow to fall on.
    theatre.scene.rootNode.enumerateHierarchy { node, _ in node.light?.castsShadow = false }
    let dark = UITraitCollection(userInterfaceStyle: .dark)
    theatre.fill(
      // Wider than the picture, since room is kept for turning the body and it stands still here.
      stage, free: CGRect(origin: .zero, size: stage).insetBy(dx: -40, dy: 4), above: nil)
    theatre.face(workout.seenFromBehind ? 2.75 : 0.35)
    theatre.show(nil, still: 0)
    theatre.paint(
      workout.colours.mapValues { UIColor($0).resolvedColor(with: dark) }, edge: [], dark: true)
    let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
    renderer.scene = theatre.scene
    renderer.pointOfView = theatre.camera
    SCNTransaction.flush()
    return renderer.snapshot(
      atTime: 0, with: CGSize(width: stage.width * 3, height: stage.height * 3),
      antialiasingMode: .multisampling4X)
  }
}
