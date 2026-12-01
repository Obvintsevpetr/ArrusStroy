"use strict";
(() => {
const $ = id => document.getElementById(id);
const R = (a, b) => a + Math.random() * (b - a);
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const lerp = (a, b, t) => a + (b - a) * t;
const pick = a => a[Math.floor(Math.random() * a.length)];
const d2 = (ax, az, bx, bz) => Math.hypot(ax - bx, az - bz);
const angDiff = (a, b) => { let d = a - b; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI; return d; };
let seed = 4242; const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const isTouch = ('ontouchstart' in window) || matchMedia('(pointer:coarse)').matches;

// =====================================================================
// WORLD LAYOUT
// =====================================================================
const S = 6, W = 56, H = 52, WX = W * S, WZ = H * S;
const ROAD = 1, WALK = 2, BLD = 3, WATER = 4, SAND = 5, PIER = 6, PARK = 7, YARD = 8;
const pal = [0x8a93a6, 0xa68a7a, 0x8fa68a, 0xb3a37a, 0x7a8fb3, 0xc2b2a0, 0x8a80a3, 0x9fb0b0, 0xc29070, 0x70948a, 0xd8cfc0, 0x6a7080];
const blocks = [];
for (let bx = 0; bx < 5; bx++) { blocks[bx] = []; for (let by = 0; by < 5; by++) blocks[bx][by] = { type: rnd() < 0.15 ? 'park' : 'bld' }; }
blocks[1][1].type = 'club'; blocks[3][3].type = 'hosp'; blocks[2][2].type = 'park'; blocks[3][4].type = 'yard';
blocks[0][4].type = 'garage'; blocks[1][2].type = 'bld'; blocks[2][1].type = 'bld'; blocks[4][2].type = 'bld';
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

// collision grid, 1 m cells. 0 free, 1 solid, 2 water, 3 club door
const CG = new Uint8Array(WX * WZ), HG = new Uint8Array(WX * WZ);
function cgFill(x0, z0, x1, z1, v, h = 60) {
  for (let z = Math.max(0, Math.floor(z0)); z < Math.min(WZ, Math.ceil(z1)); z++)
    for (let x = Math.max(0, Math.floor(x0)); x < Math.min(WX, Math.ceil(x1)); x++) { CG[z * WX + x] = v; HG[z * WX + x] = h; }
}
const cg = (x, z) => { x = Math.floor(x); z = Math.floor(z); return (x < 0 || z < 0 || x >= WX || z >= WZ) ? 1 : CG[z * WX + x]; };
const hg = (x, z) => { x = Math.floor(x); z = Math.floor(z); return (x < 0 || z < 0 || x >= WX || z >= WZ) ? 99 : HG[z * WX + x]; };
cgFill(288, 0, WX, WZ, 2, 0);
cgFill(288, 146, 326, 154, 0, 0);

const CLUB = { x0: 78, z0: 78, x1: 114, z1: 114, door: { x: 96, z: 114 } };
const HOSPITAL = { x: 216, z: 237 };
const GARAGE = { x: 36, z: 254 };
const PIER_END = { x: 322, z: 150 };
const YARD_C = { x: 216, z: 276 };
const PARK_C = { x: 156, z: 156 };
const inClub = (x, z) => x > CLUB.x0 + 0.8 && x < CLUB.x1 - 0.8 && z > CLUB.z0 + 0.8 && z < CLUB.z1 - 0.8;

// =====================================================================
// RENDERER / SCENE
// =====================================================================
const renderer = new THREE.WebGLRenderer({ antialias: !isTouch, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, isTouch ? 1.25 : 1.5));
const appEl = $('app');
appEl.prepend(renderer.domElement);
let portrait = false;
// Game area is always landscape 16:9. In portrait the whole app is rotated 90deg.
function layout() {
  const vw = innerWidth, vh = innerHeight; portrait = vh > vw;
  const LW = portrait ? vh : vw, LH = portrait ? vw : vh;
  const AW = Math.floor(Math.min(LW, LH * 16 / 9)), AH = Math.floor(AW * 9 / 16);
  appEl.style.width = AW + 'px'; appEl.style.height = AH + 'px';
  appEl.style.transform = 'translate(-50%,-50%)' + (portrait ? ' rotate(90deg)' : '');
  renderer.setSize(AW, AH); appEl.classList.toggle('small', AH < 520);
  camera.aspect = AW / AH; camera.updateProjectionMatrix();
}
// screen point -> app-local point (relative to app centre)
function toApp(x, y) { const dx = x - innerWidth / 2, dy = y - innerHeight / 2; return portrait ? { x: dy, y: -dx } : { x: dx, y: dy }; }
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(72, 16 / 9, 0.08, 1000);
camera.rotation.order = 'YXZ';
scene.add(camera);
scene.fog = new THREE.Fog(0x88aacc, 50, 380);
layout(); addEventListener('resize', () => setTimeout(layout, 50)); addEventListener('orientationchange', () => setTimeout(layout, 200));
const MAXANI = renderer.capabilities.getMaxAnisotropy();

const hemi = new THREE.HemisphereLight(0xcfe4ff, 0x404030, 0.7); scene.add(hemi);
const sun = new THREE.DirectionalLight(0xfff2d8, 0.8); scene.add(sun); scene.add(sun.target);
const amb = new THREE.AmbientLight(0x404060, 0.25); scene.add(amb);

const skyMat = new THREE.ShaderMaterial({
  uniforms: { top: { value: new THREE.Color() }, bot: { value: new THREE.Color() } },
  vertexShader: 'varying vec3 vw; void main(){ vec4 w=modelMatrix*vec4(position,1.); vw=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }',
  fragmentShader: 'uniform vec3 top; uniform vec3 bot; varying vec3 vw; void main(){ float h=normalize(vw-cameraPosition).y; gl_FragColor=vec4(mix(bot,top,clamp(h*1.8,0.,1.)),1.); }',
  side: THREE.BackSide, depthWrite: false
});
const sky = new THREE.Mesh(new THREE.SphereGeometry(850, 24, 12), skyMat); sky.renderOrder = -10; scene.add(sky);
const starGeo = new THREE.BufferGeometry(); { const a = []; for (let i = 0; i < 600; i++) { const t = R(0, Math.PI * 2), p = R(0.05, 1.4); a.push(Math.cos(t) * Math.cos(p) * 800, Math.sin(p) * 800, Math.sin(t) * Math.cos(p) * 800); } starGeo.setAttribute('position', new THREE.Float32BufferAttribute(a, 3)); }
const starMat = new THREE.PointsMaterial({ color: 0xffffff, size: 2, sizeAttenuation: false, transparent: true, opacity: 0, fog: false, depthWrite: false });
const stars = new THREE.Points(starGeo, starMat); scene.add(stars);
const moon = new THREE.Mesh(new THREE.SphereGeometry(18, 16, 8), new THREE.MeshBasicMaterial({ color: 0xf4f1e0, fog: false, transparent: true })); scene.add(moon);

// ---------- materials / helpers
const matCache = {};
function mat(c, opt) {
  const k = c + JSON.stringify(opt || {});
  if (!matCache[k]) matCache[k] = new THREE.MeshLambertMaterial(Object.assign({ color: c }, opt || {}));
  return matCache[k];
}
const basicCache = {};
function bmat(c, opt) { const k = c + JSON.stringify(opt || {}); if (!basicCache[k]) basicCache[k] = new THREE.MeshBasicMaterial(Object.assign({ color: c }, opt || {})); return basicCache[k]; }
function canvasTex(w, h, fn, repeat) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; fn(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c); t.anisotropy = MAXANI;
  if (repeat) { t.wrapS = t.wrapT = THREE.RepeatWrapping; }
  return t;
}
function mergeGeos(list) {
  let n = 0; const gs = list.map(g => { g = g.index ? g.toNonIndexed() : g; n += g.attributes.position.count; return g; });
  const pos = new Float32Array(n * 3), nor = new Float32Array(n * 3), uv = new Float32Array(n * 2), col = new Float32Array(n * 3);
  let o = 0;
  for (const g of gs) {
    const c = g.attributes.position.count;
    pos.set(g.attributes.position.array, o * 3); nor.set(g.attributes.normal.array, o * 3);
    if (g.attributes.uv) uv.set(g.attributes.uv.array, o * 2);
    if (g.attributes.color) col.set(g.attributes.color.array, o * 3); else col.fill(1, o * 3, (o + c) * 3);
    o += c;
  }
  const r = new THREE.BufferGeometry();
  r.setAttribute('position', new THREE.BufferAttribute(pos, 3)); r.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
  r.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); r.setAttribute('color', new THREE.BufferAttribute(col, 3));
  r.computeBoundingSphere(); return r;
}
class Batch {
  constructor() { this.list = []; }
  add(g, color) {
    const c = new THREE.Color(color), n = g.attributes.position.count, a = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
    g.setAttribute('color', new THREE.BufferAttribute(a, 3)); this.list.push(g); return g;
  }
  box(x, y, z, sx, sy, sz, color, ry) { const g = new THREE.BoxGeometry(sx, sy, sz); if (ry) g.rotateY(ry); g.translate(x, y, z); return this.add(g, color); }
  cyl(x, y, z, r0, r1, h, seg, color) { const g = new THREE.CylinderGeometry(r0, r1, h, seg); g.translate(x, y, z); return this.add(g, color); }
  ico(x, y, z, r, color, sy = 1) { const g = new THREE.IcosahedronGeometry(r, 0); g.scale(1, sy, 1); g.translate(x, y, z); return this.add(g, color); }
  mesh(material) { const m = new THREE.Mesh(mergeGeos(this.list), material); m.matrixAutoUpdate = false; scene.add(m); return m; }
}

// =====================================================================
// TEXTURES
// =====================================================================
const GP = 32; // ground px per tile
const groundTex = canvasTex(W * GP, H * GP, (g) => {
  const noise = (x, y, w, h, base, var_, n) => { g.fillStyle = base; g.fillRect(x, y, w, h); for (let i = 0; i < n; i++) { g.fillStyle = `rgba(${var_},${Math.random() * 0.12})`; g.fillRect(x + Math.random() * w, y + Math.random() * h, 2, 2); } };
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const t = tile(x, y), px = x * GP, py = y * GP;
    if (t == ROAD) {
      noise(px, py, GP, GP, '#2c2c31', '255,255,255', 14);
      const vr = x % 10 < 2, hr = y % 10 < 2;
      g.fillStyle = '#d9b526';
      if (vr && !hr && x % 10 == 0) { g.fillRect(px + GP - 1, py + 4, 2, 12); g.fillRect(px + GP - 1, py + 20, 2, 8); }
      if (hr && !vr && y % 10 == 0) { g.fillRect(px + 4, py + GP - 1, 12, 2); g.fillRect(px + 20, py + GP - 1, 8, 2); }
      g.fillStyle = '#ddd';
      if (vr && !hr && (y % 10 == 2 || y % 10 == 9)) for (let k = 0; k < 5; k++) g.fillRect(px + 2 + k * 6, py + (y % 10 == 2 ? 2 : 22), 3, 8);
      if (hr && !vr && (x % 10 == 2 || x % 10 == 9)) for (let k = 0; k < 5; k++) g.fillRect(px + (x % 10 == 2 ? 2 : 22), py + 2 + k * 6, 8, 3);
      if (vr && !hr && x % 10 == 1) { g.fillStyle = 'rgba(255,255,255,.5)'; g.fillRect(px + GP - 1, py, 1, GP); }
      if (vr && !hr && x % 10 == 0) { g.fillStyle = 'rgba(255,255,255,.5)'; g.fillRect(px, py, 1, GP); }
      if (hr && !vr && y % 10 == 1) { g.fillStyle = 'rgba(255,255,255,.5)'; g.fillRect(px, py + GP - 1, GP, 1); }
      if (hr && !vr && y % 10 == 0) { g.fillStyle = 'rgba(255,255,255,.5)'; g.fillRect(px, py, GP, 1); }
    } else if (t == WALK || t == BLD) {
      noise(px, py, GP, GP, '#8e8e94', '0,0,0', 10);
      g.fillStyle = 'rgba(0,0,0,.18)'; g.fillRect(px, py + GP / 2, GP, 1); g.fillRect(px + GP / 2, py, 1, GP); g.fillRect(px, py, GP, 1); g.fillRect(px, py, 1, GP);
    } else if (t == PARK) {
      noise(px, py, GP, GP, '#3c7f3e', '20,60,10', 40);
      for (let i = 0; i < 6; i++) { g.fillStyle = 'rgba(120,200,90,.25)'; g.fillRect(px + Math.random() * GP, py + Math.random() * GP, 1, 3); }
    } else if (t == SAND) noise(px, py, GP, GP, '#d6bd85', '120,90,40', 40);
    else if (t == YARD) { noise(px, py, GP, GP, '#3a3a3a', '0,0,0', 30); if (x % 2 == 0) { g.fillStyle = 'rgba(220,190,40,.6)'; g.fillRect(px, py + 2, 1, GP - 4); } }
    else { g.fillStyle = '#1c3d5c'; g.fillRect(px, py, GP, GP); }
  }
  // curb lines
  g.fillStyle = '#b8b8bc';
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (tile(x, y) == WALK) {
    const px = x * GP, py = y * GP;
    if (tile(x - 1, y) == ROAD) g.fillRect(px, py, 2, GP); if (tile(x + 1, y) == ROAD) g.fillRect(px + GP - 2, py, 2, GP);
    if (tile(x, y - 1) == ROAD) g.fillRect(px, py, GP, 2); if (tile(x, y + 1) == ROAD) g.fillRect(px, py + GP - 2, GP, 2);
  }
});
const ground = new THREE.Mesh(new THREE.PlaneGeometry(WX, WZ), new THREE.MeshLambertMaterial({ map: groundTex }));
ground.rotation.x = -Math.PI / 2; ground.position.set(WX / 2, 0, WZ / 2); scene.add(ground);
const outer = new THREE.Mesh(new THREE.PlaneGeometry(3000, 3000), mat(0x31402c)); outer.rotation.x = -Math.PI / 2; outer.position.set(WX / 2 - 1000, -0.05, WZ / 2); scene.add(outer);

const waterTex = canvasTex(256, 256, (g, w, h) => { g.fillStyle = '#1e5a8a'; g.fillRect(0, 0, w, h); for (let i = 0; i < 300; i++) { g.strokeStyle = `rgba(255,255,255,${Math.random() * 0.18})`; g.lineWidth = 1; const x = Math.random() * w, y = Math.random() * h; g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(x + 6, y - 3, x + 12, y); g.stroke(); } }, true);
waterTex.repeat.set(60, 60);
const water = new THREE.Mesh(new THREE.PlaneGeometry(2000, 2000), new THREE.MeshPhongMaterial({ map: waterTex, shininess: 90, specular: 0x88aacc, transparent: true, opacity: 0.92 }));
water.rotation.x = -Math.PI / 2; water.position.set(288 + 1000, -0.6, WZ / 2); scene.add(water);

// building window texture (4x4 cells, each 4m x 3.5m)
const WINW = 16, WINH = 14;
const winCells = [];
for (let i = 0; i < 16; i++) winCells.push(Math.random() < 0.45 ? pick(['#ffd890', '#fff2c0', '#ffe0a0', '#a8d8ff', '#ffb0e0']) : null);
const winTex = canvasTex(256, 256, (g) => {
  g.fillStyle = '#e4e4e4'; g.fillRect(0, 0, 256, 256);
  for (let cy = 0; cy < 4; cy++) for (let cx = 0; cx < 4; cx++) {
    const x = cx * 64, y = cy * 64;
    g.fillStyle = 'rgba(0,0,0,.08)'; g.fillRect(x, y + 60, 64, 4);
    const gr = g.createLinearGradient(x, y, x + 64, y + 64); gr.addColorStop(0, '#46566e'); gr.addColorStop(0.5, '#25303f'); gr.addColorStop(1, '#3a4658');
    g.fillStyle = gr; g.fillRect(x + 10, y + 12, 44, 38); g.fillStyle = '#cfcfcf'; g.fillRect(x + 31, y + 12, 2, 38); g.fillRect(x + 8, y + 50, 48, 4);
  }
}, true);
const winEm = canvasTex(256, 256, (g) => {
  g.fillStyle = '#000'; g.fillRect(0, 0, 256, 256);
  for (let i = 0; i < 16; i++) if (winCells[i]) { const x = (i % 4) * 64, y = Math.floor(i / 4) * 64; g.fillStyle = winCells[i]; g.fillRect(x + 10, y + 12, 44, 38); }
}, true);
const bldMat = new THREE.MeshLambertMaterial({ map: winTex, emissiveMap: winEm, emissive: 0xffffff, emissiveIntensity: 0, vertexColors: true });

function signTex(text, col, bg) {
  return canvasTex(512, 128, (g) => {
    g.fillStyle = bg || '#120818'; g.fillRect(0, 0, 512, 128); g.strokeStyle = col; g.lineWidth = 6; g.shadowColor = col; g.shadowBlur = 18; g.strokeRect(8, 8, 496, 112);
    g.font = 'bold 72px system-ui,Arial'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = '#fff'; g.fillText(text, 256, 68); g.fillStyle = col; g.globalAlpha = .6; g.fillText(text, 256, 68);
  });
}
const signs = [];
function addSign(text, col, x, y, z, ry, w = 6, h = 1.5) {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ map: signTex(text, col) }));
  m.position.set(x, y, z); m.rotation.y = ry; scene.add(m); signs.push(m); return m;
}

