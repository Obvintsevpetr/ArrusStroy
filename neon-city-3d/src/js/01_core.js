// ============================================================
// CORE: utils, world layout, collision, renderer, helpers
// ============================================================
THREE.ColorManagement.legacyMode = false;
const $ = id => document.getElementById(id);
const R = (a, b) => a + Math.random() * (b - a);
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const lerp = (a, b, t) => a + (b - a) * t;
const pick = a => a[Math.floor(Math.random() * a.length)];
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
// codes: 0 free, 1 solid, 2 water, 3 club door (bouncer)
function cgFill(x0, z0, x1, z1, v, h = 60) {
  const a = Math.max(0, Math.floor(x0 * CR)), b = Math.min(CWX, Math.ceil(x1 * CR - 1e-6));
  const c = Math.max(0, Math.floor(z0 * CR)), d = Math.min(CWZ, Math.ceil(z1 * CR - 1e-6));
  for (let z = c; z < d; z++) for (let x = a; x < b; x++) { CG[z * CWX + x] = v; HG[z * CWX + x] = Math.min(255, h * 4); }
}
const cg = (x, z) => { x = Math.floor(x * CR); z = Math.floor(z * CR); return (x < 0 || z < 0 || x >= CWX || z >= CWZ) ? 1 : CG[z * CWX + x]; };
const hg = (x, z) => { x = Math.floor(x * CR); z = Math.floor(z * CR); return (x < 0 || z < 0 || x >= CWX || z >= CWZ) ? 99 : HG[z * CWX + x] / 4; };
const poleHash = new Map(), PH = 8;
function addPole(x, z, r, h = 6) { const k = Math.floor(x / PH) * 1000 + Math.floor(z / PH); if (!poleHash.has(k)) poleHash.set(k, []); poleHash.get(k).push({ x, z, r, h }); }
function polesNear(x, z) { const out = []; const cx = Math.floor(x / PH), cz = Math.floor(z / PH); for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) { const l = poleHash.get((cx + i) * 1000 + cz + j); if (l) for (const p of l) out.push(p); } return out; }
// circle (person) free test
function circleBlocked(x, z, r, door) {
  for (let i = 0; i < 9; i++) {
    const a = i * Math.PI / 4, px = i == 8 ? x : x + Math.cos(a) * r, pz = i == 8 ? z : z + Math.sin(a) * r;
    const c = cg(px, pz); if (c == 1 && hg(px, pz) > 0.35) return true; if (c == 2) return true; if (c == 3 && door) return true;
  }
  for (const p of polesNear(x, z)) if (d2(p.x, p.z, x, z) < p.r + r) return true;
  return false;
}
cgFill(288, 0, WX, WZ, 2, 0);
cgFill(288, 146, 326, 154, 0, 0);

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
const renderer = new THREE.WebGLRenderer({ antialias: !LOWQ, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, LOWQ ? 1.25 : 1.5));
renderer.outputEncoding = THREE.sRGBEncoding;
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05;
renderer.shadowMap.enabled = !LOWQ; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
const appEl = $('app');
appEl.prepend(renderer.domElement);
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(72, 16 / 9, 0.06, 1100);
camera.rotation.order = 'YXZ'; scene.add(camera);
scene.fog = new THREE.Fog(0x88aacc, 60, 380);
let portrait = false, AW = 960, AH = 540;
function layout() {
  const vw = innerWidth, vh = innerHeight; portrait = vh > vw;
  const LW = portrait ? vh : vw, LH = portrait ? vw : vh;
  AW = Math.floor(Math.min(LW, LH * 16 / 9)); AH = Math.floor(AW * 9 / 16);
  appEl.style.width = AW + 'px'; appEl.style.height = AH + 'px';
  appEl.style.transform = 'translate(-50%,-50%)' + (portrait ? ' rotate(90deg)' : '');
  renderer.setSize(AW, AH); appEl.classList.toggle('small', AH < 520);
  camera.aspect = AW / AH; camera.updateProjectionMatrix();
  if (typeof onLayout == 'function') onLayout();
}
function toApp(x, y) { const dx = x - innerWidth / 2, dy = y - innerHeight / 2; return portrait ? { x: dy, y: -dx } : { x: dx, y: dy }; }
layout(); addEventListener('resize', () => setTimeout(layout, 50)); addEventListener('orientationchange', () => setTimeout(layout, 250));
const MAXANI = renderer.capabilities.getMaxAnisotropy();

