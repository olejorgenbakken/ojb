/**
 * The invariants that make a voice safe to swap.
 *
 * A component is written once and has to work in every voice. That only holds
 * if every voice declares the same property names — a voice that omitted
 * `--motion-celebration` would not fail to build, it would silently drop the
 * animation in one product. The first test is the one that matters.
 *
 * Run with `node --test`.
 */

import assert from "node:assert/strict";
import { describe, it } from "node:test";

import { BACKROW_PALETTE } from "../../../../products/backrow/brand/colours.ts";
import type { ColourToken, Mode } from "../colour/index.ts";
import { COLOUR_TOKENS, resolve } from "../colour/index.ts";
import { emitVoices } from "../emit/index.ts";
import type { Rgb8 } from "../oklch/index.ts";
import { AAA_TEXT, contrastRatio, toRgb8 } from "../oklch/index.ts";
import { VOICES } from "./index.ts";

/** Every `--property:` a stylesheet declares, as a sorted list. */
function declaredProperties(css: string): Array<string> {
  return [...css.matchAll(/(?<=^\s*)--[\w-]+(?=:)/gmu)]
    .map(([name]) => name)
    .toSorted();
}

const sheets = emitVoices();

describe("every voice declares the same properties", () => {
  const [first, ...rest] = sheets;
  assert.ok(first, "there is at least one voice");
  const expected = [...new Set(declaredProperties(first.text))];

  for (const sheet of rest) {
    it(`${sheet.path} has all of ${first.path}`, () => {
      const declared = new Set(declaredProperties(sheet.text));
      assert.deepEqual(
        expected.filter((name) => !declared.has(name)),
        [],
        "a component written for one voice would lose a value in another",
      );
    });
  }
});

describe("a voice never introduces a raw value", () => {
  for (const voice of VOICES) {
    it(`${voice.name} radius is 0 or a token`, () => {
      for (const radius of Object.values(voice.radius)) {
        assert.match(
          radius,
          /^(?:0|var\(--[\w-]+\))$/u,
          "radius has to be zero or reference a token, never a bare length",
        );
      }
    });
  }
});

const MODES: ReadonlyArray<Mode> = ["light", "dark"];

/** What stands on what in a voice with a brand. */
const PAIRS = [
  ["on-brand", "brand"],
  ["brand-text", "bg"],
  ["brand-text", "surface"],
  ["brand-text", "surface-2"],
] as const;

describe("a brand can be read", () => {
  for (const { name, palette } of VOICES.filter((v) => v.palette.length > 0)) {
    const tokens: ReadonlyArray<ColourToken> = [...palette, ...COLOUR_TOKENS];
    const colour = (wanted: string, mode: Mode): Rgb8 => {
      const token = tokens.find((candidate) => candidate.name === wanted);
      assert.ok(token, `${name} has --${wanted}`);
      return toRgb8(resolve(token, mode));
    };

    for (const mode of MODES) {
      for (const [ink, page] of PAIRS) {
        it(`--${ink} is AAA text on --${page} in ${name}, ${mode} mode`, () => {
          const measured = contrastRatio(colour(ink, mode), colour(page, mode));
          assert.ok(measured >= AAA_TEXT, `${measured.toFixed(2)}:1`);
        });
      }
    }
  }

  it("the coral of Backrow is the one that was chosen", () => {
    for (const mode of MODES) {
      assert.deepEqual(toRgb8(resolve(BACKROW_PALETTE[0], mode)), {
        r: 255,
        g: 121,
        b: 85,
      });
    }
  });
});

describe("motion", () => {
  it("quiet does not move", () => {
    const quiet = VOICES.find((voice) => voice.name === "quiet");
    assert.ok(quiet, "the quiet voice exists");
    assert.equal(quiet.motion.duration, "0s");
    assert.equal(quiet.celebration.duration, "0s");
  });

  for (const sheet of sheets) {
    it(`${sheet.path} is still under reduced motion`, () => {
      const reduced = sheet.text.slice(
        sheet.text.indexOf("prefers-reduced-motion"),
      );
      assert.notEqual(reduced, "", "the media query is present");
      assert.match(reduced, /--motion:\s*0s/u);
      assert.match(reduced, /--motion-celebration:\s*0s/u);
    });
  }
});