// =====================================================================
// BUILD CITY
// =====================================================================
const bBatch = new Batch(), pBatch = new Batch(), bulbBatch = new Batch();
const shopNames = [['ШАУРМА', '#ffb02e'], ['АПТЕКА', '#2eff7a'], ['БАР «ЁЖ»', '#ff3fd0'], ['24/7', '#3fdcff'], ['ОТЕЛЬ', '#ffd84f'], ['ЛОМБАРД', '#ff5a3f'], ['КАЗИНО', '#ff3fd0'], ['ПИЦЦА', '#ff8a2e'], ['ТАТУ', '#b46bff'], ['КИНО', '#3fdcff'], ['БАНК', '#7dff8a'], ['КАРАОКЕ', '#ff6ad5']];
function building(x0, z0, x1, z1, h, color, side) {
  const sx = x1 - x0, sz = z1 - z0, g = new THREE.BoxGeometry(sx, h, sz), uv = g.attributes.uv;
  const faces = [[sz, h], [sz, h], [0, 0], [0, 0], [sx, h], [sx, h]];
  for (let f = 0; f < 6; f++) for (let i = 0; i < 4; i++) { const k = f * 4 + i, [fw, fh] = faces[f]; uv.setXY(k, uv.getX(k) * fw / WINW, uv.getY(k) * fh / WINH); }
  g.translate((x0 + x1) / 2, h / 2, (z0 + z1) / 2); bBatch.add(g, color);
  // roof rim + props
  const rc = new THREE.Color(color).multiplyScalar(0.7).getHex();
  pBatch.box((x0 + x1) / 2, h + 0.3, z0 + 0.2, sx, 0.6, 0.4, rc); pBatch.box((x0 + x1) / 2, h + 0.3, z1 - 0.2, sx, 0.6, 0.4, rc);
  pBatch.box(x0 + 0.2, h + 0.3, (z0 + z1) / 2, 0.4, 0.6, sz, rc); pBatch.box(x1 - 0.2, h + 0.3, (z0 + z1) / 2, 0.4, 0.6, sz, rc);
  const n = 1 + Math.floor(rnd() * 3);
  for (let i = 0; i < n; i++) { const ax = x0 + 3 + rnd() * (sx - 6), az = z0 + 3 + rnd() * (sz - 6); if (rnd() < 0.5) pBatch.box(ax, h + 0.7, az, 2.4, 1.4, 1.8, 0xb8bcc0); else { pBatch.cyl(ax, h + 1.6, az, 1.2, 1.2, 2.4, 10, 0x8a6a4a); pBatch.box(ax, h + 0.2, az, 2.4, 0.4, 2.4, 0x555555); } }
  if (h > 40 && rnd() < 0.6) { pBatch.cyl((x0 + x1) / 2, h + 6, (z0 + z1) / 2, 0.15, 0.25, 12, 6, 0x999999); bulbBatch.ico((x0 + x1) / 2, h + 12.2, (z0 + z1) / 2, 0.4, 0xff2020); }
  // ground floor awning band
  cgFill(x0, z0, x1, z1, 1, Math.min(255, h + 1));
}
function lotSigns(x0, z0, x1, z1, bxr) {
  // place a shop sign on faces that look at the street
  const faces = [];
  if (z0 == bxr.z0) faces.push(['n', (x0 + x1) / 2, z0 - 0.06, Math.PI]);
  if (z1 == bxr.z1) faces.push(['s', (x0 + x1) / 2, z1 + 0.06, 0]);
  if (x0 == bxr.x0) faces.push(['w', x0 - 0.06, (z0 + z1) / 2, -Math.PI / 2]);
  if (x1 == bxr.x1) faces.push(['e', x1 + 0.06, (z0 + z1) / 2, Math.PI / 2]);
  for (const f of faces) if (rnd() < 0.45) {
    const [t, c] = shopNames[Math.floor(rnd() * shopNames.length)];
    if (f[0] == 'n' || f[0] == 's') addSign(t, c, f[1], 4.2, f[2], f[3]); else addSign(t, c, f[1], 4.2, f[2], f[3]);
    // awning
    const ac = pick([0xc03030, 0x2a6a3a, 0x30409a, 0xd0a020]);
    if (f[0] == 'n') pBatch.box(f[1], 3.1, f[2] - 0.9, 6, 0.15, 1.8, ac); if (f[0] == 's') pBatch.box(f[1], 3.1, f[2] + 0.9, 6, 0.15, 1.8, ac);
    if (f[0] == 'w') pBatch.box(f[1] - 0.9, 3.1, f[2], 1.8, 0.15, 6, ac); if (f[0] == 'e') pBatch.box(f[1] + 0.9, 3.1, f[2], 1.8, 0.15, 6, ac);
  }
}
function tree(x, z, s = 1, palm) {
  if (palm) { pBatch.cyl(x, 3 * s, z, 0.14 * s, 0.22 * s, 6 * s, 6, 0x8a6a3a); for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2; const g = new THREE.BoxGeometry(3 * s, 0.08, 0.7 * s); g.translate(1.4 * s, 0, 0); g.rotateZ(-0.35); g.rotateY(a); g.translate(x, 6 * s, z); pBatch.add(g, 0x3c8a30); } }
  else { pBatch.cyl(x, 1.4 * s, z, 0.18 * s, 0.25 * s, 2.8 * s, 6, 0x5a3e25); pBatch.ico(x, 3.6 * s, z, 1.9 * s, pick([0x2f6e2f, 0x3a7d32, 0x2a5e2a, 0x467f2e]), 1.1); pBatch.ico(x + 0.6 * s, 4.4 * s, z - 0.3 * s, 1.2 * s, 0x4a8f3a); }
  cgFill(x - 0.4, z - 0.4, x + 0.4, z + 0.4, 1, 6);
}
function lamp(x, z, ax, az) {
  pBatch.cyl(x, 3.2, z, 0.09, 0.14, 6.4, 6, 0x2a2a30);
  pBatch.box(x + ax * 0.8, 6.3, z + az * 0.8, Math.abs(ax) * 1.6 + 0.12, 0.12, Math.abs(az) * 1.6 + 0.12, 0x2a2a30);
  bulbBatch.box(x + ax * 1.5, 6.15, z + az * 1.5, 0.5, 0.15, 0.5, 0xffffff);
  cgFill(x - 0.3, z - 0.3, x + 0.3, z + 0.3, 1, 7);
}
function bench(x, z, ry) { pBatch.box(x, 0.45, z, 1.8, 0.1, 0.6, 0x8a5a2a, ry); pBatch.box(x, 0.22, z, 1.6, 0.45, 0.1, 0x333333, ry); }

for (let bx = 0; bx < 5; bx++) for (let by = 0; by < 5; by++) {
  const b = blocks[bx][by];
  const r = { x0: (bx * 10 + 3) * S, x1: Math.min(bx * 10 + 9, 45) * S, z0: (by * 10 + 3) * S, z1: (by * 10 + 9) * S };
  // street lamps on sidewalk ring
  const sx0 = (bx * 10 + 2) * S + 0.7, sx1 = Math.min(bx * 10 + 10, 46) * S - 0.7, sz0 = (by * 10 + 2) * S + 0.7, sz1 = (by * 10 + 10) * S - 0.7;
  for (let k = 0; k < 3; k++) {
    const fx = lerp(sx0 + 6, sx1 - 6, k / 2), fz = lerp(sz0 + 6, sz1 - 6, k / 2);
    lamp(fx, sz0, 0, -1); lamp(fx, sz1, 0, 1);
    if (bx < 4 || k < 2) { lamp(sx0, fz, -1, 0); } if (bx < 4) lamp(sx1, fz, 1, 0);
  }
  for (let k = 0; k < 2; k++) { const fx = lerp(sx0 + 12, sx1 - 12, k), fz = lerp(sz0 + 12, sz1 - 12, k); if (rnd() < 0.6) tree(fx + 3, sz0 + 0.3, 0.8); if (rnd() < 0.6) tree(fx - 3, sz1 - 0.3, 0.8); if (bx < 4 && rnd() < 0.5) tree(sx1 - 0.3, fz + 3, 0.8); }
  if (b.type == 'park') {
    const cx = (r.x0 + r.x1) / 2, cz = (r.z0 + r.z1) / 2;
    for (let i = 0; i < 22; i++) { const x = R(r.x0 + 2, r.x1 - 2), z = R(r.z0 + 2, r.z1 - 2); if (d2(x, z, cx, cz) > 7) tree(x, z, R(0.8, 1.3)); }
    // fountain
    pBatch.cyl(cx, 0.4, cz, 4, 4.2, 0.8, 20, 0x9a9a9a); bulbBatch.cyl(cx, 0.75, cz, 3.6, 3.6, 0.1, 20, 0x66bbff); pBatch.cyl(cx, 1.4, cz, 0.4, 0.6, 2, 8, 0xaaaaaa);
    cgFill(cx - 4, cz - 4, cx + 4, cz + 4, 1, 1);
    for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2; bench(cx + Math.cos(a) * 7, cz + Math.sin(a) * 7, -a + Math.PI / 2); }
  } else if (b.type == 'bld' || b.type == 'hosp' || b.type == 'garage') {
    const lots = [];
    const sp = b.type == 'bld' ? rnd() : 0;
    if (b.type != 'bld' || sp < 0.25 || r.x1 - r.x0 < 20) lots.push([r.x0, r.z0, r.x1, r.z1]);
    else if (sp < 0.5) { const m = r.x0 + (r.x1 - r.x0) * R(0.4, 0.6); lots.push([r.x0, r.z0, m, r.z1], [m, r.z0, r.x1, r.z1]); }
    else if (sp < 0.7) { const m = r.z0 + (r.z1 - r.z0) * R(0.4, 0.6); lots.push([r.x0, r.z0, r.x1, m], [r.x0, m, r.x1, r.z1]); }
    else { const mx = (r.x0 + r.x1) / 2, mz = (r.z0 + r.z1) / 2; lots.push([r.x0, r.z0, mx, mz], [mx, r.z0, r.x1, mz], [r.x0, mz, mx, r.z1], [mx, mz, r.x1, r.z1]); }
    for (const l of lots) {
      let h = b.type == 'hosp' ? 24 : b.type == 'garage' ? 9 : Math.round(lerp(10, 70, Math.pow(rnd(), 1.8)));
      const color = b.type == 'hosp' ? 0xf2f4f6 : b.type == 'garage' ? 0x8a8070 : pal[Math.floor(rnd() * pal.length)];
      building(l[0], l[1], l[2], l[3], h, color);
      if (b.type == 'bld') lotSigns(l[0], l[1], l[2], l[3], r);
      if (b.type == 'bld' && h > 30 && rnd() < 0.35) {
        const t = pick([['НЕОН-КОЛА', '#ff3020'], ['АЭРО-НЕОН', '#3fdcff'], ['ПЕЛЬМЕНИ «ДЕД»', '#ffd84f'], ['БАНК «РУБЛЬ»', '#7dff8a']]);
        const bbx = (l[0] + l[2]) / 2, bbz = l[1] + 3;
        pBatch.box(bbx - 4, h + 2, bbz, 0.3, 4, 0.3, 0x333333); pBatch.box(bbx + 4, h + 2, bbz, 0.3, 4, 0.3, 0x333333);
        addSign(t[0], t[1], bbx, h + 4.5, bbz - 0.2, Math.PI, 12, 3);
      }
    }
    if (b.type == 'hosp') {
      const cx = (r.x0 + r.x1) / 2;
      addSign('БОЛЬНИЦА', '#ff3030', cx, 8, r.z1 + 0.06, 0, 10, 2.2);
      const cross = canvasTex(128, 128, g => { g.fillStyle = '#fff'; g.fillRect(0, 0, 128, 128); g.fillStyle = '#e01818'; g.fillRect(44, 10, 40, 108); g.fillRect(10, 44, 108, 40); });
      const cm = new THREE.Mesh(new THREE.PlaneGeometry(5, 5), new THREE.MeshBasicMaterial({ map: cross })); cm.position.set(cx, 16, r.z1 + 0.07); scene.add(cm);
    }
    if (b.type == 'garage') {
      const cx = (r.x0 + r.x1) / 2;
      const gd = canvasTex(256, 128, g => { g.fillStyle = '#555'; g.fillRect(0, 0, 256, 128); g.fillStyle = '#444'; for (let i = 0; i < 128; i += 10) g.fillRect(0, i, 256, 4); g.fillStyle = '#d0a020'; for (let i = 0; i < 256; i += 32) { g.fillRect(i, 0, 16, 8); } });
      const gm = new THREE.Mesh(new THREE.PlaneGeometry(10, 5), new THREE.MeshLambertMaterial({ map: gd })); gm.position.set(cx, 2.5, r.z0 - 0.06); gm.rotation.y = Math.PI; scene.add(gm);
      addSign('ГАРАЖ ВИКТОРА', '#ffb02e', cx, 6.6, r.z0 - 0.07, Math.PI, 9, 1.8);
    }
  } else if (b.type == 'yard') {
    // fenced warehouse yard
    const fc = 0x6a6a6a, gate0 = (r.x0 + r.x1) / 2 - 5, gate1 = gate0 + 10;
    pBatch.box((r.x0 + gate0) / 2, 1.3, r.z0, gate0 - r.x0, 2.6, 0.15, fc); pBatch.box((gate1 + r.x1) / 2, 1.3, r.z0, r.x1 - gate1, 2.6, 0.15, fc);
    pBatch.box((r.x0 + r.x1) / 2, 1.3, r.z1, r.x1 - r.x0, 2.6, 0.15, fc); pBatch.box(r.x0, 1.3, (r.z0 + r.z1) / 2, 0.15, 2.6, r.z1 - r.z0, fc); pBatch.box(r.x1, 1.3, (r.z0 + r.z1) / 2, 0.15, 2.6, r.z1 - r.z0, fc);
    cgFill(r.x0 - 0.5, r.z0 - 0.5, gate0, r.z0 + 0.5, 1, 3); cgFill(gate1, r.z0 - 0.5, r.x1 + 0.5, r.z0 + 0.5, 1, 3);
    cgFill(r.x0 - 0.5, r.z1 - 0.5, r.x1 + 0.5, r.z1 + 0.5, 1, 3); cgFill(r.x0 - 0.5, r.z0, r.x0 + 0.5, r.z1, 1, 3); cgFill(r.x1 - 0.5, r.z0, r.x1 + 0.5, r.z1, 1, 3);
    // warehouse shed at back
    building(r.x0 + 4, r.z1 - 12, r.x1 - 4, r.z1 - 1, 10, 0x7a6a5a);
    addSign('СКЛАД №7', '#ffd84f', (r.x0 + r.x1) / 2, 7, r.z1 - 12.07, Math.PI, 8, 1.8);
    const cont = [[r.x0 + 4, r.z0 + 6, 0], [r.x0 + 4, r.z0 + 12, 0], [r.x1 - 10, r.z0 + 8, 0], [r.x0 + 14, r.z0 + 16, 1], [r.x1 - 7, r.z0 + 16, 1]];
    for (const [cx, cz, rot] of cont) {
      const col = pick([0xb03020, 0x2060a0, 0x2a8a4a, 0xd08a20]);
      if (rot) { pBatch.box(cx, 1.3, cz + 3, 2.4, 2.6, 6, col); cgFill(cx - 1.2, cz, cx + 1.2, cz + 6, 1, 3); }
      else { pBatch.box(cx + 3, 1.3, cz, 6, 2.6, 2.4, col); cgFill(cx, cz - 1.2, cx + 6, cz + 1.2, 1, 3); }
    }
    for (let i = 0; i < 6; i++) { const x = R(r.x0 + 3, r.x1 - 3), z = R(r.z0 + 20, r.z1 - 14); pBatch.box(x, 0.5, z, 1, 1, 1, 0x9a7040); cgFill(x - 0.5, z - 0.5, x + 0.5, z + 0.5, 1, 1); }
  }
}
// ---------------- CLUB ----------------
{
  const { x0, z0, x1, z1 } = CLUB, hh = 9, t = 0.8, dw0 = 93.5, dw1 = 98.5;
  const wallM = mat(0x2a0a38);
  const walls = new Batch();
  walls.box((x0 + x1) / 2, hh / 2, z0 + t / 2, x1 - x0, hh, t, 0x2a0a38);
  walls.box(x0 + t / 2, hh / 2, (z0 + z1) / 2, t, hh, z1 - z0, 0x2a0a38);
  walls.box(x1 - t / 2, hh / 2, (z0 + z1) / 2, t, hh, z1 - z0, 0x2a0a38);
  walls.box((x0 + dw0) / 2, hh / 2, z1 - t / 2, dw0 - x0, hh, t, 0x2a0a38);
  walls.box((dw1 + x1) / 2, hh / 2, z1 - t / 2, x1 - dw1, hh, t, 0x2a0a38);
  walls.box((dw0 + dw1) / 2, (hh + 3.2) / 2, z1 - t / 2, dw1 - dw0, hh - 3.2, t, 0x2a0a38);
  walls.box((x0 + x1) / 2, hh + 0.25, (z0 + z1) / 2, x1 - x0, 0.5, z1 - z0, 0x1a0624);
  walls.mesh(new THREE.MeshLambertMaterial({ vertexColors: true }));
  cgFill(x0, z0, x1, z0 + t, 1, hh); cgFill(x0, z0, x0 + t, z1, 1, hh); cgFill(x1 - t, z0, x1, z1, 1, hh);
  cgFill(x0, z1 - t, dw0, z1, 1, hh); cgFill(dw1, z1 - t, x1, z1, 1, hh); cgFill(dw0, z1 - t - 0.5, dw1, z1 + 0.5, 3, 0);
  // exterior neon
  const neonP = bmat(0xff3fd0), neonC = bmat(0x3fdcff);
  const nb = (x, y, z, sx, sy, sz, m) => { const o = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), m); o.position.set(x, y, z); scene.add(o); return o; };
  nb((x0 + x1) / 2, hh - 0.3, z1 + 0.05, x1 - x0, 0.25, 0.1, neonP); nb((x0 + x1) / 2, hh - 0.3, z0 - 0.05, x1 - x0, 0.25, 0.1, neonP);
  nb(x0 - 0.05, hh - 0.3, (z0 + z1) / 2, 0.1, 0.25, z1 - z0, neonP); nb(x1 + 0.05, hh - 0.3, (z0 + z1) / 2, 0.1, 0.25, z1 - z0, neonP);
  nb((x0 + x1) / 2, 0.6, z1 + 0.05, x1 - x0, 0.12, 0.1, neonC);
  nb(dw0 - 0.1, 1.6, z1 + 0.06, 0.15, 3.2, 0.1, neonC); nb(dw1 + 0.1, 1.6, z1 + 0.06, 0.15, 3.2, 0.1, neonC); nb(96, 3.3, z1 + 0.06, 5.3, 0.15, 0.1, neonC);
  const clubSign = canvasTex(1024, 256, g => { g.fillStyle = 'rgba(0,0,0,0)'; g.clearRect(0, 0, 1024, 256); g.font = 'italic 900 170px system-ui,Arial'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.shadowColor = '#ff3fd0'; g.shadowBlur = 40; g.fillStyle = '#ffd0f6'; g.fillText('НЕОН', 512, 130); g.shadowBlur = 10; g.fillStyle = '#ff7ae4'; g.fillText('НЕОН', 512, 130); });
  const cs = new THREE.Mesh(new THREE.PlaneGeometry(16, 4), new THREE.MeshBasicMaterial({ map: clubSign, transparent: true })); cs.position.set(96, 6.2, z1 + 0.1); scene.add(cs); signs.push(cs);
  const cs2 = cs.clone(); cs2.position.set(x1 + 0.1, 6.2, 96); cs2.rotation.y = Math.PI / 2; scene.add(cs2);
  const carpet = new THREE.Mesh(new THREE.PlaneGeometry(3.4, 5.5), mat(0xa0102a)); carpet.rotation.x = -Math.PI / 2; carpet.position.set(96, 0.02, z1 + 2.6); scene.add(carpet);
  for (const x of [93.6, 98.4]) for (const z of [115, 117, 119]) { pBatch.cyl(x, 0.5, z, 0.06, 0.08, 1, 6, 0xd4af37); pBatch.ico(x, 1.02, z, 0.09, 0xd4af37); }
  // interior
  const floorT = canvasTex(256, 256, g => { g.fillStyle = '#0e0614'; g.fillRect(0, 0, 256, 256); g.strokeStyle = '#3a1450'; g.lineWidth = 2; for (let i = 0; i <= 256; i += 32) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i, 256); g.stroke(); g.beginPath(); g.moveTo(0, i); g.lineTo(256, i); g.stroke(); } }, true);
  floorT.repeat.set(8, 8);
  const fl = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 - 1.6, z1 - z0 - 1.6), new THREE.MeshPhongMaterial({ map: floorT, shininess: 80 })); fl.rotation.x = -Math.PI / 2; fl.position.set(96, 0.03, 96); scene.add(fl);
  for (let i = 0; i < 4; i++) { const m = i % 2 ? neonC : neonP; nb(96, 2 + i * 1.6, z0 + 0.85, x1 - x0 - 2, 0.08, 0.05, m); nb(x1 - 0.85, 2 + i * 1.6, 96, 0.05, 0.08, z1 - z0 - 2, m); nb(x0 + 0.85, 2 + i * 1.6, 96, 0.05, 0.08, z1 - z0 - 2, m); }
  // stage
  const st = new THREE.Mesh(new THREE.CylinderGeometry(6, 6.2, 0.6, 32), new THREE.MeshPhongMaterial({ color: 0x1a0822, shininess: 100 })); st.position.set(96, 0.3, 90); scene.add(st);
  const ring = new THREE.Mesh(new THREE.TorusGeometry(6.1, 0.08, 6, 48), neonP); ring.rotation.x = Math.PI / 2; ring.position.set(96, 0.6, 90); scene.add(ring);
  for (let z = 84; z < 96; z++) for (let x = 90; x < 102; x++) if (d2(x + 0.5, z + 0.5, 96, 90) < 6.3) cgFill(x, z, x + 1, z + 1, 1, 1);
  const chrome = new THREE.MeshPhongMaterial({ color: 0xdddddd, shininess: 150, specular: 0xffffff });
  for (const p of CLUB_POLES()) { const pm = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 8.4, 8), chrome); pm.position.set(p.x, 4.8, p.z); scene.add(pm); }
  // bar
  const bar = new Batch();
  bar.box(81.5, 0.55, 96, 1, 1.1, 22, 0x3a1a0a); bar.box(81.5, 1.15, 96, 1.4, 0.1, 22.4, 0x6a3a1a);
  bar.box(79.3, 2.2, 96, 0.5, 0.08, 20, 0x5a2a10); bar.box(79.3, 3.1, 96, 0.5, 0.08, 20, 0x5a2a10);
  for (let i = 0; i < 9; i++) bar.box(83.2, 0.4, 87 + i * 2.2, 0.5, 0.8, 0.5, 0x222222);
  bar.box(96, 0.6, 79.8, 6, 1.2, 1.4, 0x111111); // DJ booth
  // sofas (VIP)
  for (const z of [83, 89, 101, 107]) { bar.box(112.3, 0.45, z, 1.2, 0.9, 4, 0x6a1a8a); bar.box(112.9, 1.0, z, 0.4, 1.2, 4, 0x6a1a8a); bar.box(110, 0.4, z, 1.4, 0.8, 1.6, 0x222222); }
  bar.mesh(new THREE.MeshLambertMaterial({ vertexColors: true }));
  cgFill(80.9, 84.8, 82.1, 107.2, 1, 1.2); cgFill(93, 79, 99, 80.6, 1, 1.2);
  for (const z of [83, 89, 101, 107]) { cgFill(111.6, z - 2, 113.3, z + 2, 1, 1); cgFill(109.3, z - 0.8, 110.7, z + 0.8, 1, 1); }
  const bottleB = new Batch(); for (let s = 0; s < 2; s++) for (let i = 0; i < 26; i++) bottleB.cyl(79.3, 2.5 + s * 0.9, 87 + i * 0.7, 0.07, 0.09, 0.5, 6, pick([0x3fdc6a, 0xd4af37, 0xff5a3f, 0x3fa0ff, 0xffffff, 0x8a3fff]));
  bottleB.mesh(new THREE.MeshBasicMaterial({ vertexColors: true }));
  const djp = new THREE.Mesh(new THREE.PlaneGeometry(5.6, 0.9), new THREE.MeshBasicMaterial({ map: signTex('DJ ЖЕКА', '#3fdcff') })); djp.position.set(96, 0.75, 80.55); scene.add(djp);
  const exS = new THREE.Mesh(new THREE.PlaneGeometry(4, 1), new THREE.MeshBasicMaterial({ map: signTex('ВЫХОД ⬇', '#2eff7a') })); exS.position.set(96, 4.2, z1 - 0.85); exS.rotation.y = Math.PI; scene.add(exS);
  for (let i = 0; i < 4; i++) { const ar = new THREE.Mesh(new THREE.ConeGeometry(0.5, 1, 3), bmat(0x2eff7a)); ar.rotation.x = Math.PI / 2; ar.scale.y = 0.15; ar.position.set(96, 0.06, 104 + i * 2.2); scene.add(ar); }
  const vipS = new THREE.Mesh(new THREE.PlaneGeometry(5, 1.2), new THREE.MeshBasicMaterial({ map: signTex('VIP', '#ffd84f') })); vipS.position.set(113.1, 4, 95); vipS.rotation.y = -Math.PI / 2; scene.add(vipS);
  const barS = new THREE.Mesh(new THREE.PlaneGeometry(6, 1.4), new THREE.MeshBasicMaterial({ map: signTex('БАР', '#ff3fd0') })); barS.position.set(78.9, 5, 96); barS.rotation.y = Math.PI / 2; scene.add(barS);
}
function CLUB_POLES() { return [{ x: 92.8, z: 90.5 }, { x: 96, z: 87.5 }, { x: 99.2, z: 90.5 }]; }
const discoBall = new THREE.Mesh(new THREE.IcosahedronGeometry(0.8, 1), new THREE.MeshPhongMaterial({ color: 0xffffff, shininess: 200, specular: 0xffffff, flatShading: true, emissive: 0x222222 }));
discoBall.position.set(96, 7.8, 96); scene.add(discoBall);
const clubLights = [0xff3fd0, 0x3fdcff, 0xb46bff].map((c, i) => { const l = new THREE.PointLight(c, 1.6, 26, 1.5); l.position.set(96, 7, 96); scene.add(l); return l; });
const beams = [];
for (let i = 0; i < 6; i++) {
  const g = new THREE.ConeGeometry(1.6, 9, 12, 1, true); g.translate(0, -4.5, 0);
  const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ color: [0xff3fd0, 0x3fdcff, 0xffd84f][i % 3], transparent: true, opacity: 0.13, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide }));
  m.position.set(84 + (i % 3) * 12, 8.8, i < 3 ? 84 : 108); scene.add(m); beams.push(m);
}
// ---------------- PIER & BEACH ----------------
{
  const pt = canvasTex(256, 64, g => { g.fillStyle = '#8b5a2b'; g.fillRect(0, 0, 256, 64); for (let i = 0; i < 256; i += 16) { g.fillStyle = 'rgba(0,0,0,.35)'; g.fillRect(i, 0, 2, 64); g.fillStyle = `rgba(255,220,160,${Math.random() * .15})`; g.fillRect(i + 2, 0, 14, 64); } }, true);
  pt.repeat.set(1, 1);
  const deck = new THREE.Mesh(new THREE.BoxGeometry(38, 0.3, 8), new THREE.MeshLambertMaterial({ map: pt })); deck.position.set(307, -0.1, 150); scene.add(deck);
  for (let x = 290; x <= 324; x += 4) for (const z of [146.3, 153.7]) { pBatch.cyl(x, -1, z, 0.18, 0.18, 2.6, 6, 0x5a3a1a); pBatch.box(x, 0.6, z, 0.12, 1.2, 0.12, 0x6a4520); }
  pBatch.box(307, 1.15, 146.15, 36, 0.1, 0.1, 0x6a4520); pBatch.box(307, 1.15, 153.85, 36, 0.1, 0.1, 0x6a4520);
  addSign('🎣 РЫБАЛКА', '#ffd84f', 290, 3, 145.8, Math.PI, 5, 1.25);
  pBatch.cyl(290, 1.5, 145.8, 0.1, 0.1, 3, 6, 0x5a3a1a);
  for (let i = 0; i < 9; i++) { const z = 20 + i * 32 + R(-4, 4); if (Math.abs(z - 150) < 10) continue; tree(281 + R(-2, 3), z, R(0.9, 1.2), true); }
  for (let i = 0; i < 6; i++) { const x = R(279, 286), z = R(170, 300); pBatch.cyl(x, 1.3, z, 0.04, 0.04, 2.6, 4, 0xdddddd); const g = new THREE.ConeGeometry(1.6, 0.6, 8); g.translate(x, 2.7, z); pBatch.add(g, pick([0xff4040, 0x40a0ff, 0xffd040])); pBatch.box(x + 1.2, 0.05, z, 1.8, 0.05, 0.9, pick([0xff8080, 0x80c0ff])); }
  // distant hills
  for (let i = 0; i < 20; i++) { const a = R(Math.PI * 0.55, Math.PI * 1.45), d = R(500, 700); const g = new THREE.ConeGeometry(R(60, 140), R(40, 120), 7); g.translate(WX / 2 + Math.cos(a) * d, 20, WZ / 2 + Math.sin(a) * d); pBatch.add(g, pick([0x2e4a2a, 0x3a5530, 0x2a3f2a])); }
  // bus stop at spawn
  pBatch.box(118, 2.4, 117.6, 4, 0.1, 1.6, 0x334455); pBatch.box(116.2, 1.2, 118.3, 0.1, 2.4, 0.1, 0x555555); pBatch.box(119.8, 1.2, 118.3, 0.1, 2.4, 0.1, 0x555555); pBatch.box(118, 1.2, 118.35, 3.6, 2.2, 0.05, 0x99bbdd);
  bench(118, 117.8, 0);
}
const bldMesh = bBatch.mesh(bldMat);
const propMesh = pBatch.mesh(new THREE.MeshLambertMaterial({ vertexColors: true }));
const bulbMat = new THREE.MeshBasicMaterial({ vertexColors: true, color: 0xffffff });
const bulbMesh = bulbBatch.mesh(bulbMat);