// ---------------- lights & sky ----------------
const hemi = new THREE.HemisphereLight(0xcfe4ff, 0x4a4438, 0.8); scene.add(hemi);
const sun = new THREE.DirectionalLight(0xfff2d8, 1.6); scene.add(sun); scene.add(sun.target);
if (!LOWQ) { sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); const sc = sun.shadow.camera; sc.left = -70; sc.right = 70; sc.top = 70; sc.bottom = -70; sc.near = 1; sc.far = 400; sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.04; }
const amb = new THREE.AmbientLight(0x404060, 0.3); scene.add(amb);
const skyMat = new THREE.ShaderMaterial({
  uniforms: { top: { value: new THREE.Color() }, bot: { value: new THREE.Color() }, sunDir: { value: new THREE.Vector3(0, 1, 0) }, sunCol: { value: new THREE.Color(1, 0.9, 0.7) } },
  vertexShader: 'varying vec3 vw; void main(){ vec4 w=modelMatrix*vec4(position,1.); vw=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }',
  fragmentShader: 'uniform vec3 top; uniform vec3 bot; uniform vec3 sunDir; uniform vec3 sunCol; varying vec3 vw; void main(){ vec3 d=normalize(vw-cameraPosition); float h=d.y; vec3 c=mix(bot,top,clamp(pow(max(h,0.),0.6)*1.3,0.,1.)); float s=max(dot(d,sunDir),0.); c+=sunCol*(pow(s,600.)*4.+pow(s,12.)*0.25); if(h<0.) c=mix(c,bot*0.8,clamp(-h*3.,0.,1.)); gl_FragColor=vec4(c,1.); gl_FragColor=linearToOutputTexel(gl_FragColor); }',
  side: THREE.BackSide, depthWrite: false, toneMapped: false
});
const sky = new THREE.Mesh(new THREE.SphereGeometry(900, 32, 16), skyMat); sky.renderOrder = -10; sky.frustumCulled = false; scene.add(sky);
const starGeo = new THREE.BufferGeometry(); { const a = []; for (let i = 0; i < 800; i++) { const t = R(0, Math.PI * 2), p = R(0.05, 1.45); a.push(Math.cos(t) * Math.cos(p) * 850, Math.sin(p) * 850, Math.sin(t) * Math.cos(p) * 850); } starGeo.setAttribute('position', new THREE.Float32BufferAttribute(a, 3)); }
const starMat = new THREE.PointsMaterial({ color: 0xffffff, size: 1.8, sizeAttenuation: false, transparent: true, opacity: 0, fog: false, depthWrite: false });
const stars = new THREE.Points(starGeo, starMat); stars.frustumCulled = false; scene.add(stars);
const moon = new THREE.Mesh(new THREE.SphereGeometry(16, 16, 8), new THREE.MeshBasicMaterial({ color: 0xf4f1e0, fog: false, transparent: true, toneMapped: false })); scene.add(moon);

