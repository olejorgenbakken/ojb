import OJBTokens
import SwiftUI

/// What is behind a page about one thing: its colour, and its wide picture when
/// it has one.
struct Backing: Equatable {
  /// A picture, drawn as nothing but its colour.
  let tone: URL?
  var backdrop: URL?
  /// How far below the bar the wide picture ends.
  var reach: CGFloat = 0
}

/// Scrolls away with the page, though a list only moves its own rows.
private struct Behind: ViewModifier {
  let backing: Backing?

  @State private var scrolled = Scrolled()
  @AppStorage("tone") private var hasTone = true

  private struct Scrolled: Equatable {
    var offset: CGFloat = 0
    var top: CGFloat = 0
  }

  func body(content: Content) -> some View {
    content
      .onScrollGeometryChange(for: Scrolled.self) {
        // Past this nothing of it is left to see.
        Scrolled(
          offset: min($0.contentOffset.y + $0.contentInsets.top, 1000),
          top: $0.contentInsets.top)
      } action: {
        scrolled = $1
      }
      .background {
        if let backing {
          ZStack(alignment: .top) {
            if hasTone {
              ToneFill(address: backing.tone).offset(y: -max(scrolled.offset, 0))
            }
            if let address = backing.backdrop {
              backdrop(address, height: scrolled.top + backing.reach)
            }
          }
          .frame(maxHeight: .infinity, alignment: .top)
          .ignoresSafeArea()
          .allowsHitTesting(false)
          .accessibilityHidden(true)
        }
      }
      .background(Color("bg", bundle: .tokens))
  }

  /// Grows when the page is pulled down, so there is never a gap above it.
  private func backdrop(_ address: URL, height: CGFloat) -> some View {
    Color("surface", bundle: .tokens)
      .frame(height: height + max(-scrolled.offset, 0))
      .overlay {
        AsyncImage(url: address) {
          $0.resizable().scaledToFill()
        } placeholder: {
          Color.clear
        }
      }
      .overlay(alignment: .top) {
        // The clock and the buttons are on it, whatever the picture is.
        LinearGradient(
          colors: [Color("bg", bundle: .tokens).opacity(0.75), .clear],
          startPoint: .top, endPoint: .bottom
        )
        .frame(height: scrolled.top)
      }
      .clipped()
      #if os(macOS)
        .backgroundExtensionEffect()
      #endif
      .offset(y: -max(scrolled.offset, 0))
  }
}

/// Only the hue comes from the picture. How light it is comes from the design
/// system, so text on it is as easy to read whatever the picture is.
private struct ToneFill: View {
  let address: URL?

  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let tint = scheme == .dark ? Tone.dark : Tone.light
    AsyncImage(url: address) { image in
      Color(white: tint.grey)
        .overlay {
          image.resizable().scaledToFill().saturation(tint.saturation).blendMode(.color)
        }
        .clipped()
        .compositingGroup()
        // The blur fades out at the edges, which is only wanted at the end.
        .padding(.horizontal, -Tone.blur)
        .padding(.top, -Tone.blur)
        .blur(radius: Tone.blur)
    } placeholder: {
      Color.clear
    }
    .frame(height: 512)
  }
}

extension View {
  /// On the page colour, with what a thing looks like behind it.
  func behind(_ backing: Backing?) -> some View {
    modifier(Behind(backing: backing))
  }
}
