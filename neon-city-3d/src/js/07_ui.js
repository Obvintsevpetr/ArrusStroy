// ============================================================
// UI: HUD, minimap, full map, GPS, dialogs, shops, context buttons
// ============================================================
const ui = { money: $('money'), hp: $('hpfill'), arm: $('armfill'), wname: $('wname'), wammo: $('wammo'), weap: $('weap'), obj: $('obj'), speed: $('speed'), hint: $('hint'), toast: $('toast'), big: $('big'), dmg: $('dmg'), bite: $('bite'), cross: $('cross'), mini: $('mini').getContext('2d'), street: $('street'), clock: $('clock'), dlg: $('dlg'), navtip: $('navtip') };
let toastT = 0, bigT = 0;
function toast(t, d = 3) { ui.toast.textContent = t; ui.toast.classList.remove('hide'); toastT = d; }
function big(t, sub, col = '#ffd84f', d = 3.5) { ui.big.innerHTML = t + (sub ? `<small>${sub}</small>` : ''); ui.big.style.color = col; ui.big.classList.remove('hide'); bigT = d; }

// ---------------- map image (3 px / m) ----------------
const MPX = 3;
const treeSpots = treeList;
const mapImg = (() => {
  const c = document.createElement('canvas'); c.width = WX * MPX; c.height = WZ * MPX; const g = c.getContext('2d');
  const k = MPX;
  // land
  g.fillStyle = '#3d4a36'; g.fillRect(0, 0, c.width, c.height);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const t = tile(x, y), px = x * S * k, py = y * S * k, s = S * k;
    g.fillStyle = { [ROAD]: '#3b3c42', [WALK]: '#a7a6a1', [BLD]: '#a7a6a1', [WATER]: '#2a6da6', [SAND]: '#e2cf9a', [PIER]: '#2a6da6', [PARK]: '#5a8f4a', [YARD]: '#55555a' }[t];
    g.fillRect(px, py, s + 0.5, s + 0.5);
  }
  // water depth gradient & waves
  const wg = g.createLinearGradient(288 * k, 0, WX * k, 0); wg.addColorStop(0, 'rgba(120,200,230,.35)'); wg.addColorStop(0.3, 'rgba(0,0,0,0)'); wg.addColorStop(1, 'rgba(0,10,40,.35)'); g.fillStyle = wg; g.fillRect(288 * k, 0, (WX - 288) * k, c.height);
  g.strokeStyle = 'rgba(255,255,255,.12)'; g.lineWidth = 1; for (let i = 0; i < 160; i++) { const x = R(290, WX) * k, y = R(0, WZ) * k; g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(x + 6, y - 3, x + 12, y); g.stroke(); }
  // pier
  g.fillStyle = '#9a6a3a'; g.fillRect(288 * k, 146 * k, 38 * k, 8 * k); g.strokeStyle = 'rgba(0,0,0,.25)'; for (let x = 288; x < 326; x += 1.5) { g.beginPath(); g.moveTo(x * k, 146 * k); g.lineTo(x * k, 154 * k); g.stroke(); }
  // road markings
  for (let iy = 0; iy < 6; iy++) for (let ix = 0; ix < 5; ix++) {
    const x0 = ix * 60 * k, y0 = iy * 60 * k; g.strokeStyle = '#d8b62a'; g.lineWidth = 1; g.setLineDash([6, 6]);
    g.beginPath(); g.moveTo(x0 + 12 * k, y0 + 6 * k); g.lineTo(ix < 4 ? x0 + 60 * k : 276 * k, y0 + 6 * k); if (iy < 5) { g.moveTo(x0 + 6 * k, y0 + 12 * k); g.lineTo(x0 + 6 * k, y0 + 60 * k); } g.stroke(); g.setLineDash([]);
    g.fillStyle = 'rgba(255,255,255,.55)'; for (let i = 0; i < 6; i++) { g.fillRect(x0 + i * 2 * k, y0 - 3 * k, k, 2.5 * k); g.fillRect(x0 + i * 2 * k, y0 + 12.5 * k, k, 2.5 * k); g.fillRect(x0 - 3 * k, y0 + i * 2 * k, 2.5 * k, k); g.fillRect(x0 + 12.5 * k, y0 + i * 2 * k, 2.5 * k, k); }
  }
  // buildings with fake 3D shadow
  const kindCol = { bld: null, hosp: '#f2f2f2', garage: '#a89070', club: '#5a1a6a', shop: '#c8b8a0', yard: '#8a7a6a', park: null, yardlot: null };
  for (const f of footprints) {
    if (f.kind == 'park' || f.kind == 'yardlot') continue;
    const sh = Math.min(10, f.h * 0.15) * k; g.fillStyle = 'rgba(0,0,0,.35)'; g.fillRect(f.x0 * k + sh * 0.6, f.z0 * k + sh, (f.x1 - f.x0) * k, (f.z1 - f.z0) * k);
  }
  for (const f of footprints) {
    if (f.kind == 'park' || f.kind == 'yardlot') continue;
    const v = clamp(150 + f.h * 1.3, 140, 230) | 0; g.fillStyle = kindCol[f.kind] || `rgb(${v - 10},${v - 8},${v})`; g.fillRect(f.x0 * k, f.z0 * k, (f.x1 - f.x0) * k, (f.z1 - f.z0) * k);
    g.strokeStyle = 'rgba(0,0,0,.35)'; g.lineWidth = 1; g.strokeRect(f.x0 * k + 0.5, f.z0 * k + 0.5, (f.x1 - f.x0) * k - 1, (f.z1 - f.z0) * k - 1);
    if (f.h > 15) { g.fillStyle = 'rgba(0,0,0,.12)'; g.fillRect(f.x0 * k + 4, f.z0 * k + 4, (f.x1 - f.x0) * k - 8, (f.z1 - f.z0) * k - 8); }
  }
  // trees
  for (const t of treeSpots) { g.fillStyle = 'rgba(0,0,0,.25)'; g.beginPath(); g.arc(t.x * k + 2, t.z * k + 2, 2.2 * k, 0, 7); g.fill(); g.fillStyle = pick(['#2f6a2a', '#3a7a30', '#2a5e28']); g.beginPath(); g.arc(t.x * k, t.z * k, 2 * k, 0, 7); g.fill(); }
  // street labels
  g.font = `600 ${4 * k}px system-ui,Arial`; g.fillStyle = 'rgba(255,255,255,.85)'; g.textAlign = 'center'; g.textBaseline = 'middle';
  for (let iy = 0; iy < 6; iy++) g.fillText(STREETS_H[iy], 150 * k + (iy % 2) * 60 * k - 60 * k, (iy * 60 + 6) * k);
  for (let ix = 0; ix < 5; ix++) { g.save(); g.translate((ix * 60 + 6) * k, (90 + (ix % 2) * 60) * k); g.rotate(-Math.PI / 2); g.fillText(STREETS_V[ix], 0, 0); g.restore(); }
  g.fillStyle = 'rgba(255,255,255,.6)'; g.font = `italic 600 ${7 * k}px system-ui`; g.fillText('Залив Неон', 315 * k, 70 * k); g.fillText('Пляж', 282 * k, 250 * k);
  return c;
})();

