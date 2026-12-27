import SwiftUI

@main struct ProgressSketch: App {
  @Environment(\.scenePhase) private var phase
  @State private var model = Model()
  /// Training and food are pages in these, and a sketch can still be started at them.
  @State private var tab =
    ["training": "plan", "plan": "plan", "body": "body"][
      UserDefaults.standard.string(forKey: "tab") ?? ""] ?? "today"
  var body: some Scene {
    WindowGroup {
      @Bindable var model = model
      TabView(selection: $tab) {
        Tab("Today", systemImage: "sun.max", value: "today") { Today() }
        Tab("Plan", systemImage: "list.bullet.clipboard", value: "plan") { PlanPage() }
        Tab("Progress", systemImage: "chart.line.uptrend.xyaxis", value: "body") {
          NavigationStack { BodyPage().opensPlaces() }
        }
      }
      .sheet(isPresented: .constant(ProcessInfo.processInfo.arguments.contains("-icons"))) {
        IconSheet()
      }
      .tabBarMinimizeBehavior(.onScrollDown)
      .tabViewBottomAccessory(isEnabled: Store.shared.active != nil) {
        Running().environment(model)
      }
      .fullScreenCover(isPresented: $model.training) {
        Session().environment(model).font(.sans(17)).tint(.go)
      }
      .environment(model).font(.sans(17)).tint(.go)
      .task {
        await Store.shared.open()
        if ProcessInfo.processInfo.arguments.contains("-session") {
          Store.shared.start()
          model.training = true
        }
        await Kitchen.shared.open()
        Kitchen.shared.review(Store.shared.log)
      }
      .onChange(of: Store.shared.log.workouts.count) {
        if Kitchen.shared.isOpen { Kitchen.shared.review(Store.shared.log) }
      }
      .onChange(of: phase) {
        guard phase == .active, Kitchen.shared.isOpen else { return }
        Task {
          await Kitchen.shared.refresh()
          Kitchen.shared.review(Store.shared.log)
        }
      }
      .task {
        guard UserDefaults.standard.bool(forKey: "end") else { return }
        try? await Task.sleep(for: .seconds(2))
        func lists(_ view: UIView) -> [UICollectionView] {
          ((view as? UICollectionView).map { [$0] } ?? []) + view.subviews.flatMap(lists)
        }
        for _ in 0..<3 {
          for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for list in scene.windows.flatMap(lists)
            where list.contentSize.height > list.bounds.height {
              list.setContentOffset(
                .init(
                  x: 0,
                  y: list.contentSize.height - list.bounds.height + list.adjustedContentInset.bottom
                ), animated: false)
            }
          }
          try? await Task.sleep(for: .seconds(0.4))
        }
      }
    }
  }
}
