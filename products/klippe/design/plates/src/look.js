// node look.js out.png width height scale [night] [all] [KEY]
const { chromium } = require("/opt/node-tools/node_modules/playwright");
const [, , out, w, h, s, ...f] = process.argv;
(async () => {
  const b = await chromium.launch({
    args: [
      "--use-angle=swiftshader",
      "--enable-unsafe-swiftshader",
      "--ignore-gpu-blocklist",
    ],
  });
  const p = await b.newPage({
    viewport: { width: +w, height: +h },
    deviceScaleFactor: +s,
    hasTouch: w < 900,
  });
  p.on("pageerror", (e) => console.log("ERR", e.message));
  await p.goto("file://" + __dirname + "/../try-it.html");
  await p.evaluate(() => document.fonts.ready);
  if (f.includes("night")) await p.click("#night");
  if (f.includes("all")) await p.click("#all");
  await p.waitForFunction(() => window.painted);
  await p.waitForTimeout(1500);
  const k = f.find((x) => x == x.toUpperCase());
  if (k) {
    await p.evaluate((k) => film.open(k), k);
    await p.waitForTimeout(2500);
    await p.mouse.move(w * 0.7, h * 0.35);
    await p.waitForTimeout(1500);
  }
  await p.screenshot({ path: out });
  await b.close();
})();
