/**
 * WCAG contrast, measured rather than claimed.
 *
 * This module exists because of a specific failure: the colour tokens carried
 * comments asserting AAA for three values nobody had measured, and when they
 * were finally measured, two sat below the AA floor. Assertions about contrast
 * belong in code that runs, not in prose.
 *
 * Everything here works on 8-bit sRGB, not on OKLCH or on linear light, because
 * that is what WCAG 2.2 specifies and what a browser actually composites and
 * paints. Converting first and measuring second keeps this module agreeing with
 * every external checker.
 */

import type { Rgb8 } from "./convert.ts";

/** WCAG 2.2 thresholds. 1.4.3 is the floor; 1.4.6 is the target for text. */
export const AA_TEXT = 4.5;
export const AAA_TEXT = 7;

/** WCAG 2.2 1.4.11: a control boundary that is the only thing identifying it. */
export const NON_TEXT = 3;

/**
 * WCAG relative luminance.
 *
 * The transfer function is inverted from the 8-bit value on purpose: WCAG
 * defines it that way, and going straight from OKLCH to linear light gives a
 * slightly different number from every tool that reports a ratio.
 */
export function relativeLuminance(colour: Rgb8): number {
  const [r, g, b] = [colour.r, colour.g, colour.b].map((component) => {
    const channel = component / 255;
    return channel <= 0.04045
      ? channel / 12.92
      : ((channel + 0.055) / 1.055) ** 2.4;
  }) as [number, number, number];

  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/** The ratio between two colours, from 1 (identical) to 21 (black on white). */
export function contrastRatio(a: Rgb8, b: Rgb8): number {
  const [lighter, darker] = [
    relativeLuminance(a),
    relativeLuminance(b),
  ].toSorted((x, y) => y - x) as [number, number];
  return (lighter + 0.05) / (darker + 0.05);
}

/**
 * Composite a translucent colour over an opaque one.
 *
 * Blending happens in 8-bit sRGB, not in linear light, because that is what
 * browsers do for `oklch(... / alpha)` over a background. Blending correctly in
 * linear light here would report a ratio the page does not have.
 *
 * @param alpha 0–1.
 */
export function composite(
  foreground: Rgb8,
  alpha: number,
  background: Rgb8,
): Rgb8 {
  const mix = (over: number, under: number): number =>
    Math.round(over * alpha + under * (1 - alpha));
  return {
    r: mix(foreground.r, background.r),
    g: mix(foreground.g, background.g),
    b: mix(foreground.b, background.b),
  };
}