// =====================================================================
// AUDIO
// =====================================================================
let AC = null, noiseBuf = null, master = null, engine = null, clubLoop = null;
function initAudio() {
  if (AC) return;
  try {
    AC = new (window.AudioContext || window.webkitAudioContext)(); master = AC.createGain(); master.gain.value = 0.7; master.connect(AC.destination);
    noiseBuf = AC.createBuffer(1, AC.sampleRate, AC.sampleRate); const d = noiseBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    const o = AC.createOscillator(), f = AC.createBiquadFilter(), g = AC.createGain(); o.type = 'sawtooth'; f.type = 'lowpass'; f.frequency.value = 400; g.gain.value = 0; o.connect(f); f.connect(g); g.connect(master); o.start(); engine = { o, f, g };
  } catch (e) { AC = null; }
}
function noise(dur, freq, vol, delay = 0) { if (!AC) return; const s = AC.createBufferSource(); s.buffer = noiseBuf; const f = AC.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = freq; const g = AC.createGain(); const t = AC.currentTime + delay; g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur); s.connect(f); f.connect(g); g.connect(master); s.start(t, Math.random() * 0.5); s.stop(t + dur); }
function tone(fr, dur, type = 'sine', vol = 0.15, delay = 0) { if (!AC) return; const o = AC.createOscillator(), g = AC.createGain(); o.type = type; o.frequency.value = fr; const t = AC.currentTime + delay; g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur); o.connect(g); g.connect(master); o.start(t); o.stop(t + dur); }
const sfx = {
  shot: (v = 1) => { noise(0.18, 2800, 0.5 * v); tone(90, 0.1, 'square', 0.12 * v); },
  boom: (v = 1) => { noise(1.2, 400, 0.9 * v); tone(50, 0.8, 'sine', 0.6 * v); },
  coin: () => { tone(988, 0.08, 'square', 0.05); tone(1318, 0.14, 'square', 0.05, 0.07); },
  fish: () => [523, 659, 784, 1046].forEach((f, i) => tone(f, 0.18, 'triangle', 0.12, i * 0.09)),
  horn: () => { tone(330, 0.4, 'square', 0.08); tone(415, 0.4, 'square', 0.08); },
  hit: () => tone(110, 0.15, 'sawtooth', 0.15), splash: () => noise(0.5, 1500, 0.3), reload: () => { tone(800, 0.05, 'square', 0.05); tone(500, 0.05, 'square', 0.05, 0.25); },
  crash: () => { noise(0.4, 900, 0.5); tone(70, 0.3, 'square', 0.1); }, step: () => noise(0.05, 600, 0.04),
  win: () => [392, 523, 659, 784, 1046].forEach((f, i) => tone(f, 0.3, 'triangle', 0.12, i * 0.12)), fail: () => [400, 300, 200].forEach((f, i) => tone(f, 0.35, 'sawtooth', 0.08, i * 0.2)),
  siren: () => { tone(700, 0.25, 'square', 0.03); tone(950, 0.25, 'square', 0.03, 0.25); },
};
function setClubMusic(on, vol) {
  if (!AC) return;
  if (on && !clubLoop) {
    let step = 0; clubLoop = { vol: 1, id: 0 };
    clubLoop.id = setInterval(() => {
      const v = clubLoop.vol; if (v < 0.02) { step++; return; }
      if (step % 2 == 0) { tone(55, 0.25, 'sine', 0.55 * v); tone(110, 0.06, 'sine', 0.3 * v); }
      if (step % 2 == 1) noise(0.04, 9000, 0.06 * v); if (step % 8 == 4) noise(0.15, 2500, 0.15 * v);
      const bass = [55, 55, 65.4, 49][Math.floor(step / 8) % 4]; if (step % 4 == 2) tone(bass * 2, 0.2, 'sawtooth', 0.07 * v);
      if (step % 16 == 0) tone(bass * 8, 0.5, 'triangle', 0.04 * v);
      step++;
    }, 235);
  }
  if (clubLoop) clubLoop.vol = on ? vol : 0;
}

// =====================================================================
// PEOPLE
// =====================================================================
const PG = {
  leg: new THREE.BoxGeometry(0.2, 0.86, 0.2).translate(0, -0.43, 0),
  arm: new THREE.BoxGeometry(0.14, 0.7, 0.14).translate(0, -0.35, 0),
  torso: new THREE.BoxGeometry(0.3, 0.62, 0.5), head: new THREE.BoxGeometry(0.26, 0.29, 0.24),
  hair: new THREE.BoxGeometry(0.29, 0.1, 0.27), longhair: new THREE.BoxGeometry(0.08, 0.45, 0.27),
  dress: new THREE.CylinderGeometry(0.2, 0.42, 0.78, 10), shoe: new THREE.BoxGeometry(0.28, 0.1, 0.2),
  gun: new THREE.BoxGeometry(0.32, 0.1, 0.06), hat: new THREE.CylinderGeometry(0.22, 0.24, 0.12, 10), brim: new THREE.CylinderGeometry(0.34, 0.34, 0.03, 12),
  shadow: new THREE.CircleGeometry(0.45, 12).rotateX(-Math.PI / 2),
};
const shadowMat = new THREE.MeshBasicMaterial({ color: 0, transparent: true, opacity: 0.3, depthWrite: false });
const skins = [0xf1c9a5, 0xe0ac69, 0xc68642, 0x8d5524, 0xffdbac, 0xeac0a0];
const shirts = [0xe74c3c, 0x3498db, 0x2ecc71, 0xf1c40f, 0x9b59b6, 0x1abc9c, 0xe67e22, 0xecf0f1, 0x34495e, 0xff69b4, 0x222222, 0x8b0000];
const pantsC = [0x223355, 0x222222, 0x555555, 0x6b4f2a, 0x1a3a6a, 0x888866];
const hairs = [0x2c1b0e, 0x111111, 0xa0522d, 0xe6c35c, 0x777777, 0xb5651d];
const vcMat = new THREE.MeshLambertMaterial({ vertexColors: true });
function cgeo(geo, color, x = 0, y = 0, z = 0, sx = 1, sy = 1, sz = 1) {
  const g = geo.clone(); if (sx != 1 || sy != 1 || sz != 1) g.scale(sx, sy, sz); g.translate(x, y, z);
  const c = new THREE.Color(color), n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3)); return g;
}
const PB = { hand: new THREE.BoxGeometry(0.1, 0.1, 0.1), eye: new THREE.BoxGeometry(0.02, 0.04, 0.05), glasses: new THREE.BoxGeometry(0.03, 0.06, 0.24) };
function makePerson(o = {}) {
  const skin = o.skin ?? pick(skins), shirt = o.shirt ?? pick(shirts), pants = o.pants ?? pick(pantsC), hair = o.hair ?? pick(hairs), female = o.female ?? Math.random() < 0.45;
  const g = new THREE.Group(), body = new THREE.Group(); g.add(body);
  const dress = female && (o.dress ?? Math.random() < 0.5);
  const legC = dress ? skin : pants, sleeve = o.sleeve ?? shirt, as = female ? 0.85 : 1;
  const legGeo = mergeGeos([cgeo(PG.leg, legC), cgeo(PG.shoe, 0x1a1a1a, 0.04, -0.82, 0)]);
  const armGeo = mergeGeos([cgeo(PG.arm, sleeve, 0, 0, 0, as, 0.95, as), cgeo(PB.hand, skin, 0, -0.7, 0)]);
  const up = [cgeo(PG.torso, shirt, 0, 1.22, 0, female ? 0.95 : 1, 1, female ? 0.88 : 1), cgeo(PG.head, skin, 0, 1.69, 0), cgeo(PB.eye, 0x111111, 0.13, 1.72, -0.06), cgeo(PB.eye, 0x111111, 0.13, 1.72, 0.06)];
  if (dress && !o.dressMat) up.push(cgeo(PG.dress, shirt, 0, 0.82, 0, 1, 1, 1.1));
  if (o.hat) { up.push(cgeo(PG.hat, o.hat, 0, 1.9, 0), cgeo(PG.brim, o.hat, 0, 1.85, 0)); }
  else if (!o.bald) { up.push(cgeo(PG.hair, hair, -0.01, 1.86, 0)); if (female) up.push(cgeo(PG.longhair, hair, -0.15, 1.62, 0)); }
  if (o.glasses) up.push(cgeo(PB.glasses, 0x000000, 0.135, 1.72, 0));
  const upper = new THREE.Mesh(mergeGeos(up), vcMat); body.add(upper);
  if (dress && o.dressMat) { const dm = new THREE.Mesh(PG.dress, o.dressMat); dm.position.y = 0.82; dm.scale.z = 1.1; dm.userData.shared = 1; body.add(dm); }
  const mk = (geo, x, y, z) => { const m = new THREE.Mesh(geo, vcMat); m.position.set(x, y, z); body.add(m); return m; };
  const lL = mk(legGeo, 0, 0.92, -0.12), lR = mk(legGeo, 0, 0.92, 0.12), aL = mk(armGeo, 0, 1.5, -0.32), aR = mk(armGeo, 0, 1.5, 0.32);
  let gun = null; if (o.armed) { gun = new THREE.Mesh(PG.gun, mat(0x111111)); gun.position.set(0.12, -0.7, 0); gun.userData.shared = 1; aR.add(gun); }
  const sh = new THREE.Mesh(PG.shadow, shadowMat); sh.position.y = 0.02; sh.userData.shared = 1; g.add(sh);
  scene.add(g);
  return { g, body, lL, lR, aL, aR, gun, female };
}
function disposeObj(o) { o.traverse(m => { if (m.isMesh && !m.userData.shared && m.geometry) m.geometry.dispose(); }); }
function animPerson(p, dt) {
  const m = p.m;
  if (p.dead) {
    p.fall = Math.min(1, (p.fall || 0) + dt * 3.5);
    m.body.rotation.z = p.fall * Math.PI / 2 * (p.fallDir || 1); m.body.position.y = p.fall * 0.15;
    m.lL.rotation.z = m.lR.rotation.z = 0; m.aL.rotation.x = -0.8 * p.fall; m.aR.rotation.x = 0.8 * p.fall; return;
  }
  const sp = p.moving ? p.spd : 0; p.walk += sp * dt * 2.6;
  const amp = Math.min(0.9, sp * 0.22);
  m.lL.rotation.z = Math.sin(p.walk) * amp; m.lR.rotation.z = -Math.sin(p.walk) * amp;
  if (p.aim) { m.aR.rotation.z = Math.PI / 2; m.aR.rotation.x = 0; m.aL.rotation.z = Math.PI / 2.4; m.aL.rotation.x = 0.4; }
  else if (p.state == 'flee') { m.aL.rotation.z = -Math.sin(p.walk) * amp * 1.2 + 0.3; m.aR.rotation.z = Math.sin(p.walk) * amp * 1.2 + 0.3; m.aL.rotation.x = -0.5; m.aR.rotation.x = 0.5; }
  else if (p.state == 'dance') { const t = time * 6 + p.walk; m.aL.rotation.x = -2.5 - Math.sin(t) * 0.4; m.aR.rotation.x = 2.5 + Math.cos(t) * 0.4; m.body.position.y = Math.abs(Math.sin(t)) * 0.08; m.body.rotation.y = Math.sin(t * 0.5) * 0.4; m.lL.rotation.z = Math.sin(t) * 0.2; }
  else { m.aL.rotation.z = -Math.sin(p.walk) * amp * 0.8; m.aR.rotation.z = Math.sin(p.walk) * amp * 0.8; m.aL.rotation.x = -0.05; m.aR.rotation.x = 0.05; }
  if (p.state != 'dance') { m.body.position.y = 0; m.body.rotation.y = 0; }
}

