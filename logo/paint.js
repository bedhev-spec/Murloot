// Painter for the icon: image IO, filters, a small ray marcher and the gold paint.
// Colours are 0..1 sRGB floats, images are straight-alpha RGBA, y points down, z points at the viewer.
const fs = require("fs"), zlib = require("zlib"), path = require("path");

// The murloc comes from WhoWho: MascotMain.tga beside this file.
const MEDIA = __dirname;
const N = 1024; // working size
const clamp = (v, a = 0, b = 1) => (v < a ? a : v > b ? b : v);
const mix = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
const mix3 = (a, b, t) => [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)];
const hex = s => [1, 3, 5].map(i => parseInt(s.slice(i, i + 2), 16) / 255);
const norm = v => { const l = Math.hypot(v[0], v[1], v[2]) || 1; return [v[0] / l, v[1] / l, v[2] / l]; };
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

const image = (w = N, h = w) => ({ w, h, d: new Float32Array(w * h * 4) });
const plane = (w = N, h = w) => ({ w, h, d: new Float32Array(w * h) });

function readTGA(name) {
  const b = fs.readFileSync(path.join(MEDIA, name)), w = b.readUInt16LE(12), h = b.readUInt16LE(14);
  if (b[2] !== 2 || b[16] !== 32) throw new Error(name + ": expected an uncompressed 32-bit TGA");
  const im = image(w, h), top = b[17] & 32, o = 18 + b[0];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const s = o + ((top ? y : h - 1 - y) * w + x) * 4, t = (y * w + x) * 4;
    im.d[t] = b[s + 2] / 255; im.d[t + 1] = b[s + 1] / 255; im.d[t + 2] = b[s] / 255; im.d[t + 3] = b[s + 3] / 255;
  }
  return im;
}

function writePNG(file, im) {
  const { w, h, d } = im, raw = Buffer.alloc(h * (w * 4 + 1));
  for (let y = 0; y < h; y++) for (let i = 0; i < w * 4; i++) raw[y * (w * 4 + 1) + 1 + i] = Math.round(clamp(d[y * w * 4 + i]) * 255);
  const chunk = (type, data) => {
    const body = Buffer.concat([Buffer.from(type), data]), out = Buffer.alloc(body.length + 8);
    out.writeUInt32BE(data.length); body.copy(out, 4); out.writeUInt32BE(zlib.crc32(body), body.length + 4); return out;
  };
  const head = Buffer.alloc(13); head.writeUInt32BE(w); head.writeUInt32BE(h, 4); head.set([8, 6, 0, 0, 0], 8);
  fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", zlib.deflateSync(raw, { level: 9 })), chunk("IEND", Buffer.alloc(0))]));
}

// Lanczos-3 resampling in premultiplied alpha; maps the source box (sx, sy, sw, sh) to w x h.
function resize(im, w, h, box = [0, 0, im.w, im.h]) {
  const lz = x => { x = Math.abs(x); if (x < 1e-6) return 1; if (x >= 3) return 0; const p = Math.PI * x; return 3 * Math.sin(p) * Math.sin(p / 3) / (p * p); };
  const weights = (n, o, s, max) => Array.from({ length: n }, (_, i) => {
    const r = s / n, k = Math.max(1, r), c = o + (i + .5) * r - .5, out = []; let sum = 0;
    for (let j = Math.ceil(c - 3 * k); j <= c + 3 * k; j++) { const v = lz((j - c) / k); if (v) { out.push([j, v]); sum += v; } }
    return out.map(([j, v]) => [j < 0 || j >= max ? -1 : j, v / sum]);
  });
  const wx = weights(w, box[0], box[2], im.w), wy = weights(h, box[1], box[3], im.h);
  const t = new Float32Array(w * im.h * 4), out = image(w, h);
  for (let y = 0; y < im.h; y++) for (let x = 0; x < w; x++) for (const [j, v] of wx[x]) {
    if (j < 0) continue; const s = (y * im.w + j) * 4, o = (y * w + x) * 4, a = im.d[s + 3] * v;
    t[o] += im.d[s] * a; t[o + 1] += im.d[s + 1] * a; t[o + 2] += im.d[s + 2] * a; t[o + 3] += a;
  }
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const o = (y * w + x) * 4;
    for (const [j, v] of wy[y]) { if (j < 0) continue; const s = (j * w + x) * 4; for (let c = 0; c < 4; c++) out.d[o + c] += t[s + c] * v; }
    const a = out.d[o + 3]; if (a > 1e-4) for (let c = 0; c < 3; c++) out.d[o + c] = clamp(out.d[o + c] / a); out.d[o + 3] = clamp(a);
  }
  return out;
}

