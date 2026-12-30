// The back of a plate: a sticker from the place, with the month punched out, and the ticket from the track under a piece of tape.
// Gives two pictures: the ink (what was put on it) and the clean metal, where they have fallen off a plate that was found before they were saved.
const DIRT = {
  canyon: "#A34E38",
  desert: "#D2A05C",
  forest: "#4C3B28",
  peaks: "#EEF3F6",
  sea: "#E4E6DC",
  roofs: "#37323E",
};
const MONTHS = [
  "January",
  "February",
  "March",
  "April",
  "May",
  "June",
  "July",
  "August",
  "September",
  "October",
  "November",
  "December",
];
// Where they sit, in the units of the plate. KEY is the code on the ticket, which starts the same run: x, y, width and height from the middle of the ticket.
const STICKER = { x: 31, y: 70, r: 21, a: -0.12 },
  TICKET = { x: 153.5, y: 70, w: 72, h: 42, a: 0.045 },
  KEY = { x: -31.5, y: 1, w: 64, h: 16.5 };
// A run is eight tracks. After that there is no last one.
const onTrack = (n, word) => (n > 8 ? `${word} ${n}` : `${word} ${n} of 8`);
const backWords = (a, place, f, lost) => {
  const P = word1(place);
  if (lost || !f || !f.date)
    return {
      none: true,
      said: `${a.name}. ${word1(a.degree)}. Found before the place and the day were saved.`,
    };
  return {
    when: f.date,
    run: f.run,
    said: `Found in ${P}, on ${onTrack(f.track, "track")}, ${f.date}. Run ${f.run.split("").join(" ")}.`,
  };
};
const backOf = async (a, place, f, k, draw, lost) => {
  const mk = () => {
    const c = document.createElement("canvas");
    c.width = 200 * k;
    c.height = 100 * k;
    const x = c.getContext("2d");
    x.scale(k, k);
    x.lineJoin = x.lineCap = "round";
    x.textBaseline = "alphabetic";
    return [c, x];
  };
  const [ink, x] = mk(),
    [clean, y] = mk(),
    W = backWords(a, place, f, lost),
    INK = "#17101F",
    DEEP = "#2C2440",
    seed = LIST.indexOf(a);
  y.fillStyle = "#000";
  y.fillRect(0, 0, 200, 100);
  const S = STICKER,
    T = TICKET,
    t = new Path2D(),
    w = T.w / 2,
    h = T.h / 2;
  t.moveTo(-w, -h);
  t.lineTo(w, -h);
  t.lineTo(w, h);
  t.lineTo(-w, h);
  const teeth = 10;
  for (let i = 0; i < teeth; i++)
    t.lineTo(-w + (i % 2 ? 0 : 2), h - ((i + 0.5) * T.h) / teeth);
  t.closePath();
  const tape = () => {
    x.save();
    x.translate(w - 3, -h + 1);
    x.rotate(0.7);
    x.fillStyle = "rgba(247,239,214,.66)";
    x.beginPath();
    x.moveTo(-13, -4.5);
    for (let i = 0; i <= 6; i++) x.lineTo(13 + (i % 2 ? 1 : 0), -4.5 + i * 1.5);
    for (let i = 6; i >= 0; i--)
      x.lineTo(-13 - (i % 2 ? 1 : 0), -4.5 + i * 1.5);
    x.fill();
    x.restore();
  };
  if (W.none) {
    y.save();
    y.filter = `blur(${0.7 * k}px)`;
    y.fillStyle = "#fff";
    y.beginPath();
    y.arc(S.x, S.y, S.r, 0, 7);
    y.fill();
    y.translate(T.x, T.y);
    y.rotate(T.a);
    y.fill(t);
    y.restore();
    // What is left: the tape, with the corner of the ticket still under it.
    x.save();
    x.translate(T.x, T.y);
    x.rotate(T.a);
    x.fillStyle = "#F2D59C";
    x.beginPath();
    x.moveTo(w, -h);
    x.lineTo(w - 19, -h);
    [
      [-16, 2.5],
      [-15.5, 5],
      [-11, 6.5],
      [-10, 10],
      [-5, 11],
      [-3, 15],
      [0, 16.5],
    ].forEach((q) => x.lineTo(w + q[0], -h + q[1]));
    x.closePath();
    x.fill();
    tape();
    x.restore();
  } else {
    const L = LAND(place, seed + 1, {}),
      im = await draw(
        `<defs><clipPath id="k"><circle cx="100" cy="45" r="41"/></clipPath><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${L.pair[0]}"/><stop offset="1" stop-color="${L.pair[1]}"/></linearGradient></defs><g clip-path="url(#k)"><rect x="-16" y="-16" width="232" height="134" fill="url(#g)"/>${L.far + L.mid + L.front}</g>`,
        k,
      ),
      q = S.r / 31;
    x.save();
    x.translate(S.x, S.y);
    x.rotate(S.a);
    x.scale(q, q);
    x.fillStyle = "#F7EFE2";
    x.beginPath();
    x.arc(0, 0, 31, 0, 7);
    x.fill();
    x.save();
    x.scale(0.53, 0.53);
    x.drawImage(im, -116, -61, 232, 134);
    x.restore();
    x.strokeStyle = x.fillStyle = DEEP;
    x.lineWidth = 1.2;
    x.beginPath();
    x.arc(0, 0, 21.7, 0, 7);
    x.stroke();
    x.beginPath();
    x.arc(0, 0, 30, 0, 7);
    x.lineWidth = 0.8;
    x.stroke();
    const mo = MONTHS.findIndex((m) => W.when.includes(m));
    x.textAlign = "center";
    x.font = "700 6.200px Instrument";
    for (let i = 0; i < 12; i++) {
      x.save();
      x.rotate((i * Math.PI) / 6);
      if (i != mo) x.fillText(i + 1, 0, -23.5);
      x.restore();
    }
    let s = 12.5;
    do {
      x.font = `${s}px Dela`;
      s -= 0.5;
    } while (x.measureText(word1(place)).width > 39);
    x.lineWidth = 4;
    x.strokeText(word1(place), 0, 14);
    x.fillStyle = "#F7EFE2";
    x.fillText(word1(place), 0, 14);
    x.rotate((mo * Math.PI) / 6);
    x.globalCompositeOperation = "destination-out";
    x.beginPath();
    x.arc(0, -25.7, 3.7, 0, 7);
    x.fill();
    x.restore();
    x.save();
    x.textAlign = "left";
    x.translate(T.x, T.y);
    x.rotate(T.a);
    x.fillStyle = "#F2D59C";
    x.fill(t);
    x.fillStyle = INK;
    x.font = "8.400px Dela";
    x.fillText(onTrack(f.track, "Track"), -w + 5, -h + 10.5);
    x.font = "700 6.600px Instrument";
    x.fillText(W.when, -w + 5, -h + 18.8);
    // The code is a button: raised, with the arrow the game has on what starts again.
    const K0 = KEY;
    x.fillStyle = "#B98F4E";
    x.beginPath();
    x.roundRect(K0.x, K0.y + 1.8, K0.w, K0.h, 5);
    x.fill();
    x.fillStyle = DEEP;
    x.beginPath();
    x.roundRect(K0.x, K0.y, K0.w, K0.h, 5);
    x.fill();
    x.fillStyle = x.strokeStyle = "#F3E7D6";
    let z = 9.5;
    x.letterSpacing = ".6px";
    do {
      x.font = `700 ${z}px Instrument`;
      z -= 0.2;
    } while (x.measureText(W.run).width > K0.w - 23);
    x.fillText(W.run, K0.x + 5, K0.y + K0.h / 2 + 3.3);
    x.letterSpacing = "0px";
    const ax = K0.x + K0.w - 10,
      ay = K0.y + K0.h / 2;
    x.lineWidth = 1.6;
    x.beginPath();
    x.arc(ax, ay, 4, -0.2, Math.PI * 1.62);
    x.stroke();
    x.beginPath();
    x.moveTo(ax + 0.6, ay - 7);
    x.lineTo(ax + 0.6, ay - 1);
    x.lineTo(ax + 5.2, ay - 4.2);
    x.fill();
    tape();
    x.restore();
  }
  return { ink, clean, W };
};
