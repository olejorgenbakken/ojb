import Foundation

/// What the player has set in the menu. It is the same in all runs.
public struct PlayerSettings: Equatable, Sendable {
  public enum Controls: String, CaseIterable, Sendable { case twoThumbs, oneThumb }

  public var controls = Controls.twoThumbs
  /// From 0 to 1.
  public var volume = 1.0
  /// For colour blindness: a dark edge around nuts and `×`.
  public var isEdged = false

  public init() {}

  public init(from store: UserDefaults) {
    controls = store.string(forKey: "controls").flatMap(Controls.init) ?? controls
    volume = min(max(store.object(forKey: "volume") as? Double ?? volume, 0), 1)
    isEdged = store.bool(forKey: "isEdged")
  }

  public func save(to store: UserDefaults) {
    store.set(controls.rawValue, forKey: "controls")
    store.set(volume, forKey: "volume")
    store.set(isEdged, forKey: "isEdged")
  }
}
