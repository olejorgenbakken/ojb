/// The colours of the menus, as on a screen. `BRAND.md` says what each is for.
public enum Brand {
  public static let deepWater: UInt32 = 0x2C2440
  public static let paleStone: UInt32 = 0xF3E7D6
  public static let evening: UInt32 = 0xF0C3AE
  public static let lichen: UInt32 = 0xC9D24A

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
