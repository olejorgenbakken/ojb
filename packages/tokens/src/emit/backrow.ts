/** Emit the icons of Backrow: the app icon and the favicon. */

import { BACKROW_PALETTE } from "../../../../products/backrow/brand/colours.ts";
import { BACKROW_MARK } from "../../../../products/backrow/brand/mark.ts";
import type { GeneratedFile } from "./file.ts";
import { markIcon } from "./icon.ts";
import { resolveColour } from "./resolved.ts";

const ICON = "products/backrow/ios/Sources/AppIcon.icon";
const BOX = `viewBox="-8 -8 40 40"`;

export function emitBackrow(): ReadonlyArray<GeneratedFile> {
  const [brand, ink] = [hex(BACKROW_PALETTE[0]), hex(BACKROW_PALETTE[1])];
  const paths = BACKROW_MARK.map((path) => `<path d="${path}"/>`).join("");
  return [
    {
      path: `${ICON}/icon.json`,
      text: markIcon({ brand, ink }, { squares: "shared" }),
    },
    {
      path: `${ICON}/Assets/icon.svg`,
      text: `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" ${BOX} fill="black">${paths}</svg>\n`,
    },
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
