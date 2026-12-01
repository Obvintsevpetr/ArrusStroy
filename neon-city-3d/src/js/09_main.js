// ============================================================
// MAIN: state, input, AI, update & render loop
// ============================================================
let time = 0, tod = 0.6, state = 'menu', frameN = 0;
const player = { x: 112, z: 118.5, y: 0, vy: 0, a: Math.PI, pitch: 0, hp: 100, armor: 0, money: 150, car: null, dead: false, deadT: 0, rod: false, bob: 0, look: 0, lookT: 0, grounded: true, weapons: { pistol: { mag: 12, res: 36 } }, cur: 'pistol', holstered: true, reload: 0, boost: 0, speed: 0, enterT: 0 };
let peds = [], heat = 0, lastCrime = -99, drunk = 0, camMode = 0, kills = 0, fishCaught = 0, fishing = null, shotCd = 0, hurtFlash = 0, shake = 0, aimHeld = false, kick = 0;
const wanted = () => Math.ceil(heat - 0.001);
function crime(a) { heat = Math.min(5, heat + a); lastCrime = time; }
function onLayout() { try { if (bm.open) { sizeBigMap(); drawBigMap(); } } catch (e) { } }

// ---------------- peds ----------------
let pedIdx = 0;
function newPed(x, z, o = {}) {
  if (circleBlocked(x, z, 0.3)) { search: for (let r = 0.5; r < 6; r += 0.5) for (let a = 0; a < 6.28; a += 0.5) { const nx = x + Math.cos(a) * r, nz = z + Math.sin(a) * r; if (!circleBlocked(nx, nz, 0.3)) { x = nx; z = nz; break search; } } }
  const look = randLook(o.look || {});
  const m = makePerson(Object.assign({}, look, { armed: o.armed }));
  const p = { m, idx: pedIdx++, x, z, a: o.a ?? R(0, 7), ta: 0, spd: R(1.1, 1.5), state: o.state || 'walk', t: R(2, 6), dead: false, deadT: 0, hp: o.hp || 100, ph: R(0, 7), fx: 0, fz: 0, gang: o.gang, cop: o.cop, story: o.story, keep: o.keep, name: o.name, armed: o.armed, accuracy: o.accuracy || 0.3, idleKind: o.idleKind || pick(['stand', 'phone', 'cross', 'pockets']), club: o.club, flinch: 0, sayCd: R(0, 5), aimedT: 0, shootCd: R(1, 2), speed: 0, wound: 0, seedv: R(-1, 1), dance: Math.floor(R(0, 4)) };
  p.ta = p.a; m.g.position.set(x, 0, z); m.g.rotation.y = -p.a;
  peds.push(p); return p;
}
function spawnRandomPed(far) {
  for (let k = 0; k < 40; k++) {
    const tx = Math.floor(Math.random() * W), ty = Math.floor(Math.random() * H), t = tile(tx, ty);
    if (t != WALK && t != PARK && t != SAND) continue;
    const px = (tx + R(0.2, 0.8)) * S, pz = (ty + R(0.2, 0.8)) * S;
    if (circleBlocked(px, pz, 0.4) || inShop(px, pz) || inClub(px, pz)) continue;
    if (far && d2(px, pz, player.x, player.z) < 70) continue;
    if (Math.random() < 0.15) { // chatting pair
      const a = R(0, 7), q = newPed(px, pz, { state: 'idle', idleKind: 'talk' }); q.a = q.ta = a; q.t = R(15, 40);
      const bx = px + Math.cos(a) * 1.1, bz = pz + Math.sin(a) * 1.1; if (!circleBlocked(bx, bz, 0.4)) { const r = newPed(bx, bz, { state: 'idle', idleKind: 'talk' }); r.a = r.ta = a + Math.PI; r.t = q.t; }
      return q;
    }
    const p = newPed(px, pz); p.a = p.ta = Math.floor(R(0, 4)) * Math.PI / 2; return p;
  }
}
function removePed(p) { disposePerson(p.m); p.removed = true; }
function panic(x, z, r) {
  for (const p of peds) {
    if (p.dead || p.gang || p.story && p.state == 'idle' && !p.club) continue; const d = d2(p.x, p.z, x, z); if (d > r) continue;
    if (p.state == 'flee' || p.state == 'cower') { p.t = Math.max(p.t, 3); continue; }
    if (d < 14 && Math.random() < 0.35 && !p.club) { p.state = 'cower'; p.t = R(2.5, 5); }
    else { p.state = 'flee'; p.t = R(5, 9); p.spd = R(4.2, 5.8); }
    p.fx = x; p.fz = z; if (Math.random() < 0.3) { say(p, pick(LINES.panic)); if (Math.random() < 0.4) sfx.scream(clamp(1 - d / 40, 0.2, 1)); }
  }
}
function killPed(p, byPlayer, dirx = 0, dirz = 0) {
  if (p.dead) return; p.dead = true; p.deadT = 0; p.hp = 0;
  const fwd = Math.cos(p.a) * dirx + Math.sin(p.a) * dirz; p.fallDir = fwd < 0 ? 1 : -1; // shot from the front -> falls backwards
  bloodFx(p.x, 1.1, p.z, 16, dirx, dirz); decal(p.x - Math.cos(p.a) * p.fallDir * 0.6, p.z - Math.sin(p.a) * p.fallDir * 0.6, R(0.9, 1.5), 0x4a0000, 0.03, true);
  if (!p.story && !p.gang && Math.random() < 0.8) dropCash(p.x + R(-1, 1), p.z + R(-1, 1), Math.floor(R(5, 80)));
  if (p.gang) dropCash(p.x, p.z, Math.floor(R(40, 150)));
  if (byPlayer) { kills++; crime(p.gang ? 0.2 : p.cop ? 1.5 : 1); }
  panic(p.x, p.z, 35);
  if (p.story && p.story != 'lexa' && !p.hidden) setTimeout(() => { if (p.removed || p.hidden) return; p.dead = false; p.deadT = 0; p.hp = 100; p.state = 'idle'; p.x = p.homeX ?? p.x; p.z = p.homeZ ?? p.z; }, 30000);
}
function damagePed(p, dmg, head, dirx, dirz, byPlayer) {
  if (p.dead) return; p.hp -= dmg; sfx.flesh(); bloodFx(p.x, head ? 1.65 : 1.2, p.z, 6, dirx, dirz);
  if (p.hp <= 0) { killPed(p, byPlayer, dirx, dirz); return; }
  p.flinch = 0.45; p.wound = 1;
  if (p.gang) { p.alert = 1; } else if (!p.keep || p.club) { p.state = Math.random() < 0.3 ? 'cower' : 'flee'; p.t = 7; p.fx = player.x; p.fz = player.z; p.spd = 3.8; say(p, pick(LINES.panic)); }
  if (byPlayer && !p.gang) crime(0.3);
}
function explode(x, z, byPlayer) {
  sfx.boom(Math.max(0.2, 1 - d2(x, z, player.x, player.z) / 120)); decal(x, z, 3.5, 0x111111, 0.035);
  for (let i = 0; i < 40; i++) part(x + R(-1, 1), R(0.5, 2), z + R(-1, 1), R(-6, 6), R(2, 10), R(-6, 6), pick([0xffee55, 0xff8822, 0xff4411]), R(1, 2.5), R(0.4, 1), 2, -4, true);
  for (let i = 0; i < 25; i++) part(x + R(-1, 1), R(1, 3), z + R(-1, 1), R(-2, 2), R(2, 5), R(-2, 2), 0x333333, R(1.5, 3), R(1.2, 2.5), 2.5, 0);
  flashLight.position.set(x, 3, z); flashLight.intensity = 8;
  for (const p of peds) if (!p.dead && d2(p.x, p.z, x, z) < 7) killPed(p, byPlayer, p.x - x, p.z - z);
  for (const c of cars) if (!c.wreck && d2(c.x, c.z, x, z) < 8 && d2(c.x, c.z, x, z) > 0.1) { c.hp -= 60; c.v *= 0.3; }
  const pd = d2(player.x, player.z, x, z); if (pd < 9 && !player.dead) hurt(player.car ? 20 : 60 * (1 - pd / 10));
  if (pd < 30) shake = 0.8 * (1 - pd / 30);
  panic(x, z, 60);
}
function destroyCar(c, byPlayer) {
  if (c.wreck) return; c.wreck = true; c.hp = 0; c.v *= 0.2;
  c.m.paint.material = burnt; c.m.glass.visible = false; c.m.hl.material = burnt; setDriverVisible(c, false);
  if (c.driver == 'ai' && byPlayer) { kills++; crime(1); }
  if (c.driver == 'cop' && byPlayer) { crime(1.5); kills++; }
  if (c.driver == 'player') exitCar(true);
  c.driver = null; c.fire = 6; explode(c.x, c.z, byPlayer);
}
function hurt(d) {
  if (player.dead) return;
  if (player.armor > 0) { const a = Math.min(player.armor, d * 0.7); player.armor -= a; d -= a; }
  player.hp -= d; hurtFlash = 0.5; sfx.hit(); kick += 0.02;
  if (player.hp <= 0) { player.hp = 0; player.dead = true; player.deadT = 0; if (player.car) exitCar(true); fishing = null; big('ВЫ ПОГИБЛИ', '', '#e22', 3.5); if (NET.active) netDied(); if (story.m < MISSIONS.length && story.m >= 1 && !story.next) { story.marker = null; cleanupMission(); story.failT = 0; story.restart = true; } }
}
function respawn() {
  Object.assign(player, { dead: false, hp: 100, x: HOSPITAL.x, z: HOSPITAL.z, a: Math.PI / 2, pitch: 0 }); if (NET.active) { const sp = pick([[110, 125], [216, 237], [36, 250], [156, 135], [282, 140], [60, 70]]); player.x = sp[0]; player.z = sp[1]; } player.money = Math.floor(player.money * 0.9); heat = 0;
  for (const c of cars) if (c.driver == 'cop') removeCar(c); cars = cars.filter(c => !c.removed);
  toast('Больница: тебя подлатали за 10% наличных', 4);
  if (story.restart) { story.restart = false; if (story.m < MISSIONS.length) startMission(story.m); }
}

