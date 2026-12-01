// ============================================================
// PEOPLE: skinned procedural humans + procedural animation
// ============================================================
// bone indices
const B_HIP = 0, B_SPN = 1, B_CHS = 2, B_NCK = 3, B_HED = 4, B_SHL = 5, B_UAL = 6, B_FAL = 7, B_HAL = 8, B_SHR = 9, B_UAR = 10, B_FAR = 11, B_HAR = 12, B_THL = 13, B_SNL = 14, B_FTL = 15, B_THR = 16, B_SNR = 17, B_FTR = 18;
const BONE_DEF = [ // parent, local offset
  [-1, 0, 0.98, 0], [0, 0, 0.1, 0], [1, 0, 0.2, 0], [2, 0, 0.24, 0], [3, 0, 0.08, 0],
  [2, 0, 0.17, -0.12], [5, 0, 0, -0.09], [6, 0, -0.28, 0], [7, 0, -0.25, 0],
  [2, 0, 0.17, 0.12], [9, 0, 0, 0.09], [10, 0, -0.28, 0], [11, 0, -0.25, 0],
  [0, 0, -0.05, -0.1], [13, 0, -0.43, 0], [14, 0, -0.42, 0],
  [0, 0, -0.05, 0.1], [16, 0, -0.43, 0], [17, 0, -0.42, 0],
];
const BONE_W = []; // bind-pose world positions
for (let i = 0; i < BONE_DEF.length; i++) { const [p, x, y, z] = BONE_DEF[i]; const b = p < 0 ? [0, 0, 0] : BONE_W[p]; BONE_W.push([b[0] + x, b[1] + y, b[2] + z]); }
const HG_ = {
  sph: new THREE.SphereGeometry(1, 10, 7), sphLo: new THREE.SphereGeometry(1, 7, 5),
  hemi: new THREE.SphereGeometry(1, 10, 5, 0, Math.PI * 2, 0, Math.PI / 2),
  cap: (r, l) => new THREE.CapsuleGeometry(r, l, 3, 8), cyl: (r0, r1, h, s = 8) => new THREE.CylinderGeometry(r0, r1, h, s),
};
const SKIN = [0xf3d0b0, 0xe8b894, 0xd29a6e, 0xa86f48, 0x7a4a2c, 0xffe0c8];
const SHIRTS = [0xc0392b, 0x2e6da4, 0x27ae60, 0xd4ac0d, 0x8e44ad, 0x16a085, 0xd35400, 0xecf0f1, 0x2c3e50, 0xe86aa6, 0x222222, 0x7b1e1e, 0x5d6d7e, 0x9c7a54, 0x1f4e79];
const PANTS = [0x1f2f4f, 0x222222, 0x4a4a4a, 0x6b5537, 0x2b4a7a, 0x7a7a66, 0x3a3020];
const HAIRC = [0x2c1b0e, 0x111111, 0x6b3a1d, 0xd9b45a, 0x8a8a8a, 0xa0522d, 0x3b2314];
function partGeo(geo, color, bone) {
  const n = geo.attributes.position.count; colorize(geo, color);
  const si = new Uint16Array(n * 4), sw = new Float32Array(n * 4);
  for (let i = 0; i < n; i++) { si[i * 4] = bone; sw[i * 4] = 1; }
  geo.setAttribute('skinIndex', new THREE.Uint16BufferAttribute(si, 4)); geo.setAttribute('skinWeight', new THREE.BufferAttribute(sw, 4));
  return geo;
}
function bw(i, dx = 0, dy = 0, dz = 0) { const p = BONE_W[i]; return [p[0] + dx, p[1] + dy, p[2] + dz]; }
const personMat = new THREE.MeshLambertMaterial({ vertexColors: true });
function buildBody(o) {
  const P = [], f = o.female, skin = o.skin, shirt = o.shirt, pants = o.pants, shoes = o.shoes, hair = o.hair, sleeve = o.longSleeve ? shirt : skin;
  const add = (g, c, b, pos, sc, rot) => { if (sc) g.scale(...sc); if (rot) { g.rotateX(rot[0] || 0); g.rotateZ(rot[2] || 0); } g.translate(...pos); P.push(partGeo(g, c, b)); };
  // torso
  add(HG_.sph.clone(), pants, B_HIP, bw(B_HIP, 0, 0.0, 0), [0.13, 0.12, f ? 0.19 : 0.17]);
  add(HG_.sph.clone(), shirt, B_SPN, bw(B_SPN, 0, 0.07, 0), [0.12, 0.15, f ? 0.145 : 0.16]);
  add(HG_.sph.clone(), shirt, B_CHS, bw(B_CHS, 0, 0.09, 0), [f ? 0.135 : 0.14, 0.17, f ? 0.17 : 0.205]);
  add(HG_.sph.clone(), shirt, B_CHS, bw(B_CHS, 0, 0.17, -0.15), [0.08, 0.065, 0.085]); add(HG_.sph.clone(), shirt, B_CHS, bw(B_CHS, 0, 0.17, 0.15), [0.08, 0.065, 0.085]);
  if (o.jacket) { add(HG_.sph.clone(), o.jacket, B_CHS, bw(B_CHS, -0.005, 0.07, 0), [0.15, 0.18, 0.215]); }
  // belt
  add(HG_.cyl(0.155, 0.155, 0.05, 12), 0x1a1a1a, B_HIP, bw(B_HIP, 0, 0.07, 0), [0.85, 1, 1.12]);
  // neck & head
  add(HG_.cyl(0.05, 0.055, 0.12), skin, B_NCK, bw(B_NCK, 0, 0.03, 0));
  add(HG_.sph.clone(), skin, B_HED, bw(B_HED, 0, 0.1, 0), [0.095, 0.115, 0.085]);
  add(HG_.sphLo.clone(), skin, B_HED, bw(B_HED, 0.025, 0.03, 0), [0.07, 0.055, 0.065]); // jaw
  add(HG_.sphLo.clone(), skin, B_HED, bw(B_HED, 0.1, 0.09, 0), [0.025, 0.035, 0.018]); // nose
  add(HG_.sphLo.clone(), skin, B_HED, bw(B_HED, 0, 0.1, -0.088), [0.02, 0.03, 0.012]); add(HG_.sphLo.clone(), skin, B_HED, bw(B_HED, 0, 0.1, 0.088), [0.02, 0.03, 0.012]);
  add(HG_.sphLo.clone(), 0xffffff, B_HED, bw(B_HED, 0.082, 0.125, -0.033), [0.012, 0.012, 0.018]); add(HG_.sphLo.clone(), 0xffffff, B_HED, bw(B_HED, 0.082, 0.125, 0.033), [0.012, 0.012, 0.018]);
  add(HG_.sphLo.clone(), 0x2a1a10, B_HED, bw(B_HED, 0.091, 0.125, -0.033), [0.006, 0.01, 0.01]); add(HG_.sphLo.clone(), 0x2a1a10, B_HED, bw(B_HED, 0.091, 0.125, 0.033), [0.006, 0.01, 0.01]);
  add(new THREE.BoxGeometry(0.01, 0.008, 0.035), hair, B_HED, bw(B_HED, 0.088, 0.148, -0.033)); add(new THREE.BoxGeometry(0.01, 0.008, 0.035), hair, B_HED, bw(B_HED, 0.088, 0.148, 0.033));
  add(new THREE.BoxGeometry(0.01, 0.008, 0.04), f ? 0xb04050 : 0x8a4a3a, B_HED, bw(B_HED, 0.086, 0.055, 0));
  if (o.beard) add(HG_.sphLo.clone(), hair, B_HED, bw(B_HED, 0.035, 0.035, 0), [0.07, 0.05, 0.072]);
  if (o.glasses) { add(new THREE.BoxGeometry(0.012, 0.028, 0.16), 0x111111, B_HED, bw(B_HED, 0.094, 0.125, 0)); }
  const hs = o.hairStyle;
  if (hs == 'cap') { add(HG_.hemi.clone(), o.capCol || 0x203060, B_HED, bw(B_HED, -0.005, 0.15, 0), [0.103, 0.09, 0.095]); add(HG_.cyl(0.09, 0.09, 0.012, 12), o.capCol || 0x203060, B_HED, bw(B_HED, 0.07, 0.155, 0), [1.1, 1, 1]); }
  else if (hs == 'hat') { add(HG_.cyl(0.085, 0.095, 0.1, 12), o.capCol || 0x6b5a3a, B_HED, bw(B_HED, 0, 0.24, 0)); add(HG_.cyl(0.16, 0.16, 0.012, 14), o.capCol || 0x6b5a3a, B_HED, bw(B_HED, 0, 0.19, 0)); }
  else if (hs != 'bald') {
    add(HG_.hemi.clone(), hair, B_HED, bw(B_HED, -0.008, 0.12, 0), [0.102, hs == 'buzz' ? 0.09 : 0.11, 0.093]);
    if (hs == 'long') { add(HG_.sph.clone(), hair, B_HED, bw(B_HED, -0.06, 0.03, 0), [0.055, 0.16, 0.095]); }
    if (hs == 'bob') { add(HG_.sph.clone(), hair, B_HED, bw(B_HED, -0.03, 0.07, 0), [0.08, 0.1, 0.1]); }
    if (hs == 'pony') { add(HG_.sph.clone(), hair, B_HED, bw(B_HED, -0.12, 0.1, 0), [0.04, 0.1, 0.035]); }
  }
  // arms
  for (const [ua, fa, ha] of [[B_UAL, B_FAL, B_HAL], [B_UAR, B_FAR, B_HAR]]) {
    const r = f ? 0.04 : 0.047;
    add(HG_.cap(r, 0.2), o.longSleeve || !o.tank ? shirt : skin, ua, bw(ua, 0, -0.14, 0));
    if (o.jacket) add(HG_.cap(r + 0.01, 0.2), o.jacket, ua, bw(ua, 0, -0.14, 0));
    add(HG_.cap(r * 0.85, 0.17), o.jacket || (o.longSleeve ? shirt : skin), fa, bw(fa, 0, -0.12, 0));
    add(HG_.sphLo.clone(), skin, ha, bw(ha, 0.005, -0.055, 0), [0.03, 0.065, 0.045]);
    add(HG_.cap(0.012, 0.035), skin, ha, bw(ha, 0.03, -0.04, ua == B_UAL ? 0.02 : -0.02), null, [0.4, 0, -0.5]);
  }
  // legs
  for (const [th, sn, ft] of [[B_THL, B_SNL, B_FTL], [B_THR, B_SNR, B_FTR]]) {
    const skirt = o.dress;
    add(HG_.cap(f ? 0.072 : 0.075, 0.3), skirt ? skin : pants, th, bw(th, 0, -0.21, 0));
    add(HG_.cap(f ? 0.052 : 0.058, 0.32), skirt || o.shorts ? skin : pants, sn, bw(sn, 0, -0.21, 0));
    add(HG_.sphLo.clone(), shoes, ft, bw(ft, 0.05, -0.03, 0), [0.12, 0.05, 0.052]);
    if (f && o.heels) add(HG_.cyl(0.012, 0.01, 0.06, 5), shoes, ft, bw(ft, -0.05, -0.06, 0));
  }
  if (o.dress) add(HG_.cyl(0.16, 0.3, 0.5, 14), o.dressCol || shirt, B_HIP, bw(B_HIP, 0, -0.17, 0));
  return mergeGeos(P);
}
function randLook(o = {}) {
  const female = o.female ?? Math.random() < 0.45;
  const look = Object.assign({
    female, skin: pick(SKIN), shirt: pick(SHIRTS), pants: pick(PANTS), shoes: pick([0x1a1a1a, 0x3a2a1a, 0xeeeeee, 0x5a1a1a]), hair: pick(HAIRC),
    hairStyle: female ? pick(['long', 'bob', 'pony', 'long']) : pick(['short', 'short', 'buzz', 'bald', 'cap', 'short']),
    longSleeve: Math.random() < 0.5, dress: female && Math.random() < 0.35, jacket: Math.random() < 0.25 ? pick([0x2a2a2a, 0x4a3a2a, 0x1f3a5a, 0x5a1a1a]) : null,
    beard: !female && Math.random() < 0.2, glasses: Math.random() < 0.15, heels: female && Math.random() < 0.5, capCol: pick([0x203060, 0xa02020, 0x111111, 0x2a6a2a]),
    scale: R(0.93, 1.06) * (female ? 0.95 : 1),
  }, o);
  return look;
}
// --- create a character instance (SkinnedMesh with its own skeleton)
function makePerson(o = {}) {
  const look = randLook(o);
  const geo = buildBody(look);
  geo.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, 0.9, 0), 2.2);
  const bones = BONE_DEF.map(() => new THREE.Bone());
  BONE_DEF.forEach(([p, x, y, z], i) => { bones[i].position.set(x, y, z); if (p >= 0) bones[p].add(bones[i]); });
  const mesh = new THREE.SkinnedMesh(geo, o.material || personMat);
  mesh.add(bones[0]); mesh.bind(new THREE.Skeleton(bones));
  mesh.castShadow = !LOWQ; mesh.frustumCulled = true;
  const g = new THREE.Group(); g.add(mesh); mesh.scale.setScalar(look.scale);
  let gun = null;
  if (o.armed) { gun = makeHeldGun(o.armed); bones[B_HAR].add(gun); }
  if (LOWQ) { const sh = new THREE.Mesh(PSHADOW, shadowMat); sh.position.y = 0.02; g.add(sh); }
  scene.add(g);
  return { g, mesh, bones, gun, look, rot: new Float32Array(19 * 3), hipY: 0.98, hipX: 0 };
}
const PSHADOW = new THREE.CircleGeometry(0.42, 14).rotateX(-Math.PI / 2);
const shadowMat = new THREE.MeshBasicMaterial({ color: 0, transparent: true, opacity: 0.3, depthWrite: false });
function makeHeldGun(kind) {
  const b = new Batch();
  if (kind == 'rifle') { b.box(0, -0.25, 0, 0.05, 0.6, 0.05, 0x1a1a1a); b.box(0, 0.1, 0, 0.06, 0.3, 0.06, 0x6a4020); b.box(0.06, -0.15, 0, 0.12, 0.05, 0.04, 0x111111); }
  else { b.box(0, -0.1, 0, 0.035, 0.18, 0.025, 0x151515); b.box(0.05, -0.02, 0, 0.09, 0.03, 0.025, 0x151515); }
  const m = new THREE.Mesh(mergeGeos(b.list), vcMat); m.position.set(0.03, -0.08, 0); m.userData.shared = 0; return m;
}
function disposePerson(m) { scene.remove(m.g); m.mesh.geometry.dispose(); if (m.mesh.skeleton) m.mesh.skeleton.dispose(); }