// ---------------- the whole world, 4 m per pixel ----------------
const worldImg = (() => {
  const n = TN, c0 = document.createElement('canvas'); c0.width = c0.height = n; const g0 = c0.getContext('2d'), id = g0.createImageData(n, n);
  for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const h = terrA[j * n + i], hx = terrA[j * n + Math.min(n - 1, i + 1)] - terrA[j * n + Math.max(0, i - 1)], hz = terrA[Math.min(n - 1, j + 1) * n + i] - terrA[Math.max(0, j - 1) * n + i], l = clamp(.95 - (hx + hz) * .012, .45, 1.45), sl = Math.hypot(hx, hz) / 24; let r, gg, b; if (h < SEA_Y) { const d = clamp((SEA_Y - h) / 26, 0, 1); r = lerp(66, 28, d); gg = lerp(138, 84, d); b = lerp(178, 140, d); } else { const s = clamp((h - 330) / 90, 0, 1) * clamp(1.5 - sl, .2, 1), k = clamp((sl - .4) * 2.4, 0, 1); r = lerp(lerp(84, 128, k), 236, s) * l; gg = lerp(lerp(112, 120, k), 240, s) * l; b = lerp(lerp(66, 108, k), 246, s) * l; } const o = (j * n + i) * 4; id.data[o] = r; id.data[o + 1] = gg; id.data[o + 2] = b; id.data[o + 3] = 255; }
  g0.putImageData(id, 0, 0); const K = 3, c = document.createElement('canvas'); c.width = c.height = n * K; const g = c.getContext('2d'); g.imageSmoothingEnabled = true; g.drawImage(c0, 0, 0, n * K, n * K); g.scale(K / TC, K / TC); g.translate(-TX0 + TC / 2, -TZ0 + TC / 2);
  const R0 = (x0, z0, x1, z1, col) => { g.fillStyle = col; g.fillRect(x0, z0, x1 - x0, z1 - z0); }; R0(120, 306, 132, 345, '#4a4b52'); R0(0, 306, 12, 424, '#4a4b52'); for (const f of FUEL_ST) { R0(f.x - 15, f.z - 9, f.x + 15, f.z + 9, '#8a8a86'); R0(f.x - 10, f.z + f.dir * 2.4 - 4, f.x + 10, f.z + f.dir * 2.4 + 4, '#d8432e'); } R0(-640, 420, 235, 460, '#4a4b52'); R0(40, 340, 235, 412, '#8a8a86'); R0(-630, 439, 225, 441, '#e8e8e0'); for (const x of [86, 142]) R0(x, 341, x + 44, 373, '#5a666c');
  for (const s of [[772, 60, 985, 620], [1075, 60, 1288, 620]]) R0(...s, '#a2a19c'); for (const s of [[772, 240, 978, 252], [1082, 240, 1288, 252], [874, 72, 886, 612], [1174, 72, 1186, 612], [800, 400, 966, 412], [1094, 400, 1270, 412], [800, 100, 966, 112], [1094, 100, 1270, 112]]) R0(...s, '#4a4b52'); for (const s of [[900, 120, 960, 232], [1100, 262, 1166, 392], [1100, 424, 1166, 600]]) R0(...s, '#5a8f4a');
  for (const [x, z, r] of TOWERS) { g.fillStyle = '#6a8fa8'; g.beginPath(); g.arc(x, z, r, 0, 7); g.fill(); g.strokeStyle = '#dfe8ee'; g.lineWidth = 2; g.stroke(); } for (const b of BRIDGES) R0(b.x0, b.z - 6, b.x1, b.z + 6, '#c8a888'); for (const o of OBS_LIST) if (o.z < -400) { g.fillStyle = '#a03426'; g.fillRect(o.x0, o.z0, o.x1 - o.x0, o.z1 - o.z0); }
  return c;
})();
const drawWorld = c => { c.drawImage(worldImg, TX0 - TC / 2, TZ0 - TC / 2, TN * TC, TN * TC); c.drawImage(mapImg, 0, 0, WX, WZ); c.fillStyle = '#b89878'; c.fillRect(276, 240.4, 60, 11.2); };
// ---------------- GPS (A* on tile grid) ----------------
let userWP = null, route = null, routeT = 0, routeTarget = null;
function passCost(t) { return t == ROAD ? 1 : (t == WALK || t == SAND || t == PIER || t == PARK || t == YARD) ? 3 : 0; }
function nearestPass(tx, ty) { if (passCost(tile(tx, ty))) return [tx, ty]; for (let r = 1; r < 8; r++) for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) if (Math.max(Math.abs(dx), Math.abs(dy)) == r && passCost(tile(tx + dx, ty + dy))) return [tx + dx, ty + dy]; return [tx, ty]; }
function astar(sx, sz, gx, gz) {
  const [ax, ay] = nearestPass(Math.floor(sx / S), Math.floor(sz / S)), [bx, by] = nearestPass(Math.floor(gx / S), Math.floor(gz / S));
  const N = W * H, gS = new Float32Array(N).fill(1e9), came = new Int32Array(N).fill(-1), closed = new Uint8Array(N);
  const heap = []; const push = (n, f) => { heap.push([f, n]); let i = heap.length - 1; while (i > 0) { const p = (i - 1) >> 1; if (heap[p][0] <= heap[i][0]) break; [heap[p], heap[i]] = [heap[i], heap[p]]; i = p; } };
  const pop = () => { const top = heap[0], last = heap.pop(); if (heap.length) { heap[0] = last; let i = 0; for (;;) { const l = i * 2 + 1, r = l + 1; let m = i; if (l < heap.length && heap[l][0] < heap[m][0]) m = l; if (r < heap.length && heap[r][0] < heap[m][0]) m = r; if (m == i) break; [heap[m], heap[i]] = [heap[i], heap[m]]; i = m; } } return top[1]; };
  const s = ay * W + ax, goal = by * W + bx; gS[s] = 0; push(s, 0);
  while (heap.length) {
    const n = pop(); if (closed[n]) continue; closed[n] = 1; if (n == goal) break;
    const x = n % W, y = (n / W) | 0;
    for (const [dx, dy] of DIRS) { const nx = x + dx, ny = y + dy; if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue; const c = passCost(tile(nx, ny)); if (!c) continue; const m = ny * W + nx, ng = gS[n] + c; if (ng < gS[m]) { gS[m] = ng; came[m] = n; push(m, ng + (Math.abs(nx - bx) + Math.abs(ny - by))); } }
  }
  if (came[goal] < 0 && goal != s) return null;
  const pts = []; for (let n = goal; n >= 0; n = came[n]) { pts.push([(n % W + 0.5) * S, (((n / W) | 0) + 0.5) * S]); if (n == s) break; }
  pts.reverse(); pts[0] = [sx, sz]; pts.push([gx, gz]);
  // drop collinear points
  const out = [pts[0]]; for (let i = 1; i < pts.length - 1; i++) { const a = out[out.length - 1], b = pts[i], c = pts[i + 1]; const cr = (b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0]); if (Math.abs(cr) > 0.01) out.push(b); } out.push(pts[pts.length - 1]);
  return out;
}
// targets outside the city: the city part is searched on the grid, then the south road or the bridge
const zoneOf = (x, z) => inGrid(x, z) ? 'c' : z >= WZ && x < 330 ? 'a' : x >= 330 ? 'b' : 'w';
function findRoute(sx, sz, gx, gz) {
  const A = zoneOf(sx, sz), B = zoneOf(gx, gz); if (A == 'c' && B == 'c') return astar(sx, sz, gx, gz); if (A == B || Math.min(gz, sz) > -25 && (A == 'w' || B == 'w') && Math.abs(sx - gx) + Math.abs(sz - gz) < 60) return [[sx, sz], [gx, gz]];
  const W1 = A == 'a' ? sx : gx, EX = { a: W1 < 66 ? [[6, 309], [6, 340]] : [[126, 309], [126, 346]], b: [[282, 246], [780, 246]] }; let P = [[sx, sz]], cx = sx, cz = sz; if (isJet(player.car) || isHov(player.car) || A == 'w' || B == 'w') return [[sx, sz], [gx, gz]];
  if (A != 'c') { const e = EX[A]; P.push(e[1], e[0]); [cx, cz] = e[0]; } if (B == 'c') return P.concat((astar(cx, cz, gx, gz) || [[cx, cz], [gx, gz]]).slice(1)); const e = EX[B]; return P.concat((astar(cx, cz, e[0][0], e[0][1]) || [[cx, cz], e[0]]).slice(1), [e[1], [gx, gz]]);
}
function onBldDead(b) { const g = mapImg.getContext('2d'), k = MPX; g.fillStyle = '#7d7468'; g.fillRect(b.x0 * k, b.z0 * k, (b.x1 - b.x0) * k, (b.z1 - b.z0) * k); for (let i = 0; i < 220; i++) { g.fillStyle = ['#5e574e', '#9a9084', '#6e3a2a', '#b0a89c'][i & 3]; g.fillRect((b.x0 - 3 + Math.random() * (b.x1 - b.x0 + 6)) * k, (b.z0 - 3 + Math.random() * (b.z1 - b.z0 + 6)) * k, 3 + Math.random() * 5, 3 + Math.random() * 5); } }
function navTarget() { return story.marker || userWP; }
function updateRoute(dt) {
  const t = navTarget(); routeT -= dt;
  if (!t) { route = null; return; }
  if (userWP && !story.marker && d2(player.x, player.z, userWP.x, userWP.z) < 8) { userWP = null; route = null; toast('Вы прибыли к метке'); return; }
  if (routeT <= 0 || routeTarget !== t) { routeT = 0.6; routeTarget = t; route = findRoute(player.x, player.z, t.x, t.z); }
}
function routeLen() { if (!route) return 0; let l = 0; for (let i = 1; i < route.length; i++) l += d2(route[i - 1][0], route[i - 1][1], route[i][0], route[i][1]); return l; }
function navInstruction() {
  if (!route || route.length < 2) return '';
  const head = player.car ? player.car.a : player.a;
  // find point ~14 m along the route
  let acc = 0, px = route[0][0], pz = route[0][1], tgt = route[route.length - 1];
  for (let i = 1; i < route.length; i++) { const l = d2(route[i - 1][0], route[i - 1][1], route[i][0], route[i][1]); if (acc + l > 14) { const f = (14 - acc) / l; tgt = [lerp(route[i - 1][0], route[i][0], f), lerp(route[i - 1][1], route[i][1], f)]; break; } acc += l; }
  const ang = angDiff(Math.atan2(tgt[1] - pz, tgt[0] - px), head);
  const ar = Math.abs(ang) < 0.35 ? '⬆' : Math.abs(ang) > 2.4 ? '⬇ Развернитесь' : ang > 0 ? (ang > 1.1 ? '➡' : '↗') : (ang < -1.1 ? '⬅' : '↖');
  const L = routeLen(); return `${ar}  ${L > 1000 ? (L / 1000).toFixed(1) + ' км' : Math.round(L / 5) * 5 + ' м'}`;
}