// ---------------- weapons ----------------
const curW = () => (player.holstered || fishing || player.dead) ? null : player.cur;
function selectWeapon(k) { if (!player.weapons[k]) return; if (player.car && !WEAPONS[k].oneHand) { toast('Из машины можно стрелять только пистолетом или ПП'); return; } fishing = null; player.cur = k; player.holstered = false; vmState.draw = 0; player.reload = 0; sfx.holster(); }
function toggleHolster() { if (player.holstered) selectWeapon(player.cur); else { player.holstered = true; player.reload = 0; sfx.holster(); } }
function cycleWeapon(dir = 1) {
  const list = [null, ...WORDER.filter(k => player.weapons[k] && (!player.car || WEAPONS[k].oneHand))];
  let i = list.indexOf(curW()); i = (i + dir + list.length) % list.length;
  if (list[i] == null) { if (!player.holstered) { player.holstered = true; sfx.holster(); } } else selectWeapon(list[i]);
}
function reload() { const k = curW(); if (!k) return; const w = WEAPONS[k], inv = player.weapons[k]; if (player.reload > 0 || inv.mag >= w.mag || inv.res <= 0) return; player.reload = w.reload; vmState.reloadT = 0; sfx.reload(); }
function fire() {
  const k = curW(); if (!k || player.reload > 0 || vmState.draw < 0.8) return;
  const w = WEAPONS[k], inv = player.weapons[k];
  if (player.car && !w.oneHand) return;
  if (inv.mag <= 0) { sfx.click(); shotCd = 0.3; reload(); return; }
  inv.mag--; shotCd = w.rate;
  camera.getWorldPosition(_o); camera.getWorldDirection(_d);
  const moveSpread = player.car ? 0.03 : clamp(player.speed / 6, 0, 1) * 0.02;
  const spr = (w.spread + moveSpread) * (aimHeld ? 0.35 : 1) + (drunk > 0 ? 0.02 : 0);
  const v = VM[k]; const mz = new THREE.Vector3(...v.muzzle); v.g.localToWorld(mz);
  let hitAny = false;
  for (let pi = 0; pi < w.pellets; pi++) {
    const d = _d.clone(); d.x += R(-spr, spr); d.y += R(-spr, spr); d.z += R(-spr, spr); d.normalize();
    const r = castRay(_o, d, w.range, player.car);
    _e.copy(_o).addScaledVector(d, r.t);
    if (pi < 3) tracer(mz, _e.clone());
    if (pi == 0) netShot(mz, _e, k);
    if (r.hit && r.hit.rp) { netHit(r.hit.rp.id, w.dmg * (r.hit.head ? w.head : 1), r.hit.head); hitAny = true; }
    else if (r.hit && r.hit.c && r.hit.c.remoteId) { netHit(r.hit.c.remoteId, w.dmg * 0.35, false); spark(_e.x, _e.y, _e.z, 5); }
    else if (r.hit && r.hit.p) { const p = r.hit.p; damagePed(p, w.dmg * (r.hit.head ? w.head : 1), r.hit.head, d.x, d.z, true); hitAny = true; }
    else if (r.hit && r.hit.c) { const c = r.hit.c; c.hp -= w.dmg * 0.4; spark(_e.x, _e.y, _e.z, 5); if (c.driver == 'cop') crime(0.15); else if (c.driver == 'ai') { crime(0.08); c.panic = 5; } if (c.hp <= 0) destroyCar(c, true); }
    else if (r.t < w.range - 0.5) { if (_e.y < 0.15) dust(_e.x, 0.05, _e.z, 3); else spark(_e.x, _e.y, _e.z, 3); }
  }
  if (hitAny) { ui.cross.classList.add('hit'); setTimeout(() => ui.cross.classList.remove('hit'), 120); }
  sfx[w.snd](); vmState.recoil = 1; kick += w.recoil * 0.012 * (aimHeld ? 0.6 : 1); player.a += R(-1, 1) * w.recoil * 0.004;
  muzzle.position.set(...v.muzzle).applyMatrix4(v.g.matrix); muzzle.visible = true; muzzle.material.rotation = R(0, 7); muzzle.scale.setScalar(w.pellets > 1 ? 0.35 : 0.22); flashLight.position.copy(mz); flashLight.intensity = Math.max(flashLight.intensity, 2.5);
  if (k == 'shotgun') { vmState.pumpT = 0.01; setTimeout(() => sfx.pump(), 250); }
  else { const ep = new THREE.Vector3(...v.eject); v.g.localToWorld(ep); const right = new THREE.Vector3(1, 0, 0).applyQuaternion(camera.getWorldQuaternion(new THREE.Quaternion())); ejectCasing(ep, right); }
  panic(player.x, player.z, 32); if (!(peds.some(p => p.gang && !p.dead && d2(p.x, p.z, player.x, player.z) < 50))) crime(0.04);
  if (inv.mag == 0 && inv.res > 0) setTimeout(reload, 250);
}
function npcShoot(sx, sy, sz, acc, dmg, snd = 'pistol') {
  const tx = player.x, ty = player.car ? 1.2 : 1.35, tz = player.z;
  const dx = tx - sx, dy = ty - sy, dz = tz - sz, len = Math.hypot(dx, dy, dz); _d.set(dx / len, dy / len, dz / len); _o.set(sx, sy, sz);
  const wall = rayWall(_o, _d, len); if (wall < len - 1) return false;
  const chance = clamp(acc * (1 - len / 60) * (player.car ? 0.8 : 1) * (player.speed > 5 ? 0.6 : 1), 0.04, 0.6);
  const hitIt = Math.random() < chance;
  _e.set(tx + (hitIt ? 0 : R(-2, 2)), ty + (hitIt ? 0 : R(-1, 1)), tz + (hitIt ? 0 : R(-2, 2)));
  tracer(_o.clone(), _e.clone()); sfx[snd](Math.max(0.15, 1 - len / 70));
  if (!hitIt && len < 8) sfx.whoosh();
  if (hitIt) { if (player.car) { player.car.hp -= dmg * 0.7; hurt(dmg * 0.25); if (player.car && player.car.hp <= 0) destroyCar(player.car, false); } else hurt(dmg); }
  return true;
}

// ---------------- fishing ----------------
const FISH_SPOT = { x: 0, z: 0 };
function waterAhead() { const dx = Math.cos(player.a), dz = Math.sin(player.a); for (let r = 2; r <= 9; r += 0.5) { const x = player.x + dx * r, z = player.z + dz * r; if (cg(x, z) == 2 && hg(x, z) == 0) { const rr = Math.min(r + 5, 14); return { x: player.x + dx * rr, z: player.z + dz * rr }; } } return null; }
const canFishHere = () => !player.car && (tileAt(player.x, player.z) == SAND || (player.x > 287 && player.x < 326 && player.z > 145 && player.z < 155)) && waterAhead();
function fishPress() {
  if (player.car) return;
  if (!fishing) {
    if (!player.rod) { toast('Нужна удочка: поговори с Михалычем на пирсе или купи в «Продуктах»'); return; }
    if (!canFishHere()) { toast('Встань у края пирса или на пляже лицом к воде'); return; }
    fishing = { st: 'idle', t: 0 }; FISH_SPOT.x = player.x; FISH_SPOT.z = player.z; player.reload = 0; sfx.holster(); return;
  }
  const f = fishing;
  if (f.st == 'idle') { const w = waterAhead(); if (!w) { toast('Повернись к воде'); return; } f.st = 'cast'; f.t = 0; f.tx = w.x; f.tz = w.z; sfx.whoosh(); }
  else if (f.st == 'bite') { f.st = 'reel'; f.t = 0; let tot = FISH.reduce((s, q) => s + q[2], 0), r = Math.random() * tot, q; for (q of FISH) { r -= q[2]; if (r <= 0) break; } f.fish = q; f.kg = (R(0.3, 1) * (q[1] / 20 + 0.3)).toFixed(1); sfx.reel(); }
  else if (f.st == 'wait') { f.st = 'slack'; f.t = 0; f.sx = f.bx; f.sz = f.bz; }
}
function updateFishing(dt) {
  const f = fishing; if (!f) return;
  if (d2(player.x, player.z, FISH_SPOT.x, FISH_SPOT.z) > 3 || player.car || player.dead) { fishing = null; if (fishModel) { camera.remove(fishModel); fishModel = null; } return; }
  f.t += dt;
  const tip = new THREE.Vector3(); rod.tip.getWorldPosition(tip);
  if (f.st == 'cast') {
    if (f.t > 0.5) { const u = Math.min(1, (f.t - 0.5) / 0.7); f.bx = lerp(tip.x, f.tx, u); f.bz = lerp(tip.z, f.tz, u); f.by = lerp(tip.y, -0.55, u) + Math.sin(u * Math.PI) * 2.5; if (u >= 1) { f.st = 'wait'; f.t = 0; f.wait = R(3, 9); f.nib = R(1, 2.5); sfx.plop(); splashFx(f.tx, f.tz, 10, 0.6); ripple(f.tx, f.tz); } }
    else { f.bx = tip.x; f.by = tip.y; f.bz = tip.z; }
  } else if (f.st == 'wait') {
    f.by = -0.55 + Math.sin(time * 2.4) * 0.02; f.nib -= dt;
    if (f.nib <= 0) { f.nib = R(0.8, 2.2); f.dip = 0.25; ripple(f.bx, f.bz, 0.5); }
    if (f.dip > 0) { f.dip -= dt; f.by -= Math.sin(f.dip * 25) * 0.04; }
    if (f.t > f.wait) { f.st = 'bite'; f.t = 0; sfx.splash(0.7); splashFx(f.bx, f.bz, 12, 0.7); ripple(f.bx, f.bz, 1.3); }
  } else if (f.st == 'bite') {
    f.by = -0.8 + Math.sin(time * 30) * 0.06; f.bx += Math.sin(time * 7) * 0.01;
    if (f.t > 1.15) { f.st = 'slack'; f.t = 0; f.sx = f.bx; f.sz = f.bz; toast('Сорвалась! Подсекай (F) сразу, как появится «!»'); }
  } else if (f.st == 'reel') {
    const u = Math.min(1, f.t / 2.4), px = player.x + Math.cos(player.a) * 2.2, pz = player.z + Math.sin(player.a) * 2.2;
    if (!f.sx) { f.sx = f.bx; f.sz = f.bz; }
    f.bx = lerp(f.sx, px, u) + Math.sin(time * 9) * 0.15 * (1 - u); f.bz = lerp(f.sz, pz, u) + Math.cos(time * 7) * 0.15 * (1 - u); f.by = -0.6 + Math.abs(Math.sin(time * 6)) * 0.1;
    if (Math.random() < dt * 3) { splashFx(f.bx, f.bz, 6, 0.6); ripple(f.bx, f.bz, 0.7); }
    if (Math.floor(f.t * 3) != Math.floor((f.t - dt) * 3)) sfx.reel();
    if (u >= 1) { f.st = 'show'; f.t = 0; const q = f.fish; fishModel = makeFish(q[3], 0.8 + Math.min(2.2, q[1] / 120), q[0] == 'Старый ботинок'); fishModel.position.set(0.05, -0.1, -0.75); camera.add(fishModel); sfx.fish(); }
  } else if (f.st == 'show') {
    if (fishModel) { fishModel.rotation.z = Math.sin(time * 14) * 0.5 * Math.max(0, 1 - f.t * 0.3); fishModel.rotation.y = Math.sin(time * 3) * 0.6; }
    f.bx = tip.x; f.by = tip.y - 0.4; f.bz = tip.z;
    if (f.t > 2.6) { const q = f.fish; player.money += q[1]; fishCaught++; toast(`🎣 ${q[0]}${q[1] > 1 ? ` (${f.kg} кг)` : ''} — продано за $${q[1]}`, 3.5); if (q[1] >= 300) big(q[0].toUpperCase() + '!', `+$${q[1]}`, '#ffd84f', 3); camera.remove(fishModel); fishModel = null; f.st = 'idle'; f.t = 0; f.sx = 0; save(); }
  } else if (f.st == 'slack') {
    const u = Math.min(1, f.t / 0.8); f.bx = lerp(f.sx, tip.x, u); f.bz = lerp(f.sz, tip.z, u); f.by = lerp(-0.55, tip.y, u * u);
    if (u >= 1) { f.st = 'idle'; f.t = 0; f.sx = 0; }
  }
}

