// The drawing kit. A plate is 200 by 100, y down. Every function gives SVG as text. Pictures may run 14 outside on all sides.
const C = {
  ink: "#241D3A",
  deep: "#2C2440",
  stone: "#F3E7D6",
  shade: "#CFC0B4",
  lichen: "#C9D24A",
  light: "#DFE67C",
  moss: "#6F7D2A",
  brass: "#E3A733",
  brassDark: "#A8741A",
  rock: "#A9637A",
  eve: "#F0C3AE",
  metal: "#8C7C8E",
  red: "#A8464A",
  tyre: "#25262B",
  lamp: "#FFE9B0",
  water: "#24485E",
  wood: "#C49A6C",
  woodDark: "#8A5C48",
  sky: "#8CB8CC",
  sea: "#3FD0C0",
};
const n = (v) => +v.toFixed(2);
// A flat piece, from its corners.
const p = (pts, fill, extra = "") =>
  `<path d="M${(Array.isArray(pts) ? pts.map(n).join(" ") : pts).trim().replace(/\s*[;|]\s*/g, " ")}Z" fill="${fill}" ${extra}/>`;
const d = (path, fill, extra = "") =>
  `<path d="${path}" fill="${fill}" ${extra}/>`;
const l = (path, w = 3, c = C.ink, extra = "") =>
  `<path d="${path}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linejoin="miter" stroke-miterlimit="6" ${extra}/>`;
const r = (x, y, w, h, fill, extra = "") =>
  `<rect x="${n(x)}" y="${n(y)}" width="${n(w)}" height="${n(h)}" fill="${fill}" ${extra}/>`;
const o = (x, y, rad, fill, extra = "") =>
  `<circle cx="${n(x)}" cy="${n(y)}" r="${n(rad)}" fill="${fill}" ${extra}/>`;
const e = (x, y, rx, ry, fill, extra = "") =>
  `<ellipse cx="${n(x)}" cy="${n(y)}" rx="${rx}" ry="${ry}" fill="${fill}" ${extra}/>`;
const g = (x, y, a, s, ...c) =>
  `<g transform="translate(${n(x)} ${n(y)}) rotate(${n(a)}) scale(${Array.isArray(s) ? s.join(" ") : s})">${c.join("")}</g>`;
const poly = (x, y, rad, k, a = 0) =>
  Array.from({ length: k }, (_, i) => [
    x + rad * Math.cos(a + (i * 2 * Math.PI) / k),
    y + rad * Math.sin(a + (i * 2 * Math.PI) / k),
  ]).flat();
const nut = (x, y, rad, a = 0, hole = C.ink) =>
  p(poly(x, y, rad, 6, a), C.brass) +
  d(
    `M${poly(x, y, rad, 6, a).slice(0, 2).map(n)} L${poly(x, y, rad, 6, a).slice(2, 4).map(n)} L${poly(x, y, rad, 6, a).slice(4, 6).map(n)} L${poly(x, y, rad, 6, a).slice(6, 8).map(n)}Z`,
    C.brassDark,
    'opacity=".55"',
  ) +
  p(poly(x, y, rad * 0.48, 10), hole);
// A wheel with twelve sides, a pale hub and a nut.
const wheel = (x, y, rad, a = 0, t = C.tyre) =>
  p(poly(x, y, rad, 14, a), t) +
  p(poly(x, y, rad * 0.88, 14, a), "#383A43") +
  p(poly(x, y, rad * 0.5, 14, a), C.stone) +
  nut(x, y, rad * 0.32, a, C.tyre);
// The cars are drawn from the ones in the game (`Car.swift`), from the right side, driving to the right, with their wheels on y = 0. **The one place to change them.**
// A shape is written in the pixels of a picture of the car, and `on` lays it on the plate. b, h, m: the colour of the car, its light and its shade.
const on = (x0, y0, u, bend) => {
  const q = (t) => {
    const a = (
      typeof t == "string" ? t.trim().split(/[ ,]+/).map(Number) : t
    ).map((v, i) => (i % 2 ? (v - y0) * u : (v - x0) * u));
    return bend ? a.map((v, i) => (i % 2 ? v + bend(a[i - 1], v) : v)) : a;
  };
  return {
    p: (t, f, x) =>
      p(
        q(t).map((v) => +v.toFixed(2)),
        f,
        x,
      ),
    l: (t, w, c) => {
      const a = q(t);
      let s = "";
      for (let i = 0; i < a.length; i += 2)
        s += (i ? "L" : "M") + n(a[i]) + " " + n(a[i + 1]);
      return l(s, w, c);
    },
    x: (v) => (v - x0) * u,
    y: (v) => (v - y0) * u,
  };
};
const GLASS = "#3A4660";
// What comes off a car: a piece of plate, bent at one end.
const bit = (x, y, w = 6.2, h = 8) =>
  p(
    [
      x,
      y + h * 0.2,
      x + w * 0.7,
      y + h * 0.15,
      x + w,
      y + h * 0.4,
      x + w * 0.9,
      y + h * 0.9,
      x + w * 0.1,
      y + h * 0.95,
    ],
    C.metal,
  ) +
  p(
    [
      x,
      y + h * 0.2,
      x + w * 0.7,
      y + h * 0.15,
      x + w,
      y + h * 0.4,
      x + w * 0.7,
      y + h * 0.35,
    ],
    "#B3A5B5",
  );
