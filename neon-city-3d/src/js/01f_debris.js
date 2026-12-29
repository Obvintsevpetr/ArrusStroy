// ============================================================
// DEBRIS, FALLING PIECES, COLLAPSE, PARTICLES (smoke, dust, fire)
// ============================================================
const grow = (A, a, b, n) => { const U = A.updateRange; if (U.count > 0) { b = Math.max(b, (U.offset + U.count) / n - 1); a = Math.min(a, U.offset / n); } U.offset = a * n; U.count = (b - a + 1) * n; A.needsUpdate = true; }; // joins changes until the graphics card has taken them
const LITE = MEMSAFE ? .5 : 1, NDEB = [2200, 4000, 7000, 11000][QUAL] * LITE | 0, NGL = [300, 700, 1400, 2200][QUAL] * LITE | 0;
// a neat cube with a thin chamfer: 6 faces, 12 edges, 8 corners
const cubeGeo = QUAL < 2 ? new THREE.BoxGeometry(1, 1, 1) : (() => {
  const h = .5, c = .455, P = [], N = [], v = (x, y, z, n) => { P.push(x, y, z); N.push(...n); }, tri = (a, b, d, n) => { const u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], w = [d[0] - a[0], d[1] - a[1], d[2] - a[2]], k = (u[1] * w[2] - u[2] * w[1]) * n[0] + (u[2] * w[0] - u[0] * w[2]) * n[1] + (u[0] * w[1] - u[1] * w[0]) * n[2]; for (const q of k > 0 ? [a, b, d] : [a, d, b]) v(q[0], q[1], q[2], n); };
  const at = (ax, s, u, w) => { const r = [0, 0, 0]; r[ax] = s * h; r[(ax + 1) % 3] = u * c; r[(ax + 2) % 3] = w * c; return r; };
  for (let ax = 0; ax < 3; ax++) for (const s of [-1, 1]) { const n = [0, 0, 0]; n[ax] = s; const q = [at(ax, s, -1, -1), at(ax, s, 1, -1), at(ax, s, 1, 1), at(ax, s, -1, 1)]; tri(q[0], q[1], q[2], n); tri(q[0], q[2], q[3], n); }
  for (let ax = 0; ax < 3; ax++) for (const s of [-1, 1]) for (const t of [-1, 1]) { const b = (ax + 1) % 3, n = [0, 0, 0]; n[ax] = s * .7071; n[b] = t * .7071; const q = [at(ax, s, t, -1), at(ax, s, t, 1), at(b, t, 1, s), at(b, t, -1, s)]; tri(q[0], q[1], q[2], n); tri(q[0], q[2], q[3], n); }
  for (const x of [-1, 1]) for (const y of [-1, 1]) for (const z of [-1, 1]) tri([x * h, y * c, z * c], [x * c, y * h, z * c], [x * c, y * c, z * h], [x * .577, y * .577, z * .577]);
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3)); return g;
})();
const debMat = stdMat({ roughness: 0.93 }, { layer: M_CONCRETE, gain: 1.1 }), glassDebMat = stdMat({ color: 0x9fc4c8, roughness: 0.08, metalness: 0.3, transparent: true, opacity: 0.55 }, { detail: false });
const CUBE = [.09, .125, .25, .375, .5, .75, 1], cubeSize = s => { let b = CUBE[0]; for (const q of CUBE) if (Math.abs(q - s) < Math.abs(b - s)) b = q; return b; }, HPI = Math.PI / 2;
const PCELL = .5, piles = new Map(); // settled cubes by floor cell: they lie on each other and never disappear on their own
class DebrisPool {
  constructor(n, geo, material, glass) { this.n = n; this.glass = glass; this.m = new THREE.InstancedMesh(geo, material, n); this.m.frustumCulled = false; this.m.castShadow = !glass && QUAL >= 1; this.m.receiveShadow = true; this.i = 0; this.d = new Array(n).fill(null); this.act = new Set(); const z = new THREE.Matrix4().makeScale(0, 0, 0); for (let i = 0; i < n; i++) { this.m.setMatrixAt(i, z); if (!glass) this.m.setColorAt(i, _col.setHex(0xffffff)); } this.m.count = 0; scene.add(this.m); }
  add(x, y, z, vx, vy, vz, s, col) {
    if (!(isFinite(x + y + z + vx + vy + vz) && s > 0)) return; const i = this.i++ % this.n, g = this.glass; if (this.d[i]) this.lift(i); this.m.count = Math.max(this.m.count, i + 1); if (!g) s = cubeSize(s);
    this.d[i] = { x, y, z, vx, vy, vz, rx: R3(0, 6), ry: R3(0, 6), rz: R3(0, 6), wx: R3(-9, 9), wy: R3(-9, 9), wz: R3(-9, 9), sx: s, sy: g ? s * .03 : s, sz: g ? s * R3(.4, 1) : s, t: 0, k: null, hop: 0 };
    if (!g && col != null) { this.m.setColorAt(i, _col.setHex(col)); grow(this.m.instanceColor, i, i, 3); } this.act.add(i);
  }
  // take a cube off its pile; whatever lay on it falls down
  lift(i) { const p = this.d[i], key = p.k; if (!key) return; p.k = null; const L = piles.get(key), k = L ? L.indexOf(i) : -1; if (k < 0) return; const up = L.splice(k); if (!L.length) piles.delete(key); for (const j of up) if (j != i && this.d[j]) { const q = this.d[j]; q.k = null; q.t = 0; q.vy = -.1; q.hop = 9; this.act.add(j); } }
  free(i, vx = 0, vy = -.1, vz = 0) { const p = this.d[i]; this.lift(i); p.t = 0; p.hop = 0; p.vx = vx; p.vy = vy; p.vz = vz; if (vy > 1) { p.wx = R3(-7, 7); p.wy = R3(-7, 7); p.wz = R3(-7, 7); } this.act.add(i); }
  wake(x0, z0, x1, z1) { for (let i = 0; i < this.n; i++) { const p = this.d[i]; if (p && !this.act.has(i) && p.y > .6 && p.x > x0 && p.x < x1 && p.z > z0 && p.z < z1) this.free(i); } }
  blast(x, y, z, r) { let n = 0; for (let i = 0; i < this.n; i++) { const p = this.d[i]; if (!p || Math.abs(p.x - x) > r || Math.abs(p.z - z) > r || Math.abs(p.y - y) > r) continue; const dx = p.x - x, dy = p.y - y, dz = p.z - z, d = Math.hypot(dx, dy, dz) + .3; if (d > r) continue; if (n++ > 500) { if (!this.act.has(i)) this.free(i); continue; } const k = (1 - d / r) * 11 / (1 + p.sx); this.free(i, dx / d * k, Math.abs(dy) / d * k * .6 + k * .5, dz / d * k); } }
  step(dt) {
    if (!this.act.size) return; const d = this.d; let a = 1e9, b = -1;
    for (const i of this.act) {
      const p = d[i]; p.t += dt; p.vy -= 13 * dt; p.x += p.vx * dt; p.z += p.vz * dt; p.y += p.vy * dt; p.rx += p.wx * dt; p.ry += p.wy * dt; p.rz += p.wz * dt; if (i < a) a = i; if (i > b) b = i;
      if (p.vy < 0) {
        const w = cg(p.x, p.z) == 2 && !bridgeAt(p.x, p.z); if (w) { if (p.y < SEA_Y - 2) { this.act.delete(i); d[i] = null; _mx.makeScale(0, 0, 0); this.m.setMatrixAt(i, _mx); continue; } if (p.y < SEA_Y) { p.vy = Math.max(p.vy, -1.6); p.vx *= .9; p.vz *= .9; } }
        else {
          const f = floorAt(p.x, p.z, p.y), hs = p.sy / 2; let top = f, L = null, key = null;
          if (!this.glass && p.y < f + 4) { key = Math.floor(p.x / PCELL) + ',' + Math.floor(p.z / PCELL) + ',' + Math.round(f); L = piles.get(key); if (L && L.length) { const q = d[L[L.length - 1]]; if (q) top = Math.max(f, q.y + q.sy / 2); } }
          if (p.y - hs < top) {
            const imp = -p.vy; p.y = top + hs; p.vy = imp > 1.6 ? imp * (this.glass ? .15 : .26) : 0; p.vx *= .55; p.vz *= .55; p.wx *= .4; p.wy *= .4; p.wz *= .4;
            if (this.glass) { p.rx = p.rz = 0; p.wx = p.wz = 0; } else if (imp < 5) { p.rx += (Math.round(p.rx / HPI) * HPI - p.rx) * .6; p.rz += (Math.round(p.rz / HPI) * HPI - p.rz) * .6; }
            if (top - f > 1.1 && p.hop < 4 && !p.vy) { p.hop++; const A = R3(0, 6.28); p.vx = Math.cos(A) * 2; p.vz = Math.sin(A) * 2; p.vy = 1.6; }
            if (!p.vy && Math.abs(p.vx) + Math.abs(p.vz) < .35) { this.act.delete(i); if (!this.glass) { p.rx = Math.round(p.rx / HPI) * HPI; p.rz = Math.round(p.rz / HPI) * HPI; if (L) L.push(i); else piles.set(key, [i]); p.k = key; } }
          }
        }
      }
      if (p.t > 25) { p.vx = p.vz = 0; if (p.t > 40) this.act.delete(i); }
      _ed.set(p.rx, p.ry, p.rz); _q.setFromEuler(_ed); _pv.set(p.x, p.y, p.z); _sv.set(p.sx, p.sy, p.sz); _mx.compose(_pv, _q, _sv); this.m.setMatrixAt(i, _mx);
    }
    if (b >= 0) grow(this.m.instanceMatrix, a, b, 16);
  }
}
const _col = new THREE.Color(), _eu = new THREE.Euler(), _ed = new THREE.Euler(0, 0, 0, 'YXZ'), _q = new THREE.Quaternion(), _pv = new THREE.Vector3(), _sv = new THREE.Vector3(), _mx = new THREE.Matrix4();
const rocks = new DebrisPool(NDEB, cubeGeo, debMat, false), shards = new DebrisPool(NGL, new THREE.BoxGeometry(1, 1, 1), glassDebMat, true);
function addDebris(x, y, z, vx, vy, vz, s, col, glass) { (glass ? shards : rocks).add(x, y, z, vx, vy, vz, s, col); }
// rigid wall / floor fragments
const pieces = [];
function addPiece(b, g, x, y, z, sx, sy, sz, n) {
  g.translate(-x, -y, -z); g.computeBoundingSphere(); const m = new THREE.Mesh(g, bldMat); m.castShadow = m.receiveShadow = true; m.position.set(x, y, z); scene.add(m);
  const out = Math.atan2(z - (b.z0 + b.z1) / 2, x - (b.x0 + b.x1) / 2), big = Math.max(sx, sy, sz); pieces.push({ m, b, vx: Math.cos(out) * R3(.2, 1.4), vy: 0, vz: Math.sin(out) * R3(.2, 1.4), w: new THREE.Vector3(R3(-1, 1), R3(-.4, .4), R3(-1, 1)).multiplyScalar(1.6 / Math.max(.8, big * .5)), hx: sx / 2, hy: sy / 2, hz: sz / 2, n, t: 0, rest: 0, tint: b.pv ? b.tint : b.style == ST_BRICK ? 0x7a3622 : 0x9a968e });
  if (pieces.length > [24, 46, 80, 120][QUAL] * LITE) { const p = pieces.shift(); crumble(p); killPiece(p); }
}
function killPiece(p) { scene.remove(p.m); p.m.geometry.dispose(); }
function crumble(p) { const s = p.m.position, k = Math.min(16, 5 + p.n * .02 | 0); for (let i = 0; i < k; i++) addDebris(s.x + R3(-p.hx, p.hx) * .8, s.y + R3(-p.hy, p.hy) * .6, s.z + R3(-p.hz, p.hz) * .8, R3(-.6, .6), 0, R3(-.6, .6), pick([.25, .25, .375, .5]), i % 2 ? p.tint : 0x9a968e); }
function shatter(p, sp) { const s = p.m.position, k = Math.min(26, 6 + p.n * .03 | 0); for (let i = 0; i < k; i++) addDebris(s.x + R3(-p.hx, p.hx), Math.max(.2, s.y + R3(-p.hy, p.hy)), s.z + R3(-p.hz, p.hz), R3(-3, 3), R3(.5, 3.5), R3(-3, 3), R3(.15, .6), Math.random() < .5 ? p.tint : 0x9a968e); for (let i = 0; i < 7; i++) smoke(s.x + R3(-p.hx, p.hx), .4, s.z + R3(-p.hz, p.hz), R3(-2, 2), R3(.3, 1.5), R3(-2, 2), 0xa89c8c, R3(1, 2), R3(1.6, 3.4), 1.6, .5); const q = clamp(1 - d2(s.x, s.z, player.x, player.z) / 80, 0, 1); sfx.rumble(q * .6); if (q > .6) shake = Math.max(shake, .3 * q); }
function stepPieces(dt) {
  for (let i = pieces.length - 1; i >= 0; i--) {
    const p = pieces[i], s = p.m.position; p.t += dt; if (p.rest) continue; // fallen walls stay where they fell
    p.vy -= 12 * dt; s.x += p.vx * dt; s.y += p.vy * dt; s.z += p.vz * dt; const wl = p.w.length(); if (wl > .001) { _q.setFromAxisAngle(_pv.copy(p.w).divideScalar(wl), wl * dt); p.m.quaternion.premultiply(_q); }
    // lowest corner
    let low = 1e9, lx = 0, lz = 0; for (let k = 0; k < 8; k++) { _pv.set(k & 1 ? p.hx : -p.hx, k & 2 ? p.hy : -p.hy, k & 4 ? p.hz : -p.hz).applyQuaternion(p.m.quaternion); if (_pv.y < low) { low = _pv.y; lx = _pv.x; lz = _pv.z; } }
    const h = floorAt(s.x + lx * .8, s.z + lz * .8, s.y + low + .3);
    if (s.y + low < h && p.vy < 0) {
      const sp = -p.vy; for (const q of peds) if (!q.dead && Math.abs(q.x - s.x) < p.hx + .8 && Math.abs(q.z - s.z) < p.hz + .8 && sp > 3) killPed(q, true, 0, 1);
      if (!player.dead && Math.abs(player.x - s.x) < p.hx + .5 && Math.abs(player.z - s.z) < p.hz + .5 && sp > 4 && player.y < s.y + 1) hurt(Math.min(70, sp * 4));
      if (sp > 8 && p.n > 30) shatter(p, sp); // the piece itself stays whole and keeps lying there
      s.y = h - low; p.vy = sp > 2 ? sp * .18 : 0; p.vx *= .6; p.vz *= .6; p.w.x += lz * sp * .12; p.w.z -= lx * sp * .12; p.w.multiplyScalar(.62); if (sp > 3) shatterLite(p);
      if (sp < 1.2 && p.w.length() < .5) p.rest = 1;
    }
    if (p.t > 14) p.rest = 1;
  }
}
function shatterLite(p) { const s = p.m.position; for (let i = 0; i < 4; i++) { addDebris(s.x + R3(-p.hx, p.hx), s.y, s.z + R3(-p.hz, p.hz), R3(-2, 2), R3(1, 3), R3(-2, 2), R3(.08, .25), p.tint); smoke(s.x + R3(-p.hx, p.hx), .3, s.z + R3(-p.hz, p.hz), R3(-1, 1), R3(.2, .8), R3(-1, 1), 0xa89c8c, R3(.6, 1.2), R3(1, 2), 1.2, .4); } }
// ---------------- collapse ----------------
const falling = [];
function subGeo(src, ranges) { let n = 0; for (const r of ranges) n += r[1]; const ix = new Uint32Array(n); let o = 0; for (const [s, c] of ranges) { ix.set(src.index.array.subarray(s, s + c), o); o += c; } const g = new THREE.BufferGeometry(); for (const k in src.attributes) g.setAttribute(k, src.attributes[k]); g.setIndex(new THREE.BufferAttribute(ix, 1)); g.boundingSphere = new THREE.Sphere(new THREE.Vector3(), 1e5); return g; }
// ---------------- the building comes apart into its own blocks ----------------
// Every piece is cut out of the real voxels (walls with their facade, floors, stairs, partitions), so whatever stood there lies in the pile.
// One draw call per storey: a texture holds place and turn of each piece, the vertex shader moves it.
const RBN = 2048, rbD = new Float32Array(RBN * 8), rbT = new THREE.DataTexture(rbD, 64, RBN / 32, THREE.RGBAFormat, THREE.FloatType); rbT.minFilter = rbT.magFilter = THREE.NearestFilter; rbT.needsUpdate = true;
const RB_V = 'attribute float pid; uniform highp sampler2D uPT; vec3 qr(vec4 q,vec3 v){ return v+2.*cross(q.xyz,cross(q.xyz,v)+q.w*v); }', RB_F = 'ivec2 pi_=ivec2(int(pid+.5)%32*2,int(pid+.5)/32); vec4 pA=texelFetch(uPT,pi_,0),pQ=texelFetch(uPT,pi_+ivec2(1,0),0);';
const rbMat = (() => { const m = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: .8 }); m.userData.uniforms = { uClip: { value: -99 }, uProd: PRODU, uPT: { value: rbT } }; return patchStd(m, Object.assign({}, FATTR, { id: 'rubble', vpars: FATTR.vpars + RB_V, vnormal: RB_F + ' objectNormal=qr(pQ,objectNormal);', vmain: FATTR.vmain + ' transformed=qr(pQ,position*pA.w)+pA.xyz;' })); })();
const rbDepth = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking }); rbDepth.onBeforeCompile = sh => { sh.uniforms.uPT = { value: rbT }; sh.vertexShader = sh.vertexShader.replace('#include <common>', '#include <common>\n' + RB_V).replace('#include <begin_vertex>', `#include <begin_vertex>\n${RB_F} transformed=qr(pQ,position*pA.w)+pA.xyz;`); };
const rbFree = []; for (let i = RBN - 1; i >= 0; i--) rbFree.push(i); const rbSets = [], rbAct = new Set(), NRUB = [130, 280, 480, 760][QUAL] * LITE | 0; let rbDirty = false;
function rbWrite(p) { const o = p.i * 8; rbD[o] = p.x; rbD[o + 1] = p.y; rbD[o + 2] = p.z; rbD[o + 3] = 1; rbD[o + 4] = p.q.x; rbD[o + 5] = p.q.y; rbD[o + 6] = p.q.z; rbD[o + 7] = p.q.w; rbDirty = true; }
// oldest pile: written into plain geometry, its places in the texture become free again. It looks the same and stays for good
function rbBake(S) {
  const v = new THREE.Vector3(), by = new Map(S.P.map(p => [p.i, p])); for (const m of S.meshes) { const g = m.geometry, A = g.attributes.position, N = g.attributes.normal, I = g.attributes.pid; for (let i = 0; i < A.count; i++) { const p = by.get(I.getX(i)); if (!p) continue; v.fromBufferAttribute(A, i).applyQuaternion(p.q); A.setXYZ(i, v.x + p.x, v.y + p.y, v.z + p.z); v.fromBufferAttribute(N, i).applyQuaternion(p.q); N.setXYZ(i, v.x, v.y, v.z); } A.needsUpdate = N.needsUpdate = true; g.deleteAttribute('pid'); m.material = bldMat; m.customDepthMaterial = undefined; }
  for (const p of S.P) { rbAct.delete(p); rbFree.push(p.i); } S.P = []; S.baked = true;
}
function pileOf(b) { const m = 12, x0 = Math.floor(b.x0 - m), z0 = Math.floor(b.z0 - m), nx = Math.ceil(b.x1 + m) - x0, nz = Math.ceil(b.z1 + m) - z0; return { x0, z0, nx, nz, H: new Float32Array(nx * nz) }; } // heights above the ground, 1 m cells
const pileH = (P, x, z) => { const i = Math.floor(x - P.x0), k = Math.floor(z - P.z0); return i < 0 || k < 0 || i >= P.nx || k >= P.nz ? 0 : P.H[i + k * P.nx]; };
const pileSm = (P, x, z) => { const u = x - .5, v = z - .5, i = Math.floor(u), k = Math.floor(v), a = u - i, c = v - k; return lerp(lerp(pileH(P, i, k), pileH(P, i + 1, k), a), lerp(pileH(P, i, k + 1), pileH(P, i + 1, k + 1), a), c); };
function pileAt(x, z) { let h = null; for (const b of outDead) { const P = b.pile; if (x < P.x0 || z < P.z0 || x > P.x0 + P.nx || z > P.z0 + P.nz) continue; const q = pileSm(P, x, z); if (q > .15) h = Math.max(h ?? -1e9, rbGround(b, x, z) + q); } return h; }
const rbGround = (b, x, z) => { if (b.out) return terrH(x, z); const t = inGrid(x, z) ? groundH(x, z) : terrH(x, z); return t; };
// cuts the building into pieces: small houses into 1-2 m lumps, towers into 6 m ones
function planPieces(b) {
  const S = [5, 6, 8, 10, 12, 16, 20, 24]; let s = 24; for (const q of S) if (Math.ceil(b.nx / q) * Math.ceil(b.nz / q) * Math.ceil(b.ny / q) * (b.nx > 60 ? .8 : .6) <= NRUB) { s = q; break; }
  const L = [], nx = Math.ceil(b.nx / s), nz = Math.ceil(b.nz / s), ny = Math.ceil(b.ny / s), tot = nx * nz * ny, keep = Math.min(1, NRUB * 1.15 / (tot * .8));
  for (let y = 0; y < ny; y++) { const l = { y0: y * s, y1: Math.min(b.ny, y * s + s) - 1, box: [], P: [], buf: null, due: null, done: false, b }; for (let z = 0; z < nz; z++) for (let x = 0; x < nx; x++) { const edge = x == 0 || z == 0 || x == nx - 1 || z == nz - 1; if (Math.random() > (edge ? Math.min(1, keep * 1.7) : keep * .8)) continue; l.box.push([x * s, z * s, Math.min(b.nx, x * s + s) - 1, Math.min(b.nz, z * s + s) - 1]); } L.push(l); }
  return L;
}
function cutPiece(b, l, B) { // one box of voxels -> loose pieces: hollow boxes fall apart into walls and floors
  const [X0, Z0, X1, Z1] = B; emitPiece(b, l, X0, l.y0, Z0, X1 - X0 + 1, l.y1 - l.y0 + 1, Z1 - Z0 + 1, readBox(b, X0, l.y0, Z0, X1, l.y1, Z1).slice(), b.h < 45 ? 3 : 0);
}
function emitPiece(b, l, X0, Y0, Z0, nx, ny, nz, A, dep) {
  let n = 0, gl = 0, a0 = 99, a1 = -1, b0 = 99, b1 = -1, c0 = 99, c1 = -1, i = 0, mv = 0;
  for (let y = 0; y < ny; y++) for (let z = 0; z < nz; z++) for (let x = 0; x < nx; x++) { const v = A[i++]; if (v == V_GLASS) gl++; if (!v || v == V_GONE || v == V_GLASS) continue; n++; mv = v; if (x < a0) a0 = x; if (x > a1) a1 = x; if (y < b0) b0 = y; if (y > b1) b1 = y; if (z < c0) c0 = z; if (z > c1) c1 = z; }
  if (n < 5) return;
  if (dep && n > 60 && n < (a1 - a0 + 1) * (b1 - b0 + 1) * (c1 - c0 + 1) * .45) { // the fullest flat layer comes off as a plate
    const cx = new Int32Array(nx), cy = new Int32Array(ny), cz = new Int32Array(nz); i = 0; for (let y = 0; y < ny; y++) for (let z = 0; z < nz; z++) for (let x = 0; x < nx; x++) { const v = A[i++]; if (v && v != V_GONE) { cx[x]++; cy[y]++; cz[z]++; } }
    let bs = 0, ax = 0, at = 0; const ex = a1 - a0 + 1, ey = b1 - b0 + 1, ez = c1 - c0 + 1; for (let x = a0; x <= a1; x++) { const q = cx[x] / (ey * ez); if (q > bs) { bs = q; ax = 0; at = x; } } for (let y = b0; y <= b1; y++) { const q = cy[y] / (ex * ez); if (q > bs) { bs = q; ax = 1; at = y; } } for (let z = c0; z <= c1; z++) { const q = cz[z] / (ex * ey); if (q > bs) { bs = q; ax = 2; at = z; } }
    const pn = ax == 0 ? cx[at] : ax == 1 ? cy[at] : cz[at]; if (bs > .35 && n - pn > 12) { const P = new Uint8Array(A.length); i = 0; for (let y = 0; y < ny; y++) for (let z = 0; z < nz; z++) for (let x = 0; x < nx; x++, i++) if ((ax == 0 ? x : ax == 1 ? y : z) == at) { P[i] = A[i]; A[i] = 0; } emitPiece(b, l, X0, Y0, Z0, nx, ny, nz, P, 0); emitPiece(b, l, X0, Y0, Z0, nx, ny, nz, A, dep - 1); return; }
  }
  if (!rbFree.length) { const o = rbSets.find(s => !s.baked && s.b !== b && s.b.dead); if (o) rbBake(o); if (!rbFree.length) return; }
  const px = a1 - a0 + 1, py = b1 - b0 + 1, pz = c1 - c0 + 1, P = new Uint8Array((px + 2) * (py + 2) * (pz + 2)).fill(V_GONE); for (let y = 0; y < py; y++) for (let z = 0; z < pz; z++) for (let x = 0; x < px; x++) { const v = A[x + a0 + nx * (z + c0 + nz * (y + b0))]; P[x + 1 + (px + 2) * (z + 1 + (pz + 2) * (y + 1))] = v == V_GLASS || !v ? V_GONE : v; }
  const q = meshVoxels(b, P, px, py, pz, X0 + a0, Y0 + b0, Z0 + c0, 'q'); if (!q.nv) return; const x = b.x0 + (X0 + a0 + px / 2) * VX, y = b.by + (Y0 + b0 + py / 2) * VX, z = b.z0 + (Z0 + c0 + pz / 2) * VX;
  for (let k = 0; k < q.p.length; k += 3) { q.p[k] -= x; q.p[k + 1] -= y; q.p[k + 2] -= z; } const id = rbFree.pop(); l.buf = l.buf || new QuadBuf(); l.pid = l.pid || []; for (let k = 0; k < q.nv; k++) l.pid.push(id); l.buf.join(q);
  l.P.push({ i: id, b, x, y, z, vx: 0, vy: 0, vz: 0, q: new THREE.Quaternion(), w: new THREE.Vector3(R3(-1, 1), R3(-.5, .5), R3(-1, 1)), hx: px * VX / 2, hy: py * VX / 2, hz: pz * VX / 2, vol: n * VX ** 3, gl, mv, t: 0, st: 0, hit: 0 });
}
function stepCut(ms) { const t0 = performance.now(); for (const b of falling) for (const l of b.col.order) { if (l.done) continue; while (l.box.length) { cutPiece(b, l, l.box.pop()); if (performance.now() - t0 > ms) return; } l.done = true; } }
function releaseLayer(b, l) { // the storey is crushed: its pieces start to move
  const c = b.col; l.out = true; if (!l.buf) return; const g = l.buf.geo(); g.setAttribute('pid', new THREE.BufferAttribute(new Float32Array(l.pid), 1)); l.buf = l.pid = null; g.boundingSphere = new THREE.Sphere(new THREE.Vector3(b.cx, b.by, b.cz), 1e4);
  const m = new THREE.Mesh(g, rbMat); m.customDepthMaterial = rbDepth; m.castShadow = m.receiveShadow = true; m.matrixAutoUpdate = false; m.frustumCulled = false; scene.add(m); c.set.meshes.push(m); const R0 = Math.max(b.x1 - b.x0, b.z1 - b.z0) / 2;
  for (const p of l.P) { const dx = p.x - b.cx, dz = p.z - b.cz, d = Math.hypot(dx, dz) || 1, e = d / R0, sp = R3(.4, 1) * (e > .55 ? 2.2 + c.v * .32 : 1.1); p.y -= l.due; p.vx = dx / d * sp * e + R3(-.7, .7); p.vz = dz / d * sp * e + R3(-.7, .7); p.vy = -c.v * R3(.2, .8) + (e > .7 ? R3(0, 2) : 0); p.w.multiplyScalar(R3(.6, 2.6) / Math.max(1, Math.max(p.hx, p.hy, p.hz) * .8)); rbWrite(p); rbAct.add(p); c.set.P.push(p);
    const cube = QUAL ? 2 : 1; for (let k = 0; k < cube; k++) addDebris(p.x + R3(-p.hx, p.hx), p.y + R3(-p.hy, p.hy), p.z + R3(-p.hz, p.hz), p.vx + R3(-2, 2), p.vy + R3(0, 4), p.vz + R3(-2, 2), .25, debrisColor(b, p.mv)); if (p.gl > 10) for (let k = 0; k < 2; k++) addDebris(p.x, p.y, p.z, p.vx * 1.3 + R3(-3, 3), R3(-2, 3), p.vz * 1.3 + R3(-3, 3), R3(.12, .4), null, true); }
}
const _rm = new THREE.Matrix4(), _qt = new THREE.Quaternion(), _qb = new THREE.Quaternion(), UPS = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]].map(a => new THREE.Vector3(...a));
const rbExt = (p, q) => { const e = _rm.makeRotationFromQuaternion(q).elements; return [Math.abs(e[0]) * p.hx + Math.abs(e[4]) * p.hy + Math.abs(e[8]) * p.hz, Math.abs(e[1]) * p.hx + Math.abs(e[5]) * p.hy + Math.abs(e[9]) * p.hz, Math.abs(e[2]) * p.hx + Math.abs(e[6]) * p.hy + Math.abs(e[10]) * p.hz]; };
function stepRubble(dt) {
  let snd = 0; for (const p of rbAct) {
    const b = p.b, P = b.pile, c = b.col; p.t += dt;
    if (p.st == 2) { const u = Math.min(1, (p.k += dt * 3.5)); p.q.copy(p.qa).slerp(p.qz, u); p.y = lerp(p.ya, p.yz, u); rbWrite(p); if (u == 1) rbAct.delete(p); continue; }
    p.vy -= 13 * dt; const wet = p.y < SEA_Y && terrH(p.x, p.z) < SEA_Y - .6 && !inGrid(p.x, p.z); if (wet) { p.vy = Math.max(p.vy, -5); p.vx *= .97; p.vz *= .97; } p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; const wl = p.w.length(); if (wl > .01) p.q.premultiply(_q.setFromAxisAngle(_pv.copy(p.w).divideScalar(wl), wl * dt));
    const e = rbExt(p, p.q), g0 = rbGround(b, p.x, p.z), ins = c && !b.dead && p.x > b.x0 && p.x < b.x1 && p.z > b.z0 && p.z < b.z1, fr = ins ? c.fy : -1e9, g = Math.max(g0 + pileH(P, p.x, p.z), fr), low = p.y - e[1] * .82;
    if (low < g && p.vy < 0) {
      const imp = -p.vy; p.y = g + e[1] * .82;
      if (fr >= g - .01 && c.v > 1 && c.fy > b.by + 2) { p.vy = -c.v * .9; p.w.multiplyScalar(.9); } // rides down on the storeys that still stand
      else {
        if (imp > 5) { if (snd < 3) { snd++; smoke(p.x, g + .5, p.z, R3(-3, 3), R3(.4, 2), R3(-3, 3), 0xa89c8c, R3(1.2, 2.4), R3(1.6, 4), 1.6, .5); } if (Math.random() < .5) addDebris(p.x + R3(-e[0], e[0]), g + .3, p.z + R3(-e[2], e[2]), R3(-3, 3), R3(1, 4), R3(-3, 3), .25, debrisColor(b, p.mv)); for (const q of peds) if (!q.dead && Math.abs(q.x - p.x) < e[0] + .5 && Math.abs(q.z - p.z) < e[2] + .5) killPed(q, true, 0, 1); if (!player.dead && Math.abs(player.x - p.x) < e[0] + .4 && Math.abs(player.z - p.z) < e[2] + .4 && player.y < p.y + e[1] && player.y > p.y - e[1] - 2) hurt(Math.min(60, imp * 4)); }
        const sl = 1.6, gx = pileH(P, p.x + sl, p.z) - pileH(P, p.x - sl, p.z), gz = pileH(P, p.x, p.z + sl) - pileH(P, p.x, p.z - sl); p.vx = p.vx * .6 - gx * (gx * gx > 1 ? .9 : .2); p.vz = p.vz * .6 - gz * (gz * gz > 1 ? .9 : .2); p.vy = imp > 4 ? imp * .14 : 0; p.w.multiplyScalar(.55); p.w.x += R3(-.4, .4) * Math.min(1, imp * .1); p.w.z += R3(-.4, .4) * Math.min(1, imp * .1); p.hit++;
        const cap = b.pileM, hi = g - g0, st = Math.max(Math.abs(gx), Math.abs(gz)); if (p.hit < 12 && (hi > cap * .8 || st > 2.2)) { const dx = p.x - b.cx, dz = p.z - b.cz, d = Math.hypot(dx, dz) || 1, q = st > .8 ? 1 / Math.hypot(gx, gz) : 0; p.vx += (dx / d * .7 - gx * q) * 1.8; p.vz += (dz / d * .7 - gz * q) * 1.8; p.vy = Math.max(p.vy, 1.6); } // too steep to lie here: tumbles down the slope
        else if (p.hit > 8 || imp < 2.4 && Math.abs(p.vx) + Math.abs(p.vz) < 1.2) { // comes to rest on its nearest side, slightly askew
          let bi = 0, bd = -9; const mh = Math.max(p.hx, p.hy, p.hz); UPS.forEach((u, k) => { const d = _pv.copy(u).applyQuaternion(p.q).y + 1.9 * (1 - (k < 2 ? p.hx : k < 4 ? p.hy : p.hz) / mh); if (d > bd) { bd = d; bi = k; } }); const up = _pv.copy(UPS[bi]).applyQuaternion(p.q), tl = .06 + .2 * Math.random(), ta = R3(0, 6.28), tu = new THREE.Vector3(Math.cos(ta) * tl, 1, Math.sin(ta) * tl).normalize(); p.qa = p.q.clone(); p.qz = _qb.setFromUnitVectors(up, tu).multiply(p.q).clone(); p.k = 0; p.st = 2; p.ya = p.y;
          const E = rbExt(p, p.qz), th = clamp(p.vol / (4 * E[0] * E[2]) * 1.7, .2, E[1] * 1.7); p.yz = g + Math.max(th * .5, E[1] * .74); for (let k = Math.floor(p.z - E[2] * .75); k <= p.z + E[2] * .75; k++) for (let i = Math.floor(p.x - E[0] * .75); i <= p.x + E[0] * .75; i++) { const I = i - P.x0, K = k - P.z0; if (I < 0 || K < 0 || I >= P.nx || K >= P.nz) continue; const o = I + K * P.nx; P.H[o] = Math.min(b.pileM, Math.max(P.H[o], g - g0 + th * R3(.8, 1.1))); } P.ch = true;
        }
      }
    }
    if (p.t > 26 && p.st != 2) { rbAct.delete(p); } rbWrite(p);
  }
  if (rbDirty) { rbDirty = false; rbT.needsUpdate = true; }
  for (const S of rbSets) if (S.b.dead && S.b.pile.ch && !S.P.some(p => rbAct.has(p))) { S.b.pile.ch = false; applyPile(S.b); }
}
function rbBlast(x, y, z, r) { for (const S of rbSets) if (!S.baked) for (const p of S.P) { const dx = p.x - x, dy = p.y - y, dz = p.z - z, d = Math.hypot(dx, dy, dz); if (d > r + 1) continue; const k = (1 - d / (r + 1.5)) * 13 / (1 + p.vol * .22); p.st = 0; p.t = 0; p.hit = 3; p.vx = dx / (d + .3) * k; p.vz = dz / (d + .3) * k; p.vy = 1 + k * .7; p.w.set(R3(-2, 2), R3(-1, 1), R3(-2, 2)).multiplyScalar(k * .12); rbAct.add(p); } }
// the pile becomes walkable ground
function applyPile(b) { if (b.out) { if (!outDead.includes(b)) outDead.push(b); return; } const P = b.pile; for (let z = P.z0 * CR; z < (P.z0 + P.nz) * CR; z++) for (let x = P.x0 * CR; x < (P.x0 + P.nx) * CR; x++) { if (x < 0 || z < 0 || x >= CWX || z >= CWZ) continue; const i = z * CWX + x, own = bldGrid[i] == b.id, h = pileSm(P, (x + .5) / CR, (z + .5) / CR); if (CG[i] == 0 || CG[i] == 5 || CG[i] == 4 && own) { CG[i] = h > .3 ? 5 : 0; HG[i] = h > .3 ? Math.round(h * 4) : 0; } if (own) bldGrid[i] = 0; } }
function startCollapse(b, y, f, remote) {
  if (b.col || b.dead || b.keep) return; y = b.float || b.pv ? 0 : y; const cyc = Math.floor(y / CH), grp = new THREE.Group(), bm = mkBldMat(), low1 = b.float || b.pv ? 0 : Math.max(1, cyc); scene.add(grp);
  for (let i = chunkQ.length - 1; i >= 0; i--) if (chunkQ[i].b === b) { chunkQset.delete(chunkQ[i].id); chunkQ.splice(i, 1); }
  const yc = low1 * CH * VX, rs = []; const low = [];
  for (const [k, l] of [...b.shell]) if ((k >> 10) >= low1) for (const s of l) rs.push(s);
  if (rs.length) { const m = new THREE.Mesh(subGeo(b.sm.geometry, rs), bm); m.castShadow = m.receiveShadow = true; m.frustumCulled = false; grp.add(m); }
  for (const k of [...b.shell.keys()]) if ((k >> 10) >= low1) hideShell(b, k);
  for (const [k, m] of b.meshes) if (m) { if ((k >> 10) >= low1) { scene.remove(m); m.material = bm; m.matrixAutoUpdate = true; m.frustumCulled = false; grp.add(m); } else low.push([k, m]); }
  const by = new Map(); for (const d of b.deco) { if (d.y - b.by >= yc - .5) { if (!by.has(d.mesh)) by.set(d.mesh, []); by.get(d.mesh).push([d.s, d.n]); } }
  for (const [mesh, r] of by) { const m = new THREE.Mesh(subGeo(mesh.geometry, r), mesh.material); m.castShadow = true; m.frustumCulled = false; if (mesh.customDepthMaterial) m.customDepthMaterial = mesh.customDepthMaterial; grp.add(m); }
  for (const d of b.deco) killDeco(d); b.deco = [];
  for (const s of b.signs) { if (s.position.y - b.by >= yc) { scene.remove(s); grp.add(s); } else scene.remove(s); } b.signs = [];
  if (typeof breakRooms == 'function') breakRooms(b, b.cx, b.by + yc, b.cz, 1e3);
  const fx = f ? (f[1] + f[3]) - (f[0] + f[2]) : 0, fz = f ? (f[2] + f[3]) - (f[0] + f[1]) : 0, l = Math.hypot(fx, fz) || 1, L = planPieces(b), lowL = L.filter(q => q.y0 * VX < yc).reverse(), upL = L.filter(q => q.y0 * VX >= yc), gr = b.float ? Math.max(SEA_Y, terrH(b.cx, b.cz)) - b.by : 0;
  b.pile = pileOf(b); b.pileM = clamp(b.h * .2, 1.3, 13); const set = { b, meshes: [], P: [] }; rbSets.push(set);
  b.col = { grp, bm, yc, gr, off: 0, v: 0, t: 0, ax: fz / l, az: -fx / l, tilt: 0, lay: low1 - 1, low, lowL, upL, order: lowL.concat(upL), set, cx: b.cx, cz: b.cz, fy: b.by + yc, hh: b.float ? 0 : clamp(b.h * .05, .4, 8), rub: 0 }; falling.push(b); dmgStats.collapsed++;
  const far = d2(b.cx, b.cz, player.x, player.z), q = clamp(1 - far / (b.h > 60 ? 420 : 160), .08, 1); sfx.collapse(q); for (const q of [rocks, shards]) q.wake(b.x0 - 1.5, b.z0 - 1.5, b.x1 + 1.5, b.z1 + 1.5); for (const p of pieces) if (p.m.position.x > b.x0 - 1 && p.m.position.x < b.x1 + 1 && p.m.position.z > b.z0 - 1 && p.m.position.z < b.z1 + 1) p.rest = 0; panic(b.cx, b.cz, 90);
  if (far < (b.h > 60 ? 600 : 130)) big('ОБРУШЕНИЕ', '', '#ffb45a', 2); if (b.onBreak) b.onBreak();
  if (!b.float && b.out) for (const q of blds) if (q.float && !q.col && !q.dead && b.x0 < q.x1 + 6 && b.x1 > q.x0 - 6 && b.z0 < q.z1 && b.z1 > q.z0) later(1.2 + Math.random(), () => startCollapse(q, 0, null, true)); // sky bridges fall with their tower
  if (!remote && typeof netCollapse == 'function') netCollapse(b, y);
}
function stepCollapse(dt) {
  if (falling.length) stepCut(falling.some(b => b.col.order.some(l => l.due !== null && !l.out)) ? 9 : QUAL >= 2 ? 7 : 5);
  for (let i = falling.length - 1; i >= 0; i--) {
    const b = falling[i], c = b.col, W = b.x1 - b.x0, D = b.z1 - b.z0, tall = b.h > 60; c.t += dt; c.v = Math.min(tall ? 34 : 24, c.v + (c.t < .5 ? 2 : 8.5) * dt); c.off += c.v * dt; c.tilt = Math.min(.2, c.tilt + dt * .035 * Math.min(2, c.t));
    const gnd = c.gr + c.hh * Math.min(1, c.off / Math.max(8, b.h * .6)), front = Math.max(gnd, c.yc - c.off); c.fy = b.by + front; c.bm.userData.uniforms.uClip.value = b.by + front;
    c.grp.quaternion.setFromAxisAngle(_pv.set(c.ax, 0, c.az), c.tilt); const Yc = b.by + c.yc; _pv.set(c.cx, Yc, c.cz).applyQuaternion(c.grp.quaternion); c.grp.position.set(c.cx - _pv.x + Math.sin(c.t * 21) * .05, Yc - _pv.y - c.off, c.cz - _pv.z + Math.cos(c.t * 17) * .05);
    // the storeys below are crushed one by one, then the falling part breaks from its underside
    while (c.lay >= 0 && front < c.lay * CH * VX + 5) { for (const [k, m] of c.low) if (m && (k >> 10) == c.lay) { scene.remove(m); m.geometry.dispose(); } for (const k of [...b.shell.keys()]) if ((k >> 10) == c.lay) hideShell(b, k); for (const l of c.lowL) if (l.due === null && l.y1 >= c.lay * CH) l.due = 0; c.lay--; }
    if (c.lay < 0) for (const l of c.upL) if (l.due === null && l.y0 * VX - c.off < front + .4) l.due = c.off;
    for (const l of c.order) if (l.due !== null && !l.out && l.done) releaseLayer(b, l);
    const near = d2(c.cx, c.cz, player.x, player.z), big1 = clamp(Math.max(W, D) / 22, .45, 2.2), per = Math.ceil((QUAL >= 2 ? 16 : 8) * dt * 30 * Math.min(1, big1 + .2)), wy = b.by + front, falls = b.float && c.off < b.h - c.gr;
    for (let k = 0; k < per; k++) { const s = Math.random() * 4 | 0, u = Math.random(); const x = s == 0 ? b.x0 : s == 1 ? b.x1 : b.x0 + u * W, z = s == 2 ? b.z0 : s == 3 ? b.z1 : b.z0 + u * D, nx = s == 0 ? -1 : s == 1 ? 1 : 0, nz = s == 2 ? -1 : s == 3 ? 1 : 0, sp = R3(3, 11) * Math.min(1, c.v / 10 + .2) * big1; smoke(x + nx, (b.float ? Math.max(wy, b.by - c.off) : wy) + R3(-1, 2.5), z + nz, nx * sp + R3(-1, 1), R3(-1, 1.5), nz * sp + R3(-1, 1), pick([0xb0a596, 0x9c9184, 0xc0b6a8]), R3(2.4, 5) * big1, R3(4, 9), 1.9 * big1, .62); if (k % 4 == 0) addDebris(x + nx * .5, wy + R3(0, 3), z + nz * .5, nx * R3(1, 9), R3(-2, 4), nz * R3(1, 9), .25, debrisColor(b, b.pv ? b.mainV || V_TWOOD : V_WALL)); if (k % 5 == 0 && !b.pv) addDebris(x, wy + R3(0, 3), z, nx * R3(2, 8), R3(0, 3), nz * R3(2, 8), R3(.1, .3), null, true); }
    if (front < c.gr + 4 && !falls) for (let k = 0; k < per * .7; k++) { const a = Math.random() * 6.28, sp = R3(5, 14) * big1 * Math.max(.1, 1 - c.rub * .3); smoke(c.cx + Math.cos(a) * W * .5, b.by + c.gr + R3(.3, 2), c.cz + Math.sin(a) * D * .5, Math.cos(a) * sp, R3(.1, 1.2), Math.sin(a) * sp, pick([0xb0a596, 0xa09488]), R3(3, 6) * big1, R3(6, 13), 1.5, .5); }
    const rg = tall ? 260 : 140; if (near < rg) shake = Math.max(shake, .75 * (1 - near / rg)); if (near < 60) dustVeil = Math.min(1, dustVeil + dt * .35 * (1 - near / 60)); if (front <= gnd + .1) c.rub += dt;
    const lowY = front < c.gr + 9;
    for (const p of peds) if (!p.dead && lowY && p.x > b.x0 - 3 && p.x < b.x1 + 3 && p.z > b.z0 - 3 && p.z < b.z1 + 3 && Math.abs((p.y || 0) - b.by) < b.h + 2 && !b.float) killPed(p, true, p.x - c.cx, p.z - c.cz);
    if (!b.float) for (const q of cars) if (!q.wreck && q.x > b.x0 - 4 && q.x < b.x1 + 4 && q.z > b.z0 - 4 && q.z < b.z1 + 4 && front < 7 && (q.y || 0) < wy + 4 && q.type != 'tank') q.hp -= 200 * dt;
    if (!player.dead && !b.float && player.x > b.x0 - 2 && player.x < b.x1 + 2 && player.z > b.z0 - 2 && player.z < b.z1 + 2 && wy < player.y + 3 && player.y < b.by + b.h) hurt((player.car && player.car.type == 'tank' ? 5 : 60) * dt * 2);
    if (c.off > b.h - c.gr + 4 && c.order.every(l => l.out)) {
      scene.remove(c.grp); c.grp.traverse(o => { if (o.isMesh && o.geometry.boundingSphere && o.geometry.boundingSphere.radius < 1e4) o.geometry.dispose(); }); c.bm.dispose(); b.dead = true; b.chunks.clear(); b.meshes.clear(); c.order = c.lowL = c.upL = null; falling.splice(i, 1); applyPile(b); if (!b.out) roofFill(b.x0, b.z0, b.x1, b.z1, 0); b.pile.ch = true; if (!b.out) onBldDead(b); if (b.float) { splashFx(c.cx, c.cz, 60, 4); sfx.splash(1); }
      if (player.y > 0 && player.x > b.x0 && player.x < b.x1 && player.z > b.z0 && player.z < b.z1) player.grounded = false;
    }
  }
}
// ---------------- particles: one draw call, lit smoke with a noise texture ----------------
const NPART = [500, 1000, 2200, 3200][QUAL];
const PT = { p: new Float32Array(NPART * 3), c: new Float32Array(NPART * 4), s: new Float32Array(NPART * 4), d: new Array(NPART).fill(null), i: 0, n: 0 };
const smokeTex = canvasTex(256, 256, g => { const id = g.createImageData(256, 256), v = (x, y, n, s) => { const X = Math.floor(x * n), Y = Math.floor(y * n), u = x * n - X, w = y * n - Y, a = u * u * (3 - 2 * u), b = w * w * (3 - 2 * w); return lerp(lerp(ih(X, Y, s), ih(X + 1, Y, s), a), lerp(ih(X, Y + 1, s), ih(X + 1, Y + 1, s), a), b); }; for (let ty = 0; ty < 2; ty++) for (let tx = 0; tx < 2; tx++) for (let y = 0; y < 128; y++) for (let x = 0; x < 128; x++) { const u = x / 128, w = y / 128, s = tx + ty * 2 + 3, n = v(u, w, 4, s) * .5 + v(u, w, 9, s + 9) * .28 + v(u, w, 21, s + 20) * .15 + v(u, w, 44, s + 31) * .07; const r = Math.hypot(u - .5, w - .5) * 2, a = clamp((1 - r) * 1.7 + (n - .5) * 1.5 - .15, 0, 1) * clamp((1 - r) * 4, 0, 1), i = ((ty * 128 + y) * 256 + tx * 128 + x) * 4; id.data[i] = clamp(n * 1.5 - .1, 0, 1) * 255; id.data[i + 1] = v(u + .06, w - .06, 4, s) * 255; id.data[i + 2] = 0; id.data[i + 3] = a * a * 255; } g.putImageData(id, 0, 0); });
smokeTex.encoding = THREE.LinearEncoding;
const ptGeo = new THREE.BufferGeometry(); ptGeo.setAttribute('position', new THREE.BufferAttribute(PT.p, 3).setUsage(THREE.DynamicDrawUsage)); ptGeo.setAttribute('aC', new THREE.BufferAttribute(PT.c, 4).setUsage(THREE.DynamicDrawUsage)); ptGeo.setAttribute('aS', new THREE.BufferAttribute(PT.s, 4).setUsage(THREE.DynamicDrawUsage));
const ptMat = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, toneMapped: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, uniforms: Object.assign({ tS: { value: smokeTex }, uH: { value: 600 }, sunC: { value: new THREE.Color() } }, G),
  vertexShader: `attribute vec4 aC,aS; varying vec4 vC,vS; varying float vZ; varying vec3 vW; uniform float uH; void main(){ vC=aC; vS=aS; vW=position; vec4 m=modelViewMatrix*vec4(position,1.); vZ=-m.z; gl_Position=projectionMatrix*m; gl_PointSize=min(uH*1.4,aS.x*uH*projectionMatrix[1][1]*.5/max(.2,-m.z)); }`,
  fragmentShader: `precision highp float; precision highp sampler2DArray;
#define HM_STEPS 6
${GLSL_NOISE}${GLSL_WORLD} uniform sampler2D tS; uniform vec3 uAmb,sunC; varying vec4 vC,vS; varying float vZ; varying vec3 vW;
void main(){ vec2 q=gl_PointCoord-.5; float kind=vS.z; if(kind>.5){ float r=length(q)*2.; float a=pow(max(0.,1.-r),kind>1.5?1.6:2.5)*vC.a; if(kind>1.5){ vec2 u=q; float c=cos(vS.y),s=sin(vS.y); u=mat2(c,-s,s,c)*u; vec4 t=texture2D(tS,(u*.7+.5+vec2(mod(vS.w,2.),floor(vS.w*.5)))*.5); a*=t.r*1.8; } gl_FragColor=vec4(vC.rgb*a*6.,0.); return; }
 float c=cos(vS.y),s=sin(vS.y); vec2 u=mat2(c,-s,s,c)*q*.98; if(max(abs(u.x),abs(u.y))>.5) discard; vec4 t=texture2D(tS,(u+.5+vec2(mod(vS.w,2.),floor(vS.w*.5)))*.5); float a=t.a*vC.a*smoothstep(.4,3.5,vZ); float sh=farShadow(vW); float lit=clamp(.55+(t.r-t.g)*1.4+dot(normalize(vec3(q.x,-q.y,.35)),(viewMatrix*vec4(uSun,0.)).xyz)*.45,0.,1.4); vec3 l=vC.rgb*(uAmb*.75*(.7+.3*t.r)*mix(.55,1.,skyVis(vW,vec3(0.)))+sunC*.32*lit*sh); gl_FragColor=vec4(l*a,a); }` });
