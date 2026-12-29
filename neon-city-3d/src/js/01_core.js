// ============================================================
// CORE: utils, world layout, collision, renderer, helpers
// ============================================================
THREE.ColorManagement.legacyMode = false;
const $ = id => document.getElementById(id);
let RNG = Math.random; // swapped for the seeded generator while the city is built, so every client gets the same city
const R = (a, b) => a + RNG() * (b - a);
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const lerp = (a, b, t) => a + (b - a) * t;
const pick = a => a[Math.floor(RNG() * a.length)];
const d2 = (ax, az, bx, bz) => Math.hypot(ax - bx, az - bz);
const angDiff = (a, b) => { let d = a - b; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI; return d; };
const smooth = (cur, target, k, dt) => cur + (target - cur) * (1 - Math.exp(-k * dt));
let seed = 4242; const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const isTouch = ('ontouchstart' in window) || matchMedia('(pointer:coarse)').matches;
const LOWQ = isTouch;

// ---------------- world layout (tiles of 6 m) ----------------
const S = 6, W = 56, H = 52, WX = W * S, WZ = H * S;
const ROAD = 1, WALK = 2, BLD = 3, WATER = 4, SAND = 5, PIER = 6, PARK = 7, YARD = 8;
const blocks = [];
for (let bx = 0; bx < 5; bx++) { blocks[bx] = []; for (let by = 0; by < 5; by++) blocks[bx][by] = { type: rnd() < 0.15 ? 'park' : 'bld' }; }
blocks[1][1].type = 'club'; blocks[3][3].type = 'hosp'; blocks[2][2].type = 'park'; blocks[3][4].type = 'yard';
blocks[0][4].type = 'garage'; blocks[1][2].type = 'bld'; blocks[2][1].type = 'bld'; blocks[4][2].type = 'bld'; blocks[2][0].type = 'shops';
const map = new Uint8Array(W * H);
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  let t;
  if (x >= 48) t = (y >= 24 && y <= 25 && x <= 53) ? PIER : WATER;
  else if (x >= 46) t = SAND;
  else if (x % 10 < 2 || y % 10 < 2) t = ROAD;
  else {
    const lx = x % 10, ly = y % 10, b = blocks[Math.floor(x / 10)][Math.floor(y / 10)];
    if (lx == 2 || lx == 9 || ly == 2 || ly == 9 || x == 45) t = WALK;
    else t = b.type == 'park' ? PARK : b.type == 'yard' ? YARD : BLD;
  }
  map[y * W + x] = t;
}
const tile = (x, y) => (x < 0 || y < 0 || x >= W || y >= H) ? BLD : map[y * W + x];
const tileAt = (x, z) => tile(Math.floor(x / S), Math.floor(z / S));
const STREETS_H = ['ул. Портовая', 'Неоновый бульвар', 'ул. Ленина', 'Центральный пр.', 'ул. Рыбацкая', 'Южное шоссе'];
const STREETS_V = ['Западная ул.', 'ул. Гагарина', 'пр. Мира', 'ул. Пушкина', 'ул. Набережная'];
function streetName(x, z) {
  if (!inGrid(x, z) || x > 288 && Math.abs(z - 246) < 5.6) return regionName(x, z);
  const tx = Math.floor(x / S), ty = Math.floor(z / S);
  const v = tx % 10 < 2 && tx < 46, h = ty % 10 < 2;
  if (h && !v) return STREETS_H[Math.min(5, Math.floor(ty / 10))];
  if (v && !h) return STREETS_V[Math.min(4, Math.floor(tx / 10))];
  if (v && h) return STREETS_V[Math.min(4, Math.floor(tx / 10))] + ' / ' + STREETS_H[Math.min(5, Math.floor(ty / 10))];
  if (tx >= 46) return tile(tx, ty) == PIER ? 'Пирс' : tile(tx, ty) == SAND ? 'Пляж' : 'Залив';
  const b = blocks[Math.min(4, Math.floor(tx / 10))][Math.min(4, Math.floor(ty / 10))];
  return { park: 'Парк', club: 'Клуб «Неон»', hosp: 'Больница', yard: 'Склад №7', garage: 'Гараж', shops: 'Торговый ряд' }[b.type] || STREETS_H[Math.min(5, Math.round(ty / 10))];
}