const MAP = {
  rally: on(517.5, 416, 0.092),
  trike: on(1573.5, 857, 0.0853),
  soapbox: on(524, 853, 0.0853),
  paper: on(1557, 1293, 0.0853),
  buggy: on(518, 643, 0.0853),
  monster: on(517, 650, 0.0935),
  bus: on(1557, 637, 0.105),
};
// An arch over a wheel, with its light on top.
const arch = (M, x, y, b, h, m) =>
  M.p(
    [
      x - 128,
      y + 4,
      x - 104,
      y - 72,
      x - 60,
      y - 112,
      x,
      y - 131,
      x + 60,
      y - 113,
      x + 106,
      y - 72,
      x + 136,
      y + 4,
      x + 112,
      y + 4,
      x + 84,
      y - 56,
      x + 48,
      y - 90,
      x,
      y - 104,
      x - 50,
      y - 90,
      x - 84,
      y - 56,
      x - 102,
      y + 4,
    ],
    b,
  ) +
  M.p(
    [
      x - 110,
      y - 54,
      x - 104,
      y - 72,
      x - 60,
      y - 112,
      x,
      y - 131,
      x + 60,
      y - 113,
      x + 106,
      y - 72,
      x + 136,
      y + 4,
      x + 127,
      y + 4,
      x + 98,
      y - 66,
      x + 56,
      y - 102,
      x,
      y - 120,
      x - 56,
      y - 102,
    ],
    h,
  ) +
  M.l([x + 88, y - 90, x + 110, y - 62, x + 138, y + 2], 0.7, m) +
  M.l([x - 106, y - 76, x - 62, y - 116, x, y - 135, x + 62, y - 117], 0.7, m);
const well = (M, x, y, m) =>
  M.p(
    [
      x - 110,
      y + 4,
      x - 90,
      y - 66,
      x - 50,
      y - 100,
      x,
      y - 112,
      x + 50,
      y - 100,
      x + 90,
      y - 66,
      x + 118,
      y + 4,
    ],
    C.ink,
  );
const lamps = (M, back, front) =>
  M.p(
    [
      back[0],
      back[1],
      back[0] + 34,
      back[1] - 2,
      back[0] + 34,
      back[1] + 42,
      back[0],
      back[1] + 42,
    ],
    C.red,
  ) +
  M.p(
    [
      front[0],
      front[1],
      front[0] + 32,
      front[1] + 4,
      front[0] + 32,
      front[1] + 42,
      front[0],
      front[1] + 40,
    ],
    C.stone,
  );
