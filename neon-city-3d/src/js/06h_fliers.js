// ============================================================
// FLYING CARS: people of the bay city drive above its avenues. Closed lanes between the towers, soft turns with a bank,
// real drivers and passengers in the cabins. Shot or blown up, a car loses lift, spins down and explodes.
// ============================================================
const fliers = [];
const FLY = (() => {
  // corner points [x, z] of closed loops, height, direction, speed; corners are rounded and the loop is sampled every 2 m
  const mk = (pts, y, v, rev) => {
    if (rev) pts = pts.slice().reverse(); const P = [], n = pts.length, r = 22;
    for (let i = 0; i < n; i++) { const a = pts[(i + n - 1) % n], b = pts[i], c = pts[(i + 1) % n], l0 = Math.hypot(b[0] - a[0], b[1] - a[1]), l1 = Math.hypot(c[0] - b[0], c[1] - b[1]), p = [b[0] + (a[0] - b[0]) / l0 * r, b[1] + (a[1] - b[1]) / l0 * r], q = [b[0] + (c[0] - b[0]) / l1 * r, b[1] + (c[1] - b[1]) / l1 * r]; for (let k = 0; k <= 10; k++) { const t = k / 10, u = 1 - t; P.push([u * u * p[0] + 2 * u * t * b[0] + t * t * q[0], u * u * p[1] + 2 * u * t * b[1] + t * t * q[1]]); } }
    const S = [0]; for (let i = 0; i < P.length; i++) { const a = P[i], b = P[(i + 1) % P.length]; S.push(S[i] + Math.hypot(b[0] - a[0], b[1] - a[1])); }
    const L = S[P.length], N = Math.round(L / 2), X = new Float32Array(N), Z = new Float32Array(N); for (let i = 0, k = 0; i < N; i++) { const s = i / N * L; while (S[k + 1] < s) k++; const a = P[k], b = P[(k + 1) % P.length], t = (s - S[k]) / Math.max(1e-6, S[k + 1] - S[k]); X[i] = lerp(a[0], b[0], t); Z[i] = lerp(a[1], b[1], t); }
    return { X, Z, N, L, y, v };
  };
  return [
    mk([[883, 250], [1180, 250], [1180, 400], [883, 400]], 34, 17), mk([[883, 250], [1180, 250], [1180, 400], [883, 400]], 43, 19, true),
    mk([[883, 114], [1180, 114], [1180, 530], [883, 530]], 88, 26), mk([[985, 114], [1075, 114], [1075, 530], [985, 530]], 26, 15),
    mk([[883, 114], [1075, 114], [1075, 250], [883, 250]], 53, 18, true), mk([[985, 400], [1180, 400], [1180, 530], [985, 530]], 50, 18),
  ];
})();
const flyAt = (l, s, o) => { const f = ((s / l.L % 1) + 1) % 1 * l.N, i = Math.floor(f) % l.N, j = (i + 1) % l.N, t = f - Math.floor(f); o.x = lerp(l.X[i], l.X[j], t); o.z = lerp(l.Z[i], l.Z[j], t); return o; };
const NFLY = [10, 18, 30, 42][QUAL], _f0 = {}, _f1 = {};
const podGeo = (() => { // four lift rings in the wheel arches, a keel, small fins
  const b = new Batch(M_METAL); for (const x of [-1.42, 1.42]) for (const s of [-1, 1]) { const z = s * .60; b.cyl(x, .34, z, .36, .30, .26, 22, 0x3a4048); b.cyl(x, .49, z, .30, .36, .06, 22, 0x9aa4ae); b.cyl(x, .20, z, .33, .33, .03, 22, 0xb8c2cc); }
  b.box(0, .2, 0, 2.2, .1, .5, 0x2a2f36); b.box(0, .15, 0, 1.7, .05, .26, 0x9aa4ae); const g = mergeGeos(b.list); g.shared = true; return g;
})();
const glowGeo = (() => { const b = new Batch(); for (const x of [-1.42, 1.42]) for (const s of [-1, 1]) b.cyl(x, .175, s * .60, .25, .25, .02, 20, 0xffffff); b.box(0, .118, 0, 1.6, .02, .12, 0xffffff); for (const s of [-1, 1]) b.box(0, .27, s * .83, 2.0, .025, .03, 0xffffff); const g = mergeGeos(b.list); g.shared = true; return g; })();
const flyGlow = [0x58d8ff, 0xff6ad0, 0x7dffb0, 0xffb054].map(c => { const m = new THREE.MeshBasicMaterial({ color: c, toneMapped: false }); m.color.multiplyScalar(1.7); return m; });
const flyCols = [0xd8dce0, 0x2a5a9a, 0xb02a28, 0x1d2126, 0xe0a828, 0x2f8a7a, 0x7a4a9a, 0xf0ece4];
const haloMat = flyGlow.map(m => new THREE.SpriteMaterial({ map: dotTex, color: m.color, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, toneMapped: false, opacity: .5 })), headHalo = new THREE.SpriteMaterial({ map: dotTex, color: 0xfff0d8, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, toneMapped: false });
function liftKit(c, k) { // the wheels go, lift rings and lights come
  for (const w of c.m.wheels) c.m.g.remove(w); c.m.wheels = []; const pod = new THREE.Mesh(podGeo, vcPhong), gl = new THREE.Mesh(glowGeo, flyGlow[k % 4]); if (c.type == 'van') for (const m of [pod, gl]) m.scale.set(1.12, 1, 1.05); pod.castShadow = QUAL > 1; const h0 = new THREE.Sprite(haloMat[k % 4]), h1 = new THREE.Sprite(headHalo); h0.position.set(0, -.1, 0); h0.scale.set(5, 2.6, 1); h1.position.set(c.L / 2 + .15, .72, 0); h1.scale.set(2.6, 1.5, 1); c.m.halo = [h0, h1]; c.m.body.add(pod, gl, h0, h1); c.m.glow = gl;
  for (const o of c.m.g.children) if (o !== c.m.body) o.visible = false; // no ground shadow blob
}
function spawnFlier(lane, s) {
  const l = FLY[lane], p = flyAt(l, s, _f0), c = newCar(p.x, p.z, 0, null, pick(flyCols), pick(['sedan', 'sport', 'sedan', 'van']));
  c.driver = 'fly'; c.fly = { lane, s, y: l.y, off: R(-1.4, 1.4), ph: R(0, 6.28), v: l.v, up: 0, roll: 0 }; c.air = true; c.y = l.y; c.v = l.v; c.hp = 70;
  liftKit(c, fliers.length % 4);
  fliers.push(c); return c;
}
function flyPeople(c, on) { // drivers and passengers are only built for cars that come close
  if (on && !c.m.driver) { setDriverVisible(c, true); if (QUAL && c.type != 'sport' && c.fly.ph > 2.2) { const p = c.m.mate = makePerson({}); scene.remove(p.g); c.m.body.add(p.g); poseClear(); snapPose(p, poseSit()); p.g.position.set(c.m.eye.x - .12, c.m.eye.y - 1.42, -c.m.eye.z); } }
  if (c.m.driver) c.m.driver.g.visible = on && !c.wreck; if (c.m.mate) c.m.mate.g.visible = on && !c.wreck;
}
let flyT = 0; const uNightNow = () => G.uNight.value;
function stepFlyTraffic(dt) {
  for (let i = fliers.length - 1; i >= 0; i--) if (fliers[i].removed) { if (fliers[i].m.mate) disposePerson(fliers[i].m.mate); fliers.splice(i, 1); }
  const far = d2(player.x, player.z, 1030, 330); if (far > 1500) { for (const c of fliers) removeCar(c); return; }
  if ((flyT -= dt) > 0 || far > 1200) return; flyT = .12; if (fliers.length >= NFLY) { flyT = 1; return; }
  const lane = Math.floor(Math.random() * FLY.length), l = FLY[lane], s = Math.random() * l.L, p = flyAt(l, s, _f0);
  if (d2(p.x, p.z, player.x, player.z) < 130) return; for (const c of fliers) if (c.fly.lane == lane) { const g = Math.abs(((c.fly.s - s) % l.L + l.L * 1.5) % l.L - l.L / 2); if (g < 26) return; } spawnFlier(lane, s);
}
function stepFlier(c, dt, pd) {
  const f = c.fly, l = FLY[f.lane];
  if (c.hp <= 0 && !c.wreck) { destroyCar(c, c.panic > 0); f.fall = 1; f.vy = 2; f.spin = R(-2.5, 2.5); f.vx = Math.cos(c.a) * c.v * .8; f.vz = Math.sin(c.a) * c.v * .8; }
  if (f.fall) {
    if (f.down) { if ((f.down += dt) > 25) removeCar(c); return; }
    f.vy -= 11 * dt; c.x += (f.vx + (c.kx || 0)) * dt; c.z += (f.vz + (c.kz || 0)) * dt; c.y += f.vy * dt; c.a += f.spin * dt; f.roll += f.spin * dt * .8; c.pitch = smooth(c.pitch, -.5, 1, dt);
    const water = cg(c.x, c.z) == 2 && !bridgeAt(c.x, c.z), g = water ? SEA_Y : jetFloor(c.x, c.z);
    if (c.y <= g + .1) { c.y = g; f.down = .01; c.pitch = 0; f.roll = Math.round(f.roll / Math.PI) * Math.PI; if (water) { splashFx(c.x, c.z, 24, 2); sfx.splash(.6); removeCar(c); } else explodeAt(c.x, c.y + .6, c.z, 2.4, false, { car: true }); }
    else if (jetSolid(c.x, c.y + .7, c.z)) { explodeAt(c.x, c.y + .7, c.z, 2.6, false, { car: true }); f.vx *= -.25; f.vz *= -.25; c.x += f.vx * .1; c.z += f.vz * .1; }
    return;
  }
  if (c.panic > 0) c.panic -= dt; else if (shakeNear(c)) c.panic = 6;
  const scared = c.panic > 0; let v = l.v * (scared ? 1.55 : 1) * (1 + .05 * Math.sin(f.ph)); // keep a gap to the car ahead
  for (const o of fliers) if (o !== c && o.fly.lane == f.lane && !o.fly.fall) { const g = ((o.fly.s - f.s) % l.L + l.L) % l.L; if (g < 22) v = Math.min(v, o.v * clamp(g / 14 - .3, 0, 1)); }
  const v0 = c.v; c.v = smooth(c.v, v, 1.2, dt); f.s = (f.s + c.v * dt) % l.L; f.up = smooth(f.up, scared ? 5 : 0, .8, dt);
  flyAt(l, f.s, _f0); flyAt(l, f.s + 7, _f1); const a = Math.atan2(_f1.z - _f0.z, _f1.x - _f0.x), da = angDiff(a, f.a0 ?? a); f.a0 = a; c.kx = (c.kx || 0) * .96; c.kz = (c.kz || 0) * .96; f.ox = smooth((f.ox || 0) + c.kx * dt, 0, .7, dt); f.oz = smooth((f.oz || 0) + c.kz * dt, 0, .7, dt);
  c.a = a; c.x = _f0.x - Math.sin(a) * f.off + f.ox; c.z = _f0.z + Math.cos(a) * f.off + f.oz; c.y = l.y + f.up + Math.sin(time * .9 + f.ph) * .28; f.roll = smooth(f.roll, clamp(da / Math.max(dt, .001) * c.v * .045, -.5, .5), 3, dt); c.pitch = smooth(c.pitch, clamp((v0 - c.v) * .5, -.12, .12), 3, dt);
}
const shakeNear = c => boomLoad > 0 && time - boomT < .3 && flashLight.position.distanceToSquared(_pv.set(c.x, c.y, c.z)) < 1600;
function syncFlier(c, dt, pd) {
  carLod(c); const D = Math.hypot(c.x - camPos.x, c.y - camPos.y, c.z - camPos.z); flyPeople(c, D < (QUAL ? 75 : 45));
  c.m.g.position.set(c.x, c.y, c.z); c.m.g.rotation.y = -c.a; c.m.body.rotation.z = c.pitch; c.m.body.rotation.x = c.fly.roll; c.m.body.position.y = 0;
  c.m.glow.visible = !c.fly.fall; const nt = uNightNow(); c.m.halo[0].visible = !c.fly.fall; c.m.halo[1].visible = !c.fly.fall && nt > .15; haloMat[0].opacity = haloMat[1].opacity = haloMat[2].opacity = haloMat[3].opacity = .16 + nt * .6; headHalo.opacity = nt * .9; c.m.tailM.color.setHex(c.wreck ? 0x110000 : 0xc01818);
}