function blur(p, sigma) {
  if (sigma <= 0) return p;
  const { w, h } = p, r = Math.ceil(sigma * 3), k = []; let s = 0;
  for (let i = -r; i <= r; i++) { const v = Math.exp(-i * i / (2 * sigma * sigma)); k.push(v); s += v; }
  const t = new Float32Array(w * h), out = plane(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { let v = 0; for (let i = -r; i <= r; i++) v += p.d[y * w + clamp(x + i, 0, w - 1)] * k[i + r]; t[y * w + x] = v / s; }
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { let v = 0; for (let i = -r; i <= r; i++) v += t[clamp(y + i, 0, h - 1) * w + x] * k[i + r]; out.d[y * w + x] = v / s; }
  return out;
}
const channel = (im, c) => { const p = plane(im.w, im.h); for (let i = 0; i < p.d.length; i++) p.d[i] = im.d[i * 4 + c]; return p; };
const luma = im => { const p = plane(im.w, im.h); for (let i = 0; i < p.d.length; i++) p.d[i] = .3 * im.d[i * 4] + .59 * im.d[i * 4 + 1] + .11 * im.d[i * 4 + 2]; return p; };
const field = f => { const p = plane(); for (let y = 0, i = 0; y < N; y++) for (let x = 0; x < N; x++, i++) p.d[i] = f(x, y, i); return p; };

// Coherence-enhancing shock filter: gives the enlarged 256 px art brush edges instead of a blur.
function crisp(im, steps = 11, amount = .72) {
  const { w, h } = im, src = Float32Array.from(im.d); let cur = Float32Array.from(im.d);
  for (let n = 0; n < steps; n++) {
    const L = blur(luma({ w, h, d: cur }), 1.6), xx = plane(w, h), xy = plane(w, h), yy = plane(w, h);
    for (let y = 1; y < h - 1; y++) for (let x = 1; x < w - 1; x++) {
      const i = y * w + x, gx = L.d[i + 1] - L.d[i - 1], gy = L.d[i + w] - L.d[i - w]; xx.d[i] = gx * gx; xy.d[i] = gx * gy; yy.d[i] = gy * gy;
    }
    const A = blur(xx, 3), B = blur(xy, 3), C = blur(yy, 3), next = Float32Array.from(cur);
    for (let y = 1; y < h - 1; y++) for (let x = 1; x < w - 1; x++) {
      const i = y * w + x, a = .5 * Math.atan2(2 * B.d[i], A.d[i] - C.d[i]), c = Math.cos(a), s = Math.sin(a);
      const lxx = L.d[i + 1] - 2 * L.d[i] + L.d[i - 1], lyy = L.d[i + w] - 2 * L.d[i] + L.d[i - w], lxy = (L.d[i + w + 1] - L.d[i + w - 1] - L.d[i - w + 1] + L.d[i - w - 1]) / 4;
      const v = c * c * lxx + 2 * c * s * lxy + s * s * lyy, sg = clamp(v * 900, -1, 1);
      if (!sg) continue;
      for (let k = 0; k < 4; k++) {
        const j = i * 4 + k, q = cur[j], l = cur[j - 4] - q, r = cur[j + 4] - q, u = cur[j - w * 4] - q, d = cur[j + w * 4] - q;
        const m = sg < 0 ? Math.hypot(Math.max(l, r, 0), Math.max(u, d, 0)) : Math.hypot(Math.min(l, r, 0), Math.min(u, d, 0));
        next[j] = q - .35 * sg * m;
      }
    }
    cur = next;
  }
  const out = image(w, h); for (let i = 0; i < cur.length; i++) out.d[i] = clamp(mix(src[i], cur[i], amount)); return out;
}

const mascot = () => crisp(resize(readTGA("MascotMain.tga"), N, N));

// The murloc alone, traced by hand: no ring, no dark disc behind him.
function cutout(im = mascot()) {
  const body = shape([[626, 126, 1], [631, 146], [633, 169], [632, 190], [628, 215], [627, 246], [631, 269, 1], [641, 272], [660, 280, 1], [660, 267], [663, 254], [672, 239], [687, 228], [706, 221], [725, 219], [732, 223, 1], [724, 230], [711, 238],
    [701, 250], [695, 269], [697, 285], [701, 299, 1], [714, 307], [729, 317, 1], [733, 312], [739, 299], [754, 290], [772, 288], [790, 294], [808, 308], [823, 330], [839, 345], [853, 368], [862, 395], [865, 423], [864, 448], [875, 458], [883, 473], [884, 491], [875, 508],
    [862, 524], [855, 541, 1], [876, 558], [891, 575], [893, 583, 1], [880, 579], [863, 576], [845, 585], [837, 602], [841, 623], [849, 646, 1], [835, 638], [817, 631], [798, 633, 1], [786, 655], [772, 690], [751, 728], [730, 744], [700, 749], [670, 746], [651, 746, 1],
    [646, 765], [645, 782], [655, 795], [667, 815], [675, 840], [677, 857, 1], [630, 881], [560, 901], [485, 910], [400, 895], [335, 873], [275, 830], [226, 785], [187, 741, 1], [205, 726], [242, 708], [260, 691], [279, 677, 1], [281, 690], [290, 710, 1],
    [284, 676], [277, 658], [260, 648], [240, 645], [215, 648], [190, 660], [172, 675, 1], [174, 663], [183, 645], [194, 634], [210, 616], [214, 604], [211, 591], [201, 575], [181, 564], [158, 561], [135, 566], [122, 572, 1], [128, 562], [144, 538], [170, 518], [201, 505], [235, 497], [262, 493], [280, 488, 1],
    [275, 478], [265, 464], [251, 454], [231, 452], [212, 455], [194, 466], [175, 485], [159, 497, 1], [161, 484], [168, 461], [168, 441], [160, 423], [146, 408], [130, 397], [112, 389, 1], [98, 393, 1], [60, 440, 1], [-20, 440, 1], [-20, -20, 1], [660, -20, 1], [660, 60, 1]], .9);
  const holes = [shape([[554, 173, 1], [568, 179], [583, 192], [591, 215], [592, 241, 1], [579, 227], [568, 204]], .9), shape([[494, 92, 1], [506, 110], [516, 118], [523, 121, 1], [526, 112], [524, 92, 1]], .9)];
  const out = image(); out.d.set(im.d);
  for (let i = 0; i < body.d.length; i++) out.d[i * 4 + 3] *= body.d[i] * (1 - holes[0].d[i]) * (1 - holes[1].d[i]);
  return out;
}

// Smooth value noise, about -1..1.
const hash = (x, y, z) => { let n = Math.imul(x, 374761393) ^ Math.imul(y, 668265263) ^ Math.imul(z, 1274126177); n = Math.imul(n ^ (n >>> 13), 1274126177); return ((n ^ (n >>> 16)) >>> 0) / 2147483648 - 1; };
function noise(x, y, z = 0) {
  const X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z), f = t => t * t * (3 - 2 * t), u = f(x - X), v = f(y - Y), w = f(z - Z);
  const e = (k) => mix(mix(hash(X, Y, Z + k), hash(X + 1, Y, Z + k), u), mix(hash(X, Y + 1, Z + k), hash(X + 1, Y + 1, Z + k), u), v);
  return mix(e(0), e(1), w);
}
const fbm = (x, y, z = 0) => noise(x, y, z) * .55 + noise(x * 2.1 + 7, y * 2.1, z * 2.1) * .3 + noise(x * 4.3, y * 4.3 + 3, z * 4.3) * .15;

