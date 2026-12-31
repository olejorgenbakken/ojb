import Driving
import SwiftUI
import World

/// The upgrades that paid for the track, beside the nut that counts it: their signs, each with its share under it. What places it says
/// where, and when it is, so that a touch ends both at once.
struct PaidView: View {
  let game: Game
  /// Seconds since the count began.
  let time: Double
  /// What there is room for beside the nut.
  let width: Double
  @Environment(\.accessibilityReduceMotion) private var isStill

  static let most = 6
  /// Three in a row where it is narrow, and all of them where there is room for the widest share under each.
  private var columns: Int { width >= 94 * Double(Self.most) ? Self.most : 3 }

  var body: some View {
    let shares = Array(game.shares.prefix(Self.most))
    // They come before the count then, and stay for a second.
    if !isStill || time > -0.2 && time < 0.8 {
      Grid(alignment: .top, horizontalSpacing: 14, verticalSpacing: 14) {
        ForEach(Array(stride(from: 0, to: shares.count, by: columns)), id: \.self) { first in
          GridRow {
            ForEach(shares.indices.dropFirst(first).prefix(columns), id: \.self) { index in
              sign(shares[index]).rotation3DEffect(.degrees(isStill ? 0 : turn(index)), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            }
          }
        }
      }
      .allowsHitTesting(false)
      .accessibilityElement()
      .accessibilityLabel(shares.map { "\($0.upgrade.title) gave \($0.words)" }.joined(separator: ", "))
    }
  }

  /// They come one by one and leave together.
  private func turn(_ index: Int) -> Double {
    let late = Moves.paidApart * Double(index)
    return time < Moves.paidLasts / 2 ? Moves.paid(time - late) : Moves.paid(time)
  }

  private func sign(_ share: Game.Share) -> some View {
    VStack(spacing: 5) {
      SignView(upgrade: share.upgrade, level: game.level(share.upgrade), size: 44)
      HStack(spacing: 3) {
        if case .nuts = share.gift { NutView(size: 15) } else { PlugView(high: 17) }
        Text(share.number)
      }
      .displayFont(15, nil)
      .monospacedDigit()
      .plate()
    }
    .fixedSize()
  }
}

extension Game.Share {
  private static let style = FloatingPointFormatStyle<Double>(locale: Locale(identifier: "en")).precision(.fractionLength(0...2))

  fileprivate var number: String {
    switch gift {
    case .nuts(let nuts): "+\(nuts)"
    case .times(let times): "+\(times.formatted(Self.style))"
    }
  }

  fileprivate var words: String {
    switch gift {
    case .nuts(let nuts): "\(nuts) nuts"
    case .times(let times): "\(times.formatted(Self.style)) revs"
    }
  }
}
