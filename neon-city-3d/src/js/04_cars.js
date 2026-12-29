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
const glassMat = stdMat({ color: 0x0c1218, transparent: true, opacity: 0.55, roughness: 0.04, metalness: 0.35, side: THREE.DoubleSide, depthWrite: false });
const headMat = new THREE.MeshBasicMaterial({ color: 0xfff6e0, toneMapped: false });
const revMat = new THREE.MeshBasicMaterial({ color: 0x666666, toneMapped: false });
const burnt = phong(0x1c1816, 5, 0x111111);
const plateTex = []; for (let i = 0; i < 8; i++) { const L = 'АВЕКМНОРСТУХ'; plateTex.push(canvasTex(128, 32, g => { g.fillStyle = '#f4f4f4'; g.fillRect(0, 0, 128, 32); g.strokeStyle = '#111'; g.lineWidth = 2; g.strokeRect(1, 1, 126, 30); g.fillStyle = '#111'; g.font = 'bold 20px Arial'; g.textBaseline = 'middle'; g.fillText(pick([...L]) + (100 + Math.random() * 899 | 0) + pick([...L]) + pick([...L]), 6, 17); g.font = 'bold 12px Arial'; g.fillText('' + (10 + Math.random() * 89 | 0), 100, 12); g.fillStyle = '#1133aa'; g.fillRect(98, 20, 26, 8); })); }
const plateGeo = new THREE.PlaneGeometry(0.52, 0.13);
const carPaintOld = col => cachedMat('car' + col, () => patchStd(new THREE.MeshPhysicalMaterial({ color: col, roughness: .42, metalness: .55, clearcoat: 1, clearcoatRoughness: .04 }), { layer: 0, id: 'paint', body: '{ float fl=h31(floor(vOP*420.)); g_n+=(vec3(h31(floor(vOP*420.)+3.),h31(floor(vOP*420.)+5.),fl)-.5)*.10*smoothstep(14.,2.,distance(vWP,cameraPosition)); float du=smoothstep(.75,.25,vOP.y)*(.35+.4*fbm2(vOP.xz*3.+vOP.y*2.)); diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.20,.17,.13),du*.5); g_rough=mix(g_rough,.9,du*.6); }' }));
// sculpted bodies (see tools/gen_bodies.js); windows, seams and trim are cut analytically in the shader
const CARSH = { sedan: { a0: [1.12, .86], a1: [.30, 1.385], c1: [-1.12, 1.33], c0: [-1.80, .88], belt: .95, roof: 1.44, bx: -.36, W: 1.86, tum: .34, wx: 1.42, L: 4.5, seams: [.86, -.36, -1.30], hood: 1.0, gy: .53 }, sport: { a0: [.92, .74], a1: [.02, 1.11], c1: [-.72, 1.12], c0: [-1.75, .80], belt: .83, roof: 1.165, bx: 9, W: 1.94, tum: .46, wx: 1.38, L: 4.4, seams: [.70, -.78, 9], hood: .85, gy: .42 }, van: { a0: [1.78, 1.02], a1: [1.12, 1.90], c1: [.42, 1.95], c0: [.42, 1.0], belt: 1.14, roof: 2.0, bx: 9, W: 2.0, tum: .10, wx: 1.6, L: 4.9, seams: [1.12, .30, -1.5], hood: 1.6, gy: .60 } };
const f4 = v => `(${v.toFixed(4)})`;
const winGLSL = k => { const c = CARSH[k], ln = (a, b) => { const dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy); return `((p.x-${f4(a[0])})*${f4(-dy / l)}+(p.y-${f4(a[1])})*${f4(dx / l)})`; }; return `
float winD(vec3 p,vec3 n){ float s=min(p.y-${f4(c.belt + .02)},${f4(c.roof - .085)}-p.y); float zz=abs(p.z),hw=${f4(c.W / 2 * .925)}-max(0.,p.y-.85)*${f4(c.tum)}; float a=${ln(c.a0, c.a1)}, b=${ln(c.c0, c.c1)}*-1.;
 float side=min(s,min(a-.115,b-.12)); side=min(side,abs(p.x-${f4(c.bx)})-.045); float fr=min(p.y-${f4(c.a0[1] + .055)},min(${f4(c.a1[1] - .02)}-p.y,hw-zz-.095)); float re=min(p.y-${f4(c.c0[1] + .07)},min(${f4(c.c1[1] - .03)}-p.y,hw-zz-.105)); ${k == 'van' ? 're=-1.;' : ''}
 return abs(n.z)>.62?side:(p.x>${f4((c.a1[0] + c.c1[0]) / 2)}?fr:re); }`; };