// =====================================================================
// CARS
// =====================================================================
const CG_ = { wheel: new THREE.CylinderGeometry(0.38, 0.38, 0.28, 14).rotateX(Math.PI / 2), rim: new THREE.CylinderGeometry(0.22, 0.22, 0.3, 8).rotateX(Math.PI / 2), shadow: new THREE.PlaneGeometry(4.8, 2.3).rotateX(-Math.PI / 2) };
const glassMat = new THREE.MeshPhongMaterial({ color: 0x223040, transparent: true, opacity: 0.55, shininess: 120, specular: 0xffffff });
const headMat = new THREE.MeshBasicMaterial({ color: 0xfff6d0 }), tailMat = new THREE.MeshBasicMaterial({ color: 0xcc1010 });
const burnt = mat(0x1e1a18);
const carCols = [0xc62828, 0x1565c0, 0xf9a825, 0x2e7d32, 0xeeeeee, 0x212121, 0xef6c00, 0x6a1b9a, 0x00838f, 0x9e9e9e, 0x4e342e, 0xad1457];
const wheelGeo = mergeGeos([cgeo(CG_.wheel, 0x151515), cgeo(CG_.rim, 0xaaaaaa)]);
const gaugeT = canvasTex(128, 64, (c) => { c.fillStyle = '#050505'; c.fillRect(0, 0, 128, 64); c.strokeStyle = '#3fdcff'; c.lineWidth = 3; c.beginPath(); c.arc(36, 36, 24, Math.PI, 0); c.stroke(); c.beginPath(); c.arc(92, 36, 24, Math.PI, 0); c.stroke(); c.fillStyle = '#ff3fd0'; c.font = '10px Arial'; c.fillText('км/ч', 24, 56); c.fillText('об/м', 80, 56); });
const copTex = canvasTex(256, 64, c => { c.fillStyle = '#fff'; c.fillRect(0, 0, 256, 64); c.fillStyle = '#1133aa'; c.font = 'bold 44px Arial'; c.textAlign = 'center'; c.fillText('ПОЛИЦИЯ', 128, 48); });
const B = (sx, sy, sz) => new THREE.BoxGeometry(sx, sy, sz);
function makeCarMesh(col, type) {
  const g = new THREE.Group();
  const L = type == 'van' ? 4.8 : 4.4, Wd = 2.0, bH = type == 'sport' ? 0.5 : type == 'van' ? 1.25 : 0.68, yb = 0.32, cabH = type == 'sport' ? 0.5 : type == 'van' ? 0.55 : 0.62;
  const cabL = type == 'van' ? 1.6 : type == 'sport' ? 1.8 : 2.2, cabX = type == 'van' ? 1.2 : -0.2, cy = yb + bH;
  const paint = [], trim = [];
  const P = (geo, x, y, z) => { geo.translate(x, y, z); paint.push(geo); };
  const T = (geo, c, x, y, z) => trim.push(cgeo(geo, c, x, y, z));
  P(B(L, bH, Wd), 0, yb + bH / 2, 0);
  if (type == 'sport') { P(B(0.3, 0.06, Wd), -L / 2 + 0.2, yb + bH + 0.25, 0); P(B(0.08, 0.25, 0.08), -L / 2 + 0.2, yb + bH + 0.12, 0.7); P(B(0.08, 0.25, 0.08), -L / 2 + 0.2, yb + bH + 0.12, -0.7); }
  P(B(cabL + 0.1, 0.07, Wd * 0.92), cabX, cy + cabH + 0.03, 0);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) P(B(0.08, cabH, 0.08), cabX + sx * cabL / 2, cy + cabH / 2, sz * Wd * 0.44);
  if (type == 'cop') T(B(L * 0.5, bH * 0.5, Wd + 0.02), 0x111122, 0, yb + bH * 0.3, 0);
  T(B(0.2, 0.22, Wd + 0.04), 0x222222, L / 2, yb + 0.15, 0); T(B(0.2, 0.22, Wd + 0.04), 0x222222, -L / 2, yb + 0.15, 0);
  T(B(0.06, 0.16, 0.36), 0xcc1010, -L / 2 - 0.01, yb + bH - 0.18, -0.7); T(B(0.06, 0.16, 0.36), 0xcc1010, -L / 2 - 0.01, yb + bH - 0.18, 0.7);
  T(B(0.04, 0.2, 1.0), 0x333333, L / 2 + 0.02, yb + 0.35, 0);
  const dashX = cabX + cabL / 2 - 0.25;
  T(B(0.4, 0.22, Wd * 0.86), 0x1a1a1a, dashX, cy + 0.06, 0);
  for (const sz of [-0.45, 0.45]) { T(B(0.6, 0.15, 0.6), 0x2a2a2a, cabX - 0.3, cy - 0.05, sz); T(B(0.12, 0.7, 0.56), 0x2a2a2a, cabX - 0.65, cy + 0.3, sz); }
  const bodyM = mat(col);
  const paintM = new THREE.Mesh(mergeGeos(paint), bodyM); g.add(paintM);
  const trimM = new THREE.Mesh(mergeGeos(trim), vcMat); g.add(trimM);
  const glassG = B(cabL, cabH, Wd * 0.9); glassG.translate(cabX, cy + cabH / 2, 0); const glass = new THREE.Mesh(glassG, glassMat); g.add(glass);
  const hlG = mergeGeos([B(0.06, 0.16, 0.42).translate(L / 2 + 0.01, yb + bH - 0.18, -0.65), B(0.06, 0.16, 0.42).translate(L / 2 + 0.01, yb + bH - 0.18, 0.65)]);
  const hl = new THREE.Mesh(hlG, headMat); g.add(hl);
  // interior shown only for the player's car
  const inter = new THREE.Group(); inter.visible = false; g.add(inter);
  const sw = new THREE.Group(); sw.position.set(dashX - 0.32, cy + 0.2, -0.42); sw.rotation.z = 0.45; inter.add(sw);
  const swm = new THREE.Mesh(new THREE.TorusGeometry(0.19, 0.03, 6, 16), mat(0x111111)); swm.rotation.y = Math.PI / 2; sw.add(swm);
  sw.add(new THREE.Mesh(B(0.03, 0.05, 0.36), mat(0x111111)));
  const gauge = new THREE.Mesh(new THREE.PlaneGeometry(0.4, 0.2), new THREE.MeshBasicMaterial({ map: gaugeT })); gauge.position.set(dashX - 0.205, cy + 0.12, -0.42); gauge.rotation.y = -Math.PI / 2; inter.add(gauge);
  const drv = new THREE.Mesh(mergeGeos([cgeo(PG.head, pick(skins), 0, 0.62, 0), cgeo(PG.torso, pick(shirts), 0, 0.25, 0)]), vcMat); drv.position.set(cabX - 0.35, cy, -0.45); g.add(drv);
  const wheels = [];
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) { const w = new THREE.Mesh(wheelGeo, vcMat); w.userData.shared = 1; w.rotation.order = 'YXZ'; w.position.set(sx * L * 0.32, 0.38, sz * (Wd / 2 - 0.08)); g.add(w); wheels.push(w); }
  const sh = new THREE.Mesh(CG_.shadow, shadowMat); sh.userData.shared = 1; sh.position.y = 0.03; g.add(sh);
  let bar = null;
  if (type == 'cop') {
    const b1 = new THREE.Mesh(B(0.3, 0.16, 0.55), new THREE.MeshBasicMaterial({ color: 0xff0000 })); b1.position.set(cabX, cy + cabH + 0.15, -0.35); g.add(b1);
    const b2 = new THREE.Mesh(B(0.3, 0.16, 0.55), new THREE.MeshBasicMaterial({ color: 0x0044ff })); b2.position.set(cabX, cy + cabH + 0.15, 0.35); g.add(b2);
    bar = [b1, b2];
    for (const sz of [-1, 1]) { const pm = new THREE.Mesh(new THREE.PlaneGeometry(1.8, 0.45), new THREE.MeshBasicMaterial({ map: copTex })); pm.position.set(0, yb + bH * 0.62, sz * (Wd / 2 + 0.02)); if (sz < 0) pm.rotation.y = Math.PI; g.add(pm); }
  }
  scene.add(g);
  return { g, paintM, glass, hl, inter, bodyM, wheels, bar, sw, drv, eye: new THREE.Vector3(cabX - 0.35, cy + cabH * 0.78, -0.45) };
}

// =====================================================================
// GAME STATE
// =====================================================================
let time = 0, tod = 0.78, state = 'menu', paused = false;
const player = { x: 112, z: 118, y: 0, vy: 0, a: Math.PI, pitch: 0, hp: 100, money: 150, car: null, ammo: 12, reload: 0, dead: false, deadT: 0, rod: false, bob: 0, look: 0, lookT: 0, grounded: true };
let cars = [], peds = [], heat = 0, lastCrime = -99, drunk = 0, camMode = 0, kills = 0, fishCaught = 0, fishing = null, shotCd = 0, hurtFlash = 0;
const wanted = () => Math.ceil(heat - 0.001);
function crime(a) { heat = Math.min(5, heat + a); lastCrime = time; }

// ---------- cars
const DIRS = [[1, 0], [0, 1], [-1, 0], [0, -1]];
function validDirs(ix, iy) { const r = []; if (ix < 4) r.push(0); if (iy < 5) r.push(1); if (ix > 0) r.push(2); if (iy > 0) r.push(3); return r; }
function lanePt(ix, iy, d) {
  if (d == 0) return { x: (10 * ix + 1) * S, z: (10 * iy + 1.5) * S };
  if (d == 2) return { x: (10 * ix + 1) * S, z: (10 * iy + 0.5) * S };
  if (d == 1) return { x: (10 * ix + 0.5) * S, z: (10 * iy + 1) * S };
  return { x: (10 * ix + 1.5) * S, z: (10 * iy + 1) * S };
}
function newCar(x, z, a, driver, col, type) {
  type = type || (driver == 'cop' ? 'cop' : pick(['sedan', 'sedan', 'sedan', 'sport', 'van']));
  col = col ?? (type == 'cop' ? 0xf4f4f4 : pick(carCols));
  const m = makeCarMesh(col, type);
  const c = { m, x, z, a, v: 0, driver, type, col, hp: type == 'van' ? 130 : 100, wreck: false, wp: [], ix: 0, iy: 0, dir: 0, stuck: 0, rev: 0, shootCd: R(1, 2), smoke: 0, honk: 0, steer: 0, wheelRot: 0, fire: 0, sirenT: 0 };
  m.drv.visible = driver == 'ai' || driver == 'cop';
  cars.push(c); syncCar(c); return c;
}
function aiNext(c) {
  let ds = validDirs(c.ix, c.iy).filter(d => d != (c.dir + 2) % 4); if (!ds.length) ds = [(c.dir + 2) % 4];
  const nd = pick(ds), [dx, dy] = DIRS[nd];
  c.wp = [lanePt(c.ix, c.iy, nd)]; c.dir = nd; c.ix += dx; c.iy += dy; c.wp.push(lanePt(c.ix, c.iy, nd));
}
function spawnAICar(far) {
  for (let k = 0; k < 30; k++) {
    const ix = Math.floor(Math.random() * 5), iy = Math.floor(Math.random() * 6), d = pick(validDirs(ix, iy)), p = lanePt(ix, iy, d);
    if (far && d2(p.x, p.z, player.x, player.z) < 90) continue;
    if (cars.some(c => d2(c.x, c.z, p.x, p.z) < 12)) continue;
    const c = newCar(p.x, p.z, Math.atan2(DIRS[d][1], DIRS[d][0]), 'ai'); c.dir = d; c.ix = ix + DIRS[d][0]; c.iy = iy + DIRS[d][1]; c.wp = [lanePt(c.ix, c.iy, d)]; c.v = 6; return c;
  }
}
function spawnCop() {
  for (let k = 0; k < 40; k++) {
    const ix = Math.floor(Math.random() * 5), iy = Math.floor(Math.random() * 6), p = lanePt(ix, iy, 0), dd = d2(p.x, p.z, player.x, player.z);
    if (dd < 90 || dd > 220) continue;
    newCar(p.x, p.z, Math.atan2(player.z - p.z, player.x - p.x), 'cop'); return;
  }
}
function removeCar(c) { scene.remove(c.m.g); disposeObj(c.m.g); c.removed = true; }
function syncCar(c) {
  c.m.g.position.set(c.x, 0, c.z); c.m.g.rotation.y = -c.a;
  for (let i = 0; i < 4; i++) { const w = c.m.wheels[i]; w.rotation.z = -c.wheelRot; w.rotation.y = w.position.x > 0 ? -c.steer * 0.5 : 0; }
  c.m.sw.rotation.x = -c.steer * 1.4;
  if (c.m.bar) { const f = Math.floor(time * 8) % 2; c.m.bar[0].material.color.setHex(f ? 0xff0000 : 0x330000); c.m.bar[1].material.color.setHex(f ? 0x000a33 : 0x0055ff); }
}
function carHits(x, z, a) {
  const c = Math.cos(a), s = Math.sin(a);
  for (const [ox, oz] of [[2.2, 0.95], [2.2, -0.95], [-2.2, 0.95], [-2.2, -0.95], [0, 1], [0, -1], [2.3, 0], [-2.3, 0]]) {
    if (cg(x + c * ox - s * oz, z + s * ox + c * oz) != 0) return true;
  }
  return false;
}
function driveCar(c, thr, steer, dt, brake) {
  if (c.wreck) { thr = 0; steer = 0; }
  const max = c.driver == 'cop' ? 33 : c.driver == 'player' ? (c.type == 'sport' ? 46 : c.type == 'van' ? 30 : 38) : 11;
  const acc = c.type == 'sport' ? 15 : c.type == 'van' ? 8 : 11;
  if (thr > 0) c.v += thr * (c.v < 0 ? 22 : acc) * dt; else if (thr < 0) c.v += thr * (c.v > 0 ? 22 : 7) * dt;
  c.v = clamp(c.v, -9, max);
  c.v *= Math.pow(thr ? 0.995 : 0.97, dt * 60);
  if (brake) c.v *= Math.pow(0.94, dt * 60);
  if (Math.abs(c.v) < 0.05) c.v = 0;
  c.steer = lerp(c.steer, steer, Math.min(1, dt * 8));
  const grip = brake ? 2.8 : 1.9;
  c.a += c.steer * grip * dt * clamp(c.v / 7, -1, 1) * (1 - clamp(Math.abs(c.v) / 80, 0, 0.45));
  c.wheelRot += c.v * dt / 0.38;
  const nx = c.x + Math.cos(c.a) * c.v * dt, nz = c.z + Math.sin(c.a) * c.v * dt;
  if (carHits(nx, nz, c.a)) {
    if (Math.abs(c.v) > 8) { c.hp -= Math.abs(c.v) * 1.4; spark(nx + Math.cos(c.a) * 2, 0.8, nz + Math.sin(c.a) * 2, 8); if (c.driver == 'player' || d2(c.x, c.z, player.x, player.z) < 40) sfx.crash(); if (c.driver == 'player') shake = 0.4; }
    if (!carHits(nx, c.z, c.a)) { c.x = nx; c.v *= 0.7; } else if (!carHits(c.x, nz, c.a)) { c.z = nz; c.v *= 0.7; } else c.v *= -0.3;
  } else { c.x = nx; c.z = nz; }
}

// ---------- peds
function newPed(x, z, o = {}) {
  const m = makePerson(o);
  const p = { m, x, z, a: R(0, 7), spd: R(1.1, 1.6), state: o.state || 'walk', t: R(1, 4), dead: false, deadT: 0, hp: o.hp || 100, walk: R(0, 9), fx: 0, fz: 0, moving: true, gang: o.gang, cop: o.cop, story: o.story, aim: false, shootCd: R(1, 2), name: o.name, armed: o.armed, accuracy: o.accuracy || 0.3, keep: o.keep };
  peds.push(p); return p;
}
function spawnRandomPed(far) {
  for (let k = 0; k < 40; k++) {
    const x = Math.floor(Math.random() * W), y = Math.floor(Math.random() * H), t = tile(x, y);
    if (t != WALK && t != PARK && t != SAND) continue;
    const px = (x + Math.random()) * S, pz = (y + Math.random()) * S;
    if (cg(px, pz) != 0) continue;
    if (far && d2(px, pz, player.x, player.z) < 70) continue;
    return newPed(px, pz);
  }
}
function removePed(p) { scene.remove(p.m.g); disposeObj(p.m.g); p.removed = true; }

// ---------- FX pools
const dotTex = canvasTex(64, 64, g => { const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32); gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.5, 'rgba(255,255,255,.6)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 64, 64); });
const parts = [];
for (let i = 0; i < 160; i++) { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: dotTex, transparent: true, depthWrite: false })); s.visible = false; scene.add(s); parts.push({ s, life: 0 }); }
let partIdx = 0;
function part(x, y, z, vx, vy, vz, col, size, life, grow = 0, grav = 0, add = false) {
  const p = parts[partIdx++ % parts.length];
  p.s.visible = true; p.s.position.set(x, y, z); p.v = [vx, vy, vz]; p.life = p.max = life; p.size = size; p.grow = grow; p.grav = grav;
  p.s.material.color.setHex(col); p.s.material.blending = add ? THREE.AdditiveBlending : THREE.NormalBlending; p.s.scale.set(size, size, 1);
}
function spark(x, y, z, n) { for (let i = 0; i < n; i++) part(x, y, z, R(-4, 4), R(1, 5), R(-4, 4), 0xffdd88, 0.15, R(0.2, 0.4), 0, -12, true); }
function bloodFx(x, y, z, n = 12) { for (let i = 0; i < n; i++) part(x, y, z, R(-2.5, 2.5), R(0, 3), R(-2.5, 2.5), 0x880000, R(0.12, 0.25), R(0.4, 0.8), 0, -12); }
const decals = []; let decIdx = 0;
const decGeo = new THREE.CircleGeometry(1, 14).rotateX(-Math.PI / 2);
for (let i = 0; i < 70; i++) { const m = new THREE.Mesh(decGeo, new THREE.MeshBasicMaterial({ color: 0x5a0000, transparent: true, opacity: 0.85, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 })); m.visible = false; scene.add(m); decals.push(m); }
function decal(x, z, r, col, y = 0.03) { const m = decals[decIdx++ % decals.length]; m.visible = true; m.position.set(x, y, z); m.scale.set(r, 1, r * R(0.7, 1)); m.rotation.y = R(0, 7); m.material.color.setHex(col); }
const tracers = []; let trIdx = 0;
for (let i = 0; i < 20; i++) { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([0, 0, 0, 0, 0, 0], 3)); const l = new THREE.Line(g, new THREE.LineBasicMaterial({ color: 0xffeeaa, transparent: true })); l.visible = false; l.frustumCulled = false; scene.add(l); tracers.push({ l, life: 0 }); }
function tracer(a, b) { const t = tracers[trIdx++ % tracers.length]; const p = t.l.geometry.attributes.position; p.setXYZ(0, a.x, a.y, a.z); p.setXYZ(1, b.x, b.y, b.z); p.needsUpdate = true; t.l.visible = true; t.life = 0.08; }
const flashLight = new THREE.PointLight(0xffaa44, 0, 30, 2); scene.add(flashLight);
const cash = [];
const cashGeo = new THREE.BoxGeometry(0.5, 0.08, 0.28), cashMat = new THREE.MeshBasicMaterial({ color: 0x2ecc40 });
function dropCash(x, z, amt) { const m = new THREE.Mesh(cashGeo, cashMat); m.position.set(x, 0.3, z); scene.add(m); cash.push({ m, x, z, amt }); if (cash.length > 40) { scene.remove(cash[0].m); cash.shift(); } }