// Closed Catmull-Rom outline to a soft mask. pts: [x, y, ...]; a point given as [x, y, 1] is a sharp corner.
function shape(pts, soft = 1.2) {
  const n = pts.length, poly = [];
  for (let i = 0; i < n; i++) {
    const p1 = pts[i], p2 = pts[(i + 1) % n], p0 = p1[2] ? p1 : pts[(i + n - 1) % n], p3 = p2[2] ? p2 : pts[(i + 2) % n];
    for (let k = 0; k < 12; k++) {
      const t = k / 12, q = c => .5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t * t * t);
      poly.push([q(0), q(1)]);
    }
  }
  const p = plane();
  for (let y = 0; y < N; y++) {
    const xs = []; for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) { const a = poly[i], b = poly[j]; if ((a[1] > y) !== (b[1] > y)) xs.push(a[0] + (y - a[1]) * (b[0] - a[0]) / (b[1] - a[1])); }
    xs.sort((a, b) => a - b);
    for (let k = 0; k + 1 < xs.length; k += 2) for (let x = Math.max(0, Math.ceil(xs[k])); x <= Math.min(N - 1, xs[k + 1]); x++) p.d[y * N + x] = 1;
  }
  return blur(p, soft);
}

// Straight-alpha "over"; mask scales the top layer.
function over(base, top, mask, opacity = 1) {
  for (let i = 0; i < base.d.length / 4; i++) {
    const a = top.d[i * 4 + 3] * (mask ? mask.d[i] : 1) * opacity; if (a <= 0) continue;
    const o = i * 4, b = base.d[o + 3], t = a + b * (1 - a);
    for (let c = 0; c < 3; c++) base.d[o + c] = (top.d[o + c] * a + base.d[o + c] * b * (1 - a)) / t; base.d[o + 3] = t;
  }
  return base;
}
// Paint a colour through a mask on what is already there (alpha kept). mode: normal, multiply, screen.
function tint(base, mask, color, opacity = 1, mode = "normal") {
  for (let i = 0; i < mask.d.length; i++) {
    const a = clamp(mask.d[i] * opacity); if (a <= 0) continue;
    for (let c = 0; c < 3; c++) { const b = base.d[i * 4 + c], v = mode === "multiply" ? b * color[c] : mode === "screen" ? 1 - (1 - b) * (1 - color[c]) : color[c]; base.d[i * 4 + c] = mix(b, v, a); }
  }
  return base;
}
const mul = (a, b) => { const p = plane(a.w, a.h); for (let i = 0; i < p.d.length; i++) p.d[i] = a.d[i] * b.d[i]; return p; };
const map = (a, f) => { const p = plane(a.w, a.h); for (let i = 0; i < p.d.length; i++) p.d[i] = f(a.d[i], i); return p; };
const shift = (a, dx, dy) => { const p = plane(a.w, a.h); for (let y = 0; y < a.h; y++) for (let x = 0; x < a.w; x++) { const X = x - dx, Y = y - dy; if (X >= 0 && Y >= 0 && X < a.w && Y < a.h) p.d[y * a.w + x] = a.d[Y * a.w + X]; } return p; };