// ---------------- interaction context ----------------
const dancers = [];
function nearCar() { let best = null, bd = 1e9; for (const c of cars) { if (c.wreck || c.locked) continue; const dx = player.x - c.x, dz = player.z - c.z, ca = Math.cos(c.a), sa = Math.sin(c.a), lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca; const ex = Math.max(0, Math.abs(lx) - c.L / 2), ez = Math.max(0, Math.abs(lz) - c.Wd / 2), d = Math.hypot(ex, ez); if (d < 1.3 && d < bd) { bd = d; best = c; } } return best; }
function context() {
  const ctx = {};
  if (state != 'play' || inDialog() || player.dead) return ctx;
  ctx.tMap = 1; ctx.tPause = 1; if (NET.active) ctx.tChat = 1;
  const k = curW();
  if (player.car) {
    if (Math.abs(player.car.v) < 6) ctx.act = { label: '🚪 Выйти', fn: () => exitCar() };
    ctx.tCam = 1; ctx.tBrake = 1; ctx.tHorn = 1;
    if (k && WEAPONS[k].oneHand) ctx.tFire = 1;
    if (WORDER.some(q => player.weapons[q] && WEAPONS[q].oneHand)) ctx.tWeap = k ? WEAPONS[k].icon : '✋';
  } else {
    ctx.tJump = 1;
    if (Object.keys(player.weapons).length && !fishing) ctx.tWeap = k ? WEAPONS[k].icon : '✋';
    if (k) { ctx.tFire = 1; const inv = player.weapons[k]; if (inv.mag < WEAPONS[k].mag && inv.res > 0 && player.reload <= 0) ctx.tReload = 1; }
    const sh = inShop(player.x, player.z);
    if (inClub(player.x, player.z) && d2(player.x, player.z, CLUB.door.x, CLUB.door.z) < 6) ctx.act = { label: '🚪 Выйти из клуба', fn: exitClub };
    else if (inClub(player.x, player.z) && d2(player.x, player.z, 96, 90) < 9.5) ctx.act = { label: '💸 Чаевые $50', fn: tipDancer };
    else if (inClub(player.x, player.z) && Math.abs(player.x - 83.5) < 2.2 && Math.abs(player.z - 96) < 11) ctx.act = { label: '🍸 Коктейль $20', fn: buyDrink };
    else if (sh && d2(player.x, player.z, sh.counter.x, sh.counter.z) < 2.6) ctx.act = { label: sh.kind == 'gun' ? '🔫 Оружие' : '🛒 Купить', fn: () => openShop(sh.kind) };
    else {
      for (const key of ['mihalych', 'viktor', 'bartender', 'bouncer']) { const p = npc[key]; if (p && !p.dead && !p.hidden && d2(player.x, player.z, p.x, p.z) < 2.6) { ctx.act = { label: '💬 Говорить', fn: () => talk(key) }; break; } }
      if (!ctx.act) { const c = nearCar(); if (c) ctx.act = { label: c.driver == 'ai' || c.driver == 'cop' ? '🚗 Угнать' : '🚗 Сесть', fn: () => carjack(c) }; }
    }
    if (fishing) ctx.tFish = { idle: '🎣 Закинуть', cast: '…', wait: '🎣 Смотать', bite: '❗ ПОДСЕЧЬ', reel: '🌀', show: '🐟', slack: '…' }[fishing.st];
    else if (player.rod && canFishHere()) ctx.tFish = '🎣 Рыбачить';
  }
  if (ctx.act) ctx.tAct = ctx.act.label;
  return ctx;
}
function interact() { const c = context(); if (c.act) c.act.fn(); }
function talk(key) {
  const L = {
    mihalych: () => { if (!player.rod) { player.rod = true; return [['Михалыч', 'Порыбачить хочешь? Держи удочку. Встань у края, жми F, а как клюнет — F ещё раз!']]; } return [['Михалыч', pick(['Клёв сегодня — загляденье!', 'Говорят, в заливе водится золотая рыбка. Я сорок лет ловлю — не видал.', 'Сом на рассвете берёт лучше всего.', 'Виктору не доверяй, сынок.'])]]; },
    viktor: () => [['Виктор', story.m >= MISSIONS.length ? '...' : 'Работа ждёт, Северов. Не трать моё время.']],
    bartender: () => [['Бармен', pick(['Что налить? Подходи к стойке — E.', 'Видел Лёху? Давно не заходил...', 'Сегодня DJ Жека жжёт!'])]],
    bouncer: () => [['Охранник', wanted() ? 'С копами на хвосте не пущу.' : pick(['Проходи. Без глупостей.', 'Фейсконтроль пройден.', 'Внутри не стрелять.'])]],
  };
  if (key == 'mihalych' && story.m == 2) return;
  if (key == 'viktor' && story.m == 0) return;
  dialog(L[key]());
}
function carjack(c) {
  if (c.driver == 'ai' || c.driver == 'cop') {
    const side = c.a - Math.PI / 2; const p = newPed(c.x + Math.cos(side) * 2.2, c.z + Math.sin(side) * 2.2, c.driver == 'cop' ? { cop: true, look: { female: false, shirt: 0x1a2a5a, longSleeve: true, hairStyle: 'cap', capCol: 0x10183a } } : {});
    p.state = 'flee'; p.t = 8; p.fx = player.x; p.fz = player.z; p.spd = 5; say(p, pick(LINES.car2));
    crime(c.driver == 'cop' ? 1.5 : 0.7); toast(c.driver == 'cop' ? 'Угнал полицейскую машину! Безумец.' : 'Машина угнана!');
  }
  enterCar(c);
}
let headSpot = null;
function enterCar(c) {
  fishing = null; player.car = c; c.driver = 'player'; setDriverVisible(c, false); c.m.inter.visible = true; player.look = 0; player.pitch = 0; player.enterT = 0.45; player.enterFrom = camera.getWorldPosition(new THREE.Vector3()); sfx.door();
  if (player.cur && !WEAPONS[player.cur].oneHand && !player.holstered) player.holstered = true;
  if (!headSpot) { headSpot = new THREE.SpotLight(0xfff0d0, 0, 60, 0.5, 0.5, 1.2); headSpot.target = new THREE.Object3D(); }
  c.m.body.add(headSpot); c.m.body.add(headSpot.target); headSpot.position.set(c.L / 2, 0.8, 0); headSpot.target.position.set(c.L / 2 + 10, -1, 0);
}
function exitCar() {
  const c = player.car; if (!c) return; c.driver = null; player.car = null; c.m.inter.visible = false; sfx.door();
  if (headSpot) { headSpot.intensity = 0; c.m.body.remove(headSpot); c.m.body.remove(headSpot.target); }
  scene.add(camera);
  for (const s of [-1, 1, 0]) { const a = c.a + s * Math.PI / 2, px = c.x + Math.cos(a) * (s ? c.Wd / 2 + 0.6 : c.L / 2 + 0.8), pz = c.z + Math.sin(a) * (s ? c.Wd / 2 + 0.6 : c.L / 2 + 0.8); if (!circleBlocked(px, pz, 0.3) || s == 0) { player.x = px; player.z = pz; break; } }
  player.a = c.a + player.look; player.look = 0;
}
function exitClub() { player.x = CLUB.door.x; player.z = CLUB.z1 + 2.5; player.a = Math.PI / 2; player.pitch = 0; toast('Ты вышел из клуба'); }
function tipDancer() {
  if (player.money < 50) { toast('Чаевые — $50. Денег нет. Может, порыбачить?'); return; }
  player.money -= 50; sfx.coin(); let best = dancers[0], bd = 99; for (const d of dancers) { const dd = d2(d.m.g.position.x, d.m.g.position.z, player.x, player.z); if (dd < bd) { bd = dd; best = d; } }
  best.spin = 3; toast(pick(['Танцовщица посылает тебе воздушный поцелуй 😘', 'Эффектный оборот вокруг шеста! 💸', '«Спасибо, красавчик!» 💖', 'Зал свистит и аплодирует 🎉']));
}
function buyDrink() {
  if (player.money < 20) { toast('Коктейль — $20. Не хватает.'); return; }
  player.money -= 20; drunk = Math.min(60, drunk + 18); player.hp = Math.min(100, player.hp + 15); sfx.coin(); toast(pick(['«Неоновый закат» 🍹 Мир слегка поплыл...', 'Текила-бум! 🥃 +15 здоровья', 'Фирменный «Розовый удар» 🍸']));
}

// ---------------- input ----------------
const keys = {};
let mouseDown = false, locked = false, joy = { x: 0, y: 0, on: false }, tFire = false, tJump = false, tBrake = false;
function tryLock() { if (!isTouch && renderer.domElement.requestPointerLock && state == 'play') { try { const r = renderer.domElement.requestPointerLock(); if (r && r.catch) r.catch(() => { }); } catch (e) { } } }
addEventListener('keydown', e => {
  if (state == 'map') { if (e.code == 'KeyM' || e.code == 'Escape') closeMap(); return; }
  if (state == 'shop') { if (e.code == 'Escape' || e.code == 'KeyE') closeShop(); return; }
  if (state != 'play') return;
  if (!keys[e.code]) onPress(e.code);
  keys[e.code] = true;
  if (['Space', 'ArrowUp', 'ArrowDown', 'Tab'].includes(e.code)) e.preventDefault();
});
addEventListener('keyup', e => { keys[e.code] = false; });
const cvs = renderer.domElement;
cvs.addEventListener('mousedown', e => {
  if (state != 'play') return;
  if (inDialog()) { nextLine(); return; }
  if (!locked) tryLock();
  if (e.button == 0) mouseDown = true; if (e.button == 2) aimHeld = true;
});
addEventListener('mouseup', e => { if (e.button == 0) mouseDown = false; if (e.button == 2) aimHeld = false; });
addEventListener('mousemove', e => { if (state != 'play') return; if (locked || (e.buttons & 2)) look(e.movementX, e.movementY, aimHeld ? 0.0013 : 0.0023); });
cvs.addEventListener('wheel', e => { if (state == 'play') cycleWeapon(e.deltaY > 0 ? 1 : -1); }, { passive: true });
cvs.addEventListener('contextmenu', e => e.preventDefault());
document.addEventListener('pointerlockchange', () => { const was = locked; locked = document.pointerLockElement === cvs; if (was && !locked && state == 'play') pauseGame(); });
function look(dx, dy, s) {
  if (player.car && camMode == 0) { player.look = clamp(player.look + dx * s, -2.2, 2.2); player.lookT = 1.5; }
  else if (player.car) { player.look = clamp(player.look + dx * s, -3, 3); player.lookT = 1.5; }
  else player.a += dx * s;
  player.pitch = clamp(player.pitch - dy * s, -1.45, 1.45);
}
function onPress(code) {
  if (inDialog()) { if (code == 'KeyE' || code == 'Enter' || code == 'Space') nextLine(); return; }
  if (player.dead) return;
  if (code == 'Escape' || code == 'KeyP') pauseGame();
  if (code == 'KeyE') interact();
  if (code == 'KeyF') fishPress();
  if (code == 'KeyR') reload();
  if (code == 'KeyQ') toggleHolster();
  if (code == 'KeyM') openMap();
  if (code == 'KeyV' && player.car) { camMode = 1 - camMode; player.look = 0; }
  if (code == 'KeyH' && player.car) { sfx.horn(); panic(player.x, player.z, 20); netSend({ t: 'horn' }); }
  const n = ['Digit1', 'Digit2', 'Digit3', 'Digit4'].indexOf(code); if (n >= 0 && player.weapons[WORDER[n]]) selectWeapon(WORDER[n]); else if (n >= 0) toast('Это оружие продаётся в «Калибре»');
  if (code == 'Digit0' || code == 'Backquote') { player.holstered = true; sfx.holster(); }
}
if (isTouch) {
  $('touch').style.display = 'block';
  const jEl = $('joy'), knob = $('knob'); let jid = null, lid = null, lx = 0, ly = 0;
  const jm = t => { const r = jEl.getBoundingClientRect(), c = toApp(r.left + r.width / 2, r.top + r.height / 2), q = toApp(t.clientX, t.clientY); let dx = q.x - c.x, dy = q.y - c.y; const m = Math.hypot(dx, dy), R0 = jEl.offsetWidth * 0.38; if (m > R0) { dx *= R0 / m; dy *= R0 / m; } joy.x = dx / R0; joy.y = dy / R0; const k0 = (jEl.offsetWidth - knob.offsetWidth) / 2; knob.style.left = (k0 + dx) + 'px'; knob.style.top = (k0 + dy) + 'px'; };
  jEl.addEventListener('touchstart', e => { e.preventDefault(); const t = e.changedTouches[0]; jid = t.identifier; joy.on = true; jm(t); }, { passive: false });
  $('look').addEventListener('touchstart', e => { e.preventDefault(); if (inDialog()) { nextLine(); return; } const t = e.changedTouches[0]; lid = t.identifier; const q = toApp(t.clientX, t.clientY); lx = q.x; ly = q.y; }, { passive: false });
  addEventListener('touchmove', e => { for (const t of e.changedTouches) { if (t.identifier === jid) jm(t); if (t.identifier === lid) { const q = toApp(t.clientX, t.clientY); look(q.x - lx, q.y - ly, 0.0055); lx = q.x; ly = q.y; } } }, { passive: false });
  addEventListener('touchend', e => { for (const t of e.changedTouches) { if (t.identifier === jid) { jid = null; joy.on = false; joy.x = joy.y = 0; knob.style.left = ''; knob.style.top = ''; } if (t.identifier === lid) lid = null; } });
  const bind = (id, fn, up) => { const el = $(id); el.addEventListener('touchstart', e => { e.preventDefault(); e.stopPropagation(); el.classList.add('on'); fn(); }, { passive: false }); el.addEventListener('touchend', e => { e.preventDefault(); el.classList.remove('on'); if (up) up(); }, { passive: false }); };
  bind('tAct', () => { if (inDialog()) nextLine(); else interact(); }); bind('tFish', () => fishPress()); bind('tReload', () => reload()); bind('tCam', () => { camMode = 1 - camMode; player.look = 0; });
  bind('tWeap', () => cycleWeapon(1)); bind('tMap', () => openMap()); bind('tPause', () => pauseGame()); bind('tHorn', () => { sfx.horn(); panic(player.x, player.z, 20); });
  bind('tJump', () => { tJump = true; }, () => { tJump = false; }); bind('tFire', () => { if (inDialog()) nextLine(); tFire = true; }, () => tFire = false); bind('tBrake', () => tBrake = true, () => tBrake = false);
}
function pauseGame() { if (state != 'play') return; state = 'pause'; $('pause').classList.remove('hide'); $('pstat').innerHTML = `Миссия: ${story.m < MISSIONS.length ? MISSIONS[story.m].title : 'сюжет пройден'}<br>Деньги: $${player.money} · Убийств: ${kills} · Рыб поймано: ${fishCaught}`; if (document.exitPointerLock) document.exitPointerLock(); setClubMusic(false, 0); if (engine) engine.g.gain.value = 0; }
$('bResume').addEventListener('click', () => { $('pause').classList.add('hide'); state = 'play'; tryLock(); });

