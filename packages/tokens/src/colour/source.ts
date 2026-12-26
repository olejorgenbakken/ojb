/**
 * The colour source. Every colour value in the repo is defined here, once.
 *
 * Every platform's colours are generated from this file — see `../emit/`. The
 * CSS keeps the derivation live, as `calc()` and relative colour syntax, so a
 * seed change propagates in the browser without a rebuild. The other platforms
 * cannot evaluate any of that, so the generator resolves each token to a
 * concrete colour per mode for them.
 *
 * Nothing here knows what a stylesheet, an asset catalog or a resource file
 * looks like. Adding a platform means adding an emitter, not touching this
 * file — proven rather than claimed, since three emitters now read it
 * unchanged. Law 4, `global-first.md`.
 *
 * Changing a number here is a tokens change and needs `pnpm generate:tokens`
 * in the same commit; `--check` in CI fails when the output is stale.
 */

import type { Oklch } from "../oklch/index.ts";

/** Which seed pair a derived grey moves away from. */
export type Anchor = "bg" | "fg";

/**
 * A colour token.
 *
 * Three kinds, because the system derives colour three ways and no more. A
 * fourth kind is a decision that has to be asked about, not added.
 */
export type ColourToken =
  | {
      /** A grey at a fixed lightness offset from a seed, chroma 0. */
      readonly kind: "grey";
      readonly name: string;
      readonly anchor: Anchor;
      /**
       * Distance from the anchor's lightness, always positive. Direction comes
       * from the mode, so one number serves both.
       */
      readonly offset: number;
      readonly note: string;
    }
  | {
      /** Another token at reduced alpha, composited by the renderer. */
      readonly kind: "alpha";
      readonly name: string;
      /** Token name without the leading dashes. Must be declared before this one. */
      readonly origin: string;
      readonly alpha: number;
      readonly note: string;
    }
  | {
      /** An explicit colour per mode. The only kind that may carry chroma. */
      readonly kind: "literal";
      readonly name: string;
      readonly light: Oklch;
      readonly dark: Oklch;
      readonly note: string;
    };

/** The lightness seeds and the two directions, per mode. */
export interface Seeds {
  /** Background lightness. 1 is legal; 0 is not — pure black is refused. */
  readonly backgroundLightness: number;
  readonly foregroundLightness: number;
  /**
   * Direction a raised surface moves from the background: it darkens in light
   * mode, because white is the ceiling, and lightens in dark mode.
   */
  readonly surfaceDirection: 1 | -1;
  /**
   * Direction a muted text tier moves from the foreground. Always the opposite
   * of {@link surfaceDirection}, since muting text moves it toward the
   * background.
   */
  readonly textDirection: 1 | -1;
}

export type Mode = "light" | "dark";

/**
 * Two seeds per mode drive every grey in the system.
 *
 * `light-dark()` is not used for these: it resolves at used-value time, while
 * `oklch(from ...)` needs an absolute colour at computed-value time. Swapping
 * the scalars per mode is what makes relative colour syntax usable at all.
 */
export const SEEDS: Readonly<Record<Mode, Seeds>> = {
  light: {
    backgroundLightness: 1,
    foregroundLightness: 0.18,
    surfaceDirection: -1,
    textDirection: 1,
  },
  dark: {
    backgroundLightness: 0.18,
    foregroundLightness: 0.93,
    surfaceDirection: 1,
    textDirection: -1,
  },
};

/**
 * Every colour token, in declaration order.
 *
 * Order is load-bearing: an `alpha` token's origin has to be declared before
 * it, because the generated CSS refers to it by `var()`.
 */