const carGeos = {};
function carGeo(k) { if (carGeos[k]) return carGeos[k]; const D = CAR_DATA[k], b = b64(D.d), n = D.n, pos = Float32Array.from(new Int16Array(b, 0, n * 3), v => v / 10000), idx = new Uint16Array(b.slice(n * 6, n * 6 + D.t * 2)), nor = new Int8Array(b, n * 6 + D.t * 2, n * 3); const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.BufferAttribute(nor, 3, true)); g.setIndex(new THREE.BufferAttribute(idx, 1)); g.computeBoundingSphere(); g.shared = true; return carGeos[k] = g; }
const carPaint = (col, k = 'sedan') => cachedMat('car' + col + k, () => { const c = CARSH[k]; return patchStd(new THREE.MeshPhysicalMaterial({ color: col, roughness: .38, metalness: .5, clearcoat: 1, clearcoatRoughness: .03, side: THREE.DoubleSide }), { id: 'paint' + k, detail: false, fpars: winGLSL(k), body: `{ vec3 p=vOP,n=normalize(vON); float wd=p.y>${f4(c.belt - .1)}?winD(p,n):-1.; if(wd>0.) discard; float cd=distance(vWP,cameraPosition);
 if(!gl_FrontFacing){ diffuseColor.rgb=vec3(.035,.035,.04); g_rough=.9; g_metal=0.; }
 else { float w=max(.0035,cd*.0011); float gap=0.; bool sd=abs(n.z)>.55; if(sd&&p.y<${f4(c.belt + .01)}&&p.y>.40){ gap=max(gap,1.-smoothstep(w*.5,w,abs(p.x-${f4(c.seams[0])}))); gap=max(gap,1.-smoothstep(w*.5,w,abs(p.x-${f4(c.seams[1])}))); gap=max(gap,1.-smoothstep(w*.5,w,abs(p.x-${f4(c.seams[2])}))); } if(sd&&p.x>-1.&&p.x<1.) gap=max(gap,1.-smoothstep(w*.5,w,abs(p.y-.405)));
  if(!sd&&n.y>.5&&p.y<${f4(c.belt + .05)}){ if(p.x>0.) gap=max(gap,1.-smoothstep(w*.5,w,abs(abs(p.z)-${f4(c.W / 2 - .20)}))*step(p.x,${f4(c.L / 2 - .3)})); gap=max(gap,1.-smoothstep(w*.5,w,abs(p.x+${f4(c.L / 2 - .62)}))); }
  float blk=step(-.022,wd); if(p.y<.40+.03*step(1.2,abs(p.x))) blk=1.; vec3 fl3=floor(p*420.); float fl=h31(fl3);
  if(p.x>${f4(c.L / 2 - .32)}&&n.x>.25){ float gz=min(${k == 'sport' ? '.62' : '.44'}-abs(p.z),.085-abs(p.y-${f4(c.gy)})); if(gz>0.){ blk=1.; float sl=step(.55,fract(p.y*42.)); g_n.y+=(sl-.5)*.7; if(gz<.012){ blk=0.; diffuseColor.rgb=vec3(.7); g_rough=.12; g_metal=1.; } else if(sl>.5){ blk=2.; } } }
  float du=smoothstep(.80,.30,p.y)*(.25+.5*fbm2(p.xz*3.+p.y*2.)); g_n+=(vec3(h31(fl3+3.),h31(fl3+5.),fl)-.5)*.045*smoothstep(7.,1.,cd)*(1.-min(blk,1.));
  if(blk>.5){ diffuseColor.rgb=blk>1.5?vec3(.05):vec3(.016); g_rough=.42; g_metal=0.; } diffuseColor.rgb*=1.-.9*gap; g_rough=mix(g_rough,.95,gap); g_metal*=1.-gap; diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.17,.15,.12),du*.38); g_rough=mix(g_rough,.85,du*.5); } }`, after: sh => { sh.fragmentShader = sh.fragmentShader.replace('#include <clearcoat_normal_fragment_maps>', '#include <clearcoat_normal_fragment_maps>\n').replace('material.clearcoat = clearcoat;', 'material.clearcoat = clearcoat;'); } }); });
