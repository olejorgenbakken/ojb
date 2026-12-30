import SwiftUI
import WidgetKit

/// A picture from the app, whole and never cut by the edge. A muscle is round, as it is in the app.
struct Shot: View {
  private var image: UIImage, side: CGFloat, isRound: Bool

  /// Nothing when pictures are off, or when there is none.
  init?(_ name: String?, _ side: CGFloat) {
    // One that is larger than it is shown can stop a Live Activity from starting.
    let pixels = CGSize(width: side * 3, height: side * 3)
    guard let name, let data = WidgetPicture.data(name),
      let image = UIImage(data: data)?.preparingThumbnail(of: pixels)
    else { return nil }
    (self.image, self.side, isRound) = (image, side, name.hasPrefix("muscle-"))
  }

  var body: some View {
    let shape = isRound ? AnyShape(.circle) : AnyShape(.rect(cornerRadius: side * 0.24))
    Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor)
      .scaledToFit().clipShape(shape).frame(width: side, height: side)
      .background(.primary.opacity(0.07), in: shape)
      .accessibilityHidden(true)
  }
}

/// The lines of a widget, with a picture when that is chosen and there is room for both.
struct Pictured<Lines: View, More: View, Note: View>: View {
  var title: String, symbol: String, colour: Color, picture: String?
  @ViewBuilder var lines: Lines
  /// The first to go when a small widget has a picture and too little room.
  @ViewBuilder var more: More
  /// Left out of a small widget with a picture.
  @ViewBuilder var note: Note
  @Environment(\.widgetFamily) private var family

  var body: some View {
    if let shot = Shot(picture, family == .systemSmall ? 44 : 104) {
      ViewThatFits(in: .vertical) {
        if family == .systemSmall {
          under(shot) {
            lines
            more
          }
          under(shot) { lines }
        } else {
          HStack {
            text
            Spacer(minLength: 8)
            shot
          }
        }
        text
      }
    } else {
      text
    }
  }

  private func under(_ shot: Shot, @ViewBuilder _ words: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .top) {
        shot
        Spacer(minLength: 0)
        Image(systemName: symbol).font(.headline).foregroundStyle(colour).accessibilityLabel(title)
      }
      Spacer(minLength: 4)
      words()
    }.lineLimit(2).minimumScaleFactor(0.7)
  }

  private var text: some View {
    VStack(alignment: .leading) {
      AreaLabel(title, symbol, colour)
      lines
      more
      note
    }
  }
}