// ---------------- minimap ----------------
function drawRoute(c, k, lw) {
  if (!route) return; c.lineJoin = 'round'; c.lineCap = 'round';
  c.strokeStyle = 'rgba(30,0,40,.8)'; c.lineWidth = lw + 3; c.beginPath(); route.forEach((p, i) => i ? c.lineTo(p[0] * k, p[1] * k) : c.moveTo(p[0] * k, p[1] * k)); c.stroke();
  c.strokeStyle = '#d070ff'; c.lineWidth = lw; c.stroke();
}
function drawMini() {
  const c = ui.mini, Wm = 200, sc = isJet(player.car) && player.car.air ? .2 : isHov(player.car) && player.car.air ? .55 : inGrid(player.x, player.z) ? 1.55 : .8; // px per metre
  const head = player.car ? player.car.a + player.look : player.a;
  c.save(); c.clearRect(0, 0, Wm, Wm);
  c.beginPath(); c.arc(100, 100, 98, 0, 7); c.clip();
  c.fillStyle = '#2a6da6'; c.fillRect(0, 0, Wm, Wm);
  c.translate(100, 100); c.rotate(-Math.PI / 2 - head); c.scale(sc, sc); c.translate(-player.x, -player.z);
  drawWorld(c); drawRoute(c, 1, 3.2 / sc * 1.2); if (RACE.on) { c.fillStyle = '#ffb030'; RACE.rings.slice(RACE.i, RACE.i + 3).forEach((r, i) => { c.beginPath(); c.arc(r[0], r[2], (i ? 4 : 7) / sc, 0, 7); c.fill(); }); }
  const blip = (x, z, col, r = 3) => { c.fillStyle = col; c.strokeStyle = '#000'; c.lineWidth = 1 / sc; c.beginPath(); c.arc(x, z, r / sc * 1.4, 0, 7); c.fill(); c.stroke(); };
  for (const car of cars) if (car.driver == 'gang') blip(car.x, car.z, Math.floor(time * 6) % 2 ? '#3f6' : '#1a5', 3);
  for (const p of peds) if ((p.gang || p.boss) && !p.dead) blip(p.x, p.z, '#e33', 2.6);
  for (const r of remotes.values()) if (!r.dead) blip(r.x, r.z, r.color, 4.2);
  c.restore();
  // icons (unrotated), clamped to edge
  const ico = (x, z, t, col, size = 13, edge) => {
    const dx = x - player.x, dz = z - player.z, rot = -Math.PI / 2 - head, rx = (dx * Math.cos(rot) - dz * Math.sin(rot)) * sc, rz = (dx * Math.sin(rot) + dz * Math.cos(rot)) * sc;
    let ix = rx, iz = rz; const m = Math.hypot(ix, iz); if (m > 86) { if (!edge) return; ix *= 86 / m; iz *= 86 / m; }
    c.fillStyle = col; c.beginPath(); c.arc(100 + ix, 100 + iz, size * 0.62, 0, 7); c.fill(); c.font = `${size * 0.8}px system-ui`; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillStyle = '#fff'; c.fillText(t, 100 + ix, 101 + iz);
  };
  for (const p of POIS) ico(p.x, p.z, p.icon, 'rgba(0,0,0,.65)', 14);
  if (userWP) ico(userWP.x, userWP.z, '📍', '#7a2a9a', 15, true);
  if (story.marker) ico(story.marker.x, story.marker.z, '★', '#d4a20a', 16, true);
  // player arrow & ring
  c.fillStyle = '#fff'; c.strokeStyle = '#000'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(100, 91); c.lineTo(107, 107); c.lineTo(100, 103); c.lineTo(93, 107); c.closePath(); c.fill(); c.stroke();
  c.strokeStyle = 'rgba(255,255,255,.85)'; c.lineWidth = 3; c.beginPath(); c.arc(100, 100, 97, 0, 7); c.stroke();
  const na = -Math.PI / 2 - head - Math.PI / 2; c.fillStyle = '#ff4060'; c.font = 'bold 14px system-ui'; c.fillText('С', 100 + Math.cos(na) * 86, 100 + Math.sin(na) * 86);
}