// window triangles only: the glass pass does not need the rest of the body
function carGlassGeo(k) { const key = 'g:' + k; if (carGeos[key]) return carGeos[key]; const src = carGeo(k), min = CARSH[k.replace('_l', '')].belt - .15, P = src.attributes.position.array, I = src.index.array, out = []; for (let i = 0; i < I.length; i += 3) if (P[I[i] * 3 + 1] > min || P[I[i + 1] * 3 + 1] > min || P[I[i + 2] * 3 + 1] > min) out.push(I[i], I[i + 1], I[i + 2]); const g = new THREE.BufferGeometry(); g.setAttribute('position', src.attributes.position); g.setAttribute('normal', src.attributes.normal); g.setIndex(new THREE.BufferAttribute(new Uint16Array(out), 1)); g.boundingSphere = src.boundingSphere; g.shared = true; return carGeos[key] = g; }
const carGlass = k => cachedMat('cgl' + k, () => patchStd(new THREE.MeshStandardMaterial({ color: 0x0a1014, transparent: true, opacity: .5, roughness: .03, metalness: .3, depthWrite: false }), { id: 'cglass' + k, detail: false, fpars: winGLSL(k), body: `{ if(vOP.y<${f4(CARSH[k].belt - .1)}||winD(vOP,normalize(vON))<=0.) discard; vec3 V=normalize(cameraPosition-vWP); float fr=pow(1.-abs(dot(V,wN)),4.); diffuseColor.a=mix(.42,.95,fr); }` }));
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
  if (type == 'jet') return makeJetMesh();
  if (type == 'tank') return makeTankMesh();
  const T = CAR_TYPES[type], L = T.L, Wd = T.Wd, g = new THREE.Group(), body = new THREE.Group(); g.add(body);
  const key = type == 'taxi' || type == 'cop' ? 'sedan' : type, paintM = carPaint(col, key), gh = T.gh, zi = Wd / 2 - 0.13, fy = T.lower()[0][1], floorY = fy + 0.08;
  const paint = new THREE.Mesh(carGeo(key), paintM); paint.castShadow = paint.receiveShadow = true; body.add(paint);
  const glass = new THREE.Mesh(carGlassGeo(key), carGlass(key)); glass.renderOrder = 3; body.add(glass);
  // small parts
  const tr = new Batch(M_PLAIN), wx0 = CARSH[key].wx, belt0 = CARSH[key].belt, hwb = Wd / 2;
  for (const s of [-1, 1]) {
    const mx = CARSH[key].a0[0] - .22; tr.sph(mx, belt0 + .10, s * (hwb + .09), .075, .065, .115, type == 'cop' ? 0xf0f0f0 : col, 12); tr.box(mx, belt0 + .055, s * (hwb - .02), .05, .03, .16, 0x141416); tr.box(mx - .07, belt0 + .10, s * (hwb + .09), .012, .085, .17, 0x9ab0c0);
    for (const hx of T.cargo ? [.55] : type == 'sport' ? [-.62] : [-.30, -1.18]) tr.box(hx, belt0 - .13, s * (hwb - .003), .17, .022, .03, 0xb8bcc0);
    for (const e of [-1, 1]) { const w = new THREE.CylinderGeometry(.40, .40, .36, 22, 1, true, 0, Math.PI).rotateX(Math.PI / 2).rotateZ(Math.PI / 2); w.index.array.reverse(); const n = w.attributes.normal; for (let i = 0; i < n.array.length; i++) n.array[i] *= -1; w.translate(e * wx0, .36, s * (hwb - .22)); tr.add(w, 0x060606); }
  }
  tr.box(0, fy + .02, 0, L - .7, .06, Wd - .5, 0x0c0c0c); tr.box(0, fy + .15, 0, wx0 * 2 - .95, .06, Wd - .3, 0x101010);
  { const e = new THREE.CylinderGeometry(.036, .04, .16, 12, 1).rotateZ(Math.PI / 2); for (const z of type == 'sport' ? [-.5, .5] : [.55]) { const q = e.clone(); q.translate(-L / 2 + .03, fy + .06, z); tr.add(q, 0x8a8e92); } }
  if (type == 'sport') { tr.box(-1.98, 1.06, 0, .30, .025, Wd - .22, 0x0e0e10); for (const s of [-1, 1]) tr.box(-1.98, .96, s * .62, .07, .19, .03, 0x0e0e10); }
  if (!T.cargo && type != 'sport') tr.box(-.95, 1.50, 0, .12, .05, .03, 0x101010);
  { const ey = T.eye[1], ex = T.eye[0], belt = gh.ws0[1];
    tr.box((ex + 0.55 + gh.ws0[0]) / 2 + 0.05, belt - 0.12, 0, gh.ws0[0] - ex - 0.45, 0.3, Wd - 0.2, 0x1c1c1e);
    tr.box(ex + 0.62, belt - 0.32, 0, 0.5, 0.36, 0.26, 0x232325);
    for (const z of [-0.42, 0.42]) { tr.box(ex - 0.05, floorY + 0.28, z, 0.55, 0.14, 0.5, 0x2c2c30); tr.box(ex - 0.33, floorY + 0.62, z, 0.12, 0.66, 0.48, 0x2c2c30); tr.box(ex - 0.35, ey + 0.08, z, 0.1, 0.18, 0.26, 0x2c2c30); }
    if (!T.cargo && L > 4.3 && type != 'sport') tr.box(ex - 1.0, floorY + 0.3, 0, 0.5, 0.18, Wd - 0.3, 0x2c2c30), tr.box(ex - 1.25, floorY + 0.62, 0, 0.12, 0.6, Wd - 0.3, 0x2c2c30);
  }
  const trimM = new THREE.Mesh(mergeGeos(tr.list), vcPhong); body.add(trimM);
  // lights
  const hl = new THREE.Mesh(carGeo(key + '_h'), headMat); body.add(hl);
  const tailM = new THREE.MeshBasicMaterial({ color: 0x701010, toneMapped: false }); const tl = new THREE.Mesh(carGeo(key + '_t'), tailM); body.add(tl); const rl = null;
  const pt = pick(plateTex), pm = new THREE.MeshBasicMaterial({ map: pt });
  const p1 = new THREE.Mesh(plateGeo, pm); p1.position.set(L / 2 + (key == 'sport' ? .025 : .035), fy + 0.17, 0); p1.rotation.y = Math.PI / 2; body.add(p1);
  const p2 = new THREE.Mesh(plateGeo, pm); p2.position.set(-L / 2 + (key == 'sport' ? .055 : -.012), fy + 0.29, 0); p2.rotation.y = -Math.PI / 2; body.add(p2);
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
    const lb = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.1, 1.3), mat(0x222222)); lb.position.set(-.30, 1.48, 0); body.add(lb);
    const b1 = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.13, 0.55), new THREE.MeshBasicMaterial({ color: 0xff0000, toneMapped: false })); b1.position.set(lb.position.x, 1.555, -0.33); body.add(b1);
    const b2 = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.13, 0.55), new THREE.MeshBasicMaterial({ color: 0x0044ff, toneMapped: false })); b2.position.set(lb.position.x, 1.555, 0.33); body.add(b2);
    bar = [b1, b2];
  }
  if (type == 'taxi') { const ts = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.2, 0.7), new THREE.MeshBasicMaterial({ map: textTex('ТАКСИ', '#111111', '#ffd84f'), toneMapped: false })); ts.position.set(-.30, 1.55, 0); body.add(ts); }
  scene.add(g);
  return { g, body, paint, glass, hl, tl, tailM, rl, inter, wheels, bar, sw: swi, needles, eye: new THREE.Vector3(...T.eye), driver: null, paintM, lodK: key, near: true };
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
  const c = { m, x, z, a, v: 0, driver, type, col, L: T.L, Wd: T.Wd, maxV: T.maxV, acc: T.acc, hp: T.hp, wreck: false, wp: [], ix: 0, iy: 0, dir: 0, stuck: 0, rev: 0, shootCd: R(1, 2), smoke: 0, honk: 0, steer: 0, wheelRot: 0, fire: 0, pitch: 0, roll: 0, lastV: 0, braking: false, yawRate: 0, fuel: 45 + Math.random() * 55 };
  setDriverVisible(c, driver == 'ai' || driver == 'cop');
  cars.push(c); syncCar(c, 0); return c;
}
function setDriverVisible(c, on) {
  if (c.type == 'tank' || c.type == 'jet') return;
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
const wheelGeoL = (() => { const b = new Batch(), c = new THREE.CylinderGeometry(.35, .35, .24, 14).rotateX(Math.PI / 2), h = new THREE.CylinderGeometry(.21, .21, .25, 10).rotateX(Math.PI / 2); b.add(c, 0x0c0c0d); b.add(h, 0x85888c); return mergeGeos(b.list); })();
function removeCar(c) { if (c.m.driver) disposePerson(c.m.driver); scene.remove(c.m.g); c.m.g.traverse(o => { if (o.isMesh && o.geometry !== wheelGeo && o.geometry !== wheelGeoL && o.geometry !== plateGeo && o.geometry !== CSHADOW && !o.geometry.shared) o.geometry.dispose(); }); c.removed = true; }
function syncCar(c, dt) {
  if (c.m.jet) { syncJet(c, dt); return; }
  if (!c.m.turret && c.m.lodK) { const near = d2(c.x, c.z, camPos.x, camPos.z) < (QUAL >= 2 ? 34 : QUAL ? 18 : 9); if (near != c.m.near) { c.m.near = near; const g = carGeo(c.m.lodK + (near ? '' : '_l')); c.m.paint.geometry = g; c.m.glass.geometry = carGlassGeo(c.m.lodK + (near ? '' : '_l')); for (const w of c.m.wheels) w.geometry = near ? wheelGeo : wheelGeoL; c.m.hl.geometry = carGeo(c.m.lodK + '_h' + (near ? '' : '_l')); c.m.tl.geometry = carGeo(c.m.lodK + '_t' + (near ? '' : '_l')); } }
  const gy = cg(c.x, c.z) == 5 ? hg(c.x, c.z) * .8 : inGrid(c.x, c.z) && c.x < 276 ? groundH(c.x, c.z) : floorAt(c.x, c.z, (c.y || 0) + 1); c.y = c.y === undefined ? gy : dt > 0 ? smooth(c.y, gy, 9, dt) : c.y; if (c.vyk) { c.hop = (c.hop || 0) + c.vyk * dt; c.vyk -= 12 * dt; if (c.hop <= 0) { c.hop = 0; c.vyk = 0; } }
  c.m.g.position.set(c.x, c.y + (c.hop || 0), c.z); if (c.m.turret) stepTank(c, dt); c.m.g.rotation.y = -c.a;
  for (const w of c.m.wheels) { w.rotation.z = -c.wheelRot; w.rotation.y = w.position.x > 0 ? -c.steer * 0.55 : 0; }
  let sp0 = 0; if (!inGrid(c.x, c.z) || c.x > 276) { const X = Math.cos(c.a) * 1.8, Z = Math.sin(c.a) * 1.8; sp0 = Math.atan2(floorAt(c.x + X, c.z + Z, c.y + 1.5) - floorAt(c.x - X, c.z - Z, c.y + 1.5), 3.6); } c.slp = dt > 0 ? smooth(c.slp || 0, sp0, 8, dt) : 0;
  c.m.body.rotation.z = c.pitch + c.slp; c.m.body.rotation.x = c.roll; c.m.body.position.y = -Math.abs(c.pitch) * 0.3;
  if (c.m.bar) { const f = Math.floor(time * 8) % 2; c.m.bar[0].material.color.setHex(f ? 0xff1010 : 0x300000); c.m.bar[1].material.color.setHex(f ? 0x000830 : 0x1050ff); }
  c.m.tailM.color.setHex(c.wreck ? 0x110000 : c.braking ? 0xff2020 : 0x6a0c0c);
}
// accurate oriented-rectangle collision against grid + poles
const carSolid = (px, pz, tank) => { const v = cg(px, pz); if (!v) return false; if (v == 1) return hg(px, pz) > (tank ? 3 : .3); if (v == 4) return voxSolid(px, .7, pz) || voxSolid(px, 1.2, pz); if (v == 5) return hg(px, pz) > (tank ? 9 : .95); return true; };
function carHits(x, z, a, c) {
  const L = (c ? c.L : 4.5) / 2, Wd = (c ? c.Wd : 1.9) / 2, ca = Math.cos(a), sa = Math.sin(a), tank = c && c.type == 'tank';
  for (let lx = -L; lx <= L + 0.01; lx += 0.45) for (const lz of [-Wd, Wd]) if (carSolid(x + ca * lx - sa * lz, z + sa * lx + ca * lz, tank)) return true;
  for (let lz = -Wd + 0.45; lz < Wd; lz += 0.45) for (const lx of [-L, L]) if (carSolid(x + ca * lx - sa * lz, z + sa * lx + ca * lz, tank)) return true;
  if (!tank) for (const p of polesNear(x, z)) { const dx = p.x - x, dz = p.z - z, lx = dx * ca + dz * sa, lz = -dx * sa + dz * ca; if (Math.abs(lx) < L + p.r && Math.abs(lz) < Wd + p.r) return true; }
  return false;
}
// ramming: tanks plough through walls, fast cars leave a hole
function ramWall(c, x, z) {
  const tank = c.type == 'tank', sp = Math.abs(c.v); if (sp < (tank ? .8 : 15) || (c.ramT || 0) > time) return false; const dir = c.v > 0 ? 1 : -1, ca = Math.cos(c.a) * dir, sa = Math.sin(c.a) * dir; let hit = false;
  for (const o of tank ? [-1.1, 0, 1.1] : [0]) { const X = x + ca * (c.L / 2 + .3) - sa * o, Z = z + sa * (c.L / 2 + .3) + ca * o, b = bldAt(X, Z); if (b && !b.dead && !b.col) { const r = tank ? 1.5 : .95; if (carve(b, X, tank ? 1.3 : .9, Z, r, { dx: ca, dz: sa, glass: 1.4 })) { hit = true; netCarve(X, tank ? 1.3 : .9, Z, r); } } }
  if (hit) { c.ramT = time + (tank ? .12 : .6); sfx.crash(); if (c === player.car) shake = .35; for (let i = 0; i < 8; i++) smoke(x + ca * 3, R3(.3, 2), z + sa * 3, R3(-2, 2), R3(.3, 1.5), R3(-2, 2), 0xb0a698, R3(.8, 1.5), R3(1, 2.4), 1.4, .5); }
  return hit;
}
function driveCar(c, thr, steer, dt, brake) {
  if (c.wreck) { thr = 0; steer = 0; brake = true; }
  const max = c.driver == 'cop' ? 34 : c.driver == 'player' ? c.maxV : 12;
  const v0 = c.v; if (c.slp) c.v -= Math.sin(c.slp) * 7 * dt;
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
  if (c.kx || c.kz) { const kx = c.x + (c.kx || 0) * dt, kz = c.z + (c.kz || 0) * dt; if (!carHits(kx, kz, c.a, c)) { c.x = kx; c.z = kz; } c.kx *= .93; c.kz *= .93; if (Math.abs(c.kx) + Math.abs(c.kz) < .05) c.kx = c.kz = 0; }
  if (carHits(nx, nz, c.a, c)) {
    if (ramWall(c, nx, nz) && c.type == 'tank') { c.v *= .8; if (!carHits(nx, nz, c.a, c)) { c.x = nx; c.z = nz; return; } }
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