// ---------- first-person viewmodels
const gunVM = new THREE.Group();
{
  const gm = mat(0x1c1c1e), gm2 = mat(0x3a3a3e);
  const sl = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.06, 0.24), gm2); sl.position.set(0, 0.03, -0.1); gunVM.add(sl);
  const fr = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.04, 0.2), gm); fr.position.set(0, -0.01, -0.08); gunVM.add(fr);
  const gr = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.13, 0.06), gm); gr.position.set(0, -0.08, 0.0); gr.rotation.x = 0.25; gunVM.add(gr);
  const hand = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.09, 0.12), mat(0xf1c9a5)); hand.position.set(0, -0.09, 0.04); gunVM.add(hand);
  const sleeve = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.1, 0.4), mat(0x262a33)); sleeve.position.set(0.01, -0.12, 0.28); gunVM.add(sleeve);
}
const muzzle = new THREE.Sprite(new THREE.SpriteMaterial({ map: dotTex, color: 0xffcc55, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false }));
muzzle.position.set(0, 0.03, -0.25); muzzle.scale.set(0.25, 0.25, 1); muzzle.visible = false; gunVM.add(muzzle);
gunVM.scale.setScalar(0.75); gunVM.position.set(0.16, -0.16, -0.34); camera.add(gunVM);
const rodVM = new THREE.Group();
{ const r = new THREE.Mesh(new THREE.CylinderGeometry(0.01, 0.025, 2.2, 6), mat(0x5a3a1a)); r.rotation.x = -Math.PI / 2.6; r.position.set(0, 0.35, -0.9); rodVM.add(r); const reel = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.05, 10), mat(0x888888)); reel.rotation.z = Math.PI / 2; reel.position.set(0.04, -0.05, -0.15); rodVM.add(reel); const hand = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.09, 0.12), mat(0xf1c9a5)); hand.position.set(0, -0.08, -0.05); rodVM.add(hand); }
rodVM.position.set(0.25, -0.25, -0.3); rodVM.visible = false; camera.add(rodVM);
const bobber = new THREE.Mesh(new THREE.SphereGeometry(0.12, 8, 6), mat(0xff2222)); bobber.visible = false; scene.add(bobber);
const fishLineG = new THREE.BufferGeometry(); fishLineG.setAttribute('position', new THREE.Float32BufferAttribute([0, 0, 0, 0, 0, 0], 3));
const fishLine = new THREE.Line(fishLineG, new THREE.LineBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.6 })); fishLine.frustumCulled = false; fishLine.visible = false; scene.add(fishLine);

// mission marker
const marker = new THREE.Group();
{
  const beam = new THREE.Mesh(new THREE.CylinderGeometry(1.2, 1.2, 60, 16, 1, true), new THREE.MeshBasicMaterial({ color: 0xff3fd0, transparent: true, opacity: 0.18, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, fog: false }));
  beam.position.y = 30; marker.add(beam);
  const rg = new THREE.Mesh(new THREE.TorusGeometry(1.5, 0.08, 6, 24), new THREE.MeshBasicMaterial({ color: 0xff3fd0 })); rg.rotation.x = Math.PI / 2; rg.position.y = 0.1; marker.add(rg);
  const ar = new THREE.Mesh(new THREE.ConeGeometry(0.45, 0.9, 4), new THREE.MeshBasicMaterial({ color: 0xffd84f })); ar.rotation.x = Math.PI; ar.position.y = 3; marker.add(ar); marker.userData.ar = ar;
  marker.visible = false; scene.add(marker);
}

// =====================================================================
// STORY NPCS
// =====================================================================
const npc = {};
function storyNPC(key, x, z, a, o) { const p = newPed(x, z, Object.assign({ story: key, keep: true, state: 'idle' }, o)); p.a = a; p.hp = o.hp || 100; npc[key] = p; return p; }
function setupStatic() {
  storyNPC('viktor', 108.5, 84, Math.PI, { name: 'Виктор', shirt: 0xf4f4f4, pants: 0xf4f4f4, sleeve: 0xf4f4f4, hair: 0x111111, female: false, glasses: true, skin: 0xe0ac69 });
  storyNPC('bartender', 80, 96, 0, { name: 'Бармен', shirt: 0x111111, female: false });
  storyNPC('mihalych', 318, 148.2, 0, { name: 'Михалыч', shirt: 0x556b2f, pants: 0x333322, hat: 0x6b5a3a, female: false, hair: 0x999999 });
  storyNPC('bouncer', 100.3, 116, Math.PI / 2, { name: 'Охранник', shirt: 0x0a0a0a, pants: 0x0a0a0a, bald: true, female: false, glasses: true, skin: 0x8d5524 });
  for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2; const p = newPed(96 + Math.cos(a) * 8.5, 92 + Math.sin(a) * 8.5 + 2, { state: 'dance', keep: true }); p.a = Math.atan2(90 - p.z, 96 - p.x); p.club = true; }
  // fisherman bucket
  const bk = new Batch(); bk.cyl(319, 0.25, 147.5, 0.25, 0.2, 0.5, 8, 0x3a6aa0); bk.mesh(new THREE.MeshLambertMaterial({ vertexColors: true }));
}
// dancers (club stage)
const dancers = [];
function setupDancers() {
  const cols = [0xff3fd0, 0x3fdcff, 0xffd84f];
  CLUB_POLES().forEach((p, i) => {
    const dm = new THREE.MeshPhongMaterial({ color: cols[i], emissive: cols[i], emissiveIntensity: 0.35, shininess: 120, specular: 0xffffff });
    const m = makePerson({ female: true, dress: true, shirt: cols[i], dressMat: dm, hair: [0x1a0d05, 0xe6c35c, 0x8b2a10][i], skin: [0xf1c9a5, 0xe0ac69, 0xffdbac][i] });
    m.g.position.set(p.x, 0.6, p.z); dancers.push({ m, p, t: i * 2, spin: 0 });
  });
}
function animDancers(dt) {
  for (const d of dancers) {
    d.t += dt * (1 + d.spin * 2); if (d.spin > 0) d.spin -= dt;
    const ang = d.t * 0.7, r = 0.42;
    d.m.g.position.set(d.p.x + Math.cos(ang) * r, 0.6, d.p.z + Math.sin(ang) * r);
    d.m.g.rotation.y = -(ang + Math.PI / 2) + Math.PI / 2 + Math.sin(d.t * 2) * 0.4;
    const m = d.m;
    m.aL.rotation.x = -2.9; m.aL.rotation.z = Math.sin(d.t * 2) * 0.2;
    m.aR.rotation.x = 1.2 + Math.sin(d.t * 3) * 0.6; m.aR.rotation.z = Math.cos(d.t * 2.5) * 0.5;
    m.body.rotation.x = Math.sin(d.t * 4) * 0.08; m.body.position.y = Math.abs(Math.sin(d.t * 2)) * 0.12;
    m.lL.rotation.z = Math.sin(d.t * 2) * 0.35; m.lR.rotation.z = -0.2 + Math.cos(d.t * 2) * 0.15;
  }
}

// =====================================================================
// UI
// =====================================================================
const ui = { money: $('money'), hp: $('hpfill'), stars: $('stars'), ammo: $('ammo'), obj: $('obj'), speed: $('speed'), hint: $('hint'), toast: $('toast'), big: $('big'), dmg: $('dmg'), bite: $('bite'), cross: $('cross'), mini: $('mini').getContext('2d'), dlg: $('dlg') };
let toastT = 0, bigT = 0;
function toast(t, d = 3) { ui.toast.textContent = t; ui.toast.classList.remove('hide'); toastT = d; }
function big(t, sub, col = '#ffd84f', d = 3.5) { ui.big.innerHTML = t + (sub ? `<small>${sub}</small>` : ''); ui.big.style.color = col; ui.big.classList.remove('hide'); bigT = d; }
const miniBg = document.createElement('canvas'); miniBg.width = W * 3; miniBg.height = H * 3;
{
  const m = miniBg.getContext('2d'), cols = { [ROAD]: '#3a3a40', [WALK]: '#77777d', [BLD]: '#55556a', [WATER]: '#1e5a8a', [SAND]: '#c9b07a', [PIER]: '#8b5a2b', [PARK]: '#3c7f3e', [YARD]: '#4a4a4a' };
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { m.fillStyle = cols[tile(x, y)]; m.fillRect(x * 3, y * 3, 3, 3); }
  m.fillStyle = '#ff3fd0'; m.fillRect(13 * 3, 13 * 3, 18, 18); m.fillStyle = '#e33'; m.fillRect(33 * 3, 33 * 3, 18, 18); m.fillStyle = '#b08a20'; m.fillRect(3 * 3, 43 * 3, 18, 18);
  m.fillStyle = '#8b5a2b'; m.fillRect(48 * 3, 24 * 3, 18, 6);
}
function drawMini() {
  const c = ui.mini, sz = 170, view = 160; // meters shown
  c.save(); c.clearRect(0, 0, 170, 160); c.fillStyle = '#111'; c.fillRect(0, 0, 170, 160);
  c.translate(85, 80); const k = sz / view; const sc = k * S / 3;
  c.scale(sc, sc); c.translate(-player.x / S * 3, -player.z / S * 3);
  c.drawImage(miniBg, 0, 0);
  c.restore();
  const blip = (x, z, col, r = 3) => { let dx = (x - player.x) * k, dz = (z - player.z) * k; const edge = Math.max(Math.abs(dx) / 80, Math.abs(dz) / 75); if (edge > 1) { dx /= edge; dz /= edge; } c.fillStyle = col; c.beginPath(); c.arc(85 + dx, 80 + dz, r, 0, 7); c.fill(); };
  for (const car of cars) if (car.driver == 'cop') blip(car.x, car.z, Math.floor(time * 6) % 2 ? '#f22' : '#26f', 3);
  for (const p of peds) if (p.gang && !p.dead) blip(p.x, p.z, '#3f3', 3);
  if (story.marker) { blip(story.marker.x, story.marker.z, '#ffd84f', 5); }
  blip(CLUB.door.x, CLUB.door.z, '#ff3fd0', 3); blip(PIER_END.x - 30, PIER_END.z, '#c9a060', 3); blip(HOSPITAL.x, HOSPITAL.z, '#f44', 3);
  c.save(); c.translate(85, 80); c.rotate(player.a + Math.PI / 2); c.fillStyle = '#fff'; c.beginPath(); c.moveTo(0, -7); c.lineTo(5, 5); c.lineTo(0, 2); c.lineTo(-5, 5); c.closePath(); c.fill(); c.restore();
}
// dialog
let dlgQ = [], dlgCb = null;
function dialog(lines, cb) { dlgQ = lines.slice(); dlgCb = cb; nextLine(); }
function nextLine() {
  if (!dlgQ.length) { ui.dlg.classList.add('hide'); const cb = dlgCb; dlgCb = null; if (cb) cb(); return; }
  const [who, txt] = dlgQ.shift(); ui.dlg.querySelector('.who').textContent = who; ui.dlg.querySelector('.txt').textContent = txt; ui.dlg.classList.remove('hide');
}
const inDialog = () => !ui.dlg.classList.contains('hide');
ui.dlg.addEventListener('click', e => { e.stopPropagation(); nextLine(); });

// =====================================================================
// STORY / MISSIONS
// =====================================================================
const story = { m: 0, s: 0, marker: null, obj: '', count: 0, targets: [], car: null, done: false, timer: 0 };
function setObj(text, mk) { story.obj = text; story.marker = mk || null; }
function save() { try { localStorage.setItem('nc3d', JSON.stringify({ m: story.m, money: player.money, rod: player.rod, fish: fishCaught, kills })); } catch (e) { } }
function load() { try { return JSON.parse(localStorage.getItem('nc3d') || 'null'); } catch (e) { return null; } }
const MISSIONS = [
  { title: 'Новый город', start() {
      dialog([['Макс', 'Неон-Сити... Лёха писал, что здесь можно подняться. А потом пропал. Месяц ни звонка.'], ['Макс', 'Последнее, что он сказал: «Работаю в клубе «Неон» у Виктора». Значит, начну оттуда.'], ['Подсказка', 'Розовый маркер — цель задания. Он виден и на мини-карте (жёлтая точка). Клуб прямо за остановкой.']]);
      setObj('Найди Виктора в клубе «Неон»', { x: npc.viktor.x - 1.5, z: npc.viktor.z });
    }, update() {
      if (d2(player.x, player.z, npc.viktor.x, npc.viktor.z) < 3 && !player.car) {
        dialog([['Виктор', 'Новое лицо... Ты брат Лёхи? Похож. Такой же упрямый взгляд.'], ['Макс', 'Где он?'], ['Виктор', 'Хотел бы я знать. Твой брат исчез и оставил мне долг — пять штук.'], ['Виктор', 'Отработаешь — помогу найти. Для начала: на пляже стоит красный спорткар «Призрак». Его хозяин мне задолжал.'], ['Виктор', 'Пригони тачку в мой гараж на юго-западе. Аккуратно, без царапин.']], () => complete());
        return 'wait';
      }
    } },
  { title: 'Призрак', start() {
      story.car = newCar(282, 196, -Math.PI / 2, null, 0xd01010, 'sport'); story.car.mission = true;
      setObj('Угони красный спорткар «Призрак» на пляже', { x: 282, z: 196 });
    }, update() {
      const c = story.car;
      if (c.wreck) { fail('«Призрак» уничтожен!'); return; }
      if (player.car === c) {
        if (story.s == 0) { story.s = 1; toast('Отлично, теперь в гараж Виктора!'); }
        setObj('Пригони «Призрак» в гараж Виктора', GARAGE);
        if (d2(c.x, c.z, GARAGE.x, GARAGE.z) < 6 && Math.abs(c.v) < 4) { exitCar(); c.mission = false; c.locked = true; player.money += 500; complete('+$500'); phoneLater([['📱 Виктор', 'Неплохо водишь. «Призрак» в целости — уважаю.'], ['📱 Виктор', 'Следующее дело простое. Мой шеф-повар хочет свежей рыбы к ужину. Сходи на пирс к старику Михалычу — он даст удочку.']]); }
      } else if (story.s == 1) setObj('Вернись в «Призрак»', { x: c.x, z: c.z });
    } },
  { title: 'Рыбный день', start() { setObj('Поговори с Михалычем на пирсе', { x: npc.mihalych.x - 1.5, z: npc.mihalych.z + 1 }); story.s = 0; story.count = 0; },
    update() {
      if (story.s == 0 && d2(player.x, player.z, npc.mihalych.x, npc.mihalych.z) < 3 && !player.car) {
        dialog([['Михалыч', 'О, молодой! От Виктора? Рыбки ему надо... Держи удочку, у меня запасная.'], ['Михалыч', 'Встань у края пирса лицом к воде, жми F — закинешь. Как поплавок дёрнется и загорится «!» — жми F снова, да быстро!'], ['Макс', 'Понял, отец.']], () => { player.rod = true; story.s = 1; story.count = fishCaught; });
        return 'wait';
      }
      if (story.s == 1) { const n = fishCaught - story.count; setObj(`Налови рыбы для Виктора (${Math.min(3, n)}/3)`, PIER_END); if (n >= 3) { story.s = 2; toast('Хватит! Отнеси улов Михалычу'); } }
      if (story.s == 2) {
        setObj('Вернись к Михалычу', { x: npc.mihalych.x - 1.5, z: npc.mihalych.z + 1 });
        if (d2(player.x, player.z, npc.mihalych.x, npc.mihalych.z) < 3 && !player.car) {
          dialog([['Михалыч', 'Ай, хороша рыба! Слушай, сынок... ты ведь брат Алексея?'], ['Макс', 'Ты знал Лёху?!'], ['Михалыч', 'Рыбачили тут вместе. Месяц назад видел — его в зелёный фургон затолкали. Банда «Зелёных», из центрального парка.'], ['Михалыч', 'Только осторожно — у них стволы. И Виктору не говори, что от меня узнал.']], () => { player.money += 200; complete('+$200 за улов'); });
          return 'wait';
        }
      }
    } },
  { title: 'Зелёные', start() {
      story.targets = [];
      for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2; const p = newPed(PARK_C.x + Math.cos(a) * 11, PARK_C.z + Math.sin(a) * 11, { gang: true, armed: true, shirt: 0x1f9a3a, pants: 0x222222, female: false, keep: true, state: 'guard', hp: 120, accuracy: 0.22 }); story.targets.push(p); }
      setObj('Разберись с бандой «Зелёных» в центральном парке', PARK_C);
      dialog([['Макс', 'Центральный парк. Значит, «Зелёные»... Ну держитесь.'], ['Подсказка', 'ЛКМ — стрелять, R — перезарядка. Прячься за деревьями и машинами. Можно и сбить на машине.']]);
    }, update() {
      const left = story.targets.filter(p => !p.dead).length;
      setObj(`Устрани бойцов «Зелёных» (${6 - left}/6)`, left ? PARK_C : null);
      if (!left) {
        dialog([['Макс', 'У главаря записка... «Груз 200 — на склад №7. В.»'], ['Макс', '«В.» — Виктор?! Склад №7 на южной окраине...'], ['Макс', 'Чёрт, сирены! Копы уже здесь — нужно оторваться.']], () => complete());
        return 'wait';
      }
    } },
  { title: 'Хвост', start() { heat = Math.max(heat, 3); lastCrime = time; setObj('Оторвись от полиции'); },
    update() {
      setObj(wanted() ? 'Оторвись от полиции (уходи подальше от копов)' : 'Оторвись от полиции');
      if (heat <= 0) { complete(); phoneLater([['📱 Неизвестный', 'Ищешь брата, Макс? Он у меня. Живой... пока.'], ['📱 Виктор', 'Приезжай на склад №7. Один. Поговорим о долгах семьи Северовых.'], ['Макс', 'Значит, всё-таки Виктор. Еду, гнида.']]); }
    } },
  { title: 'Склад №7', start() {
      story.targets = [];
      const spots = [[204, 268], [228, 268], [210, 278], [222, 280], [216, 264], [205, 284], [227, 284]];
      for (const [x, z] of spots) story.targets.push(newPed(x, z, { gang: true, armed: true, shirt: 0x222222, pants: 0x111111, female: false, keep: true, state: 'guard', hp: 120, accuracy: 0.26 }));
      const v = npc.viktor; v.m.g.visible = false; v.dead = true; v.removedStory = true;
      const boss = newPed(216, 280, { gang: true, armed: true, shirt: 0xf4f4f4, pants: 0xf4f4f4, sleeve: 0xf4f4f4, hair: 0x111111, female: false, glasses: true, skin: 0xe0ac69, keep: true, state: 'guard', hp: 400, accuracy: 0.32, name: 'Виктор' });
      boss.boss = true; story.targets.push(boss);
      story.lexa = newPed(216, 283.5, { story: 'lexa', keep: true, state: 'idle', shirt: 0x3a4a6a, female: false, hair: 0x2c1b0e, name: 'Лёха' }); story.lexa.a = -Math.PI / 2;
      setObj('Приезжай на склад №7 на южной окраине', { x: 216, z: 258 }); story.s = 0;
    }, update() {
      const left = story.targets.filter(p => !p.dead).length;
      if (story.s == 0 && d2(player.x, player.z, 216, 262) < 25) { story.s = 1; dialog([['Виктор', 'Пришёл всё-таки! Твой брат слишком много знал о моих делах.'], ['Виктор', 'Теперь вас будет двое. Парни — валите его!']]); }
      if (story.s <= 1) { if (story.s == 1) setObj(`Убей Виктора и его охрану (${8 - left}/8)`, left ? YARD_C : null); }
      if (left == 0 && story.s < 2) { story.s = 2; toast('Виктор мёртв. Освободи Лёху!'); }
      if (story.s == 2) {
        setObj('Освободи Лёху', { x: story.lexa.x, z: story.lexa.z - 1.5 });
        if (story.lexa.dead) { fail('Лёха погиб...'); return; }
        if (d2(player.x, player.z, story.lexa.x, story.lexa.z) < 3 && !player.car) {
          dialog([['Лёха', 'Макс?! Братишка... я думал, мне конец.'], ['Макс', 'Держись, развяжу. Виктора больше нет.'], ['Лёха', 'Он возил через клуб контрабанду, я хотел сдать его. А теперь... клуб «Неон» остался без хозяина.'], ['Макс', 'Похоже, у этого города новый хозяин. Пойдём, брат.']], () => { complete('Клуб «Неон» теперь твой: +$5000'); player.money += 5000; story.done = true; story.lexa.state = 'walk'; story.lexa.keep = false; setTimeout(() => big('КОНЕЦ', 'Сюжет пройден! Свободная игра: город твой.', '#ff7ae4', 6), 3800); });
          return 'wait';
        }
      }
    } },
];
function phoneLater(lines) { story.phone = { lines, t: 3 }; }
function startMission(i) { story.m = i; story.s = 0; story.wait = false; if (i >= MISSIONS.length) { setObj('Свободная игра: клуб, рыбалка, гонки и хаос'); story.marker = null; return; } big(MISSIONS[i].title, `Миссия ${i + 1} из ${MISSIONS.length}`, '#ff7ae4'); MISSIONS[i].start(); }
function complete(sub) { sfx.win(); big('МИССИЯ ПРОЙДЕНА', sub || '', '#ffd84f'); story.marker = null; story.obj = ''; story.wait = false; story.m++; save(); story.next = 4.5; }
function fail(why) { sfx.fail(); big('МИССИЯ ПРОВАЛЕНА', why, '#ff4444'); story.marker = null; story.failT = 4; cleanupMission(); }
function cleanupMission() {
  if (story.car && !story.car.removed) { if (player.car === story.car) exitCar(); }
  for (const p of story.targets || []) if (!p.removed) { removePed(p); }
  story.targets = [];
  if (story.lexa && !story.lexa.removed) { removePed(story.lexa); story.lexa = null; }
  if (npc.viktor && npc.viktor.removedStory) { npc.viktor.dead = false; npc.viktor.removedStory = false; npc.viktor.m.g.visible = true; npc.viktor.fall = 0; npc.viktor.hp = 100; npc.viktor.x = 108.5; npc.viktor.z = 84; }
}
function storyUpdate(dt) {
  if (story.phone) { story.phone.t -= dt; if (story.phone.t <= 0 && !inDialog()) { const l = story.phone.lines; story.phone = null; tone(1200, 0.15, 'sine', 0.1); tone(1200, 0.15, 'sine', 0.1, 0.3); dialog(l); } }
  if (story.next) { story.next -= dt; if (story.next <= 0) { story.next = 0; if (!story.phone && !inDialog()) startMission(story.m); else story.next = 0.5; } return; }
  if (story.failT) { story.failT -= dt; if (story.failT <= 0) { story.failT = 0; startMission(story.m); } return; }
  if (story.m < MISSIONS.length && !inDialog()) MISSIONS[story.m].update(dt);
}

