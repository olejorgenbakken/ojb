import CoreHaptics
import Driving
import SwiftUI

/// How the game is driven, how loud it is, and what is made clearer for those who do not see all colours. All of it works
/// at once. What was achieved is under it, until it has a page of its own.
struct SettingsView: View {
  @Bindable var menu: Menu
  @Environment(\.fit) private var fit
  /// An iPhone can, and so can what is under the fingers on a Mac. An iPad cannot.
  private static let canPlayHaptics: Bool = {
    #if os(macOS)
      true
    #else
      CHHapticEngine.capabilitiesForHardware().supportsHaptics
    #endif
  }()

  var body: some View {
    VStack(spacing: 16) {
      ViewThatFits(in: .vertical) {
        content
        ScrollView { content }
      }
      .frame(maxHeight: .infinity, alignment: .top)
      .padding(-5)
      WideButton(isMain: true, act: menu.hideSettings) { Worded("Done", symbol: "checkmark") }
    }
    .padding(16)
    .frame(maxWidth: 640 * fit.scale)
    .frame(maxWidth: .infinity)
    .textFont()
    .foregroundStyle(.words)
    .background(.page)
    .tint(HourStyle.edge)
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("Settings").displayFont(32, .largeTitle)
      if menu.hasHands { controls } else { keys }
      volume
      if Self.canPlayHaptics { Toggle("Haptics", isOn: $menu.settings.hasHaptics).toggleStyle(.switch).frame(minHeight: 44) }
      colours
      achievements
    }
    // The ring around what is selected is outside the card.
    .padding(5)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  // MARK: Driving

  @ViewBuilder private var controls: some View {
    let cards = Group {
      card(.twoThumbs, "Two thumbs", "The first one down steers. Tap anywhere with the other to jump, and hold to glide")
      card(.oneThumb, "One thumb", "Drag to steer, flick up to jump, and hold to glide")
    }
    if fit.isWide { HStack(spacing: 12) { cards }.fixedSize(horizontal: false, vertical: true) } else { VStack(spacing: 12) { cards } }
  }

  private func card(_ controls: PlayerSettings.Controls, _ title: String, _ text: String) -> some View {
    let isSelected = menu.settings.controls == controls
    return Button {
      menu.settings.controls = controls
    } label: {
      VStack(alignment: .leading, spacing: 4) {
        Text(title).displayFont(17)
        Text(text).textFont(16, .callout).multilineTextAlignment(.leading)
      }
      .padding(12)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .modifier(Chosen(isSelected: isSelected))
    }
    .buttonStyle(Held())
    .focusable(false)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  private var keys: some View {
    Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 6) {
      key("Steer", "← and →, or A and D")
      key("Jump, and hold to glide", "Space, ↑ or W")
      key("Pause", "Esc")
      key("Sound on or off", "M")
      key("New run", "R")
    }
  }

  private func key(_ title: String, _ keys: String) -> some View {
    GridRow {
      Text(title)
      Text(keys).textFont(isStrong: true)
    }
  }

  // MARK: Sound and sight

  private var volume: some View {
    HStack(spacing: 16) {
      Text("Volume")
      Slider(value: $menu.settings.volume, in: 0...1) { Text("Volume") }.labelsHidden()
      Text(menu.settings.volume, format: .percent.precision(.fractionLength(0)))
        .monospacedDigit()
        .frame(minWidth: 52 * fit.scale, alignment: .trailing)
        .accessibilityHidden(true)
    }
    .frame(minHeight: 44)
  }

  private var colours: some View {
    Toggle(isOn: $menu.settings.isEdged) {
      VStack(alignment: .leading, spacing: 4) {
        Text("Dark edges on nuts")
        Text("For colour blindness. Always on with Differentiate Without Colour in the settings of the system").textFont(16, .callout)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .toggleStyle(.switch)
  }

  // MARK: What was achieved

  /// The others are only counted.
  private var achievements: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Achievements, \(menu.wall.count) of \(Achievement.allCases.count)").textFont(isStrong: true)
      ForEach(Achievement.allCases.filter { menu.wall[$0] != nil }, id: \.self) {
        Text("\($0.title): \($0.fact.text)").textFont(16, .callout)
      }
    }
  }
}
