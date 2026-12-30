const { chromium } = require("/opt/node-tools/node_modules/playwright");
(async () => {
  const b = await chromium.launch({
    args: [
      "--use-angle=swiftshader",
      "--enable-unsafe-swiftshader",
      "--ignore-gpu-blocklist",
    ],
  });
  for (const still of [0, 1]) {
    const x = await b.newContext({
        viewport: { width: 393, height: 852 },
        deviceScaleFactor: 1,
        reducedMotion: still ? "reduce" : "no-preference",
      }),
      p = await x.newPage();
    const log = [];
    p.on("pageerror", (e) => log.push(e.message));
    p.on("request", (r) => /^(http|ws)/.test(r.url()) && log.push(r.url()));
    await p.goto("file://" + __dirname + "/../try-it.html");
    await p.waitForTimeout(2500);
    const st = () =>
      p.evaluate(() => ({
        open: document.querySelector("dialog").open,
        n: film.now && {
          u: +film.now.u.toFixed(2),
          spin: +film.now.spin.toFixed(2),
          tilt: film.now.tilt.map((v) => +v.toFixed(2)),
          holo: film.now.holo,
        },
        label: document.querySelector("dialog").ariaLabel,
      }));
    await p.click("main button:nth-child(3)");
    await p.waitForTimeout(2500);
    await p.mouse.move(330, 300);
    await p.waitForTimeout(1500);
    console.log(still, "leaned", JSON.stringify(await st()));
    await p.screenshot({ path: `still${still}.png` });
    await p.mouse.click(196, 383);
    await p.waitForTimeout(2500);
    console.log("turned", JSON.stringify(await st()));
    await p.screenshot({ path: `back${still}.png` });
    console.log(
      "back",
      JSON.stringify(
        await p.evaluate(() => {
          const c = document.querySelector("dialog button"),
            o = document.querySelector("output"),
            r = c.getBoundingClientRect(),
            q = {
              read: o.textContent,
              hidden: c.hidden,
              name: c.ariaLabel,
              w: Math.round(r.width),
              h: Math.round(r.height),
            };
          c.click();
          return {
            ...q,
            after: [
              o.textContent,
              document.querySelector("dialog p").textContent,
            ],
          };
        }),
      ),
    );
    await p.keyboard.press("Escape");
    await p.waitForTimeout(2500);
    console.log("escape", JSON.stringify(await st()));
    await p.keyboard.press("Enter");
    await p.waitForTimeout(2500);
    console.log("by key", JSON.stringify(await st()));
    await p.mouse.click(196, 780);
    await p.waitForTimeout(2500);
    console.log("outside", JSON.stringify(await st()));
    console.log(
      await p.evaluate(() =>
        [1, 4, 14].map(
          (i) =>
            document.querySelector("main button:nth-child(" + i + ")")
              .ariaLabel,
        ),
      ),
      log,
    );
  }
  await b.close();
})();
