// ============================================================
// GREEN CITY: nature takes the streets back. Ivy climbs the walls and hangs from the roofs, golden and red trees line
// the streets, small gardens grow on the roofs. Every plant belongs to its building and goes when that wall goes
// ============================================================
const GREEN = { sets: [], n: 0 };
{ // street and park trees in autumn colours, instead of the grey-green leaves
  const L = treeList.filter(t => !t.palm).map((t, i) => { const s = t.s * (1.0 + .28 * ih(i, 3, 31)); return { x: t.x, y: -.05, z: t.z, ry: i * 2.1, s, sy: s * (.95 + .2 * ih(i, 5, 31)) }; });
  const m = instances(broadCards, broadMat, L, { d: [500, 1000, 1800, 3000][QUAL], cast: true }); if (m) m.customDepthMaterial = broadDepth;
}
// ---- ivy: a mat of leaf cards on a wall, about 1.7 x 3.6 m, and curtains hanging from an edge ----
const ivyGeo = (n, seed, W, H, hang) => {
  const P = [], N = [], U = [], K = [], C = [], I = []; for (let i = 0; i < n; i++) { const u = ih(i, seed, 1), v = ih(i, seed, 2); const y = hang ? -H * Math.pow(v, 1.35) * (.35 + .65 * ih(Math.floor(u * 9), seed, 3)) : v * H, x = (u - .5) * W * (hang ? 1 : .75 + .35 * Math.sin(v * 6 + seed)), z = .05 + .16 * ih(i, seed, 4) + (hang ? .10 : 0), w = (n < 20 ? 1.15 : .86) * (.7 + .6 * ih(i, seed, 5)), a = ih(i, seed, 6) * 6.28, tx = (ih(i, seed, 7) - .5) * 1.0, ty = (ih(i, seed, 8) - .5) * .9 - .3, q = new THREE.Quaternion().setFromEuler(new THREE.Euler(ty, tx, a)), b = P.length / 3, nn = new THREE.Vector3(0, .25, 1).applyEuler(new THREE.Euler(ty * .7, tx * .7, 0)).normalize(), sh = .55 + .45 * ih(i, seed, 9);
    for (const [s, t] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) { const p = new THREE.Vector3(s * w / 2, t * w / 2, 0).applyQuaternion(q); P.push(p.x + x, p.y + y, Math.max(.02, p.z * .6 + z)); N.push(nn.x, nn.y, nn.z); U.push(s * .5 + .5, t * .5 + .5); K.push(.4 + (hang ? -y / H : .2)); C.push(sh, sh, sh); } I.push(b, b + 1, b + 2, b + 1, b + 3, b + 2); }
  const g = new THREE.BufferGeometry(); for (const [k, a, s] of [['position', P, 3], ['normal', N, 3], ['uv', U, 2], ['wnd', K, 1], ['color', C, 3]]) g.setAttribute(k, new THREE.Float32BufferAttribute(a, s)); g.setIndex(I); return g;
};
const ivyMat = patchStd(new THREE.MeshStandardMaterial({ map: leafTexF, vertexColors: true, side: THREE.DoubleSide, roughness: .85, alphaTest: .36 }), { id: 'ivy', matte: true, detail: false, vpars: 'attribute float wnd;', vmain: '{ vec3 b_=(instanceMatrix*vec4(position,1.)).xyz; transformed+=vec3(sin(uTime*1.4+b_.x*.9+b_.y),sin(uTime*2.1+b_.z)*.3,cos(uTime*1.2+b_.z*.8+b_.y))*.035*wnd; }', fpars: 'uniform vec3 uAmb;',
  body: `{ vec3 V=normalize(vWP-cameraPosition); vec3 sn=normalize(vON); normal=normalize((viewMatrix*vec4(sn,0.)).xyz); float n=fbm2(vec2(vWP.x+vWP.z,vWP.y)*.22),n2=vnoise(vec2(vWP.x-vWP.z,vWP.y)*1.3); float sh=dot(diffuseColor.rgb,vec3(.33)); vec3 c=mix(vec3(.10,.19,.040),vec3(.21,.30,.065),n2); c=mix(c,mix(vec3(.62,.13,.045),vec3(.74,.40,.075),n2),smoothstep(.52,.66,n)*.92); diffuseColor.rgb=c*sh*1.25; float th=pow(max(0.,dot(V,uSun)),3.); totalEmissiveRadiance+=diffuseColor.rgb*vec3(1.2,1.15,.5)*uAmb*(th*.7+.06)*g_far*step(.03,uSun.y); g_rough=.85; g_ao=.45+.55*sh; }` });