// ---------------- ped AI ----------------
const camDir = new THREE.Vector3(), camPos = new THREE.Vector3();
function pedAI(p, dt, pd) {
  p.sayCd -= dt; if (p.flinch > 0) p.flinch -= dt;
  let mvx = 0, mvz = 0, run = false;
  const w = curW();
  // --- reactions
  if (!p.gang && !p.cop && w && !player.car && pd < 22 && p.state != 'flee' && p.state != 'cower' && !p.club) {
    const dx = p.x - camPos.x, dz = p.z - camPos.z, dy = 1.2 - camPos.y, t = dx * camDir.x + dy * camDir.y + dz * camDir.z;
    if (t > 0) { const px = camPos.x + camDir.x * t - p.x, pz = camPos.z + camDir.z * t - p.z, perp = Math.hypot(px, pz); if (perp < 0.9) p.aimedT += dt; else p.aimedT = Math.max(0, p.aimedT - dt); }
    if (p.aimedT > 0.3 && p.state != 'handsup') { p.state = 'handsup'; p.t = R(2.5, 4); say(p, pick(LINES.gun)); if (p.clerk) robbery(p); }
  } else p.aimedT = Math.max(0, p.aimedT - dt);
  if (player.car && Math.abs(player.car.v) > 7 && pd < 16 && (p.state == 'walk' || p.state == 'idle') && !p.keep) {
    const c = player.car, ca = Math.cos(c.a), sa = Math.sin(c.a), dx = p.x - c.x, dz = p.z - c.z, lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca;
    if (lx > 0 && lx < 13 && Math.abs(lz) < 2.4) { p.state = 'dodge'; p.t = 0.7; p.dodge = c.a + (lz >= 0 ? Math.PI / 2 : -Math.PI / 2); say(p, pick(LINES.car)); }
  }
  if (!player.car && !player.dead && pd < 0.65 && p.state != 'dance') {
    const a = Math.atan2(p.z - player.z, p.x - player.x), push = (0.65 - pd); if (!circleBlocked(p.x + Math.cos(a) * push, p.z + Math.sin(a) * push, 0.3)) { p.x += Math.cos(a) * push; p.z += Math.sin(a) * push; }
    if (player.speed > 1 && p.flinch <= 0 && !p.gang) { p.flinch = 0.35; say(p, pick(LINES.bump)); if (p.state == 'walk' && !p.keep) { p.state = 'idle'; p.idleKind = 'stand'; p.t = 2; p.annoyed = 2; } }
  }
  if ((p.state == 'idle' || p.state == 'walk') && !p.keep && pd < 3.5 && Math.random() < dt * 0.1) say(p, pick(LINES.hi));
  // --- states
  const st = p.state;
  p.t -= dt;
  if (st == 'walk') {
    p.spd = p.wound ? 0.9 : p.spd;
    if (p.t <= 0) { if (Math.random() < 0.25) { p.state = 'idle'; p.idleKind = pick(['stand', 'phone', 'cross', 'pockets', 'phone']); p.t = R(3, 9); } else { p.t = R(4, 10); p.ta = Math.floor(R(0, 4)) * Math.PI / 2; } }
    mvx = Math.cos(p.a) * p.spd; mvz = Math.sin(p.a) * p.spd;
  } else if (st == 'idle') {
    if (p.annoyed > 0) { p.annoyed -= dt; p.ta = Math.atan2(player.z - p.z, player.x - p.x); }
    else if (pd < 5 && !player.car && p.idleKind != 'talk') p.lookP = 1;
    if (p.t <= 0 && !p.keep) { p.state = 'walk'; p.t = R(4, 10); }
  } else if (st == 'flee' || st == 'dodge') {
    if (st == 'dodge') { p.ta = p.dodge; run = true; if (p.t <= 0) { p.state = 'flee'; p.t = 4; p.fx = player.x; p.fz = player.z; p.spd = 5; } }
    else { p.ta = Math.atan2(p.z - p.fz, p.x - p.fx) + Math.sin(time * 1.3 + p.idx) * 0.4; run = true; if (p.t <= 0) { p.state = p.club ? 'dance' : 'walk'; p.spd = R(1.1, 1.5); if (p.homeX !== undefined) { p.x = p.homeX; p.z = p.homeZ; } } }
    const sp = st == 'dodge' ? 5.5 : p.spd * (p.wound ? 0.6 : 1); mvx = Math.cos(p.a) * sp; mvz = Math.sin(p.a) * sp;
  } else if (st == 'cower') { if (p.t <= 0) { p.state = 'flee'; p.t = R(5, 8); p.fx = player.x; p.fz = player.z; p.spd = 5; } }
  else if (st == 'handsup') { p.ta = Math.atan2(player.z - p.z, player.x - p.x); if (p.t <= 0 && p.aimedT < 0.2) { if (p.keep) { p.state = 'idle'; } else { p.state = 'flee'; p.t = 7; p.fx = player.x; p.fz = player.z; p.spd = 5.2; } } else if (p.aimedT > 0.2) p.t = Math.max(p.t, 0.5); }
  else if (st == 'guard') {
    const engaged = (pd < 40 || p.alert) && !player.dead;
    if (engaged) {
      p.alert = 1; p.ta = Math.atan2(player.z - p.z, player.x - p.x);
      if (p.t <= 0) { p.t = R(1.2, 2.6); p.strafe = R(-1, 1); }
      let fwd = pd > 16 ? 3.2 : pd < 6 ? -1.8 : 0; mvx = Math.cos(p.a) * fwd - Math.sin(p.a) * (p.strafe || 0) * 1.6; mvz = Math.sin(p.a) * fwd + Math.cos(p.a) * (p.strafe || 0) * 1.6; run = Math.abs(fwd) > 2;
      p.shootCd -= dt; if (p.shootCd <= 0 && pd < 50 && Math.abs(angDiff(p.ta, p.a)) < 0.4) { p.shootCd = R(0.8, 1.7); const hx = p.x + Math.cos(p.a) * 0.6, hz = p.z + Math.sin(p.a) * 0.6; npcShoot(hx, 1.45, hz, p.accuracy, p.boss ? 12 : 9, p.armed == 'rifle' ? 'rifle' : 'pistol'); flashLight.position.set(hx, 1.5, hz); flashLight.intensity = Math.max(flashLight.intensity, 1.5); }
    } else if (p.t <= 0) { p.t = R(2, 5); p.ta = p.a + R(-1.5, 1.5); }
  }
  // turn smoothly
  const tr = (run ? 7 : 3.5) * dt; p.a += clamp(angDiff(p.ta, p.a), -tr, tr);
  // move with collision & avoidance
  if (mvx || mvz) {
    let nx = p.x + mvx * dt, nz = p.z + mvz * dt;
    const ahead = tileAt(p.x + Math.cos(p.a) * 1.2, p.z + Math.sin(p.a) * 1.2);
    const blocked = circleBlocked(nx, nz, 0.3) || (st == 'walk' && ahead == ROAD && tileAt(p.x, p.z) != ROAD && Math.random() > 0.004) || (st == 'walk' && (!!inShop(nx, nz) != !!inShop(p.x, p.z) || inClub(nx, nz) != inClub(p.x, p.z)));
    if (blocked) {
      if (st == 'walk') { p.ta = p.a + (Math.random() < 0.5 ? 1 : -1) * Math.PI / 2; if (Math.random() < 0.2) p.ta = p.a + Math.PI; }
      else { for (const off of [0.6, -0.6, 1.2, -1.2, 2, -2]) { const ax = p.x + Math.cos(p.a + off) * Math.hypot(mvx, mvz) * dt, az = p.z + Math.sin(p.a + off) * Math.hypot(mvx, mvz) * dt; if (!circleBlocked(ax, az, 0.3)) { nx = ax; nz = az; p.ta = p.a + off; break; } } }
      if (circleBlocked(nx, nz, 0.3)) { nx = p.x; nz = p.z; }
    }
    p.speed = Math.hypot(nx - p.x, nz - p.z) / dt; p.x = nx; p.z = nz;
  } else p.speed = 0;
  for (const c of cars) if (Math.abs(c.x - p.x) < 4 && Math.abs(c.z - p.z) < 4) pushOutOfCar(p, 0.3, c);
}
function robbery(p) {
  if (p.robbedT > time) return; p.robbedT = time + 120;
  setTimeout(() => { if (p.dead) return; const amt = Math.floor(R(150, 400)); dropCash(p.x + Math.cos(p.a) * 1.2, p.z + Math.sin(p.a) * 1.2, amt); say(p, 'Забирай всё! Только не стреляй!'); crime(2); toast('Ограбление! Касса твоя, но копы уже едут'); }, 900);
}
function animPed(p, dt, pd) {
  poseClear(); let base, k = 9;
  if (p.dead) { base = poseDead(Math.min(1, p.deadT / 0.9), p.fallDir || 1, p.seedv); k = 14; }
  else {
    const s = p.speed;
    const stride = s > 2.5 ? 2.4 : 1.35; p.ph += Math.PI * 2 * s / stride * dt;
    const r = clamp((s - 1.9) / 2.2, 0, 1), a = clamp(s / 1.2, 0, 1);
    switch (p.state) {
      case 'idle': base = s > 0.2 ? poseGait(p.ph, r, a) : poseIdle(time + p.idx * 3.1, p.idleKind); break;
      case 'handsup': base = poseHandsUp(time + p.idx); k = 12; break;
      case 'cower': base = poseCower(time + p.idx); k = 10; break;
      case 'dance': base = poseDance(time * (1 + p.idx % 3 * 0.07) + p.idx, p.dance); break;
      case 'dodge': base = poseGait(p.ph, 1, 1); P(B_UAL, 0.5, 0, 2.2); P(B_UAR, -0.5, 0, 2.2); k = 14; break;
      case 'guard': base = p.alert ? poseAim(time, p.ph, a) : (s > 0.2 ? poseGait(p.ph, r, a) : poseIdle(time + p.idx, 'stand')); break;
      default: base = s > 0.15 ? poseGait(p.ph, r, a, p.wound ? 0.6 : 0) : poseIdle(time + p.idx * 3.1, 'stand');
    }
    if (p.state == 'flee' && s > 0.2 && Math.random() < 0.001) say(p, pick(LINES.panic));
  }
  const fl = p.flinch > 0 ? p.flinch / 0.45 : 0;
  const lookAt = !p.dead && (p.lookP || p.state == 'handsup' || p.annoyed > 0) && pd < 8;
  p.lookP = 0;
  applyPose(p.m, base, k, dt, b => {
    if (fl > 0) { b[B_CHS].rotation.z += fl * 0.35; b[B_HED].rotation.z += fl * 0.3; b[B_SPN].rotation.x += fl * 0.15 * p.seedv; }
    if (lookAt) { const rel = angDiff(Math.atan2(player.z - p.z, player.x - p.x), p.a); b[B_HED].rotation.y = clamp(-rel, -1.1, 1.1); b[B_HED].rotation.z += clamp((camera.position.y - 1.6) * 0.1, -0.3, 0.3); }
  });
}

