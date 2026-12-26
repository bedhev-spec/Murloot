// Binoculars for the icon: solids in their own frame (light goes in at +z), and their paint.
const P = require("./paint.js"), { mix, smooth, clamp, hex, fbm, noise } = P;
const LEATHER = ["#120604", "#3a1a10", "#6b3420", "#a85a34", "#dc9660"].map(hex);
const CLEAR = ["#1c1410", "#3b4a48", "#7fa39c", "#cfe6dd", "#fbfffb"].map(hex);

// One tube: profile = [z, radius] pairs, hollow at the front down to the lens at zl.
function tube(profile, rl, zl) {
  const z0 = profile[0][0], z1 = profile[profile.length - 1][0];
  const radius = z => { for (let i = 1; i < profile.length; i++) if (z <= profile[i][0]) return mix(profile[i - 1][1], profile[i][1], smooth(profile[i - 1][0], profile[i][0], z)); return profile[profile.length - 1][1]; };
  return (x, y, z) => {
    const r = Math.hypot(x, y), out = P.smax(r - radius(clamp(z, z0, z1)), Math.max(z0 - z, z - z1), 9);
    return P.smax(out, -Math.max(r - rl, zl - z), 5) * .7;
  };
}
const inRange = (z, bands) => bands.some(([a, b]) => z > a && z < b);

// Paint: brass where a band says so, stitched leather elsewhere, glass at the lens.
function paint({ local, bands, glass, lens, stitch = 0 }) {
  return (i, x, y, z, n, ao, sh) => {
    const p = local(x, y, z), g = glass(p);
    if (g) return lens(g, p, x, y);
    if (inRange(p[2], bands(p))) return P.gold(n, x, y, z, ao, sh, { lift: .1 });
    const diff = Math.max(0, P.dot(n, P.LIGHT)), k = 2 * n[2], s = Math.max(0, P.dot([k * n[0], k * n[1], k * n[2] - 1], P.LIGHT));
    let t = (.14 + diff * .6 * mix(.4, 1, sh) + Math.pow(s, 14) * .3 * sh) * mix(.35, 1, ao) + fbm(x / 13, y / 13, z / 13) * .07 + fbm(x / 50, y / 50) * .05;
    t *= mix(.5, 1, smooth(0, .4, n[2]));
    return P.ramp(LEATHER, t);
  };
}
// Coloured glass: dark edge, inner glow from below, window reflection top left. u, v are -1..1 on the lens.
function glassColor(stops, u, v, picture) {
  const r = Math.hypot(u, v); let c = P.ramp(stops, .16 + .62 * smooth(1.25, 0, Math.hypot(u - .22, v - .42)) - .18 * smooth(.7, 1, r));
  if (picture) { const q = picture(u, v); if (q) c = P.mix3(c, q, q[3]); }
  const arc = smooth(.09, 0, Math.abs(Math.hypot(u, v) - .74)) * smooth(-.35, -.75, u * .72 + v * .7) * .8;
  const spot = smooth(.17, .1, Math.hypot((u + .4) * .9, v + .42)) * .95 + smooth(.09, .04, Math.hypot(u - .5, v - .52)) * .6;
  return c.slice(0, 3).map(q => clamp(mix(q * mix(1, .45, smooth(.86, 1, r)), 1, clamp(arc + spot))));
}
module.exports = { tube, paint, glassColor, CLEAR };