// ---------------- full map ----------------
const bmc = $('bmc'), bctx = bmc.getContext('2d');
const bm = { open: false, zoom: 2.4, cx: 150, cz: 150, drag: null, moved: 0, pts: new Map() };
function openMap() { if (state != 'play') return; bm.open = true; state = 'map'; bm.cx = player.x; bm.cz = player.z; $('bigmap').classList.remove('hide'); if (document.exitPointerLock) document.exitPointerLock(); sizeBigMap(); drawBigMap(); }
function closeMap() { bm.open = false; $('bigmap').classList.add('hide'); state = 'play'; tryLock(); }
function sizeBigMap() { bmc.width = AW; bmc.height = AH; }
function bmWorld(px, py) { return { x: (px - AW / 2) / bm.zoom + bm.cx, z: (py - AH / 2) / bm.zoom + bm.cz }; }
function drawBigMap() {
  if (!bm.open) return; const c = bctx, z = bm.zoom;
  c.fillStyle = '#2a6da6'; c.fillRect(0, 0, AW, AH);
  c.save(); c.translate(AW / 2, AH / 2); c.scale(z, z); c.translate(-bm.cx, -bm.cz);
  c.imageSmoothingEnabled = true; drawWorld(c);
  if (route) drawRoute(c, 1, 4 / z + 1.5);
  c.restore();
  const scr = (x, zz) => [(x - bm.cx) * z + AW / 2, (zz - bm.cz) * z + AH / 2];
  c.textAlign = 'center'; c.textBaseline = 'middle';
  POIS.forEach((p, pi) => { const [x, y] = scr(p.x, p.z); c.fillStyle = 'rgba(0,0,0,.7)'; c.beginPath(); c.arc(x, y, 13, 0, 7); c.fill(); c.strokeStyle = p.col; c.lineWidth = 2; c.stroke(); c.font = '14px system-ui'; c.fillStyle = '#fff'; c.fillText(p.icon, x, y + 1); if (z > 1.6) { const ly = y + (pi % 2 ? -23 : 22); c.font = 'bold 12px system-ui'; c.fillStyle = '#000'; c.fillText(p.name, x + 1, ly + 1); c.fillStyle = '#fff'; c.fillText(p.name, x, ly); } });
  for (const car of cars) if (car.driver == 'gang') { const [x, y] = scr(car.x, car.z); c.fillStyle = '#2d5'; c.beginPath(); c.arc(x, y, 5, 0, 7); c.fill(); }
  for (const r of remotes.values()) { const [x, y] = scr(r.x, r.z); c.fillStyle = r.color; c.beginPath(); c.arc(x, y, 7, 0, 7); c.fill(); c.strokeStyle = '#000'; c.lineWidth = 2; c.stroke(); c.font = 'bold 12px system-ui'; c.fillStyle = '#000'; c.fillText(r.name, x + 1, y - 13); c.fillStyle = r.color; c.fillText(r.name, x, y - 14); }
  if (story.marker) { const [x, y] = scr(story.marker.x, story.marker.z); c.font = '26px system-ui'; c.fillStyle = '#ffd84f'; c.fillText('★', x, y); }
  if (userWP) { const [x, y] = scr(userWP.x, userWP.z); c.font = '26px system-ui'; c.fillText('📍', x, y - 10); }
  for (const j of cars) if (j.type == 'jet' && !j.wreck && j !== player.car) { const [x, y] = scr(j.x, j.z); c.font = '16px system-ui'; c.fillText('✈', x, y); }
  const [px, py] = scr(player.x, player.z), ha = player.car ? player.car.a : player.a;
  c.save(); c.translate(px, py); c.rotate(ha + Math.PI / 2); c.fillStyle = '#fff'; c.strokeStyle = '#000'; c.lineWidth = 2; c.beginPath(); c.moveTo(0, -11); c.lineTo(8, 9); c.lineTo(0, 4); c.lineTo(-8, 9); c.closePath(); c.fill(); c.stroke(); c.restore();
  $('bmhead').innerHTML = `КАРТА НЕОН-СИТИ <span>${streetName(player.x, player.z)}${navTarget() ? ' · до цели ' + Math.round(routeLen()) + ' м' : ''}</span>`;
}
function bmPointer(e) { const q = toApp(e.clientX, e.clientY); return { x: q.x + AW / 2, y: q.y + AH / 2 }; }
bmc.addEventListener('pointerdown', e => { e.preventDefault(); bmc.setPointerCapture(e.pointerId); bm.pts.set(e.pointerId, bmPointer(e)); bm.moved = 0; if (bm.pts.size == 2) { const [a, b] = [...bm.pts.values()]; bm.pinch = { d: Math.hypot(a.x - b.x, a.y - b.y), z: bm.zoom }; } });
bmc.addEventListener('pointermove', e => {
  if (!bm.pts.has(e.pointerId)) return; const p = bmPointer(e), prev = bm.pts.get(e.pointerId); bm.pts.set(e.pointerId, p);
  if (bm.pts.size == 2 && bm.pinch) { const [a, b] = [...bm.pts.values()]; bm.zoom = clamp(bm.pinch.z * Math.hypot(a.x - b.x, a.y - b.y) / bm.pinch.d, 0.12, 6); bm.moved = 99; }
  else { bm.cx -= (p.x - prev.x) / bm.zoom; bm.cz -= (p.y - prev.y) / bm.zoom; bm.moved += Math.abs(p.x - prev.x) + Math.abs(p.y - prev.y); }
  drawBigMap();
});
bmc.addEventListener('pointerup', e => {
  const p = bm.pts.get(e.pointerId); bm.pts.delete(e.pointerId); if (bm.pts.size < 2) bm.pinch = null;
  if (p && bm.moved < 8) { const w = bmWorld(p.x, p.y); if (userWP && d2(w.x, w.z, userWP.x, userWP.z) < 12 / bm.zoom * 3) { userWP = null; route = null; toast('Метка удалена'); } else if (Math.abs(w.x - TX0 - TSIZE / 2) < TSIZE / 2 - 60 && Math.abs(w.z - TZ0 - TSIZE / 2) < TSIZE / 2 - 60) { userWP = { x: w.x, z: w.z }; routeT = 0; updateRoute(0); sfx.ui(); } drawBigMap(); }
});
bmc.addEventListener('wheel', e => { e.preventDefault(); bm.zoom = clamp(bm.zoom * (e.deltaY < 0 ? 1.15 : 0.87), 0.12, 6); drawBigMap(); }, { passive: false });
$('bmIn').onclick = () => { bm.zoom = clamp(bm.zoom * 1.3, 0.12, 6); drawBigMap(); };
$('bmOut').onclick = () => { bm.zoom = clamp(bm.zoom / 1.3, 0.12, 6); drawBigMap(); };
$('bmMe').onclick = () => { bm.cx = player.x; bm.cz = player.z; drawBigMap(); };
$('bmClose').onclick = () => closeMap();
$('bmlegend').innerHTML = '✈️ самолёт · 🏙 башни · ★ задание · 📍 твоя метка · 💃 клуб · 🛒 продукты · 🔫 оружие · 🎣 пирс · ✚ больница<br>Нажми на карту — поставить метку и проложить маршрут';