// ---------------- update ----------------
let stepT = 0, sirenT = 0;
function update(dt) {
  time += dt; frameN++;
  if (toastT > 0 && (toastT -= dt) <= 0) ui.toast.classList.add('hide');
  if (bigT > 0 && (bigT -= dt) <= 0) ui.big.classList.add('hide');
  updateBubbles(dt);
  if (inDialog()) { animDancers(dt); return; }
  tod = (tod + dt / 1200) % 1;
  if (drunk > 0) drunk -= dt; if (hurtFlash > 0) hurtFlash -= dt; if (shake > 0) shake -= dt; if (player.boost > 0) player.boost -= dt;
  kick = smooth(kick, 0, 7, dt);
  storyUpdate(dt); updateRoute(dt); updateTrafficLights(time);
  if (player.dead) { player.deadT += dt; if (player.deadT > 4) respawn(); }
  if (time - lastCrime > 9 && heat > 0) { const nearCop = cars.some(c => c.driver == 'cop' && d2(c.x, c.z, player.x, player.z) < 40); heat = Math.max(0, heat - dt * (nearCop ? 0.03 : 0.22)); }
  if (!player.dead && wanted() == 0 && player.hp < 100) player.hp = Math.min(100, player.hp + dt * 1.2);
  camera.getWorldPosition(camPos); camera.getWorldDirection(camDir);

  // ---------- player
  let mx = 0, mz = 0;
  if (keys.KeyW || keys.ArrowUp) mz += 1; if (keys.KeyS || keys.ArrowDown) mz -= 1; if (keys.KeyA || keys.ArrowLeft) mx -= 1; if (keys.KeyD || keys.ArrowRight) mx += 1;
  if (joy.on) { mx = joy.x; mz = -joy.y; }
  const k = curW(), firing = (mouseDown || tFire || keys.ControlLeft) && !player.dead;
  shotCd -= dt;
  if (player.reload > 0 && k) { player.reload -= dt; vmState.reloadT += dt; if (player.reload <= 0) { const w = WEAPONS[k], inv = player.weapons[k], take = Math.min(w.mag - inv.mag, inv.res); inv.mag += take; inv.res -= take; } }
  const px0 = player.x, pz0 = player.z;
  if (!player.dead) {
    if (player.car) {
      const c = player.car; let thr = mz, st = mx;
      if (joy.on && isTouch) { thr = clamp(-joy.y * 1.3, -1, 1); st = clamp(joy.x * 1.2, -1, 1); }
      driveCar(c, thr, st, dt, keys.Space || tBrake);
      player.x = c.x; player.z = c.z;
      if (player.lookT > 0) player.lookT -= dt; else player.look *= Math.pow(0.05, dt);
      player.a = c.a;
      if (k && firing) { if (!(player.carAimT > 0)) vmState.draw = 0; player.carAimT = 2.5; }
      if (k && firing && shotCd <= 0 && (WEAPONS[k].auto || !player.firedHeld)) fire();
      if (c.hp <= 0) destroyCar(c, true);
      if (headSpot) headSpot.intensity = envNight > 0.3 ? 2.5 * envNight : 0;
    } else {
      const m = Math.hypot(mx, mz);
      const sprint = (keys.ShiftLeft || keys.ShiftRight || (isTouch && m > 0.92)) && !aimHeld;
      if (m > 0.1) {
        const sp = (sprint ? (player.boost > 0 ? 9 : 7.2) : 4.2) * Math.min(1, m) * (drunk > 0 ? 0.85 : 1) * (aimHeld ? 0.6 : 1);
        const fx = Math.cos(player.a), fz = Math.sin(player.a), rx = -fz, rz = fx;
        let vx = (fx * mz + rx * mx) / Math.max(1, m) * sp, vz = (fz * mz + rz * mx) / Math.max(1, m) * sp;
        if (drunk > 0) { vx += Math.sin(time * 1.7) * 1.2; vz += Math.cos(time * 1.3) * 1.2; }
        const outside = player.z > CLUB.z1 - 0.2, door = wanted() > 0 && outside;
        const nx = player.x + vx * dt, nz = player.z + vz * dt;
        if (!circleBlocked(nx, player.z, 0.3, door)) player.x = nx;
        if (!circleBlocked(player.x, nz, 0.3, door)) player.z = nz;
        if (door && cg(player.x, player.z - 0.6) == 3 && Math.random() < 0.02) toast('Охранник: «С копами на хвосте не пущу!»');
        player.bob += sp * dt * 1.7; stepT -= dt * sp; if (stepT <= 0 && player.grounded) { stepT = 2.4; sfx.step(sprint ? 1.4 : 1); }
      }
      for (const c of cars) if (Math.abs(c.x - player.x) < 4 && Math.abs(c.z - player.z) < 4) pushOutOfCar(player, 0.3, c);
      if ((keys.Space || tJump) && player.grounded) { player.vy = 5; player.grounded = false; }
      player.vy -= 15 * dt; player.y += player.vy * dt; if (player.y <= 0) { player.y = 0; player.vy = 0; player.grounded = true; }
      if (k && firing && shotCd <= 0 && (WEAPONS[k].auto || !player.firedHeld)) fire();
    }
  }
  player.firedHeld = firing;
  player.speed = Math.hypot(player.x - px0, player.z - pz0) / dt;
  updateFishing(dt);
  for (let i = cash.length - 1; i >= 0; i--) { const m = cash[i]; m.m.rotation.y += dt * 3; m.m.position.y = 0.3 + Math.sin(time * 4 + i) * 0.08; if (!player.dead && d2(m.x, m.z, player.x, player.z) < (player.car ? 3 : 1.4)) { player.money += m.amt; sfx.coin(); toast(`+$${m.amt}`, 1); scene.remove(m.m); cash.splice(i, 1); } }

  // ---------- police
  const want = wanted(), cops = cars.filter(c => c.driver == 'cop');
  if (cops.length < Math.min(5, want + (want >= 3 ? 1 : 0)) && Math.random() < 0.015) spawnCop();
  if (want > 0) { sirenT -= dt; if (sirenT <= 0 && cops.some(c => d2(c.x, c.z, player.x, player.z) < 90)) { sirenT = 0.5; sfx.siren(); } }
  // ---------- cars
  for (const c of cars) {
    if (c.removed || c.driver == 'remote') continue;
    const pd = d2(c.x, c.z, player.x, player.z);
    if (c.driver == 'ai') { aiCar(c, dt, pd); if (c.hp <= 0) destroyCar(c, false); }
    else if (c.driver == 'cop') {
      if (want == 0 && pd > 80) { removeCar(c); continue; }
      const des = Math.atan2(player.z - c.z, player.x - c.x), df = angDiff(des, c.a);
      let thr = pd > 14 ? 1 : (c.v > 1 ? -1 : 0), st = clamp(df * 2, -1, 1);
      if (want == 0) { thr = 0.3; st = 0; }
      if (Math.abs(c.v) < 1 && thr > 0) c.stuck += dt; else c.stuck = Math.max(0, c.stuck - dt);
      if (c.stuck > 1.2) { c.rev = 1.3; c.stuck = 0; }
      if (c.rev > 0) { c.rev -= dt; thr = -1; st = -st; }
      driveCar(c, thr, st, dt, pd < 20 && Math.abs(c.v) > 8);
      c.shootCd -= dt;
      if (want > 0 && !player.dead && pd < 45 && c.shootCd <= 0) { c.shootCd = R(0.8, 1.5) / (0.6 + want * 0.25); npcShoot(c.x, 1.5, c.z, 0.45 + want * 0.05, 8); }
      if (c.hp <= 0) destroyCar(c, true);
    } else if (c !== player.car) { driveCar(c, 0, 0, dt, true); if (c.hp <= 0) destroyCar(c, false); }
    if (c.wreck) { c.fire -= dt; c.smoke -= dt; if (c.smoke <= 0 && pd < 120) { c.smoke = 0.12; part(c.x + R(-1, 1), 1.5, c.z + R(-1, 1), R(-.3, .3), R(1.5, 3), R(-.3, .3), c.fire > 0 ? 0xff7722 : 0x333333, c.fire > 0 ? 1 : 1.6, 1.4, 1.5, 0, c.fire > 0); } }
    else if (c.hp < 35) { c.smoke -= dt; if (c.smoke <= 0 && pd < 120) { c.smoke = 0.15; part(c.x + Math.cos(c.a) * 2, 1, c.z + Math.sin(c.a) * 2, 0, 1.5, 0, c.hp < 15 ? 0xff8833 : 0x555555, 0.8, 1, 1.2, 0, c.hp < 15); } if (c.hp < 15) c.hp -= dt * 1.5; }
    if (c === player.car && c.v > 3 && Math.random() < dt * 8 * (keys.KeyW || keys.ArrowUp || joy.y < -0.3 ? 1 : 0.2)) part(c.x - Math.cos(c.a) * c.L / 2, 0.3, c.z - Math.sin(c.a) * c.L / 2, -Math.cos(c.a) * 0.5, 0.5, -Math.sin(c.a) * 0.5, 0x777777, 0.25, 0.8, 0.6, 0);
    c.m.g.visible = pd < 330;
    if (c.m.g.visible) syncCar(c, dt);
  }
  cars = cars.filter(c => !c.removed);
  for (let i = 0; i < cars.length; i++) for (let j = i + 1; j < cars.length; j++) {
    const a = cars[i], b = cars[j]; if (Math.abs(a.x - b.x) > 5 || Math.abs(a.z - b.z) > 5) continue;
    const dd = d2(a.x, a.z, b.x, b.z), md = (a.Wd + b.Wd) / 2 + 0.35 + Math.abs(Math.sin(angDiff(Math.atan2(b.z - a.z, b.x - a.x), a.a))) * 0 + Math.abs(Math.cos(angDiff(Math.atan2(b.z - a.z, b.x - a.x), a.a))) * (a.L - a.Wd) / 2 + Math.abs(Math.cos(angDiff(Math.atan2(a.z - b.z, a.x - b.x), b.a))) * (b.L - b.Wd) / 2;
    if (dd < md && dd > 0) {
      const nx = (b.x - a.x) / dd, nz = (b.z - a.z) / dd, push = (md - dd) / 2;
      if (!carHits(a.x - nx * push, a.z - nz * push, a.a, a)) { a.x -= nx * push; a.z -= nz * push; } if (!carHits(b.x + nx * push, b.z + nz * push, b.a, b)) { b.x += nx * push; b.z += nz * push; }
      const rel = Math.abs(a.v - b.v); if (rel > 7) { a.hp -= rel * 1.2; b.hp -= rel * 1.2; spark((a.x + b.x) / 2, 0.8, (a.z + b.z) / 2, 10); if (a.driver == 'player' || b.driver == 'player') { sfx.crash(); shake = 0.4; const o = a.driver == 'player' ? b : a; if (o.driver == 'cop') crime(0.4); else if (o.driver == 'ai') o.panic = 4; } }
      a.v *= 0.6; b.v *= 0.6;
    }
  }
  for (const c of cars) {
    const sp = Math.abs(c.v), ca = Math.cos(c.a), sa = Math.sin(c.a);
    if (sp < 3.5) continue;
    for (const p of peds) {
      if (p.dead || Math.abs(p.x - c.x) > 3.5 || Math.abs(p.z - c.z) > 3.5) continue;
      const dx = p.x - c.x, dz = p.z - c.z, lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca;
      if (Math.abs(lx) < c.L / 2 + 0.3 && Math.abs(lz) < c.Wd / 2 + 0.3) { killPed(p, c.driver == 'player', ca, sa); p.x += ca * sp * 0.12; p.z += sa * sp * 0.12; c.v *= 0.9; if (c.driver == 'player') shake = 0.25; }
    }
    if (!player.car && !player.dead && c.driver != 'player') {
      const dx = player.x - c.x, dz = player.z - c.z, lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca;
      if (Math.abs(lx) < c.L / 2 + 0.35 && Math.abs(lz) < c.Wd / 2 + 0.35 && sp > 5) { hurt(sp * 2.2); shake = 0.5; player.vy = 4; player.grounded = false; const kx = player.x + ca * 2.5, kz = player.z + sa * 2.5; if (!circleBlocked(kx, kz, 0.3)) { player.x = kx; player.z = kz; } c.v *= 0.5; }
    }
  }
  // ---------- peds
  let alive = 0;
  for (const p of peds) {
    if (p.removed) continue;
    const pd = d2(p.x, p.z, player.x, player.z);
    if (p.dead) { p.deadT += dt; if (p.deadT > 45 && !p.keep && pd > 40) { removePed(p); continue; } }
    else { if (!p.keep && !p.club) alive++; if (pd < 160 || p.state == 'flee') pedAI(p, dt, pd); }
    const vis = pd < 105 && !p.hidden; p.m.g.visible = vis;
    if (vis) {
      p.m.g.position.set(p.x, 0, p.z); p.m.g.rotation.y = -p.a;
      if (pd < 45 || (frameN + p.idx) % 3 == 0) animPed(p, pd < 45 ? dt : dt * 3, pd);
    }
  }
  peds = peds.filter(p => !p.removed);
  if (alive < (LOWQ ? 30 : 42) && Math.random() < 0.3) spawnRandomPed(true);
  if (cars.filter(c => c.driver == 'ai').length < (LOWQ ? 14 : 18) && Math.random() < 0.05) spawnAICar(true);
  if (cars.length > 40) { const j = cars.find(c => !c.driver && !c.mission && !c.locked && d2(c.x, c.z, player.x, player.z) > 140); if (j) removeCar(j); }
  // ---------- fx
  for (const p of parts) {
    if (p.life <= 0) continue; p.life -= dt; if (p.life <= 0) { p.s.visible = false; continue; }
    p.v[1] += p.grav * dt; p.s.position.x += p.v[0] * dt; p.s.position.y += p.v[1] * dt; p.s.position.z += p.v[2] * dt; if (p.s.position.y < 0.05) { p.s.position.y = 0.05; p.v[1] = 0; p.v[0] *= 0.8; p.v[2] *= 0.8; }
    const s = p.size + p.grow * (p.max - p.life); p.s.scale.set(s, s, 1); p.s.material.opacity = clamp(p.life / p.max, 0, 1);
  }
  for (const d of decals) if (d.visible && d.userData.grow) { const t = d.userData.target; d.scale.x = Math.min(t, d.scale.x + dt * 0.35); d.scale.z = Math.min(t * 0.85, d.scale.z + dt * 0.3); if (d.scale.x >= t) d.userData.grow = false; }
  for (const c of casings) if (c.life > 0) { c.life -= dt; c.v.y -= 9.8 * dt; c.m.position.addScaledVector(c.v, dt); c.m.rotation.x += dt * 15; c.m.rotation.y += dt * 9; if (c.m.position.y < 0.02) { c.m.position.y = 0.02; c.v.y *= -0.35; c.v.x *= 0.6; c.v.z *= 0.6; } if (c.life <= 0) c.m.visible = false; }
  for (const r of ripples) if (r.life > 0) { r.life -= dt; const u = 1 - r.life / 1.2; r.m.scale.setScalar((0.2 + u * 1.6) * r.s); r.m.material.opacity = (1 - u) * 0.5; if (r.life <= 0) r.m.visible = false; }
  for (const t of tracers) if (t.life > 0) { t.life -= dt; t.l.material.opacity = t.life / 0.06; if (t.life <= 0) t.l.visible = false; }
  flashLight.intensity = Math.max(0, flashLight.intensity - dt * 25);
  if (muzzle.visible && vmState.recoil < 0.7) muzzle.visible = false;
  animDancers(dt);
}
function setupDancers() {
  const cols = [0xff3fd0, 0x3fdcff, 0xffd84f];
  CLUB_POLES().forEach((p, i) => {
    const m = makePerson({ female: true, dress: true, shirt: cols[i], dressCol: cols[i], skin: [0xf3d0b0, 0xd29a6e, 0xffe0c8][i], hair: [0x1a0d05, 0xe6c35c, 0x8b2a10][i], hairStyle: 'long', heels: true, shoes: 0x111111, longSleeve: false, jacket: null, glasses: false, scale: 1 });
    m.g.position.set(p.x, 0.6, p.z); dancers.push({ m, p, t: i * 2, spin: 0, k: i });
  });
}
function animDancers(dt) {
  for (const d of dancers) {
    d.t += dt * (1 + d.spin * 1.5); if (d.spin > 0) d.spin -= dt;
    const ang = d.t * 0.6 + d.k * 2, r = 0.42;
    d.m.g.position.set(d.p.x + Math.cos(ang) * r, 0.6, d.p.z + Math.sin(ang) * r);
    d.m.g.rotation.y = -(ang + Math.PI) + Math.sin(d.t * 1.5) * 0.5;
    if (d2(d.p.x, d.p.z, player.x, player.z) > 60) continue;
    poseClear(); const base = poseDance(d.t * 0.8, 1);
    P(B_UAL, -0.2, 0, 2.9); P(B_FAL, 0, 0, 0.2); P(B_UAR, -0.4 + Math.sin(d.t * 2) * 0.3, 0, 1.2 + Math.sin(d.t * 1.7) * 0.6); P(B_FAR, 0, 0, 0.8 + Math.sin(d.t * 2.3) * 0.4);
    P(B_HIP, Math.sin(d.t * 2) * 0.15, Math.sin(d.t * 1.1) * 0.3, 0); P(B_SPN, -Math.sin(d.t * 2) * 0.12, 0, 0.05 + Math.sin(d.t) * 0.08); P(B_HED, 0, Math.sin(d.t * 0.9) * 0.4, -0.1 + Math.sin(d.t * 2) * 0.1);
    P(B_THL, 0.1, 0, 0.25 + Math.sin(d.t * 2) * 0.2); P(B_SNL, 0, 0, -0.5 - Math.max(0, Math.sin(d.t * 2)) * 0.4); P(B_THR, -0.1, 0, -0.1); P(B_SNR, 0, 0, -0.15); P(B_FTL, 0, 0, 0.4); P(B_FTR, 0, 0, 0.35);
    applyPose(d.m, base, 8, dt);
  }
}
function setupStatic() {
  const sn = (key, x, z, a, o) => { const p = newPed(x, z, Object.assign({ story: key, keep: true, state: 'idle' }, o)); p.a = p.ta = a; p.homeX = x; p.homeZ = z; npc[key] = p; return p; };
  sn('viktor', 108.5, 84, Math.PI, { name: 'Виктор', idleKind: 'cross', look: { female: false, shirt: 0xf4f4f4, pants: 0xf4f4f4, jacket: 0xf0f0f0, hair: 0x111111, hairStyle: 'short', glasses: true, skin: 0xe0ac69, longSleeve: true, beard: true } });
  sn('bartender', 80.2, 96, 0, { name: 'Бармен', idleKind: 'stand', look: { female: false, shirt: 0x111111, longSleeve: true, hairStyle: 'buzz' } });
  sn('mihalych', 318, 148.4, Math.PI / 2, { name: 'Михалыч', idleKind: 'pockets', look: { female: false, shirt: 0x556b2f, pants: 0x333322, hairStyle: 'hat', capCol: 0x6b5a3a, hair: 0x999999, beard: true, longSleeve: true, jacket: 0x4a5a2a } });
  sn('bouncer', 100.3, 115.6, Math.PI / 2, { name: 'Охранник', idleKind: 'cross', look: { female: false, shirt: 0x0a0a0a, pants: 0x0a0a0a, jacket: 0x0a0a0a, hairStyle: 'bald', glasses: true, skin: 0x7a4a2c, longSleeve: true, scale: 1.08 } });
  for (const k in SHOPS) { const s = SHOPS[k], c = s.counter.clerk; const p = sn('clerk_' + k, c.x, c.z, c.a, { idleKind: 'stand', look: k == 'gun' ? { female: false, shirt: 0x3a4a2a, hairStyle: 'cap', capCol: 0x2a2a2a, beard: true } : { female: true, shirt: 0x2a8a5a } }); p.clerk = true; }
  for (let i = 0; i < 10; i++) { const a = i / 10 * Math.PI * 2; const p = newPed(96 + Math.cos(a) * 8.5, 92 + Math.sin(a) * 8.5 + 1, { state: 'dance', keep: true, club: true }); p.a = p.ta = Math.atan2(90 - p.z, 96 - p.x); p.homeX = p.x; p.homeZ = p.z; }
  const bk = new Batch(); bk.cyl(319.2, 0.25, 147.3, 0.25, 0.2, 0.5, 10, 0x3a6aa0); bk.box(316.8, 0.2, 147.2, 0.5, 0.4, 0.35, 0x2a5a8a); bk.mesh(vcMat);
}

