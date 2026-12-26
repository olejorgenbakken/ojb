/**
 * The contrast claims, as assertions.
 *
 * This test exists because of one specific failure. The tokens carried comments
 * asserting AAA for three values nobody had measured; when they were measured,
 * `--fg-subtle` sat below the AA floor in five of six combinations and
 * `--fg-muted` read 6.04 where its own documentation said 7. The rules looked
 * right for two weeks.
 *
 * Every number `colour.md` and `accessibility.md` state is checked here, in
 * both modes, against every surface a token can land on. A seed change that
 * breaks a target now fails the build instead of an audit.
 *
 * Run with `node --test`.
 */

import assert from "node:assert/strict";
import { describe, it } from "node:test";

import {
  AAA_TEXT,
  NON_TEXT,
  composite,
  contrastRatio,
  isInGamut,
  toRgb8,
} from "../oklch/index.ts";
import type { Mode } from "./index.ts";
import { COLOUR_TOKENS, alphaOf, resolve } from "./index.ts";

const MODES: ReadonlyArray<Mode> = ["light", "dark"];

/** Every background a foreground token can be painted on. */
const SURFACES = ["bg", "surface", "surface-2"] as const;

/** Tokens held to the AAA text target, per accessibility.md. */
const TEXT_TOKENS = ["fg", "fg-muted", "danger"] as const;

function token(name: string) {
  const found = COLOUR_TOKENS.find((candidate) => candidate.name === name);
  assert.ok(found, `--${name} is not a token`);
  return found;
}

function srgbOf(name: string, mode: Mode) {
  return toRgb8(resolve(token(name), mode));
}

/** A token as painted: composited over its background when it has alpha. */
function painted(name: string, over: string, mode: Mode) {
  const alpha = alphaOf(token(name));
  const colour = srgbOf(name, mode);
  return alpha === 1 ? colour : composite(colour, alpha, srgbOf(over, mode));
}

function ratio(name: string, over: string, mode: Mode): number {
  return contrastRatio(painted(name, over, mode), srgbOf(over, mode));
}

describe("text contrast", () => {
  for (const mode of MODES) {
    for (const name of TEXT_TOKENS) {
      for (const surface of SURFACES) {
        it(`--${name} on --${surface} clears AAA in ${mode} mode`, () => {
          const measured = ratio(name, surface, mode);
          assert.ok(
            measured >= AAA_TEXT,
            `--${name} on --${surface} (${mode}) is ${measured.toFixed(2)}:1, below the ${String(AAA_TEXT)}:1 target`,
          );
        });
      }
    }
  }
});

describe("non-text contrast", () => {
  // WCAG 1.4.11. The form-field border is the only thing identifying the field,
  // so it is held to 3:1; --line is decorative and deliberately is not.
  for (const mode of MODES) {
    for (const surface of SURFACES) {
      it(`--line-field on --${surface} clears 1.4.11 in ${mode} mode`, () => {
        const measured = ratio("line-field", surface, mode);
        assert.ok(
          measured >= NON_TEXT,
          `--line-field on --${surface} (${mode}) is ${measured.toFixed(2)}:1, below the ${String(NON_TEXT)}:1 requirement`,
        );
      });
    }
  }
});

describe("gamut", () => {
  // A colour outside sRGB is shown as something else by every renderer, and the
  // ratios above would then be measuring a colour nobody sees.
  for (const mode of MODES) {
    for (const candidate of COLOUR_TOKENS) {
      it(`--${candidate.name} is inside sRGB in ${mode} mode`, () => {
        const colour = resolve(candidate, mode);
        assert.ok(
          isInGamut(colour),
          `--${candidate.name} (${mode}) is oklch(${String(colour.l)} ${String(colour.c)} ${String(colour.h)}), outside sRGB`,
        );
      });
    }
  }
});

describe("the greyscale rule", () => {
  it("only --danger carries chroma", () => {
    const coloured = COLOUR_TOKENS.filter((candidate) =>
      MODES.some((mode) => resolve(candidate, mode).c !== 0),
    ).map((candidate) => candidate.name);

    assert.deepEqual(coloured, ["danger"]);
  });
});
