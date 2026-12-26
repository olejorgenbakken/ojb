/**
 * The colour tokens resolved to concrete sRGB, per mode.
 *
 * Shared by every static platform. Apple and Android cannot evaluate `calc()`
 * or relative colour syntax, so where the CSS keeps the derivation live these
 * get numbers — the one place in the package where a seed change has to be
 * regenerated to take effect.
 *
 * `toRgb8` throws outside the sRGB gamut rather than clamping, so a seed that
 * leaves the gamut fails generation instead of shipping a quietly different
 * colour on two platforms.
 */

import type { ColourToken, Mode } from "../colour/index.ts";
import { COLOUR_TOKENS, alphaOf, resolve } from "../colour/index.ts";
import type { Rgb8 } from "../oklch/index.ts";
import { toRgb8 } from "../oklch/index.ts";

/** A token as a platform that cannot derive anything needs it. */
export interface ResolvedColour {
  /** The CSS name, without the leading dashes. */
  readonly name: string;
  readonly rgb: Rgb8;
  /** 1 unless the token is painted at reduced alpha. */
  readonly alpha: number;
}

/** One token, resolved for one mode. */
export function resolveColour(token: ColourToken, mode: Mode): ResolvedColour {
  return {
    name: token.name,
    rgb: toRgb8(resolve(token, mode)),
    alpha: alphaOf(token),
  };
}

/** Every token, resolved for one mode, in declaration order. */
export function resolveAll(mode: Mode): ReadonlyArray<ResolvedColour> {
  return COLOUR_TOKENS.map((token) => resolveColour(token, mode));
}
