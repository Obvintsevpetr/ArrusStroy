// ============================================================
// CARS: detailed meshes, physics, AI traffic
// ============================================================
function archPts(cx, by, r, n = 7) { const a = []; for (let i = 0; i <= n; i++) { const t = Math.PI - i / n * Math.PI; a.push([cx + Math.cos(t) * r, by + 0.04 + Math.sin(t) * r]); } return a; }
const CAR_TYPES = {
  sedan: { L: 4.5, Wd: 1.86, maxV: 40, acc: 11, hp: 100, eye: [-0.25, 1.22, -0.4],
    lower: () => [[-2.25, 0.32], ...archPts(-1.42, 0.32, 0.47), ...archPts(1.42, 0.32, 0.47), [2.25, 0.32], [2.32, 0.5], [2.28, 0.72], [2.1, 0.83], [1.05, 0.95], [-1.65, 0.98], [-2.2, 0.93], [-2.3, 0.72], [-2.3, 0.45]],
    gh: { ws0: [1.05, 0.95], ws1: [0.28, 1.42], re1: [-0.9, 1.44], re0: [-1.62, 0.98] } },
  taxi: null,
  sport: { L: 4.4, Wd: 1.92, maxV: 50, acc: 16, hp: 90, eye: [-0.45, 1.03, -0.42],
    lower: () => [[-2.2, 0.28], ...archPts(-1.38, 0.28, 0.45), ...archPts(1.38, 0.28, 0.45), [2.2, 0.28], [2.3, 0.42], [2.22, 0.6], [1.9, 0.68], [0.75, 0.82], [-1.55, 0.86], [-2.15, 0.86], [-2.24, 0.62], [-2.24, 0.4]],
    gh: { ws0: [0.75, 0.82], ws1: [-0.08, 1.16], re1: [-0.78, 1.18], re0: [-1.55, 0.86] } },
  van: { L: 4.9, Wd: 2.0, maxV: 31, acc: 8, hp: 140, eye: [0.62, 1.72, -0.45],
    lower: () => [[-2.45, 0.35], ...archPts(-1.6, 0.35, 0.48), ...archPts(1.6, 0.35, 0.48), [2.45, 0.35], [2.5, 0.62], [2.42, 0.98], [1.66, 1.13], [-2.45, 1.16], [-2.5, 0.75], [-2.5, 0.45]],
    gh: { ws0: [1.66, 1.13], ws1: [1.02, 1.98], re1: [1.0, 1.98], re0: [1.0, 1.13] }, cargo: true },
};
CAR_TYPES.taxi = CAR_TYPES.sedan; CAR_TYPES.cop = CAR_TYPES.sedan;
const carCols = [0xb71c1c, 0x0d47a1, 0xf9a825, 0x1b5e20, 0xeeeeee, 0x1a1a1a, 0xe65100, 0x4a148c, 0x006064, 0x9e9e9e, 0x3e2723, 0x880e4f, 0x546e7a, 0xc0c0c0];
const glassMat = new THREE.MeshPhongMaterial({ color: 0x1a2430, transparent: true, opacity: 0.5, shininess: 160, specular: 0xffffff, side: THREE.DoubleSide, depthWrite: false });
const headMat = new THREE.MeshBasicMaterial({ color: 0xfff6e0, toneMapped: false });
const revMat = new THREE.MeshBasicMaterial({ color: 0x666666, toneMapped: false });
const burnt = phong(0x1c1816, 5, 0x111111);
const plateTex = []; for (let i = 0; i < 8; i++) { const L = 'АВЕКМНОРСТУХ'; plateTex.push(canvasTex(128, 32, g => { g.fillStyle = '#f4f4f4'; g.fillRect(0, 0, 128, 32); g.strokeStyle = '#111'; g.lineWidth = 2; g.strokeRect(1, 1, 126, 30); g.fillStyle = '#111'; g.font = 'bold 20px Arial'; g.textBaseline = 'middle'; g.fillText(pick([...L]) + (100 + Math.random() * 899 | 0) + pick([...L]) + pick([...L]), 6, 17); g.font = 'bold 12px Arial'; g.fillText('' + (10 + Math.random() * 89 | 0), 100, 12); g.fillStyle = '#1133aa'; g.fillRect(98, 20, 26, 8); })); }
const plateGeo = new THREE.PlaneGeometry(0.52, 0.13);
const wheelGeo = (() => {
  const L = [];
  L.push(cgeo(new THREE.CylinderGeometry(0.36, 0.36, 0.24, 22).rotateX(Math.PI / 2), 0x141414));
  L.push(cgeo(new THREE.TorusGeometry(0.3, 0.06, 6, 22), 0x1c1c1c, 0, 0, 0.1)); L.push(cgeo(new THREE.TorusGeometry(0.3, 0.06, 6, 22), 0x1c1c1c, 0, 0, -0.1));
  L.push(cgeo(new THREE.CylinderGeometry(0.235, 0.235, 0.25, 18).rotateX(Math.PI / 2), 0x9aa0a6));
  L.push(cgeo(new THREE.CylinderGeometry(0.2, 0.2, 0.252, 18).rotateX(Math.PI / 2), 0x2a2a2a));
  for (let i = 0; i < 5; i++) { const g = new THREE.BoxGeometry(0.05, 0.2, 0.03); g.translate(0, 0.1, 0); g.rotateZ(i / 5 * Math.PI * 2); g.translate(0, 0, 0.12); L.push(colorize(g, 0xc8ccd0)); const g2 = g.clone(); g2.translate(0, 0, -0.24); L.push(colorize(g2, 0xc8ccd0)); }
  L.push(cgeo(new THREE.CylinderGeometry(0.05, 0.05, 0.27, 10).rotateX(Math.PI / 2), 0xdddddd));
  return mergeGeos(L);
})();
const CSHADOW = new THREE.PlaneGeometry(5, 2.3).rotateX(-Math.PI / 2);
function quadGeo(a, b, c, d) { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([...a, ...b, ...c, ...a, ...c, ...d], 3)); g.computeVertexNormals(); return g; }
function orientBox(p0, p1, z, t, w) { const dx = p1[0] - p0[0], dy = p1[1] - p0[1], l = Math.hypot(dx, dy); const g = new THREE.BoxGeometry(l, t, w); g.rotateZ(Math.atan2(dy, dx)); g.translate((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, z); return g; }
const textTexCache = {};
function textTex(t, fg, bg) { const k = t + fg + bg; if (!textTexCache[k]) textTexCache[k] = canvasTex(256, 64, c => { c.fillStyle = bg; c.fillRect(0, 0, 256, 64); c.fillStyle = fg; c.font = 'bold 40px Arial'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(t, 128, 34); }); return textTexCache[k]; }

function makeCarMesh(col, type) {
  const T = CAR_TYPES[type], L = T.L, Wd = T.Wd, g = new THREE.Group(), body = new THREE.Group(); g.add(body);
  const paintM = phong(col, 90, 0x8a8a8a);
  // lower body: thin side panels + hood + trunk + floor (open cabin so the interior is visible)
  const prof = T.lower(), gh0 = T.gh;
  const clip = (pts, c, keepGreater) => { const out = []; for (let i = 0; i < pts.length; i++) { const a = pts[i], b = pts[(i + 1) % pts.length], ia = keepGreater ? a[0] >= c : a[0] <= c, ib = keepGreater ? b[0] >= c : b[0] <= c; if (ia) out.push(a); if (ia != ib) { const t = (c - a[0]) / (b[0] - a[0]); out.push([c, a[1] + (b[1] - a[1]) * t]); } } return out; };
  const ext = (pts, depth, z0, bev = 0.05) => { const g = new THREE.ExtrudeGeometry(new THREE.Shape(pts.map(p => new THREE.Vector2(p[0], p[1]))), { depth, bevelEnabled: true, bevelThickness: bev, bevelSize: bev * 0.7, bevelSegments: 2, curveSegments: 4 }); g.translate(0, 0, z0); return g; };
  const hoodX = gh0.ws0[0] - 0.15, trunkX = T.cargo ? -L / 2 + 0.3 : gh0.re0[0] + 0.1;
  const paintL = [];
  paintL.push(ext(clip(prof, hoodX, true), Wd - 0.14, -(Wd - 0.14) / 2, 0.07));
  if (!T.cargo) paintL.push(ext(clip(prof, trunkX, false), Wd - 0.14, -(Wd - 0.14) / 2, 0.07));
  for (const sz of [-1, 1]) paintL.push(ext(prof, 0.06, sz > 0 ? Wd / 2 - 0.13 : -Wd / 2 + 0.07, 0.04));
  const floorY = prof[0][1] + 0.08;
  const fl = new THREE.BoxGeometry(hoodX - trunkX, 0.1, Wd - 0.1); fl.translate((hoodX + trunkX) / 2, floorY, 0); paintL.push(fl);
  const gh = T.gh, zi = Wd / 2 - 0.13;
  // roof slab
  const rs = new THREE.Shape([new THREE.Vector2(gh.ws1[0] + 0.03, gh.ws1[1] - 0.07), new THREE.Vector2(gh.re1[0] - 0.03, gh.re1[1] - 0.07), new THREE.Vector2(gh.re1[0], gh.re1[1]), new THREE.Vector2(gh.ws1[0], gh.ws1[1])]);
  const rg = new THREE.ExtrudeGeometry(rs, { depth: zi * 2 - 0.06, bevelEnabled: true, bevelThickness: 0.03, bevelSize: 0.03, bevelSegments: 2 }); rg.translate(0, 0, -(zi * 2 - 0.06) / 2); paintL.push(rg);
  for (const s of [-1, 1]) {
    paintL.push(orientBox(gh.ws0, gh.ws1, s * zi, 0.07, 0.08), orientBox(gh.re0, gh.re1, s * zi, 0.09, 0.08));
    const bx = (gh.ws1[0] + gh.re1[0]) / 2 - 0.05; if (!T.cargo) paintL.push(orientBox([bx, gh.ws0[1]], [bx - 0.03, gh.re1[1]], s * zi, 0.08, 0.07));
  }
  if (T.cargo) { const cb = new THREE.BoxGeometry(3.45, 0.86, Wd - 0.04); cb.translate(-2.45 + 1.725, 1.56, 0); paintL.push(cb); }
  if (type == 'sport') { paintL.push(new THREE.BoxGeometry(0.35, 0.05, Wd - 0.1).translate(-2.1, 1.1, 0)); for (const s of [-1, 1]) paintL.push(new THREE.BoxGeometry(0.08, 0.24, 0.06).translate(-2.1, 0.97, s * 0.65)); }
  const paint = new THREE.Mesh(mergeGeos(paintL), paintM); paint.castShadow = !LOWQ; body.add(paint);
  // glass
  const glassL = [];
  glassL.push(quadGeo([gh.ws0[0], gh.ws0[1], -zi], [gh.ws0[0], gh.ws0[1], zi], [gh.ws1[0], gh.ws1[1], zi], [gh.ws1[0], gh.ws1[1], -zi]));
  if (!T.cargo) glassL.push(quadGeo([gh.re0[0], gh.re0[1], zi], [gh.re0[0], gh.re0[1], -zi], [gh.re1[0], gh.re1[1], -zi], [gh.re1[0], gh.re1[1], zi]));
  const sideShape = new THREE.Shape([gh.ws0, gh.ws1, gh.re1, gh.re0].map(p => new THREE.Vector2(p[0], p[1])));
  for (const s of [-1, 1]) { const sg = new THREE.ShapeGeometry(sideShape); sg.translate(0, 0, s * (zi + 0.02)); glassL.push(sg); }
  const glass = new THREE.Mesh(mergeGeos(glassL), glassMat); body.add(glass);
  // trim
  const tr = new Batch();
  const fy = T.lower()[0][1];
  tr.box(L / 2 + 0.02, fy + 0.16, 0, 0.16, 0.26, Wd - 0.06, 0x1e1e1e); tr.box(-L / 2 - 0.02, fy + 0.16, 0, 0.16, 0.26, Wd - 0.06, 0x1e1e1e);
  tr.box(L / 2 + 0.035, fy + 0.4, 0, 0.04, 0.18, 0.8, 0x0c0c0c); for (let i = 0; i < 4; i++) tr.box(L / 2 + 0.05, fy + 0.33 + i * 0.045, 0, 0.02, 0.012, 0.78, 0xb0b4b8);
  for (const s of [-1, 1]) {
    tr.box(gh.ws0[0] - 0.05, gh.ws0[1] + 0.06, s * (Wd / 2 + 0.08), 0.18, 0.1, 0.14, 0x1a1a1a); tr.box(gh.ws0[0] - 0.05, gh.ws0[1] + 0.06, s * (Wd / 2 + 0.155), 0.15, 0.08, 0.01, 0x8899aa);
    tr.box(0.1, fy + 0.62, s * (Wd / 2 + 0.005), 0.18, 0.04, 0.03, 0xc0c4c8); tr.box(-0.95, fy + 0.62, s * (Wd / 2 + 0.005), 0.18, 0.04, 0.03, 0xc0c4c8);
    tr.box(-0.35, fy + 0.45, s * (Wd / 2 + 0.003), 0.012, 0.55, 0.01, 0x111111); if (!T.cargo) tr.box(-1.35, fy + 0.45, s * (Wd / 2 + 0.003), 0.012, 0.55, 0.01, 0x111111);
    tr.box(0, fy + 0.08, s * (Wd / 2 - 0.02), L - 1.2, 0.1, 0.06, 0x1a1a1a);
  }
  tr.cyl(-L / 2 - 0.05, fy + 0.08, 0.55, 0.045, 0.045, 0.2, 8, 0x777777).rotateZ(Math.PI / 2);
  if (!T.cargo) tr.box(-0.5, gh.re1[1] + 0.04, 0.5, 0.02, 0.06, 0.02, 0x111111);
  { const ey = T.eye[1], ex = T.eye[0], belt = gh.ws0[1];
    tr.box((ex + 0.55 + gh.ws0[0]) / 2 + 0.05, belt - 0.12, 0, gh.ws0[0] - ex - 0.45, 0.3, Wd - 0.2, 0x1c1c1e);
    tr.box(ex + 0.62, belt - 0.32, 0, 0.5, 0.36, 0.26, 0x232325);
    for (const z of [-0.42, 0.42]) { tr.box(ex - 0.05, floorY + 0.28, z, 0.55, 0.14, 0.5, 0x2c2c30); tr.box(ex - 0.33, floorY + 0.62, z, 0.12, 0.66, 0.48, 0x2c2c30); tr.box(ex - 0.35, ey + 0.08, z, 0.1, 0.18, 0.26, 0x2c2c30); }
    if (!T.cargo && L > 4.3 && type != 'sport') tr.box(ex - 1.0, floorY + 0.3, 0, 0.5, 0.18, Wd - 0.3, 0x2c2c30), tr.box(ex - 1.25, floorY + 0.62, 0, 0.12, 0.6, Wd - 0.3, 0x2c2c30);
  }
  const trimM = new THREE.Mesh(mergeGeos(tr.list), vcPhong); body.add(trimM);
  // lights
  const hl = new THREE.Mesh(mergeGeos([-1, 1].map(s => { const q = new THREE.SphereGeometry(1, 10, 6); q.scale(0.05, 0.075, 0.2); q.translate(L / 2 - 0.02, Math.max(...T.lower().filter(p => p[0] > L / 2 - 0.35).map(p => p[1])) - 0.08, s * (Wd / 2 - 0.3)); return q; })), headMat); body.add(hl);
  const tailM = new THREE.MeshBasicMaterial({ color: 0x701010, toneMapped: false });
  const tl = new THREE.Mesh(mergeGeos([-1, 1].map(s => new THREE.BoxGeometry(0.05, 0.12, 0.38).translate(-L / 2 - 0.03, fy + 0.5, s * (Wd / 2 - 0.25)))), tailM); body.add(tl);
  const rl = new THREE.Mesh(mergeGeos([-1, 1].map(s => new THREE.BoxGeometry(0.05, 0.06, 0.12).translate(-L / 2 - 0.031, fy + 0.4, s * (Wd / 2 - 0.25)))), revMat); body.add(rl);
  const pt = pick(plateTex), pm = new THREE.MeshBasicMaterial({ map: pt });
  const p1 = new THREE.Mesh(plateGeo, pm); p1.position.set(L / 2 + 0.11, fy + 0.18, 0); p1.rotation.y = Math.PI / 2; body.add(p1);
  const p2 = new THREE.Mesh(plateGeo, pm); p2.position.set(-L / 2 - 0.11, fy + 0.3, 0); p2.rotation.y = -Math.PI / 2; body.add(p2);
  // interior (player car only)
  const inter = new THREE.Group(); inter.visible = false; body.add(inter);
  const dashX = T.eye[0] + 0.78, dy = gh.ws0[1] - 0.02;
  const gauge = new THREE.Mesh(new THREE.PlaneGeometry(0.34, 0.15), new THREE.MeshBasicMaterial({ map: gaugeTex, toneMapped: false })); gauge.position.set(dashX - 0.2, dy - 0.04, T.eye[2]); gauge.rotation.y = -Math.PI / 2; gauge.rotation.x = 0; inter.add(gauge);
  const needles = []; for (const dz of [-0.085, 0.085]) { const n = new THREE.Mesh(new THREE.BoxGeometry(0.004, 0.06, 0.006).translate(0, 0.03, 0), bmat(0xff3030, { toneMapped: false })); n.position.set(dashX - 0.198, dy - 0.055, T.eye[2] + dz); inter.add(n); needles.push(n); }
  const sw = new THREE.Group(); sw.position.set(T.eye[0] + 0.45, T.eye[1] - 0.3, T.eye[2]); sw.rotation.z = 0.45; inter.add(sw);
  const swi = new THREE.Group(); sw.add(swi);
  const swm = new THREE.Mesh(new THREE.TorusGeometry(0.18, 0.022, 8, 24), phong(0x111111, 20)); swm.rotation.y = Math.PI / 2; swi.add(swm);
  for (const a of [0, 2.3, -2.3]) { const sp = new THREE.Mesh(new THREE.BoxGeometry(0.02, 0.17, 0.03).translate(0, 0.085, 0), mat(0x222222)); sp.rotation.x = a + Math.PI; swi.add(sp); }
  swi.add(new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.05, 12).rotateZ(Math.PI / 2), mat(0x222222)));
  // driver's hands on the wheel
  for (const s of [-1, 1]) {
    const h = new THREE.Mesh(new THREE.SphereGeometry(1, 8, 6).scale(0.035, 0.05, 0.04), mat(0xe8b894)); h.position.set(0, 0.03, s * 0.17); swi.add(h);
    const fa = new THREE.Mesh(new THREE.CapsuleGeometry(0.04, 0.3, 3, 8), mat(0x262a33)); fa.position.set(-0.17, -0.06, s * 0.2); fa.rotation.z = 1.25; fa.rotation.x = -s * 0.2; swi.add(fa);
  }
  // wheels
  const wheels = [];
  const wx = T.L / 2 * 0.63 + (type == 'van' ? 0.04 : 0);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) { const w = new THREE.Mesh(wheelGeo, vcPhong); w.rotation.order = 'YXZ'; w.position.set(sx * (type == 'van' ? 1.6 : type == 'sport' ? 1.38 : 1.42), 0.36, sz * (Wd / 2 - 0.15)); w.castShadow = !LOWQ; g.add(w); wheels.push(w); }
  if (LOWQ) { const shd = new THREE.Mesh(CSHADOW, shadowMat); shd.position.y = 0.03; g.add(shd); }
  // police / taxi
  let bar = null;
  if (type == 'cop') {
    for (const s of [-1, 1]) { const band = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 0.4), bmat(0x10183a)); band.position.set(-0.1, fy + 0.4, s * (Wd / 2 + 0.075)); if (s < 0) band.rotation.y = Math.PI; body.add(band); const tx = new THREE.Mesh(new THREE.PlaneGeometry(1.5, 0.2), new THREE.MeshBasicMaterial({ map: textTex('ПОЛИЦИЯ', '#ffffff', '#10183a') })); tx.position.set(-0.1, fy + 0.4, s * (Wd / 2 + 0.08)); if (s < 0) tx.rotation.y = Math.PI; body.add(tx); }
    const lb = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.1, 1.3), mat(0x222222)); lb.position.set((gh.ws1[0] + gh.re1[0]) / 2, gh.re1[1] + 0.07, 0); body.add(lb);
    const b1 = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.13, 0.55), new THREE.MeshBasicMaterial({ color: 0xff0000, toneMapped: false })); b1.position.set(lb.position.x, gh.re1[1] + 0.15, -0.33); body.add(b1);
    const b2 = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.13, 0.55), new THREE.MeshBasicMaterial({ color: 0x0044ff, toneMapped: false })); b2.position.set(lb.position.x, gh.re1[1] + 0.15, 0.33); body.add(b2);
    bar = [b1, b2];
  }
  if (type == 'taxi') { const ts = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.2, 0.7), new THREE.MeshBasicMaterial({ map: textTex('ТАКСИ', '#111111', '#ffd84f'), toneMapped: false })); ts.position.set((gh.ws1[0] + gh.re1[0]) / 2, gh.re1[1] + 0.12, 0); body.add(ts); }
  scene.add(g);
  return { g, body, paint, glass, hl, tailM, rl, inter, wheels, bar, sw: swi, needles, eye: new THREE.Vector3(...T.eye), driver: null, paintM };
}
const gaugeTex = canvasTex(256, 112, (c) => {
  c.fillStyle = '#060606'; c.fillRect(0, 0, 256, 112);
  for (const [cx, lab, n] of [[64, 'км/ч', 9], [192, 'x1000', 8]]) {
    c.strokeStyle = '#3fdcff'; c.lineWidth = 3; c.beginPath(); c.arc(cx, 62, 46, Math.PI * 0.8, Math.PI * 2.2); c.stroke();
    c.fillStyle = '#dff'; c.font = '11px Arial'; c.textAlign = 'center';
    for (let i = 0; i <= n; i++) { const a = Math.PI * 0.8 + i / n * Math.PI * 1.4; c.fillRect(cx + Math.cos(a) * 40 - 1, 62 + Math.sin(a) * 40 - 1, 3, 3); c.fillText(lab == 'км/ч' ? i * 20 : i, cx + Math.cos(a) * 30, 66 + Math.sin(a) * 30); }
    c.fillStyle = '#ff3fd0'; c.fillText(lab, cx, 100);
  }
});