const ivyDepth = depthCard(leafTexF);
{
  const n = [14, 30, 42, 56][QUAL], geos = [ivyGeo(n, 3, 2.3, 3.9, false), ivyGeo(n, 7, 2.0, 3.9, false), ivyGeo(n, 11, 4.6, 3.2, true)], CAP = [1500, 4600, 8000, 13000][QUAL] * LITE | 0, far = [260, 480, 900, 1800][QUAL], bush = [];
  const lists = new Map(); const put = (b, k, x, y, z, ry, s, sy) => { const key = (b.out ? 'o' + Math.floor(x / 160) + ',' + Math.floor(z / 160) : 'c' + Math.floor(x / 170) + ',' + Math.floor(z / 170)) + ':' + k; if (!lists.has(key)) lists.set(key, []); lists.get(key).push({ b, x, y, z, ry, s, sy, k }); GREEN.n++; };
  // points around the outline of a storey every 4 m, with the direction outwards
  const rim = (b, lv) => { const o = []; if (!b.ms) { for (let x = 0; x <= b.nx; x += 16) for (const s of [0, 1]) o.push([b.x0 + x * VX, s ? b.z1 : b.z0, s ? 0 : Math.PI]); for (let z = 16; z < b.nz; z += 16) for (const s of [0, 1]) o.push([s ? b.x1 : b.x0, b.z0 + z * VX, s ? Math.PI / 2 : -Math.PI / 2]); return o; } const M = b.ms[lv], c = b.nc, at = (x, z) => x >= 0 && z >= 0 && x < c && z < c && M[x + z * c]; for (let i = 0; i < c; i++) for (let j = 0; j < c; j++) if (at(i, j) && (i + j) % 4 == 0) { if (!at(i + 1, j)) o.push([b.x0 + i + 1, b.z0 + j + .5, Math.PI / 2]); else if (!at(i - 1, j)) o.push([b.x0 + i, b.z0 + j + .5, -Math.PI / 2]); else if (!at(i, j + 1)) o.push([b.x0 + i + .5, b.z0 + j + 1, 0]); else if (!at(i, j - 1)) o.push([b.x0 + i + .5, b.z0 + j, Math.PI]); } return o; };
  const order = blds.filter(b => !b.pv && !b.float || b.keep).sort((a, b) => (a.out ? 1 : 0) - (b.out ? 1 : 0)); let left = CAP;
  for (const b of order) {
    let q = Math.min(left, Math.ceil(CAP * .019)); const top = b.keep ? 0 : b.floors, sd = b.seed, use = (k, ...a) => { if (q <= 0) return; q--; left--; put(b, k, ...a); };
    const R0 = b.keep ? [] : rim(b, 0); if (b.keep) { for (let x = b.x0 + 2; x < b.x1; x += 4) R0.push([x, b.z0, Math.PI]); for (let z = b.z0 + 2; z < b.z1; z += 4) R0.push([b.x0, z, -Math.PI / 2], [b.x1, z, Math.PI / 2]); }
    // columns that climb from the ground between the windows
    R0.forEach(([x, z, ry], i) => { const c = Math.sin(i * .8 + sd * 1.7) * .5 + .5, v = ih(i, sd, 24); if (v * .5 + c * .5 > .58 || q < CAP * .006) return; const hh = Math.min(top + 1, 1 + Math.floor((1 - v) * (b.out ? 7 : 4.5))); if (b.keep && hh > 2) return; for (let l = 0; l < hh; l++) { if (b.ms && b.ms[Math.min(top, l)] !== b.ms[0]) break; use(i + l & 1, x, b.by + (l ? 4.3 + (l - 1) * 3.5 : 0) - .05, z, ry, l == hh - 1 ? .8 : 1.05, l ? 1 : 1.24); } });
    // hanging from the roof edge
    const RT = b.keep ? R0 : rim(b, top), Y = b.by + b.h; RT.forEach(([x, z, ry], i) => { const v = ih(i, sd, 21), c = Math.sin(i * .55 + sd) * .5 + .5; if (v * .6 + c * .4 > (b.keep ? .8 : .50)) return; const s = .9 + .5 * ih(i, sd, 22); use(2, x, Y + .08, z, ry, s, s * (.7 + 1.3 * ih(i, sd, 23))); });
    // terraces of towers
    if (b.ms) for (let l = 1; l <= top; l++) if (b.ms[l] !== b.ms[l - 1]) rim(b, l - 1).forEach(([x, z, ry], i) => { if (ih(i, sd + l, 25) < .30) use(2, x, b.by + floorsY(l) * VX + .3, z, ry, 1, .8 + ih(i, l, 26)); });
    // a garden on the roof
    if (b.keep) continue; const W = b.ms ? b.rs[top] * 1.2 : b.x1 - b.x0 - 4, D = b.ms ? W : b.z1 - b.z0 - 4, ng = Math.min([3, 5, 9, 14][QUAL], Math.round(W * D / 45)); for (let i = 0; i < ng; i++) { const x = b.cx + (ih(i, sd, 27) - .5) * W, z = b.cz + (ih(i, sd, 28) - .5) * D; bush.push({ b, x, y: b.by + (b.roofY + 1) * VX - .25, z, ry: i * 2.3, s: .32 + .42 * ih(i, sd, 29) }); }
  }
  const mk = (geo, mat, dep, l, d, cast) => { const g2 = new THREE.BufferGeometry(); for (const a in geo.attributes) g2.setAttribute(a, geo.attributes[a]); g2.setIndex(geo.index); const m = instances(g2, mat, l, { d, cast }); if (!m) return; const B = new THREE.Box3(), v = new THREE.Vector3(); for (const o of l) B.expandByPoint(v.set(o.x, o.y, o.z)); g2.boundingSphere = B.getBoundingSphere(new THREE.Sphere()); g2.boundingSphere.radius += 5; m.frustumCulled = true; m.customDepthMaterial = dep; l.forEach((o, i) => { const g = o.b.green = o.b.green || []; g.push([m, i, o.x, o.y + (o.k === 2 ? -1 : 1.7), o.z]); }); };
  for (const [k, l] of lists) mk(geos[+k.slice(-1)], ivyMat, ivyDepth, l, far, QUAL >= 2); mk(broadCards, broadMat, broadDepth, bush.filter(o => !o.b.out), far * 1.6, QUAL >= 2); mk(broadCards, broadMat, broadDepth, bush.filter(o => o.b.out), far * 1.6, false);
}
const _g0 = new THREE.Matrix4().makeScale(0, 0, 0);
function cutGreen(b, x, y, z, r) { // leaves fly where a wall is torn open
  const L = b.green; if (!L) return; let n = 0; for (let i = L.length - 1; i >= 0; i--) { const [m, k, X, Y, Z] = L[i]; if (r < 500 && Math.hypot(X - x, Y - y, Z - z) > r + 1.1) continue; m.setMatrixAt(k, _g0); m.instanceMatrix.needsUpdate = true; L.splice(i, 1); if (n++ < 14) for (let q = 0; q < 5; q++) part(X + R3(-1, 1), Y + R3(-1.5, 1.5), Z + R3(-1, 1), R3(-2, 2), R3(-.5, 2), R3(-2, 2), pick2([0x4a7a24, 0xb04a1c, 0xc88a28]), .13, R3(2, 5), 0, -1.6); }
}
const pick2 = a => a[Math.random() * a.length | 0];
