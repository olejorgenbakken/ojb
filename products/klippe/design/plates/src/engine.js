// Draws plates. One per canvas: makePlates(canvas). `list` has the 79, with the words, the degree and the place.
const PLACES = ["canyon", "desert", "forest", "peaks", "sea", "roofs"];
const HEROES = { ...HERO1, ...HERO2, ...HERO3 };
const DEGREES = ["common", "uncommon", "rare", "legendary"];
const word1 = (s) => s[0].toUpperCase() + s.slice(1);
const svg = (body, k) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="-16 -16 232 134" width="${232 * k}" height="${134 * k}">${body}</svg>`;
// The hero is always the same. The landscape is the one it was found in.
const layersOf = (key, place) => {
  const lost = place == "none",
    ps = placesOf(key),
    at = !lost && ps.includes(place) ? place : ps[0],
    q = HEROES[key],
    i = LIST.findIndex((a) => a.key == key),
    T = LAND.tones(lost ? "none" : at),
    f = (v) => (typeof v == "function" ? v(T) : v || "");
  const h = {
    ...q,
    at,
    sky: ps.length == 1 || q.weather ? q.sky : null,
    ...(lost
      ? { bare: 1, sky: "morning", pieces: q.pieces || [[-20, 220]] }
      : {}),
    lost,
  };
  const L = LAND(lost ? "road" : at, h.seed || i + 1, h);
  return {
    h,
    L,
    far: L.far,
    mid: L.mid + f(h.back),
    front: L.front,
    hero: f(h.hero) + f(h.over),
  };
};
const picture = (body, k) =>
  new Promise((ok, no) => {
    const im = new Image();
    im.onload = () => ok(im);
    im.onerror = () => no(new Error("svg " + body.slice(0, 80)));
    im.src =
      "data:image/svg+xml;charset=utf-8," + encodeURIComponent(svg(body, k));
  });
const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);
function makePlates(canvas) {
  const gl = canvas.getContext("webgl2", {
    alpha: true,
    premultipliedAlpha: true,
    antialias: true,
    preserveDrawingBuffer: true,
  });
  const sh = (t, s) => {
    const x = gl.createShader(t);
    gl.shaderSource(x, s);
    gl.compileShader(x);
    if (!gl.getShaderParameter(x, gl.COMPILE_STATUS))
      throw Error(gl.getShaderInfoLog(x));
    return x;
  };
  const pr = gl.createProgram();
  gl.attachShader(pr, sh(gl.VERTEX_SHADER, VERT));
  gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, FRAG));
  gl.linkProgram(pr);
  gl.useProgram(pr);
  const b = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, b);
  gl.bufferData(
    gl.ARRAY_BUFFER,
    new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]),
    gl.STATIC_DRAW,
  );
  const at = gl.getAttribLocation(pr, "q");
  gl.enableVertexAttribArray(at);
  gl.vertexAttribPointer(at, 2, gl.FLOAT, false, 0, 0);
  const U = {};
  const u = (n) => U[n] || (U[n] = gl.getUniformLocation(pr, n));
  const f = (n, ...v) => gl["uniform" + v.length + "f"](u(n), ...v);
  gl.enable(gl.BLEND);
  gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
  const tex = (src) => {
    const t = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, t);
    gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, src);
    gl.generateMipmap(gl.TEXTURE_2D);
    for (const [a, v] of [
      [gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR],
      [gl.TEXTURE_MAG_FILTER, gl.LINEAR],
      [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE],
      [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE],
    ])
      gl.texParameteri(gl.TEXTURE_2D, a, v);
    return t;
  };
  const cv = (w, h) => {
    const c = document.createElement("canvas");
    c.width = w;
    c.height = h;
    return c;
  };
  const words = (a, place, k, state, blind) => {
    const c = cv(200 * k, 70 * k),
      x = c.getContext("2d", { willReadFrequently: true });
    x.scale(k, k);
    x.textAlign = "center";
    x.textBaseline = "alphabetic";
    x.lineJoin = "round";
    const name = a.name,
      F = "Dela",
      size = 25;
    const layer = (fn) => {
      const d = cv(c.width, c.height),
        y = d.getContext("2d");
      y.scale(k, k);
      y.textAlign = "center";
      y.lineJoin = "round";
      y.fillStyle = y.strokeStyle = "#fff";
      fn(y, d);
      return d.getContext("2d").getImageData(0, 0, d.width, d.height).data;
    };
    const say = (y) => {
      y.font = `${size}px ${F}`;
      y.letterSpacing = name.length < 6 ? "1.500px" : ".4px";
      y.fillText(name, 100, 21.5);
    };
    const crisp = layer((y) => {
      if (!blind) say(y);
      y.letterSpacing = "0px";
      if (blind > 1) return;
      y.font = `8.800px ${F}`;
      y.fillText(place, 100, 63);
    });
    const soft = layer((y, d) => {
      y.filter = `blur(${0.55 * k}px)`;
      if (!blind) say(y);
    });
    const line = layer((y) => {
      if (blind) return;
      say(y);
      y.lineWidth = 4.4;
      y.strokeText(name, 100, 21.5);
    });
    const out = x.createImageData(c.width, c.height),
      o = out.data;
    for (let i = 0; i < o.length; i += 4) {
      o[i] = soft[i + 3];
      o[i + 1] = crisp[i + 3];
      o[i + 2] = line[i + 3];
      o[i + 3] = 255;
    }
    x.putImageData(out, 0, 0);
    const m = cv(1, 1).getContext("2d");
    m.font = `8.800px ${F}`;
    return { c, tab: place ? m.measureText(place).width / 2 + 8 : -12 };
  };
  const store = {};
  const load = async (
    key,
    {
      k = 6,
      place,
      state = 0,
      blind = 0,
      found = {
        date: "14 January 2027",
        run: "K7M2QX",
        track: 5,
        jump: 41,
        parts: 4,
        weather: "clear",
        hour: "day",
      },
    } = {},
  ) => {
    const id = key + k + state + place;
    if (store[id]) return store[id];
    const a = LIST.find((q) => q.key == key),
      y = layersOf(key, place),
      wd = words(
        a,
        y.h.lost || state == 2 ? "" : word1(y.h.at),
        k * 1.2,
        state,
        blind,
      );
    const im = await Promise.all(
      [y.far, y.mid, y.front, y.hero].map((s) => picture(s, k)),
    );
    const T = im.map((i) => {
      const c = cv(232 * k, 134 * k);
      c.getContext("2d").drawImage(i, 0, 0, c.width, c.height);
      return tex(c);
    });
    const bk = await backOf(
      a,
      y.h.at,
      found,
      state ? 1 : k * 1.2,
      picture,
      y.h.lost,
    );
    return (store[id] = {
      a,
      y,
      T: [...T, tex(wd.c), tex(bk.ink), tex(bk.clean)],
      tab: wd.tab,
      said: bk.W.said,
      key: !bk.W.none,
      ink: bk.ink,
      dirt: y.h.lost ? "#6E6470" : DIRT[y.h.at],
      rain: +(!!found && ["rain", "storm", "snow"].includes(found.weather)),
    });
  };
  const free = (q) => {
    q.T.forEach((t) => gl.deleteTexture(t));
    for (const i in store) if (store[i] == q) delete store[i];
  };
  const clear = (w, h) => {
    if (canvas.width != w || canvas.height != h) {
      canvas.width = w;
      canvas.height = h;
    }
    gl.viewport(0, 0, w, h);
    gl.clearColor(0, 0, 0, 0);
    gl.clear(gl.COLOR_BUFFER_BIT);
  };
  // x, y and w in points of the canvas: where the middle is and how wide it is. yaw and pitch in radians.
  const draw = (
    q,
    {
      x,
      y,
      w,
      yaw = 0,
      pitch = 0,
      roll = 0,
      lift = 0,
      tilt = [0, 0],
      way = 0,
      state = 0,
      night = 0,
      open = 1,
      holo = 0,
      run = -1,
      ink = "#2C2440",
      thick = 0,
      shadow = 0,
      soft = open,
      drop = 10,
      turn = 0,
      press = 0,
    },
  ) => {
    const W = canvas.width,
      H = canvas.height,
      cy = Math.cos(yaw),
      sy = Math.sin(yaw),
      cx = Math.cos(pitch),
      sx = Math.sin(pitch),
      cz = Math.cos(roll),
      sz = Math.sin(roll),
      D = 5.2;
    const mat = (z0) => {
      // columns
      const R = [
        [cy * cz + sy * sx * sz, cx * sz, -sy * cz + cy * sx * sz],
        [-cy * sz + sy * sx * cz, cx * cz, sy * sz + cy * sx * cz],
        [sy * cx, -sx, cy * cx],
      ];
      const s = w / 2,
        ox = x - W / 2,
        oy = H / 2 - y;
      const col = (v, o) => {
        const px = v[0] * s,
          py = v[1] * s,
          pz = v[2];
        return [
          (px * 2) / W - (((ox * 2) / W) * pz) / D,
          (py * 2) / H - (((oy * 2) / H) * pz) / D,
          0,
          -pz / D,
        ];
      };
      const a = col(R[0]),
        b = col(R[1]),
        t = R[2].map((v) => v * z0);
      const tr = [
        ((t[0] * s + ox * (1 - t[2] / D)) * 2) / W,
        ((t[1] * s + oy * (1 - t[2] / D)) * 2) / H,
        0,
        1 - t[2] / D,
      ];
      a[0] = ((R[0][0] * s - (ox * R[0][2]) / D) * 2) / W;
      a[1] = ((R[0][1] * s - (oy * R[0][2]) / D) * 2) / H;
      b[0] = ((R[1][0] * s - (ox * R[1][2]) / D) * 2) / W;
      b[1] = ((R[1][1] * s - (oy * R[1][2]) / D) * 2) / H;
      return [...a, ...b, 0, 0, 1, 0, ...tr];
    };
    const { L, h } = q.y;
    const deg = DEGREES.indexOf(q.a.degree);
    ["uFar", "uMid", "uFront", "uHero", "uText", "uBack", "uClean"].forEach(
      (n, i) => {
        gl.activeTexture(gl.TEXTURE0 + i);
        gl.bindTexture(gl.TEXTURE_2D, q.T[i]);
        gl.uniform1i(u(n), i);
      },
    );
    f("uTilt", ...tilt);
    f("uDirt", ...rgb(q.dirt));
    f("uRain", q.rain);
    f("uPress", press);
    f("uKeyTurn", TICKET.a);
    f(
      "uKey",
      TICKET.x + KEY.x + KEY.w / 2 - (KEY.y + KEY.h / 2) * TICKET.a,
      TICKET.y + KEY.y + KEY.h / 2 + (KEY.x + KEY.w / 2) * TICKET.a,
      KEY.w,
      KEY.h,
    );
    f("uDegree", deg);
    f("uWay", way);
    f("uNight", night);
    f("uOpen", open);
    f("uHolo", holo);
    f("uRun", run);
    f("uTab", q.tab);
    f("uSky0", ...rgb(L.pair[0]));
    f("uSky1", ...rgb(L.pair[1]));
    f("uDeep", ...rgb(L.deep));
    f("uInk", ...rgb(ink));
    f("uSun", ...(h.sun || [100, 40]));
    f("uPlace", PLACES.indexOf(h.at));
    f("uSeed", (LIST.indexOf(q.a) * 0.37) % 1);
    const go = (z, st) => {
      f("uState", st);
      gl.uniformMatrix4fv(u("M"), false, mat(z));
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
    };
    f("uTurn", turn);
    if (shadow && state != 2) {
      const m = mat(0);
      m[12] += 0;
      m[13] -= ((drop / 50) * w) / H;
      f("uOpen", soft);
      f("uState", 5);
      gl.uniformMatrix4fv(u("M"), false, m);
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
      f("uOpen", open);
    }
    if (state == 1) f("uOpen", 0);
    const back = cy * cx < 0;
    if (thick)
      for (let i = 0; i <= thick; i++)
        go((i / thick - 0.5) * 0.05 * (back ? -1 : 1), state == 2 ? 4.2 : 4);
    if (back) {
      f("uTilt", -tilt[0], tilt[1]);
      const M0 = mat(-0.026);
      f("uState", 3);
      /* seen from behind: turned round, so that words can be read */ for (
        let i = 0;
        i < 4;
        i++
      )
        M0[i] = -M0[i];
      gl.uniformMatrix4fv(u("M"), false, M0);
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
    } else go(thick ? 0.026 : 0, state);
  };
  return { gl, load, free, clear, draw };
}
