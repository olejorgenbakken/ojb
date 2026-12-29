import Synchronization

/// Plays the run. The app sends cues from the main thread, and the audio thread asks for samples. Neither
/// waits for the other.
///
/// There are three places for a cue: one that is written, one that is read, and one between them that
/// both swap theirs with. So nothing is ever read while it is written.
public final class Band: Sendable {
  /// The place between the two, and 4 more when the cue in it has not been read.
  private let between = Atomic(1)
  private static let isNew = 4
  /// Samples a second.
  public static let rate = 48_000.0
  private nonisolated(unsafe) let places: UnsafeMutablePointer<Cue>
  /// Only for the main thread.
  private nonisolated(unsafe) var written = 0
  /// Only for the audio thread, both of them.
  private nonisolated(unsafe) var read = 2
  private nonisolated(unsafe) var mixer: Mixer

  public init(style: Style) {
    mixer = Mixer(style)
    places = .allocate(capacity: 3)
    places.initialize(repeating: Cue(), count: 3)
  }

  deinit { places.deallocate() }

  /// From one thread only.
  public func send(_ cue: Cue) {
    places[written] = cue
    written = between.exchange(written | Self.isNew, ordering: .acquiringAndReleasing) & 3
  }

  /// Fills both sides with the next samples. From one thread only. It takes no lock and
  /// allocates nothing.
  public func render(
    left: UnsafeMutableBufferPointer<Float>, right: UnsafeMutableBufferPointer<Float>
  ) {
    var cue: Cue?
    if between.load(ordering: .relaxed) & Self.isNew != 0 {
      read = between.exchange(read, ordering: .acquiringAndReleasing) & 3
      cue = places[read]
    }
    mixer.render(cue, left: left, right: right)
  }
}
