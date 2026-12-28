// The minimap picture: the murloc of the logo, closer and with blue glass, to be clear at 30 px. Nothing sticks out of the gold ring.
const P = require("./paint.js"), O = require("./optics.js"), F = require("./figure.js"), { N, clamp, hex, fbm } = P;
const C = 512, R = 446; // middle and radius of the ring
const SKY = ["#061a4a", "#1450b0", "#3f9cf0", "#a4dcff", "#f4fcff"].map(hex);
const figure = P.ink(F.murloc, 2.6);
F.shadow(figure);
P.over(figure, P.ink(F.binoculars(([u, v]) => O.glassColor(SKY, u, v)), 5));

// Closer, around the middle of the binoculars
const K = 1.38, near = P.resize(figure, N, N, [F.MIDDLE[0] - 520 / K, F.MIDDLE[1] - 420 / K, N / K, N / K]);
const out = P.image(), inside = P.disc(C, C, R);
P.over(out, P.fill(inside, (x, y) => P.ramp(["#071238", "#10307a", "#2560c0", "#62a4ec"].map(hex), clamp(1.02 - Math.hypot(x - 620, y - 330) / 620) + fbm(x / 80, y / 60) * .07)));
P.tint(out, P.mul(P.blur(P.shift(P.channel(near, 3), 12, 18), 16), inside), hex("#040818"), .7, "multiply");
P.over(out, near, inside);
const ring = P.ring(C, C, R, 32);
P.tint(out, P.mul(P.blur(P.shift(ring.a, 8, 14), 12), inside), hex("#0a0814"), .7, "multiply");
P.over(out, P.ink(P.goldLayer(ring, { lift: .1 }), 5));
P.save("minimap.png", out, [-38, -38, 1100, 1100]); // a margin, so the ring is as large as the one of Murgold
