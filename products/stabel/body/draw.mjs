// Draws the skins being tried: node draw.mjs <folder with a folder for each skin> <folder with three>
// Each skin is baked by bake.mjs and posed by draw.swift first.
import { createServer } from "node:http";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { extname, resolve } from "node:path";
const { chromium } = createRequire(import.meta.url)("playwright");
const [skins, three, only = ""] = process.argv
  .slice(2)
  .map((p, i) => (i < 2 ? resolve(p) : p));
const here = import.meta.dirname;
const server = createServer((request, answer) => {
  const path = decodeURIComponent(new URL(request.url, "http://x").pathname);
  const file = path
    .replace(/^\/skins/, skins)
    .replace(/^\/three/, three)
    .replace(/^\/$/, `${here}/draw.html`);
  try {
    const type = { ".js": "text/javascript", ".html": "text/html" }[
      extname(file)
    ];
    const data = readFileSync(file);
    answer.writeHead(200, {
      "content-type": type ?? "application/octet-stream",
    });
    answer.end(data);
  } catch {
    answer.writeHead(404).end();
  }
}).listen(0, "127.0.0.1");
const browser = await chromium.launch({
  args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
});
const page = await browser.newPage();
page.on("pageerror", (error) => process.stderr.write(`${error.message}\n`));
page.on(
  "console",
  (said) =>
    said.type() === "error" &&
    process.stderr.write(`${said.text()}
`),
);
await page.goto(`http://127.0.0.1:${server.address().port}/`);
await page.waitForFunction(() => window.ready);
const stand = { wide: 800, tall: 1800, at: 0.25, high: 18.8 };
const shots = {
  front: ["rest", { ...stand, turn: 0 }],
  side: ["rest", { ...stand, turn: Math.PI / 2 }],
  back: ["rest", { ...stand, turn: Math.PI }],
  squat: ["squat", { wide: 960, tall: 960, at: -2.2, high: 14 }],
  bench: ["bench-press", { wide: 960, tall: 960, at: -4, high: 15, side: 1.6 }],
  row: ["barbell-row", { wide: 960, tall: 960, at: -1.6, high: 15 }],
  thrust: [
    "hip-thrust",
    { wide: 960, tall: 960, at: -5, high: 14, turn: 1.2, side: 1 },
  ],
};
mkdirSync(`${skins}/pictures`, { recursive: true });
for (const skin of ["today", "man-1", "man-2", "woman-1", "woman-2"]) {
  for (const [name, [file, how]] of Object.entries(shots)) {
    for (const dark of [false, true]) {
      const as = `${skin}-${name}-${dark ? "dark" : "light"}`;
      if (!as.match(only)) {
        continue;
      }
      // One at a time, since there is one canvas.
      // oxlint-disable-next-line no-await-in-loop
      const url = await page.evaluate(
        ([a, b, c]) => window.draw(a, b, c),
        [skin, file, { ...how, dark }],
      );
      writeFileSync(
        `${skins}/pictures/${as}.png`,
        Buffer.from(url.split(",")[1], "base64"),
      );
    }
  }
}
await browser.close();
server.close();
