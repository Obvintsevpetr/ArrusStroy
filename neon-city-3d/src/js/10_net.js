// ============================================================
// MULTIPLAYER (WebRTC via PeerJS). Host relays state to everyone (star topology).
// Each player is authoritative for themselves; NPCs/traffic stay local.
// ============================================================
const NET = { active: false, host: false, peer: null, conns: new Map(), hostConn: null, myId: '', code: '', name: 'Игрок', sendT: 0, kills: 0, deaths: 0, lastAttacker: null, chat: [] };
const remotes = new Map(); // id -> remote player
const PEER_PREFIX = 'neoncity3d-v1-';
const NET_COLORS = ['#3fdcff', '#ffd84f', '#7dff8a', '#ff8a3f', '#b46bff', '#ff6a8a', '#ffffff', '#6aa0ff'];
function peerOptions() {
  const o = { debug: 0, config: { iceServers: [{ urls: 'stun:stun.l.google.com:19302' }, { urls: 'stun:stun1.l.google.com:19302' }, { urls: 'stun:global.stun.twilio.com:3478' }] } };
  const q = new URLSearchParams(location.search).get('peer'); // e.g. ?peer=localhost:9000 for a self-hosted PeerJS server
  if (q) { const [h, p] = q.split(':'); Object.assign(o, { host: h, port: +(p || 9000), path: '/', secure: location.protocol == 'https:' && h != 'localhost' }); }
  return o;
}
function myLook() { return { female: false, shirt: 0x262a33, pants: 0x1f2f4f, hairStyle: 'short', hair: 0x2c1b0e, skin: 0xe8b894, longSleeve: true, jacket: 0x1a1d24 }; }
function lookFor(id, name) { let h = 0; for (const c of id + name) h = (h * 31 + c.charCodeAt(0)) >>> 0; return { female: h % 3 == 0, shirt: SHIRTS[h % SHIRTS.length], pants: PANTS[(h >> 3) % PANTS.length], hairStyle: ['short', 'buzz', 'cap', 'long', 'bob'][(h >> 5) % 5], hair: HAIRC[(h >> 7) % HAIRC.length], skin: SKIN[(h >> 9) % SKIN.length], jacket: (h >> 11) % 3 == 0 ? 0x1a1a1a : null, longSleeve: true, capCol: 0x203060 }; }
function netStatus(t) { $('mpStatus').textContent = t; }

