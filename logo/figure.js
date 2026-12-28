// The murloc and his big binoculars, for the logo (icon.js) and the minimap picture (minimap.js).
const P = require("./paint.js"), O = require("./optics.js"), { N } = P;
const S = .86, OX = 40, OY = 120, src = P.cutout(), murloc = P.resize(src, N, N, [-OX / S, -OY / S, N / S, N / S]);

const MIDDLE = [596, 446], m = P.turn(-.1, .36, -.2), SEP = 131, RL = 108, ZL = 96;
const one = O.tube([[-150, 74], [-118, 78], [-100, 62], [-62, 66], [-40, 92], [40, 98], [84, 125], [128, 128]], RL, ZL);
const local = (x, y, z) => P.apply(m, x - MIDDLE[0], y - MIDDLE[1], z);
const solid = (x, y, z) => {
  const p = local(x, y, z); let d = one(Math.abs(p[0]) - SEP, p[1], p[2]);
  const bx = Math.abs(p[0]) - 60, by = Math.abs(p[1]) - 26, bz = Math.abs(p[2] + 2) - 36; // bridge
  d = P.smin(d, Math.hypot(Math.max(0, bx), Math.max(0, by), Math.max(0, bz)) + Math.min(0, Math.max(bx, by, bz)) - 10, 16);
  const w = Math.hypot(p[0], p[1] + 30), a = Math.atan2(p[1] + 30, p[0]); // focus wheel
  return Math.min(d, P.smax(w - 38 - 2.5 * Math.cos(a * 18), Math.abs(p[2] - 62) - 24, 7) * .7);
};
const g = P.march(solid, [330, 170, 1010, 760], 330, -330, .8);

// lens gives the color of the glass at [u, v], -1..1 on each lens.
const binoculars = lens => P.shade(g, O.paint({
  local, bands: p => Math.hypot(p[0], p[1] + 30) < 44 && p[2] > 34 ? [[34, 90]] : [[88, 200], [-112, -92], [-46, -30]],
  glass: p => { const side = p[0] < 0 ? -1 : 1, u = (p[0] - side * SEP) / RL, v = p[1] / RL; return p[2] < ZL + 4 && p[2] > ZL - 8 && Math.hypot(u, v) < 1 ? [u, v] : null; },
  lens,
}));
// The shadow of the binoculars on the murloc in im.
const shadow = im => P.tint(im, P.mul(P.blur(P.shift(g.a, 4, 30), 14), P.channel(murloc, 3)), P.hex("#2a1420"), .8, "multiply");
module.exports = { src, murloc, MIDDLE, binoculars, shadow };