// =====================================================================
// INPUT
// =====================================================================
const keys = {};
let mouseDown = false, locked = false, joy = { x: 0, y: 0, on: false }, tFire = false, tJump = false;
addEventListener('keydown', e => {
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
  if (!locked && !isTouch && cvs.requestPointerLock) { try { const r = cvs.requestPointerLock(); if (r && r.catch) r.catch(() => { }); } catch (err) { } }
  if (e.button == 0) mouseDown = true;
});
addEventListener('mouseup', () => mouseDown = false);
addEventListener('mousemove', e => {
  if (state != 'play') return;
  if (locked || (e.buttons & 2)) look(e.movementX, e.movementY, 0.0024);
});
cvs.addEventListener('contextmenu', e => e.preventDefault());
document.addEventListener('pointerlockchange', () => { const was = locked; locked = document.pointerLockElement === cvs; if (was && !locked && state == 'play') pauseGame(); });
function look(dx, dy, s) {
  if (player.car && camMode == 0) { player.look = clamp(player.look + dx * s, -2.2, 2.2); player.lookT = 1.5; }
  else player.a += dx * s;
  player.pitch = clamp(player.pitch - dy * s, -1.4, 1.4);
}
function onPress(code) {
  if (inDialog()) { if (code == 'KeyE' || code == 'Enter' || code == 'Space') nextLine(); return; }
  if (player.dead) return;
  if (code == 'Escape' || code == 'KeyP') pauseGame();
  if (code == 'KeyE') interact();
  if (code == 'KeyF') fishPress();
  if (code == 'KeyR') reload();
  if (code == 'KeyV') { camMode = 1 - camMode; player.look = 0; }
  if (code == 'KeyH' && player.car) { sfx.horn(); panic(player.x, player.z, 25); }
}
if (isTouch) {
  $('touch').style.display = 'block';
  const jEl = $('joy'), knob = $('knob'); let jid = null, lid = null, lx = 0, ly = 0;
  const jm = t => { const r = jEl.getBoundingClientRect(), c = toApp(r.left + r.width / 2, r.top + r.height / 2), q = toApp(t.clientX, t.clientY); let dx = q.x - c.x, dy = q.y - c.y; const m = Math.hypot(dx, dy); if (m > 50) { dx *= 50 / m; dy *= 50 / m; } joy.x = dx / 50; joy.y = dy / 50; const k0 = (jEl.offsetWidth - 50) / 2; knob.style.left = (k0 + dx) + 'px'; knob.style.top = (k0 + dy) + 'px'; };
  jEl.addEventListener('touchstart', e => { e.preventDefault(); const t = e.changedTouches[0]; jid = t.identifier; joy.on = true; jm(t); }, { passive: false });
  $('look').addEventListener('touchstart', e => { e.preventDefault(); if (inDialog()) { nextLine(); return; } const t = e.changedTouches[0]; lid = t.identifier; const q = toApp(t.clientX, t.clientY); lx = q.x; ly = q.y; }, { passive: false });
  addEventListener('touchmove', e => { for (const t of e.changedTouches) { if (t.identifier === jid) jm(t); if (t.identifier === lid) { const q = toApp(t.clientX, t.clientY); look(q.x - lx, q.y - ly, 0.006); lx = q.x; ly = q.y; } } }, { passive: false });
  addEventListener('touchend', e => { for (const t of e.changedTouches) { if (t.identifier === jid) { jid = null; joy.on = false; joy.x = joy.y = 0; knob.style.left = ''; knob.style.top = ''; } if (t.identifier === lid) lid = null; } });
  const bind = (id, fn, up) => { const el = $(id); el.addEventListener('touchstart', e => { e.preventDefault(); e.stopPropagation(); el.classList.add('on'); fn(); }, { passive: false }); el.addEventListener('touchend', e => { e.preventDefault(); el.classList.remove('on'); if (up) up(); }, { passive: false }); };
  bind('tE', () => onPress('KeyE')); bind('tF', () => onPress('KeyF')); bind('tR', () => onPress('KeyR')); bind('tV', () => onPress('KeyV')); bind('tP', () => pauseGame());
  bind('tJ', () => { tJump = true; }, () => { tJump = false; }); bind('tFire', () => { if (inDialog()) nextLine(); tFire = true; }, () => tFire = false);
}
function pauseGame() { if (state != 'play') return; state = 'pause'; $('pause').classList.remove('hide'); $('pstat').innerHTML = `Миссия: ${story.m < MISSIONS.length ? MISSIONS[story.m].title : 'сюжет пройден'}<br>Деньги: $${player.money} · Убийств: ${kills} · Рыб поймано: ${fishCaught}`; if (document.exitPointerLock) document.exitPointerLock(); setClubMusic(false, 0); }
$('bResume').addEventListener('click', () => { $('pause').classList.add('hide'); state = 'play'; if (!isTouch && cvs.requestPointerLock) { try { const r = cvs.requestPointerLock(); if (r && r.catch) r.catch(() => { }); } catch (e) { } } });

// =====================================================================
// ACTIONS
// =====================================================================
function panic(x, z, r) { for (const p of peds) if (!p.dead && !p.gang && !p.keep && d2(p.x, p.z, x, z) < r) { p.state = 'flee'; p.t = R(4, 8); p.fx = x; p.fz = z; p.spd = R(4, 5.5); } for (const p of peds) if (p.club && !p.dead && d2(p.x, p.z, x, z) < r) { p.state = 'flee'; p.t = R(4, 8); p.fx = x; p.fz = z; p.spd = R(4, 5); } }
function killPed(p, byPlayer, dirA) {
  if (p.dead) return; p.dead = true; p.deadT = 0; p.fallDir = 1; p.hp = 0;
  if (dirA !== undefined) p.a = dirA + Math.PI;
  bloodFx(p.x, 1.1, p.z, 16); decal(p.x + R(-0.5, 0.5), p.z + R(-0.5, 0.5), R(0.8, 1.4), 0x5a0000);
  if (!p.story && !p.gang && Math.random() < 0.8) dropCash(p.x + R(-1, 1), p.z + R(-1, 1), Math.floor(R(5, 80)));
  if (p.gang) dropCash(p.x, p.z, Math.floor(R(40, 150)));
  if (byPlayer) { kills++; if (!p.gang) crime(p.cop ? 1.5 : 1); else crime(0.3); }
  panic(p.x, p.z, 35);
  if (p.story == 'mihalych' || p.story == 'viktor' || p.story == 'bartender' || p.story == 'bouncer') { setTimeout(() => { if (p.removed) return; p.dead = false; p.fall = 0; p.hp = 100; p.m.body.rotation.z = 0; p.m.body.position.y = 0; }, 30000); }
}
function damagePed(p, dmg, byPlayer, dirA) { if (p.dead) return; p.hp -= dmg; bloodFx(p.x, 1.2, p.z, 6); if (p.hp <= 0) killPed(p, byPlayer, dirA); else { if (p.gang) { p.state = 'guard'; p.alert = 1; } else if (!p.keep) { p.state = 'flee'; p.t = 6; p.fx = player.x; p.fz = player.z; p.spd = 5; } if (byPlayer && !p.gang) crime(0.3); } }
function explode(x, z, byPlayer) {
  sfx.boom(Math.max(0.2, 1 - d2(x, z, player.x, player.z) / 120)); decal(x, z, 3.5, 0x111111, 0.035);
  for (let i = 0; i < 40; i++) part(x + R(-1, 1), R(0.5, 2), z + R(-1, 1), R(-6, 6), R(2, 10), R(-6, 6), pick([0xffee55, 0xff8822, 0xff4411]), R(1, 2.5), R(0.4, 1), 2, -4, true);
  for (let i = 0; i < 25; i++) part(x + R(-1, 1), R(1, 3), z + R(-1, 1), R(-2, 2), R(2, 5), R(-2, 2), 0x333333, R(1.5, 3), R(1.2, 2.5), 2.5, 0);
  flashLight.position.set(x, 3, z); flashLight.intensity = 6;
  for (const p of peds) if (!p.dead && d2(p.x, p.z, x, z) < 7) killPed(p, byPlayer);
  for (const c of cars) if (!c.wreck && d2(c.x, c.z, x, z) < 8 && d2(c.x, c.z, x, z) > 0.1) { c.hp -= 60; c.v *= 0.3; }
  const pd = d2(player.x, player.z, x, z); if (pd < 9 && !player.dead) { hurt(player.car ? 20 : 55 * (1 - pd / 10)); }
  if (pd < 30) shake = 0.8 * (1 - pd / 30);
  panic(x, z, 60);
}
function destroyCar(c, byPlayer) {
  if (c.wreck) return; c.wreck = true; c.hp = 0; c.v *= 0.2;
  c.m.paintM.material = burnt; c.m.glass.material = burnt; c.m.hl.material = burnt; c.m.drv.visible = false;
  if (c.driver == 'ai') { kills += byPlayer ? 1 : 0; if (byPlayer) crime(1); }
  if (c.driver == 'cop' && byPlayer) { crime(1.5); kills++; }
  if (c.driver == 'player') { exitCar(true); }
  c.driver = null; c.fire = 6; explode(c.x, c.z, byPlayer);
}
let shake = 0;
function hurt(d) {
  if (player.dead) return; player.hp -= d; hurtFlash = 0.5; sfx.hit();
  if (player.hp <= 0) { player.hp = 0; player.dead = true; player.deadT = 0; if (player.car) exitCar(true); fishing = null; big('ВЫ ПОГИБЛИ', '', '#e22', 3.5); if (story.m < MISSIONS.length && story.m >= 1 && !story.next) { story.marker = null; cleanupMission(); story.failT = 0; story.next = 0; story.restart = true; } }
}
function respawn() {
  player.dead = false; player.hp = 100; player.x = HOSPITAL.x; player.z = HOSPITAL.z; player.a = Math.PI / 2; player.pitch = 0; player.money = Math.floor(player.money * 0.9); heat = 0; player.ammo = 12;
  for (const c of cars) if (c.driver == 'cop') removeCar(c);
  cars = cars.filter(c => !c.removed);
  toast('Больница: тебя подлатали за 10% наличных', 4);
  if (story.restart) { story.restart = false; if (story.m < MISSIONS.length) startMission(story.m); }
}
function interact() {
  if (player.car) { if (Math.abs(player.car.v) < 6) exitCar(); else toast('Сбрось скорость, чтобы выйти'); return; }
  if (fishing) { fishing = null; return; }
  // club actions
  if (inClub(player.x, player.z) && d2(player.x, player.z, CLUB.door.x, CLUB.door.z) < 7) { exitClub(); return; }
  if (inClub(player.x, player.z)) {
    if (d2(player.x, player.z, 96, 90) < 9.5) {
      if (player.money < 50) { toast('Чаевые — $50. Денег нет. Может, порыбачить?'); return; }
      player.money -= 50; sfx.coin(); let best = dancers[0], bd = 99; for (const d of dancers) { const dd = d2(d.m.g.position.x, d.m.g.position.z, player.x, player.z); if (dd < bd) { bd = dd; best = d; } }
      best.spin = 3; toast(pick(['Танцовщица посылает тебе воздушный поцелуй 😘', 'Эффектный оборот вокруг шеста! 💸', '«Спасибо, красавчик!» 💖', 'Зал свистит и аплодирует 🎉'])); return;
    }
    if (d2(player.x, player.z, 83.5, 96) < 4 && Math.abs(player.z - 96) < 11) {
      if (player.money < 20) { toast('Коктейль — $20. Не хватает.'); return; }
      player.money -= 20; drunk = Math.min(60, drunk + 18); player.hp = Math.min(100, player.hp + 15); sfx.coin(); toast(pick(['«Неоновый закат» 🍹 Мир слегка поплыл...', 'Текила-бум! 🥃 +15 здоровья', 'Фирменный «Розовый удар» 🍸'])); return;
    }
  }
  if (d2(player.x, player.z, npc.mihalych.x, npc.mihalych.z) < 3 && story.m != 2) {
    if (!player.rod) { player.rod = true; dialog([['Михалыч', 'Порыбачить хочешь? Держи удочку. Встань у края, жми F, а как клюнет — F ещё раз!']]); }
    else dialog([['Михалыч', pick(['Клёв сегодня — загляденье!', 'Говорят, в заливе водится золотая рыбка. Я сорок лет ловлю — не видал.', 'Сом на рассвете берёт лучше всего.', 'Виктору не доверяй, сынок.'])]]);
    return;
  }
  if (npc.viktor && !npc.viktor.dead && d2(player.x, player.z, npc.viktor.x, npc.viktor.z) < 3 && story.m != 0) { dialog([['Виктор', story.m >= MISSIONS.length ? '...' : 'Работа ждёт, Северов. Не трать моё время.']]); return; }
  // cars
  let best = null, bd = 3.6;
  for (const c of cars) { if (c.wreck || c.locked) continue; const dd = d2(c.x, c.z, player.x, player.z); if (dd < bd) { bd = dd; best = c; } }
  if (!best) return;
  if (best.driver == 'ai' || best.driver == 'cop') {
    const side = best.a - Math.PI / 2; const p = newPed(best.x + Math.cos(side) * 2, best.z + Math.sin(side) * 2, { cop: best.driver == 'cop', shirt: best.driver == 'cop' ? 0x1a2a6a : undefined });
    p.state = 'flee'; p.t = 8; p.fx = player.x; p.fz = player.z; p.spd = 5;
    crime(best.driver == 'cop' ? 1.5 : 0.7); toast(best.driver == 'cop' ? 'Угнал полицейскую машину! Безумец.' : 'Машина угнана!');
  }
  enterCar(best);
}
function exitClub() { player.x = CLUB.door.x; player.z = CLUB.z1 + 2.5; player.a = Math.PI / 2; player.pitch = 0; toast('Ты вышел из клуба'); }
function enterCar(c) {
  player.car = c; c.driver = 'player'; c.m.drv.visible = false; c.m.inter.visible = true; fishing = null; player.look = 0; player.pitch = 0;
  if (camMode == 0) { c.m.g.add(camera); camera.position.copy(c.m.eye); }
}
function exitCar(force) {
  const c = player.car; if (!c) return; c.driver = null; player.car = null; c.m.inter.visible = false;
  scene.add(camera);
  for (const s of [-1, 1, 0]) { const a = c.a + s * Math.PI / 2, px = c.x + Math.cos(a) * (s ? 2.2 : 3.2), pz = c.z + Math.sin(a) * (s ? 2.2 : 3.2); if (!solidFoot(px, pz) || s == 0) { player.x = px; player.z = pz; break; } }
  player.a = c.a + player.look; player.look = 0;
}
function reload() { if (player.car || player.reload > 0 || player.ammo == 12) return; player.reload = 1.2; sfx.reload(); }

