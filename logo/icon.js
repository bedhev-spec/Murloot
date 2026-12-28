// The Murloot icon: he looks through big binoculars; both clear lenses show an eye, magnified.
const P = require("./paint.js"), O = require("./optics.js"), { src, murloc, binoculars, shadow } = require("./figure.js"), { N, smooth, clamp, hex, fbm } = P;
const out = P.image();
const RC = [478, 590], RR = 362;
P.over(out, P.fill(P.disc(...RC, RR - 4), (x, y) => P.ramp(["#0d0a22", "#1a1a44", "#2b3f7c", "#5b86b8"].map(hex), clamp(1.05 - Math.hypot(x - 420, y - 500) / 400) + fbm(x / 70, y / 40) * .1)));
const rg = P.ring(...RC, RR, 23), rim = P.ink(P.goldLayer(rg, { lift: .1 }), 3);
P.tint(out, P.blur(P.shift(rg.a, 8, 14), 10), hex("#0a0814"), .8, "multiply");
P.over(out, rim);
P.tint(out, P.blur(P.shift(P.channel(murloc, 3), 10, 16), 12), hex("#0a0610"), .7, "multiply");
P.over(out, P.ink(murloc, 2.6));
P.over(out, rim, P.field((x, y) => smooth(RC[1] + 190, RC[1] + 215, y)));

const eye = { x: 497, y: 438, r: 118 }; // his near eye on the 1024 px mascot; the far one is too thin in profile, so both lenses use it
const magnified = (u, v) => {
  const X = eye.x + u * eye.r * .98, Y = eye.y + v * eye.r * .98, i = (Math.round(Y) * N + Math.round(X)) * 4;
  return [src.d[i], src.d[i + 1], src.d[i + 2], smooth(1.02, .93, Math.hypot(u, v))];
};
const bino = binoculars(([u, v]) => O.glassColor(O.CLEAR, u, v, magnified));
shadow(out);
P.over(out, P.ink(bino, 3.2));
P.save("icon.png", out, [37, 117, 880, 880]);
