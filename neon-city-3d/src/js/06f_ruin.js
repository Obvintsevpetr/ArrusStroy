// ============================================================
// RUIN: what happens a moment later, fires that keep burning, and a jet that hits a building
// ============================================================
for (const b of KEEPB) if (b.shop) b.onHit = (x, y, z, r) => { // shop windows burst, goods fly off the shelves
  const S = b, R = r * 1.12; if (r < .8) return;
  if (shopGlass[S.shop] && Math.abs(z - S.z1) < r + 1.5 && y < 5 + r) { const g = shopGlass[S.shop]; shopGlass[S.shop] = null; scene.remove(g); for (let i = 0; i < 60; i++) addDebris(R3(S.x0 + .5, S.x1 - .5), R3(.8, 3), S.z1, R3(-2, 2), R3(0, 3), R3(-3, 5), R3(.08, .3), 0x9fc0cc, true); }
  if (S.shop == 'food') for (const it of SHI.food) if (it.m && it.m.visible && Math.hypot(it.x - x, it.y - y, it.z - z) < R) { it.m.visible = false; it.taken = time + 120; if (Math.random() < .25) addDebris(it.x, it.y, it.z, R3(-5, 5), R3(1, 6), R3(-5, 5), .12, pick([0xc02020, 0x20a040, 0xe0b020, 0x2060c0])); } };
// ---------------- things that happen a moment later, and fires that keep burning in a hole ----------------
const laterQ = [], fires = [];
function later(t, fn, heavy) { laterQ.push({ t: time + t, fn, heavy }); }
function fireAt(x, y, z, r, t = 30) { fires.push({ x, y, z, r, t, T: t }); if (fires.length > 10) fires.shift(); }
let heavyT = 0;
function stepAfter(dt) {
  let big1 = false; for (let i = 0; i < laterQ.length; i++) { const q = laterQ[i]; if (time < q.t || q.heavy && (big1 || time < heavyT)) continue; if (q.heavy) { big1 = true; heavyT = time + .06; } laterQ.splice(i--, 1); q.fn(); } // one heavy blast at a time
  for (let i = fires.length - 1; i >= 0; i--) { const f = fires[i]; if ((f.t -= dt) <= 0) { fires.splice(i, 1); continue; } const k = Math.min(1, f.t / 8), D = d2(f.x, f.z, camPos.x, camPos.z); if (D > 900) continue; const n = (QUAL >= 2 ? 34 : 14) * dt * k; for (let q = Math.floor(n + Math.random()); q > 0; q--) { const a = Math.random() * 6.28, e = Math.random() * f.r; GPUP.emit(f.x + Math.cos(a) * e, f.y + R(-.4, .6) * f.r * .5, f.z + Math.sin(a) * e, R(-.6, .6), R(2, 5), R(-.6, .6), pick([0xff9a30, 0xff6a18, 0xffc050]), R(.6, 1.3) * f.r * .32, .4, R(.4, .9), .9, true); if (q % 2) smoke(f.x + Math.cos(a) * e, f.y + f.r * .6, f.z + Math.sin(a) * e, R3(.3, 2), R3(3, 6), R3(-.6, .6), 0x1c1a18, R3(1, 2) * f.r * .4, R3(4, 8), 1.6, .5 * k); } reqLight(f.x, f.y + 1, f.z, 0xff7a30, (4 + Math.sin(time * 17 + i) + Math.sin(time * 29)) * k, f.r * 6, 8); }
}
// ---------------- a jet flies into a building ----------------
let crashCam = null;
const solidBuilding = (x, y, z) => { const b = bldAt(x, z, y) || (inGrid(x, z) ? keepAt(x, z, y) : null); return b && !b.dead && !b.col && y < b.by + b.h + 1 && y > b.by - 1 ? b : null; };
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