// ---------------- collision: 0.5 m grid + round poles ----------------
const CR = 2, CWX = WX * CR, CWZ = WZ * CR;
const CG = new Uint8Array(CWX * CWZ), HG = new Uint8Array(CWX * CWZ);
// codes: 0 free, 1 solid, 2 water, 3 club door (bouncer), 4 voxel building, 5 rubble heap (walkable height)
function cgFill(x0, z0, x1, z1, v, h = 60) {
  const a = Math.max(0, Math.floor(x0 * CR)), b = Math.min(CWX, Math.ceil(x1 * CR - 1e-6));
  const c = Math.max(0, Math.floor(z0 * CR)), d = Math.min(CWZ, Math.ceil(z1 * CR - 1e-6));
  for (let z = c; z < d; z++) for (let x = a; x < b; x++) { CG[z * CWX + x] = v; HG[z * CWX + x] = Math.min(255, h * 4); }
}
const cg = (x, z) => { const i = Math.floor(x * CR), j = Math.floor(z * CR); return (i < 0 || j < 0 || i >= CWX || j >= CWZ) ? outCode(x, z) : CG[j * CWX + i]; };
const hg = (x, z) => { const i = Math.floor(x * CR), j = Math.floor(z * CR); return (i < 0 || j < 0 || i >= CWX || j >= CWZ) ? outTop(x, z) : HG[j * CWX + i] / 4; };
const poleHash = new Map(), PH = 8;
function addPole(x, z, r, h = 6) { const k = Math.floor(x / PH) * 1000 + Math.floor(z / PH); if (!poleHash.has(k)) poleHash.set(k, []); poleHash.get(k).push({ x, z, r, h }); }
function polesNear(x, z) { const out = []; const cx = Math.floor(x / PH), cz = Math.floor(z / PH); for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) { const l = poleHash.get((cx + i) * 1000 + cz + j); if (l) for (const p of l) out.push(p); } return out; }
// road surface lies 12 cm below the sidewalks
const ROAD_Y = -0.12;
const groundH = (x, z) => { if (!inGrid(x, z) || x > 276 && Math.abs(z - 246) < 5.6) return outGround(x, z); return tileAt(x, z) == ROAD ? ROAD_Y : x > 288 ? Math.max(-2.2, (288 - x) * .157) : 0; };
// height of the walkable surface under a person standing at height y
function floorAt(x, z, y) {
  const c = cg(x, z);
  if (c == 5) return hg(x, z);
  if (c == 4 || c != 1 && !inGrid(x, z)) { const f = voxFloor(x, z, y + 0.55); if (f !== null) return f; if (c != 4 && outDead.length) { const h = pileAt(x, z); if (h !== null) return Math.max(h, groundH(x, z)); } }
  if (x > 276) { // bridge deck above, water below
    const b = bridgeAt(x, z); if (b) { const d = deckH(b, x); return y > d - 1.6 ? d : c == 2 || !inGrid(x, z) ? Math.max(SWIM_Y, Math.min(terrH(x, z), d)) : 0; }
    if (x > 288 && x < 326 && z > 146 && z < 154) return 0;
  }
  const g = groundH(x, z); return g < SWIM_Y ? SWIM_Y : g;
}
const SWIM_Y = -1.95; // a swimmer floats with the eyes just above the water
function pointBlocked(x, z, y, door) {
  const c = cg(x, z), out = !inGrid(x, z); if (out && (voxSolid(x, y + 0.62, z) || voxSolid(x, y + 1.1, z) || voxSolid(x, y + 1.6, z))) return true; if (out && outDead.length) { const h = pileAt(x, z); if (h !== null && h > y + .6) return true; } if (!c || out && c == 4) return false;
  if (c == 1) return hg(x, z) > y + 0.35;
  if (c == 2) return !swimOK && y < 0.6;
  if (c == 3) return !!door;
  if (c == 5) return hg(x, z) > y + 0.6;
  return voxSolid(x, y + 0.62, z) || voxSolid(x, y + 1.1, z) || voxSolid(x, y + 1.6, z);
}
const rnow = { list: [], solid: [], lamps: [], key: '', t: 0 }; // furnished rooms near the player (06k_rooms)
// circle (person) free test
function circleBlocked(x, z, r, door, y = 0) {
  for (let i = 0; i < 9; i++) { const a = i * Math.PI / 4; if (i == 8 ? pointBlocked(x, z, y, door) : pointBlocked(x + Math.cos(a) * r, z + Math.sin(a) * r, y, door)) return true; }
  for (const p of polesNear(x, z)) if (y < p.h && d2(p.x, p.z, x, z) < p.r + r) return true;
  if (rnow.solid.length) for (let i = 0; i < 5; i++) { const a = i * Math.PI / 2, q = i == 4 ? 0 : r; if (roomSolid(x + Math.cos(a) * q, z + Math.sin(a) * q, y)) return true; }
  return false;
}
cgFill(288, 0, WX, WZ, 2, 0);
cgFill(288, 146, 326, 154, 0, 0); cgFill(288, 240.5, WX, 251.5, 0, 0); // pier and bridge