// ---------------- procedural animation ----------------
const _pose = new Float32Array(19 * 3);
function P(i, x, y, z) { _pose[i * 3] = x; _pose[i * 3 + 1] = y; _pose[i * 3 + 2] = z; }
function poseClear() { _pose.fill(0); }
// gait: phase ph, run blend r (0 walk, 1 run), amplitude a (0..1), limp
function poseGait(ph, r, a, limp = 0) {
  const s = Math.sin(ph), c = Math.cos(ph);
  const thA = lerp(0.42, 0.75, r) * a, knA = lerp(0.75, 1.5, r) * a;
  for (const [th, sn, ft, off] of [[B_THL, B_SNL, B_FTL, 0], [B_THR, B_SNR, B_FTR, Math.PI]]) {
    const p = ph + off, sp = Math.sin(p), cp = Math.cos(p);
    const lim = (off == 0 ? 1 - limp * 0.6 : 1);
    const thigh = thA * sp * lim + 0.05 * r * a;
    const knee = -(0.08 + knA * Math.pow(Math.max(0, cp), 1.6) * lim + (r * 0.3 * a) * Math.max(0, -sp));
    P(th, 0, 0, thigh); P(sn, 0, 0, knee); P(ft, 0, 0, -(thigh + knee) * 0.55 - 0.1 * Math.max(0, sp) * a);
  }
  const armA = lerp(0.35, 0.85, r) * a;
  P(B_UAL, 0.08, 0, -armA * s + 0.05); P(B_UAR, -0.08, 0, armA * s + 0.05);
  const elb = lerp(0.2, 1.5, r) * Math.max(0.2, a);
  P(B_FAL, 0, 0, elb + armA * 0.25 * Math.max(0, -s)); P(B_FAR, 0, 0, elb + armA * 0.25 * Math.max(0, s));
  P(B_HIP, 0, 0.12 * a * s, 0.03 * a * c); P(B_SPN, 0, -0.06 * a * s, -0.06 * r * a); P(B_CHS, 0, -0.12 * a * s, -0.1 * r * a);
  P(B_HED, 0, 0.1 * a * s, 0.08 * r * a);
  P(B_SHL, 0, 0, 0); P(B_SHR, 0, 0, 0); P(B_HAL, 0, 0, 0.1); P(B_HAR, 0, 0, 0.1);
  return { hy: 0.98 - lerp(0.03, 0.07, r) * a * (0.5 - 0.5 * Math.cos(ph * 2)) - r * 0.04 * a - limp * 0.03 * Math.max(0, s), hx: 0 };
}
function poseIdle(t, kind) {
  const br = Math.sin(t * 1.6) * 0.02, sw = Math.sin(t * 0.37) * 0.04;
  P(B_THL, 0, 0, 0.02 + sw * 0.5); P(B_THR, 0, 0, -0.02 - sw * 0.5); P(B_SNL, 0, 0, -0.06); P(B_SNR, 0, 0, -0.06); P(B_FTL, 0, 0, 0.03); P(B_FTR, 0, 0, 0.03);
  P(B_HIP, 0, sw, sw * 0.4); P(B_SPN, 0, 0, br); P(B_CHS, 0, 0, br * 0.5);
  P(B_UAL, 0.1, 0, 0.05); P(B_UAR, -0.1, 0, 0.05); P(B_FAL, 0, 0, 0.18 + br); P(B_FAR, 0, 0, 0.18 + br); P(B_HAL, 0, 0, 0.1); P(B_HAR, 0, 0, 0.1);
  P(B_HED, 0, Math.sin(t * 0.23) * 0.35 * (Math.sin(t * 0.11) > 0.3 ? 1 : 0.2), Math.sin(t * 0.5) * 0.03);
  if (kind == 'phone') { P(B_UAR, 0.35, 0, 0.25); P(B_FAR, -0.2, 0.3, 2.45); P(B_HED, 0, 0.1, 0.12); }
  else if (kind == 'cross') { P(B_UAL, -0.25, 0, 0.35); P(B_UAR, 0.25, 0, 0.35); P(B_FAL, 1.1, 0, 1.4); P(B_FAR, -1.1, 0, 1.4); }
  else if (kind == 'talk') { const g = Math.sin(t * 3.1), h = Math.sin(t * 2.3 + 1); P(B_UAR, 0.15, 0, 0.35 + g * 0.2); P(B_FAR, 0, 0.3, 1.1 + h * 0.4); P(B_UAL, -0.15, 0, 0.15 + h * 0.15); P(B_FAL, 0, -0.3, 0.6 + g * 0.3); P(B_HED, 0, 0, Math.sin(t * 4) * 0.05); }
  else if (kind == 'pockets') { P(B_UAL, 0.18, 0, -0.15); P(B_UAR, -0.18, 0, -0.15); P(B_FAL, 0.2, 0, 0.5); P(B_FAR, -0.2, 0, 0.5); }
  return { hy: 0.98 - Math.abs(sw) * 0.02, hx: 0 };
}
function poseHandsUp(t) {
  poseIdle(t * 3);
  const tr = Math.sin(t * 25) * 0.04;
  P(B_UAL, -0.45, 0, 2.6 + tr); P(B_UAR, 0.45, 0, 2.6 - tr); P(B_FAL, 0, 0, 0.5); P(B_FAR, 0, 0, 0.5); P(B_HAL, 0, 0, -0.3); P(B_HAR, 0, 0, -0.3);
  P(B_CHS, 0, 0, 0.12); P(B_HED, 0, 0, 0.1 + tr);
  return { hy: 0.97, hx: -0.02 };
}
function poseCower(t) {
  const tr = Math.sin(t * 22) * 0.03;
  P(B_THL, -0.2, 0, 1.55); P(B_THR, 0.2, 0, 1.45); P(B_SNL, 0, 0, -2.3); P(B_SNR, 0, 0, -2.2); P(B_FTL, 0, 0, 0.7); P(B_FTR, 0, 0, 0.7);
  P(B_HIP, 0, 0, -0.1); P(B_SPN, 0, 0, -0.45); P(B_CHS, 0, 0, -0.45 + tr); P(B_HED, 0, 0, -0.3);
  P(B_UAL, -0.6, 0, 2.4); P(B_UAR, 0.6, 0, 2.4); P(B_FAL, 0.6, 0, 2.2); P(B_FAR, -0.6, 0, 2.2);
  return { hy: 0.5, hx: -0.12 };
}
function poseAim(t, ph, a) {
  const g = poseGait(ph, 0, a);
  P(B_UAR, 0.05, 0.15, Math.PI / 2 - 0.05); P(B_FAR, 0, 0, 0.05); P(B_HAR, 0, 0, 0);
  P(B_UAL, -0.35, -0.6, 1.35); P(B_FAL, 0.2, 0, 0.75);
  P(B_CHS, 0, 0.12, 0); P(B_SPN, 0, 0.1, 0); P(B_HED, 0, -0.2, 0);
  return g;
}
function poseDance(t, k = 0) {
  const b = Math.sin(t * 6.5), s = Math.sin(t * 3.25);
  P(B_THL, 0, 0, 0.15 + b * 0.12); P(B_THR, 0, 0, -0.1 - b * 0.12); P(B_SNL, 0, 0, -0.35 - Math.max(0, b) * 0.3); P(B_SNR, 0, 0, -0.35 - Math.max(0, -b) * 0.3);
  P(B_FTL, 0, 0, 0.2); P(B_FTR, 0, 0, 0.2);
  P(B_HIP, s * 0.12, s * 0.25, 0); P(B_SPN, -s * 0.1, -s * 0.15, 0); P(B_CHS, 0, -s * 0.1, 0.05);
  if (k % 2) { P(B_UAL, -0.5, 0, 2.7 + b * 0.2); P(B_UAR, 0.5, 0, 2.7 - b * 0.2); P(B_FAL, 0, 0, 0.6); P(B_FAR, 0, 0, 0.6); }
  else { P(B_UAL, -0.3, 0, 0.9 + s * 0.6); P(B_UAR, 0.3, 0, 0.9 - s * 0.6); P(B_FAL, 0, 0, 1.6); P(B_FAR, 0, 0, 1.6); }
  P(B_HED, 0, s * 0.3, b * 0.1);
  return { hy: 0.93 + Math.abs(b) * 0.04, hx: 0 };
}
function poseSit() {
  P(B_THL, -0.08, 0, 1.45); P(B_THR, 0.08, 0, 1.45); P(B_SNL, 0, 0, -1.4); P(B_SNR, 0, 0, -1.4); P(B_FTL, 0, 0, 0); P(B_FTR, 0, 0, 0);
  P(B_SPN, 0, 0, 0.1); P(B_CHS, 0, 0, 0.05);
  P(B_UAL, -0.25, 0, 0.9); P(B_UAR, 0.25, 0, 0.9); P(B_FAL, 0.3, 0, 0.6); P(B_FAR, -0.3, 0, 0.6);
  return { hy: 0.55, hx: 0 };
}
function poseDead(f, dir, seedv) {
  // f: 0..1 collapse progress. dir: +1 falls backward, -1 forward
  const k = clamp(f / 0.35, 0, 1), fall = clamp((f - 0.2) / 0.8, 0, 1), ff = fall * fall;
  P(B_THL, 0, 0, 0.9 * k * (1 - fall) + 0.1 * seedv); P(B_THR, 0, 0, 0.7 * k * (1 - fall) + (dir > 0 ? 0.35 : -0.2) * fall);
  P(B_SNL, 0, 0, -1.4 * k * (1 - fall) - 0.15 * fall); P(B_SNR, 0, 0, -1.2 * k * (1 - fall) - 0.5 * fall * seedv);
  P(B_HIP, 0, 0.3 * seedv * fall, dir * ff * 1.52);
  P(B_SPN, 0, 0, -0.2 * k * (1 - fall)); P(B_CHS, 0, 0, -0.1 * k);
  P(B_UAL, -0.4 - 1.0 * fall * seedv, 0, (dir > 0 ? 1.8 : 0.4) * fall + 0.4 * k); P(B_UAR, 0.4 + 0.9 * fall, 0, (dir > 0 ? 2.4 : 0.2) * fall * (0.5 + seedv * 0.5) + 0.4 * k);
  P(B_FAL, 0, 0, 0.6 * fall); P(B_FAR, 0, 0, 0.3 + 0.8 * fall * seedv);
  P(B_HED, 0, 0.5 * seedv * fall, -0.2 * dir * fall);
  return { hy: lerp(lerp(0.98, 0.62, k), 0.16, ff), hx: -dir * 0.35 * ff };
}
// apply current _pose to a person with smoothing
function applyPose(m, base, k, dt, extra) {
  const a = 1 - Math.exp(-k * dt), b = m.bones, rot = m.rot;
  for (let i = 0; i < 19; i++) {
    const j = i * 3; rot[j] += (_pose[j] - rot[j]) * a; rot[j + 1] += (_pose[j + 1] - rot[j + 1]) * a; rot[j + 2] += (_pose[j + 2] - rot[j + 2]) * a;
    b[i].rotation.set(rot[j], rot[j + 1], rot[j + 2]);
  }
  m.hipY += (base.hy - m.hipY) * a; m.hipX += (base.hx - m.hipX) * a;
  b[0].position.set(m.hipX, m.hipY, 0);
  if (extra) extra(b);
}
function snapPose(m, base) { for (let i = 0; i < 57; i++) m.rot[i] = _pose[i]; m.hipY = base.hy; m.hipX = base.hx; applyPose(m, base, 1000, 1); }

