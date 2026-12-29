// ============================================================
// RUIN: the buildings that are not made of voxels (skyscrapers, hangars, houses, the club, the shops) also break:
// jagged holes with floors and furniture behind them, then a real collapse. And what happens when a jet hits a building.
// ============================================================
STRUCTS.push({ x0: CLUB.x0, x1: CLUB.x1, z0: CLUB.z0, z1: CLUB.z1, y0: 0, h: 9.5, gy: 0, keep: true, tint: 0x3a1a48, tw: 0 });
for (const k of ['food', 'gun']) { const s = SHOPS[k]; STRUCTS.push({ x0: s.x0, x1: s.x1, z0: s.z0, z1: s.z1, y0: 0, h: 5, gy: 0, keep: true, tint: 0xb9b4aa, tw: 0, shop: k }); }
STRUCTS.forEach((S, i) => { S.holes = []; S.area = 0; S.seed = 900 + i; S.fl = new Set(); S.deco = S.deco || []; S.cx = (S.x0 + S.x1) / 2; S.cz = (S.z0 + S.z1) / 2; S.w = Math.min(S.x1 - S.x0, S.z1 - S.z0); });
const HOLES = [], ruining = [];
function pickHoles() { const A = HOLES.length > 16 ? HOLES.slice().sort((a, b) => d2(a.x, a.z, camPos.x, camPos.z) / a.r - d2(b.x, b.z, camPos.x, camPos.z) / b.r) : HOLES, n = Math.min(16, A.length); for (let i = 0; i < n; i++) G.uHoles.value[i].set(A[i].x, A[i].y, A[i].z, A[i].r); G.uHN.value = n; }
const inHole = (S, x, y, z) => { for (const h of S.holes) if ((x - h.x) ** 2 + (y - h.y) ** 2 + (z - h.z) ** 2 < h.r * h.r * .8) return true; return false; };
const radAt = (S, y) => { const p = S.prof, v = clamp((y - 1.4) / S.th, 0, 1); for (let i = 0; i < p.length - 1; i++) if (v <= p[i + 1][0]) return lerp(p[i][1], p[i + 1][1], (v - p[i][0]) / Math.max(1e-4, p[i + 1][0] - p[i][0])); return p[p.length - 1][1]; };
// storeys behind a fresh hole: slab, ceiling lamps, lift core, columns, partitions, desks, chairs and screens
function buildInside(S, h) {
  if (!S.tw) return; const b = new Batch(), f0 = S.gy, FH = S.fh || 3.6, W = S.x1 - S.x0, D = S.z1 - S.z0, sd = S.seed;
  for (let k = Math.max(0, Math.floor((h.y - h.r - 2 - f0) / FH)); k <= (h.y + h.r + 2 - f0) / FH; k++) {
    const y = f0 + k * FH; if (y > S.h - 2) break; const key = k + ':' + (W > 60 ? Math.round(h.x / 20) : 0); if (S.fl.has(key)) continue; S.fl.add(key); const rd = S.prof ? radAt(S, y) - .3 : 0, X = W > 60 ? h.x : S.cx, sx = W > 60 ? 40 : W - .5, sz = D - .5;
    b.mid = M_CONCRETE; if (rd) b.cyl(X, y, S.cz, rd, rd, .32, 32, 0xb8b2a8); else b.box(X, y, S.cz, sx, .32, sz, 0xb8b2a8);
    b.mid = M_FABRIC; const car = [0x5a6a7a, 0x7a6a58, 0x4a5a50, 0x6a5a6a][k & 3]; if (rd) b.cyl(X, y + .175, S.cz, rd - .1, rd - .1, .03, 32, car); else b.box(X, y + .175, S.cz, sx - .2, .03, sz - .2, car);
    b.mid = M_PLASTER; if (S.w > 12) { const q = S.w * .32; b.box(X, y + FH / 2, S.cz, q, FH, q, 0xd8d4cc); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283 + .39, c = S.w * .40; b.mid = M_CONCRETE; b.box(X + Math.cos(a) * c, y + FH / 2, S.cz + Math.sin(a) * c, .6, FH, .6, 0xc4beb4); } }
    for (let i = 0; i < (QUAL ? 26 : 14); i++) { // furniture close to the hole, inside the outline
      const a = ih(i, k, sd) * 6.283, e = Math.sqrt(ih(i, k + 50, sd)) * (h.r + 6), x = h.x + Math.cos(a) * e, z = h.z + Math.sin(a) * e; if (S.prof ? d2(x, z, S.cx, S.cz) > rd - 1.4 : x < S.x0 + 1.2 || x > S.x1 - 1.2 || z < S.z0 + 1.2 || z > S.z1 - 1.2) continue; if (S.w > 12 && Math.max(Math.abs(x - X), Math.abs(z - S.cz)) < S.w * .16 + .9) continue;
      const t = ih(i, k + 9, sd), Y = y + .19, ry = Math.floor(ih(i, 3, k) * 4) * Math.PI / 2;
      if (t < .5) { b.mid = M_WOOD; b.box(x, Y + .72, z, 1.5, .05, .75, 0xb89468, ry); b.mid = M_METAL; for (const s of [-1, 1]) b.box(x + Math.cos(ry) * s * .68, Y + .36, z - Math.sin(ry) * s * .68, .05, .72, .7, 0x50545a, ry); b.mid = 0; b.box(x, Y + 1.0, z, .62, .38, .04, 0x14181e, ry); b.box(x + Math.sin(ry) * .75, Y + .45, z + Math.cos(ry) * .75, .46, .1, .46, 0x2a3038, ry); b.box(x + Math.sin(ry) * .97, Y + .8, z + Math.cos(ry) * .97, .46, .6, .07, 0x2a3038, ry); }
      else if (t < .72) { b.mid = M_PLASTER; b.box(x, y + FH / 2, z, 3.4, FH - .3, .14, [0xe8e2d6, 0xc8d4da, 0xe0ceb4][i % 3], ry); }
      else if (t < .88) { b.mid = M_WOOD; b.box(x, Y + .95, z, 1.0, 1.9, .42, 0x8a6a48, ry); b.mid = 0; for (let q = 0; q < 4; q++) b.box(x + Math.sin(ry) * .06, Y + .35 + q * .45, z + Math.cos(ry) * .06, .86, .26, .40, [0x8a2a2a, 0x2a5a8a, 0xc8a050, 0x3a6a4a][(q + i) & 3], ry); }
      else { b.mid = M_FABRIC; b.box(x, Y + .26, z, 1.8, .38, .8, 0x7a3a34, ry); b.box(x + Math.sin(ry) * .36, Y + .62, z + Math.cos(ry) * .36, 1.8, .5, .2, 0x7a3a34, ry); }
    }
    b.mid = 0; for (let i = 0; i < 5; i++) { const a = i / 5 * 6.283 + k; b.box(clamp(h.x + Math.cos(a) * h.r * .9, S.x0 + 1, S.x1 - 1), y + FH - .2, clamp(h.z + Math.sin(a) * h.r * .9, S.z0 + 1, S.z1 - 1), 1.2, .04, .3, 0xffffff); }
  }
  if (!b.list.length) return; const m = new THREE.Mesh(mergeGeos(b.list), vcMatH); m.receiveShadow = true; m.castShadow = QUAL > 1; m.matrixAutoUpdate = false; scene.add(m); (S.inside = S.inside || []).push(m);
}
function structBlast(x, y, z, r) {
  let hit = 0; for (const S of STRUCTS) {
    if (S.dead || S.col || x < S.x0 - r || x > S.x1 + r || z < S.z0 - r || z > S.z1 + r || y < S.y0 - r || y > S.h + r) continue; if (S.prof && d2(x, z, S.cx, S.cz) > radAt(S, y) + r) continue;
    hit++; const R = r * 1.12, old = S.holes.find(h => Math.hypot(h.x - x, h.y - y, h.z - z) < Math.max(h.r, R) * .45);
    if (old) old.r = Math.min(9, Math.max(old.r, R) * 1.06); else { const h = { x, y, z, r: R, S }; S.holes.push(h); HOLES.push(h); buildInside(S, h); } pickHoles(); S.area += r * r; for (let i = S.deco.length - 1; i >= 0; i--) { const q = S.deco[i]; if (!q.mesh.material.userData.mk && Math.hypot(Math.max(0, Math.abs(q.x - x) - q.hx), Math.max(0, Math.abs(q.y - y) - q.hy), Math.max(0, Math.abs(q.z - z) - q.hz)) < R * .8 && q.hx + q.hz < 6) { killDeco(q); S.deco.splice(i, 1); } }
    // glass and concrete fly out of the wall
    const nx = x - S.cx, nz = z - S.cz, l = Math.hypot(nx, nz) || 1, n = Math.round((QUAL >= 2 ? 46 : 22) * Math.min(2, r / 3)); for (let i = 0; i < n; i++) { const g = S.tw && i % 2, a = Math.random() * 6.28, e = Math.random() * R; addDebris(x + Math.cos(a) * e * (nz / l), y + Math.sin(a) * e, z + Math.cos(a) * e * (nx / l), nx / l * R3(1, 13) + R3(-4, 4), R3(-2, 9), nz / l * R3(1, 13) + R3(-4, 4), g ? R3(.1, .35) : R3(.15, .3 + r * .16), g ? 0x9fc0cc : S.tint, g); }
    if (S.keep) { // walls of the club and the shops: you can walk through the hole
      for (let j = Math.floor((z - r) * CR); j <= (z + r) * CR; j++) for (let i = Math.floor((x - r) * CR); i <= (x + r) * CR; i++) { if (i < 0 || j < 0 || i >= CWX || j >= CWZ) continue; const k = j * CWX + i, X = (i + .5) / CR, Z = (j + .5) / CR; if (CG[k] == 1 && HG[k] > 12 && X > S.x0 - .5 && X < S.x1 + .5 && Z > S.z0 - .5 && Z < S.z1 + .5 && d2(X, Z, x, z) < R * .85 && y - R * .7 < 1.2) { CG[k] = 0; HG[k] = 0; } }
      if (S.shop && shopGlass[S.shop] && Math.abs(z - S.z1) < r + 1.5 && y < 5 + r) { const g = shopGlass[S.shop]; shopGlass[S.shop] = null; scene.remove(g); for (let i = 0; i < 60; i++) addDebris(R3(S.x0 + .5, S.x1 - .5), R3(.8, 3), S.z1, R3(-2, 2), R3(0, 3), R3(-3, 5), R3(.08, .3), 0x9fc0cc, true); }
      if (S.shop == 'food') for (const it of SHI.food) if (it.m && it.m.visible && Math.hypot(it.x - x, it.y - y, it.z - z) < R) { it.m.visible = false; it.taken = time + 120; if (Math.random() < .25) addDebris(it.x, it.y, it.z, R3(-5, 5), R3(1, 6), R3(-5, 5), .12, pick([0xc02020, 0x20a040, 0xe0b020, 0x2060c0])); }
    } else if (S.area > Math.max(20, S.w * S.w * (S.lim || .42))) ruinCollapse(S);
  } return hit;
}
const cutMat = (m, lo, hi) => { const q = m.userData.mk(); q.userData.uniforms = { uCut: { value: new THREE.Vector4(lo, hi, 0, 0) } }; return q; };
function ruinCollapse(S) {
  if (S.dead || S.col || S.keep) return; const big_ = S.h - S.gy > 14, ys = S.holes.map(h => h.y).sort((a, b) => a - b), yc = S.float ? S.y0 - 2 : big_ ? clamp(ys[ys.length >> 1] || S.gy, S.gy + 4, S.gy + (S.h - S.gy) * .7) : S.gy + .6, grp = new THREE.Group(), low = new THREE.Group(), up = [], lo = [], by = new Map(); scene.add(grp, low);
  for (const d of S.deco) { if (!d.mesh.material.userData.mk) continue; if (!by.has(d.mesh)) by.set(d.mesh, []); by.get(d.mesh).push([d.s, d.n]); }
  const both = (geo, mat) => { for (const [g, L, a, b] of [[grp, up, yc, 1e5], [low, lo, -1e5, yc]]) { if (S.float && g == low) continue; const mt = cutMat(mat, a, b), m = new THREE.Mesh(geo, mt); m.castShadow = g == grp; m.receiveShadow = true; m.frustumCulled = false; g.add(m); L.push(mt); } };
  for (const [mesh, r] of by) both(subGeo(mesh.geometry, r), mesh.material);
  for (const d of S.deco) killDeco(d); S.deco = [];
  if (S.slab && SLABS.m) { const M = new THREE.Matrix4().makeScale(0, 0, 0), b = new Batch(M_CONCRETE); for (let i = S.slab[0]; i < S.slab[1]; i++) { const p = slabs[i]; b.cyl(p.x, p.y, p.z, p.sx, p.sx, .26, 24, 0xd0d2d4); SLABS.m.setMatrixAt(i, M); } SLABS.m.instanceMatrix.needsUpdate = true; both(mergeGeos(b.list), vcMatH); }
  for (const m of S.inside || []) { scene.remove(m); both(m.geometry, vcMatH); } S.inside = null; for (const m of S.extra || []) scene.remove(m);
  if (S.onBreak) S.onBreak(); const l = Math.hypot(S.holes.reduce((a, h) => a + h.x - S.cx, 0), S.holes.reduce((a, h) => a + h.z - S.cz, 0)) || 1, fx = S.holes.reduce((a, h) => a + h.x - S.cx, 0) / l, fz = S.holes.reduce((a, h) => a + h.z - S.cz, 0) / l;
  const c = S.col = { grp, low, up, lo, yc, off: 0, v: 0, t: 0, tilt: 0, ax: fz, az: -fx, cx: S.cx, cz: S.cz, hh: 0, rub: 0 }; ruining.push(S); dmgStats.collapsed++;
  if (!S.float) { const B = { x0: S.x0, x1: S.x1, z0: S.z0, z1: S.z1, h: S.h - S.gy, seed: S.seed, tint: S.tint, col: c }; makeHeap(B); c.heap.position.y = S.gy - .3; }
  const near = d2(S.cx, S.cz, player.x, player.z); sfx.collapse(clamp(1 - near / 500, .1, 1)); if (near < 700) big('ОБРУШЕНИЕ', '', '#ffb45a', 2.4); panic(S.cx, S.cz, 120);
  for (const q of STRUCTS) if (q.float && !q.col && !q.dead && S.x0 < q.x1 + 25 && S.x1 > q.x0 - 25 && S.z0 < q.z1 && S.z1 > q.z0) later(1.2 + Math.random(), () => ruinCollapse(q)); // sky bridges fall with their tower
}
function stepRuins(dt) {
  for (let i = ruining.length - 1; i >= 0; i--) {
    const S = ruining[i], c = S.col, W = S.x1 - S.x0, D = S.z1 - S.z0, H = S.h - S.gy, gy = S.float ? SEA_Y : S.gy; c.t += dt; c.v = Math.min(42, c.v + (c.t < .6 ? 2 : 9) * dt); c.off += c.v * dt; c.tilt = Math.min(S.float ? .12 : .16, c.tilt + dt * .03 * Math.min(2, c.t));
    const front = S.float ? gy - 1 : Math.max(gy + c.hh * .5, c.yc - c.off); for (const m of c.up) { const u = m.userData.uniforms.uCut.value; u.x = front; u.z = -c.off; } for (const m of c.lo) m.userData.uniforms.uCut.value.y = front;
    c.grp.quaternion.setFromAxisAngle(_pv.set(c.ax, 0, c.az), c.tilt); _pv.set(c.cx, c.yc, c.cz).applyQuaternion(c.grp.quaternion); c.grp.position.set(c.cx - _pv.x + Math.sin(c.t * 21) * .06, c.yc - _pv.y - c.off, c.cz - _pv.z + Math.cos(c.t * 17) * .06);
    const near = d2(c.cx, c.cz, camPos.x, camPos.z), k = clamp(Math.max(W, D) / 16, .5, 2.6), per = Math.ceil((QUAL >= 2 ? 15 : 7) * dt * 30), fy = S.float ? Math.max(gy, S.y0 - c.off) : front;
    for (let q = 0; q < per; q++) { const a = Math.random() * 6.283, nx = Math.cos(a), nz = Math.sin(a), sp = R3(4, 13) * Math.min(1, c.v / 10 + .2) * k * .7, x = c.cx + clamp(nx * 1.3, -1, 1) * W * .5, z = c.cz + clamp(nz * 1.3, -1, 1) * D * .5; smoke(x, fy + R3(-1, 3), z, nx * sp, R3(-1, 2), nz * sp, pick([0xb0a596, 0x9c9184, 0xc0b6a8]), R3(2.4, 5) * k, R3(4, 9), 1.9 * k, .6); if (q % 2 == 0) addDebris(x, fy + R3(0, 4), z, nx * R3(2, 12), R3(-2, 5), nz * R3(2, 12), R3(.3, 1.3), S.tint); if (q % 3 == 0 && S.tw) addDebris(x, fy + R3(0, 6), z, nx * R3(3, 12), R3(0, 5), nz * R3(3, 12), R3(.15, .5), 0x9fc0cc, true); if (fy < gy + 6) smoke(x, gy + R3(.5, 3), z, nx * sp * 1.8, R3(.1, 1.4), nz * sp * 1.8, 0xb0a596, R3(3, 6) * k, R3(6, 12), 1.8 * k, .5); }
    if (near < 260) shake = Math.max(shake, .8 * (1 - near / 260)); if (c.heap) { c.heap.scale.y = clamp((c.yc - front) / Math.max(1, c.yc - gy - c.hh * .5), .05, 1); }
    for (const p of peds) if (!p.dead && p.x > S.x0 - 4 && p.x < S.x1 + 4 && p.z > S.z0 - 4 && p.z < S.z1 + 4 && front < gy + 9) killPed(p, true, p.x - c.cx, p.z - c.cz);
    if (!player.dead && !S.float && player.x > S.x0 - 2 && player.x < S.x1 + 2 && player.z > S.z0 - 2 && player.z < S.z1 + 2 && front < player.y + 3) hurt(120 * dt);
    if (c.off > (S.float ? S.h - gy + 4 : H + 3)) { scene.remove(c.grp, c.low); c.up.concat(c.lo).forEach(m => m.dispose()); if (S.float) { splashFx(c.cx, c.cz, 60, 4); sfx.splash(1); } S.dead = true; S.obs.forEach((o, n) => { o.h = !S.float && n == 0 ? gy + 1.6 : -99; if (S.float) o.y0 = 1e9; }); for (let n = HOLES.length - 1; n >= 0; n--) if (HOLES[n].S === S) HOLES.splice(n, 1); S.holes = []; pickHoles(); ruining.splice(i, 1); }
  }
}
// ---------------- things that happen a moment later, and fires that keep burning in a hole ----------------
const laterQ = [], fires = [];
function later(t, fn, heavy) { laterQ.push({ t: time + t, fn, heavy }); }
function fireAt(x, y, z, r, t = 30) { fires.push({ x, y, z, r, t, T: t }); if (fires.length > 10) fires.shift(); }
let holeT = 0, heavyT = 0;
function stepAfter(dt) {
  let big1 = false; for (let i = 0; i < laterQ.length; i++) { const q = laterQ[i]; if (time < q.t || q.heavy && (big1 || time < heavyT)) continue; if (q.heavy) { big1 = true; heavyT = time + .06; } laterQ.splice(i--, 1); q.fn(); } // one heavy blast at a time
  if ((holeT -= dt) < 0) { holeT = .4; if (HOLES.length > 16) pickHoles(); }
  for (let i = fires.length - 1; i >= 0; i--) { const f = fires[i]; if ((f.t -= dt) <= 0) { fires.splice(i, 1); continue; } const k = Math.min(1, f.t / 8), D = d2(f.x, f.z, camPos.x, camPos.z); if (D > 900) continue; const n = (QUAL >= 2 ? 34 : 14) * dt * k; for (let q = Math.floor(n + Math.random()); q > 0; q--) { const a = Math.random() * 6.28, e = Math.random() * f.r; GPUP.emit(f.x + Math.cos(a) * e, f.y + R(-.4, .6) * f.r * .5, f.z + Math.sin(a) * e, R(-.6, .6), R(2, 5), R(-.6, .6), pick([0xff9a30, 0xff6a18, 0xffc050]), R(.6, 1.3) * f.r * .32, .4, R(.4, .9), .9, true); if (q % 2) smoke(f.x + Math.cos(a) * e, f.y + f.r * .6, f.z + Math.sin(a) * e, R3(.3, 2), R3(3, 6), R3(-.6, .6), 0x1c1a18, R3(1, 2) * f.r * .4, R3(4, 8), 1.6, .5 * k); } reqLight(f.x, f.y + 1, f.z, 0xff7a30, (4 + Math.sin(time * 17 + i) + Math.sin(time * 29)) * k, f.r * 6, 8); }
  stepRuins(dt);
}
// ---------------- a jet flies into a building ----------------
let crashCam = null;
const solidBuilding = (x, y, z) => { if (inGrid(x, z)) { const b = bldAt(x, z); if (b && !b.dead && !b.col && y < b.h + 1) return b; return STRUCTS.find(S => S.keep && x > S.x0 && x < S.x1 && z > S.z0 && z < S.z1 && y < S.h) || null; } const o = obsAt(x, z, y); return o && o.S && !o.S.dead && !o.S.col ? o.S : null; };
function jetImpact(p, d, v, mine, cam) { // a tunnel through the building, wing slots, a fire ball out of the far side
  const w = new THREE.Vector3(-d.z, 0, d.x).normalize(), at = (s, side, r, t, o = {}) => later(t, () => { const x = p.x + d.x * s + w.x * side, y = Math.max(.7, p.y + d.y * s), z = p.z + d.z * s + w.z * side; if (s < 9 || solidBuilding(x, y, z)) explodeAt(x, y, z, r, mine, Object.assign({ car: true }, o)); }, true);
  explodeAt(p.x + d.x * 1.5, p.y, p.z + d.z * 1.5, QUAL ? 6 : 5, mine, { car: true }); at(4, 5, 3.2, .04); at(4, -5, 3.2, .06); at(8, 0, 5.4, .09); at(14, 0, 4.8, .16); at(20, 0, 4.2, .24); at(5, R(-3, 3), 3.4, 1.1); at(9, R(-4, 4), 3, 2.0);
  const q = QUAL >= 2 ? 1 : .5, sp = Math.min(60, v * .4);
  for (let i = 0; i < 150 * q; i++) { const o = i % 3 ? 1 : -1, s = R(2, sp); GPUP.emit(p.x, p.y, p.z, d.x * s * o * (o > 0 ? 1 : .6) + R(-12, 12), R(-4, 18), d.z * s * o * (o > 0 ? 1 : .6) + R(-12, 12), pick([0xff9a30, 0xff6a14, 0xffd070]), R(1.6, 4), 7, R(.6, 1.7), .95, true); }
  for (let w = 0; w < 9; w++) later(w * .11, () => { for (let i = 0; i < 26 * q; i++) { const a = R(0, 6.28), e = R(0, 5 + w * .6), u = w / 9; GPUP.emit(p.x - d.x * (3 + w * .7) + Math.cos(a) * e, p.y + w * 1.1 + R(-3, 4), p.z - d.z * (3 + w * .7) + Math.sin(a) * e, Math.cos(a) * 5 - d.x * 6, R(4, 12), Math.sin(a) * 5 - d.z * 6, pick(u < .4 ? [0xffd880, 0xffa030, 0xff7a20] : [0xff7a20, 0xd84a10, 0xff9a30]), R(3.5, 7), 7, R(.7, 1.5), .9, true); } flashLight.position.set(p.x - d.x * 6, p.y + 3, p.z - d.z * 6); flashLight.intensity = 26 * (1 - w / 10); });
  for (let i = 0; i < 90 * q; i++) { const a = R(0, 6.28), s = R(2, 13); smoke(p.x + R(-3, 3), p.y + R(-2, 3), p.z + R(-3, 3), Math.cos(a) * s - d.x * 5, R(1, 11), Math.sin(a) * s - d.z * 5, pick([0x1a1816, 0x2c2824, 0x4a443c]), R(3, 6), R(5, 11), 3, .75); }
  for (let i = 0; i < 46 * q; i++) { const s = R(.2, .7) * v * .5, t = i % 2; later(t ? .2 : 0, () => addDebris(p.x + d.x * (t ? 18 : 0) + R(-3, 3), p.y + R(-2, 2), p.z + d.z * (t ? 18 : 0) + R(-3, 3), (t ? d.x : -d.x * .4) * s + R(-9, 9), R(-2, 14), (t ? d.z : -d.z * .4) * s + R(-9, 9), R(.3, 1.5), pick([0x7c858d, 0x4a5058, 0x2a2c30, 0xb8bcc0]))); }
  fireAt(p.x + d.x * 3, p.y - 1, p.z + d.z * 3, 4.5, 40); fireAt(p.x + d.x * 11, p.y - 1, p.z + d.z * 11, 3.5, 30); later(.3, () => sfx.boom(1)); later(1.6, () => sfx.collapse(.5)); shake = 2.4; panic(p.x, p.z, 160);
  if (cam) { let best = null; for (const s of [1, -1]) for (const u of [16, 34, 60]) for (const b of [46, 70, 30]) { const c = new THREE.Vector3(p.x - d.x * b + w.x * s * 26, p.y + u, p.z - d.z * b + w.z * s * 26); if (best || c.y < 4 || jetSolid(c.x, c.y, c.z)) continue; const r = new THREE.Vector3(p.x - d.x * 5 - c.x, p.y - c.y, p.z - d.z * 5 - c.z), L = r.length(); if (rayWall(c, r.normalize(), L) >= L - 4) best = c; } crashCam = { p: p.clone(), c: best || new THREE.Vector3(p.x - d.x * 50, p.y + 50, p.z - d.z * 50), d: d.clone(), t: 0 }; }
}
function crashCamera(dt) { const k = crashCam; k.t += dt; if (camera.parent !== scene) scene.add(camera); camera.position.set(k.c.x - k.d.x * k.t * 2.2, k.c.y + k.t * .8, k.c.z - k.d.z * k.t * 2.2); camera.lookAt(k.p.x, k.p.y + 1, k.p.z); }