const SHAPE = {
  rally: (M, b, h, m) =>
    M.p("395 270 640 270 640 304 395 304", C.ink) +
    M.p("150 232 180 226 180 256 140 262", C.metal) +
    M.p("862 222 912 246 900 262 862 262", C.metal) +
    well(M, 262, 313) +
    well(M, 773, 313) +
    M.p(
      "155 176 190 163 215 143 612 143 640 165 865 165 879 182 879 214 858 228 700 228 640 282 395 282 340 228 180 228 155 214",
      b,
    ) +
    M.p("385 226 652 226 640 282 397 282", m) +
    M.p("190 163 215 143 612 143 616 163", m) +
    M.l("222 150 610 150", 0.9, h) +
    M.p("155 176 175 164 865 164 879 182", h) +
    M.p("612 165 650 62 652 46 830 46 841 66 865 165", b) +
    M.p("652 46 830 46 841 66 648 68", h) +
    M.p("616 130 650 68 657 74 627 146", GLASS) +
    M.p("662 150 690 78 818 78 830 150", GLASS) +
    M.p("690 78 734 78 690 150 662 150", "#5E7890") +
    M.p("841 66 865 165 857 165 834 68", h) +
    M.p("441 188 522 179 527 222 446 234", C.metal) +
    M.p("441 188 522 179 523 187 442 196", "#A395A6") +
    arch(M, 262, 313, b, h, m) +
    arch(M, 773, 313, b, h, m) +
    lamps(M, [113, 255], [884, 244]),
  trike: (M, b, h, m) =>
    M.p("1430 710 1688 710 1688 744 1430 744", C.ink) +
    M.p("1190 672 1218 666 1218 696 1180 702", C.metal) +
    well(M, 1302, 754) +
    M.p(
      "1195 614 1230 602 1262 580 1540 580 1552 602 1750 588 1893 600 1890 634 1730 668 1430 668 1380 668 1215 668 1195 652",
      b,
    ) +
    M.p("1425 664 1643 664 1890 634 1888 646 1730 706 1645 720 1437 720", m) +
    M.p("1230 602 1262 580 1540 580 1540 602", m) +
    M.l("1268 588 1538 588", 0.9, h) +
    M.p("1195 614 1215 602 1750 588 1893 600 1893 606 1750 610 1215 614", h) +
    M.p("1549 604 1572 504 1574 486 1700 486 1712 506 1756 604", b) +
    M.p("1574 486 1700 486 1712 506 1571 508", h) +
    M.p("1582 588 1598 516 1688 516 1724 588", GLASS) +
    M.p("1598 516 1640 516 1606 588 1582 588", "#5E7890") +
    M.p("1880 598 1895 600 1895 634 1880 636", C.stone) +
    arch(M, 1302, 754, b, h, m) +
    M.p([1153, 692, 1187, 690, 1187, 735, 1153, 735], C.red),
  soapbox: (M, b, h, m) =>
    M.p("360 740 710 740 712 782 690 742", C.ink) +
    M.p("488 588 632 588 632 606 488 606", C.ink) +
    M.p("452 520 466 513 480 517 492 604 460 606", "#9E3F33") +
    M.p("466 513 480 517 492 604 482 604", "#7E3340") +
    M.l("606 556 655 600", 1.7, C.metal) +
    M.l("582 578 628 528", 2.6, C.ink) +
    M.p(
      "162 624 420 612 440 596 665 600 895 680 893 716 670 718 360 718 162 700",
      b,
    ) +
    M.p("162 624 200 592 425 592 418 612", m) +
    M.p("360 714 893 714 740 720 700 742 365 744", m) +
    M.p("632 600 660 600 895 680 893 692 650 620", h) +
    M.p("130 708 164 706 164 748 130 748", C.red) +
    M.p("864 662 894 664 894 688 878 690", C.stone),
  paper: (M, b, h, m) =>
    M.p("1240 1030 1238 944 1352 1028", m, 'data-fin="1"') +
    M.p("1420 1160 1690 1160 1690 1180 1420 1180", C.ink) +
    M.p(
      "1194 1052 1520 1044 1800 1056 1936 1072 1926 1128 1700 1160 1400 1176 1212 1164 1196 1140",
      b,
    ) +
    M.p("1240 1062 1655 1056 1690 1158", m) +
    M.p("1410 1176 1690 1158 1690 1176", m) +
    M.p("1520 1046 1553 942 1558 926 1676 926 1682 944 1798 1056", b) +
    M.p("1558 926 1676 926 1682 944 1553 946", h) +
    M.p("1540 1031 1566 954 1676 954 1753 1031", GLASS) +
    M.p("1566 954 1616 954 1580 1031 1540 1031", "#5E7890") +
    M.l("1194 1054 1655 1054 1938 1072", 1.2, C.stone) +
    M.p("1194 1052 1192 954 1318 1050", b, 'data-fin="1"') +
    M.l("1192 954 1318 1050", 1.1, C.stone) +
    M.p("1170 1142 1204 1140 1204 1184 1170 1184", C.red) +
    M.p("1926 1084 1952 1084 1952 1116 1926 1114", C.stone),
  buggy: (M, b, h, m) =>
    M.p("470 304 488 300 505 398 478 398", "#9E3F33") +
    M.p("505 378 630 380 638 404 505 402", C.ink) +
    M.p("183 378 214 362 412 362 412 396 183 396", m) +
    M.p(
      "176 404 196 394 420 392 420 380 640 392 700 402 864 450 864 470 780 490 240 490 176 430",
      b,
    ) +
    M.p(
      "176 404 196 394 420 392 420 380 640 392 700 402 864 450 850 460 600 418 200 408",
      h,
    ) +
    M.p("240 472 780 472 700 504 360 504", m) +
    M.l("388 408 434 262 594 262 688 416", 2.2, C.metal) +
    M.p("842 427 872 430 872 458 842 454", C.stone) +
    M.p("858 484 889 488 889 520 858 520", C.metal) +
    M.p("135 482 160 480 160 520 135 520", C.red),
  monster: (M, b, h, m) =>
    M.l("300 440 420 385", 3, C.metal) +
    M.l("735 440 615 385", 3, C.metal) +
    M.p("400 395 635 395 612 424 425 424", C.ink) +
    M.p("436 84 464 84 470 275 440 275", C.metal) +
    M.p("436 84 446 84 450 275 440 275", "#A395A6") +
    M.p("330 262 480 262 480 270 700 270 700 352 330 352", b) +
    M.p("335 350 700 350 660 402 380 402", m) +
    M.p("480 268 700 268 700 284 340 288 340 268", h) +
    M.p("473 272 488 166 492 146 668 146 674 162 720 272", b) +
    M.p("492 146 668 146 674 162 488 164", h) +
    M.p("507 254 519 172 648 172 692 254", GLASS) +
    M.p("519 172 572 172 540 254 507 254", "#5E7890") +
    [230, 812]
      .map(
        (x) =>
          M.p(
            [
              x - 172,
              303,
              x - 118,
              255,
              x - 44,
              229,
              x + 44,
              229,
              x + 114,
              255,
              x + 170,
              296,
              x + 136,
              331,
              x + 84,
              296,
              x + 36,
              278,
              x - 36,
              278,
              x - 90,
              298,
              x - 138,
              331,
            ],
            b,
          ) +
          M.p(
            [
              x - 172,
              303,
              x - 118,
              255,
              x - 44,
              229,
              x + 44,
              229,
              x + 114,
              255,
              x + 170,
              296,
              x + 160,
              306,
              x + 106,
              268,
              x + 40,
              242,
              x - 44,
              242,
              x - 112,
              268,
              x - 160,
              312,
            ],
            h,
          ),
      )
      .join("") +
    M.p("985 300 1003 302 1003 340 985 334", C.stone),
  bus: (M, b, h, m) =>
    M.p("1390 505 1725 505 1725 528 1390 528", C.ink) +
    M.p("1178 173 1889 173 1889 190 1178 190", C.metal) +
    M.p("1130 456 1150 446 1150 480 1130 486", C.metal) +
    well(M, 1266, 541) +
    well(M, 1848, 541) +
    M.p("1140 376 1977 376 1977 440 1960 458 1140 458", b) +
    M.p("1380 456 1735 456 1722 514 1397 514", m) +
    M.p("1152 356 1166 210 1180 197 1922 197 1936 210 1958 356", b) +
    M.p("1154 210 1180 197 1922 197 1944 210", h) +
    [
      "1180 336 1190 228 1349 228 1347 336",
      "1374 336 1375 228 1536 228 1540 336",
      "1568 336 1562 228 1722 228 1733 336",
      "1761 336 1749 228 1910 228 1928 336",
    ]
      .map((t) => {
        const a = t.split(" ").map(Number);
        return (
          M.p(t, GLASS) +
          M.p(
            [a[0], a[1], a[2], a[3], a[2] + 66, a[3], a[0] + 30, a[1]],
            "#5E7890",
          )
        );
      })
      .join("") +
    M.p("1138 357 1977 357 1977 376 1138 376", C.stone) +
    M.p("1930 212 1936 210 1958 356 1950 356", h) +
    arch(M, 1266, 541, b, h, m) +
    arch(M, 1848, 541, b, h, m) +
    lamps(M, [1097, 482], [1969, 456]),
};
const WHEELS = {
  rally: [
    [-23.5, 9.5],
    [23.5, 9.5],
  ],
  trike: [
    [-23.2, 8.8],
    [23.2, 7.7],
  ],
  soapbox: [
    [-22.6, 8.8],
    [22.6, 6.4],
  ],
  buggy: [
    [-22.8, 10],
    [22.8, 7.9],
  ],
  paper: [
    [-20.7, 8.3],
    [20.7, 8.3],
  ],
  monster: [
    [-27, 17.3],
    [27.4, 17.3],
  ],
  bus: [
    [-30.6, 10.3],
    [30.6, 10.3],
  ],
};
// Any of them. sink: how far the springs are pressed. lean: how much the body tips on them. hang: how far the wheels hang. loose: pieces that come off, as [x, y, angle].
const vehicle = (kind, q = {}) => {
  const w = q.wheels || [1, 1],
    [a, z] = WHEELS[kind],
    R = q.r || 0,
    u = q.hang || 0,
    b = q.body || C.lichen,
    h = q.light || C.light,
    m = q.dark || C.moss;
  const body =
    (q.under || "") +
    (q.loose || [])
      .map((v, i) =>
        v ? g(-24.8 + i * 8.4 + v[0], -26 + v[1], v[2], 1, bit(-3.2, -4)) : "",
      )
      .join("") +
    SHAPE[kind](MAP[kind], b, h, m);
  const put = (i, [x, rad]) =>
    w[i]
      ? wheel(x, -(R || rad) + u, R || rad, q.spin || 0, q.tyre)
      : q.stubs === false
        ? ""
        : r(x - 4, -rad - 2.5, 8, 4, C.ink);
  return (
    (q.sink || q.lean ? g(0, q.sink || 0, q.lean || 0, 1, body) : body) +
    put(0, a) +
    put(1, z) +
    (kind == "trike" ? MAP.trike.l("1802 660 1830 728", 2.2, C.metal) : "") +
    (q.over || "")
  );
};
const car = (q) => vehicle("rally", q),
  bus = (q) => vehicle("bus", q),
  monster = (q) => vehicle("monster", q),
  trike = (q) => vehicle("trike", q),
  soapbox = (q) => vehicle("soapbox", q),
  paper = (q) => vehicle("paper", q),
  buggy = (q) => vehicle("buggy", q);
