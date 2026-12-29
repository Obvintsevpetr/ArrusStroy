// Builds the height map of the land around the city: layout -> noise -> hydraulic erosion (rain drops) -> packed bytes.
// node tools/gen_terrain.js  (writes src/js/01g_terrdata.js)
const fs = require('fs'), path = require('path');
const N = 513, CELL = 12, X0 = -2904, Z0 = -2916, SEA = -0.6, STEP = 0.2;
let s = 90210; const rnd = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; };
const ih = (x, y, k) => { let h = Math.imul(x, 0x27d4eb2d) ^ Math.imul(y + 7919, 0x165667b1) ^ Math.imul(k + 104729, 0x9e3779b1); h = Math.imul(h ^ (h >>> 15), 0x85ebca6b); h = Math.imul(h ^ (h >>> 13), 0xc2b2ae35); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
const sm = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); }, mix = (a, b, t) => a + (b - a) * t;
const vn = (x, y, k) => { const i = Math.floor(x), j = Math.floor(y), f = x - i, g = y - j, u = f * f * f * (f * (f * 6 - 15) + 10), v = g * g * g * (g * (g * 6 - 15) + 10); return mix(mix(ih(i, j, k), ih(i + 1, j, k), u), mix(ih(i, j + 1, k), ih(i + 1, j + 1, k), u), v); };
const fbm = (x, y, k, o = 6) => { let a = .5, r = 0, t = 0; for (let i = 0; i < o; i++) { r += a * vn(x, y, k + i); t += a; [x, y] = [x * 1.62 - y * 1.22 + 11.3, x * 1.22 + y * 1.62 + 7.7]; a *= .5; } return r / t; };
const ridge = (x, y, k, o = 6) => { let a = .5, r = 0, t = 0, w = 1; for (let i = 0; i < o; i++) { let n = 1 - Math.abs(vn(x, y, k + i) * 2 - 1); n *= n; r += a * n * w; t += a; w = Math.min(1, n * 1.6); [x, y] = [x * 1.45 + y * 1.45 + 3.1, y * 1.45 - x * 1.45 + 9.2]; a *= .46; } return r / t; };
// fjord centre line (x as a function of z, going north) and its half width
const fjX = z => 1030 + Math.sin((z + 420) * .0021) * 230 * sm(-420, -1100, z), fjW = z => mix(150, 88, sm(-500, -2300, z)) + 34 * Math.sin(z * .0062);
// flat areas: city, airfield, harbour district
const rectD = (x, z, x0, z0, x1, z1) => Math.hypot(Math.max(x0 - x, 0, x - x1), Math.max(z0 - z, 0, z - z1));
function base(x, z) {
  const wx = x + (fbm(x * .0016, z * .0016, 40, 4) - .5) * 340, wz = z + (fbm(x * .0016, z * .0016, 60, 4) - .5) * 340;
  const west = sm(-420, -1500, wx), north = sm(-260, -1250, wz), east = sm(1560, 2250, wx), south = sm(980, 1700, wz) * sm(500, -200, wx);
  const m = Math.max(west, north, east, south);
  let h = m * (190 + 560 * ridge((wx * .8 + wz * .6) * .00105, (wz * .8 - wx * .6) * .00105, 3)) * (.7 + .75 * fbm(wx * .0007, wz * .0007, 9, 3)) + 34 * fbm(wx * .0042, wz * .0042, 21, 5) * sm(60, 700, rectD(x, z, -660, -40, 300, 560));
  // open sea east and south-east of the city
  const coast = 300 + 60 * Math.sin(z * .004) + 90 * (fbm(z * .003, 4.2, 33, 3) - .5), seaE = sm(coast - 34, coast + 60, x) * (1 - sm(1480, 1640, x + 90 * (fbm(z * .003, 8.2, 35, 3) - .5))), seaN = 1 - sm(-330, -640, z + 120 * (fbm(x * .003, 2.2, 37, 3) - .5));
  let sea = seaE * seaN; sea = Math.max(sea, sm(560, 900, z) * sm(150, 420, x + (z - 600) * .1) * (1 - sm(1700, 2300, x - z * .25)));
  const fw = fjW(z), fd = Math.abs(x - fjX(z)) + (fbm(x * .008, z * .008, 71, 3) - .5) * 46; if (z < -300) { const wall = sm(fw * .92, fw * 2.6, fd); h = Math.max(h, 230 * m * sm(fw, fw * 2.2, fd)) * mix(.0, 1, wall); sea = Math.max(sea, (1 - sm(fw * .82, fw * 1.06, fd)) * sm(-300, -420, z) * sm(-2780, -2600, z)); }
  h = mix(h, -26, sea); return h;
}
function flats(x, z, h) {
  const f = (d, r, to) => { h = mix(to, h, sm(0, r, d)); };
  f(rectD(x, z, -690, 0, 262, 560), 170, -.14);          // city + airfield plain
  if (x < 292) f(rectD(x, z, 0, -90, 276, 330), 60, -.14);
  const isl = rectD(x, z, 772, 60, 1288, 620); if (isl < 60) h = mix(1.4, h, sm(6, 40, isl));   // harbour island
  if (Math.abs(x - 1030) < 40 && z > 10 && z < 680) h = Math.min(h, -9);                         // canal through it
  const vil = rectD(x, z, 1186, -640, 1262, -430); if (vil < 90) h = mix(3 + Math.max(0, x - 1196) * .07, h, sm(0, 80, vil)); // village shelf on the fjord shore
  return h;
}
let H = new Float32Array(N * N); const at = (i, j) => j * N + i;
for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) H[at(i, j)] = base(X0 + i * CELL, Z0 + j * CELL);
// ---- hydraulic erosion: drops run downhill, pick up rock on steep slopes and leave it in the valleys ----
{
  const R = 2, br = []; let ws = 0; for (let y = -R; y <= R; y++) for (let x = -R; x <= R; x++) { const w = Math.max(0, R + .5 - Math.hypot(x, y)); if (w) { br.push([x, y, w]); ws += w; } } for (const b of br) b[2] /= ws;
  const S = 1 / CELL; for (let i = 0; i < H.length; i++) H[i] *= S; // work in cell units
  const drops = +(process.argv[3] || 230000);
  for (let n = 0; n < drops; n++) {
    let x = 3 + rnd() * (N - 7), y = 3 + rnd() * (N - 7), dx = 0, dy = 0, v = 1, w = 1, sed = 0;
    for (let k = 0; k < 64; k++) {
      const i = x | 0, j = y | 0, u = x - i, t = y - j, a = H[at(i, j)], b = H[at(i + 1, j)], c = H[at(i, j + 1)], d = H[at(i + 1, j + 1)], gx = (b - a) * (1 - t) + (d - c) * t, gy = (c - a) * (1 - u) + (d - b) * u, h0 = a * (1 - u) * (1 - t) + b * u * (1 - t) + c * (1 - u) * t + d * u * t;
      if (h0 < SEA * S - .3) break;
      dx = dx * .08 - gx * .92; dy = dy * .08 - gy * .92; const l = Math.hypot(dx, dy); if (l < 1e-7) break; dx /= l; dy /= l; x += dx; y += dy; if (x < 3 || y < 3 || x > N - 4 || y > N - 4) break;
      const i2 = x | 0, j2 = y | 0, u2 = x - i2, t2 = y - j2, h1 = H[at(i2, j2)] * (1 - u2) * (1 - t2) + H[at(i2 + 1, j2)] * u2 * (1 - t2) + H[at(i2, j2 + 1)] * (1 - u2) * t2 + H[at(i2 + 1, j2 + 1)] * u2 * t2, dh = h1 - h0;
      const cap = Math.max(-dh, .008) * v * w * 2.2;
      if (sed > cap || dh > 0) { const dep = dh > 0 ? Math.min(dh, sed) * .5 : (sed - cap) * .1; sed -= dep; H[at(i, j)] += dep * (1 - u) * (1 - t); H[at(i + 1, j)] += dep * u * (1 - t); H[at(i, j + 1)] += dep * (1 - u) * t; H[at(i + 1, j + 1)] += dep * u * t; }
      else { const er = Math.min((cap - sed) * .16, -dh * .5); for (const [bx, by, bw] of br) H[at(i + bx, j + by)] -= er * bw; sed += er; }
      v = Math.sqrt(Math.max(0, v * v - dh * 4)); w *= .982;
    }
  }
  for (let i = 0; i < H.length; i++) H[i] *= CELL;
  // loose rock slides down until no slope is steeper than about 60 degrees
  const slide = lim => { for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) for (const [di, dj] of [[1, 0], [0, 1]]) { if (i + di >= N || j + dj >= N) continue; const a = at(i, j), b = at(i + di, j + dj), d = H[a] - H[b]; if (Math.abs(d) > lim) { const m = (Math.abs(d) - lim) * .5 * Math.sign(d); H[a] -= m; H[b] += m; } } };
  for (let k = 0; k < +(process.argv[4] || 10); k++) slide(22);
}
for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const x = X0 + i * CELL, z = Z0 + j * CELL; let h = flats(x, z, Math.max(-30, H[at(i, j)]));
  if (x > 0 && x < 288 && z > 0 && z < 312) h = -4; else if (x >= 288 && x <= 336 && z >= 0 && z <= 312) h = Math.min(-1.2, -1.2 - (x - 288) * .2); // the city has its own ground
  if (x > 288 && x < 760 && z > 0 && z < 640) h = Math.min(h, -8); H[at(i, j)] = h; }
