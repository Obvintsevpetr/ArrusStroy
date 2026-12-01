// ============================================================
// FX pools, weapons (viewmodels + hitscan), fishing rod
// ============================================================
const parts = [];
for (let i = 0; i < 180; i++) { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: dotTex, transparent: true, depthWrite: false })); s.visible = false; scene.add(s); parts.push({ s, life: 0 }); }
let partIdx = 0;
function part(x, y, z, vx, vy, vz, col, size, life, grow = 0, grav = 0, add = false) {
  const p = parts[partIdx++ % parts.length];
  p.s.visible = true; p.s.position.set(x, y, z); p.v = [vx, vy, vz]; p.life = p.max = life; p.size = size; p.grow = grow; p.grav = grav;
  p.s.material.color.setHex(col); p.s.material.blending = add ? THREE.AdditiveBlending : THREE.NormalBlending; p.s.scale.set(size, size, 1);
}
function spark(x, y, z, n) { for (let i = 0; i < n; i++) part(x, y, z, R(-4, 4), R(1, 5), R(-4, 4), 0xffdd88, 0.12, R(0.2, 0.4), 0, -12, true); }
function dust(x, y, z, n = 5) { for (let i = 0; i < n; i++) part(x, y, z, R(-1, 1), R(0.5, 2), R(-1, 1), 0x9a9080, R(0.2, 0.35), R(0.4, 0.8), 0.8, -2); }
function bloodFx(x, y, z, n = 12, dx = 0, dz = 0) { for (let i = 0; i < n; i++) part(x, y, z, R(-1.5, 1.5) + dx * 3, R(0, 2.5), R(-1.5, 1.5) + dz * 3, 0x7a0000, R(0.08, 0.18), R(0.4, 0.8), 0, -12); }
function splashFx(x, z, n = 14, s = 1) { for (let i = 0; i < n; i++) part(x, -0.5, z, R(-1, 1) * s, R(1.5, 4) * s, R(-1, 1) * s, 0xdfefff, R(0.08, 0.16), R(0.4, 0.8), 0, -12); }
const decals = []; let decIdx = 0;
const decGeo = new THREE.CircleGeometry(1, 16).rotateX(-Math.PI / 2);
for (let i = 0; i < 80; i++) { const m = new THREE.Mesh(decGeo, new THREE.MeshLambertMaterial({ color: 0x5a0000, transparent: true, opacity: 0.85, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 })); m.visible = false; m.receiveShadow = true; scene.add(m); decals.push(m); }
function decal(x, z, r, col, y = 0.03, grow) { const m = decals[decIdx++ % decals.length]; m.visible = true; m.position.set(x, y, z); m.scale.set(grow ? 0.1 : r, 1, (grow ? 0.1 : r) * R(0.7, 1)); m.userData.target = r; m.userData.grow = grow; m.rotation.y = R(0, 7); m.material.color.setHex(col); return m; }
const tracers = []; let trIdx = 0;
for (let i = 0; i < 24; i++) { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([0, 0, 0, 0, 0, 0], 3)); const l = new THREE.Line(g, new THREE.LineBasicMaterial({ color: 0xffeeaa, transparent: true, toneMapped: false })); l.visible = false; l.frustumCulled = false; scene.add(l); tracers.push({ l, life: 0 }); }
function tracer(a, b) { const t = tracers[trIdx++ % tracers.length]; const p = t.l.geometry.attributes.position; p.setXYZ(0, a.x, a.y, a.z); p.setXYZ(1, b.x, b.y, b.z); p.needsUpdate = true; t.l.visible = true; t.life = 0.06; }
const flashLight = new THREE.PointLight(0xffaa44, 0, 22, 2); scene.add(flashLight);
const casings = []; const casingGeo = new THREE.CylinderGeometry(0.006, 0.006, 0.025, 6).rotateZ(Math.PI / 2), casingMat = phong(0xc8a040, 100, 0xffffff);
for (let i = 0; i < 16; i++) { const m = new THREE.Mesh(casingGeo, casingMat); m.visible = false; scene.add(m); casings.push({ m, v: new THREE.Vector3(), life: 0 }); }
let casIdx = 0;
function ejectCasing(pos, right) { const c = casings[casIdx++ % casings.length]; c.m.position.copy(pos); c.v.set(right.x * R(1.5, 2.5), R(1.5, 2.5), right.z * R(1.5, 2.5)); c.m.visible = true; c.life = 2.5; c.m.scale.setScalar(1); }
const cash = [];
const cashGeo = (() => { const b = new Batch(); b.box(0, 0, 0, 0.42, 0.06, 0.2, 0x2e8b40); b.box(0, 0.035, 0, 0.36, 0.01, 0.15, 0x9fd8a0); return mergeGeos(b.list); })();
function dropCash(x, z, amt) { const m = new THREE.Mesh(cashGeo, vcMat); m.position.set(x, 0.25, z); scene.add(m); cash.push({ m, x, z, amt }); if (cash.length > 40) { scene.remove(cash[0].m); cash.shift(); } }

