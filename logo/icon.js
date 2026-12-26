// The Murloot icon: he looks through big binoculars; both clear lenses show an eye, magnified.
const P = require("./paint.js"), O = require("./optics.js"), { N, mix, smooth, clamp, hex, fbm } = P;
const S = .86, OX = 40, OY = 120, src = P.cutout(), murloc = P.resize(src, N, N, [-OX / S, -OY / S, N / S, N / S]), out = P.image();
const RC = [478, 590], RR = 362;
P.over(out, P.fill(P.disc(...RC, RR - 4), (x, y) => P.ramp(["#0d0a22", "#1a1a44", "#2b3f7c", "#5b86b8"].map(hex), clamp(1.05 - Math.hypot(x - 420, y - 500) / 400) + fbm(x / 70, y / 40) * .1)));
const rg = P.ring(...RC, RR, 23), rim = P.ink(P.goldLayer(rg, { lift: .1 }), 3);
P.tint(out, P.blur(P.shift(rg.a, 8, 14), 10), hex("#0a0814"), .8, "multiply");
P.over(out, rim);
P.tint(out, P.blur(P.shift(P.channel(murloc, 3), 10, 16), 12), hex("#0a0610"), .7, "multiply");
P.over(out, P.ink(murloc, 2.6));
P.over(out, rim, P.field((x, y) => smooth(RC[1] + 190, RC[1] + 215, y)));

const C = [596, 446], m = P.turn(-.1, .36, -.2), SEP = 131, RL = 108, ZL = 96;
const one = O.tube([[-150, 74], [-118, 78], [-100, 62], [-62, 66], [-40, 92], [40, 98], [84, 125], [128, 128]], RL, ZL);
const local = (x, y, z) => P.apply(m, x - C[0], y - C[1], z);
const solid = (x, y, z) => {
  const p = local(x, y, z); let d = one(Math.abs(p[0]) - SEP, p[1], p[2]);
  const bx = Math.abs(p[0]) - 60, by = Math.abs(p[1]) - 26, bz = Math.abs(p[2] + 2) - 36; // bridge
  d = P.smin(d, Math.hypot(Math.max(0, bx), Math.max(0, by), Math.max(0, bz)) + Math.min(0, Math.max(bx, by, bz)) - 10, 16);
  const w = Math.hypot(p[0], p[1] + 30), a = Math.atan2(p[1] + 30, p[0]); // focus wheel
  return Math.min(d, P.smax(w - 38 - 2.5 * Math.cos(a * 18), Math.abs(p[2] - 62) - 24, 7) * .7);
};
const eye = { x: 497, y: 438, r: 118 }; // his near eye on the 1024 px mascot; the far one is too thin in profile, so both lenses use it
const magnified = (u, v) => {
  const X = eye.x + u * eye.r * .98, Y = eye.y + v * eye.r * .98, i = (Math.round(Y) * N + Math.round(X)) * 4;
  return [src.d[i], src.d[i + 1], src.d[i + 2], smooth(1.02, .93, Math.hypot(u, v))];
};
const g = P.march(solid, [330, 170, 1010, 760], 330, -330, .8);
const bino = P.shade(g, O.paint({
  local, bands: p => Math.hypot(p[0], p[1] + 30) < 44 && p[2] > 34 ? [[34, 90]] : [[88, 200], [-112, -92], [-46, -30]],
  glass: p => { const side = p[0] < 0 ? -1 : 1, u = (p[0] - side * SEP) / RL, v = p[1] / RL; return p[2] < ZL + 4 && p[2] > ZL - 8 && Math.hypot(u, v) < 1 ? [u, v, side] : null; },
  lens: ([u, v, side]) => O.glassColor(O.CLEAR, u, v, magnified),
}));
P.tint(out, P.mul(P.blur(P.shift(g.a, 4, 30), 14), P.channel(murloc, 3)), hex("#2a1420"), .8, "multiply");
P.over(out, P.ink(bino, 3.2));
P.save("icon.png", out, [37, 117, 880, 880]);
