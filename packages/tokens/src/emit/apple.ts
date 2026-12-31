/**
 * Emit the colour tokens as an Xcode asset catalog.
 *
 * There is no generated Swift here, and that is the point. (`stabel.ts` says
 * why one product differs.) A `.colorset` holds
 * both appearances, and UIKit and SwiftUI pick the right one themselves when
 * the system switches to dark — `Color("fg-muted", bundle: .module)` is the
 * whole API. A generated `enum Colour` would add a second name for every token
 * and a file to keep in step, to replace something the platform already does.
 * Law 3, `platforms.md`.
 *
 * Shared by iOS and macOS, because the taste is the same on both and a catalog
 * is not platform-specific.
 */

import { BACKROW_PALETTE } from "../../../../products/backrow/brand/colours.ts";
import type { ColourToken } from "../colour/index.ts";
import { COLOUR_TOKENS } from "../colour/index.ts";
import type { GeneratedFile } from "./file.ts";
import type { ResolvedColour } from "./resolved.ts";
import { resolveColour } from "./resolved.ts";

const CATALOG = "packages/tokens/apple/Sources/OJBTokens/Colours.xcassets";

/** Xcode writes this into every catalog and every folder inside one. */
const INFO = { author: "xcode", version: 1 } as const;

/** The catalog, as one file per token plus the catalog's own marker. */
export function emitApple(): ReadonlyArray<GeneratedFile> {
  return [
    { path: `${CATALOG}/Contents.json`, text: json({ info: INFO }) },
    ...COLOUR_TOKENS.map((token) => file(CATALOG, token)),
    // A namespace, so that a second app never takes this brand for its own:
    // `Color("backrow/brand", bundle: .tokens)`.
    {
      path: `${CATALOG}/backrow/Contents.json`,
      text: json({ info: INFO, properties: { "provides-namespace": true } }),
    },
    ...BACKROW_PALETTE.map((token) => file(`${CATALOG}/backrow`, token)),
  ];
}

function file(folder: string, token: ColourToken): GeneratedFile {
  return {
    path: `${folder}/${token.name}.colorset/Contents.json`,
    text: colourset(
      resolveColour(token, "light"),
      resolveColour(token, "dark"),
    ),
  };
}

function colourset(light: ResolvedColour, dark: ResolvedColour): string {
  return json({
    colors: [
      { color: component(light), idiom: "universal" },
      {
        appearances: [{ appearance: "luminosity", value: "dark" }],
        color: component(dark),
        idiom: "universal",
      },
    ],
    info: INFO,
  });
}

/**
 * Components as 8-bit hex, which is what the colour already is.
 *
 * `srgb` rather than `display-p3`: every token is inside sRGB, and declaring a
 * wider space would claim a precision the source does not have.
 */
function component({ rgb, alpha }: ResolvedColour) {
  return {
    "color-space": "srgb",
    components: {
      alpha: alpha.toFixed(3),
      blue: hex(rgb.b),
      green: hex(rgb.g),
      red: hex(rgb.r),
    },
  };
}

function hex(channel: number): string {
  return `0x${channel.toString(16).toUpperCase().padStart(2, "0")}`;
}

function json(value: unknown): string {
  return `${JSON.stringify(value, undefined, 2)}\n`;
}
