/**
 * The colours of Stabel, measured where they are used: as text on the pages of
 * the web, on the pages iOS paints, and under what stands on them.
 *
 * Run with `node --test`.
 */

import assert from "node:assert/strict";
import { describe, it } from "node:test";

import { STABEL_PALETTE } from "../../../../products/stabel/brand/colours.ts";
import type { ColourToken, Mode } from "../colour/index.ts";
import { COLOUR_TOKENS, resolve } from "../colour/index.ts";
import type { Rgb8 } from "../oklch/index.ts";
import { AAA_TEXT, contrastRatio, isInGamut, toRgb8 } from "../oklch/index.ts";

const MODES: ReadonlyArray<Mode> = ["light", "dark"];
const PAGES: ReadonlyArray<string> = ["bg", "surface", "surface-2"];
const TEXT: ReadonlySet<string> = new Set(["fg", "fg-muted"]);
const FILLS: ReadonlyArray<string> = ["brand", "near"];

/** The page and the card of a grouped list in iOS. */
const IOS: Readonly<Record<Mode, ReadonlyArray<Rgb8>>> = {
  light: [
    { r: 242, g: 242, b: 247 },
    { r: 255, g: 255, b: 255 },
  ],
  dark: [
    { r: 0, g: 0, b: 0 },
    { r: 28, g: 28, b: 30 },
  ],
};

const tokens: ReadonlyArray<ColourToken> = [
  ...STABEL_PALETTE,
  ...COLOUR_TOKENS.filter((token) => token.name === "danger"),
];

function colour(name: string, mode: Mode): Rgb8 {
  const token = tokens.find((candidate) => candidate.name === name);
  assert.ok(token, `${name} is a colour of Stabel`);
  return toRgb8(resolve(token, mode));
}

/** Parts of a chart. The name beside each is the text. */
const parts = tokens.flatMap(({ name }) =>
  name.startsWith("macro-") ? [name] : [],
);

const inks = tokens.flatMap(({ name }) =>
  PAGES.includes(name) ||
  FILLS.includes(name) ||
  parts.includes(name) ||
  name.startsWith("on-")
    ? []
    : [name],
);

for (const mode of MODES) {
  describe(`stabel in ${mode} mode`, () => {
    for (const token of tokens) {
      it(`${token.name} is inside sRGB`, () => {
        assert.ok(isInGamut(resolve(token, mode)));
      });
    }

    for (const name of parts) {
      it(`${name} is seen on a card`, () => {
        const card = IOS[mode][1];
        assert.ok(card);
        const measured = contrastRatio(colour(name, mode), card);
        assert.ok(measured >= 3, `${measured.toFixed(2)}:1`);
      });
    }

    for (const name of inks) {
      it(`${name} is AAA text on every page`, () => {
        const pages = [
          ...PAGES.map((page) => colour(page, mode)),
          ...(TEXT.has(name) ? [] : IOS[mode]),
        ];
        const worst = Math.min(
          ...pages.map((page) => contrastRatio(colour(name, mode), page)),
        );
        assert.ok(worst >= AAA_TEXT, `${worst.toFixed(2)}:1`);
      });
    }

    const stands = [
      ...FILLS.map((name) => ["on-brand", name] as const),
      ...inks.flatMap((ink) =>
        TEXT.has(ink) || ink === "brand-text"
          ? []
          : [["on-area", ink] as const],
      ),
    ];
    for (const [ink, name] of stands) {
      it(`${ink} is AAA text on ${name}`, () => {
        const measured = contrastRatio(colour(ink, mode), colour(name, mode));
        assert.ok(measured >= AAA_TEXT, `${measured.toFixed(2)}:1`);
      });
    }
  });
}