// Orthographic ray march of sdf(x, y, z) in pixels. Returns depth, normal, occlusion and light reach per pixel.
const LIGHT = norm([-.5, -.68, .62]);
function march(sdf, [x0, y0, x1, y1], near, far, eps = .6) {
  const g = { z: plane().d.fill(-1e9), n: new Float32Array(N * N * 3), ao: plane().d, sh: plane().d, box: [x0, y0, x1, y1], a: plane() };
  for (let y = Math.max(0, y0); y < Math.min(N, y1); y++) for (let x = Math.max(0, x0); x < Math.min(N, x1); x++) {
    let z = near, hit = false;
    for (let s = 0; s < 160 && z > far; s++) { const d = sdf(x, y, z); if (d < .25) { hit = true; break; } z -= d * .85; }
    if (!hit) continue;
    const i = y * N + x, e = eps, n = norm([sdf(x + e, y, z) - sdf(x - e, y, z), sdf(x, y + e, z) - sdf(x, y - e, z), sdf(x, y, z + e) - sdf(x, y, z - e)]);
    let ao = 0; for (const r of [6, 14, 30, 55]) ao += Math.max(0, r - sdf(x + n[0] * r, y + n[1] * r, z + n[2] * r)) / r;
    let sh = 1, t = 5; for (let s = 0; s < 40 && t < 420; s++) { const d = sdf(x + n[0] * 2 + LIGHT[0] * t, y + n[1] * 2 + LIGHT[1] * t, z + n[2] * 2 + LIGHT[2] * t); sh = Math.min(sh, clamp(.5 + 7 * d / t)); if (sh <= .01) break; t += Math.max(3, d); }
    g.z[i] = z; g.n.set(n, i * 3); g.ao[i] = clamp(1 - ao * .42); g.sh[i] = sh; g.a.d[i] = 1;
  }
  return g;
}

