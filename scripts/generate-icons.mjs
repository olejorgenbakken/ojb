/**
 * Every icon of a product from its `icon.svg`, which is drawn in Figma.
 *
 *   node scripts/generate-icons.mjs products/subscriptions
 *   node scripts/generate-icons.mjs products/subscriptions --check
 *
 * `--check` compares the SVG files only. A PNG differs between browser versions.
 */
import { readFileSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { join, resolve } from "node:path";

const [product, flag] = process.argv.slice(2);
if (!product) {
  console.error("Usage: node scripts/generate-icons.mjs <product> [--check]");
  process.exit(1);
}

const LIGHT = { bg: "oklch(0.985 0 0)", fg: "oklch(0.18 0 0)" };
const DARK_FG = "oklch(0.93 0 0)";

const source = readFileSync(join(product, "icon.svg"), "utf8");
const drawing = source.match(
  /<svg[^>]*viewBox="0 0 24 24"[^>]*>([\s\S]*)<\/svg>/,
)?.[1];
if (!drawing) {
  throw new Error(`${product}/icon.svg: expected a frame of 24 by 24`);
}
if (source.includes("stroke=")) {
  // Apple's icon format draws fills and leaves strokes out without a word.
  throw new Error(
    `${product}/icon.svg: has strokes. Use "Outline stroke" in Figma first`,
  );
}
// Figma writes the colour it was drawn in.
const shapes = drawing.replaceAll(/ fill="(?!none)[^"]*"/g, "").trim();

/** The drawing at three fifths of a square, which every platform's mask keeps. */
const icon = (fill, background = "") =>
  `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="-8 -8 40 40" fill="${fill}">${background}${shapes}</svg>\n`;

const svgs = {
  "web/public/favicon.svg": `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="currentColor">
  <style>
    svg {
      color: ${LIGHT.fg};
      @media (prefers-color-scheme: dark) {
        color: ${DARK_FG};
      }
    }
  </style>
  ${shapes}
</svg>
`,
  "ios/Sources/AppIcon.icon/Assets/icon.svg": icon("black"),
};

if (flag === "--check") {
  const stale = Object.keys(svgs).filter(
    (path) => readFileSync(join(product, path), "utf8") !== svgs[path],
  );
  for (const path of stale) {
    console.error(`${product}/${path} is not what icon.svg generates`);
  }
  process.exit(stale.length > 0 ? 1 : 0);
}

for (const [path, svg] of Object.entries(svgs)) {
  writeFileSync(join(product, path), svg);
}

const { chromium } = createRequire(resolve(product, "web/package.json"))(
  "@playwright/test",
);
const browser = await chromium.launch();
const square = icon(
  LIGHT.fg,
  `<rect x="-8" y="-8" width="40" height="40" fill="${LIGHT.bg}"/>`,
);
for (const [name, size] of [
  ["apple-touch-icon", 180],
  ["icon-192", 192],
  ["icon-512", 512],
]) {
  const page = await browser.newPage({
    viewport: { width: size, height: size },
  });
  await page.setContent(
    `<style>body{margin:0}svg{display:block;width:100vw;height:100vh}</style>${square}`,
  );
  await page.screenshot({ path: join(product, `web/public/${name}.png`) });
}
await browser.close();