// key places
const CLUB = { x0: 78, z0: 78, x1: 114, z1: 114, door: { x: 96, z: 114 } };
const HOSPITAL = { x: 216, z: 237 };
const GARAGE = { x: 36, z: 254 };
const PIER_END = { x: 322, z: 150 };
const YARD_C = { x: 216, z: 276 };
const PARK_C = { x: 156, z: 156 };
const SHOPS = {};
const inClub = (x, z) => x > CLUB.x0 + 0.3 && x < CLUB.x1 - 0.3 && z > CLUB.z0 + 0.3 && z < CLUB.z1 - 0.3;
const POIS = [];

// ---------------- renderer, 16:9 app ----------------
const QNAMES = ['low', 'medium', 'high', 'ultra'];
const urlQ = new URLSearchParams(location.search).get('q');
let QUAL = QNAMES.indexOf(urlQ), QAUTO = QUAL < 0;
if (QAUTO) { let sv = null; try { sv = localStorage.getItem('nc3d_q'); } catch (e) { } if (sv && sv != 'auto') { QUAL = QNAMES.indexOf(sv); QAUTO = false; } else QUAL = isTouch ? 0 : 2; }
if (QUAL < 0) QUAL = 1;
// the last session was cut off by the browser (out of memory): start lighter
let MEMSAFE = false; try { MEMSAFE = +localStorage.getItem('nc3d_run') > 0; if (MEMSAFE && QAUTO && QUAL) QUAL--; } catch (e) { }
const renderer = new THREE.WebGLRenderer({ antialias: false, powerPreference: 'high-performance', stencil: false });
renderer.setPixelRatio(1);
renderer.outputEncoding = THREE.sRGBEncoding;
renderer.toneMapping = THREE.NoToneMapping; // done in the post pass
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap; renderer.shadowMap.autoUpdate = false;
renderer.info.autoReset = false;
const appEl = $('app');
appEl.prepend(renderer.domElement);
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(72, 16 / 9, 0.07, 11000);
camera.rotation.order = 'YXZ'; scene.add(camera);
let portrait = false, AW = 960, AH = 540;
let gfxReady = false, dynScale = 1; // dynamic resolution
const PXR = () => Math.min(window.devicePixelRatio || 1, QUAL >= 3 ? 2 : QUAL == 2 ? 1.25 : 1.5);
function layout() {
  const vw = innerWidth, vh = innerHeight; portrait = vh > vw;
  const LW = portrait ? vh : vw, LH = portrait ? vw : vh;
  AW = Math.floor(Math.min(LW, LH * 16 / 9)); AH = Math.floor(AW * 9 / 16);
  appEl.style.width = AW + 'px'; appEl.style.height = AH + 'px';
  appEl.style.transform = 'translate(-50%,-50%)' + (portrait ? ' rotate(90deg)' : '');
  renderer.setSize(AW * PXR(), AH * PXR(), false); renderer.domElement.style.width = AW + 'px'; renderer.domElement.style.height = AH + 'px'; if (gfxReady) onResizeTargets(); appEl.classList.toggle('small', AH < 520);
  camera.aspect = AW / AH; camera.updateProjectionMatrix();
  if (typeof onLayout == 'function') onLayout();
}
function toApp(x, y) { const dx = x - innerWidth / 2, dy = y - innerHeight / 2; return portrait ? { x: dy, y: -dx } : { x: dx, y: dy }; }
layout(); addEventListener('resize', () => setTimeout(layout, 50)); addEventListener('orientationchange', () => setTimeout(layout, 250));
const MAXANI = renderer.capabilities.getMaxAnisotropy();

