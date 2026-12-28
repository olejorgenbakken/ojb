import CoreLocation
import SwiftUI

/// Where training is done now. A tap chooses, and what a place has is behind its button.
struct SpotList: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var textSize
  @State private var path: [Spot] = []
  private let store = Store.shared
  var body: some View {
    NavigationStack(path: $path) {
      List {
        if !store.log.spots.isEmpty {
          Section {
            ForEach(store.log.spots) { spot in
              HStack(spacing: 14) {
                Button {
                  withAnimation { store.choose(spot) }
                  dismiss()
                } label: {
                  HStack(spacing: 14) {
                    Icon(.symbol(spot.kind.symbol, .brand), solid: spot.id == store.log.spot.id)
                    Text(spot.name).fontWeight(.medium)
                    Spacer()
                  }.contentShape(.rect)
                }.buttonStyle(.plain)
                  .accessibilityAddTraits(spot.id == store.log.spot.id ? .isSelected : [])
                Button("Edit \(spot.name)", systemImage: "info.circle") { path = [spot] }
                  .labelStyle(.iconOnly).buttonStyle(.borderless).font(.title3)
              }
            }
            .onDelete { rows in
              let gone = rows.map { store.log.spots[$0] }
              withAnimation { gone.forEach(store.remove) }
            }
          }
        }
        Section {
          let row =
            textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 16)) : AnyLayout(HStackLayout(spacing: 0))
          row {
            ForEach(Spot.Kind.allCases, id: \.self) { kind in
              Choice(.symbol(kind.symbol, .brand), kind.name, isOn: false) {
                path = [store.added(.usual(kind))]
              }
            }
          }
        } header: {
          Head("plus", "New place")
        }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
      }
      .navigationTitle("Place").navigationBarTitleDisplayMode(.inline)
      .navigationDestination(for: Spot.self) { spot in
        SpotPage(spot: spot) { path = [store.added(spot.copy)] }.id(spot.id)
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
      .onAppear {
        if UserDefaults.standard.string(forKey: "place") == "edit", path.isEmpty {
          path = Array(store.log.spots.prefix(1))
        }
      }
    }
  }
}

/// What a place is called, where it is, and what there is to train with.
private struct SpotPage: View {
  @State var spot: Spot
  var copy: () -> Void
  @State private var search = ""
  @State private var problem: String?
  @State private var finding = false
  @Environment(\.openURL) private var open
  private let store = Store.shared
  var body: some View {
    List {
      if search.isEmpty {
        Section {
          TextField("Name", text: $spot.name).submitLabel(.done)
          Toggle(isOn: near) {
            HStack {
              Text("Choose when near")
              if finding { Text("Finding").foregroundStyle(.secondary) }
            }
          }.tint(.brandText).disabled(finding)
          if let problem {
            Button(problem) { open(URL(string: UIApplication.openSettingsURLString)!) }
          }
        }
      }
      ForEach(Spot.kit, id: \.name) { group in
        let all = group.all.filter {
          search.isEmpty || Exercise.equipment($0).localizedCaseInsensitiveContains(search)
        }
        if !all.isEmpty {
          Section {
            ForEach(all, id: \.self) { kit in
              row(kit)
              if Spot.weighed.contains(kit), spot.has.contains(kit) {
                WeightsRow(kit: kit, weights: $spot.weights[kit])
              }
            }
          } header: {
            Text(group.name).foregroundStyle(.secondary)
          }
        }
      }
      if search.isEmpty {
        if !swaps.isEmpty {
          Section {
            ForEach(swaps, id: \.id) { swap in
              HStack(spacing: 12) {
                if let exercise = Library.shared.byID[swap.to], Lift(exercise).hasStage {
                  ExercisePicture(Lift(exercise), 44).accessibilityHidden(true)
                }
                VStack(alignment: .leading) {
                  Text(Library.name(swap.to))
                  Text("Instead of \(Library.name(swap.from))")
                    .font(.sans(13, .caption)).foregroundStyle(.secondary)
                }
              }.accessibilityElement(children: .combine)
            }
            .onDelete { rows in
              for swap in rows.map({ swaps[$0] }) { spot.swaps[swap.plan]?[swap.from] = nil }
            }
          } header: {
            Text("Swapped here").foregroundStyle(.secondary)
          }
        }
        Section {
          Button("Copy to a new place", systemImage: "plus.square.on.square", action: copy)
        }
      }
    }
    .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
    .navigationTitle(spot.name).navigationBarTitleDisplayMode(.inline)
    .onChange(of: spot) { store.save(spot) }
  }
  private var swaps: [(id: String, plan: Int, from: String, to: String)] {
    spot.swaps.sorted { $0.key < $1.key }.flatMap { plan, all in
      all.sorted { $0.key < $1.key }.map { ("\(plan) \($0.key)", plan, $0.key, $0.value) }
    }
  }
  private func row(_ kit: String) -> some View {
    let isOn = spot.has.contains(kit)
    return Button {
      withAnimation {
        spot.has.formSymmetricDifference([kit])
        // Taken away and put back, the weights are as they were.
        if !isOn, spot.kind != .gym, Spot.weighed.contains(kit), spot.weights[kit] == nil {
          spot.weights[kit] = Spot.usual(kit)
        }
      }
    } label: {
      HStack {
        Text(Exercise.equipment(kit)).foregroundStyle(isOn ? .primary : .secondary)
        Spacer()
        Image(systemName: isOn ? "checkmark.circle.fill" : "circle").font(.title3)
          .foregroundStyle(isOn ? AnyShapeStyle(Color.brandText) : AnyShapeStyle(.tertiary))
          .contentTransition(.symbolEffect(.replace))
      }.contentShape(.rect)
    }.buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : [])
  }
  private var near: Binding<Bool> {
    Binding {
      spot.point != nil || finding
    } set: { isOn in
      problem = nil
      guard isOn else {
        spot.point = nil
        return
      }
      finding = true
      Task {
        do throws(Here.Problem) {
          spot.point = try await Here.find(asks: true)
        } catch {
          problem = error.text
        }
        finding = false
      }
    }
  }
}

