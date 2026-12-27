import SwiftUI

@main struct ProgressSketch: App {
  @State private var model = Model()
  @State private var tab = UserDefaults.standard.string(forKey: "tab") ?? "today"
  @State private var search = ""
  init() {
    Look.ready
    guard UserDefaults.standard.string(forKey: "face") == "sans" else { return }
    let bar = UINavigationBar.appearance()
    bar.largeTitleTextAttributes = [
      .font: UIFont(name: "InstrumentSans-Medium", size: 34) ?? .boldSystemFont(ofSize: 34)
    ]
    bar.titleTextAttributes = [
      .font: UIFont(name: "InstrumentSans-Medium", size: 17) ?? .boldSystemFont(ofSize: 17)
    ]
  }
  var body: some Scene {
    WindowGroup {
      @Bindable var model = model
      TabView(selection: $tab) {
        Tab("Today", systemImage: "sun.max", value: "today") { Today() }
        Tab("Training", systemImage: "dumbbell", value: "training") { Training() }
        Tab("Food", systemImage: "fork.knife", value: "food") { Food() }
        Tab("Body", systemImage: "figure", value: "body") { NavigationStack { BodyPage() } }
        Tab("Search", systemImage: "magnifyingglass", value: "search", role: .search) {
          NavigationStack {
            List(
              ["Skyr", "Banana", "Chicken wrap", "Bench press", "Hack squat"].filter {
                search.isEmpty || $0.localizedStandardContains(search)
              }, id: \.self
            ) { Text($0) }
            .navigationTitle("Search").searchable(text: $search, prompt: "Food and exercises")
          }
        }
      }
      .sheet(isPresented: .constant(ProcessInfo.processInfo.arguments.contains("-icons"))) {
        IconSheet()
      }
      .tabBarMinimizeBehavior(.onScrollDown)
      .tabViewBottomAccessory(isEnabled: model.running) { Running().environment(model) }
      .fullScreenCover(isPresented: $model.training) {
        Session().environment(model).font(.sans(17)).tint(.go)
      }
      .environment(model).font(.sans(17)).tint(.go)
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
      .onAppear {
        if ProcessInfo.processInfo.arguments.contains("-session") { model.training = true }
        if ProcessInfo.processInfo.arguments.contains("-running") {
          model.running = true
          model.restUntil = .now + 96
        }
      }
      .onChange(of: model.training) { if model.training { model.running = true } }
    }
  }
}
