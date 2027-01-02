import Shapes
import Testing

@testable import World

/// What is cut in the front of a nut, from the left.
private func read(_ batches: [Batch]) -> String {
  let first = Blocks.engraved + Nut.Piece.allCases.count
  return batches.filter { $0.mesh >= first && ($0.mesh - first).isMultiple(of: 3) }.map { String(Digits.signs[($0.mesh - first) / 3]) }.joined()
}

/// Any pay a track can have is cut whole and inside the front.
@Test func anyPayHasRoom() {
  let meshes = Blocks.meshes
  for text in ["0", "7", "42", "111", "123", "888", "1234"] {
    let drawn = Nut.drawn(text, at: Transform(), size: 1, dark: 0)
    #expect(read(drawn) == text)
    for one in drawn.filter({ $0.mesh >= Blocks.engraved + Nut.Piece.allCases.count }) {
      for vertex in meshes[one.mesh].vertices {
        let at = (one.instances[0].transform * SIMD4(vertex.position, 1)).xyz
        #expect(abs(at.x) < Nut.Body.brass.room.x + 0.01 && abs(at.y) < Nut.Body.brass.room.y + 0.01 && at.z < -0.4)
      }
    }
  }
}

// MARK: The digits

/// Each has the holes it must have, no part of a wall goes past another, and the corners are not cut off.
@Test func theDigitsAreClean() {
  let holes: [Character: Int] = ["0": 1, "6": 1, "8": 2, "9": 1]
  for (index, sign) in Digits.signs.enumerated() {
    let outlines = Digits.outlines(of: sign)
    #expect(outlines.count == 1 + (holes[sign] ?? 0), "\(sign) has \(outlines.count)")
    let (top, walls, floor) = (Digits.meshes[index * 3], Digits.meshes[index * 3 + 1], Digits.meshes[index * 3 + 2])
    func area(_ mesh: Mesh) -> Float {
      stride(from: 0, to: mesh.indices.count, by: 3).reduce(0) { sum, at in
        let c = (0..<3).map { mesh.vertices[Int(mesh.indices[at + $0])].position }
        return sum + abs((c[1].x - c[0].x) * (c[2].y - c[0].y) - (c[1].y - c[0].y) * (c[2].x - c[0].x)) / 2
      }
    }
    // Together they cover the tile once.
    let tile = (Digits.width(sign) + Digits.gap) * (1 + 2 * Digits.margin)
    #expect(abs(area(top) + area(walls) + area(floor) - tile) < 0.003, "\(sign): \(area(top) + area(walls) + area(floor)) of \(tile)")
    #expect(top.triangles + walls.triangles + floor.triangles < 1200, "\(sign)")
  }
  // A dot has four corners, and so has each end of a line.
  #expect(Digits.outlines(of: ".")[0].count == 4)
}
