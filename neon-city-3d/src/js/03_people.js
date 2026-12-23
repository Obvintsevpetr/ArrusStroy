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
const b64 = d => { const s = atob(d), a = new Uint8Array(s.length); for (let i = 0; i < a.length; i++) a[i] = s.charCodeAt(i); return a.buffer; };
const partCache = {};
function bodyPart(name) { // decode a sculpted part: positions, normals, region ids, skin weights
  let p = partCache[name]; if (p) return p; const D = BODY_DATA[name], b = b64(D.d), n = D.n; let o = 0; const pos = new Int16Array(b, 0, n * 3); o = n * 6; const idx = new Uint16Array(b.slice(o, o + D.t * 2)); o += D.t * 2; const sk = new Uint8Array(b, o, n * 8); o += n * 8; const nor = new Int8Array(b, o, n * 3); o += n * 3; const reg = new Uint8Array(b, o, n);
  p = partCache[name] = { n, t: D.t, pos: Float32Array.from(pos, v => v / 16384), idx, sk, nor, reg }; delete BODY_DATA[name]; return p;
}
// region order: skin, top, legs, shoe, hair, eye, iris, lip, brow, belt, sole, cap, nail
const PMID = { skin: .25, hair: .4, eye: .1 };
const PERSON_BODY = `{ if(vMid<.49){ if(vMid>.34){ float st=vnoise(vec2(vOP.z*320.+vOP.x*60.,vOP.y*22.+vOP.x*30.)); diffuseColor.rgb*=.62+.75*st; g_rough=.42; } else if(vMid>.18){ vec3 V=normalize(cameraPosition-vWP); float po=vnoise(vOP.xy*900.+vOP.z*700.); g_rough=.50+.12*po; float rim=pow(1.-max(0.,dot(wN,V)),2.); float w=clamp(dot(wN,uSun)*.5+.5,0.,1.); totalEmissiveRadiance+=diffuseColor.rgb*vec3(.16,.05,.03)*uAmb*(w*(1.-w)*1.6+rim*.25)*g_sky; } else { g_rough=.06; } } }`;
const personMat = patchStd(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.75 }), { id: 'person', mid: true, two: M_FABRIC, scl: .28, nrm: .3, fpars: 'uniform vec3 uAmb;', body: PERSON_BODY });
function buildBody(o, lod) {
  const f = o.female, sx = lod ? '_l' : '', L = ['body' + (f ? o.dress ? 'D' : 'F' : 'M'), 'arm' + (f ? 'F' : 'M') + (o.longSleeve || o.jacket ? 'L' : 'S'), 'hand', 'head' + (f ? 'F' : 'M')]; if (o.hairStyle != 'bald') L.push('hair_' + (BODY_DATA['hair_' + o.hairStyle + sx] || partCache['hair_' + o.hairStyle + sx] ? o.hairStyle : 'short'));
  const P = L.map(k => bodyPart(k + sx)); let nv = 0, ni = 0; for (const p of P) { nv += p.n; ni += p.t; }
  const col = (h, k = 1) => { const c = new THREE.Color(h); return [c.r * k, c.g * k, c.b * k]; }, skin = col(o.skin), hair = col(o.hair), top = o.dress && f ? o.dressCol ?? o.shirt : o.jacket || o.shirt;
  const tone = Math.min(1, skin[0] * 1.2), C = [skin, col(top), col(o.pants), col(o.shoes), hair, [.80, .78, .74], col(pick([0x3a2414, 0x2a1a10, 0x3f5a6a, 0x4a5a38])), f ? [skin[0] * .72, skin[1] * .34, skin[2] * .32] : [skin[0] * .80, skin[1] * .52, skin[2] * .48], hair.map(v => v * .8), [.02, .018, .016], [.07, .065, .06], col(o.capCol || 0x203060), skin];
  const M = [PMID.skin, M_FABRIC, M_FABRIC, 0, PMID.hair, PMID.eye, PMID.eye, PMID.skin, PMID.hair, PMID.eye, 0, M_FABRIC, PMID.skin];
  const pos = new Float32Array(nv * 3), nor = new Int8Array(nv * 3), co = new Uint8Array(nv * 3), mid = new Float32Array(nv), si = new Uint8Array(nv * 4), sw = new Uint8Array(nv * 4), ix = nv > 65535 ? new Uint32Array(ni) : new Uint16Array(ni); let v = 0, q = 0; const enc = x => Math.round(Math.sqrt(clamp(x, 0, 1)) * 255);
  P.forEach((p, pi) => {
    pos.set(p.pos, v * 3); nor.set(p.nor, v * 3); for (let i = 0; i < p.t; i++) ix[q + i] = p.idx[i] + v; q += p.t; const head = pi == 3;
    for (let i = 0; i < p.n; i++) {
      const r = p.reg[i], c = C[r]; let k = 1, x = p.pos[i * 3], y = p.pos[i * 3 + 1], z = Math.abs(p.pos[i * 3 + 2]), R_ = c[0], G_ = c[1], B_ = c[2];
      if (r == 0 && head) { const ck = Math.exp(-(((y - 1.683) / .022) ** 2) - ((z - .042) / .022) ** 2) * (x > .03 ? 1 : 0) + Math.exp(-(((y - 1.69) / .018) ** 2) - (z / .014) ** 2) * (x > .09 ? 1 : 0); R_ *= 1 + .05 * ck; G_ *= 1 - .16 * ck; B_ *= 1 - .16 * ck; const es = Math.exp(-(((y - 1.713) / .014) ** 2) - ((z - .032) / .02) ** 2) * (x > .06 ? 1 : 0); k *= 1 - .16 * es; const jaw = clamp((1.672 - y) / .02, 0, 1) * clamp((x + .004 + (1.672 - y) * .2) / .025, 0, 1) * clamp((y - 1.575) / .02, 0, 1); if (!f) { const m = o.beard ? .82 : .20 * (o.stubble ?? 1); const w = jaw * m; R_ = lerp(R_, hair[0] * (o.beard ? 1 : .6 + R_ * .3), w); G_ = lerp(G_, hair[1] * (o.beard ? 1 : .6 + G_ * .3), w); B_ = lerp(B_, hair[2] * (o.beard ? 1 : .6 + B_ * .3), w); } }
      if (r == 1 && !o.dress && o.jacket && pi == 0 && x > .06 && z < .035 + (y - 1.0) * .05) { const s = C.sh || (C.sh = col(o.shirt)); R_ = s[0]; G_ = s[1]; B_ = s[2]; }
      if (r == 1 && o.stripe && !o.jacket && Math.floor(y * 14) % 2) { R_ *= .45; G_ *= .45; B_ *= .45; }
      const j = (v + i) * 3; co[j] = enc(R_ * k); co[j + 1] = enc(G_ * k); co[j + 2] = enc(B_ * k); mid[v + i] = M[r]; const a = (v + i) * 4, s = i * 8; for (let e = 0; e < 4; e++) { si[a + e] = p.sk[s + e]; sw[a + e] = p.sk[s + 4 + e]; }
    }
    v += p.n;
  });
  const cf = new Float32Array(nv * 3); for (let i = 0; i < cf.length; i++) { const e = co[i] / 255; cf[i] = e * e; }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.BufferAttribute(nor, 3, true)); g.setAttribute('color', new THREE.BufferAttribute(cf, 3)); g.setAttribute('mid', new THREE.BufferAttribute(mid, 1)); g.setAttribute('skinIndex', new THREE.BufferAttribute(si, 4)); g.setAttribute('skinWeight', new THREE.BufferAttribute(sw, 4, true)); g.setIndex(new THREE.BufferAttribute(ix, 1)); g.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, 0.9, 0), 2.2); return g;
}
const glassesGeo = (() => { const b = new Batch(); for (const s of [-1, 1]) { const t = new THREE.TorusGeometry(.0205, .0022, 5, 16).rotateY(Math.PI / 2); t.scale(1, .82, 1); t.translate(.106, .1165, s * .032); b.add(t, 0x0c0c0e); const l = new THREE.CircleGeometry(.0205, 16).rotateY(Math.PI / 2); l.scale(1, .82, 1); l.translate(.1065, .1165, s * .032); b.add(l, 0x050608); b.box(.055, .1205, s * .074, .10, .003, .0025, 0x0c0c0e); } b.box(.108, .121, 0, .003, .003, .02, 0x0c0c0e); return mergeGeos(b.list); })(), glassesMat = stdMat({ vertexColors: true, roughness: .12, metalness: .3 }, { detail: false });
function randLook(o = {}) {
  const female = o.female ?? Math.random() < 0.45;
  const look = Object.assign({
    female, skin: pick(SKIN), shirt: pick(SHIRTS), pants: pick(PANTS), shoes: pick([0x1a1a1a, 0x3a2a1a, 0xeeeeee, 0x5a1a1a]), hair: pick(HAIRC),
    hairStyle: female ? pick(['long', 'bob', 'pony', 'long']) : pick(['short', 'short', 'buzz', 'bald', 'cap', 'short']),
    longSleeve: Math.random() < 0.5, dress: female && Math.random() < 0.35, jacket: Math.random() < 0.25 ? pick([0x2a2a2a, 0x4a3a2a, 0x1f3a5a, 0x5a1a1a]) : null,
    stripe: Math.random() < .14, stubble: Math.random(), beard: !female && Math.random() < 0.2, glasses: Math.random() < 0.15, heels: female && Math.random() < 0.5, capCol: pick([0x203060, 0xa02020, 0x111111, 0x2a6a2a]),
    scale: R(0.93, 1.06) * (female ? 0.95 : 1),
  }, o);
  return look;
}
// --- create a character instance (SkinnedMesh with its own skeleton)
function makePerson(o = {}) {
  const look = randLook(o);
  const irisSeed = 0, geo = buildBody(look, true);
  const bones = BONE_DEF.map(() => new THREE.Bone());
  BONE_DEF.forEach(([p, x, y, z], i) => { bones[i].position.set(x, y, z); if (p >= 0) bones[p].add(bones[i]); });
  const mesh = new THREE.SkinnedMesh(geo, o.material || personMat);
  mesh.add(bones[0]); mesh.bind(new THREE.Skeleton(bones));
  mesh.castShadow = true; mesh.receiveShadow = true; mesh.frustumCulled = true;
  const g = new THREE.Group(); g.add(mesh); mesh.scale.setScalar(look.scale);
  if (look.glasses) { const gl = new THREE.Mesh(glassesGeo, glassesMat); gl.userData.shared = 1; bones[B_HED].add(gl); }
  let gun = null;
  if (o.armed) { gun = makeHeldGun(o.armed); bones[B_HAR].add(gun); }
  if (LOWQ) { const sh = new THREE.Mesh(PSHADOW, shadowMat); sh.position.y = 0.02; g.add(sh); }
  scene.add(g);
  return { g, mesh, bones, gun, look, lodL: geo, lodH: null, rot: new Float32Array(19 * 3), hipY: 0.98, hipX: 0 };
}
const PSHADOW = new THREE.CircleGeometry(0.42, 14).rotateX(-Math.PI / 2);
const shadowMat = new THREE.MeshBasicMaterial({ color: 0, transparent: true, opacity: 0.3, depthWrite: false });
function makeHeldGun(kind) {
  const b = new Batch();
  if (kind == 'rifle') { b.box(0, -0.25, 0, 0.05, 0.6, 0.05, 0x1a1a1a); b.box(0, 0.1, 0, 0.06, 0.3, 0.06, 0x6a4020); b.box(0.06, -0.15, 0, 0.12, 0.05, 0.04, 0x111111); }
  else { b.box(0, -0.1, 0, 0.035, 0.18, 0.025, 0x151515); b.box(0.05, -0.02, 0, 0.09, 0.03, 0.025, 0x151515); }
  const m = new THREE.Mesh(mergeGeos(b.list), vcMat); m.position.set(0.03, -0.08, 0); m.userData.shared = 0; return m;
}
// detailed mesh close to the camera, light one further away
let lodBudget = 0;
function personLOD(m, dist) {
  const near = m.mesh.geometry === m.lodH, want = dist < (near ? 15 : 12) && QUAL >= 1; if (want == near) return;
  if (want) { if (!m.lodH) { if (lodBudget > 0) return; lodBudget = 2; m.lodH = buildBody(m.look, false); } m.mesh.geometry = m.lodH; } else { m.mesh.geometry = m.lodL; if (m.lodH) { m.lodH.dispose(); m.lodH = null; } }
}
function disposePerson(m) { scene.remove(m.g); if (m.lodH) m.lodH.dispose(); m.lodL.dispose(); if (m.mesh.skeleton) m.mesh.skeleton.dispose(); }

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