const ramp = (stops, t) => { t = clamp(t) * (stops.length - 1); const i = Math.min(stops.length - 2, Math.floor(t)); return mix3(stops[i], stops[i + 1], t - i); };
const GOLD = ["#2c1204", "#713b08", "#b9750f", "#ebab21", "#ffd243", "#ffec90", "#fffce6"].map(hex);

// Painted gold: broad light, a metal reflection of a warm sky over dark ground, brushed mottling, dark contour.
// sheen: [cx, cy, size] lays one soft diagonal streak over a flat face, so that it does not read as paper.
function gold(n, x, y, z, ao, sh, { lift = 0, ink = 1, sheen = null } = {}) {
  const diff = Math.max(0, dot(n, LIGHT)), k = 2 * n[2], r = [k * n[0], k * n[1], k * n[2] - 1];
  const sky = smooth(-.5, .9, -r[1] * .8 - r[0] * .45), s = Math.max(0, dot(r, LIGHT));
  let t = .1 + lift + diff * .36 * mix(.35, 1, sh) + sky * .2 * mix(.6, 1, sh) + (Math.pow(s, 40) * .42 + Math.pow(s, 9) * .14) * sh;
  if (sheen) { const q = ((x - sheen[0]) * .62 + (y - sheen[1]) * .78) / sheen[2]; t += (Math.exp(-((q + .42) ** 2) / .03) * .2 + Math.exp(-((q + .02) ** 2) / .005) * .11 - smooth(.1, 1, q) * .15) * smooth(.75, .95, n[2]) * sh; }
  t = t * mix(.3, 1, ao) + fbm(x / 34, y / 34, z / 34) * .035 + fbm(x / 6, y / 11, z / 7) * .014;
  t *= mix(1, smooth(0, .42, n[2]), .55 * ink);
  const c = ramp(GOLD, t), bounce = clamp(n[1] * .8 + .1) * .1 * ao; // warm light from below
  return [clamp(c[0] + bounce), clamp(c[1] + bounce * .45), clamp(c[2] + bounce * .1)];
}