// ---------------- dialogs ----------------
let dlgQ = [], dlgCb = null;
function dialog(lines, cb) { dlgQ = lines.slice(); dlgCb = cb; nextLine(); }
function nextLine() {
  if (!dlgQ.length) { ui.dlg.classList.add('hide'); const cb = dlgCb; dlgCb = null; if (cb) cb(); return; }
  const [who, txt] = dlgQ.shift(); ui.dlg.querySelector('.who').textContent = who; ui.dlg.querySelector('.txt').textContent = txt; ui.dlg.classList.remove('hide'); sfx.ui();
}
const inDialog = () => !ui.dlg.classList.contains('hide');
ui.dlg.addEventListener('click', e => { e.stopPropagation(); nextLine(); });

// ---------------- shops ----------------
let shopOpen = null;
const SHOP_ITEMS = {
  food: [
    { id: 'hotdog', name: '🌭 Хот-дог', desc: '+25 здоровья', price: 6 },
    { id: 'energy', name: '⚡ Энергетик «Разряд»', desc: '+35 здоровья, быстрый бег 60 с', price: 14 },
    { id: 'med', name: '🩹 Аптечка', desc: 'Полностью восстанавливает здоровье', price: 60 },
    { id: 'beer', name: '🍺 Пиво «Неонское»', desc: 'Мир немного поплывёт', price: 8 },
    { id: 'rod', name: '🎣 Удочка «Карбон-3»', desc: 'Для рыбалки на пирсе', price: 120 },
  ],
  gun: [
    { id: 'armor', name: '🦺 Бронежилет', desc: 'Броня 100 ед.', price: 350 },
    ...WORDER.map(k => ({ id: 'w_' + k, weapon: k })),
  ],
};
function openShop(kind) {
  shopOpen = kind; state = 'shop'; $('shop').classList.remove('hide'); if (document.exitPointerLock) document.exitPointerLock();
  $('shopTitle').textContent = kind == 'gun' ? 'Оружейный магазин «Калибр»' : 'Продукты 24/7'; renderShop(); sfx.door();
}
function closeShop() { shopOpen = null; $('shop').classList.add('hide'); state = 'play'; tryLock(); }
function renderShop() {
  $('shopMoney').textContent = 'Наличные: $' + player.money;
  const L = $('shopList'); L.innerHTML = '';
  for (const it of SHOP_ITEMS[shopOpen]) {
    let name = it.name, desc = it.desc, price = it.price, label = 'Купить';
    if (it.weapon) { const w = WEAPONS[it.weapon], own = player.weapons[it.weapon]; name = w.icon + ' ' + w.name; if (own) { desc = `Патроны: +${w.ammo[0]} (сейчас ${own.mag + own.res})`; price = w.ammo[1]; label = 'Патроны'; } else { desc = w.heavy ? { rocket: 'Пробивает дыры в зданиях', c4: 'Клеится к стенам, подрыв — G', hammer: 'Ломает стены вблизи' }[w.heavy] : `Урон ${w.dmg}${w.pellets > 1 ? '×' + w.pellets : ''}, магазин ${w.mag}${w.auto ? ', автоматический' : ''}`; price = w.price; } }
    if (it.id == 'rod' && player.rod) { desc = 'Уже есть'; price = null; }
    const row = document.createElement('div'); row.className = 'srow';
    row.innerHTML = `<div><b>${name}</b><small>${desc}</small></div>` + (price != null ? `<button ${player.money < price ? 'disabled' : ''}>${label} $${price}</button>` : '');
    const b = row.querySelector('button'); if (b) b.onclick = () => buy(it, price);
    L.appendChild(row);
  }
}
function buy(it, price) {
  if (player.money < price) return; player.money -= price; sfx.buy();
  if (it.id == 'hotdog') player.hp = Math.min(100, player.hp + 25);
  if (it.id == 'energy') { player.hp = Math.min(100, player.hp + 35); player.boost = 60; }
  if (it.id == 'med') player.hp = 100;
  if (it.id == 'beer') drunk = Math.min(60, drunk + 15);
  if (it.id == 'rod') player.rod = true;
  if (it.id == 'armor') player.armor = 100;
  if (it.weapon) { const w = WEAPONS[it.weapon], own = player.weapons[it.weapon]; if (own) own.res += w.ammo[0]; else { player.weapons[it.weapon] = { mag: magOf(it.weapon), res: w.mag * 2 }; selectWeapon(it.weapon); toast(w.name + ' куплен! Клавиша ' + (WORDER.indexOf(it.weapon) + 1)); } }
  save(); renderShop();
}
$('shopClose').onclick = () => closeShop();

// ---------------- context buttons ----------------
const TB = {}; for (const id of ['tBoom', 'tAct', 'tFish', 'tJump', 'tReload', 'tWeap', 'tCam', 'tBrake', 'tFire', 'tMap', 'tPause', 'tHorn', 'tChat', 'tBoost', 'tRocket', 'tEat', 'tUp', 'tDn']) TB[id] = $(id);
let lastCtx = '';
function applyContext(ctx) {
  const key = JSON.stringify(ctx); if (key == lastCtx) return; lastCtx = key;
  for (const id in TB) if (TB[id]) TB[id].classList.toggle('hide', !ctx[id]);
  $('touch').classList.toggle('hov', !!ctx.tUp); if (ctx.tAct) TB.tAct.textContent = ctx.tAct; if (ctx.tFish) TB.tFish.textContent = ctx.tFish; if (ctx.tWeap) TB.tWeap.textContent = ctx.tWeap;
}