/// The lightest, the heaviest, and what is between two of them.
private struct WeightsRow: View {
  var kit: String
  @Binding var weights: Weights?
  @Environment(\.dynamicTypeSize) private var textSize
  var body: some View {
    let row =
      textSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
      : AnyLayout(HStackLayout(spacing: 6))
    row {
      Picker("Lightest", selection: from) {
        Text("Any weight").tag(Double?.none)
        ForEach(lightest, id: \.self) {
          Text("\($0.formatted()) kg").tag(Double?.some($0))
        }
      }
      if let weights {
        Text("to").foregroundStyle(.secondary)
          .padding(.leading, textSize.isAccessibilitySize ? 12 : 0)
        Picker("Heaviest", selection: part(\.to, weights)) {
          let most = kit == "barbell" ? 300.0 : kit == "dumbbell" ? 80 : 48
          ForEach(Array(stride(from: weights.from, through: most, by: weights.step)), id: \.self) {
            Text("\($0.formatted()) kg").tag($0)
          }
        }
        Spacer(minLength: 0)
        Picker("Between", selection: part(\.step, weights)) {
          ForEach([1, 2, 2.5, 4, 5, 10], id: \.self) { Text("+\($0.formatted()) kg").tag($0) }
        }
      }
    }
    .labelsHidden().tint(.primary).monospacedDigit().padding(.leading, -8)
  }
  private var lightest: [Double] {
    let all = kit == "barbell" ? [5, 10, 15, 20] : (1...20).map(Double.init)
    return Set(all + [weights?.from].compactMap(\.self)).sorted()
  }
  private var from: Binding<Double?> {
    Binding {
      weights?.from
    } set: { new in
      guard let new else {
        weights = nil
        return
      }
      var next = weights ?? Spot.usual(kit)
      next.from = new
      weights = next.fitted
    }
  }
  private func part(_ path: WritableKeyPath<Weights, Double>, _ now: Weights) -> Binding<Double> {
    Binding {
      now[keyPath: path]
    } set: {
      var next = now
      next[keyPath: path] = $0
      weights = next.fitted
    }
  }
}
extension Weights {
  /// The heaviest is one there is: a whole number of steps from the lightest.
  fileprivate var fitted: Weights {
    var weights = self
    weights.to = max(from, from + ((to - from) / step).rounded(.down) * step)
    return weights
  }
}
extension Spot {
  fileprivate var copy: Spot {
    var spot = self
    (spot.id, spot.point) = (UUID(), nil)
    return spot
  }
}

/// Where the phone is. It is only asked for when a place is to be chosen by it.
enum Here {
  enum Problem: Error {
    case denied, unknown
    var text: String {
      switch self {
      case .denied: "Location is off. Turn it on in Settings."
      case .unknown: "The location was not found."
      }
    }
  }
  static func find(asks: Bool = false) async throws(Problem) -> Spot.Point {
    guard asks || CLLocationManager().authorizationStatus == .authorizedWhenInUse else {
      throw .denied
    }
    let session = CLServiceSession(authorization: .whenInUse)
    defer { session.invalidate() }
    do {
      for try await update in CLLocationUpdate.liveUpdates() {
        if update.authorizationDenied || update.authorizationDeniedGlobally { throw Problem.denied }
        if let at = update.location, at.horizontalAccuracy < 150 {
          return .init(latitude: at.coordinate.latitude, longitude: at.coordinate.longitude)
        }
      }
    } catch let problem as Problem {
      throw problem
    } catch {
      throw .unknown
    }
    throw .unknown
  }
}