// ---------------- weapons ----------------
const WEAPONS = {
  pistol: { name: 'Пистолет ПМ', icon: '🔫', mag: 12, dmg: 34, head: 4, rate: 0.2, auto: false, spread: 0.007, pellets: 1, range: 140, recoil: 1, snd: 'pistol', reload: 1.25, oneHand: true, price: 400, ammo: [24, 30], hip: [0.13, -0.135, -0.3] },
  smg: { name: 'ПП «Кедр»', icon: '🔫', mag: 30, dmg: 19, head: 3, rate: 0.072, auto: true, spread: 0.028, pellets: 1, range: 90, recoil: 0.45, snd: 'smg', reload: 1.6, oneHand: true, price: 900, ammo: [60, 50], hip: [0.13, -0.14, -0.32] },
  shotgun: { name: 'Дробовик', icon: '💥', mag: 6, dmg: 13, head: 2, rate: 0.85, auto: false, spread: 0.065, pellets: 9, range: 32, recoil: 2.4, snd: 'shotgun', reload: 2.3, oneHand: false, price: 1400, ammo: [12, 45], hip: [0.15, -0.15, -0.28] },
  rifle: { name: 'Автомат', icon: '🎯', mag: 30, dmg: 31, head: 4, rate: 0.105, auto: true, spread: 0.012, pellets: 1, range: 200, recoil: 0.75, snd: 'rifle', reload: 2.0, oneHand: false, price: 2600, ammo: [60, 80], hip: [0.14, -0.15, -0.3] },
};
const WORDER = ['pistol', 'smg', 'shotgun', 'rifle'];
const gunMetal = phong(0x1b1c1e, 70, 0x666666), gunMetal2 = phong(0x2c2d30, 50, 0x555555), wood = phong(0x6a3d1e, 25, 0x222222), skinM = phong(0x2a2a2e, 30, 0x333333), sleeveM = mat(0x2c3340), polymer = phong(0x141414, 20, 0x222222);
function box(g, m, sx, sy, sz, x, y, z, rx = 0, ry = 0) { const o = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), m); o.position.set(x, y, z); o.rotation.set(rx, ry, 0); g.add(o); return o; }
function cylz(g, m, r, l, x, y, z, seg = 10) { const o = new THREE.Mesh(new THREE.CylinderGeometry(r, r, l, seg).rotateX(Math.PI / 2), m); o.position.set(x, y, z); g.add(o); return o; }
function handAt(g, x, y, z, rx = 0, rz = 0, left) {
  const h = new THREE.Group(); h.position.set(x, y, z); h.rotation.set(rx, 0, rz); g.add(h);
  const palm = new THREE.Mesh(new THREE.SphereGeometry(1, 12, 8).scale(0.026, 0.04, 0.042), skinM); h.add(palm);
  for (let i = 0; i < 4; i++) { const f = new THREE.Mesh(new THREE.CapsuleGeometry(0.0085, 0.03, 3, 6), skinM); f.position.set(left ? 0.024 : -0.024, 0.022 - i * 0.016, -0.018); f.rotation.z = Math.PI / 2; h.add(f); }
  const th = new THREE.Mesh(new THREE.CapsuleGeometry(0.009, 0.03, 3, 6), skinM); th.position.set(left ? -0.03 : 0.03, 0.03, -0.03); th.rotation.x = 1.1; h.add(th);
  const fa = new THREE.Mesh(new THREE.CapsuleGeometry(0.033, 0.32, 3, 10), sleeveM); fa.position.set(left ? -0.04 : 0.04, -0.09, 0.2); fa.rotation.x = 1.2; fa.rotation.z = left ? 0.25 : -0.25; h.add(fa);
  const cuff = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.033, 0.04, 10), skinM); cuff.position.set(left ? -0.012 : 0.012, -0.02, 0.06); cuff.rotation.x = 1.2; h.add(cuff);
  return h;
}
function buildVM(kind) {
  const g = new THREE.Group(), r = { g, kind };
  if (kind == 'pistol') {
    r.slide = new THREE.Group(); g.add(r.slide);
    box(r.slide, gunMetal2, 0.03, 0.032, 0.19, 0, 0.034, -0.06); for (let i = 0; i < 5; i++) box(r.slide, gunMetal, 0.032, 0.026, 0.003, 0, 0.034, 0.02 + i * 0.008);
    box(r.slide, gunMetal, 0.006, 0.008, 0.008, 0, 0.054, -0.15); box(r.slide, gunMetal, 0.018, 0.008, 0.008, 0, 0.054, 0.025);
    box(g, gunMetal, 0.028, 0.024, 0.16, 0, 0.008, -0.05); cylz(g, gunMetal, 0.006, 0.02, 0, 0.034, -0.16);
    const tg = new THREE.Mesh(new THREE.TorusGeometry(0.018, 0.003, 4, 10, Math.PI), gunMetal); tg.rotation.set(0, Math.PI / 2, Math.PI); tg.position.set(0, -0.004, -0.04); g.add(tg);
    box(g, polymer, 0.03, 0.1, 0.045, 0, -0.04, 0.02, 0.28);
    r.mag = box(g, gunMetal, 0.024, 0.08, 0.035, 0, -0.05, 0.022, 0.28); r.mag.visible = false;
    r.handR = handAt(g, 0.002, -0.045, 0.03, 0.28, 0); r.handL = handAt(g, -0.035, -0.05, 0.0, 0.3, 0.6, true);
    r.muzzle = [0, 0.034, -0.17]; r.eject = [0.02, 0.05, -0.02]; r.ads = [0, -0.058, -0.26];
  } else if (kind == 'smg') {
    box(g, gunMetal2, 0.045, 0.06, 0.24, 0, 0.02, -0.06); cylz(g, gunMetal, 0.012, 0.12, 0, 0.025, -0.23); cylz(g, gunMetal2, 0.018, 0.07, 0, 0.025, -0.19, 12);
    box(g, polymer, 0.035, 0.09, 0.045, 0, -0.045, 0.03, 0.2);
    r.mag = box(g, gunMetal, 0.03, 0.16, 0.035, 0, -0.08, -0.08, 0.08);
    box(g, gunMetal, 0.008, 0.02, 0.008, 0, 0.06, -0.15); box(g, gunMetal, 0.025, 0.012, 0.01, 0, 0.058, 0.04);
    box(g, gunMetal, 0.01, 0.01, 0.16, 0.018, 0.0, 0.13); box(g, gunMetal, 0.01, 0.01, 0.16, -0.018, 0.0, 0.13);
    r.handR = handAt(g, 0.002, -0.05, 0.035, 0.2, 0); r.handL = handAt(g, -0.005, -0.07, -0.08, 0.05, 0.2, true);
    r.muzzle = [0, 0.025, -0.3]; r.eject = [0.03, 0.04, -0.05]; r.ads = [0, -0.06, -0.26];
  } else if (kind == 'shotgun') {
    cylz(g, gunMetal, 0.014, 0.62, 0, 0.03, -0.32, 12); cylz(g, gunMetal2, 0.012, 0.46, 0, 0.004, -0.26, 10);
    box(g, gunMetal2, 0.05, 0.065, 0.2, 0, 0.018, 0.02);
    r.pump = new THREE.Group(); g.add(r.pump); const pu = box(r.pump, wood, 0.048, 0.045, 0.17, 0, 0.004, -0.27); for (let i = 0; i < 5; i++) box(r.pump, phong(0x4a2a12, 10), 0.05, 0.003, 0.15, 0, -0.012 + i * 0.008, -0.27);
    box(g, wood, 0.045, 0.1, 0.06, 0, -0.04, 0.1, 0.35); box(g, wood, 0.05, 0.075, 0.3, 0, -0.02, 0.3, 0.12);
    box(g, gunMetal, 0.008, 0.012, 0.008, 0, 0.05, -0.6);
    r.handR = handAt(g, 0.002, -0.04, 0.1, 0.35, 0); r.handL = handAt(g, -0.01, -0.03, -0.27, 0.0, 0.3, true); r.pump.add(r.handL); r.handL.position.set(-0.01, -0.03, -0.27);
    r.muzzle = [0, 0.03, -0.64]; r.eject = [0.03, 0.04, 0.0]; r.ads = [0, -0.055, -0.22];
  } else {
    box(g, gunMetal2, 0.05, 0.065, 0.3, 0, 0.02, -0.02); box(g, gunMetal, 0.046, 0.02, 0.24, 0, 0.06, 0.0);
    box(g, wood, 0.055, 0.055, 0.2, 0, 0.022, -0.27); box(g, wood, 0.045, 0.03, 0.18, 0, 0.06, -0.26);
    cylz(g, gunMetal, 0.009, 0.32, 0, 0.03, -0.48, 10); box(g, gunMetal, 0.012, 0.045, 0.015, 0, 0.058, -0.58); cylz(g, gunMetal, 0.013, 0.05, 0, 0.03, -0.64, 10);
    r.mag = new THREE.Group(); r.mag.position.set(0, -0.02, -0.09); g.add(r.mag);
    for (let i = 0; i < 4; i++) box(r.mag, phong(0x3a2a1a, 30), 0.03, 0.05, 0.05, 0, -0.025 - i * 0.042, -i * 0.016, -0.3 - i * 0.12);
    box(g, polymer, 0.035, 0.09, 0.045, 0, -0.04, 0.07, 0.3); box(g, wood, 0.05, 0.08, 0.28, 0, 0.0, 0.29, 0.05);
    box(g, gunMetal, 0.02, 0.015, 0.015, 0, 0.073, 0.05);
    r.handR = handAt(g, 0.002, -0.045, 0.075, 0.3, 0); r.handL = handAt(g, -0.005, -0.02, -0.27, 0.0, 0.3, true);
    r.muzzle = [0, 0.03, -0.67]; r.eject = [0.03, 0.05, -0.02]; r.ads = [0, -0.068, -0.24];
  }
  g.traverse(o => { if (o.isMesh) { o.castShadow = false; o.renderOrder = 5; } });
  g.scale.setScalar(0.88); g.visible = false; camera.add(g);
  return r;
}
const VM = {}; for (const k of WORDER) VM[k] = buildVM(k);
const muzzle = new THREE.Sprite(new THREE.SpriteMaterial({ map: dotTex, color: 0xffc860, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
muzzle.visible = false; camera.add(muzzle);
const vmState = { draw: 0, recoil: 0, kick: 0, reloadT: 0, pumpT: 0, ads: 0, sway: [0, 0], swayV: [0, 0], lastA: 0, lastP: 0 };

// ---------------- hitscan ----------------
const _o = new THREE.Vector3(), _d = new THREE.Vector3(), _e = new THREE.Vector3(), _t = new THREE.Vector3();
function rayWall(o, d, maxD) {
  let lastCell = -1;
  for (let t = 0.2; t < maxD; t += 0.2) {
    const x = o.x + d.x * t, y = o.y + d.y * t, z = o.z + d.z * t;
    if (y < 0) return t;
    const c = cg(x, z); if ((c == 1) && y < hg(x, z)) return t;
    const cell = Math.floor(x) * 4000 + Math.floor(z);
    if (cell != lastCell) { lastCell = cell; for (const p of polesNear(x, z)) if (y < p.h && d2(x, z, p.x, p.z) < p.r * 0.8) return t; }
  }
  return maxD;
}
function rayPed(o, d, p) {
  const sc = p.m.look.scale || 1;
  // head sphere
  const hx = p.x, hy = (p.ducked ? 0.9 : 1.63) * sc, hz = p.z;
  const ox = o.x - hx, oy = o.y - hy, oz = o.z - hz, b = ox * d.x + oy * d.y + oz * d.z, c = ox * ox + oy * oy + oz * oz - 0.15 * 0.15, disc = b * b - c;
  let best = null;
  if (disc > 0) { const t = -b - Math.sqrt(disc); if (t > 0) best = { t, head: true }; }
  const dx = p.x - o.x, dz = p.z - o.z, dd = d.x * d.x + d.z * d.z; if (dd > 1e-6) {
    const t = (dx * d.x + dz * d.z) / dd; if (t > 0) { const cx = o.x + d.x * t - p.x, cz = o.z + d.z * t - p.z; const rr = 0.27 * sc; if (cx * cx + cz * cz < rr * rr) { const y = o.y + d.y * t; if (y > 0 && y < (p.ducked ? 0.85 : 1.48) * sc && (!best || t < best.t)) best = { t, head: false }; } }
  }
  return best;
}
function rayCar(o, d, c) {
  const ca = Math.cos(c.a), sa = Math.sin(c.a), ox = o.x - c.x, oz = o.z - c.z;
  const lo = [ox * ca + oz * sa, o.y, -ox * sa + oz * ca], ld = [d.x * ca + d.z * sa, d.y, -d.x * sa + d.z * ca];
  const mn = [-c.L / 2, 0.15, -c.Wd / 2], mx = [c.L / 2, c.type == 'van' ? 2.0 : c.type == 'sport' ? 1.15 : 1.45, c.Wd / 2]; let t0 = 0, t1 = 1e9;
  for (let i = 0; i < 3; i++) { if (Math.abs(ld[i]) < 1e-8) { if (lo[i] < mn[i] || lo[i] > mx[i]) return null; continue; } let a = (mn[i] - lo[i]) / ld[i], b = (mx[i] - lo[i]) / ld[i]; if (a > b) [a, b] = [b, a]; t0 = Math.max(t0, a); t1 = Math.min(t1, b); if (t0 > t1) return null; }
  return t0;
}
function castRay(o, d, range, ignoreCar) {
  let best = rayWall(o, d, range), hit = null;
  for (const p of peds) { if (p.dead || p.m.g.visible === false && d2(p.x, p.z, o.x, o.z) > 120) continue; if (Math.abs(p.x - o.x) > best + 1 || Math.abs(p.z - o.z) > best + 1) continue; const r = rayPed(o, d, p); if (r && r.t < best) { best = r.t; hit = { p, head: r.head }; } }
  for (const c of cars) { if (c === ignoreCar || c.wreck) continue; if (d2(c.x, c.z, o.x, o.z) > best + 4) continue; const t = rayCar(o, d, c); if (t !== null && t < best && t > 0.3) { best = t; hit = { c }; } }
  if (NET.active) { const rr = rayRemotes(o, d, best); if (rr.hit) { best = rr.best; hit = rr.hit; } }
  return { t: best, hit };
}
// ---------------- fishing rod viewmodel ----------------
const rod = (() => {
  const g = new THREE.Group(), cork = canvasTex(32, 64, c => { c.fillStyle = '#b88a5a'; c.fillRect(0, 0, 32, 64); for (let i = 0; i < 120; i++) { c.fillStyle = `rgba(${Math.random() < .5 ? '90,60,30' : '230,200,160'},.5)`; c.fillRect(Math.random() * 32, Math.random() * 64, 2, 1); } }, true);
  const corkM = new THREE.MeshLambertMaterial({ map: cork }), blankM = phong(0x1a3a5a, 90, 0xaaaaaa), chromeM = phong(0xcccccc, 150, 0xffffff), reelM = phong(0x2a2a2a, 80, 0x888888), goldM = phong(0xc8a040, 120, 0xffffff);
  cylz(g, corkM, 0.016, 0.26, 0, 0, 0.1, 12); cylz(g, phong(0x111111, 30), 0.02, 0.025, 0, 0, 0.235, 12); cylz(g, chromeM, 0.013, 0.08, 0, 0, -0.065, 12);
  // reel under the rod
  const reel = new THREE.Group(); reel.position.set(0, -0.055, -0.04); g.add(reel);
  box(reel, reelM, 0.012, 0.05, 0.03, 0, 0.03, 0);
  const body = new THREE.Mesh(new THREE.SphereGeometry(1, 12, 8).scale(0.028, 0.03, 0.04), reelM); body.position.set(0, -0.005, 0.01); reel.add(body);
  const spool = cylz(reel, goldM, 0.022, 0.035, 0, -0.005, -0.035, 14); cylz(reel, phong(0xe0e0f0, 40), 0.019, 0.03, 0, -0.005, -0.036, 14);
  const bail = new THREE.Mesh(new THREE.TorusGeometry(0.026, 0.0025, 4, 14, Math.PI), chromeM); bail.position.set(0, -0.005, -0.05); bail.rotation.y = Math.PI / 2; reel.add(bail);
  const crank = new THREE.Group(); crank.position.set(0.032, -0.005, 0.01); reel.add(crank);
  box(crank, chromeM, 0.006, 0.055, 0.008, 0.004, -0.025, 0); const knob = new THREE.Mesh(new THREE.CylinderGeometry(0.009, 0.009, 0.022, 8).rotateZ(Math.PI / 2), polymer); knob.position.set(0.016, -0.05, 0); crank.add(knob);
  // blank segments (bendable chain)
  const segs = []; let parent = g, r = 0.0095; const lens = [0.32, 0.32, 0.3, 0.28, 0.26, 0.22];
  const startZ = -0.1;
  for (let i = 0; i < lens.length; i++) {
    const s = new THREE.Group(); s.position.set(0, 0, i == 0 ? startZ : -lens[i - 1]); parent.add(s);
    const r1 = r * 0.72, cyl = new THREE.Mesh(new THREE.CylinderGeometry(r1, r, lens[i], 8).rotateX(-Math.PI / 2).translate(0, 0, -lens[i] / 2), blankM); s.add(cyl);
    const guide = new THREE.Mesh(new THREE.TorusGeometry(0.006 + r * 0.6, 0.0012, 4, 10), chromeM); guide.position.set(0, -r - 0.008, -lens[i] * 0.9); s.add(guide);
    box(s, chromeM, 0.002, 0.008, 0.002, 0, -r - 0.003, -lens[i] * 0.9);
    segs.push(s); parent = s; r = r1;
  }
  const tip = new THREE.Object3D(); tip.position.set(0, 0, -lens[lens.length - 1]); parent.add(tip);
  const hand = handAt(g, 0.0, -0.03, 0.04, 0.1, 0); const handL = handAt(g, 0.045, -0.08, 0.01, 0.5, -0.4, true); handL.visible = false;
  g.traverse(o => { if (o.isMesh) o.renderOrder = 5; });
  g.visible = false; camera.add(g);
  return { g, segs, tip, crank, handL, spool };
})();
const bobber = (() => { const g = new THREE.Group(); const a = new THREE.Mesh(new THREE.SphereGeometry(0.06, 10, 6, 0, Math.PI * 2, 0, Math.PI / 2), mat(0xff2222)); g.add(a); const b = new THREE.Mesh(new THREE.SphereGeometry(0.06, 10, 6, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2), mat(0xffffff)); g.add(b); const s = new THREE.Mesh(new THREE.CylinderGeometry(0.008, 0.008, 0.14, 5), mat(0xffd000)); s.position.y = 0.09; g.add(s); g.visible = false; scene.add(g); return g; })();
const LINE_N = 24, fishLineG = new THREE.BufferGeometry(); fishLineG.setAttribute('position', new THREE.Float32BufferAttribute(new Array(LINE_N * 3).fill(0), 3));
const fishLine = new THREE.Line(fishLineG, new THREE.LineBasicMaterial({ color: 0xeeeeee, transparent: true, opacity: 0.7 })); fishLine.frustumCulled = false; fishLine.visible = false; scene.add(fishLine);
const ripples = []; for (let i = 0; i < 5; i++) { const m = new THREE.Mesh(new THREE.RingGeometry(0.8, 1, 24).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0, depthWrite: false })); m.visible = false; scene.add(m); ripples.push({ m, life: 0 }); }
let ripIdx = 0;
function ripple(x, z, s = 1) { const r = ripples[ripIdx++ % ripples.length]; r.m.position.set(x, -0.57, z); r.life = 1.2; r.s = s; r.m.visible = true; }
const FISH = [['Старый ботинок', 1, 8, 0x4a3a2a], ['Карась', 15, 30, 0xc8a040], ['Окунь', 25, 25, 0x7a9a40], ['Лещ', 40, 15, 0xa0a090], ['Щука', 70, 12, 0x5a7a4a], ['Сом', 150, 7, 0x4a4a50], ['Осётр', 300, 2.5, 0x6a6a70], ['Золотая рыбка', 777, 0.5, 0xffb020]];
function makeFish(col, size, boot) {
  const g = new THREE.Group();
  if (boot) { box(g, mat(0x3a2a1a), 0.12, 0.18, 0.1, 0, 0, 0); box(g, mat(0x3a2a1a), 0.22, 0.07, 0.1, 0.05, -0.06, 0); }
  else {
    const m = phong(col, 80, 0xaaaaaa), belly = phong(new THREE.Color(col).lerp(new THREE.Color(0xffffff), 0.6).getHex(), 60);
    const b = new THREE.Mesh(new THREE.SphereGeometry(1, 14, 10).scale(0.06, 0.2, 0.035), m); g.add(b);
    const bl = new THREE.Mesh(new THREE.SphereGeometry(1, 12, 8).scale(0.052, 0.17, 0.03), belly); bl.position.set(0.012, 0, 0); g.add(bl);
    const tail = new THREE.Mesh(new THREE.ShapeGeometry(new THREE.Shape([new THREE.Vector2(0, 0), new THREE.Vector2(-0.07, -0.1), new THREE.Vector2(0.07, -0.1)])), new THREE.MeshPhongMaterial({ color: col, side: THREE.DoubleSide })); tail.position.y = -0.18; tail.rotation.y = Math.PI / 2; g.add(tail);
    const fin = new THREE.Mesh(new THREE.ShapeGeometry(new THREE.Shape([new THREE.Vector2(0, 0.06), new THREE.Vector2(0.05, -0.04), new THREE.Vector2(0, -0.06)])), new THREE.MeshPhongMaterial({ color: col, side: THREE.DoubleSide })); fin.position.set(-0.055, 0, 0); fin.rotation.y = Math.PI / 2; g.add(fin);
    for (const s of [-1, 1]) { const e = new THREE.Mesh(new THREE.SphereGeometry(0.011, 8, 6), mat(0x111111)); e.position.set(0.02, 0.15, s * 0.03); g.add(e); }
  }
  g.scale.setScalar(size); g.traverse(o => { if (o.isMesh) o.renderOrder = 6; });
  return g;
}
let fishModel = null;