// Colour a march result; paint(i, x, y, z, n, ao, sh) returns rgb.
function shade(g, paint) {
  const im = image(), [x0, y0, x1, y1] = g.box;
  for (let y = Math.max(0, y0); y < Math.min(N, y1); y++) for (let x = Math.max(0, x0); x < Math.min(N, x1); x++) {
    const i = y * N + x; if (!g.a.d[i]) continue;
    const c = paint(i, x, y, g.z[i], [g.n[i * 3], g.n[i * 3 + 1], g.n[i * 3 + 2]], g.ao[i], g.sh[i]);
    im.d[i * 4] = c[0]; im.d[i * 4 + 1] = c[1]; im.d[i * 4 + 2] = c[2]; im.d[i * 4 + 3] = 1;
  }
  return im;
}

// Dark painted contour around a layer's alpha.
function ink(im, width = 3.2, color = "#2a1208", strength = .9) {
  const a = channel(im, 3), wide = blur(a, width), out = image(), c = hex(color);
  for (let i = 0; i < a.d.length; i++) { out.d.set(c, i * 4); out.d[i * 4 + 3] = clamp(smooth(.04, .42, wide.d[i]) * strength); }
  return over(out, im);
}

// SDF parts
const smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * .25; };
const smax = (a, b, k) => -smin(-a, -b, k);
const capsule = (p, a, b, ra, rb = ra) => { const ab = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], ap = [p[0] - a[0], p[1] - a[1], p[2] - a[2]], t = clamp(dot(ap, ab) / dot(ab, ab)); return Math.hypot(ap[0] - ab[0] * t, ap[1] - ab[1] * t, ap[2] - ab[2] * t) - mix(ra, rb, t); };
const ellipsoid = (x, y, z, a, b, c) => { const k = Math.hypot(x / a, y / b, z / c), m = Math.hypot(x / (a * a), y / (b * b), z / (c * c)); return m < 1e-9 ? -Math.min(a, b, c) : k * (k - 1) / m; };
// Rotation matrix rows from angles (about x, then y, then z); apply(m, v) takes world to local.
function turn(ax, ay, az) {
  const [a, b, c, d, e, f] = [Math.cos(ax), Math.sin(ax), Math.cos(ay), Math.sin(ay), Math.cos(az), Math.sin(az)];
  return [[c * e, c * f, -d], [b * d * e - a * f, b * d * f + a * e, b * c], [a * d * e + b * f, a * d * f - b * e, a * c]];
}
const apply = (m, x, y, z) => [m[0][0] * x + m[0][1] * y + m[0][2] * z, m[1][0] * x + m[1][1] * y + m[1][2] * z, m[2][0] * x + m[2][1] * y + m[2][2] * z];

// A struck coin in its own frame (face towards +z): rounded rim, sunk field, reeded edge, a wheat ear in relief.
function coin(R, H, { reeds = 64, crop = [0, 1], dents = 0, pits = [] } = {}) {
  const u = R / 100;
  return (x, y, z) => {
    const r = Math.hypot(x, y); if (r > R + 30 || Math.abs(z) > H + 30) return Math.hypot(Math.max(0, r - R), Math.max(0, Math.abs(z) - H)) - 1;
    const a = Math.atan2(y, x), side = r - R + (reeds ? (.5 + .5 * Math.cos(a * reeds)) * 1.7 * u * smooth(H, H * .7, Math.abs(z)) : 0);
    let top = H - 7 * u * smooth(84 * u, 79 * u, r) + (dents ? fbm(x / 30 / u, y / 30 / u, z > 0 ? 1 : 9) * dents * u : 0);
    if (z > 0) for (const [px, py, pr] of pits) { const q = Math.hypot(x - px, y - py) / pr; if (q < 3) top += pr * (.16 * Math.exp(-((q - 1.25) ** 2) * 6) - .5 * Math.exp(-q * q * 2.2)); }
    if (crop && z > 0 && r < 80 * u) { // crop: how far down the ear sits, and its scale
      const X = x / u / crop[1], Y = (y / u - crop[0]) / crop[1], m = Math.abs(X); let e = Math.max(Math.abs(X) - 2.6, Math.abs(Y - 24) - 38);
      const grain = (cx, cy, rot, l, w) => { const c = Math.cos(rot), s = Math.sin(rot), dx = m - cx, dy = Y - cy; return (Math.hypot((dx * c + dy * s) / w, (-dx * s + dy * c) / l) - 1) * w; };
      e = Math.min(e, grain(0, -52, 0, 16, 7.5)); for (const cy of [-30, -8, 14]) e = Math.min(e, grain(13, cy, .55, 16, 8));
      e = Math.min(e, grain(20, 44, 1.05, 20, 5));
      top += 6.5 * u * smooth(3, -4.5, e);
    }
    return smax(side, Math.abs(z) - top, 7 * u) * .8;
  };
}

