// Sculpts the human models from signed distance fields and writes src/js/02z_bodydata.js
// usage: node tools/gen_bodies.js
const fs = require('fs'), path = require('path');
const { hypot, min, max, abs, sin, cos, sqrt, exp } = Math;
const clamp = (v, a, b) => v < a ? a : v > b ? b : v, ss = (a, b, v) => { v = clamp((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v); };
const smin = (a, b, k) => { if (k <= 0) return min(a, b); const h = max(k - abs(a - b), 0) / k; return min(a, b) - h * h * k * .25; };
const smax = (a, b, k) => -smin(-a, -b, k);
const ell = (p, c, r) => { const x = (p[0] - c[0]) / r[0], y = (p[1] - c[1]) / r[1], z = (p[2] - c[2]) / r[2], k = hypot(x, y, z), g = hypot(x / r[0], y / r[1], z / r[2]); return g < 1e-6 ? -min(...r) : k * (k - 1) / g; };
const cone = (p, a, b, r1, r2) => { const bx = b[0] - a[0], by = b[1] - a[1], bz = b[2] - a[2], px = p[0] - a[0], py = p[1] - a[1], pz = p[2] - a[2], t = clamp((px * bx + py * by + pz * bz) / (bx * bx + by * by + bz * bz), 0, 1); return hypot(px - bx * t, py - by * t, pz - bz * t) - (r1 + (r2 - r1) * t); };
const R = { SKIN: 0, TOP: 1, LEGS: 2, SHOE: 3, HAIR: 4, EYE: 5, IRIS: 6, LIP: 7, BROW: 8, BELT: 9, SOLE: 10, CAP: 11, NAIL: 12 };
// ---------- body shape
function torso(p, f) {
  const z = abs(p[2]), q = [p[0], p[1], z]; let d;
  if (!f) { d = ell(p, [-.004, 1.285, 0], [.122, .205, .160]); d = smin(d, ell(q, [.045, 1.345, .072], [.072, .068, .085]), .06); d = smin(d, ell(p, [.004, 1.10, 0], [.106, .15, .138]), .09); d = smin(d, cone(q, [-.01, 1.505, .03], [-.012, 1.455, .165], .052, .062), .07); d = smin(d, ell(q, [-.055, 1.36, .085], [.06, .12, .075]), .06); d = smin(d, ell(p, [-.004, .965, 0], [.116, .11, .160]), .09); d = smin(d, ell(q, [-.058, .92, .075], [.075, .085, .078]), .05); }
  else { d = ell(p, [-.006, 1.285, 0], [.104, .185, .132]); d = smin(d, ell(q, [.062, 1.318, .066], [.062, .062, .062]), .045); d = smin(d, ell(p, [.0, 1.115, 0], [.088, .14, .112]), .08); d = smin(d, cone(q, [-.01, 1.505, .025], [-.012, 1.452, .148], .042, .048), .06); d = smin(d, ell(p, [-.004, .955, 0], [.112, .115, .166]), .09); d = smin(d, ell(q, [-.062, .915, .078], [.078, .088, .082]), .05); }
  return d;
}
function legs(p, f, bare) {
  const z = abs(p[2]), q = [p[0], p[1], z]; let d = cone(q, [-.004, .90, .092], [.008, .50, .098], f ? .090 : .088, f ? .054 : .058); d = smin(d, cone(q, [.006, .50, .098], [-.004, .10, .10], f ? .050 : .055, f ? .034 : .040), .03); d = smin(d, ell(q, [-.024, .355, .10], [.050, .115, .047]), .05); if (bare) d = smin(d, ell(q, [.028, .495, .098], [.036, .042, .038]), .03); return d;
}
const fold = (p, s, a) => (sin(p[1] * 58 + sin(p[2] * 31 + p[0] * 17) * 2.2 + s) * .5 + sin(p[1] * 97 + p[2] * 45 + s * 3) * .3 + sin(p[0] * 63 - p[1] * 41 + s) * .3) * a;
function pants(p, f) { const y = p[1]; let d = smin(legs(p, f), max(torso(p, f), y - 1.06), .07); const knee = exp(-(((y - .5) / .09) ** 2)), hip = exp(-(((y - .85) / .07) ** 2)), cuff = exp(-(((y - .13) / .07) ** 2)); d -= (f ? .006 : .011) + .016 * cuff * (f ? .5 : 1) + fold(p, 1.3, .0052) * (.25 + knee + hip * .8 + cuff * 1.2); return smax(d, .055 - y, .01); }
function shirt(p, f) { const y = p[1], d0 = torso(p, f); const w = exp(-(((y - 1.02) / .10) ** 2)), ar = exp(-(((y - 1.37) / .09) ** 2)) * ss(.09, .15, abs(p[2])); let d = d0 - (f ? .008 : .013) - .014 * ss(1.12, .95, y) * (f ? .6 : 1) + fold(p, .2, .0055) * (.12 + w + ar * .8); d = smax(d, .925 + .012 * sin(p[2] * 20) - y, .012); d = smax(d, y - 1.545 + .10 * ss(0, .09, p[0]) - .0 + hypot(0, 0), .012); return smax(d, -(hypot(p[0] - .012, (y - 1.54) * .6, p[2]) - (f ? .070 : .062)), .008); }
function shoes(p) { const z = abs(p[2]) - .1; let d = ell([p[0], p[1], z], [.045, .040, 0], [.135, .052, .050]); d = smin(d, ell([p[0], p[1], z], [-.035, .055, 0], [.062, .062, .044]), .04); d = smin(d, cone([p[0], p[1], z], [-.012, .07, 0], [-.006, .125, 0], .046, .044), .03); d = smax(d, .004 - p[1], .006); const sole = max(abs(p[1] - .016) - .013, hypot(max(0, abs(p[0] - .038) - .088), z) - .052); return [d, sole]; }
function neckS(p, f) { return cone(p, [-.014, 1.45, 0], [-.002, 1.60, 0], f ? .049 : .058, f ? .045 : .053); }
function bodyField(kind) {
  const f = kind != 'M', dress = kind == 'D';
  return p => {
    const y = p[1], out = []; const [sh, sole] = shoes(p); out.push([sh, R.SHOE], [sole, R.SOLE]);
    if (dress) { out.push([smin(legs(p, 1, 1), smax(torso(p, 1), y - .95, .02), .05), R.SKIN]); const t = ss(1.02, .56, y), a = Math.atan2(p[2], p[0]), sk = hypot(p[0] * 1.08, p[2] * .92) - (.118 + .115 * t + .012 * t * sin(a * 9 + sin(a * 4) * 1.5) + .004 * sin(y * 40 + a * 5)); let s = max(sk, max(y - 1.04, .56 + .008 * sin(a * 5) - y)); let d = min(shirt(p, 1), 9); d = smin(max(d, .97 - y), s, .03); out.push([d, R.TOP]); }
    else { out.push([pants(p, f), R.LEGS], [shirt(p, f), R.TOP]); const belt = max(abs(torso(p, f) - .016) - .006, abs(y - 1.0) - .017); out.push([f ? 9 : 9 + belt * 0, R.BELT]); }
    out.push([max(smin(neckS(p, f), max(torso(p, f), 1.40 - y), .05), y - 1.60), R.SKIN]); return out;
  };
}
function armShape(p, f) { const s = p[2] < 0 ? -1 : 1, q = [p[0], p[1], p[2] * s]; const u = f ? .031 : .043; let d = cone(q, [-.008, 1.44, f ? .176 : .184], [0, 1.18, .212], u + (f ? .008 : .013), u - .003); d = smin(d, ell(q, [-.008, 1.425, f ? .174 : .180], [f ? .043 : .052, f ? .055 : .064, f ? .036 : .050]), .04); d = smin(d, ell(q, [.014, 1.30, .206], [u, .075, u * .92]), .03); d = smin(d, cone(q, [-.002, 1.18, .212], [.006, .935, .214], u - .006, f ? .022 : .027), .02); d = smin(d, ell(q, [.0, 1.10, .214], [u - .003, .075, u]), .03); return d; }
function hand(p) { const s = p[2] < 0 ? -1 : 1, q = [p[0], p[1], p[2] * s]; let d = ell(q, [.010, .870, .215], [.040, .052, .017]); d = smin(d, cone(q, [.006, .935, .214], [.008, .895, .215], .023, .024), .025); const F = [[.040, .838, .772, .0088], [.018, .830, .756, .0094], [-.004, .832, .762, .009], [-.024, .842, .782, .0078]]; for (const [x, a, b, r] of F) { const m = (a + b) / 2; d = smin(d, cone(q, [x, a, .216], [x * 1.02 + .002, m, .213], r * 1.12, r), .009); d = smin(d, cone(q, [x * 1.02 + .002, m, .213], [x * 1.02 + .003, b, .204], r, r * .86), .006); } d = smin(d, cone(q, [.034, .886, .208], [.062, .846, .200], .0125, .0105), .014); d = smin(d, cone(q, [.062, .846, .200], [.068, .815, .196], .0105, .009), .006); return d; }
const armField = (f, long) => p => { const y = p[1], d = armShape(p, f), el = exp(-(((y - 1.18) / .07) ** 2)), wr = exp(-(((y - .97) / .05) ** 2)), sh = exp(-(((y - 1.40) / .06) ** 2)); const hem = long ? .955 : 1.235; const cl = smax(d - (f ? .007 : .011) - (long ? .004 * ss(1.0, .94, y) : .010 * ss(1.32, 1.24, y)) + fold(p, 2.1, .0048) * (.2 + el + wr * .8 + sh * .7), hem - y, .006); return [[smax(d, .925 - y, .001), R.SKIN], [cl, R.TOP]]; };
// ---------- head
function headS(p, f) {
  const z = abs(p[2]), q = [p[0], p[1], z]; let d = ell(p, [-.014, 1.728, 0], [.098, .097, .077]); d = smin(d, ell(p, [.022, 1.70, 0], [.072, .090, .066]), .04);
  d = smin(d, ell(p, [.028, 1.648, 0], [f ? .056 : .060, .052, f ? .046 : .053]), .035); d = smin(d, ell(q, [.0, 1.655, .044], [.045, .040, f ? .015 : .020]), .03); d = smin(d, ell(p, [.078, 1.612, 0], [.020, .017, f ? .016 : .023]), .028);
  d = smin(d, ell(q, [.062, 1.690, .042], [.026, .020, .021]), .028); d = smin(d, cone(q, [.090, 1.742, .012], [.074, 1.744, .050], f ? .009 : .0125, f ? .008 : .010), .020);
  d = smax(d, -ell(q, [.101, 1.7175, .0315], [.017, .0125, .021]), .016); // eye sockets
  d = smin(d, cone(p, [.092, 1.728, 0], [.112, 1.688, 0], .0075, f ? .0095 : .0115), .012); d = smin(d, ell(q, [.099, 1.683, .0125], [.012, .0082, .0075]), .008); d = smax(d, -ell(q, [.104, 1.6765, .0062], [.0055, .004, .0032]), .003);
  d = smin(d, ell(q, [.0895, 1.6555, .0], [.0125, .0062, .023]), .008); d = smin(d, ell(q, [.0885, 1.6445, .0], [.0125, .0066, .019]), .007); d = smax(d, -max(abs(p[1] - 1.6502) - .0008, max(z - .024, .086 - p[0])), .003);
  d = smax(d, -ell(p, [.104, 1.671, 0], [.004, .009, .0035]), .006);
  d = smin(d, neckS(p, f), .030); if (!f) d = smin(d, ell(p, [.045, 1.560, 0], [.012, .014, .010]), .02);
  let e = ell([p[0] + (z - .078) * .5, p[1], z], [-.006, 1.692, .083], [.021, .032, .0095]); e = smax(e, -ell([p[0] + (z - .078) * .5, p[1], z], [.000, 1.694, .092], [.012, .020, .008]), .005); return smin(d, e, .008);
}
const headField = f => p => {
  const z = abs(p[2]), q = [p[0], p[1], z]; const h = smax(headS(p, f), 1.50 - p[1], .004); const eye = hypot(p[0] - .0765, p[1] - 1.7165, z - .0315) - .0146;
  const lidU = max(hypot(p[0] - .0762, p[1] - 1.7165, z - .0315) - .0166, 1.7203 + .18 * (z - .0315) ** 2 * 20 - p[1]), lidL = max(hypot(p[0] - .0762, p[1] - 1.7165, z - .0315) - .0160, p[1] - 1.7112 - .0);
  const brow = max(abs(h) - (f ? .0016 : .0026), hypot(max(0, abs(z - .034) - .017), (p[1] - 1.7445 - .004 * sin((z - .015) * 60)) * 1.0) - (f ? .0028 : .0045)); const lash = max(lidU - .0009, abs(p[1] - 1.7203) - .0011);
  let reg = R.SKIN; const lip = abs(p[1] - 1.6502) < (.0098 - 12 * z * z) && z < .0255 && p[0] > .082; if (lip) reg = R.LIP;
  const ir = hypot(p[1] - 1.7163, z - .0315); return [[smin(smin(h, max(lidU, .055 - p[0]), .004), max(lidL, .055 - p[0]), .004), reg], [max(eye, .06 - p[0]), ir < .0063 ? (ir < .0028 ? R.BELT : R.IRIS) : R.EYE], [p[0] > .05 ? brow : 9, R.BROW], [f && p[0] > .06 ? lash : 9, R.BROW]];
};
// ---------- hair
const strand = (p, a) => (sin(p[2] * 210 + sin(p[1] * 40) * 2) * .5 + sin(p[2] * 390 + p[0] * 90 + 1) * .3 + sin(p[0] * 170 - p[1] * 60) * .4) * a;
const skull = (p, k) => ell(p, [-.016, 1.733, 0], [.098 + k, .097 + k, .077 + k]);
const faceCut = (p, y0, y1) => { const z = abs(p[2]); return p[0] - (.050 + (p[1] - y0) * .62) + ss(.03, .078, z) * .052; };
const HAIR = {
  short: p => { let d = skull(p, .013) + strand(p, .0024); d = smin(d, ell(p, [.030, 1.822, .012], [.058, .024, .058]) + strand(p, .003), .025); return smax(smax(d, faceCut(p, 1.735), .012), 1.655 + ss(-.05, .02, p[0]) * .055 - p[1], .012); },
  buzz: p => smax(smax(skull(p, .0045) + strand(p, .0006), faceCut(p, 1.735), .008), 1.655 + ss(-.05, .02, p[0]) * .055 - p[1], .008),
  long: p => { let d = skull(p, .019) + strand(p, .0026); d = smax(d, faceCut(p, 1.715), .014); const z = abs(p[2]); const w = .088 - .12 * max(0, 1.62 - p[1]); let b = max(ell([p[0], clamp(p[1], 1.40, 1.72), p[2]], [-.045 - .1 * max(0, 1.62 - p[1]) * .4, clamp(p[1], 1.40, 1.72), 0], [.058, .1, max(.03, w)]), 1.40 + .02 * sin(p[2] * 70) - p[1]) + strand(p, .0035); d = smin(d, b, .03); return smax(d, -(headS(p, 1) - .002), .004); },
  bob: p => { let d = skull(p, .024) + strand(p, .0026); d = smin(d, max(ell([p[0], clamp(p[1], 1.60, 1.72), p[2]], [-.022, clamp(p[1], 1.60, 1.72), 0], [.088, .1, .092]), 1.600 - p[1]) + strand(p, .002), .03); d = smax(d, faceCut(p, 1.715) - .008, .014); return smax(d, -(headS(p, 1) - .002), .004); },
  pony: p => { let d = smax(smax(skull(p, .010) + strand(p, .0018), faceCut(p, 1.735), .010), 1.665 + ss(-.05, .02, p[0]) * .05 - p[1], .01); d = smin(d, ell(p, [-.118, 1.765, 0], [.026, .026, .026]), .015); const t = cone(p, [-.130, 1.76, 0], [-.150, 1.55, 0], .030, .012) + strand(p, .003); return smin(d, t, .02); },
  cap: p => { let d = max(skull(p, .016), 1.752 - .06 * (p[0] + .02) * .6 - p[1]); d = smin(d, cone(p, [-.016, 1.846, 0], [-.016, 1.848, 0], .006, .006), .004); const b = max(abs(p[1] - 1.762 + (p[0] - .08) * .22 + p[2] * p[2] * 2.4) - .0035, max(hypot((p[0] - .062) * .92, p[2]) - .088, .055 - p[0])); return smin(d, b, .006); },
  hat: p => { const r = hypot(p[0] + .014, p[2] * 1.12); let d = max(max(r - .112 + (p[1] - 1.77) * .12, 1.762 - p[1]), p[1] - 1.872 + .012 * cos(p[2] * 40)); d = smax(d, p[1] - 1.866, .02); return smin(d, max(abs(p[1] - 1.765 - r * r * .5 + .004) - .004, r - .175), .012); },
};
// ---------- meshing: naive surface nets + projection onto the surface
function mesh(field, bb, h, opt = {}) {
  const [x0, y0, z0, x1, y1, z1] = bb, nx = Math.ceil((x1 - x0) / h) + 1, ny = Math.ceil((y1 - y0) / h) + 1, nz = Math.ceil((z1 - z0) / h) + 1; const F = p => { const l = field(p); let d = 1e9; for (const e of l) if (e[0] < d) d = e[0]; return d; };
  const V = new Float32Array(nx * ny * nz), I = (i, j, k) => i + nx * (j + ny * k); for (let k = 0; k < nz; k++) for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) V[I(i, j, k)] = F([x0 + i * h, y0 + j * h, z0 + k * h]);
  const id = new Int32Array(V.length).fill(-1), P = [];
  for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) { let sx = 0, sy = 0, sz = 0, n = 0; const v = (a, b, c) => V[I(i + a, j + b, k + c)]; const e = (a, b) => { const p = v(...a), q = v(...b); if (p < 0 != q < 0) { const t = p / (p - q); sx += a[0] + (b[0] - a[0]) * t; sy += a[1] + (b[1] - a[1]) * t; sz += a[2] + (b[2] - a[2]) * t; n++; } }; for (let a = 0; a < 2; a++) for (let b = 0; b < 2; b++) { e([0, a, b], [1, a, b]); e([a, 0, b], [a, 1, b]); e([a, b, 0], [a, b, 1]); } if (n) { id[I(i, j, k)] = P.length; P.push([x0 + (i + sx / n) * h, y0 + (j + sy / n) * h, z0 + (k + sz / n) * h]); } }
  const T = []; const quad = (a, b, c, d, fl) => { if (a < 0 || b < 0 || c < 0 || d < 0) return; fl ? T.push(a, b, c, a, c, d) : T.push(a, c, b, a, d, c); };
  for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) { const s = V[I(i, j, k)] < 0; if (s != V[I(i + 1, j, k)] < 0) quad(id[I(i, j - 1, k - 1)], id[I(i, j, k - 1)], id[I(i, j, k)], id[I(i, j - 1, k)], s); if (s != V[I(i, j + 1, k)] < 0) quad(id[I(i - 1, j, k - 1)], id[I(i - 1, j, k)], id[I(i, j, k)], id[I(i, j, k - 1)], s); if (s != V[I(i, j, k + 1)] < 0) quad(id[I(i - 1, j - 1, k)], id[I(i, j - 1, k)], id[I(i, j, k)], id[I(i - 1, j, k)], s); }
  const e = h * .15, G = opt.nfield || F, grad = (g, p) => { const n = [g([p[0] + e, p[1], p[2]]) - g([p[0] - e, p[1], p[2]]), g([p[0], p[1] + e, p[2]]) - g([p[0], p[1] - e, p[2]]), g([p[0], p[1], p[2] + e]) - g([p[0], p[1], p[2] - e])], l = hypot(...n) || 1; return n.map(v => v / l); };
  const N = [], C = []; for (const p of P) { for (let k = 0; k < 2; k++) { const d = clamp(F(p), -h * .6, h * .6), n = grad(F, p); p[0] -= n[0] * d * .8; p[1] -= n[1] * d * .8; p[2] -= n[2] * d * .8; } N.push(grad(G, p)); const l = field(p); let b = 1e9, r = 0; for (const q of l) if (q[0] < b) { b = q[0]; r = q[1]; } C.push(r); }
  // drop faces that lie outside of the wanted part
  return { P, N, C, T };
}
// ---------- skinning
const B = { HIP: 0, SPN: 1, CHS: 2, NCK: 3, HED: 4, UAL: 6, FAL: 7, HAL: 8, UAR: 10, FAR: 11, HAR: 12, THL: 13, SNL: 14, FTL: 15, THR: 16, SNR: 17, FTR: 18 };
function weights(p, part) {
  const [x, y, z] = p, L = z < 0, w = {}; const add = (b, v) => { if (v > .004) w[b] = (w[b] || 0) + v; };
  if (part == 'arm') { const U = L ? B.UAL : B.UAR, F = L ? B.FAL : B.FAR, H = L ? B.HAL : B.HAR; const el = ss(1.225, 1.135, y), wr = ss(.955, .905, y), sh = ss(.13, .195, abs(z)) * 1; const c = (1 - sh) * ss(1.38, 1.47, y) * .9; add(B.CHS, c); const r = 1 - c; add(U, r * (1 - el)); add(F, r * el * (1 - wr)); add(H, r * el * wr); }
  else if (part == 'head') { const h = ss(1.545, 1.60, y); add(B.HED, h); add(B.NCK, (1 - h) * ss(1.46, 1.52, y)); add(B.CHS, (1 - h) * (1 - ss(1.46, 1.52, y))); }
  else if (part == 'hair') add(B.HED, 1);
  else { const T = L ? B.THL : B.THR, S = L ? B.SNL : B.SNR, F = L ? B.FTL : B.FTR, O = L ? B.THR : B.THL; const skirt = part == 'dress' && y > .54 && y < .98 && hypot(x, abs(z) - .098) > .072 + (y - .5) * .04; const hip = ss(.86, .99, y + (skirt ? .10 : 0) - (abs(z) < .03 ? .0 : 0)); if (y > .80 || skirt) { const top = hip, leg = 1 - hip; const sp = ss(1.0, 1.12, y), ch = ss(1.12, 1.29, y), nk = ss(1.46, 1.54, y); const side = ss(-.05, .05, z); if (leg > 0) { const LL = 1 - side, RR = side; const k = skirt ? .62 : 1; add(B.THL, leg * LL * k); add(B.THR, leg * RR * k); if (skirt) add(B.HIP, leg * .38); } add(B.HIP, top * (1 - sp)); add(B.SPN, top * sp * (1 - ch)); add(B.CHS, top * sp * ch * (1 - nk)); add(B.NCK, top * sp * ch * nk); } else { const kn = ss(.555, .445, y), an = ss(.135, .075, y); add(T, 1 - kn); add(S, kn * (1 - an)); add(F, kn * an); } }
  let e = Object.entries(w).map(([b, v]) => [+b, v]).sort((a, b) => b[1] - a[1]).slice(0, 4); const s = e.reduce((a, b) => a + b[1], 0) || 1; e = e.map(q => [q[0], q[1] / s]); while (e.length < 4) e.push([0, 0]); return e;
}
function pack(m, part) {
  const n = m.P.length, pos = Buffer.alloc(n * 6), nor = Buffer.alloc(n * 3), reg = Buffer.alloc(n), sk = Buffer.alloc(n * 8), idx = Buffer.alloc(m.T.length * 2); if (n > 65535) throw 'too big';
  m.P.forEach((p, i) => { for (let k = 0; k < 3; k++) { pos.writeInt16LE(Math.round(clamp(p[k], -1.99, 1.99) * 16384), i * 6 + k * 2); nor.writeInt8(Math.round(clamp(m.N[i][k], -1, 1) * 127), i * 3 + k); } reg[i] = m.C[i]; const w = weights(p, part); let left = 255; w.forEach((q, k) => { const v = k == 3 ? left : Math.min(left, Math.round(q[1] * 255)); sk[i * 8 + k] = q[0]; sk[i * 8 + 4 + k] = v; left -= v; }); }); m.T.forEach((t, i) => idx.writeUInt16LE(t, i * 2));
  console.log(part, n, 'verts', m.T.length / 3, 'tris'); return { n, t: m.T.length, d: Buffer.concat([pos, idx, sk, nor, reg]).toString('base64') };
}
const out = {}, cars = {};
function people(H, sfx) {
  const h = (v) => v * H;
  for (const k of ['M', 'F', 'D']) out['body' + k + sfx] = pack(mesh(bodyField(k), [-.30, -.05, -.32, .32, 1.64, .32], h(.0185)), k == 'D' ? 'dress' : 'body');
  for (const f of [0, 1]) { const tor = p => { const a = armShape(p, f) - .011, t = torso(p, f) - .013; return smin(a, t, .10 * ss(1.33, 1.45, p[1])); }; for (const lg of [0, 1]) { const F = armField(f, lg); out['arm' + (f ? 'F' : 'M') + (lg ? 'L' : 'S') + sfx] = pack(mesh(F, [-.10, .88, -.31, .11, 1.56, .31], h(.014), { nfield: p => { const t = ss(1.30, 1.42, p[1]); const l = F(p); const d = min(l[0][0], l[1][0]); return t > 0 ? d * (1 - t) + tor(p) * t : d; } }), 'arm'); } }
  out['hand' + sfx] = pack(mesh(p => [[max(hand(p), p[1] - .948), R.SKIN]], [-.06, .73, -.26, .10, .965, .26], h(.0072)), 'arm');
  for (const f of [0, 1]) out['head' + (f ? 'F' : 'M') + sfx] = pack(mesh(headField(f), [-.14, 1.485, -.11, .14, 1.85, .11], h(.0060)), 'head');
  for (const k in HAIR) out['hair_' + k + sfx] = pack(mesh(p => [[HAIR[k](p), k == 'cap' || k == 'hat' ? R.CAP : R.HAIR]], k == 'hat' ? [-.22, 1.73, -.21, .21, 1.91, .21] : [-.21, k == 'long' ? 1.36 : k == 'pony' ? 1.51 : 1.56, -.13, .18, 1.89, .13], h(k == 'hat' ? .012 : .010)), 'hair');
}
people(1, ''); people(2.35, '_l');
// ---------- cars: soft intersection of side / plan / cross-section profiles
const poly = (P, x, y) => { let d = 1e9, s = 1; for (let i = 0, j = P.length - 1; i < P.length; j = i++) { const a = P[i], b = P[j], ex = b[0] - a[0], ey = b[1] - a[1], wx = x - a[0], wy = y - a[1], t = clamp((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1), dx = wx - ex * t, dy = wy - ey * t; d = min(d, dx * dx + dy * dy); const c1 = y >= a[1], c2 = y < b[1], c3 = ex * wy > ey * wx; if ((c1 && c2 && c3) || (!c1 && !c2 && !c3)) s = -s; } return s * sqrt(d); };
const CARS = {
  sedan: { L: 4.5, W: 1.86, lo: [[-2.18, .34], [2.16, .30], [2.22, .46], [2.18, .68], [1.95, .78], [1.0, .91], [-1.62, .935], [-2.12, .91], [-2.22, .74], [-2.22, .46]], gh: [[1.12, .86], [.30, 1.385], [-.10, 1.425], [-.72, 1.41], [-1.12, 1.33], [-1.80, .88]], wx: 1.42, ar: .41, tum: .34 },
  sport: { L: 4.4, W: 1.94, lo: [[-2.12, .30], [2.14, .22], [2.20, .36], [2.10, .52], [1.55, .68], [.80, .78], [-.5, .80], [-1.45, .86], [-2.05, .87], [-2.16, .70], [-2.14, .42]], gh: [[.92, .74], [.02, 1.11], [-.30, 1.145], [-.72, 1.12], [-1.75, .80]], wx: 1.38, ar: .415, tum: .46 },
  van: { L: 4.9, W: 2.0, lo: [[-2.40, .38], [2.38, .34], [2.44, .52], [2.40, .82], [2.22, .98], [1.62, 1.09], [-2.42, 1.10], [-2.44, .5]], gh: [[1.78, 1.02], [1.12, 1.90], [.85, 1.985], [-2.36, 1.985], [-2.42, 1.0]], wx: 1.6, ar: .42, tum: .10 },
};
function carField(c) { return p => {
  const [x, y] = p, z = abs(p[2]), hw = c.W / 2, e = max(0, abs(x) - 1.35) / .95; const wl = hw - .035 * ((y - .60) / .32) ** 2 - .16 * e ** 2.6 + .014 * exp(-(((y - .70) / .035) ** 2)) - .012 * exp(-(((y - .62) / .05) ** 2));
  let d = smax(poly(c.lo, x, y) - .03, z - wl, .15); d = smin(d, 9, 0); const g = smax(poly(c.gh, x, y) - .025, z - (hw * .925 - max(0, y - .85) * c.tum - .05 * max(0, abs(x + .3) - 1.0) ** 2), .11); d = smin(d, g, .05);
  for (const s of [-1, 1]) { const r = hypot(x - s * c.wx, y - .36); d = smin(d, max(hypot(r - c.ar - .012, max(0, z - (wl - .02)) + max(0, wl - .06 - z)) - .030, .30 - y), .035); d = smax(d, -max(r - c.ar, hw - .42 - z), .02); }
  d = smax(d, -(hypot((y - .53) * 1.0, max(0, z - .52)) - .075 + max(0, c.L / 2 - .19 - x) * 2), .03); return d; }; }
function packCar(m) { const n = m.P.length, pos = Buffer.alloc(n * 6), nor = Buffer.alloc(n * 3), idx = Buffer.alloc(m.T.length * 2); if (n > 65535) throw 'big ' + n; m.P.forEach((p, i) => { for (let k = 0; k < 3; k++) { pos.writeInt16LE(Math.round(p[k] * 10000), i * 6 + k * 2); nor.writeInt8(Math.round(clamp(m.N[i][k], -1, 1) * 127), i * 3 + k); } }); m.T.forEach((t, i) => idx.writeUInt16LE(t, i * 2)); return { n, t: m.T.length, d: Buffer.concat([pos, idx, nor]).toString('base64') }; }
const rbox = (p, c, h, r) => { const q = p.map((v, i) => abs(v - c[i]) - h[i] + r); return hypot(max(q[0], 0), max(q[1], 0), max(q[2], 0)) + min(0, max(...q)) - r; };
for (const k in CARS) { const c = CARS[k], F = carField(c), bb = [-c.L / 2 - .14, .12, -c.W / 2 - .12, c.L / 2 + .14, k == 'van' ? 2.12 : 1.55, c.W / 2 + .12]; const one = f => p => [[f(p), 0]];
  cars[k] = packCar(mesh(one(F), bb, .040)); cars[k + '_l'] = packCar(mesh(one(F), bb, .088));
  const hy = k == 'sport' ? .555 : k == 'van' ? .84 : .665, ty = k == 'sport' ? .73 : k == 'van' ? .86 : .775, hz = c.W / 2 - .27, sl = k == 'sport' ? .30 : .10;
  const lens = (cy, cx, hh, hx, wz, slope) => p => { const z = abs(p[2]); return smax(F(p) - .007, rbox([p[0], p[1] - (z - hz) * slope, z], [cx, cy, hz], [hx, hh, wz], .02), .008); };
  for (const [sfx, g] of [['', .022], ['_l', .05]]) { cars[k + '_h' + sfx] = packCar(mesh(one(lens(hy, c.L / 2 - .12, .052, .34, .22, sl)), [c.L / 2 - .6, hy - .2, -c.W / 2 - .1, c.L / 2 + .12, hy + .2, c.W / 2 + .1], g)); cars[k + '_t' + sfx] = packCar(mesh(one(lens(ty, -c.L / 2 + .1, .045, .30, .26, 0)), [-c.L / 2 - .12, ty - .16, -c.W / 2 - .1, -c.L / 2 + .5, ty + .16, c.W / 2 + .1], g)); }
  console.log(k, cars[k].n, cars[k + '_l'].n, cars[k + '_h'].n); }
const js = '// generated by tools/gen_bodies.js — do not edit\nconst BODY_DATA = ' + JSON.stringify(out) + ';\nconst CAR_DATA = ' + JSON.stringify(cars) + ';\n';
fs.writeFileSync(path.join(__dirname, '../src/js/02z_bodydata.js'), js); console.log('KB', js.length / 1024 | 0);
