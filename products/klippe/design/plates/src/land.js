// The landscape of the nine kinds of plate and one for each stretch of road. In three depths: far, mid and front.
if (typeof require != "undefined" && typeof module != "undefined")
  var K = require("./kit.js");
const LAND = (() => {
  const { C, p, d, l, r, o, e, g, cloud, spruce, rand, piece, wheel } = K;
  const X0 = -16,
    X1 = 216,
    B = 118;
  // The sky of a painted plate: above, and at the edge of the land. `ink` is the colour of the word on it.
  const skies = {
    sea: ["#5FA9B5", "#CFE6D8"],
    day: ["#86BECD", "#CFE3DC"],
    morning: ["#E7C08B", "#F6E2C0"],
    evening: ["#EBA68C", "#F8D9BD"],
    night: ["#23224A", "#4A4478"],
    storm: ["#A3B1BD", "#D5D9D6"],
    dust: ["#E2B277", "#F3DAB0"],
    snow: ["#B9CBDA", "#E9EEF0"],
    green: ["#9FC3A6", "#DCE6C4"],
    workshop: ["#D9A98F", "#F0CDB2"],
  };
  const steps = (R, y, lo, hi, c, w = [14, 34]) => {
    let x = X0,
      q = `M${X0} ${B}`;
    while (x < X1) {
      const h = y - lo - R() * (hi - lo),
        x2 = x + w[0] + R() * (w[1] - w[0]);
      q += ` L${x} ${K.n(h)} L${K.n(x2)} ${K.n(h)}`;
      x = x2;
    }
    return d(q + ` L${X1} ${B}Z`, c);
  };
  const wall = (x, w, y, cs, flip) => {
    let t = "",
      h = [11, 8, 14, 16, 40],
      yy = y;
    cs.concat(cs[cs.length - 1]).forEach((c, i) => {
      const j = [0, 3, -2, 4, 1][i] * (flip ? -1 : 1);
      t += r(x + j - (flip ? 0 : 12), yy, w + 12, h[i] + 0.6, c);
      yy += h[i];
    });
    return t;
  };
  const deep = (y, c) => r(X0, y, X1 - X0, B - y, c);
  const f = {
    canyon(R) {
      return {
        sky: "day",
        ground: 57,
        deep: "#33233F",
        far:
          steps(R, 58, 8, 26, "#D9998A") +
          steps(R, 60, 2, 13, "#C77E70", [20, 40]),
        mid:
          wall(-16, 40 - 8 * R(), -6 + 8 * R(), [
            "#DC8C72",
            "#C06556",
            "#A34F55",
            "#7E3F56",
          ]) +
          wall(
            168 + 8 * R(),
            60,
            4 + 10 * R(),
            ["#DC8C72", "#C06556", "#A34F55", "#7E3F56"],
            1,
          ),
        front:
          p(
            "-16 56 30 56 33 59 88 59 92 57 150 57 154 59.500 216 59.500 216 118 -16 118",
            "#7E3F56",
          ) +
          p(
            "-16 56 30 56 33 59 88 59 92 57 150 57 154 59.500 216 59.500 216 62 -16 62",
            "#E2A083",
          ) +
          p("-16 68 60 69 120 67.500 216 69.500 216 118 -16 118", "#522D4A") +
          deep(82, "#38243F"),
      };
    },
    desert(R) {
      return {
        sky: "dust",
        ground: 57,
        deep: "#4A2A2A",
        far: d(
          "M-16 50 Q20 30 62 44 Q96 53 128 40 Q168 24 216 44 V118 H-16Z",
          "#E0A062",
        ),
        mid:
          d(
            "M-16 58 Q30 46 74 54 Q130 62 160 50 Q190 42 216 48 V118 H-16Z",
            "#C97A42",
          ) + d("M160 50 Q190 42 216 48 V60 Q186 50 160 50Z", "#E3A060"),
        front:
          d("M-16 62 Q40 52 96 57 Q150 62 216 54 V118 H-16Z", "#8E4E30") +
          d(
            "M-16 62 Q40 52 96 57 Q150 62 216 54 V58 Q150 66 96 61 Q40 57 -16 68Z",
            "#DE8E52",
          ) +
          d("M-16 76 Q60 66 120 72 Q170 77 216 70 V118 H-16Z", "#66372C") +
          d("M-16 90 Q80 82 216 88 V118 H-16Z", "#4A2A2A"),
      };
    },
    forest(R) {
      let a = "",
        b = "";
      for (let x = -10; x < 214; x += 13 + R() * 8)
        a += spruce(x, 60, 30 + R() * 20, "#7E9E77", "#8FAE84");
      for (const x of [-6, 14, 30, 172, 190, 206]) {
        const w = 6 + R() * 4;
        b += r(x, -14, w, 80, "#5E4338") + r(x, -14, w * 0.35, 80, "#7C5A44");
      }
      return {
        sky: "green",
        ground: 57,
        deep: "#23362F",
        far: a,
        mid: b,
        front:
          d(
            "M-16 58 Q10 53 40 57 T100 57 T160 57 T216 56 V118 H-16Z",
            "#4F7044",
          ) +
          d("M-16 62 Q30 58 70 63 T150 62 T216 62 V118 H-16Z", "#37543B") +
          deep(74, "#2B4334") +
          deep(86, "#23362F"),
      };
    },
    peaks(R) {
      const m = (x, y, w, c, s) =>
        p([x, y, x + w, y + w * 1.25, x - w, y + w * 1.25], c) +
        p(
          [
            x,
            y,
            x + w * 0.3,
            y + w * 0.375,
            x + w * 0.1,
            y + w * 0.33,
            x - 0.04 * w,
            y + w * 0.46,
            x - w * 0.16,
            y + w * 0.3,
            x - w * 0.28,
            y + w * 0.35,
          ],
          s,
        ) +
        p(
          [
            x,
            y,
            x + w,
            y + w * 1.25,
            x + w * 0.1,
            y + w * 1.25,
            x + w * 0.12,
            y + w * 0.5,
          ],
          "#00000018",
        );
      return {
        sky: "snow",
        ground: 57,
        deep: "#2A3650",
        far:
          m(34 + R() * 10, 22, 34, "#8EA3B8", "#EDF2F4") +
          m(98, 34, 24, "#9DB0C2", "#EDF2F4") +
          m(150 + R() * 12, 16, 38, "#8EA3B8", "#EDF2F4"),
        mid:
          m(4, 26, 30, "#64798F", "#DCE6EC") +
          m(196, 30, 30, "#64798F", "#DCE6EC"),
        front:
          p(
            "-16 60 14 55 40 59 66 56 100 58 140 55 170 59 216 54 216 118 -16 118",
            "#D3DEE6",
          ) +
          p(
            "-16 63 20 61 50 64 90 62 130 63.500 180 61 216 63 216 118 -16 118",
            "#54687F",
          ) +
          p("-16 74 60 71 130 75 216 71 216 118 -16 118", "#3B4C66") +
          deep(86, "#2A3650"),
      };
    },
    sea(R) {
      return {
        sky: "sea",
        ground: 57,
        deep: "#173247",
        far:
          r(X0, 48, 232, 70, "#5F93A8") +
          p("150 49 154 44 170 42 182 45 188 49", "#6E5A82") +
          p("163 43 164.500 20 169.500 20 171 43", C.stone) +
          r(163.7, 28, 6.8, 5, C.red) +
          r(163.3, 37, 7.5, 4, C.red) +
          p("163.500 20 167 15 170.500 20", C.red),
        mid:
          r(X0, 52, 232, 70, "#3D708A") +
          p("-16 54 -6 46 10 47 18 54", "#5E4A6C"),
        front:
          deep(57, "#2C5B74") +
          deep(66, "#214860") +
          deep(80, "#1B3B52") +
          l("M12 61.500 H46 M150 62.500 H192 M70 64 H92", 1.2, "#7FB2C2"),
      };
    },
    roofs(R) {
      let a = "",
        b = "";
      for (let x = -14, i = 0; x < 210; i++) {
        const w = 16 + R() * 12,
          h = 16 + R() * 16;
        a +=
          p(
            [
              x,
              60,
              x,
              60 - h,
              x + w / 2,
              60 - h - 10,
              x + w,
              60 - h,
              x + w,
              60,
            ],
            ["#A58296", "#B08A8E", "#97788F"][i % 3],
          ) +
          [0, 1]
            .map((k) =>
              r(
                x + w * (0.25 + 0.35 * k),
                60 - h + 3,
                3,
                5,
                R() > 0.4 ? "#F6CF82" : "#5C4A6C",
              ),
            )
            .join("");
        x += w;
      }
      b =
        r(20, -2, 18, 64, "#8C5562") +
        p("17 -1 29 -26 41 -1", "#5E3A54") +
        o(29, 9, 6.5, C.stone) +
        l("M29 9 V5 M29 9 L32 11", 1.3, C.ink);
      return {
        sky: "evening",
        ground: 57,
        deep: "#3A2238",
        far: a,
        mid: b,
        front: (() => {
          let t = r(X0, 56, 232, 62, "#9A4450") + r(X0, 55, 232, 4, "#D07A66");
          for (let j = 0; j < 5; j++)
            for (let i = -2; i < 22; i++)
              t += d(
                `M${i * 11 + (j % 2) * 5.5} ${59 + j * 8} h10 v5 l-5 3 l-5 -3Z`,
                ["#8A3E4C", "#74374A", "#5E2E44", "#4A2840", "#3A2238"][j],
              );
          return (
            r(X0, 56, 232, 62, "#4A2840") +
            t.replace(/^<rect[^>]*>/, "") +
            deep(90, "#3A2238")
          );
        })(),
      };
    },
    weather(R) {
      return {
        sky: "storm",
        ground: 57,
        deep: "#2C2F48",
        far:
          cloud(26, 30, 1.15, "#8794A6", "#76849A") +
          cloud(178, 24, 1.2, "#8794A6", "#76849A") +
          cloud(102, 14, 1, "#96A3B2", "#8794A6"),
        mid: d("M-16 54 Q30 40 70 50 T150 48 T216 50 V118 H-16Z", "#7D8AA0"),
        front:
          piece(-20, 220, 57, ["#5E6684", "#474D6C", "#363A56"]) +
          deep(84, "#2C2F48"),
      };
    },
    workshop(R) {
      const t = "#7A4E5A";
      return {
        sky: "workshop",
        ground: 57,
        deep: "#33233F",
        // Tools on their nails.
        far:
          g(
            20,
            16,
            8,
            1,
            r(-2, 0, 4, 30, t),
            p("-9 -4 7 -4 11 0 7 4 -9 4", t),
          ) +
          g(
            38,
            14,
            -4,
            1,
            d("M-2 8 h4 v24 h-4Z", t),
            d("M-6 0 l3 -5 v6 l3 2 l3 -2 v-6 l3 5 l-3 8 h-6Z", t),
          ) +
          g(
            166,
            14,
            5,
            1,
            p("-2 0 2 0 2 14 -2 14", t),
            p("-1 14 1 14 1 34 -1 34", t),
          ) +
          g(182, 18, -6, 1, p("-9 0 9 0 6 26 -6 26", t), r(-3, -9, 6, 9, t)),
        mid: r(X0, 46, 232, 3, "#8C5C60"),
        front:
          r(X0, 56, 232, 8, "#C49A6C") +
          r(X0, 56, 232, 2, "#E0BB8C") +
          l("M30 60 H90 M120 61.500 H176", 0.8, "#A67C52") +
          r(X0, 64, 232, 60, "#5A3A4C") +
          r(X0, 64, 232, 3, "#7C5240") +
          deep(78, "#442C46") +
          deep(90, "#33233F"),
      };
    },
    road(R) {
      let a = "";
      for (const [x, y, w] of [
        [-6 + R() * 10, 40, 34],
        [46 + R() * 10, 46, 24],
        [124 + R() * 12, 44, 26],
        [166 + R() * 10, 36, 40],
      ])
        a +=
          r(x + 3, y, w - 6, 40, "#B07A86") +
          r(x + 5, y + 8, w - 9, 40, "#9C6A7E") +
          r(x, y, w, 2.6, "#F0DCCB");
      return {
        sky: ["day", "morning", "evening", "green"][Math.floor(R() * 4)],
        ground: 57,
        deep: "#2C2440",
        far: a,
        mid: "",
        front: null,
      };
    },
    klippe(R) {
      return {
        sky: "evening",
        ground: 57,
        deep: "#2C2440",
        // The six places of a run, one after the other.
        far:
          p("-16 60 -16 34 6 34 8 42 18 42 20 60", "#B8656A") +
          p("-16 41 7 41 8 46 -16 46", "#CC8272") +
          d("M14 60 Q34 34 58 60Z", "#D68A52") +
          spruce(62, 60, 30, "#5F8464") +
          spruce(74, 60, 24, "#5F8464") +
          p("86 60 106 28 126 60", "#7D93AA") +
          p("106 28 112.500 38.500 108 37 104 41 100 38", "#F0F2F2") +
          p("140 60 141.500 34 146.500 34 148 60", "#E9DACB") +
          r(141.2, 40, 5.7, 6, C.red) +
          r(140.5, 52, 7.2, 5, C.red) +
          p("140 34 144 29 148 34", C.red) +
          p("158 60 158 40 168 30 178 40 178 60", "#96586A") +
          p("180 60 180 26 187 12 194 26 194 60", "#7E4A64") +
          p("192 60 192 44 204 36 216 44 216 60", "#96586A") +
          r(163, 44, 3.5, 5, "#F6CF82") +
          r(170, 44, 3.5, 5, "#F6CF82"),
        mid: "",
        front: null,
      };
    },
  };
  const hues = {
    canyon: ["#A8606A", "#7E4660", "#5A3655"],
    road: ["#9A5C72", "#6E4664", "#4E3556"],
    klippe: ["#A9637A", "#7A4C6A", "#553A5A"],
    sea: ["#6E5A82", "#574A70", "#40385C"],
    peaks: ["#64788E", "#4C5F78", "#3A4A64"],
    desert: ["#A5683F", "#7A4A3A", "#5C3A38"],
    forest: ["#7A5A44", "#5E4438", "#47342F"],
    roofs: ["#8C5562", "#6E4152", "#52304A"],
  };
  const deeps = {
    canyon: "#33233F",
    desert: "#4A2A2A",
    forest: "#23362F",
    peaks: "#2A3650",
    sea: "#173247",
    roofs: "#3A2238",
  };
  // `gaps` are the pieces of road, each from and to, and how much lower it is.
  const land = (place, seed, q = {}) => {
    const R = rand(seed * 7919 + 13),
      L = f[place](R);
    if (q.bare) L.far = L.mid = "";
    if (q.pieces || L.front == null) {
      const h = hues[place] || hues.road;
      L.front =
        deep(66, L.deep) +
        (q.pieces || [[-20, 220]])
          .map(([a, b, dy = 0]) => piece(a, b, 57 + dy, h))
          .join("") +
        `<rect x="-16" y="70" width="232" height="50" fill="url(#dk${place})"/><defs><linearGradient id="dk${place}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${L.deep}" stop-opacity="0"/><stop offset=".35" stop-color="${L.deep}" stop-opacity=".85"/><stop offset="1" stop-color="${L.deep}"/></linearGradient></defs>`;
    }
    if (
      q.pieces &&
      "canyon forest peaks roofs".includes(place) &&
      q.clear !== false
    )
      L.mid = L.mid;
    if (place == "klippe" || place == "road")
      L.far = `<g opacity="${place == "road" ? 0.85 : 0.7}">${L.far}</g>`;
    if (q.sky) L.sky = q.sky;
    L.pair = skies[L.sky];
    L.night = L.sky == "night";
    return L;
  };
  land.tones = (place) => ({
    h: hues[place] || hues.road,
    deep: deeps[place] || "#2C2440",
    place,
  });
  return land;
})();
if (typeof module != "undefined") module.exports = LAND;
