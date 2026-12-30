// node overlay.cjs <folder with ui.json> [from] [to] : writes o0000.png with what SwiftUI lays over the world, drawn by hand from its numbers
const { chromium } = require("playwright"),
  fs = require("fs");
const dir = process.argv[2],
  from = +(process.argv[3] || 0),
  to = +(process.argv[4] || 1e9);
const A =
  "/tmp/claude-0/s/717211567707/scratchpad/passage-tree/products/klippe/";
const F = A + "Sources/Klippe/Fonts/";
const data = JSON.parse(fs.readFileSync(dir + "/ui.json"));
const logo = (n) =>
  "data:image/svg+xml;base64," +
  fs
    .readFileSync(A + "ios/App/Assets.xcassets/logo.imageset/" + n)
    .toString("base64");
const css = `@font-face{font-family:G;src:url(data:font/ttf;base64,${fs.readFileSync(F + "DelaGothicOne-Regular.ttf").toString("base64")})}
@font-face{font-family:T;font-weight:400 700;src:url(data:font/ttf;base64,${fs.readFileSync(F + "InstrumentSans.ttf").toString("base64")})}
*{box-sizing:border-box;margin:0}body{background:transparent;width:390px;height:844px;overflow:hidden;font:17px/1.2 T;font-variant-numeric:tabular-nums;color:#2C2440;position:relative}
.a{position:absolute}.r{display:flex;align-items:center}.g{font-family:G}.i{flex:none;display:block}
.b{border-radius:12px;display:flex;align-items:center;justify-content:center;gap:8px;font:17px/1.2 G;min-height:52px;padding:6px 12px}
.m{background:#C9D24A;box-shadow:0 3px 0 #6A6644}.p{background:#F3E7D6;box-shadow:0 3px 0 #866F83}
.plate{background:#2C2440;color:#F3E7D6;border:1.5px solid #F3E7D6;border-radius:12px;padding:4px 9px;display:inline-flex;gap:5px;align-items:center;font:15px/1.2 G}`;
(async () => {
  const b = await chromium.launch(),
    p = await b.newPage({
      viewport: { width: 390, height: 844 },
      deviceScaleFactor: 2,
    });
  await p.setContent(`<style>${css}</style><div id=m></div>`);
  await p.evaluate(
    ({ data, L }) => {
      const { frames, signs } = data,
        W = 390,
        H = 844,
        DW = "#2C2440",
        PS = "#F3E7D6",
        LI = "#C9D24A";
      const cl = (x) => Math.max(0, Math.min(1, x)),
        out = (x) => 1 - (1 - cl(x)) ** 3,
        sm = (x) => {
          x = cl(x);
          return x * x * (3 - 2 * x);
        },
        snap = (x) => {
          x = cl(x);
          return 1 - Math.pow(1 - x, 3) * (1 - 2.2 * x);
        };
      const I = {
        arrow: '<path d="M4 12h16M13 5l7 7-7 7"/>',
        cart: '<path d="M2 4h3l3 11h10l3-8H6"/><circle cx="9.500" cy="19.500" r="1.200"/><circle cx="16.500" cy="19.500" r="1.200"/>',
        flag: '<path d="M5 22V3h15v11H5"/><path d="M5 3h5v5.500H5zM15 3h5v5.500h-5zM10 8.500h5V14h-5z" fill="currentColor" stroke="none"/>',
        again:
          '<path d="M20 11a8 8 0 0 0-14.500-4L3 10M3 4v6h6M4 13a8 8 0 0 0 14.500 4L21 14M21 20v-6h-6"/>',
        plus: '<path d="M12 4v16M4 12h16"/>',
        gear: '<circle cx="12" cy="12" r="6" stroke-width="4.500"/><path d="M12 2v4M12 18v4M2 12h4M18 12h4M5 5l2.800 2.800M16.200 16.200L19 19M19 5l-2.800 2.800M7.800 16.200L5 19" stroke-width="3.500"/>',
        hash: '<path d="M9 3L7 21M17 3l-2 18M4 9h17M3 15h17"/>',
        share:
          '<path d="M12 15V3M7.500 7L12 2.500 16.500 7M6 11H4v10h16V11h-2"/>',
        copy: '<rect x="8" y="8" width="13" height="13" rx="2"/><path d="M4 16H3V3h13v1"/>',
        jump: '<path d="M3 19C4 9 12 6 17 11M18 5v7h-7"/>',
        pause: '<path d="M8 5v14M16 5v14" stroke-width="4.500"/>',
      };
      const ic = (n, z = 20) =>
        `<svg class=i width=${z} height=${z} viewBox="0 0 24 24" fill=none stroke=currentColor stroke-width=2.4 stroke-linecap=round stroke-linejoin=round>${I[n]}</svg>`;
      const nut = (z) =>
        `<span class=i style="width:${z}px;height:${z}px">${signs.nut}</span>`;
      const sign = (k, z) => {
        if (k == "car") return "";
        const s = signs[k],
          q = +(/data-share='([\d.]+)'/.exec(s) || [0, 1])[1];
        return `<span class=i style="width:${z * q}px;height:${z}px">${s}</span>`;
      };
      // When something began to be there.
      const began = (i, f) => {
        let k = i;
        while (k > 0 && f(frames[k - 1])) k--;
        return f(frames[i]) ? (i - k) / 30 : -1;
      };
      const gear = (y) =>
        `<div class="a r" style="right:13px;top:${y}px;width:34px;height:34px;border-radius:99px;background:${DW};border:1.5px solid ${PS};color:${PS};justify-content:center">${ic("gear", 18)}</div>`;
      const shift = (y, h) =>
        `<div class=a style="inset:0;transform:translateY(${y}px)">${h}</div>`;
      const panel = (s, i) => {
        // the lower part of the workshop
        const since = s.spent ? s.spent.since : 99,
          n = s.spent
            ? Math.round(
                s.nuts + (s.spent.from - s.nuts) * (1 - sm(since / 0.6)),
              )
            : s.nuts,
          w = s.words,
          buy = s.deal.kind == "buy" && s.deal.can,
          empty = since < 0.5;
        const top = s.edge;
        const price = (g) =>
          g.price == 0 ? "Free" : nut(18) + g.price + (g.least ? "+" : "");
        return `<div class=a style="left:16px;right:16px;top:${top + 32}px;color:${PS}">
    <div style="height:76px;position:relative">${w ? `<div class=r style="gap:8px;align-items:baseline"><span class=g style="font-size:20px;line-height:27px">${w[0]}</span><b style="font-size:15px;font-weight:600">${w[1]}</b></div><div style="font-size:16px;line-height:20px;margin-top:3px">${w[2]}</div><div style="font-size:15px;line-height:19px;margin-top:3px;font-weight:600">${w[3]}</div>` : ""}
    <div class="a r" style="right:0;top:-3px">${`<span style="z-index:1;display:block">${nut(34)}</span>`}<span class=g style="font-size:17px;margin-left:-8px;padding:3px 10px 3px 14px;background:${DW};border:1.5px solid ${PS};border-radius:99px">${n}</span></div></div>
    <div class=r style="gap:8px;margin-top:28px;height:116px;align-items:flex-start">${s.goods.map((g) => `<div style="flex:1;display:flex;flex-direction:column;align-items:center;gap:8px">${g.empty ? "" : `<div style="position:relative">${sign(g.sign, 80)}${g.ring ? `<i class=a style="inset:-5.5px;border-radius:13px;border:3px solid ${LI};box-shadow:0 0 0 1.5px ${DW},inset 0 0 0 1.5px ${DW}"></i>` : ""}</div><div class="r g" style="gap:4px;font-size:15px;line-height:20px;padding:3px 9px;border-radius:8px;${g.price <= s.nuts ? `background:${PS};color:${DW}` : `background:${DW};color:${PS};box-shadow:inset 0 0 0 1.5px ${PS}`}">${price(g)}</div>`}</div>`).join("")}</div>
    <div class=r style="gap:8px;margin-top:20px"><div class="b ${s.deal.can ? (buy ? "m" : "p") : ""}" style="flex:1;color:${s.deal.can ? DW : PS};${buy ? `border:2px solid ${s.night ? LI : DW}` : ""};transform:translateY(${empty ? 200 : 200 * (1 - snap((since - 0.5) / 0.24))}px)">${ic({ newOffers: "again", buy: "cart", remove: "plus" }[s.deal.kind])}${s.deal.words}${s.deal.price >= 0 ? `<span class=r style="gap:4px;font-size:15px">${nut(18)}${s.deal.price}</span>` : ""}</div>
    <div class="b ${buy ? "p" : "m"}" style="width:64px;padding:0;color:${DW};${buy ? "" : `border:2px solid ${s.night ? LI : DW}`}">${ic("arrow", 22)}</div></div></div>`;
      };
      const around = (s, i) => {
        if (!s.around || s.t < 1.2) return "";
        let h = "",
          u = "";
        for (const a of s.around) {
          const age = Math.min(
              began(
                i,
                (f) =>
                  f.page == "workshop" &&
                  f.t >= 1.2 &&
                  (f.around || []).some((x) => x.change == a.change),
              ),
              9,
            ),
            k = snap(age / 0.24),
            [x, y] = a.part,
            [X, Y] = a.at,
            d = out(age / 0.24),
            ex = x + (X - x) * d,
            ey = y + (Y - y) * d;
          const mv =
            s.bought && s.bought.change == a.change && s.bought.since < 0.55;
          const l = (c, w) =>
            `<line x1=${x} y1=${y} x2=${ex} y2=${ey} stroke="${c}" stroke-width=${w} />`;
          h +=
            l(PS, 3) +
            (a.seen
              ? `<circle cx=${x} cy=${y} r=${4 * d} fill="${PS}"/>`
              : "") +
            l(DW, 1.4) +
            (a.seen ? `<circle cx=${x} cy=${y} r=${3 * d} fill="${DW}"/>` : "");
          if (!mv)
            u += `<div class=a style="left:${X - s.size / 2}px;top:${Y - s.size / 2}px;transform-origin:50% ${Y < y ? "100%" : "0"};transform:perspective(300px) rotateX(${90 * (1 - k)}deg) ${a.mark == "struck" ? "rotate(17deg)" : ""};opacity:${a.mark == "pale" ? 0.4 : 1}">${sign(a.sign, s.size)}</div>`;
        }
        return `<svg class=a width=390 height=844 style="left:0;top:0">${h}</svg>${u}`;
      };
      const moving = (s) => {
        const q = s.bought;
        if (!q || q.since >= 0.55) return "";
        const g = (s.around || []).find((x) => x.change == q.change),
          k = sm((q.since - 0.05) / 0.5),
          w = (358 - 16) / 3,
          x0 = 16 + w / 2 + q.index * (w + 8),
          y0 = s.edge + 32 + 76 + 28 + 40;
        const X = g ? g.at[0] : x0,
          Y = g ? g.at[1] : y0,
          z = 80 + ((s.size || 48) - 80) * k;
        return `<div class=a style="left:${x0 + (X - x0) * k - z / 2}px;top:${y0 + (Y - y0) * k - z / 2}px">${sign(q.sign, z)}</div>`;
      };
      const veil = (s, b, front) => {
        const o = b;
        return `<div class=a style="inset:0;opacity:${o};background:linear-gradient(${s.night ? DW : "#fff"} 24%,${s.night ? "rgba(44,36,64,0)" : "rgba(255,255,255,0)"} 40%)"></div>`;
      };
      const thumb = (r) =>
        `<div class=a style="${r ? "right" : "left"}:36px;bottom:0;width:56px;height:146px"><div style="width:56px;height:224px;border-radius:99px;background:${DW};border:2.5px solid ${PS};transform-origin:50% 12%;transform:rotate(${r ? -28 : 28}deg)"><div style="margin:6px auto 0;width:32px;height:35px;border-radius:15px 15px 8px 8px;background:${PS}"></div></div></div>`;
      const front = (s) =>
        `<div class=a style="left:16px;right:16px;top:75px"><div class=r style="justify-content:space-between;height:44px"><span class=plate style="font-size:15px">${ic("hash", 16)}Code</span><span class=plate style="padding:8px 9px">${ic("gear", 18)}</span></div><img src="${s.night ? L.dark : L.light}" style="width:330px;display:block;margin-top:12px"></div>`;
      const frontLow = (s) => {
        const way = (t, d, r, m) =>
          `<div style="flex:1;text-align:center"><div class=g style="font-size:17px">${t}</div><div style="font-size:16px;margin-top:4px">${d}</div><div style="position:relative;height:86px;overflow:hidden;margin:4px 0 -12px"><div class=a style="left:50%;top:38px;margin-left:-17px;width:34px;height:110px;border-radius:99px;background:${DW};transform-origin:50% 16%;transform:rotate(${r ? -28 : 28}deg)"><div style="margin:5px auto 0;width:20px;height:21px;border-radius:9px 9px 5px 5px;background:${PS}"></div></div>${m}</div></div>`;
        const ar = `<div class="a r" style="left:0;right:0;top:30px;justify-content:center;gap:48px"><span style="transform:scaleX(-1)">${ic("arrow", 24)}</span>${ic("arrow", 24)}</div>`,
          ri = [50, 66]
            .map(
              (z) =>
                `<i class=a style="left:50%;top:${43 - z / 2}px;margin-left:${-z / 2}px;width:${z}px;height:${z}px;border:2.5px solid ${DW};border-radius:99px"></i>`,
            )
            .join("");
        return `<div class=a style="left:16px;right:16px;bottom:50px"><div class=r style="background:${PS};border-radius:12px;padding:12px;gap:12px;align-items:flex-start;overflow:hidden">${way("Steer", "Drag one thumb", 0, ar)}${way("Jump", "Tap with the other", 1, ri)}</div><div class="b m" style="margin-top:8px;min-height:48px;border:2px solid ${s.night ? LI : DW}">${ic("flag")}Drive</div></div>`;
      };
      const tracks = (s, i) => {
        const t = s.moved,
          o = s.open,
          isBack = o < 0,
          plan = s.plans[o < 0 ? s.shows : o];
        const inn = out(s.t / 0.4),
          k = (d, a) => {
            const x = cl((t - a) / d);
            return isBack
              ? 1 -
                  (1 - x) ** 3 * 0 -
                  (1 - x) * (1 - x) * (o < 0 ? 1 : 0) -
                  (o < 0 ? 0 : (1 - x) ** 3)
              : snap(x);
          };
        let h = "";
        if (plan && s.shows >= 0 && t > 0) {
          const a = isBack ? sm((t - 0.1) / 0.24) : snap((t - 0.1) / 0.24),
            f = isBack ? sm((t - 0.16) / 0.24) : snap((t - 0.16) / 0.24);
          h += `<div class="a g" style="left:90px;top:${63 + 17 - 20}px;font-size:24px;line-height:30px;background:${PS};padding:5px 10px;border-radius:12px;transform-origin:50% 0;transform:perspective(400px) rotateX(${90 * (1 - a)}deg);${a <= 0 ? "display:none" : ""}">${plan.name}</div>`;
          if (plan.facts.length)
            h += `<div class="a r" style="left:16px;top:114px;background:${PS};border-radius:12px;padding:3px;align-items:flex-end;transform:translateX(${-300 * (1 - f)}px)">${plan.facts.map((x) => `<div style="display:flex;flex-direction:column;align-items:center;gap:4px;padding:5px;min-width:62px">${sign(x.sign, 34)}<b style="font-size:13px;line-height:16px;font-weight:600">${x.name}</b></div>`).join("")}</div>`;
        }
        const g =
          t <= 0 ? 0 : isBack ? sm((t - 0.14) / 0.26) : snap((t - 0.14) / 0.26);
        const goes =
          s.shows >= 0 && g > 0
            ? `<div class="b m" style="flex:1;padding:6px 8px;border:2px solid ${s.night ? LI : DW};transform:translateY(${200 * (1 - g)}px)">${ic("flag")}${s.goes}</div>`
            : "";
        h += shift(
          160 * (1 - inn),
          `<div class="a r" style="left:18px;right:16px;bottom:42px;gap:14px;min-height:60px">${s.hand.map((q, n) => `<div style="transform:rotate(${n ? 5 : -6}deg)">${sign(q, L.sz)}</div>`).join("")}${goes}</div>${s.hand.length == 2 && o < 0 && t == 0 ? `<div class="a plate" style="left:18px;bottom:118px;font:15px/1.2 T;transform:translateX(${-200 * (1 - out(s.t / 0.4))}px)">Room for two</div>` : ""}`,
        );
        return h;
      };
      const paid = (s) => {
        if (!s.shares || !s.shares.length) return "";
        return `<div class=a style="left:${s.beside[0]}px;top:${s.beside[1]}px;display:grid;grid-template-columns:repeat(3,auto);gap:14px">${s.shares
          .map((q, n) => {
            const T = 1.1,
              x = s.paying - (s.paying < T / 2 ? 0.09 * n : 0),
              a =
                x < 0
                  ? 0
                  : Math.min(out(x / 0.2), 1 - sm((x - T + 0.16) / 0.16));
            return `<div style="display:flex;flex-direction:column;align-items:center;gap:5px;transform:perspective(200px) rotateY(${90 * (1 - a)}deg);${a <= 0 ? "visibility:hidden" : ""}">${sign(q.sign, 44)}<span class=plate style="gap:3px;font-size:15px">${q.nut ? nut(15) : ""}${q.number}</span></div>`;
          })
          .join("")}</div>`;
      };
      const end = (s) => {
        const k = out((s.t - 0.7) / 0.35),
          up = -420 * (1 - k),
          dn = 420 * (1 - k),
          c = PS;
        return (
          shift(
            up,
            veil({ night: 1 }, 0.4) +
              `<div class=a style="left:16px;right:16px;top:75px"><div class=r style="justify-content:space-between;height:44px"><span class=plate>${ic("copy", 16)}${s.code || ""}</span><span class=plate style="padding:8px 9px">${ic("gear", 18)}</span></div><div class=g style="font-size:56px;line-height:1.25;margin-top:12px;color:${c}">${s.reached}</div><div class=r style="gap:6px;margin-top:12px"><span class=plate>${nut(18)}${s.record[0]}</span><span class=plate>${ic("jump", 16)}${s.record[1]} m</span><span class=plate>×${s.times}</span></div></div>`,
          ) +
          shift(
            dn,
            `<div class=a style="left:16px;right:16px;bottom:50px"><div class=r style="gap:6px 9px;flex-wrap:wrap;margin-bottom:12px">${s.owned.map((q) => `<span style="padding:3px">${sign(q, 40)}</span>`).join("")}</div><div class=r style="gap:8px"><div class="b p" style="min-height:48px;width:48px;padding:0">${ic("share", 22)}</div><div class="b m" style="flex:1;min-height:48px;border:2px solid ${s.night ? LI : DW}">${ic("plus")}New run</div></div></div>`,
          )
        );
      };
      window.show = (i) => {
        const s = frames[i];
        let h = "";
        const gone = (page) => {
          for (let k = i; k >= 0; k--)
            if (frames[k].page != s.page)
              return frames[k].page == page && (i - k) / 30 < 0.4
                ? [k, (i - k) / 30]
                : null;
          return null;
        };
        if (s.page == "workshop") {
          const k = s.t < 1.2 ? 0 : out((s.t - 1.2) / 0.35);
          h =
            shift(400 * (1 - k), panel(s, i)) +
            shift(-120 * (1 - k), gear(64)) +
            around(s, i) +
            moving(s);
        }
        if (s.page == "ledge") {
          h = tracks(s, i);
          const g = gone("workshop");
          if (g)
            h =
              shift(420 * sm(g[1] / 0.3), panel(frames[g[0]], g[0])) +
              shift(-120 * sm(g[1] / 0.3), gear(64)) +
              h;
        }
        if (s.page == "edge") h = veil(s, 0.24) + front(s) + frontLow(s);
        if (s.page == "fall" || s.page == "leap") h = end(s);
        if (s.page == "driving") {
          const g = gone("edge"),
            l = gone("ledge");
          if (g) {
            const k = sm(g[1] / 0.3);
            h +=
              shift(-300 * k, veil(frames[g[0]], 0.24) + front(frames[g[0]])) +
              shift(330 * k, frontLow(frames[g[0]]));
          }
          if (l) {
            const k = sm(l[1] / 0.3);
            h +=
              shift(0, "") +
              `<div class=a style="inset:0;clip-path:inset(0 0 0 0)">${shift(0, "")}</div>`;
            const q = frames[l[0]],
              T = tracks(q, l[0]);
            h += `<div class=a style="inset:0 0 50% 0;overflow:hidden;transform:translateY(${-420 * k}px)"><div class=a style="left:0;top:0;width:390px;height:844px">${T}</div></div><div class=a style="inset:50% 0 0 0;overflow:hidden;transform:translateY(${420 * k}px)"><div class=a style="left:0;bottom:0;width:390px;height:844px">${T}</div></div>`;
          } else if (s.paying == null)
            h += `<div class="a r" style="right:12px;top:${L.pause}px;width:44px;height:44px;border-radius:12px;background:${DW};border:1.5px solid ${PS};color:${PS};justify-content:center;display:${L.pause ? "flex" : "none"}">${ic("pause", 20)}</div>`;
          if (s.missing) {
            const k = out(began(i, (f) => f.missing) / 0.25);
            h += shift(200 * (1 - k), thumb(0) + thumb(1));
          }
          h += paid(s);
        }
        m.innerHTML = h;
      };
    },
    {
      data,
      L: {
        light: logo("logo-light.svg"),
        dark: logo("logo.svg"),
        sz: 54,
        pause: +(process.env.PAUSE || 270),
      },
    },
  );
  await p.evaluate(() =>
    document.fonts.load("17px G").then(() => document.fonts.load("17px T")),
  );
  for (let i = from; i < Math.min(to, data.frames.length); i++) {
    await p.evaluate((i) => show(i), i);
    await p.screenshot({
      path: `${dir}/o${String(i).padStart(4, "0")}.png`,
      omitBackground: true,
    });
  }
  await b.close();
})();