// Gold ring as a solid: two beads with a groove between them, like the rim of a coin.
function ring(cx, cy, R, W) {
  return march((x, y, z) => {
    const dx = x - cx, dy = y - cy, r = Math.hypot(dx, dy) - R;
    let d = Math.hypot(Math.max(0, Math.abs(r) - W + 8), Math.max(0, Math.abs(z) - 9)) - 8;
    d = smin(d, Math.hypot(r - W + 9, z - 13) - 9, 6); d = smin(d, Math.hypot(r + W - 7, z - 11) - 7, 6);
    return d * .9;
  }, [cx - R - W - 6, cy - R - W - 6, cx + R + W + 6, cy + R + W + 6].map(Math.round), 40, -30);
}
const goldLayer = (g, opt) => shade(g, (i, x, y, z, n, ao, sh) => gold(n, x, y, z, ao, sh, opt));
const disc = (cx, cy, r, soft = 1.5) => blur(field((x, y) => clamp(r - Math.hypot(x - cx, y - cy) + .5)), soft);
const fill = (mask, color) => { const im = image(), f = typeof color === "function" ? color : () => color; for (let y = 0, i = 0; y < N; y++) for (let x = 0; x < N; x++, i++) if (mask.d[i] > 0) { im.d.set(f(x, y, i), i * 4); im.d[i * 4 + 3] = mask.d[i]; } return im; };

// Ivory tooth from a left and right root to a tip, bowed a little.
function fang([ax, ay], [bx, by], [tx, ty]) {
  const m = shape([[ax, ay, 1], [(ax + bx) / 2, Math.min(ay, by) - 4], [bx, by, 1], [mix(bx, tx, .55) + (bx - ax) * .07, mix(by, ty, .5)], [tx, ty, 1], [mix(ax, tx, .5) - (bx - ax) * .1, mix(ay, ty, .5)]], .8);
  return ink(fill(m, (x, y) => {
    const v = clamp((y - (ay + by) / 2) / (ty - (ay + by) / 2)), l = mix(ax, tx, v), r = mix(bx, tx, v), u = clamp((x - l) / Math.max(4, r - l));
    const t = smooth(1.05, .1, u) * .75 + .25 * v + fbm(x / 14, y / 20) * .12 - smooth(.3, 0, v) * .4;
    return ramp(["#8a6040", "#dfbd90", "#fcefd2", "#fffdf4"].map(hex), t);
  }), 2.4, "#2a0d08", .95);
}

// box: the square of the canvas to keep, so that each logo sits centred and fills its frame.
function save(name, im, box = [0, 0, N, N]) { writePNG(path.join(__dirname, name), resize(im, 512, 512, box)); }

module.exports = { N, clamp, mix, smooth, mix3, hex, norm, dot, image, plane, readTGA, writePNG, resize, blur, channel, luma, field, crisp, mascot, cutout, noise, fbm, shape, over, tint, mul, map, shift, LIGHT, march, gold, ramp, GOLD, shade, ink, smin, smax, capsule, ellipsoid, turn, apply, coin, ring, goldLayer, disc, fill, fang, save };
