import SwiftUI

/// Today, and then what builds muscle: training, food and recovery.
enum Page: String { case today, training, food, recovery }

@main struct ProgressSketch: App {
  @Environment(\.scenePhase) private var phase
  @State private var model = Model()
  @State private var tab =
    UserDefaults.standard.string(forKey: "tab").flatMap(Page.init) ?? .today
  /// The welcome is shown once, also when it is skipped.
  @AppStorage("welcomed") private var welcomed = false
  @State private var welcoming = false
  @State private var starts = false
  /// The place that is near is chosen, when there is one that wants to be.
  private func arrive() async {
    guard Store.shared.log.spots.contains(where: { $0.point != nil }),
      let point = try? await Here.find()
    else { return }
    withAnimation { Store.shared.arrive(at: point) }
  }
  var body: some Scene {
    WindowGroup {
      @Bindable var model = model
      TabView(selection: $tab) {
        Tab("Today", systemImage: "sun.max", value: .today) { Today() }
        Tab("Training", systemImage: "dumbbell", value: .training) { TrainingTab() }
        if Shown.food.isOn {
          Tab("Food", systemImage: "fork.knife", value: .food) {
            NavigationStack { Food().opensPlaces() }
          }
        } else if Shown.weight.isOn {
          Tab("Weight", systemImage: "scalemass", value: .food) {
            NavigationStack { WeightPage() }
          }
        }
        Tab("Recovery", systemImage: "bed.double", value: .recovery) {
          NavigationStack { Recovery().opensPlaces() }
        }
      }
      // What is turned off, here or on the watch, takes its page with it.
      .onChange(of: Shown.off, initial: true) {
        if tab == .food, !Shown.food.isOn, !Shown.weight.isOn { tab = .today }
      }
      .sheet(isPresented: .constant(ProcessInfo.processInfo.arguments.contains("-icons"))) {
        IconSheet()
      }
      .tabBarMinimizeBehavior(.onScrollDown)
      .tabViewBottomAccessory(isEnabled: Store.shared.active != nil) {
        Running().environment(model)
      }
      .fullScreenCover(isPresented: $model.training) {
        Session().environment(model).font(.sans(17)).tint(.brandText)
      }
      .fullScreenCover(isPresented: $welcoming) {
        // One cover has to be gone before the next can open.
        guard starts else { return }
        starts = false
        Store.shared.start()
        model.training = true
      } content: {
        Welcome {
          starts = $0
          welcomed = true
          welcoming = false
        }.font(.sans(17)).tint(.brandText)
      }
      .environment(model).font(.sans(17)).tint(.brandText)
      .task {
        Shown.connect()
        await Store.shared.open()
        Task { await arrive() }
        if ProcessInfo.processInfo.arguments.contains("-session") {
          Store.shared.start()
          model.training = true
        } else if Store.shared.log.isNew, !welcomed, Store.shared.active == nil,
          UserDefaults.standard.string(forKey: "tab") == nil
        {
          var still = Transaction()
          still.disablesAnimations = true
          withTransaction(still) { welcoming = true }
        }
        await Kitchen.shared.open()
        Kitchen.shared.review(Store.shared.log)
      }
      .onChange(of: Kitchen.shared.left) { _, left in
        if let left { Pair.shared.send(left, as: "food") }
      }
      .onChange(of: Store.shared.log.workouts.count) {
        if Kitchen.shared.isOpen { Kitchen.shared.review(Store.shared.log) }
      }
      .onChange(of: Shown.off.subtracting([.repsLeft])) {
        guard Kitchen.shared.isOpen else { return }
        Task {
          await Kitchen.shared.refresh()
          Kitchen.shared.review(Store.shared.log)
        }
      }
      .onChange(of: phase) {
        guard phase == .active else { return }
        Task { await arrive() }
        guard Kitchen.shared.isOpen else { return }
        Task {
          await Kitchen.shared.refresh()
          Kitchen.shared.review(Store.shared.log)
        }
      }
      .task {
        guard let end = UserDefaults.standard.string(forKey: "end"), end != "NO" else { return }
        let part = Double(end) ?? 1
        try? await Task.sleep(for: .seconds(2))
        @MainActor func lists(_ view: UIView) -> [UICollectionView] {
          ((view as? UICollectionView).map { [$0] } ?? []) + view.subviews.flatMap(lists)
        }
        for _ in 0..<8 {
          for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for list in scene.windows.flatMap(lists)
            where list.contentSize.height > list.bounds.height {
              let top = -list.adjustedContentInset.top
              let bottom =
                list.contentSize.height - list.bounds.height + list.adjustedContentInset.bottom
              list.setContentOffset(
                .init(x: 0, y: top + (bottom - top) * part), animated: false)
            }
          }
          try? await Task.sleep(for: .seconds(0.4))
        }
      }
    }
  }
}
