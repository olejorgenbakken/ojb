/// What a surface is made of. Each has a painting with strokes, and its own way to take the light. The
/// colour comes from a `Paint`.
public enum Material: UInt8, CaseIterable, Sendable {
  /// Matt, without strokes.
  case plain
  /// One picture is one quilted square: a seam lies across it.
  case snow
  /// One fold of rock: light along the top third, and shade under it.
  case blanket
  case ice, wood, iron, enamel
  /// Brass and copper.
  case metal
  /// Folds that hang from the top of the picture.
  case cloth
  case leaves
  /// A band with one stitch for each picture, across.
  case hem
  /// What shines by itself. Give it `glow` too.
  case lamp
  /// Long, faint strokes for the sky.
  case air

  public var finish: Finish {
    switch self {
    case .plain, .blanket, .cloth, .leaves: Finish()
    case .snow: Finish(tint: 1, softness: 1)
    case .ice: Finish(tint: 0.7, rim: 0.25, gloss: 0.9, size: 0.975, blur: 0.01)
    case .wood, .hem: Finish(rim: 0.15)
    case .iron: Finish(tint: 0.4, rim: 0.25, gloss: 0.5, size: 0.9, blur: 0.09)
    case .enamel: Finish(tint: 0.4, rim: 0.25, gloss: 1, size: 0.975, blur: 0.008)
    case .metal: Finish(tint: 0.4, rim: 0.25, gloss: 1, size: 0.96, blur: 0.015, mirror: 1)
    case .lamp: Finish(tint: 0, rim: 0.25)
    case .air: Finish()
    }
  }
}

/// How a material takes the light. 32 bytes, laid out as two `float4` in Metal.
public struct Finish: Sendable {
  /// How much of the colour of the light it takes. The rest is only how strong the light is.
  public var tint: Float = 0.5
  /// How much of the sky it shows where it turns away.
  public var rim: Float = 0.08
  /// How strong its highlight is, where it begins (the cosine of the angle), and how soft its edge is.
  public var gloss: Float = 0
  public var size: Float = 1
  public var blur: Float = 0.01
  /// How much of the sky and the ground is mirrored, as light beside shade without a middle.
  public var mirror: Float = 0
  /// 1 for snow: soft shadows, glitter, and shade that is the light it does not get.
  public var softness: Float = 0
  private var unused: Float = 0

  init(
    tint: Float = 0.5, rim: Float = 0.08, gloss: Float = 0, size: Float = 1, blur: Float = 0.01,
    mirror: Float = 0, softness: Float = 0
  ) {
    (self.tint, self.rim, self.gloss, self.size) = (tint, rim, gloss, size)
    (self.blur, self.mirror, self.softness) = (blur, mirror, softness)
  }
}
