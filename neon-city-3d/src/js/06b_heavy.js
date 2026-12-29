// ============================================================
// HEAVY WEAPONS: launcher, charges, sledgehammer, projectiles, tank; world explosions
// ============================================================
Object.assign(WEAPONS, {
  rocket: { name: 'Гранатомёт «Гром»', icon: '🚀', mag: 1, dmg: 0, head: 1, rate: 0.6, auto: false, spread: 0.004, pellets: 1, range: 300, recoil: 3, snd: 'launch', reload: 1.5, oneHand: false, price: 3200, ammo: [5, 200], hip: [0.21, -0.17, -0.12], heavy: 'rocket', r: 2.7 },
  c4: { name: 'Взрывчатка', icon: '🧨', mag: 6, dmg: 0, head: 1, rate: 0.4, auto: false, spread: 0, pellets: 1, range: 4, recoil: 0.6, snd: 'click', reload: 0.8, oneHand: false, price: 1500, ammo: [6, 250], hip: [0.13, -0.16, -0.33], heavy: 'c4', r: 4.4 },
  hammer: { name: 'Кувалда', icon: '🔨', mag: 1, dmg: 90, head: 1, rate: 0.55, auto: true, spread: 0, pellets: 1, range: 2.8, recoil: 0, snd: 'whoosh', reload: 0, oneHand: false, price: 250, ammo: [0, 0], hip: [0.2, -0.24, -0.36], heavy: 'hammer', r: 0.6 },
});
WORDER.push('rocket', 'c4', 'hammer');
{
  const mk = (kind, f) => { const g = new THREE.Group(), r = { g, kind, muzzle: [0, 0, -0.4], eject: [0, 0, 0], ads: [0, -0.07, -0.2] }; f(g, r); g.traverse(o => { if (o.isMesh) { o.castShadow = false; o.renderOrder = 5; } }); g.scale.setScalar(kind == 'rocket' ? .8 : .88); g.visible = false; camera.add(g); VM[kind] = r; };
  const olive = stdMat({ color: 0x3c4430, roughness: 0.6, metalness: 0.2 }), black = phong(0x16171a, 40), red = stdMat({ color: 0xa02a18, roughness: 0.6 }), steel = stdMat({ color: 0x8a9098, roughness: 0.35, metalness: 0.9 });
  mk('rocket', (g, r) => {
    cylz(g, olive, 0.05, 0.95, 0, 0.03, -0.1, 20); cylz(g, black, 0.058, 0.07, 0, 0.03, -0.56, 20); cylz(g, black, 0.066, 0.1, 0, 0.03, 0.4, 20); cylz(g, black, 0.053, 0.03, 0, 0.03, -0.3, 20);
    r.tipG = new THREE.Group(); g.add(r.tipG); const tip = new THREE.Mesh(new THREE.ConeGeometry(0.042, 0.13, 16).rotateX(-Math.PI / 2), red); tip.position.set(0, 0.03, -0.65); r.tipG.add(tip); r.mag = r.tipG;
    box(g, black, 0.035, 0.09, 0.04, 0, -0.055, -0.03, 0.25); box(g, black, 0.03, 0.08, 0.035, 0, -0.05, -0.27, 0.1); box(g, black, 0.02, 0.06, 0.1, -0.055, 0.09, -0.12); const len = new THREE.Mesh(new THREE.CircleGeometry(0.018, 14), stdMat({ color: 0x4060a0, roughness: 0.05, metalness: 0.6 })); len.position.set(-0.055, 0.095, -0.069); g.add(len);
    r.handR = handAt(g, 0.002, -0.065, -0.03, 0.25, 0); r.handL = handAt(g, -0.005, -0.06, -0.27, 0.1, 0.3, true); r.muzzle = [0, 0.03, -0.75]; r.ads = [0.055, -0.1, -0.16];
  });
  mk('c4', (g, r) => { r.mag = new THREE.Group(); g.add(r.mag); const M = r.mag; for (let i = 0; i < 3; i++) box(M, stdMat({ color: 0xb08a50, roughness: 0.8 }), 0.03, 0.05, 0.15, -0.032 + i * 0.032, 0.03, -0.1); box(M, black, 0.1, 0.012, 0.016, 0, 0.056, -0.06); box(M, black, 0.1, 0.012, 0.016, 0, 0.056, -0.14); box(M, black, 0.05, 0.02, 0.05, 0, 0.066, -0.1); box(M, bmat(0xff2010, { toneMapped: false }), 0.008, 0.008, 0.008, 0.012, 0.08, -0.09); r.handR = handAt(g, 0.02, -0.02, -0.06, 0.4, 0); r.ads = r.muzzle = [0.1, -0.12, -0.3]; });
  mk('hammer', (g, r) => { r.sw = new THREE.Group(); g.add(r.sw); const wd = stdMat({ color: 0xffffff }, { layer: M_WOOD }); const h = new THREE.Mesh(new THREE.CylinderGeometry(0.014, 0.017, 0.8, 10), wd); h.position.set(0, 0.18, 0); r.sw.add(h); box(r.sw, steel, 0.075, 0.09, 0.2, 0, 0.56, 0); box(r.sw, stdMat({ color: 0x30343a, roughness: 0.6, metalness: 0.7 }), 0.08, 0.095, 0.1, 0, 0.56, 0); r.handR = handAt(r.sw, 0, 0.0, 0, 0.1, 0); r.handL = handAt(r.sw, 0, -0.13, 0.0, 0.1, 0, true); });
}
// ---------------- explosion in the world ----------------
let shotNo = 0;
let boomLoad = 0, boomT = 0;
function explodeAt(x, y, z, r, byPlayer, o = {}) {
  if (!isFinite(x + y + z + r)) return; const pd = Math.hypot(player.x - x, player.y + 1 - y, player.z - z), v = clamp(1.15 - pd / 170, 0.08, 1), big_ = r / 2.7;
  boomLoad = Math.min(8, Math.max(0, boomLoad - (time - boomT) * 5)) + 1; boomT = time; // many blasts at once share one budget of smoke and sparks
  sfx.boom(v); if (y < 1.2) decal(x, z, r * 1.3, 0x0a0a0a, floorAt(x, z, y) + 0.02);
  const q = (QUAL >= 2 ? 1 : 0.55) / Math.max(1, boomLoad * .5);
  for (let i = 0; i < 26 * q; i++) { const a = R3(0, 6.28), e = R3(-.4, 1.2), s = R3(2, 9) * big_; emitP(x, y, z, Math.cos(a) * s, Math.sin(e) * s + 1, Math.sin(a) * s, pick([0xffc860, 0xff8a30, 0xff5a18]), R3(1, 2.4) * big_, R3(.25, .7), 3.2, 0, 2, .9, .9); }
  for (let i = 0; i < 34 * q; i++) { const a = R3(0, 6.28), s = R3(1, 7) * big_; smoke(x + R3(-.6, .6), y + R3(-.3, .6), z + R3(-.6, .6), Math.cos(a) * s, R3(.5, 4.5) * big_, Math.sin(a) * s, pick([0x3a3632, 0x56504a, 0x8a8278]), R3(1.1, 2.4) * big_, R3(1.6, 4.4), 1.7, .62); }
  for (let i = 0; i < 40 * q; i++) part(x, y, z, R3(-16, 16), R3(-4, 16), R3(-16, 16), 0xffd080, R3(.06, .14), R3(.4, 1.1), 0, -13, true);
  flashLight.position.set(x, y + .6, z); flashLight.intensity = 9 * big_;
  if (pd < 45) { shake = Math.max(shake, 1.1 * (1 - pd / 45) * big_); PU.dust.value = Math.max(PU.dust.value, 0); }
  blastWorld(x, y, z, r, o); rocks.blast(x, y, z, r * 1.7); shards.blast(x, y, z, r * 1.7);
  const kr = r * 2.3;
  for (const p of peds) if (!p.dead && Math.hypot(p.x - x, (p.y || 0) + 1 - y, p.z - z) < kr) { killPed(p, byPlayer, p.x - x, p.z - z); }
  for (const c of cars) if (!c.wreck) { const d = Math.hypot(c.x - x, (c.y || 0) + .8 - y, c.z - z); if (d < kr + 1.5 && d > .1) { c.hp -= (c.type == 'tank' ? 45 : 130) * (1 - d / (kr + 2.5)); const k = 7 * (1 - d / (kr + 1.5)); c.kx = clamp((c.kx || 0) + (c.x - x) / d * k, -14, 14); c.kz = clamp((c.kz || 0) + (c.z - z) / d * k, -14, 14); c.vyk = 3.5 * (1 - d / (kr + 1.5)); } }
  if (pd < kr + 1 && !player.dead) hurt((player.car ? player.car.type == 'tank' ? 4 : 22 : 70) * (1 - pd / (kr + 1.6)));
  panic(x, z, 70); if (byPlayer && !o.remote) netBoom(x, y, z, r);
}
// ---------------- projectiles ----------------
const shells = []; const shellGeo = new THREE.CylinderGeometry(0.03, 0.05, 0.4, 8).rotateX(Math.PI / 2), shellMat = stdMat({ color: 0x3c4430, roughness: .5, emissive: 0xff7020, emissiveIntensity: .6 });
function launch(pos, dir, speed, r, own, drop = 2.2) { const m = new THREE.Mesh(shellGeo, shellMat); m.position.copy(pos); m.lookAt(pos.x + dir.x, pos.y + dir.y, pos.z + dir.z); scene.add(m); shells.push({ m, v: dir.clone().multiplyScalar(speed), r, own, t: 0, drop, d: new THREE.Vector3() }); }
function stepShells(dt) {
  for (let i = shells.length - 1; i >= 0; i--) {
    const s = shells[i], p = s.m.position; s.t += dt; s.v.y -= s.drop * dt; if (s.home && !s.home.removed && s.t > .15) { const h = s.home, L = s.v.length(), w = new THREE.Vector3(h.x - p.x, (h.y || 0) + 1 - p.y, h.z - p.z).setLength(L); s.v.lerp(w, Math.min(1, dt * 4)).setLength(L); } if (s.big) for (let q = 0; q < (QUAL ? 5 : 2); q++) GPUP.emit(p.x + s.v.x * dt * q / 5, p.y + s.v.y * dt * q / 5, p.z + s.v.z * dt * q / 5, R3(-.5, .5), R3(-.3, .6), R3(-.5, .5), 0xe0dcd6, .7, 2.6, R3(1.4, 2.6), .5); const len = s.v.length() * dt; s.d.copy(s.v).normalize();
    const hit = castRay(p, s.d, len + .3, player.car); let boom = hit.t < len + .25 || hit.hit;
    if (!boom && cg(p.x + s.v.x * dt, p.z + s.v.z * dt) == 2 && p.y + s.v.y * dt < -.5) { splashFx(p.x, p.z, 40, 2.2); s.gone = 1; sfx.splash(1); }
    const step = boom ? Math.max(0, hit.t - .05) : len; for (let k = 0; k < 3; k++) smoke(p.x + s.d.x * step * k / 3, p.y + s.d.y * step * k / 3, p.z + s.d.z * step * k / 3, R3(-.3, .3), R3(-.1, .5), R3(-.3, .3), 0xb8b4ae, .22, R3(.7, 1.5), .7, .35);
    p.addScaledVector(s.d, step); part(p.x, p.y, p.z, 0, 0, 0, 0xffa040, .8, .06, 0, 0, true); reqLight(p.x, p.y, p.z, 0xff9040, 3, 14, 6);
    if (boom) explodeAt(p.x + s.d.x * .35, p.y + s.d.y * .35, p.z + s.d.z * .35, s.r, s.own, { dx: s.d.x, dz: s.d.z });
    if (boom || s.gone || s.t > 6) { scene.remove(s.m); shells.splice(i, 1); }
  }
}
// ---------------- charges ----------------
const charges = []; const chargeGeo = (() => { const b = new Batch(); for (let i = 0; i < 3; i++) b.box(-.09 + i * .09, 0, 0, .08, .3, .1, 0xb08a50); b.box(0, 0, .06, .16, .1, .03, 0x111111); return mergeGeos(b.list); })();
function placeCharge() { camera.getWorldPosition(_o); camera.getWorldDirection(_d); const h = castRay(_o, _d, 4.5, player.car); if (h.t >= 4.4 && !h.hit) { toast('Подойди к стене, чтобы прикрепить заряд'); return false; } const m = new THREE.Mesh(chargeGeo, vcMat); m.position.copy(_o).addScaledVector(_d, h.t - .08); m.lookAt(_o); m.castShadow = true; scene.add(m); charges.push({ m, d: _d.clone() }); sfx.plant(); if (charges.length == 1) toast(isTouch ? 'Заряд установлен. Кнопка 💥 — подрыв' : 'Заряд установлен. G — подрыв'); if (charges.length > 12) scene.remove(charges.shift().m); return true; }
function detonate() { if (!charges.length) return; sfx.click(); const L = charges.splice(0); L.forEach((c, i) => setTimeout(() => { const p = c.m.position; scene.remove(c.m); explodeAt(p.x + c.d.x * .5, p.y + c.d.y * .3, p.z + c.d.z * .5, WEAPONS.c4.r, true, { dx: c.d.x, dz: c.d.z }); }, 80 + i * 170)); }
// ---------------- hammer ----------------
let hamT = 0;
function swingHammer() { hamT = .5; sfx.whoosh(); setTimeout(() => { if (player.dead || curW() != 'hammer') return; camera.getWorldPosition(_o); camera.getWorldDirection(_d); const h = castRay(_o, _d, 2.9, null); if (h.t > 2.85 && !h.hit) return; _e.copy(_o).addScaledVector(_d, h.t); shake = Math.max(shake, .16); sfx.smash(); if (h.hit && h.hit.rp) netHit(h.hit.rp.id, 60, false); else if (h.hit && h.hit.p) damagePed(h.hit.p, 90, false, _d.x, _d.z, true); else if (h.hit && h.hit.c) { h.hit.c.hp -= 14; spark(_e.x, _e.y, _e.z, 8); } else { const X = _e.x + _d.x * .2, Y = _e.y + _d.y * .2, Z = _e.z + _d.z * .2, b = bldAt(X, Z); if (b && !b.dead) { carve(b, X, Y, Z, .62, { small: true, glass: 1.8, dx: _d.x, dz: _d.z }); netCarve(X, Y, Z, .62); } dust(_e.x, _e.y, _e.z, 6); } }, 210); }
// bullets chip masonry and shatter panes
function bulletWall(p, d, k) {
  const X = p.x + d.x * .12, Y = p.y + d.y * .12, Z = p.z + d.z * .12, b = bldAt(X, Z, Y) || (inGrid(X, Z) ? keepAt(X, Z, Y) : null); if (!b || b.dead || b.col || Y > b.by + b.h) return false;
  const v = getVox(b, Math.floor((X - b.x0) / VX), Math.floor((Y - b.by) / VX), Math.floor((Z - b.z0) / VX));
  if (v == V_GLASS) { carve(b, X, Y, Z, .22, { small: true, glass: 3.2, dx: d.x, dz: d.z, noCollapse: true }); netCarve(X, Y, Z, .22); return true; }
  smoke(p.x - d.x * .1, p.y, p.z - d.z * .1, -d.x * 1.2, .4, -d.z * 1.2, 0xb0a698, .22, .8, 1, .4); for (let i = 0; i < 3; i++) addDebris(p.x - d.x * .1, p.y, p.z - d.z * .1, -d.x * R3(1, 4) + R3(-1, 1), R3(0, 2.5), -d.z * R3(1, 4) + R3(-1, 1), R3(.03, .08), 0xa8a095);
  if ((k == 'rifle' && ++shotNo % 2 == 0) || k == 'shotgun') { carve(b, X, Y, Z, .24, { small: true, glass: 1, noCollapse: true, dx: d.x, dz: d.z }); netCarve(X, Y, Z, .24); } return true;
}
// ---------------- tank ----------------
CAR_TYPES.tank = { L: 6.2, Wd: 3.1, maxV: 14, acc: 7, hp: 900, eye: [-0.3, 2.95, 0.55] };
function makeTankMesh() {
  const g = new THREE.Group(), body = new THREE.Group(); g.add(body); const pm = cachedMat('camo', () => patchStd(new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: .75, metalness: .1 }), { id: 'camo', body: '{ float n=fbm2(vOP.xz*.9+vOP.y*.7),m=fbm2(vOP.zx*1.3+7.+vOP.y); vec3 c=vec3(.115,.125,.065); c=mix(c,vec3(.055,.065,.038),smoothstep(.50,.53,n)); c=mix(c,vec3(.17,.14,.085),smoothstep(.56,.59,m)); float d=smoothstep(1.5,.4,vOP.y)*.6; diffuseColor.rgb=mix(c*(.85+.3*vnoise(vOP.xz*14.+vOP.y*9.)),vec3(.16,.13,.09),d*fbm2(vOP.xz*3.)); g_rough=.72; }' })), dk = 0x26282a;
  const ex = (pts, d, z) => { const e = new THREE.ExtrudeGeometry(new THREE.Shape(pts.map(p => new THREE.Vector2(...p))), { depth: d, bevelEnabled: true, bevelThickness: .04, bevelSize: .04, bevelSegments: 2 }); e.translate(0, 0, z); return e; };
  const paint = new THREE.Mesh(mergeGeos([ex([[-2.9, .75], [2.5, .55], [3.05, 1.0], [1.7, 1.52], [-2.9, 1.5]], 1.9, -.95), ex([[-3.0, 1.12], [2.9, 1.12], [2.6, 1.5], [-3.0, 1.5]], .62, .95), ex([[-3.0, 1.12], [2.9, 1.12], [2.6, 1.5], [-3.0, 1.5]], .62, -1.57)]), pm); paint.castShadow = paint.receiveShadow = true; body.add(paint);
  const t = new Batch(); for (const s of [-1, 1]) { for (let i = 0; i < 7; i++) { const w = new THREE.CylinderGeometry(.36, .36, .4, 18).rotateX(Math.PI / 2); w.translate(-2.34 + i * .78, .47, s * 1.25); t.add(w, dk); const h = new THREE.CylinderGeometry(.16, .16, .46, 12).rotateX(Math.PI / 2); h.translate(-2.34 + i * .78, .47, s * 1.25); t.add(h, 0x5a6048); } const A1 = 5.0, A2 = Math.PI * .45, NL = 62, LT = (A1 + A2) * 2; for (let i = 0; i < NL; i++) { const u = i / NL * LT; let x, y, r = 0; if (u < A1) { x = -2.5 + u; y = .05; } else if (u < A1 + A2) { const a = (u - A1) / .45; x = 2.5 + Math.sin(a) * .45; y = .5 - Math.cos(a) * .45; r = a; } else if (u < A1 * 2 + A2) { x = 2.5 - (u - A1 - A2); y = .95; } else { const a = (u - A1 * 2 - A2) / .45; x = -2.5 - Math.sin(a) * .45; y = .5 + Math.cos(a) * .45; r = a; } t.box(x, y, s * 1.25, .17, .06, .6, i % 2 ? 0x24262a : 0x303338, 0, r); } }
  t.box(-3.0, 1.1, 0, .1, .3, 1.6, dk); for (const s of [-1, 1]) { t.cyl(-3.05, 1.3, s * .7, .08, .08, .5, 8, 0x444444); t.box(1.2, 1.56, s * 1.25, .9, .14, .5, 0x4a5040); t.box(-1.6, 1.62, s * 1.25, 1.2, .26, .5, 0x4a5040); }
  const trim = new THREE.Mesh(mergeGeos(t.list), vcPhong); trim.castShadow = true; body.add(trim);
  const tur = new THREE.Group(); tur.position.set(-.1, 1.55, 0); body.add(tur);
  const tg = [ex([[-1.5, 0], [1.25, 0], [1.45, .3], [.9, .74], [-1.35, .74], [-1.6, .4]], 1.5, -.75)]; const c1 = new THREE.CylinderGeometry(.34, .36, .18, 18); c1.translate(-.35, .84, .4); tg.push(c1); const tm = new THREE.Mesh(mergeGeos(tg), pm); tm.castShadow = true; tur.add(tm);
  const gun = new THREE.Group(); gun.position.set(1.25, .38, 0); tur.add(gun); const gb = []; const cy = (r0, r1, l, x) => { const q = new THREE.CylinderGeometry(r1, r0, l, 16).rotateZ(-Math.PI / 2); q.translate(x, 0, 0); gb.push(q); }; cy(.2, .16, .6, .25); cy(.105, .085, 3.4, 2.1); cy(.14, .14, .4, 2.6); cy(.12, .12, .28, 3.75); const gm = new THREE.Mesh(mergeGeos(gb), pm); gm.castShadow = true; gun.add(gm);
  const hl = new THREE.Mesh(mergeGeos([-1, 1].map(s => new THREE.SphereGeometry(.09, 10, 8).translate(2.86, 1.2, s * 1.1))), headMat); body.add(hl); const tailM = new THREE.MeshBasicMaterial({ color: 0x701010, toneMapped: false }); body.add(new THREE.Mesh(mergeGeos([-1, 1].map(s => new THREE.BoxGeometry(.04, .1, .2).translate(-3.06, 1.36, s * 1.3))), tailM));
  scene.add(g); const inter = new THREE.Group(); return { g, body, paint, glass: new THREE.Object3D(), hl, tailM, inter, wheels: [], bar: null, sw: new THREE.Group(), needles: [new THREE.Object3D(), new THREE.Object3D()], eye: new THREE.Vector3(...CAR_TYPES.tank.eye), driver: null, paintM: pm, turret: tur, gun };
}
let tankCd = 0;
function aimPoint(range = 220) { camera.getWorldPosition(_o); camera.getWorldDirection(_d); const skip = player.car && camMode == 1 ? 9 : 0; _o.addScaledVector(_d, skip); const h = castRay(_o, _d, range, player.car); return _o.clone().addScaledVector(_d, h.t); }
function tankFire(c) { if (tankCd > 0) return; tankCd = 1.3; const m = new THREE.Vector3(4.05, 0, 0); c.m.gun.localToWorld(m); const d = aimPoint().sub(m); if (d.lengthSq() < 9) d.set(1, 0, 0).applyQuaternion(c.m.gun.getWorldQuaternion(new THREE.Quaternion())); d.normalize(); launch(m, d, 95, 3.3, true, 1.2); c.recoil = 1; shake = .5; c.v -= 1.2 * Math.cos(angDiff(Math.atan2(d.z, d.x), c.a)); sfx.cannon(); flashLight.position.copy(m); flashLight.intensity = 9; for (let i = 0; i < 16; i++) { const s = R3(2, 12); smoke(m.x, m.y, m.z, d.x * s + R3(-2, 2), d.y * s + R3(0, 1.5), d.z * s + R3(-2, 2), 0x9a948a, R3(.5, 1), R3(.8, 2.2), 1.6, .5); } for (let i = 0; i < 8; i++) emitP(m.x, m.y, m.z, d.x * R3(4, 16), d.y * 8, d.z * R3(4, 16), 0xffb050, R3(.6, 1.4), R3(.06, .16), 3, 0, 2, 1, .9); panic(m.x, m.z, 60); }
function stepTank(c, dt) { if (!c.m.turret) return; if (c === player.car) { tankCd -= dt; const ty = angDiff(c.a + player.look, c.a), cur = c.tur || 0; c.tur = cur + clamp(angDiff(ty, cur), -2.2 * dt, 2.2 * dt); const p = aimPoint(), m = c.m.gun.getWorldPosition(new THREE.Vector3()), el = Math.atan2(p.y - m.y, Math.max(3, Math.hypot(p.x - m.x, p.z - m.z))); c.elev = smooth(c.elev || 0, clamp(el, -.14, .75), 7, dt); } c.m.turret.rotation.y = -(c.tur || 0); c.m.gun.rotation.z = c.elev || 0; c.recoil = Math.max(0, (c.recoil || 0) - dt * 2.4); c.m.gun.position.x = 1.25 - c.recoil * c.recoil * .45; }
