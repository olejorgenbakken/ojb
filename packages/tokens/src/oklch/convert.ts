/**
 * OKLCH to sRGB, and the sRGB gamut boundary.
 *
 * This exists because three of the four platforms cannot evaluate `oklch()`.
 * CSS keeps the derivation live; Swift, Kotlin and a terminal need the resolved
 * number, so the browser's own conversion has to be reimplemented here.
 *
 * That is a deliberate exception to Law 3, and the only one in the package: the
 * platform does do this itself, but only on one of the four platforms.
 *
 * Coefficients are Björn Ottosson's, from the original OKLab definition.
 */

/** A colour in OKLCH. `h` is degrees; `c` is 0 for every grey in this system. */
export interface Oklch {
  readonly l: number;
  readonly c: number;
  readonly h: number;
}

/** Linear-light sRGB. Components are unbounded: outside 0–1 means out of gamut. */
export interface LinearRgb {
  readonly r: number;
  readonly g: number;
  readonly b: number;
}

/** sRGB with the transfer function applied, each component 0–255 and rounded. */
export interface Rgb8 {
  readonly r: number;
  readonly g: number;
  readonly b: number;
}

/**
 * Convert OKLCH to linear-light sRGB.
 *
 * Components may fall outside 0–1, which is how {@link isInGamut} detects a
 * colour sRGB cannot show. Nothing is clamped here, because clamping silently
 * returns a different colour than the one asked for.
 */
export function toLinearRgb(colour: Oklch): LinearRgb {
  const hRad = (colour.h * Math.PI) / 180;
  const a = colour.c * Math.cos(hRad);
  const b = colour.c * Math.sin(hRad);

  const lCone = (colour.l + 0.3963377774 * a + 0.2158037573 * b) ** 3;
  const mCone = (colour.l - 0.1055613458 * a - 0.0638541728 * b) ** 3;
  const sCone = (colour.l - 0.0894841775 * a - 1.291485548 * b) ** 3;

  return {
    r: 4.0767416621 * lCone - 3.3077115913 * mCone + 0.2309699292 * sCone,
    g: -1.2684380046 * lCone + 2.6097574011 * mCone - 0.3413193965 * sCone,
    b: -0.0041960863 * lCone - 0.7034186147 * mCone + 1.707614701 * sCone,
  };
}

/**
 * Whether sRGB can show this colour.
 *
 * The tolerance absorbs floating-point error at the boundary only; it is not a
 * margin. A colour that fails this cannot be emitted for Swift or Kotlin,
 * because both would clamp it to something the CSS does not show.
 */
export function isInGamut(colour: Oklch): boolean {
  const { r, g, b } = toLinearRgb(colour);
  const tolerance = 1e-6;
  return [r, g, b].every(
    (component) => component >= -tolerance && component <= 1 + tolerance,
  );
}

/**
 * Convert OKLCH to 8-bit sRGB, applying the sRGB transfer function.
 *
 * @throws if the colour is outside the sRGB gamut. Clamping would emit a
 * different colour from the one the CSS shows, with nothing to indicate it, so
 * this refuses instead. Check with {@link isInGamut} first when a caller means
 * to handle it.
 */
export function toRgb8(colour: Oklch): Rgb8 {
  if (!isInGamut(colour)) {
    throw new RangeError(
      `oklch(${String(colour.l)} ${String(colour.c)} ${String(colour.h)}) is outside the sRGB gamut`,
    );
  }
  const linear = toLinearRgb(colour);
  return {
    r: encode(linear.r),
    g: encode(linear.g),
    b: encode(linear.b),
  };
}

/** `#rrggbb`, lower case. */
export function toHex(colour: Oklch): string {
  const { r, g, b } = toRgb8(colour);
  return `#${[r, g, b].map((c) => c.toString(16).padStart(2, "0")).join("")}`;
}

/** The sRGB transfer function, then 8-bit quantisation. */
function encode(linear: number): number {
  const clamped = Math.min(1, Math.max(0, linear));
  const encoded =
    clamped <= 0.0031308
      ? 12.92 * clamped
      : 1.055 * clamped ** (1 / 2.4) - 0.055;
  return Math.round(encoded * 255);
}