// ---------------- connection setup ----------------
function netHost(name) {
  NET.name = name; NET.host = true; NET.myId = 'h';
  NET.code = String(10000 + Math.floor(Math.random() * 89999));
  netStatus('Создаю комнату…');
  const peer = NET.peer = new Peer(PEER_PREFIX + NET.code, peerOptions());
  peer.on('open', () => { netStatus('Комната создана'); netStart(); });
  peer.on('error', e => { if (e.type == 'unavailable-id') { peer.destroy(); netHost(name); } else netStatus('Ошибка сети: ' + (e.type || e.message)); });
  let nextId = 1;
  peer.on('connection', conn => {
    const id = 'p' + (nextId++); conn.netId = id;
    conn.on('data', d => onHostData(conn, d));
    conn.on('open', () => { NET.conns.set(id, conn); });
    conn.on('close', () => dropPlayer(id));
    conn.on('error', () => dropPlayer(id));
  });
  peer.on('disconnected', () => { try { peer.reconnect(); } catch (e) { } });
}
function netJoin(name, code) {
  NET.name = name; NET.host = false; NET.code = code;
  netStatus('Подключаюсь к комнате ' + code + '…');
  const peer = NET.peer = new Peer(undefined, peerOptions());
  peer.on('open', () => {
    const conn = peer.connect(PEER_PREFIX + code, { reliable: true, serialization: 'json' });
    NET.hostConn = conn;
    const to = setTimeout(() => { if (!NET.myId) netStatus('Не удалось подключиться. Проверь код комнаты.'); }, 12000);
    conn.on('open', () => { conn.send({ t: 'hello', name }); });
    conn.on('data', d => { if (d.t == 'welcome') { clearTimeout(to); NET.myId = d.id; netStart(); for (const p of d.players) upsertRemote(p.id, p); if (d.bl) replayWrecks(d.bl); } onNetData(d); });
    conn.on('close', () => { if (NET.active) { big('СВЯЗЬ ПОТЕРЯНА', 'Хозяин комнаты отключился', '#ff4444', 5); netLeave(); } });
    conn.on('error', () => netStatus('Ошибка соединения'));
  });
  peer.on('error', e => netStatus(e.type == 'peer-unavailable' ? 'Комната ' + code + ' не найдена' : 'Ошибка сети: ' + (e.type || e.message)));
}
// ---------------- Claude room transport (works inside claude.ai, no external servers) ----------------
let roomApi = null;
(async () => { try { if (window.claude && window.claude.use) roomApi = await window.claude.use('room'); } catch (e) { roomApi = null; } mpModeUI(); })();
function mpModeUI() {
  $('mpLobby').classList.toggle('hide', !roomApi);
  $('mpNote').textContent = roomApi ? 'Онлайн через Claude: играют все, кто открыл эту игру по общей ссылке.' : (typeof Peer != 'undefined' ? 'Прямое соединение через интернет (PeerJS). Если комната не создаётся — открой игру по ссылке-артефакту в Claude.' : 'Сеть недоступна в этом окне.');
}
async function roomStart(name, code) {
  NET.mode = 'room'; NET.name = name; NET.code = code || 'общий город'; NET.evs = []; NET.evSeq = 0; NET.evSeen = new Map();
  netStatus('Подключаюсь…');
  let R;
  try { R = code ? await roomApi.join('neon-' + code) : roomApi; } catch (e) { netStatus('Не удалось войти в комнату (' + (e && e.code || 'ошибка') + ')'); return; }
  NET.R = R;
  R.onPeers(ch => {
    for (const p of ch.peers) { if (p.sameTab) { NET.myId = p.peer; continue; } roomPeer(p); }
    for (const p of ch.left) { const r = remotes.get(p.peer); removeRemote(p.peer); NET.evSeen.delete(p.peer); if (r) sysChat(`${r.name} вышел из игры`); }
  }, e => { sysChat('Связь с комнатой потеряна (' + e.code + ')'); });
  R.onConnection(c => { if (NET.active) $('netbar').style.opacity = c ? 1 : 0.5; });
  netStart();
}
function roomPeer(p) {
  const pr = p.presence || {}, st = pr.s;
  if (!st || typeof st != 'object') { if (remotes.has(p.peer)) removeRemote(p.peer); return; }
  const isNew = !remotes.has(p.peer);
  upsertRemote(p.peer, Object.assign({}, st, { t: 'st', n: String(pr.n || 'Игрок').slice(0, 16) }));
  const evs = Array.isArray(pr.ev) ? pr.ev : [];
  if (!NET.evSeen.has(p.peer)) { NET.evSeen.set(p.peer, evs.reduce((m, e) => Math.max(m, +e.i || 0), 0)); if (isNew) { sysChat(`${remotes.get(p.peer).name} в игре`); if (typeof pr.bl == 'string' && !NET.synced) { NET.synced = 1; replayWrecks(pr.bl); } } return; }
  let last = NET.evSeen.get(p.peer);
  for (const e of evs) { if (!e || !(+e.i > last) || !e.d || typeof e.d != 'object') continue; last = +e.i; onNetData(Object.assign({}, e.d, { from: p.peer })); }
  NET.evSeen.set(p.peer, last);
}
function netStart() {
  NET.active = true; $('mp').classList.add('hide');
  if (state == 'menu') startGame(true, true); else { state = 'play'; $('pause').classList.add('hide'); tryLock(); save(); }
  $('netbar').classList.remove('hide'); netBar();
  sysChat(NET.host ? `Комната ${NET.code} создана. Скажи друзьям этот код!` : `Ты в комнате ${NET.code}`);
}
function netLeave() {
  if (NET.mode == 'room' && NET.R) { try { NET.R.presence({ s: null, ev: null }); if (NET.R.leave) NET.R.leave(); } catch (e) { } }
  NET.active = false; try { NET.peer && NET.peer.destroy(); } catch (e) { }
  for (const id of [...remotes.keys()]) removeRemote(id);
  $('netbar').classList.add('hide');
}
function dropPlayer(id) { if (!NET.conns.has(id) && !remotes.has(id)) return; const r = remotes.get(id); NET.conns.delete(id); removeRemote(id); broadcast({ t: 'leave', id }); if (r) sysChat(`${r.name} вышел из игры`); }
// ---------------- messaging ----------------
function broadcast(msg, except) { for (const [id, c] of NET.conns) if (id !== except && c.open) { try { c.send(msg); } catch (e) { } } }
function netSend(msg) {
  if (!NET.active) return;
  if (NET.mode == 'room') {
    if (!NET.R) return;
    if (msg.t == 'st') { const st = Object.assign({}, msg); delete st.t; delete st.n; NET.R.presence({ n: NET.name, s: st }).catch(() => { }); }
    else { NET.evs.push({ i: ++NET.evSeq, d: msg }); while (NET.evs.length > 9) NET.evs.shift(); NET.R.presence({ ev: NET.evs }).catch(() => { }); if (msg.t == 'chat' || msg.t == 'kill') setTimeout(() => { }, 0); }
    return;
  }
  msg.from = NET.myId;
  if (NET.host) broadcast(msg); else if (NET.hostConn && NET.hostConn.open) { try { NET.hostConn.send(msg); } catch (e) { } }
}
function onHostData(conn, d) {
  const id = conn.netId;
  if (d.t == 'hello') {
    const name = String(d.name || 'Игрок').slice(0, 16);
    const players = [{ id: 'h', n: NET.name, k: NET.kills }, ...[...remotes.values()].map(r => ({ id: r.id, n: r.name, k: r.kills }))];
    conn.send({ t: 'welcome', id, players, bl: wrecks.map(w => w.join(',')).join(';') });
    upsertRemote(id, { n: name }); broadcast({ t: 'join', id, n: name }, id); sysChat(`${name} присоединился`); sfx.ui();
    return;
  }
  d.from = id; broadcast(d, id); onNetData(d);
}
function onNetData(d) {
  if (d.from === NET.myId) return;
  switch (d.t) {
    case 'join': upsertRemote(d.id, { n: d.n }); sysChat(`${d.n} присоединился`); break;
    case 'leave': { const r = remotes.get(d.id); removeRemote(d.id); if (r) sysChat(`${r.name} вышел из игры`); break; }
    case 'st': upsertRemote(d.from, d); break;
    case 'shot': { const r = remotes.get(d.from); tracer(new THREE.Vector3(...d.a), new THREE.Vector3(...d.b)); const dist = d2(d.a[0], d.a[2], player.x, player.z); if (WEAPONS[d.w]) sfx[WEAPONS[d.w].snd](clamp(1 - dist / 80, 0.1, 1)); if (r) { r.flash = 0.08; } if (dist < 40) panic(d.a[0], d.a[2], 25); if (d.b[1] < 0.15) dust(d.b[0], 0.05, d.b[2], 2); break; }
    case 'hit': if (d.to === NET.myId && !player.dead) { NET.lastAttacker = d.from; hurt(d.dmg); if (player.car && d.car) { player.car.hp -= d.dmg; } } else { const r = remotes.get(d.to); if (r) bloodFx(r.x, 1.3, r.z, 6); } break;
    case 'kill': { const k = d.killer == NET.myId ? NET.name : (remotes.get(d.killer) || {}).name || '???'; const v = (remotes.get(d.from) || {}).name || '???'; if (d.killer == NET.myId) { NET.kills++; big('+1 ФРАГ', `Ты убил ${v}`, '#7dff8a', 2); sfx.win(); } const r = remotes.get(d.killer); if (r) r.kills = (r.kills || 0) + 1; killFeed(`${k} 🔫 ${v}`); netBar(); break; }
    case 'chat': { const r = remotes.get(d.from); addChat(r ? r.name : '???', d.m, r ? r.color : '#fff'); break; }
    case 'boom': if ([d.x, d.y, d.z, d.r].every(isFinite) && d.r <= 6) { NET.lastAttacker = d.from; explodeAt(d.x, d.y, d.z, d.r, false, { remote: true }); } break;
    case 'door': { const b = blds[d.b - 1]; if (b && d.c === -1) { openEnt(b, true); break; } if (b && /^[nsew]$/.test(d.f) && b.store[d.f] && Number.isInteger(d.c) && d.c >= 0 && d.c < (/[ns]/.test(d.f) ? b.nx : b.nz) >> 4) openStore(b, d.f, d.c, true); break; }
    case 'carve': if ([d.x, d.y, d.z, d.r].every(isFinite) && d.r <= 2) blastWorld(d.x, d.y, d.z, d.r, { small: true }); break;
    case 'col': { const b = blds[(d.b | 0) - 1]; if (b && !b.dead && !b.col && +d.y >= 0) { b.dirty = true; startCollapse(b, Math.min(b.roofY - 1, +d.y | 0), null, true); } break; }
    case 'horn': { const r = remotes.get(d.from); if (r && d2(r.x, r.z, player.x, player.z) < 80) sfx.horn(0.6); break; }
  }
}
// ---------------- remote players ----------------
function upsertRemote(id, s) {
  if (!id || id === NET.myId) return;
  let r = remotes.get(id);
  if (!r) {
    const name = s.n || 'Игрок', col = NET_COLORS[remotes.size % NET_COLORS.length];
    const m = makePerson(Object.assign(lookFor(id, name), { armed: 'pistol', scale: 1 }));
    r = { id, name, color: col, m, x: s.x ?? HOSPITAL.x, z: s.z ?? HOSPITAL.z, y: 0, a: 0, tx: s.x ?? HOSPITAL.x, tz: s.z ?? HOSPITAL.z, ta: 0, speed: 0, ph: 0, car: null, carKey: '', kills: s.k || 0, hp: 100, dead: false, deadT: 0, w: '', seen: performance.now(), fallDir: 1, seedv: R(-1, 1), flash: 0 };
    r.tag = new THREE.Sprite(new THREE.SpriteMaterial({ map: nameTex(name, col), depthTest: false, transparent: true, toneMapped: false })); r.tag.scale.set(1.8, 0.45, 1); r.tag.renderOrder = 20; scene.add(r.tag);
    remotes.set(id, r); netBar();
  }
  if (s.n && s.n !== r.name) { r.name = s.n; r.tag.material.map = nameTex(r.name, r.color); }
  if (s.t != 'st') return;
  r.seen = performance.now();
  r.tx = s.x; r.tz = s.z; r.ty = s.y || 0; r.ta = s.a; r.pitch = s.p || 0; r.w = s.w || ''; r.hp = s.hp; r.kills = s.k ?? r.kills; r.sp = s.s || 0;
  if (s.dead && !r.dead) { r.dead = true; r.deadT = 0; bloodFx(r.x, 1.1, r.z, 14); decal(r.x, r.z, 1.2, 0x4a0000, 0.03, true); }
  if (!s.dead && r.dead) { r.dead = false; r.x = r.tx; r.z = r.tz; }
  // car
  const key = s.car ? s.car.ty + ':' + s.car.col : '';
  if (key !== r.carKey) {
    if (r.car) { r.car.removed = true; scene.remove(r.car.m.g); cars = cars.filter(c => c !== r.car); r.car = null; }
    if (s.car) { const c = newCar(s.car.x, s.car.z, s.car.a, 'remote', s.car.col, s.car.ty == 'hover' ? 'sport' : s.car.ty); if (s.car.ty == 'hover') { equipHover(c, id.length); c.driver = 'remote'; } c.remoteId = id; c.locked = true; r.car = c; setDriverVisible(c, false); }
    r.carKey = key; r.m.g.visible = !s.car;
  }
  if (r.car && s.car) { const c = r.car; c.tx = s.car.x; c.tz = s.car.z; c.ta = s.car.a; c.v = s.car.v; c.steer = s.car.st; c.braking = s.car.b; if (Array.isArray(s.car.j) && s.car.j.every(isFinite)) c.tj = s.car.j; if (s.car.wr && !c.wreck) { c.wreck = true; c.m.paint.material = burnt; c.m.glass.visible = false; explode(c.x, c.z, false); } }
}
function removeRemote(id) {
  const r = remotes.get(id); if (!r) return;
  disposePerson(r.m); scene.remove(r.tag);
  if (r.car) { r.car.removed = true; scene.remove(r.car.m.g); cars = cars.filter(c => c !== r.car); }
  remotes.delete(id); netBar();
}
const nameTexCache = {};
function nameTex(name, col) { const k = name + col; if (!nameTexCache[k]) nameTexCache[k] = canvasTex(256, 64, g => { g.font = 'bold 30px system-ui,Arial'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineWidth = 6; g.strokeStyle = 'rgba(0,0,0,.85)'; g.strokeText(name, 128, 32); g.fillStyle = col; g.fillText(name, 128, 32); }); return nameTexCache[k]; }
function updateRemotes(dt) {
  const now = performance.now();
  for (const r of [...remotes.values()]) {
    if (now - r.seen > 15000 && (NET.mode == 'room' || (NET.host && !NET.conns.has(r.id)))) { removeRemote(r.id); continue; }
    if (r.car) {
      const c = r.car; c.x = smooth(c.x, c.tx, 12, dt); c.z = smooth(c.z, c.tz, 12, dt); c.a += angDiff(c.ta, c.a) * Math.min(1, dt * 12); c.wheelRot += c.v * dt / 0.36; if (c.tj && c.hov) { const [y, p, l, , ab, air] = c.tj; c.y = smooth(c.y, y, 12, dt); c.pitch = smooth(c.pitch, p, 10, dt); c.roll = smooth(c.roll, l, 10, dt); c.hov.boost = ab; c.air = !!air; } else if (c.tj) { if (c.jp === undefined) jetReset(c); const [y, p, l, th, ab, air] = c.tj; c.y = smooth(c.y, y, 12, dt); c.jp = smooth(c.jp, p, 10, dt); c.jr = smooth(c.jr, l, 10, dt); c.thr = th; c.ab = ab; c.air = !!air; c.gearK = smooth(c.gearK, air && c.v > 90 ? 0 : 1, 3, dt); }
      r.x = c.x; r.z = c.z; r.m.g.visible = false; syncCar(c, dt);
      r.tag.position.set(c.x, (c.y || 0) + (c.m.jet ? 6 : 2.4), c.z); r.tag.visible = d2(c.x, c.z, player.x, player.z) < 120;
      continue;
    }
    const px = r.x, pz = r.z;
    if (d2(r.x, r.z, r.tx, r.tz) > 12) { r.x = r.tx; r.z = r.tz; }
    r.x = smooth(r.x, r.tx, 10, dt); r.z = smooth(r.z, r.tz, 10, dt); r.y = smooth(r.y, r.ty || 0, 12, dt);
    r.a += angDiff(r.ta, r.a) * Math.min(1, dt * 12);
    r.speed = smooth(r.speed, Math.hypot(r.x - px, r.z - pz) / Math.max(dt, 1e-3), 8, dt);
    const pd = d2(r.x, r.z, player.x, player.z), vis = pd < 140;
    r.m.g.visible = vis; r.tag.visible = vis && !r.dead;
    if (!vis) continue;
    r.m.g.position.set(r.x, r.y, r.z); r.m.g.rotation.y = -r.a; personLOD(r.m, pd); r.tag.position.set(r.x, 2.25 + r.y, r.z);
    if (r.m.gun) r.m.gun.visible = !!r.w;
    if (r.dead) r.deadT += dt;
    poseClear(); let base;
    const s = r.speed, stride = s > 2.5 ? 2.4 : 1.35; r.ph += Math.PI * 2 * s / stride * dt;
    if (r.dead) base = poseDead(Math.min(1, r.deadT / 0.9), r.fallDir, r.seedv);
    else if (r.w) base = poseAim(time, r.ph, clamp(s / 1.2, 0, 1));
    else base = s > 0.2 ? poseGait(r.ph, clamp((s - 1.9) / 2.2, 0, 1), clamp(s / 1.2, 0, 1)) : poseIdle(time, 'stand');
    applyPose(r.m, base, r.dead ? 14 : 10, dt, b => { if (r.w) { b[B_CHS].rotation.z += -r.pitch * 0.4; b[B_UAR].rotation.z += r.pitch * 0.6; } });
    if (r.flash > 0) { r.flash -= dt; }
  }
}
// ray test against remote players (used by castRay)
function rayRemotes(o, d, best) {
  let hit = null;
  for (const r of remotes.values()) {
    if (r.dead || r.car || !r.m.g.visible) continue;
    const q = rayPed(o, d, { x: r.x, z: r.z, m: r.m }); if (q && q.t < best) { best = q.t; hit = { rp: r, head: q.head }; }
  }
  return { best, hit };
}
// destruction sync: every explosion / wall hit is replayed by the other players; late joiners get a compact log
const wrecks = []; const p1 = v => Math.round(v * 10) / 10;
function logWreck(k, x, y, z, r) { wrecks.push([k, p1(x), p1(y), p1(z), r]); if (wrecks.length > 110) wrecks.shift(); if (NET.mode == 'room' && NET.R) NET.R.presence({ bl: wrecks.map(w => w.join(',')).join(';') }).catch(() => { }); }
function netBoom(x, y, z, r) { if (!NET.active) return; netSend({ t: 'boom', x: p1(x), y: p1(y), z: p1(z), r }); logWreck('b', x, y, z, r); }
function netCarve(x, y, z, r) { if (!NET.active) return; netSend({ t: 'carve', x: p1(x), y: p1(y), z: p1(z), r }); if (r > .5) logWreck('b', x, y, z, r); }
function netCollapse(b, y) { if (!NET.active) return; netSend({ t: 'col', b: b.id, y }); }
function replayWrecks(str) { for (const w of String(str).split(';').slice(0, 120)) { const [k, x, y, z, r] = w.split(','); if ([x, y, z, r].every(v => isFinite(+v)) && +r < 6) blastWorld(+x, +y, +z, +r, { small: true }); } }
function netHit(id, dmg, head) { netSend({ t: 'hit', to: id, dmg: Math.round(dmg), head: !!head }); const r = remotes.get(id); if (r) bloodFx(r.x, head ? 1.65 : 1.2, r.z, 8); ui.cross.classList.add('hit'); setTimeout(() => ui.cross.classList.remove('hit'), 150); }
function netShot(a, b, w) { netSend({ t: 'shot', a: [+a.x.toFixed(2), +a.y.toFixed(2), +a.z.toFixed(2)], b: [+b.x.toFixed(2), +b.y.toFixed(2), +b.z.toFixed(2)], w }); }
function netDied() { NET.deaths++; netSend({ t: 'kill', killer: NET.lastAttacker || '', victim: NET.myId }); if (NET.lastAttacker) { const r = remotes.get(NET.lastAttacker); killFeed(`${r ? r.name : '???'} 🔫 ${NET.name}`); if (r) r.kills = (r.kills || 0) + 1; } NET.lastAttacker = null; netBar(); }
function netTick(dt) {
  if (!NET.active) return;
  updateRemotes(dt);
  NET.sendT -= dt; if (NET.sendT > 0) return; NET.sendT = 1 / 12;
  const c = player.car, k = curW();
  netSend({ t: 'st', n: NET.name, x: +player.x.toFixed(2), z: +player.z.toFixed(2), y: +player.y.toFixed(2), a: +player.a.toFixed(3), p: +player.pitch.toFixed(2), s: +player.speed.toFixed(1), w: k || '', hp: Math.round(player.hp), dead: player.dead ? 1 : 0, k: NET.kills,
    car: c ? { ty: c.hov ? 'hover' : c.type, col: c.col, x: +c.x.toFixed(2), z: +c.z.toFixed(2), a: +c.a.toFixed(3), v: +c.v.toFixed(1), st: +c.steer.toFixed(2), b: c.braking ? 1 : 0, wr: c.wreck ? 1 : 0, j: isJet(c) ? [p1(c.y), +c.jp.toFixed(2), +c.jr.toFixed(2), +c.thr.toFixed(1), +c.ab.toFixed(1), c.air ? 1 : 0] : c.hov ? [p1(c.y), +c.pitch.toFixed(2), +c.roll.toFixed(2), 0, +(c.hov.boost || 0).toFixed(1), c.air ? 1 : 0] : 0 } : 0 });
}
// ---------------- chat / feed / scoreboard ----------------
function addChat(who, msg, col) { NET.chat.push({ who, msg: String(msg).slice(0, 140), col, t: performance.now() }); if (NET.chat.length > 8) NET.chat.shift(); renderChat(); }
function sysChat(msg) { addChat('', msg, '#e0a0ff'); }
function renderChat() { const el = $('chatlog'); el.innerHTML = ''; for (const c of NET.chat) { const d = document.createElement('div'); d.innerHTML = c.who ? `<b style="color:${c.col}"></b> ` : ''; if (c.who) d.firstChild.textContent = c.who + ':'; d.appendChild(document.createTextNode(c.msg)); if (!c.who) d.style.color = c.col; el.appendChild(d); } el.classList.remove('hide'); el.style.opacity = 1; clearTimeout(renderChat.t); renderChat.t = setTimeout(() => { el.style.opacity = 0.35; }, 8000); }
function killFeed(t) { const el = $('killfeed'); const d = document.createElement('div'); d.textContent = t; el.prepend(d); while (el.children.length > 4) el.lastChild.remove(); setTimeout(() => d.remove(), 7000); }
function netBar() { if (!NET.active) return; $('netbar').innerHTML = `🌐 ${NET.mode == 'room' && NET.code == 'общий город' ? 'Общий город' : 'Комната <b>' + NET.code + '</b>'}`+``+` · игроков: ${remotes.size + 1} · фраги: ${NET.kills}`; renderScore(); }
function renderScore() {
  const rows = [{ n: NET.name + ' (ты)', k: NET.kills, col: '#fff' }, ...[...remotes.values()].map(r => ({ n: r.name, k: r.kills || 0, col: r.color }))].sort((a, b) => b.k - a.k);
  $('scoreList').innerHTML = rows.map((r, i) => `<div class="srow"><span style="color:${r.col}">${i + 1}. ${r.n.replace(/[<>&]/g, '')}</span><b>${r.k}</b></div>`).join('');
}
function openChat() { if (!NET.active) return; const w = $('chatin'); w.classList.remove('hide'); const i = $('chatText'); i.value = ''; i.focus(); if (document.exitPointerLock) document.exitPointerLock(); NET.typing = true; }
function closeChat(send) { const i = $('chatText'); if (send && i.value.trim()) { netSend({ t: 'chat', m: i.value.trim().slice(0, 140) }); addChat(NET.name, i.value.trim(), '#7dff8a'); } $('chatin').classList.add('hide'); i.blur(); NET.typing = false; tryLock(); }
$('chatText').addEventListener('keydown', e => { e.stopPropagation(); if (e.key == 'Enter') closeChat(true); if (e.key == 'Escape') closeChat(false); });
$('chatSend').onclick = () => closeChat(true);
// ---------------- menu wiring ----------------
try { $('mpName').value = localStorage.getItem('nc3d_name') || ''; } catch (e) { }
function mpName() { const n = ($('mpName').value || '').trim().slice(0, 16) || ('Игрок' + Math.floor(R(10, 99))); try { localStorage.setItem('nc3d_name', n); } catch (e) { } return n; }
$('bMP').onclick = () => { $('start').classList.add('hide'); $('mp').classList.remove('hide'); netStatus(''); };
$('mpBack').onclick = () => { $('mp').classList.add('hide'); $(state == 'menu' ? 'start' : 'pause').classList.remove('hide'); try { NET.peer && !NET.active && NET.peer.destroy(); } catch (e) { } };
$('mpHost').onclick = () => { initAudio(); if (roomApi) { roomStart(mpName(), String(10000 + Math.floor(Math.random() * 89999))); return; } if (typeof Peer == 'undefined') { netStatus('Сетевая библиотека не загрузилась'); return; } netHost(mpName()); };
$('mpJoin').onclick = () => { initAudio(); const code = ($('mpCode').value || '').replace(/\D/g, ''); if (code.length != 5) { netStatus('Введи код из 5 цифр'); return; } if (roomApi) roomStart(mpName(), code); else netJoin(mpName(), code); };
$('mpLobby').onclick = () => { initAudio(); if (roomApi) roomStart(mpName(), ''); };
$('tChat').addEventListener('touchstart', e => { e.preventDefault(); openChat(); }, { passive: false });
$('netbar').onclick = () => $('score').classList.toggle('hide');
addEventListener('keydown', e => {
  if (!NET.active || NET.typing || state != 'play') return;
  if (e.code == 'KeyT' || e.code == 'Enter') { e.preventDefault(); openChat(); }
  if (e.code == 'Tab') { e.preventDefault(); $('score').classList.remove('hide'); }
});
addEventListener('keyup', e => { if (e.code == 'Tab') $('score').classList.add('hide'); });