export const COLOUR_TOKENS = [
  {
    kind: "grey",
    name: "bg",
    anchor: "bg",
    offset: 0,
    note: "Absolute, so this and --fg can serve as relative-colour origins below.",
  },
  {
    kind: "grey",
    name: "fg",
    anchor: "fg",
    offset: 0,
    note: "",
  },
  {
    kind: "grey",
    name: "surface",
    anchor: "bg",
    offset: 0.04,
    note: "",
  },
  {
    kind: "grey",
    name: "surface-2",
    anchor: "bg",
    offset: 0.08,
    note: "",
  },
  {
    kind: "grey",
    name: "fg-muted",
    anchor: "fg",
    offset: 0.17,
    note: `0.17 is the largest offset that still clears AAA (7:1) against
--surface-2, the worst case, in both modes. Measured, not chosen: at the
original 0.22 this token read 6.04 on dark --surface-2 while its own
documentation claimed AAA. The contrast test holds it to that, so raising it
fails the build rather than the audit.

There is no third text tier. One existed (--fg-subtle, offset 0.38) and was
removed: to clear even AA it had to sit 0.12 from this token, close enough that
the two stopped reading as distinct. Where a third tier seems necessary, use a
smaller size or more space.`,
  },
  {
    kind: "alpha",
    name: "line",
    origin: "fg",
    alpha: 0.18,
    note: `Two line weights, because the two stated border exceptions are
different things.

--line is decoration: table rules, which also carry zebra striping, and the
edge of a floating layer. It is 1.20:1 in light mode and therefore must never
be the only thing identifying a control.`,
  },
  {
    kind: "alpha",
    name: "line-field",
    origin: "fg",
    alpha: 0.8,
    note: `--line-field is the form-field border, which under WCAG 1.4.11 needs
3:1 because nothing else identifies the field — no fill, no shadow. 0.8 is the
alpha where light mode crosses it. This is where "usability wins over the
rule", in his words.`,
  },
  {
    kind: "literal",
    name: "danger",
    light: { l: 0.42, c: 0.168, h: 25 },
    dark: { l: 0.78, c: 0.128, h: 25 },
    note: `The only colour in the system. Text and icons only, never a fill.
Both values are the lightness that clears AAA on --surface-2 at the highest
chroma sRGB still holds there. The dark value gives up chroma (0.17 -> 0.128)
to do it: a duller red is the price of the contrast floor, and the gamut offers
nothing else at that lightness.`,
  },
] as const satisfies readonly ColourToken[];

/**
 * Resolve a token to an absolute colour in one mode.
 *
 * `alpha` tokens resolve to their origin: the alpha itself is not part of the
 * colour, and a caller that needs it composited has to say over what. Use
 * {@link alphaOf} to get it.
 *
 * @throws if an `alpha` token names an origin that is not declared before it.
 */
export function resolve(token: ColourToken, mode: Mode): Oklch {
  const seeds = SEEDS[mode];

  switch (token.kind) {
    case "grey": {
      const [lightness, direction] =
        token.anchor === "bg"
          ? [seeds.backgroundLightness, seeds.surfaceDirection]
          : [seeds.foregroundLightness, seeds.textDirection];
      return { l: lightness + token.offset * direction, c: 0, h: 0 };
    }
    case "alpha":
      return resolve(findToken(token.origin, token.name), mode);
    case "literal":
      return mode === "light" ? token.light : token.dark;
  }
}

/** The alpha a token is painted at, or 1 when it is opaque. */
export function alphaOf(token: ColourToken): number {
  return token.kind === "alpha" ? token.alpha : 1;
}

function findToken(name: string, requestedBy: string): ColourToken {
  const index = COLOUR_TOKENS.findIndex((token) => token.name === name);
  const requesterIndex = COLOUR_TOKENS.findIndex(
    (token) => token.name === requestedBy,
  );

  if (index === -1) {
    throw new Error(
      `--${requestedBy} derives from --${name}, which is not a token`,
    );
  }
  if (index > requesterIndex) {
    throw new Error(
      `--${requestedBy} derives from --${name}, which is declared after it; the generated CSS would reference an undefined custom property`,
    );
  }
  return COLOUR_TOKENS[index] as ColourToken;
}
