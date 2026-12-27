/**
 * The colour of a picture behind text, measured for every colour a picture can
 * have. Blurring only mixes these, so nothing between them is worse.
 */

import assert from "node:assert/strict";
import { test } from "node:test";

import type { Mode } from "../colour/index.ts";
import { COLOUR_TOKENS, resolve } from "../colour/index.ts";
import { AAA_TEXT, contrastRatio, toRgb8 } from "../oklch/index.ts";
import { TONE } from "./source.ts";

const MODES: ReadonlyArray<Mode> = ["light", "dark"];
const STEPS = [0, 0.25, 0.5, 0.75, 1];

function srgbOf(name: string, mode: Mode) {
  const token = COLOUR_TOKENS.find((candidate) => candidate.name === name);
  assert.ok(token, `--${name} is not a token`);
  return toRgb8(resolve(token, mode));
}

/** `color` over a grey, as W3C Compositing defines it with SetLum. */
function blended(red: number, green: number, blue: number, mode: Mode) {
  const { grey, saturation } = TONE[mode];
  const light = 0.3 * red + 0.59 * green + 0.11 * blue;
  const moved = [red, green, blue].map(
    (it) => (it - light) * saturation + grey,
  );
  const [low, high] = [Math.min(...moved), Math.max(...moved)];
  const [r = 0, g = 0, b = 0] = moved.map((it) => {
    const raised = low < 0 ? grey + ((it - grey) * grey) / (grey - low) : it;
    return high > 1
      ? grey + ((raised - grey) * (1 - grey)) / (high - grey)
      : raised;
  });
  return { r: 255 * r, g: 255 * g, b: 255 * b };
}

const COLOURS = STEPS.flatMap((red) =>
  STEPS.flatMap((green) => STEPS.map((blue) => [red, green, blue] as const)),
);

test("text keeps its contrast over the colour of any picture", () => {
  for (const mode of MODES) {
    for (const name of ["fg", "fg-muted", "danger"]) {
      const text = srgbOf(name, mode);
      const worst = Math.min(
        ...COLOURS.map((colour) =>
          contrastRatio(text, blended(...colour, mode)),
        ),
      );
      assert.ok(
        worst >= AAA_TEXT,
        `--${name} is ${worst.toFixed(2)} in ${mode} mode`,
      );
    }
  }
});
