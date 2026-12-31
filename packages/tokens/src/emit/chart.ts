/**
 * Emit a picture of the colours of each product, for `colours.md` in its brand
 * folder. GitHub shows no colour beside a value in a file, and a value written by
 * hand in the text would be a second place to change it.
 */

import { BACKROW_PALETTE } from "../../../../products/backrow/brand/colours.ts";
import { KLIPPE_COLOURS } from "../../../../products/klippe/brand/colours.ts";
import { STABEL_PALETTE } from "../../../../products/stabel/brand/colours.ts";
import type { ColourToken, Mode } from "../colour/index.ts";
import { COLOUR_TOKENS } from "../colour/index.ts";
import type { GeneratedFile } from "./file.ts";
import { resolveColour } from "./resolved.ts";

interface Row {
  readonly name: string;
  /** One colour, or one for light and one for dark, as `#RRGGBB`. */
  readonly values: ReadonlyArray<string>;
}

const ROW = 56;
const WIDTH = 640;

export function emitCharts(): ReadonlyArray<GeneratedFile> {
  return [
    chart(
      "stabel",
      [
        ...STABEL_PALETTE,
        ...COLOUR_TOKENS.filter((token) => token.name === "danger"),
      ].map((token) => row(token)),
    ),
    chart(
      "backrow",
      BACKROW_PALETTE.map((token) => row(token)),
    ),
    chart(
      "klippe",
      KLIPPE_COLOURS.map(({ title, hex }) => ({
        name: title,
        values: [`#${hex}`],
      })),
    ),
  ];
}

function row(token: ColourToken): Row {
  return {
    name: token.name,
    values: [...new Set([value(token, "light"), value(token, "dark")])],
  };
}

function value(token: ColourToken, mode: Mode): string {
  const { r, g, b } = resolveColour(token, mode).rgb;
  const digits = [r, g, b].map((one) => one.toString(16).padStart(2, "0"));
  return `#${digits.join("").toUpperCase()}`;
}

/** The chart itself is a light page, whichever mode GitHub is in. */
function grey(name: "bg" | "fg" | "line-field"): string {
  const found = COLOUR_TOKENS.find((token) => token.name === name);
  return found === undefined ? "none" : value(found, "light");
}

function chart(product: string, rows: ReadonlyArray<Row>): GeneratedFile {
  const height = rows.length * ROW + 16;
  const lines = rows.flatMap(({ name, values }, index) => {
    const y = index * ROW + 16;
    return [
      `  <text x="16" y="${String(y + 25)}">${name}</text>`,
      ...values.map((colour, column) => {
        const x = 224 + column * 200;
        return `  <rect x="${String(x)}" y="${String(y)}" width="80" height="40" fill="${colour}" stroke="${grey("line-field")}" /><text x="${String(x + 92)}" y="${String(y + 25)}">${colour}</text>`;
      }),
    ];
  });
  return {
    path: `products/${product}/brand/colours.svg`,
    text: `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${String(WIDTH)} ${String(height)}" width="${String(WIDTH)}" font-family="system-ui, sans-serif" font-size="16" fill="${grey("fg")}">
  <rect width="${String(WIDTH)}" height="${String(height)}" fill="${grey("bg")}" />
${lines.join("\n")}
</svg>
`,
  };
}
