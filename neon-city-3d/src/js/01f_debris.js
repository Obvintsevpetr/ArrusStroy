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
  const out = Math.atan2(z - (b.z0 + b.z1) / 2, x - (b.x0 + b.x1) / 2), big = Math.max(sx, sy, sz); pieces.push({ m, b, vx: Math.cos(out) * R3(.2, 1.4), vy: 0, vz: Math.sin(out) * R3(.2, 1.4), w: new THREE.Vector3(R3(-1, 1), R3(-.4, .4), R3(-1, 1)).multiplyScalar(1.6 / Math.max(.8, big * .5)), hx: sx / 2, hy: sy / 2, hz: sz / 2, n, t: 0, rest: 0, tint: b.style == ST_BRICK ? 0x7a3622 : 0x9a968e });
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
      if (sp > 8 && p.n > 30) { shatter(p, sp); killPiece(p); pieces.splice(i, 1); continue; }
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
function startCollapse(b, y, f, remote) {
  if (b.col || b.dead) return; const cyc = Math.floor(y / CH), grp = new THREE.Group(), bm = mkBldMat(); scene.add(grp);
  for (let i = chunkQ.length - 1; i >= 0; i--) if (chunkQ[i].b === b) { chunkQset.delete(chunkQ[i].id); chunkQ.splice(i, 1); }
  const yc = Math.max(1, cyc) * CH * VX, rs = []; const low = [];
  for (const [k, l] of [...b.shell]) { if ((k >> 10) >= Math.max(1, cyc)) for (const s of l) rs.push([s, 6]); }
  if (rs.length) { const m = new THREE.Mesh(subGeo(shellMesh.geometry, rs), bm); m.castShadow = m.receiveShadow = true; m.frustumCulled = false; grp.add(m); }
  for (const k of [...b.shell.keys()]) if ((k >> 10) >= Math.max(1, cyc)) hideShell(b, k);
  for (const [k, m] of b.meshes) if (m) { if ((k >> 10) >= Math.max(1, cyc)) { scene.remove(m); m.material = bm; m.matrixAutoUpdate = true; m.frustumCulled = false; grp.add(m); } else low.push([k, m]); }
  const by = new Map(); for (const d of b.deco) { if (d.y >= yc - .5) { if (!by.has(d.mesh)) by.set(d.mesh, []); by.get(d.mesh).push([d.s, d.n]); } }
  for (const [mesh, r] of by) { const m = new THREE.Mesh(subGeo(mesh.geometry, r), mesh.material); m.castShadow = true; m.frustumCulled = false; grp.add(m); }
  for (const d of b.deco) killDeco(d); b.deco = [];
  for (const s of b.signs) { if (s.position.y >= yc) { scene.remove(s); grp.add(s); } else scene.remove(s); } b.signs = [];
  const fx = f ? (f[1] + f[3]) - (f[0] + f[2]) : 0, fz = f ? (f[2] + f[3]) - (f[0] + f[1]) : 0, l = Math.hypot(fx, fz) || 1;
  b.col = { grp, bm, yc, off: 0, v: 0, t: 0, ax: fz / l, az: -fx / l, tilt: 0, lay: Math.max(1, cyc) - 1, low, cx: (b.x0 + b.x1) / 2, cz: (b.z0 + b.z1) / 2, heap: null, rub: 0 }; falling.push(b); dmgStats.collapsed++;
  const q = clamp(1 - d2(b.col.cx, b.col.cz, player.x, player.z) / 160, .08, 1); sfx.collapse(q); makeHeap(b); for (const q of [rocks, shards]) q.wake(b.x0 - 1.5, b.z0 - 1.5, b.x1 + 1.5, b.z1 + 1.5); for (const p of pieces) if (p.m.position.x > b.x0 - 1 && p.m.position.x < b.x1 + 1 && p.m.position.z > b.z0 - 1 && p.m.position.z < b.z1 + 1) p.rest = 0; panic(b.col.cx, b.col.cz, 90);
  if (d2(b.col.cx, b.col.cz, player.x, player.z) < 130) big('ОБРУШЕНИЕ', '', '#ffb45a', 2);
  if (!remote && typeof netCollapse == 'function') netCollapse(b, y);
}
function stepCollapse(dt) {
  for (let i = falling.length - 1; i >= 0; i--) {
    const b = falling[i], c = b.col; c.t += dt; c.v = Math.min(26, c.v + (c.t < .5 ? 2 : 8.5) * dt); c.off += c.v * dt; c.tilt = Math.min(.2, c.tilt + dt * .035 * Math.min(2, c.t));
    const front = Math.max(c.hh * .55, c.yc - c.off); c.bm.userData.uniforms.uClip.value = front;
    c.grp.position.set(0, 0, 0); c.grp.quaternion.setFromAxisAngle(_pv.set(c.ax, 0, c.az), c.tilt); _pv.set(c.cx, c.yc, c.cz).applyQuaternion(c.grp.quaternion); c.grp.position.set(c.cx - _pv.x + Math.sin(c.t * 21) * .05, c.yc - _pv.y - c.off, c.cz - _pv.z + Math.cos(c.t * 17) * .05);
    // crush the storeys below, layer by layer
    while (c.lay >= 0 && front < c.lay * CH * VX + 5) { for (const [k, m] of c.low) if (m && (k >> 10) == c.lay) { scene.remove(m); m.geometry.dispose(); } for (const k of [...b.shell.keys()]) if ((k >> 10) == c.lay) hideShell(b, k); c.lay--; }
    const near = d2(c.cx, c.cz, player.x, player.z), W = b.x1 - b.x0, D = b.z1 - b.z0, per = Math.ceil((QUAL >= 2 ? 16 : 8) * dt * 60 * .5);
    for (let k = 0; k < per; k++) { const s = Math.random() * 4 | 0, u = Math.random(); const x = s == 0 ? b.x0 : s == 1 ? b.x1 : b.x0 + u * W, z = s == 2 ? b.z0 : s == 3 ? b.z1 : b.z0 + u * D, nx = s == 0 ? -1 : s == 1 ? 1 : 0, nz = s == 2 ? -1 : s == 3 ? 1 : 0, sp = R3(3, 11) * Math.min(1, c.v / 10 + .2); smoke(x + nx, front + R3(-1, 2.5), z + nz, nx * sp + R3(-1, 1), R3(-1, 1.5), nz * sp + R3(-1, 1), pick([0xb0a596, 0x9c9184, 0xc0b6a8]), R3(2.4, 5), R3(4, 9), 1.9, .62); if (k % 3 == 0) addDebris(x + nx * .5, front + R3(0, 3), z + nz * .5, nx * R3(1, 9), R3(-2, 4), nz * R3(1, 9), R3(.15, .9), debrisColor(b, V_WALL)); if (k % 5 == 0) addDebris(x, front + R3(0, 3), z, nx * R3(2, 8), R3(0, 3), nz * R3(2, 8), R3(.1, .3), null, true); }
    if (front < 4) for (let k = 0; k < per * .7; k++) { const a = Math.random() * 6.28, sp = R3(5, 14) * Math.max(.1, 1 - c.rub * .3); smoke(c.cx + Math.cos(a) * W * .5, R3(.3, 2), c.cz + Math.sin(a) * D * .5, Math.cos(a) * sp, R3(.1, 1.2), Math.sin(a) * sp, pick([0xb0a596, 0xa09488]), R3(3, 6), R3(6, 13), 1.5, .5); }
    if (near < 140) shake = Math.max(shake, .75 * (1 - near / 140)); if (near < 60) dustVeil = Math.min(1, dustVeil + dt * .35 * (1 - near / 60));
    c.heap.scale.y = clamp((c.yc - front) / Math.max(1, c.yc - c.hh * .55) * .8 + .1 + c.rub * .1, .05, 1); if (front <= c.hh * .56) c.rub += dt;
    for (const p of peds) if (!p.dead && p.x > b.x0 - 3 && p.x < b.x1 + 3 && p.z > b.z0 - 3 && p.z < b.z1 + 3 && front < 9) killPed(p, true, p.x - c.cx, p.z - c.cz);
    for (const q of cars) if (!q.wreck && q.x > b.x0 - 4 && q.x < b.x1 + 4 && q.z > b.z0 - 4 && q.z < b.z1 + 4 && front < 7 && q.type != 'tank') q.hp -= 200 * dt;
    if (!player.dead && player.x > b.x0 - 2 && player.x < b.x1 + 2 && player.z > b.z0 - 2 && player.z < b.z1 + 2 && front < player.y + 3) hurt((player.car && player.car.type == 'tank' ? 5 : 60) * dt * 2);
    if (c.off > b.h + 4) {
      scene.remove(c.grp); c.grp.traverse(o => { if (o.isMesh && o.geometry.boundingSphere && o.geometry.boundingSphere.radius < 1e4) o.geometry.dispose(); }); c.bm.dispose(); c.heap.scale.y = 1; b.dead = true; b.chunks.clear(); b.meshes.clear(); falling.splice(i, 1); applyHeap(b); onBldDead(b);
      if (player.y > 0 && player.x > b.x0 && player.x < b.x1 && player.z > b.z0 && player.z < b.z1) player.grounded = false;
    }
  }
}
function makeHeap(b) {
  const c = b.col, W = b.x1 - b.x0, D = b.z1 - b.z0, ex = 4, hh = c.hh = Math.min(7.5, 1.6 + b.h * .085), sd = b.seed;
  const nz2 = (x, z) => { const s = (f, o) => { const X = Math.floor(x * f), Z = Math.floor(z * f), u = x * f - X, v = z * f - Z, a = ih(X, Z, sd + o), e = ih(X + 1, Z, sd + o), g = ih(X, Z + 1, sd + o), h = ih(X + 1, Z + 1, sd + o); return lerp(lerp(a, e, u), lerp(g, h, u), v); }; return s(.13, 1) * .6 + s(.4, 2) * .28 + s(1.1, 3) * .18; };
  const H = b.heapH = (x, z) => { const dx = Math.min(x - b.x0 + ex, b.x1 + ex - x), dz = Math.min(z - b.z0 + ex, b.z1 + ex - z), e = Math.min(dx, dz); if (e <= 0) return -.3; const k = clamp(e / (ex + 5), 0, 1); return hh * Math.sqrt(k) * k * (.35 + nz2(x, z) * 1.05) + (e < 1.2 ? -.25 * (1 - e / 1.2) : 0); };
  // the heap is a stepped pile of even blocks in the colours of the house
  const U = Math.max(.75, Math.sqrt((W + ex * 2) * (D + ex * 2) / [1100, 2200, 3600, 5000][QUAL])), ax = Math.ceil((W + ex * 2) / U), az = Math.ceil((D + ex * 2) / U), T = [], cols = [0xa8a49a, 0x9a968c, 0xb4aea2, b.tint, b.tint, 0x8a4028, 0x8c887e, 0x6e6a64];
  const put = (x, y, z, s, sy, ry, i) => T.push([x, y, z, s, sy, ry, cols[ih(i, 41, sd) * cols.length | 0], .82 + ih(i, 43, sd) * .3]);
  for (let j = 0; j < az; j++) for (let i = 0; i < ax; i++) { const x = b.x0 - ex + (i + .5) * U, z = b.z0 - ex + (j + .5) * U, n = j * ax + i, h = Math.round(H(x, z) / .25) * .25 + (ih(n, 47, sd) < .22 ? .25 : 0); if (h < .15) continue; put(x, h - .75, z, U, 1.5, 0, n); }
  for (let i = 0, n = Math.min(QUAL ? 420 : 200, W * D * .3 | 0); i < n; i++) { const x = lerp(b.x0 - 3, b.x1 + 3, ih(i, 11, sd)), z = lerp(b.z0 - 3, b.z1 + 3, ih(i, 13, sd)), s = [.25, .375, .5, .5, .75, 1][ih(i, 19, sd) * 6 | 0], h = Math.max(0, H(b.x0 - ex + (Math.floor((x - b.x0 + ex) / U) + .5) * U, b.z0 - ex + (Math.floor((z - b.z0 + ex) / U) + .5) * U)); put(x, Math.round(h / .25) * .25 + s / 2, z, s, s, ih(i, 31, sd) < .5 ? 0 : ih(i, 33, sd) * 1.57, i + 9000); }
  const g = cubeGeo.clone(); g.boundingSphere = new THREE.Sphere(new THREE.Vector3(c.cx, hh / 2, c.cz), Math.hypot(W + ex * 2, D + ex * 2) / 2 + hh); const m = new THREE.InstancedMesh(g, debMat, T.length); T.forEach((t, i) => { _eu.set(0, t[5], 0); _mx.compose(_pv.set(t[0], t[1], t[2]), _q.setFromEuler(_eu), _sv.set(t[3], t[4], t[3])); m.setMatrixAt(i, _mx); m.setColorAt(i, _col.setHex(t[6]).multiplyScalar(t[7])); });
  m.castShadow = QUAL > 0; m.receiveShadow = true; m.scale.y = .05; scene.add(m); c.heap = m; b.heapMesh = m;
}
function applyHeap(b) {
  for (let z = Math.floor((b.z0 - 4) * CR); z < (b.z1 + 4) * CR; z++) for (let x = Math.floor((b.x0 - 4) * CR); x < (b.x1 + 4) * CR; x++) { if (x < 0 || z < 0 || x >= CWX || z >= CWZ) continue; const i = z * CWX + x, wx = (x + .5) / CR, wz = (z + .5) / CR, h = b.heapH(wx, wz); if (CG[i] == 4 && bldGrid[i] == b.id || CG[i] == 0) { if (h > .3) { CG[i] = 5; HG[i] = Math.round(h * 4); } else if (CG[i] == 4) { CG[i] = 0; HG[i] = 0; } bldGrid[i] = bldGrid[i] == b.id ? 0 : bldGrid[i]; } }
  roofFill(b.x0, b.z0, b.x1, b.z1, 0);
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
function stepDestruction(dt) { rocks.step(dt); shards.step(dt); stepPieces(dt); stepCollapse(dt); stepParticles(dt); processChunks(chunkQ.length && chunkQ.some(q => q.pr < 0) ? 7 : QUAL >= 2 ? 4 : 2.5); dustVeil = Math.max(0, dustVeil - dt * .09); }
// blast: carve every building in range, throw fire, smoke and light
function blastWorld(x, y, z, r, o = {}) {
  let hit = 0; const seen = new Set(); for (const b of blds) if (!b.dead && !b.col && x > b.x0 - r && x < b.x1 + r && z > b.z0 - r && z < b.z1 + r && y < b.h + r) { hit += carve(b, x, y, z, r, o); seen.add(b); } if (r > 1) hit += structBlast(x, y, z, r); return hit;
}
