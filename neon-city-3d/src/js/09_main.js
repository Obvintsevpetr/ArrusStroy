// ============================================================
// MAIN: state, input, AI, update & render loop
// ============================================================
let time = 0, tod = 0.685, state = 'menu', frameN = 0;
const player = { x: 112, z: 118.5, y: 0, vy: 0, a: Math.PI, pitch: 0, hp: 100, armor: 0, money: 2000, bag: {}, mods: { sil: {}, ext: {} }, swim: false, chute: 0, car: null, dead: false, deadT: 0, rod: false, bob: 0, look: 0, lookT: 0, grounded: true, weapons: { pistol: { mag: 12, res: 36 } }, cur: 'pistol', holstered: true, reload: 0, boost: 0, speed: 0, enterT: 0 };
let peds = [], drunk = 0, camMode = 0, kills = 0, fishCaught = 0, fishing = null, shotCd = 0, hurtFlash = 0, shake = 0, aimHeld = false, kick = 0;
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
  if (byPlayer) kills++;
  panic(p.x, p.z, 35);
  if (p.story && p.story != 'lexa' && !p.hidden) setTimeout(() => { if (p.removed || p.hidden) return; p.dead = false; p.deadT = 0; p.hp = 100; p.state = 'idle'; p.x = p.homeX ?? p.x; p.z = p.homeZ ?? p.z; }, 30000);
}
function damagePed(p, dmg, head, dirx, dirz, byPlayer) {
  if (p.dead) return; p.hp -= dmg; sfx.flesh(); bloodFx(p.x, head ? 1.65 : 1.2, p.z, 6, dirx, dirz);
  if (p.hp <= 0) { killPed(p, byPlayer, dirx, dirz); return; }
  p.flinch = 0.45; p.wound = 1;
  if (p.gang) { p.alert = 1; } else if (!p.keep || p.club) { p.state = Math.random() < 0.3 ? 'cower' : 'flee'; p.t = 7; p.fx = player.x; p.fz = player.z; p.spd = 3.8; say(p, pick(LINES.panic)); }
}
function explode(x, z, byPlayer) { explodeAt(x, .9, z, 1.7, byPlayer, { car: true }); }
function destroyCar(c, byPlayer) {
  if (c.wreck) return; c.wreck = true; c.hp = 0; c.v *= 0.2;
  c.m.paint.material = burnt; c.m.glass.visible = false; c.m.hl.material = burnt; if (c.m.turret) c.m.turret.traverse(o => { if (o.isMesh) o.material = burnt; }); c.vyk = 5; setDriverVisible(c, false);
  if ((c.driver == 'ai' || c.driver == 'gang' || c.fly) && byPlayer) kills++;
  if (c.driver == 'player') exitCar(true);
  c.driver = null; c.fire = 6; c.fly || c.hov ? explodeAt(c.x, c.y + .8, c.z, c.hov ? 2.7 : 1.7, byPlayer, { car: true }) : explode(c.x, c.z, byPlayer);
}
function hurt(d) {
  if (player.dead) return; if (player.car && player.car.type == 'tank') d *= .3;
  if (player.armor > 0) { const a = Math.min(player.armor, d * 0.7); player.armor -= a; d -= a; }
  player.hp -= d; hurtFlash = 0.5; sfx.hit(); kick += 0.02;
  if (player.hp <= 0) { player.hp = 0; player.dead = true; player.deadT = 0; if (player.car) exitCar(true); fishing = null; if (crashCam) later(3.6, () => big('ВЫ ПОГИБЛИ', '', '#e22', 3)); else big('ВЫ ПОГИБЛИ', '', '#e22', 3.5); if (NET.active) netDied(); if (story.m < MISSIONS.length && story.m >= 1 && !story.next) { story.marker = null; cleanupMission(); story.failT = 0; story.restart = true; } }
}
function respawn() {
  Object.assign(player, { dead: false, hp: 100, y: 0, vy: 0, x: HOSPITAL.x, z: HOSPITAL.z, a: Math.PI / 2, pitch: 0 }); if (NET.active) { const sp = pick([[110, 125], [216, 237], [36, 250], [156, 135], [282, 140], [60, 70]]); player.x = sp[0]; player.z = sp[1]; } player.money = Math.floor(player.money * 0.9);
  for (const c of cars) if (c.driver == 'gang') removeCar(c); cars = cars.filter(c => !c.removed);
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
function reload() { const k = curW(); if (!k) return; const w = WEAPONS[k], inv = player.weapons[k]; if (player.reload > 0 || inv.mag >= magOf(k) || inv.res <= 0) return; player.reload = w.reload; vmState.reloadT = 0; sfx.reload(); }
function fire() {
  const k = curW(); if (!k || player.reload > 0 || vmState.draw < 0.8) return;
  const w = WEAPONS[k], inv = player.weapons[k];
  if (player.car && !w.oneHand) return;
  if (w.heavy == 'hammer') { shotCd = w.rate; swingHammer(); return; }
  if (w.heavy == 'c4') { if (inv.mag <= 0) { reload(); shotCd = .3; return; } shotCd = w.rate; if (placeCharge()) { inv.mag--; if (!inv.mag) reload(); } vmState.recoil = 1; return; }
  if (inv.mag <= 0) { sfx.click(); shotCd = 0.3; reload(); return; }
  inv.mag--; shotCd = w.rate;
  if (w.heavy == 'rocket') { camera.getWorldPosition(_o); camera.getWorldDirection(_d); const mz = new THREE.Vector3(...VM[k].muzzle); VM[k].g.localToWorld(mz); const tg = aimPoint(280), dir = tg.sub(mz); if (dir.lengthSq() < 4) dir.copy(_d); dir.normalize(); launch(mz, dir, 62, w.r, true); sfx.launch(); vmState.recoil = 1; kick += .05; shake = .2; for (let i = 0; i < 14; i++) smoke(mz.x - dir.x * 1.6, mz.y, mz.z - dir.z * 1.6, -dir.x * R3(1, 7) + R3(-1, 1), R3(-.4, 1), -dir.z * R3(1, 7) + R3(-1, 1), 0xb0aca4, R3(.3, .7), R3(.6, 1.8), 1.3, .4); flashLight.position.copy(mz); flashLight.intensity = 4; panic(player.x, player.z, 40); crime(.2); setTimeout(reload, 200); return; }
  camera.getWorldPosition(_o); camera.getWorldDirection(_d);
  const moveSpread = player.car ? 0.03 : clamp(player.speed / 6, 0, 1) * 0.02;
  const spr = (w.spread + moveSpread) * (aimHeld ? 0.35 : 1) + (drunk > 0 ? 0.02 : 0);
  const v = VM[k]; const mz = new THREE.Vector3(...v.muzzle); v.g.localToWorld(mz);
  let hitAny = false;
  for (let pi = 0; pi < w.pellets; pi++) {
    const d = _d.clone(); d.x += R(-spr, spr); d.y += R(-spr, spr); d.z += R(-spr, spr); d.normalize();
    const r = castRay(_o, d, w.range, player.car);
    _e.copy(_o).addScaledVector(d, r.t);
    if (pi < 3) tracer(mz, _e.clone()); if (rangeHit(_o, d, r.t)) continue;
    if (pi == 0) netShot(mz, _e, k);
    if (r.hit && r.hit.rp) { netHit(r.hit.rp.id, w.dmg * (r.hit.head ? w.head : 1), r.hit.head); hitAny = true; }
    else if (r.hit && r.hit.c && r.hit.c.remoteId) { netHit(r.hit.c.remoteId, w.dmg * 0.35, false); spark(_e.x, _e.y, _e.z, 5); }
    else if (r.hit && r.hit.p) { const p = r.hit.p; damagePed(p, w.dmg * (r.hit.head ? w.head : 1), r.hit.head, d.x, d.z, true); hitAny = true; }
    else if (r.hit && r.hit.c) { const c = r.hit.c; c.hp -= w.dmg * 0.4; spark(_e.x, _e.y, _e.z, 5); if (c.driver == 'ai' || c.fly) c.panic = 5; if (c.hp <= 0) destroyCar(c, true); }
    else if (r.t < w.range - 0.5) { if (_e.y < 0.15) dust(_e.x, 0.05, _e.z, 3); else if (!bulletWall(_e, d, k)) spark(_e.x, _e.y, _e.z, 3); }
  }
  if (hitAny) { ui.cross.classList.add('hit'); setTimeout(() => ui.cross.classList.remove('hit'), 120); }
  const quiet = silenced(k), tir = inRange(); if (quiet) { noise(.09, 1400, .22); tone(90, .05, 'square', .05); } else { sfx[w.snd](k == 'sniper' || k == 'revolver' ? 1.3 : 1); if (k == 'sniper') noise(1.3, 500, .3, .05); } vmState.recoil = 1; kick += w.recoil * 0.012 * (aimHeld ? 0.6 : 1); player.a += R(-1, 1) * w.recoil * 0.004;
  muzzle.position.set(...v.muzzle).applyMatrix4(v.g.matrix); muzzle.visible = !quiet; muzzle.material.rotation = R(0, 7); muzzle.scale.setScalar(w.pellets > 1 ? 0.4 : 0.26); for (let i = 0; i < 2; i++) smoke(mz.x, mz.y, mz.z, _d.x * 2 + R3(-.3, .3), .3, _d.z * 2 + R3(-.3, .3), 0xc0bcb4, .07, R3(.3, .7), .5, .25); flashLight.position.copy(mz); if (!quiet) flashLight.intensity = Math.max(flashLight.intensity, 2.5);
  if (k == 'shotgun') { vmState.pumpT = 0.01; setTimeout(() => sfx.pump(), 250); }
  else { const ep = new THREE.Vector3(...v.eject); v.g.localToWorld(ep); const right = new THREE.Vector3(1, 0, 0).applyQuaternion(camera.getWorldQuaternion(new THREE.Quaternion())); ejectCasing(ep, right); }
  if (!tir) panic(player.x, player.z, quiet ? 7 : 32);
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
  if (inspect) { endInspect(); return; }
  if (isJet(player.car)) { if (player.car.air && !RACE.on) raceStart(); return; }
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
function nearCar() { let best = null, bd = 1e9; for (const c of cars) { if (c.wreck || c.locked || c.fly || Math.abs((c.y || 0) - player.y) > 3) continue; const dx = player.x - c.x, dz = player.z - c.z, ca = Math.cos(c.a), sa = Math.sin(c.a), lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca; const ex = Math.max(0, Math.abs(lx) - c.L / 2), ez = Math.max(0, Math.abs(lz) - c.Wd / 2), d = Math.hypot(ex, ez); if (d < 1.3 && d < bd) { bd = d; best = c; } } return best; }
function context() {
  const ctx = {};
  if (state != 'play' || inDialog() || player.dead) return ctx;
  ctx.tMap = 1; ctx.tPause = 1; if (NET.active) ctx.tChat = 1;
  const k = curW();
  if (player.car) {
    if (isJet(player.car)) { const c = player.car; ctx.tCam = ctx.tBrake = ctx.tFire = ctx.tBoost = ctx.tRocket = 1; if (c.air && c.y - jetFloor(c.x, c.z) > 25) ctx.act = { label: '🪂 Катапульта', fn: () => exitCar() }; else if (c.v < 6) ctx.act = { label: '🚪 Выйти', fn: () => exitCar() }; if (c.air && !RACE.on) ctx.tFish = '🏁 Гонка'; if (ctx.act) ctx.tAct = ctx.act.label; return ctx; }
    if (isHov(player.car)) { const c = player.car, hi = c.y - hovBase(c); ctx.tCam = ctx.tBoost = ctx.tUp = ctx.tDn = 1; if (hi > 4.5) ctx.act = { label: '🪂 Прыгнуть', fn: () => exitCar() }; else if (Math.abs(c.v) < 8) ctx.act = { label: '🚪 Выйти', fn: () => exitCar() }; if (k && WEAPONS[k].oneHand) ctx.tFire = 1; if (WORDER.some(q => player.weapons[q] && WEAPONS[q].oneHand)) ctx.tWeap = k ? WEAPONS[k].icon : '✋'; if (ctx.act) ctx.tAct = ctx.act.label; return ctx; }
    if (Math.abs(player.car.v) < 6) ctx.act = { label: '🚪 Выйти', fn: () => exitCar() };
    ctx.tCam = 1; ctx.tBrake = 1; ctx.tHorn = 1; if (player.car.type == 'tank') { ctx.tFire = 1; ctx.tHorn = 0; }
    if (k && WEAPONS[k].oneHand) ctx.tFire = 1;
    if (WORDER.some(q => player.weapons[q] && WEAPONS[q].oneHand)) ctx.tWeap = k ? WEAPONS[k].icon : '✋';
  } else {
    ctx.tJump = 1; if (charges.length) ctx.tBoom = 1;
    if (Object.keys(player.weapons).length && !fishing) ctx.tWeap = k ? WEAPONS[k].icon : '✋';
    if (k) { ctx.tFire = 1; const inv = player.weapons[k]; if (inv.mag < magOf(k) && inv.res > 0 && player.reload <= 0) ctx.tReload = 1; }
    const sh = inShop(player.x, player.z);
    if (inClub(player.x, player.z) && d2(player.x, player.z, CLUB.door.x, CLUB.door.z) < 6) ctx.act = { label: '🚪 Выйти из клуба', fn: exitClub };
    else if (inClub(player.x, player.z) && d2(player.x, player.z, 96, 90) < 9.5) ctx.act = { label: '💸 Чаевые $50', fn: tipDancer };
    else if (inClub(player.x, player.z) && Math.abs(player.x - 83.5) < 2.2 && Math.abs(player.z - 96) < 11) ctx.act = { label: '🍸 Коктейль $20', fn: buyDrink };
    else if (sh && shopCtx(sh, ctx)) { }
    else if (!sh && lookIt) { const it = lookIt; ctx.act = { label: it.label(), fn: () => { it.act(it); lookIt = null; } }; }
    else {
      for (const key of ['mihalych', 'viktor', 'bartender', 'bouncer']) { const p = npc[key]; if (p && !p.dead && !p.hidden && d2(player.x, player.z, p.x, p.z) < 2.6) { ctx.act = { label: '💬 Говорить', fn: () => talk(key) }; break; } }
      if (!ctx.act) { const c = nearCar(); if (c) ctx.act = { label: c.type == 'tank' ? '🪖 В танк' : isJet(c) ? '✈️ В самолёт' : c.hov ? '🛸 В аэромобиль' : c.driver == 'ai' || c.driver == 'gang' ? '🚗 Угнать' : '🚗 Сесть', fn: () => carjack(c) }; }
      if (!ctx.act) { const l = liftHere(); if (l) ctx.act = { label: '🛗 Лифт', fn: () => openLift(l) }; }
      if (!ctx.act) { const e = storeEdge(); if (e) ctx.act = { label: '🚪 Войти: ' + (e.b.shop || 'магазин').toLowerCase(), fn: () => openStore(e.b, e.f, e.cell) }; }
    }
    if (player.hp < 100 && Object.values(player.bag).some(n => n > 0)) ctx.tEat = 1; if (player.chute > 0) ctx.tJump = 0;
    if (inspect) ctx.tFire = 0; else if (fishing) ctx.tFish = { idle: '🎣 Закинуть', cast: '…', wait: '🎣 Смотать', bite: '❗ ПОДСЕЧЬ', reel: '🌀', show: '🐟', slack: '…' }[fishing.st];
    else if (player.rod && canFishHere()) ctx.tFish = '🎣 Рыбачить';
  }
  fuelCtx(ctx); if (ctx.act) ctx.tAct = ctx.act.label;
  return ctx;
}
function interact() { const c = context(); if (c.act) c.act.fn(); }
function talk(key) {
  const L = {
    mihalych: () => { if (!player.rod) { player.rod = true; return [['Михалыч', 'Порыбачить хочешь? Держи удочку. Встань у края, жми F, а как клюнет — F ещё раз!']]; } return [['Михалыч', pick(['Клёв сегодня — загляденье!', 'Говорят, в заливе водится золотая рыбка. Я сорок лет ловлю — не видал.', 'Сом на рассвете берёт лучше всего.', 'Виктору не доверяй, сынок.'])]]; },
    viktor: () => [['Виктор', story.m >= MISSIONS.length ? '...' : 'Работа ждёт, Северов. Не трать моё время.']],
    bartender: () => [['Бармен', pick(['Что налить? Подходи к стойке — E.', 'Видел Лёху? Давно не заходил...', 'Сегодня DJ Жека жжёт!'])]],
    bouncer: () => [['Охранник', pick(['Проходи. Без глупостей.', 'Фейсконтроль пройден.', 'Внутри не стрелять.'])]],
  };
  if (key == 'mihalych' && story.m == 2) return;
  if (key == 'viktor' && story.m == 0) return;
  dialog(L[key]());
}
function carjack(c) {
  if (c.driver == 'ai' || c.driver == 'gang') {
    const side = c.a - Math.PI / 2; const p = newPed(c.x + Math.cos(side) * 2.2, c.z + Math.sin(side) * 2.2, c.driver == 'gang' ? { look: GANG_LOOK } : {});
    p.state = 'flee'; p.t = 8; p.fx = player.x; p.fz = player.z; p.spd = 5; say(p, pick(LINES.car2));
    toast(c.driver == 'gang' ? 'Угнал машину «Зелёных»! Безумец.' : 'Машина угнана!');
  }
  enterCar(c);
}
const headSpot = new THREE.SpotLight(0xfff0d8, 0, 75, 0.52, 0.6, 1.3); scene.add(headSpot); scene.add(headSpot.target);
function enterCar(c) {
  fishing = null; player.car = c; c.driver = 'player'; setDriverVisible(c, false); c.m.inter.visible = true; player.look = 0; player.pitch = 0; player.enterT = 0.45; player.enterFrom = camera.getWorldPosition(new THREE.Vector3()); sfx.door();
  if (player.cur && !WEAPONS[player.cur].oneHand && !player.holstered) player.holstered = true;
  if (isJet(c)) enterJet(c); if (c.hov) enterHover(c); if (c.type == 'tank') { camMode = 1; player.pitch = -.12; }
  c.m.body.add(headSpot); c.m.body.add(headSpot.target); headSpot.position.set(c.L / 2, 0.8, 0); headSpot.target.position.set(c.L / 2 + 10, -1, 0);
}
function exitCar(dead) {
  if (isJet(player.car)) { exitJet(dead); return; }
  const c = player.car; if (!c) return; c.driver = null; player.car = null; c.m.inter.visible = false; sfx.door();
  headSpot.intensity = 0; scene.add(headSpot); scene.add(headSpot.target);
  scene.add(camera);
  if (c.hov && leaveHover(c, dead)) { player.a = c.a + player.look; player.look = 0; return; }
  for (const s of [-1, 1, 0]) { const a = c.a + s * Math.PI / 2, px = c.x + Math.cos(a) * (s ? c.Wd / 2 + 0.6 : c.L / 2 + 0.8), pz = c.z + Math.sin(a) * (s ? c.Wd / 2 + 0.6 : c.L / 2 + 0.8); if (!circleBlocked(px, pz, 0.3, false, (c.y || 0) + .3) || s == 0) { player.x = px; player.z = pz; player.y = floorAt(px, pz, (c.y || 0) + 1.2); break; } }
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
let mouseDown = false, locked = false, joy = { x: 0, y: 0, on: false }, tFire = false, tJump = false, tBrake = false, tBoost = false, tRocket = false;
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
  if (isJet(player.car) && !(camMode == 0 && !player.car.air)) { const c = player.car; if (c.air) { c.aimY = c.a + clamp(angDiff(c.aimY + dx * s * .8, c.a), -1.1, 1.1); c.aimP = clamp(c.aimP - dy * s * .8, Math.max(-1.25, c.jp - .9), Math.min(1.25, c.jp + .9)); } else c.jAim = -dy; return; }
  if (player.car && player.car.type == 'tank') player.look = angDiff(player.look + dx * s, 0);
  else if (player.car && camMode == 0) { player.look = clamp(player.look + dx * s, -2.2, 2.2); player.lookT = 1.5; }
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
  if (code == 'KeyX') eat();
  if (code == 'KeyG' && !isJet(player.car)) detonate();
  const n = ['Digit1', 'Digit2', 'Digit3', 'Digit4', 'Digit5', 'Digit6', 'Digit7', 'Digit8', 'Digit9', 'Minus'].indexOf(code); if (n >= 0 && player.weapons[WORDER[n]]) selectWeapon(WORDER[n]); else if (n >= 0) toast('Такого оружия нет');
  if (code == 'Digit0' || code == 'Backquote') { player.holstered = true; sfx.holster(); }
}
if (isTouch) {
  $('touch').style.display = 'block'; document.body.classList.add('tch');
  const jEl = $('joy'), knob = $('knob'); let jid = null, lid = null, lx = 0, ly = 0;
  const jm = t => { const r = jEl.getBoundingClientRect(), c = toApp(r.left + r.width / 2, r.top + r.height / 2), q = toApp(t.clientX, t.clientY); let dx = q.x - c.x, dy = q.y - c.y; const m = Math.hypot(dx, dy), R0 = jEl.offsetWidth * 0.38; if (m > R0) { dx *= R0 / m; dy *= R0 / m; } joy.x = dx / R0; joy.y = dy / R0; const k0 = (jEl.offsetWidth - knob.offsetWidth) / 2; knob.style.left = (k0 + dx) + 'px'; knob.style.top = (k0 + dy) + 'px'; };
  jEl.addEventListener('touchstart', e => { e.preventDefault(); const t = e.changedTouches[0]; jid = t.identifier; joy.on = true; jm(t); }, { passive: false });
  $('look').addEventListener('touchstart', e => { e.preventDefault(); if (inDialog()) { nextLine(); return; } const t = e.changedTouches[0]; lid = t.identifier; const q = toApp(t.clientX, t.clientY); lx = q.x; ly = q.y; }, { passive: false });
  addEventListener('touchmove', e => { for (const t of e.changedTouches) { if (t.identifier === jid) jm(t); if (t.identifier === lid) { const q = toApp(t.clientX, t.clientY); look(q.x - lx, q.y - ly, 0.0055); lx = q.x; ly = q.y; } } }, { passive: false });
  addEventListener('touchend', e => { for (const t of e.changedTouches) { if (t.identifier === jid) { jid = null; joy.on = false; joy.x = joy.y = 0; knob.style.left = ''; knob.style.top = ''; } if (t.identifier === lid) lid = null; } });
  const bind = (id, fn, up) => { const el = $(id); el.addEventListener('touchstart', e => { e.preventDefault(); e.stopPropagation(); el.classList.add('on'); fn(); }, { passive: false }); el.addEventListener('touchend', e => { e.preventDefault(); el.classList.remove('on'); if (up) up(); }, { passive: false }); };
  bind('tAct', () => { if (inDialog()) nextLine(); else interact(); }); bind('tFish', () => fishPress()); bind('tReload', () => reload()); bind('tCam', () => { camMode = 1 - camMode; player.look = 0; });
  bind('tBoom', () => detonate()); bind('tEat', () => eat()); bind('tWeap', () => weaponPanel()); bind('tMap', () => openMap()); bind('tPause', () => pauseGame()); bind('tHorn', () => { sfx.horn(); panic(player.x, player.z, 20); });
  bind('tUp', () => tUp = true, () => tUp = false); bind('tDn', () => tDn = true, () => tDn = false); bind('tJump', () => { tJump = true; }, () => { tJump = false; }); bind('tFire', () => { if (inDialog()) nextLine(); tFire = true; }, () => tFire = false); bind('tBrake', () => tBrake = true, () => tBrake = false); bind('tBoost', () => tBoost = true, () => tBoost = false); bind('tRocket', () => tRocket = true, () => tRocket = false);
}
function pauseGame() { if (state != 'play') return; state = 'pause'; $('pause').classList.remove('hide'); $('pstat').innerHTML = `Миссия: ${story.m < MISSIONS.length ? MISSIONS[story.m].title : 'сюжет пройден'}<br>Деньги: $${player.money} · Убийств: ${kills} · Рыб поймано: ${fishCaught}<br>Снесено зданий: ${dmgStats.collapsed} из ${blds.length - KEEPB.length} · в рюкзаке: ${Object.values(player.bag).reduce((a, b) => a + b, 0)}`; $('bPMP').classList.toggle('hide', NET.active); if (document.exitPointerLock) document.exitPointerLock(); setClubMusic(false, 0); if (engine) engine.g.gain.value = 0; }
$('bResume').addEventListener('click', () => { $('pause').classList.add('hide'); state = 'play'; tryLock(); });

// ---------------- ped AI ----------------
const camDir = new THREE.Vector3();
function pedAI(p, dt, pd) {
  p.sayCd -= dt; if (p.flinch > 0) p.flinch -= dt;
  let mvx = 0, mvz = 0, run = false;
  const w = curW();
  // --- reactions
  if (!p.gang && !p.cop && w && !player.car && pd < 22 && p.state != 'flee' && p.state != 'cower' && !p.club) {
    const dx = p.x - camPos.x, dz = p.z - camPos.z, dy = 1.2 - camPos.y, t = dx * camDir.x + dy * camDir.y + dz * camDir.z;
    if (t > 0) { const px = camPos.x + camDir.x * t - p.x, pz = camPos.z + camDir.z * t - p.z, perp = Math.hypot(px, pz); if (perp < 0.9) p.aimedT += dt; else p.aimedT = Math.max(0, p.aimedT - dt); }
    if (p.aimedT > 0.3 && p.state != 'handsup') { p.state = 'handsup'; p.t = R(2.5, 4); say(p, pick(LINES.gun)); if (p.clerk && !inRange()) robbery(p); }
  } else p.aimedT = Math.max(0, p.aimedT - dt);
  if (player.car && Math.abs(player.car.v) > 7 && !((player.car.y || 0) > 3.5) && pd < 16 && (p.state == 'walk' || p.state == 'idle') && !p.keep) {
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
  for (const c of cars) if (Math.abs(c.x - p.x) < 4 && Math.abs(c.z - p.z) < 4 && !c.fly) pushOutOfCar(p, 0.3, c);
}
function robbery(p) {
  if (p.robbedT > time) return; p.robbedT = time + 120;
  setTimeout(() => { if (p.dead) return; const amt = Math.floor(R(150, 400)); dropCash(p.x + Math.cos(p.a) * 1.2, p.z + Math.sin(p.a) * 1.2, amt); say(p, 'Забирай всё! Только не стреляй!'); toast('Ограбление! Касса твоя'); }, 900);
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
let stepT = 0; const okPos = { x: HOSPITAL.x, y: 0, z: HOSPITAL.z };
function update(dt) {
  time += dt; frameN++;
  if (toastT > 0 && (toastT -= dt) <= 0) ui.toast.classList.add('hide');
  if (bigT > 0 && (bigT -= dt) <= 0) ui.big.classList.add('hide');
  if (isFinite(player.x + player.y + player.z + player.vy + player.a)) { if (!player.dead) { okPos.x = player.x; okPos.y = player.y; okPos.z = player.z; } } else Object.assign(player, okPos, { vy: 0, a: 0, pitch: 0 }); if (!(player.hp >= 0)) player.hp = 0;
  for (const c of cars) if (!isFinite(c.x + c.z + c.a + c.v + (c.y || 0))) { if (c === player.car) exitCar(true); removeCar(c); }
  updateBubbles(dt);
  if (inDialog()) { animDancers(dt); stepParticles(dt); return; }
  { const e = Math.sin((tod - .25) * 6.2832); tod = (tod + dt / 1200 * (e > 0 && e < .36 ? .5 : 1)) % 1; } // the golden hour lasts longer
  if (drunk > 0) drunk -= dt; if (hurtFlash > 0) hurtFlash -= dt; if (shake > 0) shake -= dt; if (player.boost > 0) player.boost -= dt;
  kick = smooth(kick, 0, 7, dt);
  storyUpdate(dt); updateRoute(dt); updateTrafficLights(time);
  if (player.dead) { player.deadT += dt; if (player.deadT > (crashCam ? 7.5 : 4)) { crashCam = null; respawn(); } }
  if (!player.dead && hurtFlash <= 0 && !gangNear() && player.hp < 100) player.hp = Math.min(100, player.hp + dt * 1.2);
  camera.getWorldPosition(camPos); camera.getWorldDirection(camDir);

  // ---------- player
  let mx = 0, mz = 0;
  if (keys.KeyW || keys.ArrowUp) mz += 1; if (keys.KeyS || keys.ArrowDown) mz -= 1; if (keys.KeyA || keys.ArrowLeft) mx -= 1; if (keys.KeyD || keys.ArrowRight) mx += 1;
  if (joy.on) { mx = joy.x; mz = -joy.y; }
  const k = curW(), firing = (mouseDown || tFire || keys.ControlLeft) && !player.dead;
  shotCd -= dt;
  if (player.reload > 0 && k) { player.reload -= dt; vmState.reloadT += dt; if (player.reload <= 0) { const w = WEAPONS[k], inv = player.weapons[k], take = Math.min(magOf(k) - inv.mag, inv.res); inv.mag += take; inv.res -= take; } }
  const px0 = player.x, pz0 = player.z;
  if (!player.dead) {
    if (player.car) {
      const c = player.car; let thr = mz, st = mx;
      if (joy.on && isTouch) { thr = clamp(-joy.y * 1.3, -1, 1); st = clamp(joy.x * 1.2, -1, 1); }
      if (isJet(c)) driveJet(c, thr, st, dt); else if (c.hov) driveHover(c, thr, st, dt); else driveCar(c, stepFuel(dt, thr), st, dt, keys.Space || tBrake);
      if (!player.car) { /* crashed or left */ } else {
      player.x = c.x; player.z = c.z;
      if (player.lookT > 0) player.lookT -= dt; else if (c.type != 'tank') player.look *= Math.pow(0.05, dt);
      player.a = c.a;
      if (c.type == 'tank') { if (firing) tankFire(c); } else if (k && firing) { if (!(player.carAimT > 0)) vmState.draw = 0; player.carAimT = 2.5; }
      if (c.type != 'tank' && k && firing && shotCd <= 0 && (WEAPONS[k].auto || !player.firedHeld)) fire();
      if (c.hp <= 0) { if (isJet(c)) jetCrash(c, false); else destroyCar(c, true); } }
      if (headSpot) headSpot.intensity = envNight > 0.3 ? 5 * envNight : 0;
    } else {
      const m = Math.hypot(mx, mz);
      const sprint = (keys.ShiftLeft || keys.ShiftRight || (isTouch && m > 0.92)) && !aimHeld;
      if (m > 0.1) {
        const sp = (player.swim ? .5 : player.chute > 0 ? 1.6 : 1) * (sprint ? (player.boost > 0 ? 9 : 7.2) : 4.2) * Math.min(1, m) * (drunk > 0 ? 0.85 : 1) * (aimHeld ? 0.6 : 1);
        const fx = Math.cos(player.a), fz = Math.sin(player.a), rx = -fz, rz = fx;
        let vx = (fx * mz + rx * mx) / Math.max(1, m) * sp, vz = (fz * mz + rz * mx) / Math.max(1, m) * sp;
        if (drunk > 0) { vx += Math.sin(time * 1.7) * 1.2; vz += Math.cos(time * 1.3) * 1.2; }
        const nx = player.x + vx * dt, nz = player.z + vz * dt; swimOK = true;
        if (!circleBlocked(nx, player.z, 0.3, false, player.y)) player.x = nx;
        if (!circleBlocked(player.x, nz, 0.3, false, player.y)) player.z = nz; swimOK = false;
        player.bob += sp * dt * 1.7; stepT -= dt * sp; if (stepT <= 0 && player.grounded) { stepT = 2.4; sfx.step(sprint ? 1.4 : 1); }
      }
      for (const c of cars) if (Math.abs(c.x - player.x) < 4 && Math.abs(c.z - player.z) < 4 && Math.abs((c.y || 0) - player.y) < 2) pushOutOfCar(player, 0.3, c);
      if ((keys.Space || tJump) && player.grounded) { player.vy = 5; player.grounded = false; }
      const fl = Math.max(floorAt(player.x, player.z, player.y), floorAt(player.x + .16, player.z, player.y), floorAt(player.x - .16, player.z, player.y), floorAt(player.x, player.z + .16, player.y), floorAt(player.x, player.z - .16, player.y));
      if (player.grounded && player.y > fl + .02 && player.y - fl < .45 && player.vy <= 0) { player.y = fl; player.vy = 0; } else { player.vy -= 15 * dt; player.y += player.vy * dt; }
      if (player.y <= fl) { if (player.vy < -11 && !player.swim && cg(player.x, player.z) != 2) hurt((-player.vy - 10) * 7); player.y = player.y < fl - .02 ? Math.min(fl, player.y + Math.max(.03, dt * 4.5)) : fl; if (player.vy < 0) player.vy = 0; player.grounded = true; } else if (player.y > fl + .5) player.grounded = false;
      { const sw = player.y < -1.15 && cg(player.x, player.z) == 2; if (sw != player.swim) { player.swim = sw; if (sw) { splashFx(player.x, player.z, 24, 1.2); sfx.splash(.8); if (!player.holstered) player.holstered = true; } } if (sw && Math.random() < dt * 5 && player.speed > .5) { ripple(player.x, player.z, 1.4); if (Math.random() < .4) noise(.3, 900, .06); } }
      if (k && !inspect && firing && shotCd <= 0 && (WEAPONS[k].auto || !player.firedHeld)) fire();
    }
  }
  player.firedHeld = firing;
  player.speed = Math.hypot(player.x - px0, player.z - pz0) / dt;
  updateFishing(dt); updateShops(dt); stepShells(dt); stepChute(dt); stepDestruction(dt); stepAfter(dt); stepRooms(dt);
  { const bd = bldAt(player.x, player.z, player.y + .3); if (bd && bd.dirty && !bd.dead && !bd.col && frameN % 20 == 0) queueAround(bd, player.x, player.y + 1.5, player.z, 14); }
  for (let i = cash.length - 1; i >= 0; i--) { const m = cash[i]; m.m.rotation.y += dt * 3; m.m.position.y = floorAt(m.x, m.z, 1) + 0.3 + Math.sin(time * 4 + i) * 0.08; if (!player.dead && d2(m.x, m.z, player.x, player.z) < (player.car ? 3 : 1.4)) { player.money += m.amt; sfx.coin(); toast(`+$${m.amt}`, 1); scene.remove(m.m); cash.splice(i, 1); } }

  // ---------- cars
  for (const c of cars) {
    if (c.removed || c.driver == 'remote') continue;
    const pd = d2(c.x, c.z, player.x, player.z);
    if (c.driver == 'ai') { aiCar(c, dt, pd); if (c.hp <= 0) destroyCar(c, false); }
    else if (c.fly) { stepFlier(c, dt, pd); if (c.removed) continue; }
    else if (c.driver == 'gang') { // «Зелёные» on the player's tail (mission 5)
      const des = Math.atan2(player.z - c.z, player.x - c.x), df = angDiff(des, c.a);
      let thr = pd > 14 ? 1 : (c.v > 1 ? -1 : 0), st = clamp(df * 2, -1, 1);
      if (Math.abs(c.v) < 1 && thr > 0) c.stuck += dt; else c.stuck = Math.max(0, c.stuck - dt);
      if (c.stuck > 1.2) { c.rev = 1.3; c.stuck = 0; }
      if (c.rev > 0) { c.rev -= dt; thr = -1; st = -st; }
      driveCar(c, thr, st, dt, pd < 20 && Math.abs(c.v) > 8);
      c.shootCd -= dt;
      if (!player.dead && pd < 45 && c.shootCd <= 0) { c.shootCd = R(0.7, 1.3); npcShoot(c.x, 1.5, c.z, .5, 7); }
      if (c.hp <= 0) destroyCar(c, true);
    } else if (isJet(c)) { if (c !== player.car) { stepLooseJet(c, dt); if (c.removed) continue; if (c.hp <= 0) { jetCrash(c, false); continue; } } }
    else if (c.hov) { if (c !== player.car) { stepHover(c, dt); if (c.removed) continue; if (c.hp <= 0) destroyCar(c, false); } }
    else if (c !== player.car) { driveCar(c, 0, 0, dt, true); if (c.hp <= 0) destroyCar(c, false); }
    if (c.wreck) { c.fire -= dt; c.smoke -= dt; if (c.smoke <= 0 && pd < 120) { c.smoke = 0.12; part(c.x + R(-1, 1), (c.y || 0) + 1.5, c.z + R(-1, 1), R(-.3, .3), R(1.5, 3), R(-.3, .3), c.fire > 0 ? 0xff7722 : 0x333333, c.fire > 0 ? 1 : 1.6, 1.4, 1.5, 0, c.fire > 0); } }
    else if (c.hp < 35) { c.smoke -= dt; if (c.smoke <= 0 && pd < 120) { c.smoke = 0.15; part(c.x + Math.cos(c.a) * 2, 1, c.z + Math.sin(c.a) * 2, 0, 1.5, 0, c.hp < 15 ? 0xff8833 : 0x555555, 0.8, 1, 1.2, 0, c.hp < 15); } if (c.hp < 15) c.hp -= dt * 1.5; }
    if (c === player.car && c.v > 3 && Math.random() < dt * 8 * (keys.KeyW || keys.ArrowUp || joy.y < -0.3 ? 1 : 0.2)) part(c.x - Math.cos(c.a) * c.L / 2, 0.3, c.z - Math.sin(c.a) * c.L / 2, -Math.cos(c.a) * 0.5, 0.5, -Math.sin(c.a) * 0.5, 0x777777, 0.25, 0.8, 0.6, 0);
    c.m.g.visible = pd < (c.m.jet ? 2500 : c.fly || c.hov && c.air ? 1000 : 330);
    if (c.m.g.visible) c.fly ? syncFlier(c, dt, pd) : syncCar(c, dt);
  }
  cars = cars.filter(c => !c.removed);
  for (let i = 0; i < cars.length; i++) for (let j = i + 1; j < cars.length; j++) {
    const a = cars[i], b = cars[j]; if (Math.abs((a.y || 0) - (b.y || 0)) > 3 || Math.abs(a.x - b.x) > 5 || Math.abs(a.z - b.z) > 5) continue;
    const dd = d2(a.x, a.z, b.x, b.z), md = (a.Wd + b.Wd) / 2 + 0.35 + Math.abs(Math.sin(angDiff(Math.atan2(b.z - a.z, b.x - a.x), a.a))) * 0 + Math.abs(Math.cos(angDiff(Math.atan2(b.z - a.z, b.x - a.x), a.a))) * (a.L - a.Wd) / 2 + Math.abs(Math.cos(angDiff(Math.atan2(a.z - b.z, a.x - b.x), b.a))) * (b.L - b.Wd) / 2;
    if (dd < md && dd > 0) {
      const nx = (b.x - a.x) / dd, nz = (b.z - a.z) / dd, push = (md - dd) / 2;
      if (!carHits(a.x - nx * push, a.z - nz * push, a.a, a)) { a.x -= nx * push; a.z -= nz * push; } if (!carHits(b.x + nx * push, b.z + nz * push, b.a, b)) { b.x += nx * push; b.z += nz * push; }
      const rel = Math.abs(a.v - b.v); if (rel > 7) { a.hp -= rel * 1.2; b.hp -= rel * 1.2; spark((a.x + b.x) / 2, 0.8, (a.z + b.z) / 2, 10); if (a.driver == 'player' || b.driver == 'player') { sfx.crash(); shake = 0.4; const o = a.driver == 'player' ? b : a; if (o.driver == 'ai') o.panic = 4; } }
      a.v *= 0.6; b.v *= 0.6;
    }
  }
  for (const c of cars) {
    const sp = Math.abs(c.v), ca = Math.cos(c.a), sa = Math.sin(c.a);
    if (sp < 3.5 || c.air) continue;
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
  lodBudget--; for (const d of dancers) personLOD(d.m, d2(d.p.x, d.p.z, player.x, player.z));
  // ---------- peds
  let alive = 0;
  for (const p of peds) {
    if (p.removed) continue;
    const pd = d2(p.x, p.z, player.x, player.z);
    if (p.dead) { p.deadT += dt; if (p.deadT > 45 && !p.keep && pd > 40) { removePed(p); continue; } }
    else { if (!p.keep && !p.club) alive++; if (pd < 160 || p.state == 'flee') pedAI(p, dt, pd); }
    const vis = pd < 105 && !p.hidden; p.m.g.visible = vis;
    if (vis) {
      p.y = smooth(p.y || 0, floorAt(p.x, p.z, (p.y || 0)), 12, dt); p.m.g.position.set(p.x, p.y, p.z); p.m.g.rotation.y = -p.a; personLOD(p.m, pd);
      if (pd < 45 || (frameN + p.idx) % 3 == 0) animPed(p, pd < 45 ? dt : dt * 3, pd);
    }
  }
  peds = peds.filter(p => !p.removed);
  if (alive < (LOWQ ? 30 : 42) && Math.random() < 0.3) spawnRandomPed(true);
  if (cars.filter(c => c.driver == 'ai').length < (LOWQ ? 14 : 18) && Math.random() < 0.05) spawnAICar(true);
  stepFlyTraffic(dt); stepPads(dt); if (cars.length - fliers.length > 40) { const j = cars.find(c => !c.driver && !c.mission && !c.locked && !c.keepJet && d2(c.x, c.z, player.x, player.z) > 140); if (j) removeCar(j); }
  // ---------- fx
  for (const d of decals) if (d.visible && d.userData.grow) { const t = d.userData.target; d.scale.x = Math.min(t, d.scale.x + dt * 0.35); d.scale.z = Math.min(t * 0.85, d.scale.z + dt * 0.3); if (d.scale.x >= t) d.userData.grow = false; }
  for (const c of casings) if (c.life > 0) { c.life -= dt; c.v.y -= 9.8 * dt; c.m.position.addScaledVector(c.v, dt); c.m.rotation.x += dt * 15; c.m.rotation.y += dt * 9; if (c.m.position.y < 0.02) { c.m.position.y = 0.02; c.v.y *= -0.35; c.v.x *= 0.6; c.v.z *= 0.6; } if (c.life <= 0) c.m.visible = false; }
  for (const r of ripples) if (r.life > 0) { r.life -= dt; const u = 1 - r.life / 1.2; r.m.scale.setScalar((0.2 + u * 1.6) * r.s); r.m.material.opacity = (1 - u) * 0.5; if (r.life <= 0) r.m.visible = false; }
  for (const t of tracers) if (t.life > 0) { t.life -= dt; t.l.material.opacity = t.life / 0.06; if (t.life <= 0) t.l.visible = false; }
  flashLight.intensity = Math.max(0, flashLight.intensity - dt * (flashLight.intensity > 4 ? 14 : 22));
  if (muzzle.visible && vmState.recoil < 0.7) muzzle.visible = false;
  animDancers(dt); updateWorld(dt);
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
let envNight = 0, weather = 0.15;
function updateInteriorLight() {
  const sh = inShop(player.x, player.z), bd = bldAt(player.x, player.z, player.y + .3);
  if (sh && sh.kind == 'gun') { reqLight(sh.x1 - 2.4, 3.9, sh.z0 + 6, 0xe8f2ff, 3.4, 16, 30); reqLight(sh.x0 + 5.5, 3.7, sh.z0 + 3, 0xffe2b8, 3.2, 12, 30); }
  if (sh && !player.car) { interiorLight.position.set((sh.x0 + sh.x1) / 2, 3.9, (sh.z0 + sh.z1) / 2); interiorLight.distance = 26; interiorLight.intensity = 1.7; }
  else if (player.car && camMode == 0 && !player.car.m.turret) { const p = player.car.m.body.localToWorld(new THREE.Vector3(player.car.m.eye.x + 0.3, player.car.m.eye.y + 0.1, 0)); interiorLight.position.copy(p); interiorLight.distance = 2.2; interiorLight.intensity = envNight * 0.35; }
  else if (bd && bd.dirty && !bd.dead && player.y - bd.by < bd.roofY * VX) { const so = inStore(); interiorLight.position.set(camPos.x, so ? 3.7 : camPos.y + .4, camPos.z); interiorLight.distance = so ? 18 : 16; interiorLight.intensity = so ? 1.3 : .35 + envNight * .5; }
  else interiorLight.intensity = 0;
}
const EC = { a: new THREE.Color(), b: new THREE.Color() };
// rain: line streaks around the camera, wrapped in the shader
const rainMesh = (() => { const n = [500, 1200, 2600, 4200][QUAL], p = new Float32Array(n * 6); for (let i = 0; i < n; i++) { const x = Math.random() * 36, y = Math.random() * 18, z = Math.random() * 36; p.set([x, y, z, x, y + 1000, z], i * 6); } const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(p, 3)); const m = new THREE.LineSegments(g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, toneMapped: false, uniforms: Object.assign({ cam: { value: camPos }, }, G), vertexShader: `uniform vec3 cam; uniform float uTime,uRain; uniform sampler2D uRoof; varying float vA; void main(){ vec3 p=position; float tip=step(500.,p.y); p.y-=tip*1000.; p.y-=uTime*17.; p.x+=uTime*1.3; p=mod(p-cam,vec3(36.,18.,36.))+cam-vec3(18.,7.,18.); vec2 u=p.xz/vec2(${WX}.,${WZ}.); float h=(u.x>0.&&u.x<1.&&u.y>0.&&u.y<1.)?texture2D(uRoof,u).r:0.; vA=uRain*step(h,p.y)*(1.-.6*tip)*smoothstep(18.,9.,distance(p.xz,cam.xz)); p.y+=tip*.55; p.x-=tip*.04; gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`, fragmentShader: 'varying float vA; uniform vec3 uAmb; void main(){ gl_FragColor=vec4(uAmb*.8+.06,vA*.34); }' })); m.frustumCulled = false; m.visible = false; m.renderOrder = 9; scene.add(m); return m; })();
const club0 = () => inClub(camPos.x, camPos.z);
// time-of-day grade: cool shadows and warm lights at sunset, teal nights, soft greens at noon
function grade(sy, day, night, gold, cover, rain, club) {
  const k = 1 / 40, mx = (v, a, b, c, w) => { v.x += (a - v.x) * w; v.y += (b - v.y) * w; v.z += (c - v.z) * w; }; const u = PU;
  const g = gold, n = night, d = 1 - Math.max(g, n * .999); const sum = g + n + Math.max(0, d), q = (a, b, c) => (a * g + b * n + c * Math.max(0, d)) / sum;
  if (club) { mx(u.grS.value, 1.02, .86, 1.16, k); mx(u.grM.value, 1, .98, 1.03, k); mx(u.grH.value, 1.06, .96, 1.04, k); }
  else { mx(u.grS.value, q(.94, .80, .88), q(.92, .95, 1.0), q(1.22, 1.26, 1.10), k); mx(u.grM.value, q(1.02, .97, 1.01), q(.97, 1, 1.0), q(1.06, 1.05, .985), k); mx(u.grH.value, q(1.09, 1.04, 1.06), q(.98, 1, 1.01), q(.90, .97, .90), k); }
  u.grP.value.set(lerp(q(1.22, 1.00, 1.18), .92, rain * .5), q(.26, .20, .24), 0, q(.62, .8, .5));
}
function envUpdate() {
  const ang = (tod - 0.25) * Math.PI * 2, sy = Math.sin(ang), day = clamp(sy * 3 + 0.18, 0, 1), night = envNight = 1 - day, gold = clamp(1 - Math.abs(sy - .12) * 3.2, 0, 1), t = time;
  // slow weather cycle
  const wv = window.__game && __game.wv !== undefined ? __game.wv : .5 + .5 * Math.sin(t * .0105 - 1.25) * Math.cos(t * .0047); weather = wv; const rain = clamp((wv - .80) * 7, 0, 1), cover = clamp(.18 + wv * .85, 0, 1);
  G.uRain.value = rain; G.uWet.value = smooth(G.uWet.value, clamp(.16 + rain * .84 + night * .16, 0, 1), .06, 1 / 60); rainMesh.visible = rain > .02 && !inClub(camPos.x, camPos.z);
  const L = G.uSun.value; if (sy > -.03) L.set(Math.cos(ang), Math.max(sy * .80, .035), .42).normalize(); else L.set(-Math.cos(ang) * .8, Math.max(.25, -sy), -.4).normalize(); sunLight.copy(L);
  const low = clamp(1 - sy * 2.2, 0, 1), dim = 1 - .8 * clamp(cover * 1.4 - .55, 0, 1);
  if (sy > -.03) { const T = ATM.sunC, m = Math.max(.02, T[0], T[1], T[2]); sun.color.setRGB(T[0] / m, Math.max(.26, T[1] / m), Math.max(.07, T[2] / m)); sun.intensity = 4.6 * clamp((sy + .03) * 7, 0, 1) * dim; } else { sun.color.setRGB(.55, .68, 1); sun.intensity = .26 * clamp(-sy * 5, 0, 1) * dim; }
  const sU = skyU, gr = EC.a.setRGB(.42, .46, .52);
  ATM.update(sy, cover * .5 * day, [night * .0065 + night * .010 * (1 - cover * .4), night * .0085 + night * .007, night * .020]); SKYT_U.uSunAz.value.set(L.x, L.z).normalize(); if (sy <= -.03) SKYT_U.uSunAz.value.negate();
  sU.top.value.setRGB(...ATM.top); sU.hor.value.setRGB(...ATM.hor); if (night > .4) sU.hor.value.add(EC.b.setRGB(.022, .013, .016).multiplyScalar(night));
  sU.sunCol.value.copy(sun.color).multiplyScalar(sy > -.03 ? 1.15 * clamp((sy + .05) * 6, 0, 1) * dim : .02); sU.cloudCol.value.setRGB(lerp(.03, .92, day), lerp(.032, .94, day), lerp(.045, .98, day)).lerp(EC.b.setRGB(1.05, .55, .34), gold * .65); sU.night.value = night; sU.cover.value = cover; sU.time.value = t; sU.moonDir.value.copy(L); if (sy > -.03) sU.moonDir.value.set(0, -1, 0); sU.ground.value.setRGB(.10, .10, .095).multiplyScalar(.25 + day);
  updateEnv(); G.uTime.value = t; G.uNight.value = night; G.uAmb.value.copy(sU.hor.value).lerp(sU.top.value, .35).multiplyScalar(1.25).add(EC.b.copy(sun.color).multiplyScalar(sun.intensity * .06));
  PU.fogC.value.copy(sU.hor.value).multiplyScalar(.82).lerp(EC.b.copy(sU.top.value).lerp(sU.hor.value, .35).multiply(EC.a.setRGB(1.25, .86, 1.12)), gold * .6); PU.fogS.value.copy(sun.color).multiplyScalar(sy > -.03 ? sun.intensity * (.062 - gold * .036) : 0); PU.fogM.value = (.00030 + gold * .0011 + clamp(1 - Math.abs(tod - .29) * 14, 0, 1) * .0012 + night * .0004) * (1 - rain * .5); PU.fogD.value = .00021 + rain * .0030 + gold * .00010 + cover * .00010 + night * .00005; grade(sy, day, night, gold, cover, rain, club0()); VOL.u.sunL.value.copy(sun.color).multiplyScalar(sun.intensity * (.40 - gold * .27)); VOL.u.ambC.value.copy(sU.hor.value).lerp(sU.top.value, .5).multiplyScalar(.9); VOL.u.dens.value = .0045 + gold * .0045 + rain * .010 + night * .010; PU.sunC.value.copy(sun.color).multiplyScalar(sy > 0 ? (.26 - gold * .16) * dim : 0);
  ptMat.uniforms.sunC.value.copy(sun.color).multiplyScalar(sun.intensity);
  for (const h of farHide) h.m.visible = d2(h.x, h.z, camPos.x, camPos.z) < h.r;
  // eye adaptation
  const club = camPos.y < 9 && inClub(camPos.x, camPos.z), shp = camPos.y < 5 && inShop(camPos.x, camPos.z), bd = bldAt(camPos.x, camPos.z, camPos.y), ins = club || shp || (bd && !bd.dead && bd.kind != 'hangar' && camPos.y - bd.by < bd.roofY * VX);
  PU.exp.value = smooth(PU.exp.value, club ? 1.25 : shp ? .95 : ins ? lerp(1.55, 1.9, night) : lerp(inGrid(camPos.x, camPos.z) ? .98 : .80, 1.9, night * night) + gold * .1 + cover * .12 * day, 1.6, 1 / 60); PU.inside.value = smooth(PU.inside.value, club || shp ? 1 : 0, 4, 1 / 60);
  PU.hurt.value = smooth(PU.hurt.value, player.dead ? .8 : 0, 2, 1 / 60); PU.dust.value = dustVeil; PU.mb.value = isJet(player.car) && state == 'play' ? .5 : player.car && state == 'play' ? .5 : .22; PU.mbn.value = isJet(player.car) && camMode == 1 ? 27 : player.car && camMode == 1 ? 15 : 2.2; { const nr = isJet(player.car) && camMode ? .6 : .07; if (camera.near != nr) { camera.near = nr; camera.updateProjectionMatrix(); } }
  bulbMat.color.setScalar(.3 + night * 4.5); poolMat.opacity = night * .16; glowMat.color.setScalar(1.6); headMat.color.setScalar(.8 + night * 5);
  // lights
  if (club) clubLights.forEach((l, i) => { reqLight(96 + Math.cos(t * .8 + i * 2.1) * 8, 6, 96 + Math.sin(t * .8 + i * 2.1) * 8, l.color, 3.4 + Math.sin(t * 6 + i) * 1.4, 26, 30); });
  else if (night > .08) { const R2 = 46 * 46; for (const p of lampPos) { const dx = p[0] - camPos.x, dz = p[1] - camPos.z, q = dx * dx + dz * dz; if (q < R2) reqLight(p[0], 6.05 + (p[2] || 0), p[1], 0xffd0a0, 3.0 * night * Math.min(1, (46 - Math.sqrt(q)) / 12), 19, 1); } if (d2(camPos.x, camPos.z, 96, 118) < 40) reqLight(96, 5.5, 118, 0xff4fd0, 3.2 * night, 22, 3); }
  for (const c of cars) if (c.wreck && c.fire > 0) reqLight(c.x, 1.8, c.z, 0xff7a28, 3 + Math.sin(t * 23) * .8, 16, 3);
  beams.forEach((b, i) => { b.rotation.x = Math.sin(t * 0.9 + i) * 0.6; b.rotation.z = Math.cos(t * 0.7 + i * 1.3) * 0.6; });
  discoBall.rotation.y = t * 0.8; updateInteriorLight(); lightRooms(); commitLights();
  const clock = Math.floor(tod * 24 * 60); return `${String(Math.floor(clock / 60)).padStart(2, '0')}:${String(clock % 60).padStart(2, '0')}`;
}
let lastHud = '';
const _v = new THREE.Vector3(), h11js = n => ih(n, 7, 3);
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
    if (k == 'hammer') { if (hamT > 0) hamT -= dt; const u = hamT > 0 ? 1 - hamT / .5 : 0, sw = u < .4 ? -Math.sin(u / .4 * 1.57) * .75 : u < .6 ? lerp(-.75, 1.25, (u - .4) / .2) : lerp(1.25, 0, (u - .6) / .4); v.sw.rotation.x = -sw - .25; v.sw.rotation.z = -.25 + sw * .15; }
    if (k == 'rocket') v.tipG.visible = player.weapons.rocket.mag > 0;
    if (v.slide) v.slide.position.z = vmState.recoil > 0.6 ? 0.04 : 0;
    if (v.mag && k != 'rocket' && k != 'c4') { v.mag.position.y = (k == 'rifle' ? -0.02 : -0.08) - (rl > 0.3 ? rl * 0.25 : 0); v.mag.visible = rl < 0.7 || k == 'pistol'; }
    if (v.pump) { if (vmState.pumpT > 0) { vmState.pumpT += dt; const u = vmState.pumpT; v.pump.position.z = u > 0.25 && u < 0.6 ? Math.sin((u - 0.25) / 0.35 * Math.PI) * 0.09 : 0; if (u > 0.6) vmState.pumpT = 0; } }
    camera.fov = lerp(72, k == 'rocket' ? 58 : w.scope || 50, ads); if (SILM[k]) SILM[k].visible = silenced(k); if (w.scope) v.g.visible = ads < .85;
  } else if (!isJet(player.car)) camera.fov = 72 + (isHov(player.car) ? clamp(player.car.v / HV_BOOST, 0, 1) * 14 : 0);
  $('scope').classList.toggle('hide', !(k && WEAPONS[k].scope && vmState.ads > .85 && !player.car));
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
  if (player.dead && crashCam) crashCamera(dt); else if (isJet(player.car)) { jetCamera(player.car, Math.max(dt, .001)); }
  else if (isHov(player.car) && camMode == 1) hovCam(player.car, dt);
  else if (player.car) {
    const c = player.car;
    if (camMode == 0) {
      if (camera.parent !== c.m.body) c.m.body.add(camera);
      camera.position.copy(c.m.eye); if (player.enterT <= 0 && !c.m.turret && c.v !== undefined) camera.position.y += (h11js(time * 60 | 0) - .5) * Math.min(.006, Math.abs(c.v) * .0003); camera.position.y += Math.sin(time * 30) * Math.min(0.01, Math.abs(c.v) * 0.0004);
      camera.rotation.set(player.pitch + kick, -player.look - Math.PI / 2, -c.steer * 0.03 * clamp(c.v / 20, -1, 1));
      if (player.enterT > 0) { player.enterT -= dt; const u = 1 - Math.max(0, player.enterT) / 0.45, wp = c.m.body.localToWorld(c.m.eye.clone()); const pos = player.enterFrom.clone().lerp(wp, u * u * (3 - 2 * u)); c.m.body.worldToLocal(pos); camera.position.copy(pos); }
      c.m.sw.rotation.x = -c.steer * 1.6;
      c.m.needles[0].rotation.x = -(Math.PI * 0.7) + Math.abs(c.v) * 3.6 / 180 * Math.PI * 1.4; c.m.needles[1].rotation.x = -(Math.PI * 0.7) + clamp(0.15 + (Math.abs(c.v) % 12) / 12 * 0.7 + (keys.KeyW ? 0.1 : 0), 0, 1) * Math.PI * 1.4;
    } else {
      if (camera.parent !== scene) scene.add(camera);
      const tnk = c.type == 'tank', back = tnk ? 10.5 : 8.5, ca = Math.cos(c.a + player.look), sa = Math.sin(c.a + player.look);
      const tx = c.x - ca * back, tz = c.z - sa * back, ty = (tnk ? 4.6 : 3.2) + (c.y || 0) + Math.max(0, -player.pitch) * 5;
      camera.position.x = smooth(camera.position.x, tx, 10, dt); camera.position.y = smooth(camera.position.y, ty, 10, dt); camera.position.z = smooth(camera.position.z, tz, 10, dt);
      if (tnk) { const fx = c.x + ca * 60, fz = c.z + sa * 60; camera.lookAt(fx, ty + Math.tan(clamp(player.pitch, -.5, .9)) * 68 - 1.5, fz); } else camera.lookAt(c.x + ca * 4, 1.2 + (c.y || 0), c.z + sa * 4);
    }
  } else {
    if (camera.parent !== scene) scene.add(camera);
    const bob = player.grounded ? Math.sin(player.bob) * 0.045 * (1 - vmState.ads * 0.7) : 0;
    player.eyeY = player.eyeY === undefined || Math.abs(player.eyeY - player.y) > 1.2 ? player.y : player.y > player.eyeY ? smooth(player.eyeY, player.y, 14, dt) : player.y; camera.position.set(player.x, player.eyeY + (player.dead ? 0.35 : 1.64) + bob + (player.swim ? Math.max(.12, .22 + (seaH(player.x, player.z) - SEA_Y) * .9 + Math.sin(time * 2.2) * .04) : 0), player.z);
    camera.rotation.set(player.pitch + kick, -player.a - Math.PI / 2, player.dead ? 0.7 : Math.sin(player.bob * 0.5) * 0.006);
  }
  if (drunk > 0) { const k = Math.min(1, drunk / 15); camera.rotation.z += Math.sin(time * 1.3) * 0.07 * k; }
  if (shake > 0) { camera.position.x += R(-1, 1) * shake * 0.1; camera.position.y += R(-1, 1) * shake * 0.1; }
  updateViewmodels(dt);
  if (story.marker) { marker.visible = true; marker.position.set(story.marker.x, 0, story.marker.z); marker.userData.ar.position.y = 3 + Math.sin(time * 3) * 0.3; marker.userData.ar.rotation.y = time * 2; } else marker.visible = false;
  const dd = d2(player.x, player.z, 96, 96);
  if (state == 'play') setClubMusic(dd < 45, inClub(player.x, player.z) ? 1 : clamp(1 - (dd - 18) / 27, 0, 0.35));
  const jt = isJet(player.car) ? player.car : null; jetAudio(jt); jetHud(jt); jetReticle(jt); GPUP.flush();
  if (engine) { const on = player.car && !jt && !player.car.wreck && state == 'play'; const v = on ? Math.abs(player.car.v) : 0, gear = v % 12 / 12; engine.g.gain.value = on ? 0.05 + Math.min(0.06, v * 0.002) : 0; engine.o.frequency.value = 40 + gear * 60 + v * 1.2; engine.o2.frequency.value = (40 + gear * 60 + v * 1.2) * 0.5; engine.f.frequency.value = 300 + v * 25; }
  // HUD
  const kk = curW(), inv = kk ? player.weapons[kk] : null;
  const hud = `${dmgStats.collapsed}|${player.car ? player.car.type : ''}|${dmgStats.voxels >> 6}|${player.money}|${Math.round(player.hp)}|${Math.round(player.armor)}|${kk}|${inv ? inv.mag + '/' + inv.res : ''}|${player.reload > 0}|${story.obj}|${clk}|${Math.floor(time * 2) % 2}|${Math.round(routeLen() / 5)}`;
  if (hud != lastHud) {
    lastHud = hud;
    ui.money.textContent = '$' + player.money.toLocaleString('ru'); ui.hp.style.width = clamp(player.hp, 0, 100) + '%'; ui.hp.style.background = player.hp > 30 ? '#e33' : '#f80'; ui.arm.style.width = clamp(player.armor, 0, 100) + '%'; ui.arm.parentNode.style.display = player.armor > 0 ? '' : 'none';
    if (kk) { ui.weap.classList.remove('hide'); ui.wname.textContent = WEAPONS[kk].icon + ' ' + WEAPONS[kk].name; ui.wammo.textContent = kk == 'hammer' ? '∞' : player.reload > 0 ? 'перезарядка…' : `${inv.mag} / ${inv.res}`; } else if (fishing) { ui.weap.classList.remove('hide'); ui.wname.textContent = '🎣 Удочка'; ui.wammo.textContent = `поймано: ${fishCaught}`; } else { ui.weap.classList.remove('hide'); const tk = player.car && player.car.type == 'tank'; ui.wname.textContent = tk ? '🪖 Танк · 100 мм' : '✋ Без оружия'; ui.wammo.textContent = tk ? '∞' : isTouch ? '' : 'Q / 1–9'; }
    ui.clock.textContent = '🕒 ' + clk;
    if (story.m >= MISSIONS.length && !RACE.on) story.obj = `Снесено зданий: ${dmgStats.collapsed} из ${blds.length - KEEPB.length} · выбито ${(dmgStats.voxels / 64).toFixed(0)} м³`;
    if (story.obj) { ui.obj.classList.remove('hide'); const md = navTarget() && route ? ` · ${Math.round(routeLen())} м` : ''; ui.obj.innerHTML = `<small>${story.m < MISSIONS.length ? 'Миссия ' + (story.m + 1) + ': ' + MISSIONS[story.m].title : 'Открытый мир'}</small>${story.obj}${md}`; } else ui.obj.classList.add('hide');
  }
  ui.street.textContent = streetName(player.x, player.z);
  const nav = navTarget() && route && !jt ? navInstruction() : ''; ui.navtip.textContent = nav; ui.navtip.classList.toggle('hide', !nav);
  if (player.car && !jt) { ui.speed.classList.remove('hide'); ui.speed.innerHTML = Math.round(Math.abs(player.car.v) * 3.6) + '<small> км/ч</small><br><span>корпус ' + Math.max(0, Math.round(player.car.hp / CAR_TYPES[player.car.type].hp * 100)) + '%' + (player.car.hov ? ' · высота ' + Math.max(0, Math.round(player.car.y - hovBase(player.car))) + ' м' : '') + '</span>' + (usesFuel(player.car) ? `<div class="fuel${player.car.fuel < 15 ? ' low' : ''}">⛽<u><b style="width:${Math.round(player.car.fuel)}%"></b></u></div>` : ''); } else ui.speed.classList.add('hide');
  ui.dmg.style.opacity = crashCam ? 0 : hurtFlash > 0 ? Math.min(1, hurtFlash * 2) : (player.hp < 30 ? 0.35 + Math.sin(time * 5) * 0.15 : 0);
  const spread = kk ? (WEAPONS[kk].spread + clamp(player.speed / 6, 0, 1) * 0.02) * (aimHeld ? 0.35 : 1) : 0;
  ui.cross.style.display = (player.car && player.car.type == 'tank') || kk && !(player.car && camMode == 1) && vmState.ads < 0.9 ? 'block' : 'none'; ui.cross.style.setProperty('--g', (6 + spread * 500 + vmState.recoil * 8) + 'px');
  const ctx = context();
  if (isTouch) applyContext(ctx);
  let hint = '';
  if (!isTouch && ctx.act && !(isHov(player.car) && player.car.air)) hint = 'E — ' + ctx.act.label;
  else if (!isTouch && ctx.tFish) hint = 'F — ' + ctx.tFish;
  if (hint) { ui.hint.textContent = hint; ui.hint.classList.remove('hide'); } else ui.hint.classList.add('hide');
  if (!LOWQ || frameN % 2 == 0) drawMini();
  if (bm.open) drawBigMap();
  if (window.__game.freeCam) { const f = window.__game.freeCam; scene.add(camera); camera.position.set(f[0], f[1], f[2]); camera.lookAt(f[3], f[4], f[5]); }
  camera.getWorldPosition(camPos); renderFrame(dt);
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
  newCar(204, 262, Math.PI / 2, null, 0x5a6048, 'tank').keepJet = true; spawnParked(); spawnJets(); stepPads(0, true); setupStatic(); setupDancers();
}
function goLandscape() {
  if (!isTouch) return;
  try { const el = document.documentElement, rf = el.requestFullscreen || el.webkitRequestFullscreen; const p = rf ? rf.call(el) : null; const lock = () => { try { const r = screen.orientation && screen.orientation.lock && screen.orientation.lock('landscape'); if (r && r.catch) r.catch(() => { }); } catch (e) { } setTimeout(layout, 300); }; if (p && p.then) p.then(lock).catch(lock); else lock(); } catch (e) { }
}
function startGame(cont, mp) {
  goLandscape(); initAudio(); if (AC && AC.state == 'suspended') AC.resume();
  $('start').classList.add('hide'); $('hud').classList.remove('hide'); state = 'play';
  const sv = cont ? load() : null;
  if (sv) { player.money = sv.money; player.rod = sv.rod; fishCaught = sv.fish || 0; kills = sv.kills || 0; story.m = sv.m; if (sv.weapons) { player.weapons = {}; for (const w in sv.weapons) if (WEAPONS[w]) player.weapons[w] = sv.weapons[w]; } player.armor = sv.armor || 0; player.bag = sv.bag || {}; if (sv.mods) player.mods = sv.mods; if (!player.weapons[player.cur]) player.cur = Object.keys(player.weapons)[0] || 'pistol'; }
  if (mp) { player.x = 110 + R(-6, 6); player.z = 125; }
  fullArsenal(); tryLock(); try { localStorage.setItem('nc3d_run', 1); } catch (e) { }
  startMission(story.m); if (!cont || !sv) setTimeout(() => toast(isTouch ? 'Все пушки уже у тебя: кнопка оружия справа' : 'Все пушки уже у тебя: клавиши 1–9 и «−», колесо мыши', 5), 9000);
}
populate(); envUpdate(); updateEnv(true); updateRoofTex(); onResizeTargets();
if (load()) $('bFresh').classList.remove('hide');
$('bNew').addEventListener('click', () => startGame(true));
$('bFresh').addEventListener('click', () => { if ($('bFresh').dataset.ok) { try { localStorage.removeItem('nc3d2'); } catch (e) { } startGame(false); } else { $('bFresh').dataset.ok = 1; $('bFresh').textContent = 'Точно? Прогресс сотрётся'; } });
$('bPMP').addEventListener('click', () => { $('pause').classList.add('hide'); $('bMP').onclick(); });
const qSel = $('qSel'); if (qSel) { qSel.value = QAUTO ? 'auto' : QNAMES[QUAL]; qSel.addEventListener('change', () => { try { localStorage.setItem('nc3d_q', qSel.value); } catch (e) { } save(); location.reload(); }); }
let last = performance.now();
function frame(now) {
  requestAnimationFrame(frame); // booked first: an error in one frame must never stop the game
  try { tick(now); frameBad = 0; } catch (e) { if (frameBad++ < 3) console.error(e); if (frameBad == 20) rescue(); }
}
let frameBad = 0;
function rescue() { // the same error keeps coming back: drop what is in motion and put the player back on their feet
  laterQ.length = fires.length = 0; crashCam = null; if (player.car) { const c = player.car; try { exitCar(true); } catch (e) { player.car = null; scene.add(camera); } if (!c.removed) removeCar(c); cars = cars.filter(q => q !== c); }
  if (inspect) endInspect(); fishing = null; Object.assign(player, { x: HOSPITAL.x, z: HOSPITAL.z, y: 0, vy: 0, a: HPI, pitch: 0, look: 0, dead: false, hp: 100 });
}
function tick(now) {
  const raw = (now - last) / 1000, dt = clamp(raw, 0, 0.05); last = now; perfTick(raw);
  if (state == 'play') update(dt);
  if (state != 'menu') netTick(dt);
  if (state == 'menu') { time += dt; animDancers(dt); const t = time * 0.05; camera.position.set(96 + Math.cos(t) * 70, 40, 140 + Math.sin(t) * 40); camera.lookAt(96, 5, 96); camera.getWorldPosition(camPos); envUpdate(); updateTrafficLights(time); stepParticles(dt); renderFrame(dt); }
  else render(state == 'play' ? dt : 0);
}
let gpuLost = false; // the phone took the graphics memory away: save, and start again with lighter graphics
renderer.domElement.addEventListener('webglcontextlost', e => {
  e.preventDefault(); gpuLost = true; if (state != 'menu') save(); let n = 0; try { n = +sessionStorage.getItem('nc3d_lost') || 0; sessionStorage.setItem('nc3d_lost', n + 1); localStorage.setItem('nc3d_run', 1); if (QUAL) localStorage.setItem('nc3d_q', QNAMES[QUAL - 1]); } catch (e) { }
  $('lost').classList.remove('hide'); if (n < 2) setTimeout(() => location.reload(), 1500);
});
$('lostBtn').addEventListener('click', () => location.reload());
addEventListener('pagehide', () => { try { if (!gpuLost) localStorage.removeItem('nc3d_run'); } catch (e) { } if (state != 'menu') save(); });
addEventListener('visibilitychange', () => { if (gpuLost) return; try { if (document.hidden) localStorage.removeItem('nc3d_run'); else if (state != 'menu') localStorage.setItem('nc3d_run', 1); } catch (e) { } });
requestAnimationFrame(frame);
window.__game = { FUEL_ST, HPADS, hovBase, hovHit, carjack, enterCar, exitCar, get fl() { return typeof FLORA == 'undefined' ? null : FLORA; }, keys,  weaponPanel, nearPump, save, rnow, roomsOf, layRoom, liftSpot, rideLift, openEnt, ENTS, useOf, roomHoles, PROPS, openStore, rbSets, rbAct, bldAt, voxFloor, voxSolid, KEEPB, VILL, getVox, procVox, jetSolid, jetFloor, obsAt, inShopItems: SHI, get lookIt() { return lookIt; }, basket, checkout, eat, startInspect, buyInspected, targets, get inspect() { return inspect; }, G, PU, spawnJets, RACE, terrH, castRay, jetCrash, shops: SHOPS, clock: v => { time = v; }, perf, scene, camera, blds, explodeAt, carve, startCollapse, dmgStats, pieces, falling, chunkQ, renderFrame, setWeather: () => 0, get dyn() { return dynScale; }, tankFire, placeCharge, detonate, voxFloor, floorAt, circleBlocked, mapImg, renderer, look, remotesInfo: () => [...remotes.values()].map(r => ({ id: r.id, n: r.name, x: r.x, z: r.z, car: r.carKey, dead: r.dead })), step: (n, dt = 1 / 30) => { for (let i = 0; i < n; i++) update(dt); }, ctx: () => { const c = context(); return Object.assign({}, c, { act: c.act && c.act.label }); }, buy: (kind, id) => { openShop(kind); const it = SHOP_ITEMS[kind].find(q => q.id == id); const w = it.weapon ? WEAPONS[it.weapon] : null; buy(it, w ? (player.weapons[it.weapon] ? w.ammo[1] : w.price) : it.price); closeShop(); }, info: () => ({ calls: renderer.info.render.calls, tris: renderer.info.render.triangles, peds: peds.length, cars: cars.length }), setTod: v => tod = v, player, story, cars: () => cars, peds: () => peds, fliers, FLY, rocks, shards, piles, damagePed, rescue, startMission, enterCar, exitCar, interact, fishPress, npc, fire, completeNow: () => complete(), keys, get fishing() { return fishing; }, nextLine, inDialog, dancers, openMap, closeMap, openShop, closeShop, get route() { return route; }, selectWeapon, toggleHolster, context, get state() { return state; } };
