// ============================================================
// HOVER CARS for the player: parked on glowing pads in the bay city. Free flight like a car: gas, steering, up and down.
// Lands on streets, roofs and water, bumps along walls, a hard hit blows it up. Jumping out opens a parachute.
// ============================================================
const isHov = c => !!c && !!c.hov, HV_MAX = 46, HV_BOOST = 84, HV_TOP = 620;
let tUp = false, tDn = false;
const hovCols = [0x18b8c8, 0xe8542a, 0xf0ece4, 0x7a3ad0, 0x20242a, 0xe0b028];
function equipHover(c, k = 0) { c.hov = { vx: 0, vz: 0, vy: 0, yr: 0, hit: 0 }; c.air = false; c.v = 0; c.keepJet = true; liftKit(c, k); return c; }
// the ground, roof, bridge or water surface below a car at height y
function hovFloor(x, z, y) {
  let f = floorAt(x, z, y); const v = cg(x, z); if (v == 1 && inGrid(x, z)) { const h = hg(x, z); if (y > h - 1) f = Math.max(f, h); }
  if (!inGrid(x, z)) { const o = obsAt(x, z); if (o && y > o.h - 1) f = Math.max(f, o.h); } return Math.max(f, SEA_Y);
}
function hovBase(c) { const a = Math.cos(c.a) * 1.7, b = Math.sin(c.a) * 1.7; return Math.max(hovFloor(c.x, c.z, c.y + .5), hovFloor(c.x + a, c.z + b, c.y + .5), hovFloor(c.x - a, c.z - b, c.y + .5)); }
const HV_PTS = [[2.2, 0], [2.0, .85], [2.0, -.85], [0, .95], [0, -.95], [-2.0, .85], [-2.0, -.85]];
function hovHit(x, y, z, a) { const c = Math.cos(a), s = Math.sin(a); for (const [l, w] of HV_PTS) { const X = x + c * l - s * w, Z = z + s * l + c * w; if (jetSolid(X, y + .55, Z) || jetSolid(X, y + 1.25, Z)) return true; } return false; }
function hovMove(c, dt) { // moves the car by its velocity, slides along what it touches, returns how hard it hit
  const h = c.hov; let imp = 0; const n = Math.max(1, Math.ceil(Math.hypot(h.vx, h.vz, h.vy) * dt / .9)), d = dt / n;
  for (let i = 0; i < n; i++) {
    if (hovHit(c.x, c.y, c.z, c.a)) { c.y += 6 * d; h.vx *= .9; h.vz *= .9; if (++h.stuck > 40) { c.x -= Math.cos(c.a) * .2; c.z -= Math.sin(c.a) * .2; } } else h.stuck = 0;
    const ny = c.y + h.vy * d; if (h.stuck || !hovHit(c.x, ny, c.z, c.a)) c.y = ny; else { imp = Math.max(imp, Math.abs(h.vy)); h.vy *= -.2; }
    const nx = c.x + h.vx * d, nz = c.z + h.vz * d;
    if (h.stuck || !hovHit(nx, c.y, nz, c.a)) { c.x = nx; c.z = nz; }
    else if (!hovHit(nx, c.y, c.z, c.a)) { c.x = nx; imp = Math.max(imp, Math.abs(h.vz)); h.vz *= -.18; }
    else if (!hovHit(c.x, c.y, nz, c.a)) { c.z = nz; imp = Math.max(imp, Math.abs(h.vx)); h.vx *= -.18; }
    else { imp = Math.max(imp, Math.hypot(h.vx, h.vz)); h.vx *= -.2; h.vz *= -.2; }
  }
  const lim = TSIZE / 2 - 60, mx = TX0 + TSIZE / 2, mz = TZ0 + TSIZE / 2; c.x = clamp(c.x, mx - lim, mx + lim); c.z = clamp(c.z, mz - lim, mz + lim);
  const f = hovBase(c) + .32; if (c.y < f) { if (h.vy < -14) imp = Math.max(imp, -h.vy); c.y = f - c.y > .6 ? smooth(c.y, f, 14, dt) : f; if (h.vy < 0) h.vy = 0; } c.y = Math.min(c.y, HV_TOP);
  c.air = c.y - f > 1.2; return imp;
}
function hovDamage(c, imp) { const h = c.hov; if (imp < 9 || time - h.hit < .25) return; h.hit = time; c.hp -= imp > 58 ? 999 : (imp - 8) * 1.1; spark(c.x + Math.cos(c.a) * 2, c.y + .8, c.z + Math.sin(c.a) * 2, 14); if (c === player.car) { sfx.crash(); shake = Math.min(1, imp / 40); hurt((imp - 8) * .35); } }
function driveHover(c, thr, st, dt) {
  const h = c.hov, up = (keys.Space || tUp ? 1 : 0) - (keys.KeyC || tDn ? 1 : 0), boost = (keys.ShiftLeft || keys.ShiftRight || tBoost) ? 1 : 0; if (boost && !joy.on && thr == 0) thr = 1;
  h.boost = smooth(h.boost || 0, boost && thr > 0 ? 1 : 0, 3, dt); const vm = thr >= 0 ? lerp(HV_MAX, HV_BOOST, h.boost) : 16, sp0 = Math.hypot(h.vx, h.vz);
  h.yr = smooth(h.yr, st * lerp(1.7, .95, Math.min(1, sp0 / HV_BOOST)), 5, dt); c.a += h.yr * dt; c.steer = smooth(c.steer, st, 8, dt);
  const k = thr ? 1.25 : .75, tx = Math.cos(c.a) * thr * vm, tz = Math.sin(c.a) * thr * vm; h.vx = smooth(h.vx, tx, k, dt); h.vz = smooth(h.vz, tz, k, dt); h.vy = smooth(h.vy, up * lerp(13, 22, h.boost), 3.2, dt);
  const v0 = c.v, imp = hovMove(c, dt); c.v = h.vx * Math.cos(c.a) + h.vz * Math.sin(c.a); hovDamage(c, imp); player.y = c.y;
  c.pitch = smooth(c.pitch, clamp(h.vy * .016 - (c.v - v0) / Math.max(dt, .001) * .006, -.28, .28), 4, dt); c.roll = smooth(c.roll, clamp(h.yr * (.10 + Math.abs(c.v) * .008), -.62, .62), 4, dt); c.braking = thr < 0;
  // the lift rings blow up dust, or spray over water
  const g = hovBase(c); if (c.y - g < 5 && Math.random() < dt * 22) { const a = R(0, 6.28), w = g <= SEA_Y + .05; GPUP.emit(c.x + Math.cos(a) * 1.6, g + .15, c.z + Math.sin(a) * 1.6, Math.cos(a) * 5, R(.4, 1.6), Math.sin(a) * 5, w ? 0xeef6fa : 0xb8a890, R(.5, .9), 2.2, .9, w ? .4 : .16); if (w && Math.random() < .4) ripple(c.x, c.z, 2.2); }
}
function stepHover(c, dt) { // nobody at the wheel: sinks to the ground by itself; a wreck falls like a stone
  const h = c.hov; if (c.wreck) { if (h.down) { if ((h.down += dt) > 30) removeCar(c); return; } h.vy -= 13 * dt; c.a += (h.spin ??= R(-2, 2)) * dt; c.roll += h.spin * dt; hovMove(c, dt); if (!c.air) { const w = cg(c.x, c.z) == 2 && !bridgeAt(c.x, c.z) && c.y < 1; h.down = .01; c.roll = c.pitch = 0; if (w) { splashFx(c.x, c.z, 24, 2); sfx.splash(.6); removeCar(c); } else { c.y -= .3; if (h.high) explodeAt(c.x, c.y + .6, c.z, 2.2, false, { car: true }); } } else if (c.y - hovBase(c) > 5) h.high = true; return; }
  h.vx = smooth(h.vx, 0, .8, dt); h.vz = smooth(h.vz, 0, .8, dt); const f = hovBase(c) + .32; if (c.y - f < .02 && Math.hypot(h.vx, h.vz) < .05) { c.y = Math.max(c.y, f); c.v = 0; c.air = false; h.vy = 0; }
  else { h.vy = smooth(h.vy, -clamp((c.y - f) * .9, .4, 12), 3, dt); hovDamage(c, hovMove(c, dt)); } c.v = Math.hypot(h.vx, h.vz); c.pitch = smooth(c.pitch, 0, 3, dt); c.roll = smooth(c.roll, 0, 3, dt);
}
function syncHover(c, dt) {
  carLod(c); const h = c.hov, live = !c.wreck, on = live && (c.driver || c.air), nt = uNightNow(); h.t = (h.t || 0) + dt;
  c.m.g.position.set(c.x, c.y + (on ? Math.sin(h.t * 1.7) * .05 : 0), c.z); c.m.g.rotation.y = -c.a; c.m.body.rotation.z = c.pitch; c.m.body.rotation.x = c.roll; c.m.body.position.y = 0;
  c.m.glow.visible = live; c.m.halo[0].visible = live; c.m.halo[1].visible = live && nt > .15; c.m.halo[0].scale.set(on ? 5.6 + (h.boost || 0) * 3 : 4, on ? 2.8 : 1.8, 1); c.m.tailM.color.setHex(c.wreck ? 0x110000 : c.braking ? 0xff2020 : 0xc01818);
}
function hovCam(c, dt) { // chase camera: keeps out of walls and the ground
  if (camera.parent !== scene) scene.add(camera); const h = c.hov, b = h.boost || 0, a = c.a + player.look, ca = Math.cos(a), sa = Math.sin(a), pit = clamp(player.pitch, -.9, .7); let back = 8.6 + b * 1.6;
  const cp = Math.cos(pit), px = c.x, py = c.y + 1.9, pz = c.z, dx = -ca * cp, dy = -Math.sin(pit) + .20, dz = -sa * cp; for (let s = 2.6; s < back; s += .6) if (jetSolid(px + dx * s, py + dy * s, pz + dz * s)) { back = Math.max(2.4, s - .8); break; }
  h.back = back < (h.back ?? back) ? back : smooth(h.back ?? back, back, 4, dt); if (h.cx === undefined || dt <= 0) h.cx = h.cy = h.cz = 0; h.cx = smooth(h.cx, clamp(-h.vx * .03, -2.4, 2.4), 3, dt); h.cy = smooth(h.cy, clamp(-h.vy * .05, -1.2, 1.2), 3, dt); h.cz = smooth(h.cz, clamp(-h.vz * .03, -2.4, 2.4), 3, dt);
  camera.position.set(px + dx * h.back + h.cx, Math.max(py + dy * h.back + h.cy, SEA_Y + .7), pz + dz * h.back + h.cz); if (!inGrid(camera.position.x, camera.position.z)) camera.position.y = Math.max(camera.position.y, terrH(camera.position.x, camera.position.z) + .6);
  camera.lookAt(px + ca * 5, py + .35 + Math.tan(pit) * 5, pz + sa * 5); camera.rotation.z += c.roll * -.12;
}
function enterHover(c) { camMode = 1; player.pitch = -.05; c.hov.back = undefined; toast(isTouch ? 'Джойстик — лети и поворачивай, ▲ выше, ▼ ниже, ФОРСАЖ — быстрее' : 'W/S — вперёд и назад, A/D — поворот, Пробел — выше, C — ниже, Shift — форсаж, E — прыгнуть с парашютом', 7); }
// jumping out: low enough one just steps down, higher up the parachute opens
function leaveHover(c, dead) { if (dead || c.y - hovBase(c) < 4.5) return false; player.x = c.x - Math.sin(c.a) * 2.4; player.z = c.z + Math.cos(c.a) * 2.4; player.y = c.y + .4; player.vy = 2; player.kx = c.hov.vx * .5; player.kz = c.hov.vz * .5; player.grounded = false; player.chute = .01; toast('Парашют раскрыт. Аэромобиль сам сядет внизу'); return true; }
// ---------------- pads ----------------
const HPADS = [[868, 232, 0], [905, 258, 0], [905, 266, 0], [905, 274, 0], [1150, 257, 0], [1206, 236, Math.PI]]; // all of them in the bay city, where people fly
{
  const b = new Batch(M_CONCRETE), m = new Batch(), gl = new Batch(); let i = 0;
  for (const p of HPADS) { const [x, z] = p, y = p[3] = hovFloor(x, z, 3); b.cyl(x, y + .02, z, 3.1, 3.2, .10, 40, 0x565c64); m.cyl(x, y + .05, z, 2.5, 2.5, .09, 40, 0x3a4048); const col = [0x58d8ff, 0xff6ad0, 0x7dffb0, 0xffb054][i++ % 4]; const t = new THREE.TorusGeometry(2.85, .05, 6, 56).rotateX(Math.PI / 2); t.translate(x, y + .09, z); gl.add(t, col); for (const s of [-1, 1]) gl.box(x + s * .55, y + .10, z, .16, .02, 1.5, col); gl.box(x, y + .10, z, 1.1, .02, .16, col); }
  b.mesh(vcMat, { cast: false }); m.mesh(vcMat, { cast: false }); gl.mesh(glowMat, { receive: false });
  POIS.push(...[[1, 'Аэростоянка'], [4, 'Аэромобиль'], [5, 'Аэромобиль'], [0, 'Аэромобиль']].map(([k, name]) => ({ x: HPADS[k][0], z: HPADS[k][1], icon: '🛸', name, col: '#7dffb0' })));
  addSign('АЭРОСТОЯНКА', '#7dffb0', 911, 5.4, 266, -Math.PI / 2, 9, 1.5); addSign('АЭРОСТОЯНКА', '#7dffb0', 911.1, 5.4, 266, Math.PI / 2, 9, 1.5); const sp = new Batch(); for (const e of [-4, 4]) { sp.cyl(911.05, 3.4, 266 + e, .09, .11, 4.6, 10, 0x3a4048); addPole(911.05, 266 + e, .12, 5); } sp.mesh(vcMat, { cast: true });
}
let hpT = 0;
function stepPads(dt, first) { // a new car appears on an empty pad when nobody is looking
  if ((hpT -= dt) > 0 && !first) return; hpT = 6;
  HPADS.forEach(([x, z, a, y], i) => { if (!first && d2(x, z, player.x, player.z) < 45 || cars.some(c => !c.removed && d2(c.x, c.z, x, z) < 6 && Math.abs((c.y || 0) - y) < 6)) return; if (!first && cars.filter(c => c.hov && !c.wreck && !c.remoteId).length > 9) return; const c = newCar(x, z, a, null, hovCols[i % hovCols.length], i % 3 == 2 ? 'sedan' : 'sport'); equipHover(c, i); c.y = y + .34; });
}
