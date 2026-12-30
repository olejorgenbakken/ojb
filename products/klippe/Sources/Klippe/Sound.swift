import AVFoundation
import Driving
import Tones

/// Plays what `Tones` makes. Without somewhere to play it, the game is silent and goes on.
@MainActor
final class Sound {
  private let engine = AVAudioEngine()
  /// The one value that decides the character of the sound. The repo owner chose `toybox`, and `--sound gravel` or `--sound pulse` tries another.
  private static let style: Style = {
    let words = CommandLine.arguments
    guard let index = words.firstIndex(of: "--sound"), words.indices.contains(index + 1) else { return .toybox }
    return Style(rawValue: words[index + 1]) ?? .toybox
  }()
  private let band = Band(style: Sound.style)
  private var cue = Cue()
  private var untilStart = 0.0
  /// From 0 to 1.
  var volume = 1.0 { didSet { if volume != oldValue { engine.mainMixerNode.outputVolume = Float(volume) } } }

  init() {
    guard let format = AVAudioFormat(standardFormatWithSampleRate: Band.rate, channels: 2)
    else { return }
    let source = Self.source(band, format: format)
    engine.attach(source)
    engine.connect(source, to: engine.mainMixerNode, format: format)
  }

  /// Not on the main actor, or Swift would stop the app when the audio thread runs the closure.
  private nonisolated static func source(_ band: Band, format: AVAudioFormat) -> AVAudioSourceNode {
    AVAudioSourceNode(format: format) { @Sendable _, _, _, list in
      let sides = UnsafeMutableAudioBufferListPointer(list)
      guard sides.count == 2 else { return noErr }
      band.render(
        left: UnsafeMutableBufferPointer(sides[0]), right: UnsafeMutableBufferPointer(sides[1]))
      return noErr
    }
  }

  /// Once for each frame. When it is not called, the sound fades out by itself.
  func update(game: Game, isBetween: Bool, step: Double) {
    // The engine stops when headphones come or go.
    untilStart -= step
    if !engine.isRunning, untilStart <= 0 {
      untilStart = 1
      // Without a device to play on, connecting would stop the app.
      if engine.outputNode.outputFormat(forBus: 0).sampleRate > 0 {
        engine.connect(engine.mainMixerNode, to: engine.outputNode, format: nil)
        try? engine.start()
      }
    }
    cue.follow(game, isBetween: isBetween)
    band.send(cue)
  }

  /// For what the player tries to choose, before the run does it. A choice that cannot be made is heard too.
  func choose(_ option: Run.Option, in run: Run, fastening: Double) {
    cue.choose(option, in: run, fastening: fastening)
  }

  /// For what is not chosen, as moving in the menu.
  func act(_ action: Cue.Action) {
    cue.act(action)
  }
}
