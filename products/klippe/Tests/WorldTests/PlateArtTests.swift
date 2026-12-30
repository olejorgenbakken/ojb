import Driving
import Foundation
import Testing

@testable import World

private let art = Result {
  let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "../../Sources/Klippe/plates.json")
  return try JSONDecoder().decode(PlateArt.self, from: Data(contentsOf: file))
}

@Test func thereIsAPictureOfEachInAllPlaces() throws {
  let art = try art.get()
  #expect(Set(art.pictures.keys) == Set(Achievement.allCases.map(\.rawValue) + ["elsewhereInPeaks"]))
  for one in Achievement.allCases {
    for place in Biome.allCases + [nil] {
      let layers = art.layers(of: one, in: place)
      #expect(!layers.hero.isEmpty && !layers.front.isEmpty && layers.sky.count == 2, "\(one)")
      for shape in layers.far + layers.mid + layers.front + layers.hero {
        #expect(shape.path.count > 1 && (layers.fill(shape) != nil || layers.line(shape) != nil && shape.width! > 0), "\(one)")
      }
    }
  }
}

@Test func eachLetterOfAPathIsRead() throws {
  let art = try art.get()
  var shapes: [PlateArt.Shape] = []
  for picture in art.pictures.values { shapes += picture.hero + (picture.back ?? []) + (picture.road ?? []) }
  for land in art.lands.values { shapes += land.far + land.mid + land.front }
  #expect(shapes.count > 4000)
  for shape in shapes {
    for text in [shape.d, shape.clip ?? shape.d] {
      let steps = PlateArt.Step.all(in: text)
      #expect(steps.count == text.count(where: \.isLetter), "\(text)")
      guard case .move = steps.first else {
        Issue.record("\(text)")
        continue
      }
    }
  }
  #expect(
    PlateArt.Step.all(in: "M-16 .5L2 3Q4 5 6 -7.25C1 2 3 4 5 6Z")
      == [.move([-16, 0.5]), .line([2, 3]), .bend([4, 5], to: [6, -7.25]), .curve([1, 2], [3, 4], to: [5, 6]), .close])
}

/// A place gives its own colours to what stands in it.
@Test func aPictureTakesTheColoursOfItsPlace() throws {
  let art = try art.get()
  let colours = Biome.allCases.map { place in
    let layers = art.layers(of: .downhill, in: place)
    return layers.front.compactMap(layers.fill)
  }
  #expect(Set(colours).count == 6)
}