// ---------------- car objects ----------------
let cars = [];
const DIRS = [[1, 0], [0, 1], [-1, 0], [0, -1]];
function validDirs(ix, iy) { const r = []; if (ix < 4) r.push(0); if (iy < 5) r.push(1); if (ix > 0) r.push(2); if (iy > 0) r.push(3); return r; }
function lanePt(ix, iy, d) {
  if (d == 0) return { x: (10 * ix + 1) * S, z: (10 * iy + 1.5) * S };
  if (d == 2) return { x: (10 * ix + 1) * S, z: (10 * iy + 0.5) * S };
  if (d == 1) return { x: (10 * ix + 0.5) * S, z: (10 * iy + 1) * S };
  return { x: (10 * ix + 1.5) * S, z: (10 * iy + 1) * S };
}
function newCar(x, z, a, driver, col, type) {
  type = type || (driver == 'cop' ? 'cop' : pick(['sedan', 'sedan', 'sedan', 'sport', 'van', 'taxi', 'sedan']));
  col = col ?? (type == 'cop' ? 0xf4f4f4 : type == 'taxi' ? 0xf2c200 : pick(carCols));
  const m = makeCarMesh(col, type), T = CAR_TYPES[type];
  const c = { m, x, z, a, v: 0, driver, type, col, L: T.L, Wd: T.Wd, maxV: T.maxV, acc: T.acc, hp: T.hp, wreck: false, wp: [], ix: 0, iy: 0, dir: 0, stuck: 0, rev: 0, shootCd: R(1, 2), smoke: 0, honk: 0, steer: 0, wheelRot: 0, fire: 0, pitch: 0, roll: 0, lastV: 0, braking: false, yawRate: 0 };
  setDriverVisible(c, driver == 'ai' || driver == 'cop');
  cars.push(c); syncCar(c, 0); return c;
}
function setDriverVisible(c, on) {
  if (on && !c.m.driver) {
    const p = makePerson(c.driver == 'cop' ? { female: false, shirt: 0x1a2a5a, longSleeve: true, hairStyle: 'cap', capCol: 0x10183a } : {});
    scene.remove(p.g); c.m.body.add(p.g); poseClear(); const base = poseSit(); snapPose(p, base);
    p.g.position.set(c.m.eye.x - 0.12, c.m.eye.y - 1.42, c.m.eye.z); c.m.driver = p;
  }
  if (c.m.driver) c.m.driver.g.visible = on;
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
function removeCar(c) { if (c.m.driver) disposePerson(c.m.driver); scene.remove(c.m.g); c.m.g.traverse(o => { if (o.isMesh && o.geometry !== wheelGeo && o.geometry !== plateGeo && o.geometry !== CSHADOW) o.geometry.dispose(); }); c.removed = true; }
function syncCar(c, dt) {
  c.m.g.position.set(c.x, 0, c.z); c.m.g.rotation.y = -c.a;
  for (const w of c.m.wheels) { w.rotation.z = -c.wheelRot; w.rotation.y = w.position.x > 0 ? -c.steer * 0.55 : 0; }
  c.m.body.rotation.z = c.pitch; c.m.body.rotation.x = c.roll; c.m.body.position.y = -Math.abs(c.pitch) * 0.3;
  if (c.m.bar) { const f = Math.floor(time * 8) % 2; c.m.bar[0].material.color.setHex(f ? 0xff1010 : 0x300000); c.m.bar[1].material.color.setHex(f ? 0x000830 : 0x1050ff); }
  c.m.tailM.color.setHex(c.wreck ? 0x110000 : c.braking ? 0xff2020 : 0x6a0c0c);
}
// accurate oriented-rectangle collision against grid + poles
function carHits(x, z, a, c) {
  const L = (c ? c.L : 4.5) / 2, Wd = (c ? c.Wd : 1.9) / 2, ca = Math.cos(a), sa = Math.sin(a);
  for (let lx = -L; lx <= L + 0.01; lx += 0.45) for (const lz of [-Wd, Wd]) { const px = x + ca * lx - sa * lz, pz = z + sa * lx + ca * lz; const v = cg(px, pz); if (v != 0 && (v != 1 || hg(px, pz) > 0.3)) return true; }
  for (let lz = -Wd + 0.45; lz < Wd; lz += 0.45) for (const lx of [-L, L]) { const px = x + ca * lx - sa * lz, pz = z + sa * lx + ca * lz; const v = cg(px, pz); if (v != 0 && (v != 1 || hg(px, pz) > 0.3)) return true; }
  for (const p of polesNear(x, z)) { const dx = p.x - x, dz = p.z - z, lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca; if (Math.abs(lx) < L + p.r && Math.abs(lz) < Wd + p.r) return true; }
  return false;
}
function driveCar(c, thr, steer, dt, brake) {
  if (c.wreck) { thr = 0; steer = 0; brake = true; }
  const max = c.driver == 'cop' ? 34 : c.driver == 'player' ? c.maxV : 12;
  const v0 = c.v;
  if (thr > 0) c.v += thr * (c.v < 0 ? 24 : c.acc * (1 - Math.max(0, c.v) / (max * 1.15))) * dt; else if (thr < 0) c.v += thr * (c.v > 0.5 ? 24 : 7) * dt;
  c.v = clamp(c.v, -9, max);
  c.v *= Math.pow(thr ? 0.996 : 0.975, dt * 60);
  if (brake) c.v *= Math.pow(0.93, dt * 60);
  if (Math.abs(c.v) < 0.05 && !thr) c.v = 0;
  c.braking = (thr < 0 && c.v > 0.5) || (brake && Math.abs(c.v) > 0.5) || (c.driver == 'ai' && c.v < v0 - 0.01);
  c.steer = smooth(c.steer, steer, 8, dt);
  const grip = brake ? 2.7 : 1.9, a0 = c.a;
  c.a += c.steer * grip * dt * clamp(c.v / 7, -1, 1) * (1 - clamp(Math.abs(c.v) / 90, 0, 0.45));
  c.yawRate = (c.a - a0) / Math.max(dt, 1e-4);
  c.wheelRot += c.v * dt / 0.36;
  const acc = (c.v - v0) / Math.max(dt, 1e-4);
  c.pitch = smooth(c.pitch, clamp(acc * 0.0035, -0.05, 0.04), 6, dt);
  c.roll = smooth(c.roll, clamp(-c.v * c.yawRate * 0.004, -0.07, 0.07), 6, dt);
  const nx = c.x + Math.cos(c.a) * c.v * dt, nz = c.z + Math.sin(c.a) * c.v * dt;
  if (carHits(nx, nz, c.a, c)) {
    if (Math.abs(c.v) > 8) { c.hp -= Math.abs(c.v) * 1.4; spark(nx + Math.cos(c.a) * 2.2, 0.7, nz + Math.sin(c.a) * 2.2, 10); if (c.driver == 'player' || d2(c.x, c.z, player.x, player.z) < 40) sfx.crash(); if (c.driver == 'player') shake = 0.45; }
    if (!carHits(nx, c.z, c.a, c)) { c.x = nx; c.v *= 0.75; } else if (!carHits(c.x, nz, c.a, c)) { c.z = nz; c.v *= 0.75; } else c.v *= -0.25;
    if (carHits(c.x, c.z, c.a, c)) { c.a = a0; }
  } else { c.x = nx; c.z = nz; }
}
// distance to stop line of the intersection the AI car is heading to (Infinity if not approaching)
function stopDist(c) {
  const x0 = 60 * c.ix, z0 = 60 * c.iy;
  if (c.dir == 0) return x0 - 0.5 - (c.x + c.L / 2); if (c.dir == 2) return (c.x - c.L / 2) - (x0 + 12.5);
  if (c.dir == 1) return z0 - 0.5 - (c.z + c.L / 2); return (c.z - c.L / 2) - (z0 + 12.5);
}
function aiCar(c, dt, pd) {
  if (!c.wp.length) aiNext(c);
  const w = c.wp[0];
  if (d2(c.x, c.z, w.x, w.z) < 4) { c.wp.shift(); if (!c.wp.length) aiNext(c); }
  const des = Math.atan2(w.z - c.z, w.x - c.x), dd = angDiff(des, c.a);
  // obstacle ahead (lateral aware)
  const ca = Math.cos(c.a), sa = Math.sin(c.a); let block = 99;
  const chk = (x, z, rad, lat) => { const dx = x - c.x, dz = z - c.z, lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca; if (lx > 0 && lx < 14 && Math.abs(lz) < lat) block = Math.min(block, lx - c.L / 2 - rad); };
  for (const o of cars) if (o !== c && !o.removed && Math.abs(o.x - c.x) < 16 && Math.abs(o.z - c.z) < 16) chk(o.x, o.z, o.L / 2, 1.75);
  for (const p of peds) if (!p.dead && Math.abs(p.x - c.x) < 14 && Math.abs(p.z - c.z) < 14) chk(p.x, p.z, 0.4, 1.5);
  if (!player.car && !player.dead) chk(player.x, player.z, 0.4, 1.5);
  let target = Math.abs(dd) > 0.35 ? 5 : 12;
  if (block < 12) target = Math.min(target, Math.max(0, (block - 2.5) * 1.4));
  // traffic lights
  const sd = stopDist(c), axis = (c.dir % 2 == 0) ? 'ew' : 'ns';
  if (sd > -0.5 && sd < 16 && !axisGo(axis, time) && c.wp.length == 2) { const ph = lightPhase(time); const yellowOk = (ph == 1 || ph == 3) && sd < 3; if (!yellowOk) target = Math.min(target, Math.max(0, sd - 0.3) * 1.2); }
  if (c.panic > 0) { c.panic -= dt; target = 16; }
  const thr = c.v < target - 0.3 ? 1 : 0, brk = c.v > target + 0.5;
  driveCar(c, thr * 0.8, clamp(dd * 3, -1, 1), dt, brk);
  c.a += clamp(dd, -1.1 * dt, 1.1 * dt) * (Math.abs(c.v) > 0.5 ? 1 : 0);
  if (block < 4 && c.v < 0.5) { c.stuck += dt; if (c.stuck > 3 && c.honk <= 0 && pd < 50) { c.honk = 5; sfx.horn(0.5); } } else c.stuck = Math.max(0, c.stuck - dt);
  c.honk -= dt;
  if (c.stuck > 9) { c.stuck = 0; c.ix = clamp(Math.round((c.x / S - 1) / 10), 0, 4); c.iy = clamp(Math.round((c.z / S - 1) / 10), 0, 5); c.wp = [lanePt(c.ix, c.iy, c.dir)]; }
}
// push a circle (person) out of a car rectangle; returns true if overlapped
function pushOutOfCar(o, r, c) {
  const ca = Math.cos(c.a), sa = Math.sin(c.a), dx = o.x - c.x, dz = o.z - c.z, lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca;
  const hx = c.L / 2 + r, hz = c.Wd / 2 + r; if (Math.abs(lx) >= hx || Math.abs(lz) >= hz) return false;
  const px = hx - Math.abs(lx), pz = hz - Math.abs(lz);
  let nlx = lx, nlz = lz; if (px < pz) nlx = Math.sign(lx || 1) * hx; else nlz = Math.sign(lz || 1) * hz;
  const nx = c.x + nlx * ca - nlz * sa, nz = c.z + nlx * sa + nlz * ca;
  if (!circleBlocked(nx, nz, r)) { o.x = nx; o.z = nz; }
  return true;
}
function spawnParked() {
  const spots = [];
  for (let ix = 0; ix < 5; ix++) for (let iy = 0; iy < 5; iy++) {
    spots.push([60 * ix + 1.05, 60 * iy + 12 + R(8, 40), Math.PI / 2]); spots.push([60 * ix + 10.95, 60 * iy + 12 + R(8, 40), -Math.PI / 2]);
    if (ix < 4) { spots.push([60 * ix + 12 + R(8, 40), 60 * iy + 10.95, 0]); spots.push([60 * ix + 12 + R(8, 40), 60 * iy + 1.05, Math.PI]); }
  }
  let n = 0;
  for (const s of spots.sort(() => Math.random() - 0.5)) { if (n >= 16) break; if (d2(s[0], s[1], 96, 125) < 15) continue; if (cars.some(c => d2(c.x, c.z, s[0], s[1]) < 7)) continue; if (carHits(s[0], s[1], s[2])) continue; newCar(s[0], s[1], s[2], null); n++; }
}