const block = () => "";
const cloud = (x, y, s, c, c2) =>
  g(
    x,
    y,
    0,
    s,
    p(
      "-34 0 -36 -8 -30 -16 -20 -17 -16 -27 -4 -33 8 -29 13 -20 24 -21 32 -14 34 -5 31 0",
      c,
    ) + (c2 ? p("-34 0 -36 -8 -20 -7 -8 -10 4 -6 18 -9 34 -5 31 0", c2) : ""),
  );
const spruce = (x, y, h, c, c2) =>
  g(
    x,
    y,
    0,
    h / 50,
    r(-2, -8, 4, 10, C.woodDark) +
      p(
        "0 -50 9 -34 5 -34 13 -20 7 -20 17 -5 -17 -5 -7 -20 -13 -20 -5 -34 -9 -34",
        c,
      ) +
      (c2 ? p("0 -50 -9 -34 -5 -34 -13 -20 -7 -20 -17 -5 -2 -5", c2) : ""),
  );
// A checked beam between two posts.
const finish = (x, y, w, h, k = 8) => {
  const s = w / k;
  let t =
    r(x - 2.5, y, 3.5, h, C.ink) +
    r(x + w - 1, y, 3.5, h, C.ink) +
    r(x - 3, y - 1, w + 6, s * 2 + 2, C.stone);
  for (let i = 0; i < k; i++)
    for (let j = 0; j < 2; j++)
      if ((i + j) % 2) t += r(x + i * s, y + j * s, s, s, C.ink);
  return t;
};
const rand = (s) => () => (s = (s * 16807 + 7) % 2147483647) / 2147483647;
const eyes = (x, y, s = 1, dx = 1, dy = 0) =>
  o(x - 6 * s, y, 5 * s, C.stone) +
  o(x + 6 * s, y, 5 * s, C.stone) +
  o(x - 6 * s + dx * 2.2 * s, y + dy * 2.2 * s, 2.5 * s, C.ink) +
  o(x + 6 * s + dx * 2.2 * s, y + dy * 2.2 * s, 2.5 * s, C.ink);
// A piece of road: pale on top, held by a stack of stone that goes down.
const piece = (a, b, y, t = ["#7A5068", "#5E3E5C", "#4A3152"], h = 60) => {
  const w = b - a;
  return (
    p([a + 4, y + 4, b - 4, y + 4, b - 7, y + 15, a + 6, y + 15], t[0]) +
    p([a + 7, y + 14, b - 5, y + 14, b - 8, y + 27, a + 9, y + 27], t[1]) +
    p([a + 6, y + 26, b - 8, y + 26, b - 6, y + h, a + 4, y + h], t[2]) +
    r(a, y, w, 5, "#FBF1E2") +
    r(a, y + 3.6, w, 1.6, "#C8B4A6")
  );
};
const K = {
  C,
  n,
  p,
  d,
  l,
  r,
  o,
  e,
  g,
  poly,
  nut,
  wheel,
  block,
  bit,
  car,
  bus,
  monster,
  trike,
  soapbox,
  paper,
  buggy,
  vehicle,
  on,
  SHAPE,
  GLASS,
  cloud,
  spruce,
  finish,
  rand,
  eyes,
  piece,
};
if (typeof module != "undefined") module.exports = K;
