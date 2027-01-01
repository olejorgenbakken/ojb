#if canImport(CoreML)
  import CoreML
  public import Foundation

  /// Finds titles from a description, with the language model that `open-data/model.py` makes.
  public actor StoryReader {
    private let stories: Stories
    private let model: MLModel

    public init(stories: URL, model: URL) throws {
      self.stories = try Stories(Data(contentsOf: stories, options: .mappedIfSafe))
      self.model = try MLModel(contentsOf: model)
    }

    public func titles(for text: String) throws -> [Stories.Title] {
      stories.titles(
        for: text, meaning: try Self.meaning(of: stories.numbers(for: text), in: model))
    }

    static func meaning(of words: [Int32], in model: MLModel) throws -> [Float] {
      let input = try MLDictionaryFeatureProvider(dictionary: [
        "words": MLMultiArray(MLShapedArray(scalars: words, shape: [1, words.count]))
      ])
      let answer = try model.prediction(from: input).featureValue(for: "meaning")?.multiArrayValue
      return answer.map { MLShapedArray<Float>(converting: $0).scalars } ?? []
    }
  }
#endif