// ---------------- render ----------------
const C = { nTop: new THREE.Color(0x02040c), nBot: new THREE.Color(0x0e0a22), dTop: new THREE.Color(0x2f6fd0), dBot: new THREE.Color(0xb4d8f2), sun: new THREE.Color(0xff8a50) };
const cTop = new THREE.Color(), cBot = new THREE.Color();
let envNight = 0;
const interiorLight = new THREE.PointLight(0xfff2e0, 0, 16, 1.4); scene.add(interiorLight);
function updateInteriorLight() {
  const sh = inShop(player.x, player.z);
  if (sh && !player.car) { interiorLight.position.set((sh.x0 + sh.x1) / 2, 4, (sh.z0 + sh.z1) / 2); interiorLight.distance = 22; interiorLight.intensity = 2.2; }
  else if (player.car && camMode == 0) { const p = player.car.m.body.localToWorld(new THREE.Vector3(player.car.m.eye.x + 0.3, player.car.m.eye.y + 0.1, 0)); interiorLight.position.copy(p); interiorLight.distance = 2.2; interiorLight.intensity = envNight * 0.6; }
  else interiorLight.intensity = 0;
}
function envUpdate() {
  const ang = (tod - 0.25) * Math.PI * 2, sy = Math.sin(ang), day = clamp(sy * 2.2 + 0.25, 0, 1), night = 1 - day; envNight = night;
  cTop.copy(C.nTop).lerp(C.dTop, day); cBot.copy(C.nBot).lerp(C.dBot, day);
  const dusk = clamp(1 - Math.abs(sy) * 4, 0, 1); cBot.lerp(C.sun, dusk * 0.55);
  skyMat.uniforms.top.value.copy(cTop); skyMat.uniforms.bot.value.copy(cBot); scene.fog.color.copy(cBot);
  const sd = new THREE.Vector3(Math.cos(ang), Math.max(-0.2, sy), 0.35).normalize(); skyMat.uniforms.sunDir.value.copy(sd); skyMat.uniforms.sunCol.value.setRGB(1, 0.75 + day * 0.2, 0.5 + day * 0.4).multiplyScalar(clamp(sy * 4 + 0.3, 0, 1));
  hemi.intensity = 0.38 + 0.62 * day; sun.intensity = (0.05 + 1.6 * day) * (sy > -0.05 ? 1 : 0.3); amb.intensity = 0.26 + 0.14 * night;
  sun.color.setHex(dusk > 0.3 ? 0xffb080 : 0xfff2d8);
  const cx = camPos;
  if (sy > 0) { sun.position.set(cx.x + sd.x * 150, sd.y * 150, cx.z + sd.z * 150); } else { sun.position.set(cx.x - sd.x * 150, 120, cx.z - sd.z * 150); sun.intensity = 0.15; sun.color.setHex(0x8090c0); }
  sun.target.position.set(cx.x, 0, cx.z);
  const fn = night * 0.9; FAC.office.emissiveIntensity = fn; FAC.brick.emissiveIntensity = fn; FAC.classic.emissiveIntensity = fn; storeMat.emissiveIntensity = 0.15 + night * 0.9;
  bulbMat.color.setScalar(0.35 + night * 0.9); poolMat.opacity = night * 0.42; glowMat.color.setScalar(0.8 + night * 0.4);
  starMat.opacity = clamp(night * 1.3 - 0.3, 0, 1); stars.position.copy(cx); sky.position.copy(cx);
  moon.position.set(cx.x - Math.cos(ang) * 600, Math.max(-100, -sy * 500), cx.z - 200); moon.material.opacity = night;
  scene.fog.near = 45 + day * 50; scene.fog.far = 280 + day * 200;
  headMat.color.setScalar(0.7 + night * 0.6);
  const t = time;
  clubLights.forEach((l, i) => { l.position.set(96 + Math.cos(t * 0.8 + i * 2.1) * 8, 6, 96 + Math.sin(t * 0.8 + i * 2.1) * 8); l.intensity = 1.6 + Math.sin(t * 6 + i) * 0.8; });
  beams.forEach((b, i) => { b.rotation.x = Math.sin(t * 0.9 + i) * 0.6; b.rotation.z = Math.cos(t * 0.7 + i * 1.3) * 0.6; });
  discoBall.rotation.y = t * 0.8;
  waterTex.offset.set(t * 0.004, t * 0.002);
  const clock = Math.floor(tod * 24 * 60); return `${String(Math.floor(clock / 60)).padStart(2, '0')}:${String(clock % 60).padStart(2, '0')}`;
}
let lastHud = '';
const _v = new THREE.Vector3();
function updateViewmodels(dt) {
  const k = curW();
  if (player.carAimT > 0) player.carAimT -= dt;
  for (const q of WORDER) VM[q].g.visible = q == k && !(player.car && (camMode == 1 || !(player.carAimT > 0)));
  vmState.draw = Math.min(1, vmState.draw + dt * 3.5); vmState.recoil = Math.max(0, vmState.recoil - dt * 9);
  if (k) {
    const v = VM[k], w = WEAPONS[k], ads = vmState.ads = smooth(vmState.ads, aimHeld && !player.car ? 1 : 0, 12, dt);
    const sprinting = player.speed > 6 && !player.car;
    const bobA = player.car ? 0 : clamp(player.speed / 5, 0, 1) * (1 - ads * 0.8);
    const dA = player.a - vmState.lastA, dP = player.pitch - vmState.lastP; vmState.lastA = player.a; vmState.lastP = player.pitch;
    vmState.sway[0] = smooth(vmState.sway[0], clamp(-dA * 2, -0.06, 0.06), 10, dt); vmState.sway[1] = smooth(vmState.sway[1], clamp(dP * 2, -0.05, 0.05), 10, dt);
    const hip = w.hip, ad = v.ads, dr = 1 - vmState.draw, rl = player.reload > 0 ? Math.sin(Math.min(1, vmState.reloadT / w.reload) * Math.PI) : 0;
    const x = lerp(hip[0], ad[0], ads) + Math.cos(player.bob * 0.5) * 0.012 * bobA + vmState.sway[0] * 0.3;
    const y = lerp(hip[1], ad[1], ads) - Math.abs(Math.sin(player.bob * 0.5)) * 0.012 * bobA - dr * 0.25 - rl * 0.06 + vmState.sway[1] * 0.3 - (sprinting ? 0.04 : 0);
    const z = lerp(hip[2], ad[2], ads) + vmState.recoil * 0.05 * w.recoil;
    v.g.position.set(x, y, z);
    v.g.rotation.set(vmState.recoil * 0.12 * w.recoil + dr * -0.8 - rl * 0.4 + (sprinting ? -0.35 : 0), vmState.sway[0] + (sprinting ? 0.6 : 0), rl * 0.5 + (player.car ? -0.15 : 0));
    if (v.slide) v.slide.position.z = vmState.recoil > 0.6 ? 0.04 : 0;
    if (v.mag) { v.mag.position.y = (k == 'rifle' ? -0.02 : -0.08) - (rl > 0.3 ? rl * 0.25 : 0); v.mag.visible = rl < 0.7 || k == 'pistol'; }
    if (v.pump) { if (vmState.pumpT > 0) { vmState.pumpT += dt; const u = vmState.pumpT; v.pump.position.z = u > 0.25 && u < 0.6 ? Math.sin((u - 0.25) / 0.35 * Math.PI) * 0.09 : 0; if (u > 0.6) vmState.pumpT = 0; } }
    camera.fov = lerp(72, 52, ads);
  } else camera.fov = 72;
  // fishing rod
  rod.g.visible = !!fishing && !player.car;
  if (fishing) {
    const f = fishing; let rx = 0.55, bend = 0, crank = 0;
    if (f.st == 'cast') { const u = f.t; rx = u < 0.35 ? lerp(0.55, 1.35, u / 0.35) : u < 0.55 ? lerp(1.35, 0.1, (u - 0.35) / 0.2) : lerp(0.1, 0.35, Math.min(1, (u - 0.55) / 0.4)); bend = u > 0.35 && u < 0.6 ? -0.25 : 0.05; }
    else if (f.st == 'wait') { rx = 0.35; bend = -0.02 - (f.dip > 0 ? 0.08 : 0); }
    else if (f.st == 'bite') { rx = 0.3 + Math.sin(time * 25) * 0.04; bend = -0.35 - Math.sin(time * 18) * 0.1; }
    else if (f.st == 'reel') { rx = 0.75; bend = -0.45 - Math.sin(time * 9) * 0.12; crank = 1; }
    else if (f.st == 'show') { rx = 0.95; bend = -0.2; }
    else { rx = 0.55 + Math.sin(time * 1.3) * 0.02; }
    rod.g.position.set(0.2, -0.24 + Math.sin(player.bob * 0.5) * 0.005, -0.3); rod.g.rotation.set(rx, -0.08, 0.05);
    rod.segs.forEach((s, i) => s.rotation.x = bend * (0.15 + i * 0.12));
    rod.crank.rotation.x -= crank * dt * 22; rod.handL.visible = crank > 0;
    // bobber & line
    bobber.visible = f.st != 'idle' && f.st != 'show'; if (f.bx !== undefined) bobber.position.set(f.bx, f.by, f.bz);
    const tip = rod.tip.getWorldPosition(_v); const end = f.st == 'idle' ? null : f.st == 'show' && fishModel ? fishModel.getWorldPosition(new THREE.Vector3()).add(new THREE.Vector3(0, 0.15, 0)) : bobber.position;
    fishLine.visible = !!end;
    if (end) { const p = fishLineG.attributes.position, sag = (f.st == 'wait' ? 1.2 : f.st == 'cast' ? 0.2 : 0.05) * Math.min(1, tip.distanceTo(end) / 6); for (let i = 0; i < LINE_N; i++) { const u = i / (LINE_N - 1); p.setXYZ(i, lerp(tip.x, end.x, u), lerp(tip.y, end.y, u) - Math.sin(u * Math.PI) * sag, lerp(tip.z, end.z, u)); } p.needsUpdate = true; }
    ui.bite.classList.toggle('hide', f.st != 'bite');
  } else { bobber.visible = false; fishLine.visible = false; ui.bite.classList.add('hide'); }
  camera.updateProjectionMatrix();
}
function render(dt) {
  const clk = envUpdate();
  if (player.car) {
    const c = player.car;
    if (camMode == 0) {
      if (camera.parent !== c.m.body) c.m.body.add(camera);
      camera.position.copy(c.m.eye); camera.position.y += Math.sin(time * 30) * Math.min(0.01, Math.abs(c.v) * 0.0004);
      camera.rotation.set(player.pitch + kick, -player.look - Math.PI / 2, -c.steer * 0.03 * clamp(c.v / 20, -1, 1));
      if (player.enterT > 0) { player.enterT -= dt; const u = 1 - Math.max(0, player.enterT) / 0.45, wp = c.m.body.localToWorld(c.m.eye.clone()); const pos = player.enterFrom.clone().lerp(wp, u * u * (3 - 2 * u)); c.m.body.worldToLocal(pos); camera.position.copy(pos); }
      c.m.sw.rotation.x = -c.steer * 1.6;
      c.m.needles[0].rotation.x = -(Math.PI * 0.7) + Math.abs(c.v) * 3.6 / 180 * Math.PI * 1.4; c.m.needles[1].rotation.x = -(Math.PI * 0.7) + clamp(0.15 + (Math.abs(c.v) % 12) / 12 * 0.7 + (keys.KeyW ? 0.1 : 0), 0, 1) * Math.PI * 1.4;
    } else {
      if (camera.parent !== scene) scene.add(camera);
      const back = 8.5, ca = Math.cos(c.a + player.look), sa = Math.sin(c.a + player.look);
      const tx = c.x - ca * back, tz = c.z - sa * back, ty = 3.2 + Math.max(0, -player.pitch) * 4;
      camera.position.x = smooth(camera.position.x, tx, 10, dt); camera.position.y = smooth(camera.position.y, ty, 10, dt); camera.position.z = smooth(camera.position.z, tz, 10, dt);
      camera.lookAt(c.x + ca * 4, 1.2, c.z + sa * 4);
    }
  } else {
    if (camera.parent !== scene) scene.add(camera);
    const bob = player.grounded ? Math.sin(player.bob) * 0.045 * (1 - vmState.ads * 0.7) : 0;
    camera.position.set(player.x, player.y + (player.dead ? 0.35 : 1.64) + bob, player.z);
    camera.rotation.set(player.pitch + kick, -player.a - Math.PI / 2, player.dead ? 0.7 : Math.sin(player.bob * 0.5) * 0.006);
  }
  if (drunk > 0) { const k = Math.min(1, drunk / 15); camera.rotation.z += Math.sin(time * 1.3) * 0.07 * k; }
  if (shake > 0) { camera.position.x += R(-1, 1) * shake * 0.1; camera.position.y += R(-1, 1) * shake * 0.1; }
  updateViewmodels(dt); updateInteriorLight();
  if (story.marker) { marker.visible = true; marker.position.set(story.marker.x, 0, story.marker.z); marker.userData.ar.position.y = 3 + Math.sin(time * 3) * 0.3; marker.userData.ar.rotation.y = time * 2; } else marker.visible = false;
  if (!LOWQ) { sun.shadow.camera.updateProjectionMatrix(); }
  const dd = d2(player.x, player.z, 96, 96);
  if (state == 'play') setClubMusic(dd < 45, inClub(player.x, player.z) ? 1 : clamp(1 - (dd - 18) / 27, 0, 0.35));
  if (engine) { const on = player.car && !player.car.wreck && state == 'play'; const v = on ? Math.abs(player.car.v) : 0, gear = v % 12 / 12; engine.g.gain.value = on ? 0.05 + Math.min(0.06, v * 0.002) : 0; engine.o.frequency.value = 40 + gear * 60 + v * 1.2; engine.o2.frequency.value = (40 + gear * 60 + v * 1.2) * 0.5; engine.f.frequency.value = 300 + v * 25; }
  // HUD
  const w = wanted(), kk = curW(), inv = kk ? player.weapons[kk] : null;
  const hud = `${player.money}|${Math.round(player.hp)}|${Math.round(player.armor)}|${w}|${kk}|${inv ? inv.mag + '/' + inv.res : ''}|${player.reload > 0}|${story.obj}|${clk}|${Math.floor(time * 2) % 2}|${Math.round(routeLen() / 5)}`;
  if (hud != lastHud) {
    lastHud = hud;
    ui.money.textContent = '$' + player.money.toLocaleString('ru'); ui.hp.style.width = clamp(player.hp, 0, 100) + '%'; ui.hp.style.background = player.hp > 30 ? '#e33' : '#f80'; ui.arm.style.width = clamp(player.armor, 0, 100) + '%'; ui.arm.parentNode.style.display = player.armor > 0 ? '' : 'none';
    let s = ''; for (let i = 0; i < 5; i++) s += i < w ? (Math.floor(time * 2) % 2 ? '<b>★</b>' : '<b style="color:#fff">★</b>') : '★'; ui.stars.innerHTML = s;
    if (kk) { ui.weap.classList.remove('hide'); ui.wname.textContent = WEAPONS[kk].icon + ' ' + WEAPONS[kk].name; ui.wammo.textContent = player.reload > 0 ? 'перезарядка…' : `${inv.mag} / ${inv.res}`; } else if (fishing) { ui.weap.classList.remove('hide'); ui.wname.textContent = '🎣 Удочка'; ui.wammo.textContent = `поймано: ${fishCaught}`; } else { ui.weap.classList.remove('hide'); ui.wname.textContent = '✋ Без оружия'; ui.wammo.textContent = isTouch ? '' : 'Q / 1–4'; }
    ui.clock.textContent = '🕒 ' + clk;
    if (story.obj) { ui.obj.classList.remove('hide'); const md = navTarget() && route ? ` · ${Math.round(routeLen())} м` : ''; ui.obj.innerHTML = `<small>${story.m < MISSIONS.length ? 'Миссия ' + (story.m + 1) + ': ' + MISSIONS[story.m].title : 'Свободная игра'}</small>${story.obj}${md}`; } else ui.obj.classList.add('hide');
  }
  ui.street.textContent = streetName(player.x, player.z);
  const nav = navTarget() && route ? navInstruction() : ''; ui.navtip.textContent = nav; ui.navtip.classList.toggle('hide', !nav);
  if (player.car) { ui.speed.classList.remove('hide'); ui.speed.innerHTML = Math.round(Math.abs(player.car.v) * 3.6) + '<small> км/ч</small><br><span>корпус ' + Math.max(0, Math.round(player.car.hp / CAR_TYPES[player.car.type].hp * 100)) + '%</span>'; } else ui.speed.classList.add('hide');
  ui.dmg.style.opacity = hurtFlash > 0 ? Math.min(1, hurtFlash * 2) : (player.hp < 30 ? 0.35 + Math.sin(time * 5) * 0.15 : 0);
  const spread = kk ? (WEAPONS[kk].spread + clamp(player.speed / 6, 0, 1) * 0.02) * (aimHeld ? 0.35 : 1) : 0;
  ui.cross.style.display = kk && !(player.car && camMode == 1) && vmState.ads < 0.9 ? 'block' : 'none'; ui.cross.style.setProperty('--g', (6 + spread * 500 + vmState.recoil * 8) + 'px');
  const ctx = context();
  if (isTouch) applyContext(ctx);
  let hint = '';
  if (!isTouch && ctx.act) hint = 'E — ' + ctx.act.label;
  else if (!isTouch && ctx.tFish) hint = 'F — ' + ctx.tFish;
  if (hint) { ui.hint.textContent = hint; ui.hint.classList.remove('hide'); } else ui.hint.classList.add('hide');
  if (!LOWQ || frameN % 2 == 0) drawMini();
  if (bm.open) drawBigMap();
  renderer.render(scene, camera);
}
// mission marker
const marker = new THREE.Group();
{
  const beam = new THREE.Mesh(new THREE.CylinderGeometry(1.1, 1.1, 60, 20, 1, true), new THREE.MeshBasicMaterial({ color: 0xd070ff, transparent: true, opacity: 0.16, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, fog: false, toneMapped: false }));
  beam.position.y = 30; marker.add(beam);
  const rg = new THREE.Mesh(new THREE.TorusGeometry(1.4, 0.07, 6, 32), bmat(0xd070ff, { toneMapped: false })); rg.rotation.x = Math.PI / 2; rg.position.y = 0.1; marker.add(rg);
  const ar = new THREE.Mesh(new THREE.ConeGeometry(0.42, 0.9, 4), bmat(0xffd84f, { toneMapped: false })); ar.rotation.x = Math.PI; ar.position.y = 3; marker.add(ar); marker.userData.ar = ar;
  marker.visible = false; scene.add(marker);
}

