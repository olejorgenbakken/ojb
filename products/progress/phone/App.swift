import SwiftUI

@main struct ProgressSketch: App {
  @State private var model = Model()
  @State private var tab = UserDefaults.standard.string(forKey: "tab") ?? "today"
  var body: some Scene {
    WindowGroup {
      @Bindable var model = model
      TabView(selection: $tab) {
        Tab("Today", systemImage: "sun.max", value: "today") { Today() }
        Tab("Training", systemImage: "dumbbell", value: "training") { Training() }
        Tab("Food", systemImage: "fork.knife", value: "food") { Food() }
        Tab("Body", systemImage: "figure", value: "body") { NavigationStack { BodyPage() } }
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