// ----- shooting
const _o = new THREE.Vector3(), _d = new THREE.Vector3(), _e = new THREE.Vector3();
function rayWall(o, d, maxD) { for (let t = 0.3; t < maxD; t += 0.3) { const x = o.x + d.x * t, y = o.y + d.y * t, z = o.z + d.z * t; if (y < 0) return t; const c = cg(x, z); if (c == 1 && y < hg(x, z)) return t; } return maxD; }
function rayPed(o, d, p) {
  const dx = p.x - o.x, dz = p.z - o.z, dd = d.x * d.x + d.z * d.z; if (dd < 1e-6) return null;
  const t = (dx * d.x + dz * d.z) / dd; if (t < 0) return null;
  const cx = o.x + d.x * t - p.x, cz = o.z + d.z * t - p.z; if (cx * cx + cz * cz > 0.16) return null;
  const y = o.y + d.y * t - (p.club ? 0 : 0); if (y < 0 || y > 1.9) return null; return { t, head: y > 1.55 };
}
function rayCar(o, d, c) {
  const ca = Math.cos(c.a), sa = Math.sin(c.a), ox = o.x - c.x, oz = o.z - c.z;
  const lo = [ox * ca + oz * sa, o.y, -ox * sa + oz * ca], ld = [d.x * ca + d.z * sa, d.y, -d.x * sa + d.z * ca];
  const mn = [-2.3, 0, -1.05], mx = [2.3, 1.65, 1.05]; let t0 = 0, t1 = 1e9;
  for (let i = 0; i < 3; i++) { if (Math.abs(ld[i]) < 1e-8) { if (lo[i] < mn[i] || lo[i] > mx[i]) return null; continue; } let a = (mn[i] - lo[i]) / ld[i], b = (mx[i] - lo[i]) / ld[i]; if (a > b) [a, b] = [b, a]; t0 = Math.max(t0, a); t1 = Math.min(t1, b); if (t0 > t1) return null; }
  return t0;
}
function playerShoot() {
  if (player.reload > 0) return;
  if (player.ammo <= 0) { reload(); return; }
  player.ammo--; shotCd = 0.2;
  camera.getWorldPosition(_o); camera.getWorldDirection(_d);
  const spread = player.car ? 0.03 : (drunk > 0 ? 0.03 : 0.008); _d.x += R(-spread, spread); _d.y += R(-spread, spread); _d.z += R(-spread, spread); _d.normalize();
  let best = rayWall(_o, _d, 150), hit = null;
  for (const p of peds) { if (p.dead) continue; if (Math.abs(p.x - _o.x) > best + 1 || Math.abs(p.z - _o.z) > best + 1) continue; const r = rayPed(_o, _d, p); if (r && r.t < best) { best = r.t; hit = { p, head: r.head }; } }
  for (const c of cars) { if (c === player.car || c.wreck) continue; if (d2(c.x, c.z, _o.x, _o.z) > best + 4) continue; const t = rayCar(_o, _d, c); if (t !== null && t < best && t > 0.5) { best = t; hit = { c }; } }
  _e.copy(_o).addScaledVector(_d, best);
  const st = new THREE.Vector3(); muzzle.getWorldPosition(st); if (player.car) st.copy(_o).addScaledVector(_d, 1.5);
  tracer(st, _e); sfx.shot(); muzzle.visible = true; muzzle.material.rotation = R(0, 7); recoil = 1; flashLight.position.copy(st); flashLight.intensity = Math.max(flashLight.intensity, 1.5);
  panic(player.x, player.z, 30); if (!hit || !hit.p || !hit.p.gang) crime(0.04);
  if (hit && hit.p) { damagePed(hit.p, hit.head ? 200 : 55, true, Math.atan2(_d.z, _d.x)); ui.cross.classList.add('hit'); setTimeout(() => ui.cross.classList.remove('hit'), 120); }
  else if (hit && hit.c) { hit.c.hp -= 14; spark(_e.x, _e.y, _e.z, 6); if (hit.c.driver == 'cop') crime(0.2); else if (hit.c.driver == 'ai') { crime(0.1); hit.c.panic = 5; } if (hit.c.hp <= 0) destroyCar(hit.c, true); }
  else { spark(_e.x, _e.y, _e.z, 4); if (_e.y < 0.1) part(_e.x, 0.1, _e.z, 0, 1, 0, 0x777777, 0.4, 0.4, 1); }
}
let recoil = 0;
function npcShoot(sx, sy, sz, acc, dmg) {
  const tx = player.x, ty = player.car ? 1.2 : 1.3, tz = player.z;
  const dx = tx - sx, dy = ty - sy, dz = tz - sz, len = Math.hypot(dx, dy, dz); _d.set(dx / len, dy / len, dz / len); _o.set(sx, sy, sz);
  const wall = rayWall(_o, _d, len); if (wall < len - 1) return false;
  const chance = clamp(acc * (1 - len / 60) * (player.car ? 0.8 : 1) * (Math.abs(player.car ? player.car.v : 0) > 15 ? 0.5 : 1), 0.04, 0.6);
  const hitIt = Math.random() < chance;
  _e.set(tx + (hitIt ? 0 : R(-2, 2)), ty + (hitIt ? 0 : R(-1, 1)), tz + (hitIt ? 0 : R(-2, 2)));
  tracer(_o.clone(), _e.clone()); sfx.shot(Math.max(0.15, 1 - len / 70));
  if (hitIt) { if (player.car) { player.car.hp -= dmg * 0.7; hurt(dmg * 0.25); if (player.car && player.car.hp <= 0) destroyCar(player.car, false); } else hurt(dmg); }
  return true;
}

// ----- fishing
const FISH = [['Старый ботинок', 1, 8], ['Карась', 15, 30], ['Окунь', 25, 25], ['Лещ', 40, 15], ['Щука', 70, 12], ['Сом', 150, 7], ['Осётр', 300, 2.5], ['Золотая рыбка', 777, 0.5]];
function waterAhead() {
  for (const r of [5, 7, 9]) { const x = player.x + Math.cos(player.a) * r, z = player.z + Math.sin(player.a) * r; if (cg(x, z) == 2) return { x, z }; }
  return null;
}
const onPier = () => (player.x > 287 && player.x < 326 && player.z > 145 && player.z < 155) || tileAt(player.x, player.z) == SAND;
function fishPress() {
  if (player.car) { toast('Из машины рыбу не ловят'); return; }
  if (fishing) {
    if (fishing.phase == 'bite') {
      let tot = FISH.reduce((s, f) => s + f[2], 0), r = Math.random() * tot, f; for (f of FISH) { r -= f[2]; if (r <= 0) break; }
      const kg = (R(0.3, 1) * (f[1] / 20 + 0.3)).toFixed(1); player.money += f[1]; fishCaught++; sfx.fish();
      toast(`🎣 ${f[0]}${f[1] > 1 ? ` (${kg} кг)` : ''} — продано за $${f[1]}`, 3.5);
      if (f[1] >= 300) big(f[0].toUpperCase() + '!', `+$${f[1]}`, '#ffd84f', 3);
      fishing = null;
    } else { fishing = null; toast('Смотал удочку'); }
    return;
  }
  if (!player.rod) { toast('Нужна удочка — поговори с Михалычем на пирсе'); return; }
  const w = waterAhead();
  if (!onPier() || !w) { toast('Встань у края пирса или на пляже лицом к воде'); return; }
  fishing = { phase: 'wait', t: R(2.5, 7), x: w.x, z: w.z }; sfx.splash(); toast('Закинул... жди поклёвку', 2);
}
const solidFoot = (x, z) => { const c = cg(x, z); return c == 1 || c == 2 || (c == 3 && wanted() > 0 && player.z > CLUB.z1 + 0.3); };
const pedSolid = (x, z) => { const c = cg(x, z); return c == 1 || c == 2; };

