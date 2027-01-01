/** Emit the icons of Backrow: the app icon and the favicon. */

import {
  BACKROW_CORNER,
  BACKROW_DISC,
  BACKROW_LAYER,
  BACKROW_PLATE,
  BACKROW_SQUARE,
} from "../../../../products/backrow/brand/mark.ts";
import type { GeneratedFile } from "./file.ts";
import { markIcon, roundedPath } from "./icon.ts";
import { resolveColour } from "./resolved.ts";
import { BACKROW_PALETTE } from "../../../../products/backrow/brand/colours.ts";

const ICON = "products/backrow/ios/Sources/AppIcon.icon";
const BOX = `viewBox="-8 -8 40 40"`;

export function emitBackrow(): ReadonlyArray<GeneratedFile> {
  const [brand, ink] = [hex(BACKROW_PALETTE[0]), hex(BACKROW_PALETTE[1])];
  const drawings = {
    square: roundedPath(BACKROW_SQUARE, BACKROW_CORNER),
    plate: roundedPath(BACKROW_PLATE, BACKROW_CORNER),
    disc: BACKROW_DISC,
  } as const;
  const paths = BACKROW_LAYER.map((layer) => {
    const opacity =
      layer.opacity < 1 ? ` fill-opacity="${String(layer.opacity)}"` : "";
    return `<path d="${drawings[layer.name]}"${opacity}/>`;
  }).join("");
  return [
    {
      path: `${ICON}/icon.json`,
      text: markIcon({ brand, ink }, { squares: "shared" }, [
        // Bottom of the stack first.
        { "image-name": "plate.svg", name: "plate" },
        { "image-name": "square.svg", name: "square" },
        {
          "image-name": "disc.svg",
          name: "disc",
          opacity: 0.82,
        },
      ]),
    },
    ...BACKROW_LAYER.map((layer) => ({
      path: `${ICON}/Assets/${layer.name}.svg`,
      text: `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" ${BOX} fill="black"><path d="${drawings[layer.name]}"/></svg>\n`,
    })),
    {
      path: "products/backrow/web/public/icon.svg",
      text: `<svg xmlns="http://www.w3.org/2000/svg" ${BOX}><rect x="-8" y="-8" width="40" height="40" rx="9" fill="#${brand}"/><g fill="#${ink}">${paths}</g></svg>\n`,
    },
  ];
}

function hex(token: (typeof BACKROW_PALETTE)[number]): string {
  const { r, g, b } = resolveColour(token, "light").rgb;
  return [r, g, b]
    .map((channel) => channel.toString(16).toUpperCase().padStart(2, "0"))
    .join("");
}