// ---------------- material & geometry helpers ----------------
const matCache = {};
function mat(c, opt) { const k = 'l' + c + JSON.stringify(opt || {}); if (!matCache[k]) matCache[k] = new THREE.MeshLambertMaterial(Object.assign({ color: c }, opt || {})); return matCache[k]; }
function phong(c, shin = 60, spec = 0x444444, opt) { const k = 'p' + c + shin + spec + JSON.stringify(opt || {}); if (!matCache[k]) matCache[k] = new THREE.MeshPhongMaterial(Object.assign({ color: c, shininess: shin, specular: spec }, opt || {})); return matCache[k]; }
function bmat(c, opt) { const k = 'b' + c + JSON.stringify(opt || {}); if (!matCache[k]) matCache[k] = new THREE.MeshBasicMaterial(Object.assign({ color: c }, opt || {})); return matCache[k]; }
function canvasTex(w, h, fn, repeat) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; fn(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c); t.anisotropy = MAXANI; t.encoding = THREE.sRGBEncoding;
  if (repeat) t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
}
function colorize(g, color) {
  const c = new THREE.Color(color), n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3)); return g;
}
function cgeo(geo, color, x = 0, y = 0, z = 0, sx = 1, sy = 1, sz = 1) { const g = geo.clone(); if (sx != 1 || sy != 1 || sz != 1) g.scale(sx, sy, sz); g.translate(x, y, z); return colorize(g, color); }
// merge (indexed or not) geometries keeping position/normal/uv/color (+ optional skinning)
function mergeGeos(list) {
  let nv = 0, ni = 0;
  for (const g of list) { nv += g.attributes.position.count; ni += g.index ? g.index.count : g.attributes.position.count; }
  const pos = new Float32Array(nv * 3), nor = new Float32Array(nv * 3), uv = new Float32Array(nv * 2), col = new Float32Array(nv * 3);
  const skin = list[0] && list[0].attributes.skinIndex, si = skin ? new Uint16Array(nv * 4) : null, sw = skin ? new Float32Array(nv * 4) : null;
  const idx = nv > 65535 ? new Uint32Array(ni) : new Uint16Array(ni);
  let o = 0, oi = 0;
  for (const g of list) {
    const c = g.attributes.position.count;
    pos.set(g.attributes.position.array, o * 3);
    if (g.attributes.normal) nor.set(g.attributes.normal.array, o * 3);
    if (g.attributes.uv) uv.set(g.attributes.uv.array, o * 2);
    if (g.attributes.color) col.set(g.attributes.color.array, o * 3); else col.fill(1, o * 3, (o + c) * 3);
    if (skin) { si.set(g.attributes.skinIndex.array, o * 4); sw.set(g.attributes.skinWeight.array, o * 4); }
    if (g.index) { const a = g.index.array; for (let i = 0; i < a.length; i++) idx[oi + i] = a[i] + o; oi += a.length; }
    else { for (let i = 0; i < c; i++) idx[oi + i] = i + o; oi += c; }
    o += c;
  }
  const r = new THREE.BufferGeometry();
  r.setAttribute('position', new THREE.BufferAttribute(pos, 3)); r.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
  r.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); r.setAttribute('color', new THREE.BufferAttribute(col, 3));
  if (skin) { r.setAttribute('skinIndex', new THREE.Uint16BufferAttribute(si, 4)); r.setAttribute('skinWeight', new THREE.BufferAttribute(sw, 4)); }
  r.setIndex(new THREE.BufferAttribute(idx, 1));
  r.computeBoundingSphere(); return r;
}
class Batch {
  constructor() { this.list = []; }
  add(g, color) { if (color !== undefined) colorize(g, color); this.list.push(g); return g; }
  box(x, y, z, sx, sy, sz, color, ry, rz) { const g = new THREE.BoxGeometry(sx, sy, sz); if (rz) g.rotateZ(rz); if (ry) g.rotateY(ry); g.translate(x, y, z); return this.add(g, color); }
  cyl(x, y, z, r0, r1, h, seg, color) { const g = new THREE.CylinderGeometry(r0, r1, h, seg); g.translate(x, y, z); return this.add(g, color); }
  ico(x, y, z, r, color, sy = 1, det = 0) { const g = new THREE.IcosahedronGeometry(r, det); g.scale(1, sy, 1); g.translate(x, y, z); return this.add(g, color); }
  sph(x, y, z, rx, ry, rz, color, seg = 8) { const g = new THREE.SphereGeometry(1, seg, Math.max(4, seg * 0.6 | 0)); g.scale(rx, ry, rz); g.translate(x, y, z); return this.add(g, color); }
  mesh(material, opt = {}) { if (!this.list.length) return null; const m = new THREE.Mesh(mergeGeos(this.list), material); m.matrixAutoUpdate = false; m.castShadow = !!opt.cast; m.receiveShadow = !!opt.receive; scene.add(m); return m; }
}
const vcMat = new THREE.MeshLambertMaterial({ vertexColors: true });
const vcPhong = new THREE.MeshPhongMaterial({ vertexColors: true, shininess: 70, specular: 0x555555 });
const dotTex = canvasTex(64, 64, g => { const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32); gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.45, 'rgba(255,255,255,.55)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 64, 64); });
