#if canImport(CoreML)
  import CoreML
  import Foundation
  import Testing

  @testable import Media

  /// Fetches the language model as the app does, since it is made on Linux, which cannot run it.
  struct StoryReaderTests {
    static let release = "https://github.com/olejorgenbakken/ojb/releases/download/stories-1/"

    /// "Represent this sentence for searching relevant passages: a rat wants to be a chef in Paris".
    static let words: [Int32] = [
      101, 5050, 2023, 6251, 2005, 6575, 7882, 13768, 1024, 1037, 9350, 4122, 2000, 2022, 1037,
      10026, 1999, 3000, 102,
    ]

    /// The first 64 of the 384 numbers the model gave before it was converted, times 1000.
    static let expected: [Float] = [
      -5, -6, 10, -35, -53, 3, 73, 6, -89, -41, -14, -84, -61, 79, -15, -44, -7, 39, -6, 24, -38,
      -57, 44, -35, 0, -35, 30, 47, -24, -86, 37, -33, 9, -78, 25, 43, 24, -21, 61, 112, 59, -47,
      10, -28, 104, -13, -18, -63, -44, -65, -63, -21, -16, -44, -4, 41, 50, 39, -10, 64, 26, 42,
      -102, 74,
    ]

    @Test(.timeLimit(.minutes(5))) func `the converted model answers as the original`() async throws
    {
      let place = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
      defer { try? FileManager.default.removeItem(at: place) }
      let package = place.appending(path: "Meaning.mlpackage")
      let data = package.appending(path: "Data/com.apple.CoreML")
      try FileManager.default.createDirectory(
        at: data.appending(path: "weights"), withIntermediateDirectories: true)
      for (name, target) in [
        ("Manifest.json", package.appending(path: "Manifest.json")),
        ("model.mlmodel", data.appending(path: "model.mlmodel")),
        ("weight.bin", data.appending(path: "weights/weight.bin")),
      ] {
        let address = try #require(URL(string: Self.release + name))
        let (file, answer) = try await URLSession.shared.download(from: address)
        try #require((answer as? HTTPURLResponse)?.statusCode == 200)
        try FileManager.default.moveItem(at: file, to: target)
      }
      let compiled = try await MLModel.compileModel(at: package)
      defer { try? FileManager.default.removeItem(at: compiled) }
      let model = try MLModel(contentsOf: compiled)
      let meaning = try StoryReader.meaning(of: Self.words, in: model)
      try #require(meaning.count == 384)
      #expect(abs(meaning.reduce(0) { $0 + $1 * $1 } - 1) < 0.01)
      let near = zip(meaning, Self.expected).reduce(0) { $0 + $1.0 * $1.1 }
      let lengths = [Array(meaning.prefix(64)), Self.expected].map {
        $0.reduce(0) { $0 + $1 * $1 }.squareRoot()
      }
      #expect(near / (lengths[0] * lengths[1]) > 0.98)
      // Another length, since the model takes 3 to 64 words.
      #expect(try StoryReader.meaning(of: [101, 9350, 102], in: model).count == 384)
    }
  }
#endif