// ---------------- speech bubbles ----------------
const bubbles = []; const bubbleCache = {};
function bubbleTex(text) {
  if (bubbleCache[text]) return bubbleCache[text];
  const t = canvasTex(256, 64, g => { g.font = 'bold 22px system-ui,Arial'; const w = Math.min(244, g.measureText(text).width + 24); g.fillStyle = 'rgba(255,255,255,.95)'; const x = (256 - w) / 2; g.beginPath(); g.roundRect ? g.roundRect(x, 6, w, 40, 12) : g.rect(x, 6, w, 40); g.fill(); g.beginPath(); g.moveTo(120, 46); g.lineTo(136, 46); g.lineTo(128, 58); g.fill(); g.fillStyle = '#111'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, 128, 27, 236); });
  bubbleCache[text] = t; return t;
}
for (let i = 0; i < 6; i++) { const s = new THREE.Sprite(new THREE.SpriteMaterial({ transparent: true, depthTest: true, toneMapped: false })); s.scale.set(1.6, 0.4, 1); s.visible = false; scene.add(s); bubbles.push({ s, life: 0, ped: null }); }
let bubIdx = 0;
function say(ped, text, dur = 2.5) {
  if (!ped || ped.dead) return; if (ped.sayCd > 0) return; ped.sayCd = 6;
  const b = bubbles[bubIdx++ % bubbles.length]; b.s.material.map = bubbleTex(text); b.s.material.needsUpdate = true; b.s.visible = true; b.life = dur; b.ped = ped;
}
function updateBubbles(dt) { for (const b of bubbles) { if (b.life <= 0) continue; b.life -= dt; if (b.life <= 0 || !b.ped || b.ped.removed) { b.s.visible = false; continue; } b.s.position.set(b.ped.x, 2.25 * (b.ped.m.look.scale || 1), b.ped.z); b.s.material.opacity = Math.min(1, b.life * 2); } }
const LINES = {
  bump: ['Эй, полегче!', 'Смотри куда прёшь!', 'Ай!', 'Ты чего толкаешься?', 'Осторожнее!'],
  car: ['Эй! Куда гонишь?!', 'Совсем без тормозов?!', 'Псих!', 'Аааа!'],
  gun: ['Не стреляй!', 'Пожалуйста, не надо!', 'Всё, всё, спокойно!', 'У меня ничего нет!'],
  hi: ['Привет!', 'Хорошая погода.', 'Неон-Сити не спит!', 'Ты не местный, да?', 'Классная куртка.', 'Видел, что в клубе творится?'],
  panic: ['Помогите!', 'Полиция!', 'Бежим!', 'Стреляют!!'],
  car2: ['Моя машина!', 'Верни тачку!', 'Угонщик!'],
};
