// The part of SceneKit that the body's shapes and bones use, for Linux. It places and measures, and
// draws nothing.
@_exported import Foundation
import simd

public final class SCNMaterialProperty {
  public var contents: Any?, intensity: CGFloat = 1, mipFilter = SCNFilterMode.none
}
public enum SCNFilterMode { case none, linear }
public final class SCNMaterial {
  public enum LightingModel { case physicallyBased, lambert, constant, shadowOnly }
  public var lightingModel = LightingModel.lambert, isDoubleSided = false
  public var transparency: CGFloat = 1, writesToDepthBuffer = true
  public let diffuse = SCNMaterialProperty(), normal = SCNMaterialProperty()
  public let roughness = SCNMaterialProperty(), metalness = SCNMaterialProperty()
  public let ambientOcclusion = SCNMaterialProperty(), emission = SCNMaterialProperty()
  public var shaderModifiers: [SCNShaderModifierEntryPoint: String]?
  public init() {}
  public func setValue(_ value: Any?, forKey key: String) {}
}
public enum SCNShaderModifierEntryPoint { case geometry, surface, lightingModel, fragment }

public struct SCNVector3 {
  public var x, y, z: Float
  public init(_ x: Float, _ y: Float, _ z: Float) { (self.x, self.y, self.z) = (x, y, z) }
  public init(_ v: SIMD3<Float>) { self.init(v.x, v.y, v.z) }
}
extension SIMD3<Float> {
  public init(_ v: SCNVector3) { self.init(v.x, v.y, v.z) }
}
public struct SCNMatrix4 {}
public func SCNMatrix4MakeTranslation(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> SCNMatrix4 {
  SCNMatrix4()
}
extension NSValue { public convenience init(scnMatrix4: SCNMatrix4) { self.init() } }

public struct SCNGeometrySource {
  public enum Semantic { case vertex, normal, texcoord, boneWeights, boneIndices }
  public init(
    data: Data, semantic: Semantic, vectorCount: Int, usesFloatComponents: Bool,
    componentsPerVector: Int, bytesPerComponent: Int, dataOffset: Int, dataStride: Int
  ) {}
}
public struct SCNGeometryElement {
  public enum Primitive { case triangles }
  public init(data: Data?, primitiveType: Primitive, primitiveCount: Int, bytesPerIndex: Int) {}
}
open class SCNGeometry {
  public var materials: [SCNMaterial] = []
  public var firstMaterial: SCNMaterial? { materials.first }
  public init() {}
  public init(sources: [SCNGeometrySource], elements: [SCNGeometryElement]?) {}
  /// Half as wide, high and deep as it is, from its middle.
  var reach: SIMD3<Float> { .zero }
  public var boundingBox: (min: SCNVector3, max: SCNVector3) {
    (SCNVector3(-reach), SCNVector3(reach))
  }
}
public final class SCNSphere: SCNGeometry {
  public var radius: CGFloat, segmentCount = 24
  public init(radius: CGFloat) {
    self.radius = radius
    super.init()
  }
  override var reach: SIMD3<Float> { SIMD3(repeating: Float(radius)) }
}
public final class SCNCylinder: SCNGeometry {
  public var radius: CGFloat, height: CGFloat, radialSegmentCount = 48
  public init(radius: CGFloat, height: CGFloat) {
    (self.radius, self.height) = (radius, height)
    super.init()
  }
  override var reach: SIMD3<Float> { SIMD3(Float(radius), Float(height / 2), Float(radius)) }
}
public final class SCNCapsule: SCNGeometry {
  public var capRadius: CGFloat, height: CGFloat
  public init(capRadius: CGFloat, height: CGFloat) {
    (self.capRadius, self.height) = (capRadius, height)
    super.init()
  }
  override var reach: SIMD3<Float> {
    SIMD3(Float(capRadius), Float(height / 2), Float(capRadius))
  }
}
public final class SCNTube: SCNGeometry {
  public var innerRadius: CGFloat, outerRadius: CGFloat, height: CGFloat, radialSegmentCount = 48
  public init(innerRadius: CGFloat, outerRadius: CGFloat, height: CGFloat) {
    (self.innerRadius, self.outerRadius, self.height) = (innerRadius, outerRadius, height)
    super.init()
  }
  override var reach: SIMD3<Float> {
    SIMD3(Float(outerRadius), Float(height / 2), Float(outerRadius))
  }
}
public final class SCNBox: SCNGeometry {
  public var width: CGFloat, height: CGFloat, length: CGFloat, chamferRadius: CGFloat
  public init(width: CGFloat, height: CGFloat, length: CGFloat, chamferRadius: CGFloat) {
    (self.width, self.height, self.length) = (width, height, length)
    self.chamferRadius = chamferRadius
    super.init()
  }
  override var reach: SIMD3<Float> { SIMD3(Float(width), Float(height), Float(length)) / 2 }
}

public final class SCNSkinner {
  public var skeleton: SCNNode?
  public init(
    baseGeometry: SCNGeometry?, bones: [SCNNode], boneInverseBindTransforms: [NSValue]?,
    boneWeights: SCNGeometrySource, boneIndices: SCNGeometrySource
  ) {}
}

public final class SCNNode: Hashable {
  public var name: String?, geometry: SCNGeometry?, skinner: SCNSkinner?
  public var simdPosition = SIMD3<Float>.zero, simdScale = SIMD3<Float>(1, 1, 1)
  public var simdOrientation = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
  public var isHidden = false, opacity: CGFloat = 1, renderingOrder = 0
  public var categoryBitMask = 1, castsShadow = true
  public private(set) weak var parent: SCNNode?
  public private(set) var childNodes: [SCNNode] = []
  public init() {}
  public init(geometry: SCNGeometry?) { self.geometry = geometry }
  public static func == (a: SCNNode, b: SCNNode) -> Bool { a === b }
  public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
  public var presentation: SCNNode { self }

  public func addChildNode(_ node: SCNNode) {
    node.removeFromParentNode()
    childNodes.append(node)
    node.parent = self
  }
  public func removeFromParentNode() {
    parent?.childNodes.removeAll { $0 === self }
    parent = nil
  }
  private func visit(_ block: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Void, _ stop: UnsafeMutablePointer<ObjCBool>) {
    for child in childNodes where !stop.pointee.boolValue {
      block(child, stop)
      child.visit(block, stop)
    }
  }
  public func enumerateChildNodes(_ block: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var stop = ObjCBool(false)
    visit(block, &stop)
  }
  public func enumerateHierarchy(_ block: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var stop = ObjCBool(false)
    block(self, &stop)
    visit(block, &stop)
  }

  private var local: simd_float4x4 {
    let turn = simdOrientation
    return simd_float4x4(
      columns: (
        SIMD4(turn.act(SIMD3(simdScale.x, 0, 0)), 0), SIMD4(turn.act(SIMD3(0, simdScale.y, 0)), 0),
        SIMD4(turn.act(SIMD3(0, 0, simdScale.z)), 0), SIMD4(simdPosition, 1)
      ))
  }
  public var simdWorldTransform: simd_float4x4 { parent.map { $0.simdWorldTransform * local } ?? local }
  public var simdWorldPosition: SIMD3<Float> {
    let place = simdWorldTransform.columns.3
    return SIMD3(place.x, place.y, place.z)
  }
  public func simdConvertTransform(_ m: simd_float4x4, from other: SCNNode?) -> simd_float4x4 {
    simdWorldTransform.inverse * (other.map { $0.simdWorldTransform * m } ?? m)
  }
  private static func across(_ from: SCNNode?, _ to: SCNNode?) -> simd_float4x4 {
    let out = from?.simdWorldTransform ?? matrix_identity_float4x4
    return to.map { $0.simdWorldTransform.inverse * out } ?? out
  }
  private static func short(_ v: SIMD4<Float>) -> SIMD3<Float> { SIMD3(v.x, v.y, v.z) }
  public func simdConvertPosition(_ p: SIMD3<Float>, to other: SCNNode?) -> SIMD3<Float> {
    Self.short(Self.across(self, other) * SIMD4(p, 1))
  }
  public func simdConvertPosition(_ p: SIMD3<Float>, from other: SCNNode?) -> SIMD3<Float> {
    Self.short(Self.across(other, self) * SIMD4(p, 1))
  }
  public func simdConvertVector(_ v: SIMD3<Float>, to other: SCNNode?) -> SIMD3<Float> {
    Self.short(Self.across(self, other) * SIMD4(v, 0))
  }
  public func simdConvertVector(_ v: SIMD3<Float>, from other: SCNNode?) -> SIMD3<Float> {
    Self.short(Self.across(other, self) * SIMD4(v, 0))
  }
}

public enum SCNTransaction {
  public static var animationDuration: Double {
    get { 0 }
    set {}
  }
  public static var completionBlock: (() -> Void)? {
    get { nil }
    set { newValue?() }
  }
  public static func begin() {}
  public static func commit() {}
  public static func flush() {}
}
