import SwiftUI

/// One window with the game in it. `PhoneApp` and `MacApp` say how a hand reaches it.
struct KlippeApp: App {
  #if os(macOS)
    @NSApplicationDelegateAdaptor private var delegate: Delegate
  #endif
  @State private var menu = Drive.menu()

  var body: some Scene {
    #if os(macOS)
      Window("Klippe", id: "klippe") {
        Desk(menu: menu)
          .ignoresSafeArea()
          .frame(minWidth: 400, minHeight: 480)
      }
      .defaultSize(width: 1280, height: 800)
      .windowStyle(.hiddenTitleBar)
      .windowResizability(.contentMinSize)
      .commands { GameCommands(menu: menu) }
    #else
      WindowGroup {
        Phone(menu: menu)
          .ignoresSafeArea()
          .persistentSystemOverlays(.hidden)
          // A thumb near the bottom must not leave the game by one swipe.
          .defersSystemGestures(on: .bottom)
          .statusBarHidden()
      }
      .commands { GameCommands(menu: menu) }
    #endif
  }
}

/// In the menu bar of a Mac and an iPad.
private struct GameCommands: Commands {
  @Bindable var menu: Menu

  var body: some Commands {
    CommandGroup(replacing: .appSettings) {
      Button("Settings…") { menu.showSettings() }.keyboardShortcut(",")
    }
    CommandGroup(replacing: .newItem) {
      Button("New Run…") { menu.askForNewRun() }.keyboardShortcut("n")
    }
    CommandMenu("Game") {
      Button("Pause") { menu.pause() }.disabled(!menu.isDriving)
      Button(menu.settings.volume > 0 ? "Turn Sound Off" : "Turn Sound On") { menu.toggleSound() }
      Toggle("Dark Edges on Nuts and ×", isOn: $menu.settings.isEdged)
    }
  }
}
