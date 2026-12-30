/// What the player feels in the hand between two tracks. Nothing else does it.
public enum Haptic: Equatable, Sendable {
  case bought, trackChosen
  /// Something legendary came for sale.
  case legendary

  public init?(from old: Run, to new: Run) {
    let isNewShelf = old.stage != .workshop || new.timesRenewed > old.timesRenewed
    if new.number > old.number {
      self = .trackChosen
    } else if new.stage != .workshop {
      return nil
    } else if isNewShelf {
      guard new.hasLegendaryOffer else { return nil }
      self = .legendary
    } else if new.offers.count < old.offers.count || new.tool != old.tool || new.model != old.model {
      self = .bought
    } else {
      return nil
    }
  }
}
