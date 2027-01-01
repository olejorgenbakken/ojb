import Foundation

/// What the player has set in the menu. It is the same in all runs.
public struct PlayerSettings: Equatable, Sendable {
  public enum Controls: String, CaseIterable, Sendable { case twoThumbs, oneThumb }

  public var controls = Controls.twoThumbs
  /// From 0 to 1.
  public var volume = 1.0
  public var hasHaptics = true
  /// For colour blindness: a dark edge around nuts. A spark plug is pale on dark for all.
  public var isEdged = false
  /// Strips on the road and a knock right before an edge. It costs nothing, and is off from the start.
  public var warnsAtEdge = false
  /// How many times the car has been started with the thumbs, up to `learned`. Then the lamps of the car say it without words.
  public var starts = 0
  public static let learned = 3

  public init() {}

  public init(from store: UserDefaults) {
    controls = store.string(forKey: "controls").flatMap(Controls.init) ?? controls
    volume = min(max(store.object(forKey: "volume") as? Double ?? volume, 0), 1)
    hasHaptics = store.object(forKey: "hasHaptics") as? Bool ?? hasHaptics
    isEdged = store.bool(forKey: "isEdged")
    warnsAtEdge = store.bool(forKey: "warnsAtEdge")
    starts = store.integer(forKey: "starts")
  }

  public func save(to store: UserDefaults) {
    store.set(controls.rawValue, forKey: "controls")
    store.set(volume, forKey: "volume")
    store.set(hasHaptics, forKey: "hasHaptics")
    store.set(isEdged, forKey: "isEdged")
    store.set(warnsAtEdge, forKey: "warnsAtEdge")
    store.set(starts, forKey: "starts")
  }
}
