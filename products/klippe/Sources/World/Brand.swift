/// The colours of the menus, as on a screen. They are in `BrandColours.swift`, and `brand/colours.md` says what each is for.
public enum Brand {
  /// What is not the same by day and by night.
  public struct Menu: Sendable {
    /// Behind the cards.
    public let page: UInt32
    /// Written right on the page.
    public let words: UInt32
    /// Around what is selected, and around the main button.
    public let edge: UInt32

    public static let day = Menu(page: evening, words: deepWater, edge: deepWater)
    public static let night = Menu(page: deepWater, words: paleStone, edge: lichen)
  }
}