// ---- closed-loop delta coding, one byte per point ----
const F = []; for (let e = -128; e < 128; e++) F.push(e + Math.round((e / 16) ** 3)); // small steps are exact, big ones coarser
const near = v => { let b = 0; for (let k = 1; k < 256; k++) if (Math.abs(F[k] - v) < Math.abs(F[b] - v)) b = k; return b; };
H[0] = H[1] = H[N] = 0;
const q = new Int32Array(N * N), out = Buffer.alloc(N * N); let worst = 0;
for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const l = i ? q[at(i - 1, j)] : 0, t = j ? q[at(i, j - 1)] : 0, c = i && j ? q[at(i - 1, j - 1)] : 0, p = i && j ? l + t - c : i ? l : t, v = Math.round(H[at(i, j)] / STEP), e = near(v - p); q[at(i, j)] = p + F[e]; out[at(i, j)] = e; worst = Math.max(worst, Math.abs(q[at(i, j)] * STEP - H[at(i, j)])); }
let mx = 0; for (const v of H) mx = Math.max(mx, v);
fs.writeFileSync(path.join(__dirname, '../src/js/01g_terrdata.js'), `// generated by tools/gen_terrain.js: eroded height map, ${N}x${N}, ${CELL} m per cell\nconst TERR = { N: ${N}, CELL: ${CELL}, X0: ${X0}, Z0: ${Z0}, STEP: ${STEP}, D: '${out.toString('base64')}' };\n`);
console.log('max', mx.toFixed(0), 'm, worst error', worst.toFixed(2));
if (process.argv[2]) { // preview picture: hill shading + height
  const b = Buffer.alloc(N * N * 3); for (let j = 1; j < N - 1; j++) for (let i = 1; i < N - 1; i++) { const h = q[at(i, j)] * STEP, sx = (q[at(i + 1, j)] - q[at(i - 1, j)]) * STEP / 24, sz = (q[at(i, j + 1)] - q[at(i, j - 1)]) * STEP / 24, l = Math.max(.15, (.6 + .55 * sx + .55 * sz) / Math.hypot(1, sx, sz)), t = Math.min(1, h / 700), c = h < SEA ? [20, 60, 110] : [(90 + 165 * t) * l, (120 + 130 * t) * l, (70 + 185 * t) * l]; for (let k = 0; k < 3; k++) b[at(i, j) * 3 + k] = Math.max(0, Math.min(255, c[k])); }
  fs.writeFileSync(process.argv[2], Buffer.concat([Buffer.from(`P6\n${N} ${N}\n255\n`), b])); }