// ---------------- material & geometry helpers ----------------
const camPos = new THREE.Vector3(96, 40, 140);
const matCache = {};
const cachedMat = (k, f) => matCache[k] || (matCache[k] = f());
function mat(c, opt) { return cachedMat('l' + c + JSON.stringify(opt || {}), () => stdMat(Object.assign({ color: c, roughness: 0.85, metalness: 0 }, opt || {}))); }
function phong(c, shin = 60, spec = 0x444444, opt) { const m = shin > 65 && spec >= 0x555555 ? 0.75 : 0; return cachedMat('p' + c + shin + spec + JSON.stringify(opt || {}), () => stdMat(Object.assign({ color: c, roughness: clamp(1.05 - Math.sqrt(shin) / 15, 0.08, 0.9), metalness: m }, opt || {}))); }
function bmat(c, opt) { return cachedMat('b' + c + JSON.stringify(opt || {}), () => { const o = Object.assign({ color: c }, opt || {}), g = o.toneMapped === false ? 2.2 : 1; const m = new THREE.MeshBasicMaterial(o); m.color.multiplyScalar(g); return m; }); }
function canvasTex(w, h, fn, repeat) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; fn(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c); t.anisotropy = MAXANI; t.encoding = THREE.sRGBEncoding;
  if (repeat) t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
}
function colorize(g, color, mid = 0) {
  const c = new THREE.Color(color), n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3));
  if (mid) g.setAttribute('mid', new THREE.BufferAttribute(new Float32Array(n).fill(mid), 1));
  return g;
}
function cgeo(geo, color, x = 0, y = 0, z = 0, sx = 1, sy = 1, sz = 1) { const g = geo.clone(); if (sx != 1 || sy != 1 || sz != 1) g.scale(sx, sy, sz); g.translate(x, y, z); return colorize(g, color); }
// merge (indexed or not) geometries keeping position/normal/uv/color (+ optional skinning)
function mergeGeos(list) {
  let nv = 0, ni = 0;
  for (const g of list) { nv += g.attributes.position.count; ni += g.index ? g.index.count : g.attributes.position.count; }
  const pos = new Float32Array(nv * 3), nor = new Float32Array(nv * 3), uv = new Float32Array(nv * 2), col = new Float32Array(nv * 3);
  const skin = list[0] && list[0].attributes.skinIndex, si = skin ? new Uint16Array(nv * 4) : null, sw = skin ? new Float32Array(nv * 4) : null, mids = list.some(g => g.attributes.mid) ? new Float32Array(nv) : null;
  const idx = nv > 65535 ? new Uint32Array(ni) : new Uint16Array(ni);
  let o = 0, oi = 0;
  for (const g of list) {
    const c = g.attributes.position.count;
    pos.set(g.attributes.position.array, o * 3);
    if (g.attributes.normal) nor.set(g.attributes.normal.array, o * 3);
    if (g.attributes.uv) uv.set(g.attributes.uv.array, o * 2);
    if (g.attributes.color) col.set(g.attributes.color.array, o * 3); else col.fill(1, o * 3, (o + c) * 3);
    if (mids && g.attributes.mid) mids.set(g.attributes.mid.array, o);
    if (skin) { si.set(g.attributes.skinIndex.array, o * 4); sw.set(g.attributes.skinWeight.array, o * 4); }
    if (g.index) { const a = g.index.array; for (let i = 0; i < a.length; i++) idx[oi + i] = a[i] + o; oi += a.length; }
    else { for (let i = 0; i < c; i++) idx[oi + i] = i + o; oi += c; }
    o += c;
  }
  const r = new THREE.BufferGeometry();
  r.setAttribute('position', new THREE.BufferAttribute(pos, 3)); r.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
  r.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); r.setAttribute('color', new THREE.BufferAttribute(col, 3));
  if (mids) r.setAttribute('mid', new THREE.BufferAttribute(mids, 1));
  if (skin) { r.setAttribute('skinIndex', new THREE.Uint16BufferAttribute(si, 4)); r.setAttribute('skinWeight', new THREE.BufferAttribute(sw, 4)); }
  r.setIndex(new THREE.BufferAttribute(idx, 1));
  r.computeBoundingSphere(); return r;
}
class Batch {
  constructor(mid = 0) { this.list = []; this.mid = mid; this.tag = null; }
  add(g, color) { if (color !== undefined) colorize(g, color, this.mid); g.bldTag = this.tag; this.list.push(g); return g; }
  box(x, y, z, sx, sy, sz, color, ry, rz) { const g = new THREE.BoxGeometry(sx, sy, sz); if (rz) g.rotateZ(rz); if (ry) g.rotateY(ry); g.translate(x, y, z); return this.add(g, color); }
  cyl(x, y, z, r0, r1, h, seg, color) { const g = new THREE.CylinderGeometry(r0, r1, h, seg); g.translate(x, y, z); return this.add(g, color); }
  ico(x, y, z, r, color, sy = 1, det = 0) { const g = new THREE.IcosahedronGeometry(r, det); g.scale(1, sy, 1); g.translate(x, y, z); return this.add(g, color); }
  sph(x, y, z, rx, ry, rz, color, seg = 8) { const g = new THREE.SphereGeometry(1, seg, Math.max(4, seg * 0.6 | 0)); g.scale(rx, ry, rz); g.translate(x, y, z); return this.add(g, color); }
  mesh(material, opt = {}) { if (!this.list.length) return null; const m = new THREE.Mesh(mergeGeos(this.list), material); m.matrixAutoUpdate = false; m.castShadow = !!opt.cast; m.receiveShadow = opt.receive !== false; if (typeof registerDeco == 'function' && this.list.some(g => g.bldTag)) registerDeco(m, this.list); scene.add(m); return m; }
}
const dotTex = canvasTex(64, 64, g => { const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32); gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.45, 'rgba(255,255,255,.55)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 64, 64); });