// =====================================================================
// UPDATE
// =====================================================================
let stepT = 0, sirenT = 0;
function update(dt) {
  time += dt;
  if (toastT > 0 && (toastT -= dt) <= 0) ui.toast.classList.add('hide');
  if (bigT > 0 && (bigT -= dt) <= 0) ui.big.classList.add('hide');
  if (inDialog()) { animDancers(dt); return; }
  tod = (tod + dt / 600) % 1;
  if (drunk > 0) drunk -= dt;
  if (hurtFlash > 0) hurtFlash -= dt;
  if (shake > 0) shake -= dt;
  storyUpdate(dt);
  if (player.dead) { player.deadT += dt; if (player.deadT > 4) respawn(); }
  if (time - lastCrime > 9 && heat > 0) { const near = cars.some(c => c.driver == 'cop' && d2(c.x, c.z, player.x, player.z) < 40); heat = Math.max(0, heat - dt * (near ? 0.03 : 0.22)); }
  if (!player.dead && wanted() == 0 && player.hp < 100) player.hp = Math.min(100, player.hp + dt * 1.5);

  // ---------- player
  let mx = 0, mz = 0;
  if (keys.KeyW || keys.ArrowUp) mz += 1; if (keys.KeyS || keys.ArrowDown) mz -= 1; if (keys.KeyA || keys.ArrowLeft) mx -= 1; if (keys.KeyD || keys.ArrowRight) mx += 1;
  if (joy.on) { mx = joy.x; mz = -joy.y; }
  const firing = (mouseDown || tFire || keys.ControlLeft) && !player.dead;
  shotCd -= dt; if (player.reload > 0) { player.reload -= dt; if (player.reload <= 0) player.ammo = 12; }
  if (!player.dead) {
    if (player.car) {
      const c = player.car;
      let thr = mz, st = mx;
      if (joy.on && isTouch) { thr = clamp(-joy.y * 1.3, -1, 1); st = clamp(joy.x * 1.2, -1, 1); }
      driveCar(c, thr, st, dt, keys.Space);
      player.x = c.x; player.z = c.z;
      if (player.lookT > 0) player.lookT -= dt; else player.look *= Math.pow(0.05, dt);
      player.a = c.a;
      if (firing && shotCd <= 0) playerShoot();
      if (c.hp <= 0) destroyCar(c, true);
    } else {
      const m = Math.hypot(mx, mz);
      const sprint = keys.ShiftLeft || keys.ShiftRight || (isTouch && m > 0.9);
      if (m > 0.1) {
        const sp = (sprint ? 7.5 : 4.2) * Math.min(1, m) * (drunk > 0 ? 0.85 : 1);
        const fx = Math.cos(player.a), fz = Math.sin(player.a), rx = -fz, rz = fx;
        let vx = (fx * mz + rx * mx) / Math.max(1, m) * sp, vz = (fz * mz + rz * mx) / Math.max(1, m) * sp;
        if (drunk > 0) { vx += Math.sin(time * 1.7) * 1.2; vz += Math.cos(time * 1.3) * 1.2; }
        const nx = player.x + vx * dt, nz = player.z + vz * dt, r = 0.35;
        if (!solidFoot(nx + Math.sign(vx) * r, player.z) && !solidFoot(nx + Math.sign(vx) * r, player.z + r * 0.7) && !solidFoot(nx + Math.sign(vx) * r, player.z - r * 0.7)) player.x = nx;
        if (!solidFoot(player.x, nz + Math.sign(vz) * r) && !solidFoot(player.x + r * 0.7, nz + Math.sign(vz) * r) && !solidFoot(player.x - r * 0.7, nz + Math.sign(vz) * r)) player.z = nz;
        if (cg(player.x, player.z) == 3 && wanted() > 0 && player.z > CLUB.z1 - 0.2) { player.z = CLUB.z1 + 1.2; toast('Охранник: «С копами на хвосте не пущу!»'); }
        player.bob += sp * dt * 1.8; stepT -= dt * sp; if (stepT <= 0 && player.grounded) { stepT = 2.6; sfx.step(); }
        if (fishing) { fishing = null; toast('Рыбалка прервана'); }
      }
      if ((keys.Space || tJump) && player.grounded) { player.vy = 5.2; player.grounded = false; }
      player.vy -= 15 * dt; player.y += player.vy * dt; if (player.y <= 0) { player.y = 0; player.vy = 0; player.grounded = true; }
      if (firing && shotCd <= 0 && !fishing) playerShoot();
    }
  }
  // auto-reload
  if (player.ammo == 0 && player.reload <= 0 && !player.car) reload();

  // fishing
  if (fishing) {
    fishing.t -= dt;
    if (fishing.phase == 'wait' && fishing.t <= 0) { fishing.phase = 'bite'; fishing.t = 1.1; sfx.splash(); }
    else if (fishing.phase == 'bite' && fishing.t <= 0) { fishing = null; toast('Сорвалась! Жми F сразу, как появится «!»'); }
  }
  // pickups
  for (let i = cash.length - 1; i >= 0; i--) { const m = cash[i]; m.m.rotation.y += dt * 3; m.m.position.y = 0.35 + Math.sin(time * 4 + i) * 0.1; if (!player.dead && d2(m.x, m.z, player.x, player.z) < (player.car ? 3 : 1.5)) { player.money += m.amt; sfx.coin(); toast(`+$${m.amt}`, 1); scene.remove(m.m); cash.splice(i, 1); } }

  // ---------- police
  const want = wanted(), cops = cars.filter(c => c.driver == 'cop');
  if (cops.length < Math.min(5, want + (want >= 3 ? 1 : 0)) && Math.random() < 0.015) spawnCop();
  if (want > 0) { sirenT -= dt; if (sirenT <= 0 && cops.some(c => d2(c.x, c.z, player.x, player.z) < 90)) { sirenT = 0.5; sfx.siren(); } }

  // ---------- cars
  for (const c of cars) {
    if (c.removed) continue;
    const pd = d2(c.x, c.z, player.x, player.z);
    if (c.driver == 'ai') {
      if (!c.wp.length) aiNext(c);
      const w = c.wp[0];
      if (d2(c.x, c.z, w.x, w.z) < 4) { c.wp.shift(); if (!c.wp.length) aiNext(c); }
      const des = Math.atan2(w.z - c.z, w.x - c.x), dd = angDiff(des, c.a);
      const ax = c.x + Math.cos(c.a) * 7, az = c.z + Math.sin(c.a) * 7; let blocked = false;
      for (const o of cars) if (o !== c && !o.removed && Math.abs(o.x - ax) < 4 && Math.abs(o.z - az) < 4 && d2(o.x, o.z, ax, az) < 4) { blocked = true; break; }
      if (!blocked) for (const p of peds) if (!p.dead && Math.abs(p.x - ax) < 3 && Math.abs(p.z - az) < 3) { blocked = true; break; }
      if (!player.car && d2(player.x, player.z, ax, az) < 3) blocked = true;
      let target = blocked ? 0 : (Math.abs(dd) > 0.4 ? 5 : 11);
      if (c.panic > 0) { c.panic -= dt; target = 16; blocked = false; }
      c.v += (target - c.v) * Math.min(1, dt * 2.5);
      driveCar(c, 0, clamp(dd * 3, -1, 1), dt);
      c.a += clamp(dd, -1.2 * dt, 1.2 * dt) * (Math.abs(c.v) > 0.5 ? 1 : 0);
      if (blocked) { c.stuck += dt; if (c.stuck > 3 && c.honk <= 0 && pd < 60) { c.honk = 5; sfx.horn(); } } else c.stuck = 0; c.honk -= dt;
      if (c.stuck > 8) { c.stuck = 0; c.ix = clamp(Math.round((c.x / S - 1) / 10), 0, 4); c.iy = clamp(Math.round((c.z / S - 1) / 10), 0, 5); c.wp = [lanePt(c.ix, c.iy, c.dir)]; }
      if (c.hp <= 0) destroyCar(c, false);
    } else if (c.driver == 'cop') {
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
    else if (c.hp < 35) { c.smoke -= dt; if (c.smoke <= 0 && pd < 120) { c.smoke = 0.15; part(c.x + Math.cos(c.a) * 2, 1, c.z + Math.sin(c.a) * 2, 0, 1.5, 0, c.hp < 15 ? 0xff8833 : 0x555555, 0.8, 1, 1.2, 0, c.hp < 15); } if (c.hp < 15 && c.driver != 'player') c.hp -= dt * 2; if (c.hp < 15 && c.driver == 'player') c.hp -= dt * 1.5; }
    c.m.g.visible = pd < 330;
    if (c.m.g.visible) syncCar(c);
  }
  cars = cars.filter(c => !c.removed);
  // car-car
  for (let i = 0; i < cars.length; i++) for (let j = i + 1; j < cars.length; j++) {
    const a = cars[i], b = cars[j]; if (Math.abs(a.x - b.x) > 5 || Math.abs(a.z - b.z) > 5) continue;
    const dd = d2(a.x, a.z, b.x, b.z); if (dd < 3.6 && dd > 0) {
      const nx = (b.x - a.x) / dd, nz = (b.z - a.z) / dd, push = (3.6 - dd) / 2;
      if (!carHits(a.x - nx * push, a.z - nz * push, a.a)) { a.x -= nx * push; a.z -= nz * push; } if (!carHits(b.x + nx * push, b.z + nz * push, b.a)) { b.x += nx * push; b.z += nz * push; }
      const rel = Math.abs(a.v - b.v); if (rel > 8) { a.hp -= rel * 1.2; b.hp -= rel * 1.2; spark((a.x + b.x) / 2, 0.8, (a.z + b.z) / 2, 10); if (a.driver == 'player' || b.driver == 'player') { sfx.crash(); shake = 0.4; const o = a.driver == 'player' ? b : a; if (o.driver == 'cop') crime(0.4); else if (o.driver == 'ai') o.panic = 4; } }
      a.v *= 0.55; b.v *= 0.55;
    }
  }
  // car-peds & car-player
  for (const c of cars) {
    const sp = Math.abs(c.v), ca = Math.cos(c.a), sa = Math.sin(c.a);
    for (const p of peds) {
      if (p.dead || Math.abs(p.x - c.x) > 3.5 || Math.abs(p.z - c.z) > 3.5) continue;
      const dx = p.x - c.x, dz = p.z - c.z, lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca;
      if (Math.abs(lx) < 2.6 && Math.abs(lz) < 1.35) {
        if (sp > 4) { killPed(p, c.driver == 'player', c.a + Math.PI); p.x += ca * sp * 0.12; p.z += sa * sp * 0.12; c.v *= 0.92; if (c.driver == 'player') shake = 0.2; }
        else { const push = 1.4 - Math.abs(lz); p.x += -sa * Math.sign(lz) * push * 0.3; p.z += ca * Math.sign(lz) * push * 0.3; if (c.driver == 'player' && !p.keep && !p.gang) { p.state = 'flee'; p.t = 3; p.fx = c.x; p.fz = c.z; p.spd = 4; } }
      }
    }
    if (!player.car && !player.dead && c.driver != 'player') {
      const dx = player.x - c.x, dz = player.z - c.z, lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca;
      if (Math.abs(lx) < 2.6 && Math.abs(lz) < 1.35) {
        if (sp > 5) { hurt(sp * 2.2); shake = 0.5; player.vy = 4; player.grounded = false; const kx = player.x + ca * 2.5, kz = player.z + sa * 2.5; if (!solidFoot(kx, kz)) { player.x = kx; player.z = kz; } c.v *= 0.5; }
        else { const nx = player.x - sa * Math.sign(lz) * 0.15, nz = player.z + ca * Math.sign(lz) * 0.15; if (!solidFoot(nx, nz)) { player.x = nx; player.z = nz; } }
      }
    }
  }
  // ---------- peds
  let alive = 0;
  for (const p of peds) {
    if (p.removed) continue;
    const pd = d2(p.x, p.z, player.x, player.z);
    if (p.dead) { p.deadT += dt; if (p.deadT > 40 && !p.keep && pd > 40) removePed(p); animPerson(p, dt); p.m.g.position.set(p.x, 0, p.z); continue; }
    if (!p.keep && !p.club) alive++;
    p.t -= dt; p.moving = true; p.aim = false;
    if (p.gang) {
      const engaged = (pd < 38 || p.alert) && !player.dead;
      if (engaged) {
        p.alert = 1; p.aim = true; p.a = Math.atan2(player.z - p.z, player.x - p.x);
        if (pd > 14) { p.spd = 3.2; } else if (pd < 7) { p.spd = -2; } else { p.moving = false; p.spd = 0; }
        if (p.t <= 0) { p.t = R(1.2, 2.4); p.strafe = R(-1, 1); }
        p.shootCd -= dt; if (p.shootCd <= 0 && pd < 50) { p.shootCd = R(0.9, 1.8); npcShoot(p.x + Math.cos(p.a) * 0.5, 1.45, p.z + Math.sin(p.a) * 0.5, p.accuracy, p.boss ? 12 : 9); }
        if (p.moving) { const mv = p.spd * dt; let nx = p.x + Math.cos(p.a) * mv - Math.sin(p.a) * (p.strafe || 0) * 1.5 * dt, nz = p.z + Math.sin(p.a) * mv + Math.cos(p.a) * (p.strafe || 0) * 1.5 * dt; if (!pedSolid(nx, nz)) { p.x = nx; p.z = nz; } }
        else { const nx = p.x - Math.sin(p.a) * (p.strafe || 0) * 1.5 * dt, nz = p.z + Math.cos(p.a) * (p.strafe || 0) * 1.5 * dt; if (!pedSolid(nx, nz)) { p.x = nx; p.z = nz; p.moving = true; p.spd = 1.5; } }
      } else { p.moving = false; p.spd = 0; if (p.t <= 0) { p.t = R(2, 5); p.a += R(-1.5, 1.5); } }
    } else if (p.state == 'idle') { p.moving = false; p.spd = 0; if (pd < 6 && !player.car) p.a += angDiff(Math.atan2(player.z - p.z, player.x - p.x), p.a) * Math.min(1, dt * 3); }
    else if (p.state == 'dance') { p.moving = false; p.spd = 0; }
    else {
      if (p.state == 'flee') { p.a = Math.atan2(p.z - p.fz, p.x - p.fx) + Math.sin(time * 2 + p.walk) * 0.3; if (p.t <= 0) { p.state = p.club ? 'dance' : 'walk'; p.spd = R(1.1, 1.6); } }
      else if (p.t <= 0) { p.t = R(3, 8); p.a = Math.floor(Math.random() * 4) * Math.PI / 2 + R(-0.15, 0.15); }
      if (pd < 150 || p.state == 'flee') {
        const nx = p.x + Math.cos(p.a) * p.spd * dt, nz = p.z + Math.sin(p.a) * p.spd * dt, lx = nx + Math.cos(p.a) * 0.6, lz = nz + Math.sin(p.a) * 0.6, nt = tileAt(lx, lz);
        if (pedSolid(lx, lz) || (p.state == 'walk' && nt == ROAD && tileAt(p.x, p.z) != ROAD && Math.random() > 0.002) || (p.state == 'walk' && inClub(lx, lz) != inClub(p.x, p.z))) { p.a += Math.PI / 2 * (Math.random() < .5 ? 1 : -1) + R(-.3, .3); if (p.state == 'flee') p.a += R(-1, 1); p.moving = false; }
        else { p.x = nx; p.z = nz; }
      }
    }
    const vis = pd < 110; p.m.g.visible = vis;
    if (vis) { p.m.g.position.set(p.x, 0, p.z); p.m.g.rotation.y = -p.a; animPerson(p, dt); }
  }
  peds = peds.filter(p => !p.removed);
  if (alive < 45 && Math.random() < 0.3) spawnRandomPed(true);
  if (cars.filter(c => c.driver == 'ai').length < 18 && Math.random() < 0.05) spawnAICar(true);
  // remove far parked/wrecked junk
  if (cars.length > 34) { const j = cars.find(c => !c.driver && !c.mission && !c.locked && d2(c.x, c.z, player.x, player.z) > 120); if (j) removeCar(j); }
  // ---------- fx
  for (const p of parts) {
    if (p.life <= 0) continue; p.life -= dt; if (p.life <= 0) { p.s.visible = false; continue; }
    p.v[1] += p.grav * dt; p.s.position.x += p.v[0] * dt; p.s.position.y += p.v[1] * dt; p.s.position.z += p.v[2] * dt; if (p.s.position.y < 0.05) { p.s.position.y = 0.05; p.v[1] = 0; p.v[0] *= 0.8; p.v[2] *= 0.8; }
    const s = p.size + p.grow * (p.max - p.life); p.s.scale.set(s, s, 1); p.s.material.opacity = clamp(p.life / p.max, 0, 1);
  }
  for (const t of tracers) if (t.life > 0) { t.life -= dt; t.l.material.opacity = t.life / 0.08; if (t.life <= 0) t.l.visible = false; }
  flashLight.intensity = Math.max(0, flashLight.intensity - dt * 12);
  if (muzzle.visible && recoil < 0.6) muzzle.visible = false;
  recoil = Math.max(0, recoil - dt * 8);
  animDancers(dt);
}

// =====================================================================
// RENDER
// =====================================================================
const cTop = new THREE.Color(), cBot = new THREE.Color(), tmpC = new THREE.Color();
const C = { nTop: new THREE.Color(0x03050f), nBot: new THREE.Color(0x150c28), dTop: new THREE.Color(0x2f6fd0), dBot: new THREE.Color(0xa9d3f5), sun: new THREE.Color(0xff8a50) };
function envUpdate() {
  const ang = (tod - 0.25) * Math.PI * 2, sy = Math.sin(ang), day = clamp(sy * 2.2 + 0.25, 0, 1), night = 1 - day;
  cTop.copy(C.nTop).lerp(C.dTop, day); cBot.copy(C.nBot).lerp(C.dBot, day);
  const dusk = clamp(1 - Math.abs(sy) * 4, 0, 1); cBot.lerp(C.sun, dusk * 0.55);
  skyMat.uniforms.top.value.copy(cTop); skyMat.uniforms.bot.value.copy(cBot); scene.fog.color.copy(cBot);
  renderer.setClearColor(cBot);
  hemi.intensity = 0.25 + 0.6 * day; sun.intensity = 0.05 + 0.85 * day; amb.intensity = 0.28 + 0.1 * night;
  sun.color.setHex(dusk > 0.3 ? 0xffb080 : 0xfff2d8);
  const cx = camera.getWorldPosition(_o);
  sun.position.set(cx.x + Math.cos(ang) * 100, Math.max(10, sy * 150), cx.z + 40); sun.target.position.set(cx.x, 0, cx.z);
  bldMat.emissiveIntensity = night * 0.95;
  bulbMat.color.setScalar(0.45 + night * 0.55); tmpC.setRGB(1, 0.85 + night * 0.1, 0.6 + night * 0.2); bulbMat.color.multiply(tmpC);
  starMat.opacity = clamp(night * 1.3 - 0.3, 0, 1); stars.position.copy(cx); sky.position.copy(cx);
  moon.position.set(cx.x - Math.cos(ang) * 600, Math.max(-100, -sy * 500), cx.z - 200); moon.material.opacity = night;
  scene.fog.near = 40 + day * 40; scene.fog.far = 260 + day * 160;
  headMat.color.setScalar(0.6 + night * 0.4);
  // club lights
  const t = time;
  clubLights.forEach((l, i) => { l.position.set(96 + Math.cos(t * 0.8 + i * 2.1) * 8, 6, 96 + Math.sin(t * 0.8 + i * 2.1) * 8); l.intensity = 1.2 + Math.sin(t * 6 + i) * 0.6; });
  beams.forEach((b, i) => { b.rotation.x = Math.sin(t * 0.9 + i) * 0.6; b.rotation.z = Math.cos(t * 0.7 + i * 1.3) * 0.6; });
  discoBall.rotation.y = t * 0.8;
  waterTex.offset.set(t * 0.004, t * 0.002);
  const clock = Math.floor(tod * 24 * 60); return `${String(Math.floor(clock / 60)).padStart(2, '0')}:${String(clock % 60).padStart(2, '0')}`;
}
let lastHud = '';
function render(dt) {
  const clk = envUpdate();
  // camera
  if (player.car) {
    const c = player.car;
    if (camMode == 0) {
      if (camera.parent !== c.m.g) { c.m.g.add(camera); }
      camera.position.copy(c.m.eye); camera.position.y += Math.sin(time * 30) * Math.min(0.01, Math.abs(c.v) * 0.0005);
      camera.rotation.set(player.pitch, -player.look - Math.PI / 2, -c.steer * 0.04 * clamp(c.v / 20, -1, 1));
      gunVM.visible = false; rodVM.visible = false;
    } else {
      if (camera.parent !== scene) scene.add(camera);
      const back = 9, ca = Math.cos(c.a + player.look), sa = Math.sin(c.a + player.look);
      camera.position.set(c.x - ca * back, 3.4 + Math.max(0, -player.pitch) * 4, c.z - sa * back);
      camera.lookAt(c.x + ca * 4, 1.2, c.z + sa * 4);
      gunVM.visible = false; rodVM.visible = false;
    }
  } else {
    if (camera.parent !== scene) scene.add(camera);
    const bob = player.grounded ? Math.sin(player.bob) * 0.05 : 0;
    const eye = player.dead ? 0.4 : 1.65;
    camera.position.set(player.x, player.y + eye + bob, player.z);
    camera.rotation.set(player.pitch, -player.a - Math.PI / 2, player.dead ? 0.6 : 0);
    gunVM.visible = !fishing && !player.dead; rodVM.visible = !!fishing && !player.dead;
    gunVM.position.set(0.16 + Math.cos(player.bob * 0.5) * 0.01, -0.16 + Math.abs(Math.sin(player.bob * 0.5)) * 0.01 - (player.reload > 0 ? 0.12 : 0), -0.34 + recoil * 0.05);
    gunVM.rotation.x = recoil * 0.25 + (player.reload > 0 ? -0.6 : 0);
  }
  if (drunk > 0) { const k = Math.min(1, drunk / 15); camera.rotation.z += Math.sin(time * 1.3) * 0.08 * k; camera.fov = 72 + Math.sin(time * 0.9) * 6 * k; camera.updateProjectionMatrix(); }
  else if (camera.fov != 72) { camera.fov = 72; camera.updateProjectionMatrix(); }
  if (shake > 0) { camera.position.x += R(-1, 1) * shake * 0.15; camera.position.y += R(-1, 1) * shake * 0.15; }
  // fishing visuals
  if (fishing && !player.car) {
    const dip = fishing.phase == 'bite' ? -0.15 + Math.sin(time * 30) * 0.08 : Math.sin(time * 3) * 0.03;
    bobber.visible = true; bobber.position.set(fishing.x, -0.55 + dip, fishing.z);
    const tip = new THREE.Vector3(0, 0.35 + 1.0, -0.9 - 0.45); rodVM.localToWorld(tip.set(0, 1.35, -1.35));
    const p = fishLineG.attributes.position; p.setXYZ(0, tip.x, tip.y, tip.z); p.setXYZ(1, bobber.position.x, bobber.position.y, bobber.position.z); p.needsUpdate = true; fishLine.visible = true;
    ui.bite.classList.toggle('hide', fishing.phase != 'bite');
  } else { bobber.visible = false; fishLine.visible = false; ui.bite.classList.add('hide'); }
  // marker
  if (story.marker) { marker.visible = true; marker.position.set(story.marker.x, 0, story.marker.z); marker.userData.ar.position.y = 3 + Math.sin(time * 3) * 0.3; marker.userData.ar.rotation.y = time * 2; } else marker.visible = false;
  // club music by distance
  const inside = inClub(player.x, player.z), dd = d2(player.x, player.z, 96, 96);
  if (state == 'play') setClubMusic(dd < 45, inside ? 1 : clamp(1 - (dd - 18) / 27, 0, 0.35));
  // engine sound
  if (engine) { const on = player.car && !player.car.wreck && state == 'play'; const v = on ? Math.abs(player.car.v) : 0; engine.g.gain.value = on ? 0.05 + Math.min(0.06, v * 0.002) : 0; engine.o.frequency.value = 38 + v * 2.6 + (on && (keys.KeyW || keys.ArrowUp) ? 10 : 0); engine.f.frequency.value = 300 + v * 20; }
  // HUD
  const w = wanted();
  const hud = `${player.money}|${Math.round(player.hp)}|${w}|${player.ammo}|${player.reload > 0}|${story.obj}|${clk}|${Math.floor(time * 2) % 2}`;
  if (hud != lastHud) {
    lastHud = hud;
    ui.money.textContent = '$' + player.money; ui.hp.style.width = clamp(player.hp, 0, 100) + '%'; ui.hp.style.background = player.hp > 30 ? '#e33' : '#f80';
    let s = ''; for (let i = 0; i < 5; i++) s += i < w ? (Math.floor(time * 2) % 2 ? '<b>★</b>' : '<b style="color:#fff">★</b>') : '★'; ui.stars.innerHTML = s;
    ui.ammo.textContent = `🔫 ${player.reload > 0 ? 'перезарядка…' : player.ammo + '/12'}   🕒 ${clk}`;
    if (story.obj) { ui.obj.classList.remove('hide'); const md = story.marker ? ` · ${Math.round(d2(player.x, player.z, story.marker.x, story.marker.z))} м` : ''; ui.obj.innerHTML = `<small>${story.m < MISSIONS.length ? 'Миссия ' + (story.m + 1) + ': ' + MISSIONS[story.m].title : 'Свободная игра'}</small>${story.obj}${md}`; } else ui.obj.classList.add('hide');
  }
  if (player.car) { ui.speed.classList.remove('hide'); ui.speed.innerHTML = Math.round(Math.abs(player.car.v) * 3.6) + ' км/ч<br><span style="font-size:12px">корпус ' + Math.max(0, Math.round(player.car.hp)) + '%</span>'; } else ui.speed.classList.add('hide');
  ui.dmg.style.opacity = hurtFlash > 0 ? Math.min(1, hurtFlash * 2) : (player.hp < 30 ? 0.35 + Math.sin(time * 5) * 0.15 : 0);
  ui.cross.style.display = (player.car && camMode == 1) || fishing ? 'none' : 'block';
  // hint
  let hint = '';
  if (!player.dead && !inDialog()) {
    if (player.car) { if (Math.abs(player.car.v) < 6) hint = (isTouch ? 'E' : 'E') + ' — выйти'; }
    else if (inClub(player.x, player.z) && d2(player.x, player.z, CLUB.door.x, CLUB.door.z) < 7) hint = 'E — выйти из клуба';
    else if (inClub(player.x, player.z) && d2(player.x, player.z, 96, 90) < 9.5) hint = 'E — дать чаевые танцовщице ($50)';
    else if (inClub(player.x, player.z) && d2(player.x, player.z, 83.5, 96) < 4) hint = 'E — заказать коктейль ($20)';
    else if (npc.mihalych && d2(player.x, player.z, npc.mihalych.x, npc.mihalych.z) < 3) hint = 'E — поговорить с Михалычем';
    else if (npc.viktor && !npc.viktor.dead && d2(player.x, player.z, npc.viktor.x, npc.viktor.z) < 3) hint = 'E — говорить с Виктором';
    else if (cars.some(c => !c.wreck && !c.locked && d2(c.x, c.z, player.x, player.z) < 3.6)) hint = 'E — сесть в машину';
    else if (!fishing && player.rod && onPier() && waterAhead()) hint = (isTouch ? '🎣' : 'F') + ' — закинуть удочку';
    else if (fishing && fishing.phase == 'bite') hint = (isTouch ? '🎣' : 'F') + ' — ПОДСЕКАЙ!';
  }
  if (hint) { ui.hint.textContent = hint; ui.hint.classList.remove('hide'); } else ui.hint.classList.add('hide');
  drawMini();
  renderer.render(scene, camera);
}

// =====================================================================
// INIT / LOOP
// =====================================================================
function populate() {
  for (let i = 0; i < 18; i++) spawnAICar(false);
  for (let i = 0; i < 45; i++) spawnRandomPed(false);
  [[104, 125, 0, 0xff2fb8, 'sport'], [88, 125, 0, 0x111111, 'sedan'], [244, 133, Math.PI / 2, 0xf9a825, 'sedan'], [281, 160, Math.PI / 2, 0x2e7d32, 'van'], [183, 50, Math.PI / 2, 0xc62828, 'sedan'], [40, 183, 0, 0x00838f, 'sport'], [222, 241, 0, 0xffffff, 'van']].forEach(([x, z, a, c, t]) => newCar(x, z, a, null, c, t));
  setupStatic(); setupDancers();
}
function goLandscape() {
  if (!isTouch) return;
  try {
    const el = document.documentElement, rf = el.requestFullscreen || el.webkitRequestFullscreen;
    const p = rf ? rf.call(el) : null;
    const lock = () => { try { const r = screen.orientation && screen.orientation.lock && screen.orientation.lock('landscape'); if (r && r.catch) r.catch(() => { }); } catch (e) { } setTimeout(layout, 300); };
    if (p && p.then) p.then(lock).catch(lock); else lock();
  } catch (e) { }
}
function startGame(cont) {
  goLandscape();
  initAudio(); if (AC && AC.state == 'suspended') AC.resume();
  $('start').classList.add('hide'); $('hud').classList.remove('hide'); state = 'play';
  const sv = cont ? load() : null;
  if (sv) { player.money = sv.money; player.rod = sv.rod; fishCaught = sv.fish || 0; kills = sv.kills || 0; story.m = sv.m; }
  if (!isTouch && cvs.requestPointerLock) { try { const r = cvs.requestPointerLock(); if (r && r.catch) r.catch(() => { }); } catch (e) { } }
  if (!sv) startMission(0); else startMission(story.m);
}
populate();
if (load()) $('bCont').classList.remove('hide');
$('bNew').addEventListener('click', () => startGame(false));
$('bCont').addEventListener('click', () => startGame(true));
let last = performance.now();
function frame(now) {
  const dt = Math.min(0.05, (now - last) / 1000); last = now;
  if (state == 'play') update(dt); else if (state == 'menu') { time += dt; animDancers(dt); }
  if (state == 'menu') { const t = time * 0.05; camera.position.set(96 + Math.cos(t) * 70, 40, 140 + Math.sin(t) * 40); camera.lookAt(96, 5, 96); envUpdate(); renderer.render(scene, camera); }
  else render(dt);
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
window.__game = { player, story, cars: () => cars, peds: () => peds, get heat() { return heat; }, set heat(v) { heat = v; }, startMission, enterCar, exitCar, interact, fishPress, npc, playerShoot, completeNow: () => complete(), keys, get fishing() { return fishing; }, set fishing(v) { fishing = v; }, nextLine, inDialog, dancers };
})();
