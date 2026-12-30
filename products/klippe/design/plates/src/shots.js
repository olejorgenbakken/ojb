// node shots.js   the pictures of try-it.html that board.js final is put together from: s-NAME.png
const { chromium } = require("/opt/node-tools/node_modules/playwright");
const J = [];
for (const [k, n] of [
  ["SQUIRREL", 0],
  ["EAGLE", 0],
  ["HOMESICK", 1],
])
  for (const back of [0, 1]) {
    J.push([k, n, back, 393, 852]);
    if (k != "SQUIRREL") J.push([k, n, back, 852, 393]);
  }
J.push(
  ["CAMEL", 0, 0, 393, 852, "open"],
  ["CHARTER", 0, 0, 393, 852, "hint"],
  ["BARGAIN", 1, 0, 393, 852, "hidden"],
  ["THUNDER", 0, 1, 393, 852, "old"],
  ["THUNDER", 0, 0, 393, 852, "old"],
);
(async () => {
  const b = await chromium.launch({
    args: [
      "--use-angle=swiftshader",
      "--enable-unsafe-swiftshader",
      "--ignore-gpu-blocklist",
    ],
  });
  for (const [k, night, back, w, h, kind] of J.filter(
    (j) => !process.argv[2] || process.argv.slice(2).includes(j[0]),
  )) {
    const p = await b.newPage({
      viewport: { width: w, height: h },
      deviceScaleFactor: 2,
    });
    p.on("pageerror", (e) => console.log("ERR", e.message));
    await p.goto("file://" + __dirname + "/../try-it.html");
    await p.evaluate(
      ({ k, night, kind }) => {
        if (kind == "old") window.oldFind = k;
        window.painted = false;
        const F = film.FOUND,
          i = F.indexOf(k);
        if (["open", "hint", "hidden"].includes(kind)) {
          if (i >= 0) F.splice(i, 1);
        } else if (i < 0) F.push(k);
        film.night = !!night;
        const el = [...document.querySelectorAll("main button")].find(
          (b) => b.k == k,
        );
        window.scrollTo(
          0,
          el.getBoundingClientRect().top +
            scrollY -
            Math.min(330, innerHeight * 0.4),
        );
        document.querySelector("header div").style.visibility = "hidden";
      },
      { k, night, kind },
    );
    await p.waitForTimeout(3500);
    await p.waitForFunction(() => window.painted);
    await p.evaluate((k) => film.open(k), k);
    await p.waitForFunction(() => film.now && film.now.u == 1, null, {
      timeout: 120000,
    });
    await p.waitForTimeout(2600);
    const c = await p.evaluate(() => {
      const r = document.querySelector("dialog p").getBoundingClientRect();
      return [innerWidth / 2, r.top - 60];
    });
    if (back) {
      await p.mouse.click(c[0] - 30, c[1] - 60);
      await p.waitForTimeout(2200);
    }
    await p.mouse.move(w * 0.5 + (back ? 0.03 : 0.1) * w, h * 0.38);
    await p.waitForTimeout(1500);
    await p.screenshot({
      path: `s-${k}-${back ? "back" : "front"}-${w > h ? "side" : "up"}.png`,
    });
    await p.close();
  }
  await b.close();
})();
