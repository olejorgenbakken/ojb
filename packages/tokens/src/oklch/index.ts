/**
 * Colour-space maths. The only legal import path into this module.
 *
 * Pure, and dependent on nothing: it knows about colour spaces and about WCAG,
 * and about neither the tokens nor any platform.
 */

export type { LinearRgb, Oklch, Rgb8 } from "./convert.ts";
export { isInGamut, toHex, toLinearRgb, toRgb8 } from "./convert.ts";

export {
  AAA_TEXT,
  AA_TEXT,
  NON_TEXT,
  composite,
  contrastRatio,
  relativeLuminance,
} from "./contrast.ts";
