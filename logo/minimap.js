// The minimap picture: a murloc looks out of an open treasure chest, one big object that is clear at 30 px.
const P = require("./paint.js"), { N, mix, clamp, hex, fbm } = P;
const C = 512, R = 404, HW = 330; // middle and radius of the ring, half width of the chest
const src = P.cutout(), out = P.image();
const ramp = (list, t) => P.ramp(list.map(hex), t);

// The blue ground in its gold ring
P.over(out, P.fill(P.disc(C, C, R - 4), (x, y) => ramp(["#0c2a78", "#1a4fbe", "#3f86ee", "#86bdff"], clamp(1.02 - Math.hypot(x - 440, y - 420) / 560))));
const ring = P.ring(C, C, R, 40), rim = P.ink(P.goldLayer(ring, { lift: .16 }), 5);
P.tint(out, P.mul(P.blur(P.shift(ring.a, 8, 14), 12), P.disc(C, C, R)), hex("#0a0814"), .6, "multiply");
P.over(out, rim);

// The dark inside of the chest and the murloc in it; both eyes are the near eye of the mascot
P.over(out, P.fill(P.shape([[C - 312, 360, 1], [C + 312, 360, 1], [C + 312, 660, 1], [C - 312, 660, 1]], 2), hex("#140a1c")));
const face = P.shape([[220, 660, 1], [228, 470], [330, 380], [512, 420], [694, 380], [796, 470], [804, 660, 1]], 2);
P.over(out, P.ink(P.fill(face, (x, y) => ramp(["#1c5a58", "#3f9c8c", "#8fd6b4"], clamp(1.25 - (y - 400) / 210))), 5));
const eye = (u, v) => {
  const X = 497 + u * 116, Y = 438 + v * 116, i = (Math.round(Y) * N + Math.round(X)) * 4;
  return [src.d[i], src.d[i + 1], src.d[i + 2]];
};
for (const cx of [372, 652]) P.over(out, P.ink(P.fill(P.disc(cx, 502, 128), (x, y) => eye((x - cx) / 128 * .95, (y - 502) / 128 * .95)), 5));

// The chest: wooden planks between gold bands
const box = (x, y, z, bx, by, bz, r) => { const q = [Math.abs(x) - bx + r, Math.abs(y) - by + r, Math.abs(z) - bz + r]; return Math.hypot(...q.map(v => Math.max(0, v))) + Math.min(0, Math.max(...q)) - r; };
const inBand = x => Math.abs(x) > 262;
const body = (x, y, z) => { const X = x - C, b = inBand(X) || y < 640 ? 10 : 0; return Math.min(box(X, y - 740, z, HW + b - Math.max(0, y - 740) * .16, 142 + b * .5, 120 + b, 26), box(X, y - 690, z - 130, 62, 74, 26, 16)); };
const lid = (x, y, z) => { const X = x - C, b = inBand(X) || y > 306 ? 10 : 0, r = Math.hypot((y - 360) * .95, z) - 226 - b; return P.smax(P.smax(r, Math.abs(X) - HW - b, 26), y - 352, 14); };
const paint = band => (i, x, y, z, n, ao, sh) => {
  if (band(x - C, y, z)) return P.gold(n, x, y, z, ao, sh, { lift: .22 });
  const plank = Math.abs(((y + 1000) % 74) - 37) > 32 ? .55 : 1, t = (.3 + Math.max(0, P.dot(n, P.LIGHT)) * .62 * mix(.5, 1, sh)) * mix(.5, 1, ao) * plank + fbm(x / 90, y / 9) * .05;
  return ramp(["#200a04", "#4e200c", "#80401a", "#b06a30", "#dca060"], t);
};
const front = P.march(body, [90, 570, 934, 920], 190, -160), top = P.march(lid, [90, 90, 934, 380], 260, -40);
P.tint(out, P.mul(P.blur(P.shift(top.a, 0, 34), 14), P.field((x, y) => y > 320 && y < 640 ? 1 : 0)), hex("#1a0a18"), .75, "multiply");
P.over(out, P.ink(P.shade(top, paint((X, y) => inBand(X) || y > 300)), 6));
P.over(out, P.ink(P.shade(front, paint((X, y, z) => inBand(X) || y < 636 || (Math.abs(X) < 66 && y < 768 && z > 120))), 6));
P.over(out, P.fill(P.shape([[494, 676], [512, 660], [530, 676], [524, 694], [532, 730, 1], [492, 730, 1], [500, 694]], 2), hex("#2a0e04"))); // keyhole
P.save("minimap.png", out);