// ---------------- init / loop ----------------
function populate() {
  for (let i = 0; i < (LOWQ ? 14 : 18); i++) spawnAICar(false);
  for (let i = 0; i < (LOWQ ? 28 : 40); i++) spawnRandomPed(false);
  [[104, 126, 0, 0xff2fb8, 'sport'], [88, 126.5, 0, 0x111111, 'sedan'], [244, 133, Math.PI / 2, 0xf9a825, 'sedan'], [281, 160, Math.PI / 2, 0x2e7d32, 'van'], [183, 50, Math.PI / 2, 0xc62828, 'sedan'], [40, 183, 0, 0x00838f, 'sport'], [222, 241, 0, 0xffffff, 'van']].forEach(([x, z, a, c, t]) => newCar(x, z, a, null, c, t));
  spawnParked(); setupStatic(); setupDancers();
}
function goLandscape() {
  if (!isTouch) return;
  try { const el = document.documentElement, rf = el.requestFullscreen || el.webkitRequestFullscreen; const p = rf ? rf.call(el) : null; const lock = () => { try { const r = screen.orientation && screen.orientation.lock && screen.orientation.lock('landscape'); if (r && r.catch) r.catch(() => { }); } catch (e) { } setTimeout(layout, 300); }; if (p && p.then) p.then(lock).catch(lock); else lock(); } catch (e) { }
}
function startGame(cont, mp) {
  goLandscape(); initAudio(); if (AC && AC.state == 'suspended') AC.resume();
  $('start').classList.add('hide'); $('hud').classList.remove('hide'); state = 'play';
  const sv = cont ? load() : null;
  if (sv) { player.money = sv.money; player.rod = sv.rod; fishCaught = sv.fish || 0; kills = sv.kills || 0; story.m = sv.m; if (sv.weapons) player.weapons = sv.weapons; player.armor = sv.armor || 0; }
  if (mp) { story.m = MISSIONS.length; player.money = 500; player.holstered = false; player.x = 110 + R(-6, 6); player.z = 125; }
  tryLock();
  startMission(story.m);
}
populate();
if (load()) $('bCont').classList.remove('hide');
$('bNew').addEventListener('click', () => startGame(false));
$('bCont').addEventListener('click', () => startGame(true));
let last = performance.now();
function frame(now) {
  const dt = Math.min(0.05, (now - last) / 1000); last = now;
  if (state == 'play') update(dt);
  if (state != 'menu') netTick(dt);
  if (state == 'menu') { time += dt; animDancers(dt); const t = time * 0.05; camera.position.set(96 + Math.cos(t) * 70, 40, 140 + Math.sin(t) * 40); camera.lookAt(96, 5, 96); camera.getWorldPosition(camPos); envUpdate(); updateTrafficLights(time); renderer.render(scene, camera); }
  else render(state == 'play' ? dt : 0);
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
window.__game = { remotesInfo: () => [...remotes.values()].map(r => ({ id: r.id, n: r.name, x: r.x, z: r.z, car: r.carKey, dead: r.dead })), step: (n, dt = 1 / 30) => { for (let i = 0; i < n; i++) update(dt); }, ctx: () => { const c = context(); return Object.assign({}, c, { act: c.act && c.act.label }); }, buy: (kind, id) => { openShop(kind); const it = SHOP_ITEMS[kind].find(q => q.id == id); const w = it.weapon ? WEAPONS[it.weapon] : null; buy(it, w ? (player.weapons[it.weapon] ? w.ammo[1] : w.price) : it.price); closeShop(); }, info: () => ({ calls: renderer.info.render.calls, tris: renderer.info.render.triangles, peds: peds.length, cars: cars.length }), setTod: v => tod = v, player, story, cars: () => cars, peds: () => peds, get heat() { return heat; }, set heat(v) { heat = v; }, startMission, enterCar, exitCar, interact, fishPress, npc, fire, completeNow: () => complete(), keys, get fishing() { return fishing; }, nextLine, inDialog, dancers, openMap, closeMap, openShop, closeShop, get route() { return route; }, selectWeapon, toggleHolster, context, get state() { return state; } };