const ptMesh = new THREE.Points(ptGeo, ptMat); ptMesh.frustumCulled = false; ptMesh.renderOrder = 8; scene.add(ptMesh);
function emitP(x, y, z, vx, vy, vz, col, size, life, grow, grav, kind, alpha, drag) { const i = PT.i++ % NPART; _col.setHex(col); PT.d[i] = { x, y, z, vx, vy, vz, r: _col.r, g: _col.g, b: _col.b, size, life, max: life, grow, grav, kind, alpha, drag, rot: R3(0, 6.28), vr: R3(-.5, .5), tile: Math.random() * 4 | 0 }; }
// additive sparks / solid droplets keep the old call signature
function part(x, y, z, vx, vy, vz, col, size, life, grow = 0, grav = 0, add = false) { emitP(x, y, z, vx, vy, vz, col, size, life, grow, grav, add ? (size > .6 ? 2 : 1) : 0, add ? 1 : .8, .93); }
function smoke(x, y, z, vx, vy, vz, col, size, life, grow = 1.5, alpha = .5) { emitP(x, y, z, vx, vy, vz, col, size, life, grow, .05, 0, alpha, .965); }
function stepParticles(dt) {
  let n = 0; const cx = camPos.x, cy = camPos.y, cz = camPos.z, L = PT.live || (PT.live = []); L.length = 0;
  for (let i = 0; i < NPART; i++) { const p = PT.d[i]; if (!p) continue; p.life -= dt; if (p.life <= 0) { PT.d[i] = null; continue; } const k = Math.pow(p.drag, dt * 60); p.vx *= k; p.vz *= k; p.vy = p.vy * (p.grav < 0 ? 1 : k) + p.grav * dt * (p.grav < 0 ? 1 : 10); p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; if (p.y < .04) { p.y = .04; if (p.grav < 0) { p.vy *= -.25; p.vx *= .6; p.vz *= .6; } else p.vy = 0; } p.rot += p.vr * dt; p.q = (p.x - cx) ** 2 + (p.y - cy) ** 2 + (p.z - cz) ** 2; L.push(p); }
  L.sort((a, b) => b.q - a.q);
  for (const p of L) { const t = p.life / p.max, a = p.alpha * (p.kind ? t : Math.min(1, t * 1.6) * Math.min(1, (1 - t) * 9)); const j = n * 3, k = n * 4; PT.p[j] = p.x; PT.p[j + 1] = p.y; PT.p[j + 2] = p.z; PT.c[k] = p.r; PT.c[k + 1] = p.g; PT.c[k + 2] = p.b; PT.c[k + 3] = a; PT.s[k] = (p.size + p.grow * (p.max - p.life)) * (p.kind ? 1 : 1.5); PT.s[k + 1] = p.rot; PT.s[k + 2] = p.kind; PT.s[k + 3] = p.tile; n++; }
  ptGeo.setDrawRange(0, n); ptMesh.visible = n > 0; if (n) for (const a of ['position', 'aC', 'aS']) { const A = ptGeo.attributes[a]; A.updateRange.count = n * A.itemSize; A.needsUpdate = true; } ptMat.uniforms.uH.value = PP.h;
}
let dustVeil = 0;
function stepDestruction(dt) { rocks.step(dt); shards.step(dt); stepPieces(dt); stepCollapse(dt); stepRubble(dt); stepParticles(dt); processChunks(chunkQ.length && chunkQ.some(q => q.pr < 0) ? 7 : QUAL >= 2 ? 4 : 2.5); dustVeil = Math.max(0, dustVeil - dt * .09); }
// blast: carve every building in range, throw fire, smoke and light
function blastWorld(x, y, z, r, o = {}) {
  let hit = 0; const seen = new Set(); for (const b of blds) if (!b.dead && !b.col && x > b.x0 - r && x < b.x1 + r && z > b.z0 - r && z < b.z1 + r && y < b.by + b.h + r && y > b.by - r) { hit += carve(b, x, y, z, r, o); seen.add(b); } if (r > 1) rbBlast(x, y, z, r * 1.7); return hit;
}
