import SceneKit
import simd

/// The skin as it is drawn, with four triangles for each one that is measured, so its outline has no
/// corners from close by. A new point lies on the curve between two others and not on the line.
struct Fine {
  let shape: [SCNGeometrySource], faces: SCNGeometryElement
  let weights: SCNGeometrySource, indices: SCNGeometrySource

  init(_ body: Body) {
    var (points, normals, places) = (body.points, body.normals, body.places)
    var (pulls, pullers, faces) = (body.pulls, body.pullers, body.faces)
    // The watch shows the whole body on a small screen.
    #if !os(watchOS)
      let head = UInt8(body.order.firstIndex(of: "head")!)
      var halves: [UInt64: UInt32] = [:]
      halves.reserveCapacity(faces.count)
      func half(_ a: UInt32, _ b: UInt32) -> UInt32 {
        let key = UInt64(min(a, b)) << 32 | UInt64(max(a, b))
        if let known = halves[key] { return known }
        let (i, j, new) = (Int(a), Int(b), UInt32(points.count))
        let (n, m, line) = (normals[i], normals[j], points[j] - points[i])
        // The mouth lies folded right under the face, and would come through it.
        let isFace = [i, j].allSatisfy { k in
          (0..<4).contains { pullers[k][$0] == head && pulls[k][$0] > 0.5 }
        }
        let out = isFace ? .zero : m * simd_dot(line, m) - n * simd_dot(line, n)
        points.append((points[i] + points[j]) / 2 + out / 8)
        normals.append(simd_normalize(n + m))
        places.append((places[i] + places[j]) / 2)
        var bones: [UInt8: Float] = [:]
        for k in 0..<4 {
          bones[pullers[i][k], default: 0] += pulls[i][k]
          bones[pullers[j][k], default: 0] += pulls[j][k]
        }
        let most = bones.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.prefix(4)
        let sum = most.reduce(0) { $0 + $1.value }
        var (pull, puller) = (SIMD4<Float>.zero, SIMD4<UInt8>.zero)
        for (k, one) in most.enumerated() { (pull[k], puller[k]) = (one.value / sum, one.key) }
        pulls.append(pull)
        pullers.append(puller)
        halves[key] = new
        return new
      }
      faces = stride(from: 0, to: faces.count, by: 3).flatMap { f -> [UInt32] in
        let (a, b, c) = (faces[f], faces[f + 1], faces[f + 2])
        let (ab, bc, ca) = (half(a, b), half(b, c), half(c, a))
        return [a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca]
      }
    #endif
    func source<T>(
      _ all: [T], _ semantic: SCNGeometrySource.Semantic, _ parts: Int, float: Bool = true
    ) -> SCNGeometrySource {
      SCNGeometrySource(
        data: all.withUnsafeBytes { Data($0) }, semantic: semantic, vectorCount: all.count,
        usesFloatComponents: float, componentsPerVector: parts, bytesPerComponent: float ? 4 : 1,
        dataOffset: 0, dataStride: MemoryLayout<T>.stride)
    }
    shape = [source(points, .vertex, 3), source(normals, .normal, 3), source(places, .texcoord, 2)]
    weights = source(pulls, .boneWeights, 4)
    indices = source(pullers, .boneIndices, 4, float: false)
    self.faces = SCNGeometryElement(indices: faces, primitiveType: .triangles)
  }
}
