// ============================================================
// CITY: ground, buildings, props, traffic lights, club, shops
// ============================================================
RNG = rnd; // the city is generated from a fixed seed: identical for every player
const footprints = []; // for the map: {x0,z0,x1,z1,h,kind}
const tileTex = new THREE.DataTexture(new Uint8Array(map), W, H, THREE.RedFormat, THREE.UnsignedByteType); tileTex.minFilter = tileTex.magFilter = THREE.NearestFilter; tileTex.unpackAlignment = 1; tileTex.needsUpdate = true;
const GROUND_BODY = `{ vec2 p=vWP.xz; vec2 dx=dFdx(p),dy=dFdy(p); vec2 tuv=p/6.; float ty=floor(texture2D(uTile,(floor(tuv)+.5)/vec2(${W}.,${H}.)).r*255.+.5); vec2 m=mod(p,60.); float px=max(length(dx),length(dy));
 #define TA(l,q,s) textureGrad(uTA,vec3((q)/(s),l),dx/(s),dy/(s))
 #define TN(l,q,s) textureGrad(uTN,vec3((q)/(s),l),dx/(s),dy/(s))
 #define LN(d,w) smoothstep(w+px,w-px*.5,abs(d))
 float lay=2.; vec3 col; vec4 a,q; float big=fbm2(p*.09),mid=fbm2(p*.6);
 bool vr=m.x<12.&&p.x<276.,hr=m.y<12.&&p.x<276.; bool side=abs(oN.y)<.5; float paint=0.; vec3 pc=vec3(.62); float gran=0.; 
 if(side){ a=TA(3.,vec2(p.x+p.y,vWP.y),1.5); q=TN(3.,vec2(p.x+p.y,vWP.y),1.5); col=a.rgb*a.rgb*1.1; g_ao=.7; }
 else if(ty==1.){ a=TA(1.,p,2.); q=TN(1.,p,2.); vec4 a2=TA(1.,p.yx*.37+5.,2.); col=mix(a.rgb*a.rgb,a2.rgb*a2.rgb,.35)*(.62+.75*big);
  float cu=vr&&!hr?m.x:m.y; if(vr!=hr){ float lane=mod(cu,6.); float tr=exp(-pow((abs(lane-3.)-.8)*2.6,2.)); col*=1.-.20*tr*(.5+mid); col*=1.-.22*exp(-pow((lane-3.)*2.2,2.))*mid; }
  float pat=step(.80,h21(floor(p/vec2(7.,4.5)))); vec2 pq=fract(p/vec2(7.,4.5)); float pin=step(.12,pq.x)*step(pq.x,.7)*step(.2,pq.y)*step(pq.y,.72)*pat; col*=1.-.38*pin; 
  vec2 mc=vec2(m.x-16.,m.y-3.2); float md=length(mc); if(vr==false||hr==false){ if(hr&&!vr&&md<.42){ float rg=.6+.4*step(.5,fract(md*9.))*step(.5,fract(atan(mc.y,mc.x)*2.5)); col=vec3(.10)*rg; g_metal=.8; } }
  if(vr&&!hr){ float l=m.y-12.; float dsh=step(mod(l+1.5,6.),3.)*step(6.5,l)*step(l,41.5); paint=LN(m.x-6.,.07)*dsh; paint=max(paint,max(LN(m.x-.35,.06),LN(m.x-11.65,.06))); float zb=max(step(.6,l)*step(l,3.4),step(44.6,l)*step(l,47.4)); paint=max(paint,zb*smoothstep(-.02,.02,sin((m.x-.5)*6.2831/1.2)+.0)); paint=max(paint,LN(l-4.3,.18)*step(m.x,6.)); paint=max(paint,LN(l-43.7,.18)*step(6.,m.x)); if(abs(m.x-6.)<.12&&paint>0.&&zb<.5&&dsh>.5) pc=vec3(.72,.50,.08); }
  else if(hr&&!vr){ float l=m.x-12.; float dsh=step(mod(l+1.5,6.),3.)*step(6.5,l)*step(l,41.5); paint=LN(m.y-6.,.07)*dsh; paint=max(paint,max(LN(m.y-.35,.06),LN(m.y-11.65,.06))); float zb=max(step(.6,l)*step(l,3.4),step(44.6,l)*step(l,47.4)); paint=max(paint,zb*smoothstep(-.02,.02,sin((m.y-.5)*6.2831/1.2))); paint=max(paint,LN(l-4.3,.18)*step(6.,m.y)); paint=max(paint,LN(l-43.7,.18)*step(m.y,6.)); if(abs(m.y-6.)<.12&&zb<.5&&dsh>.5) pc=vec3(.72,.50,.08); }
  paint*=smoothstep(.30,.50,mid*.65+a.a*.45+.08); col=mix(col,pc*(.75+.3*a.r),paint*.88); lay=1.; g_rough=mix(q.z,.55,paint); }
 else if(ty==7.){ vec2 c=(floor(p/60.)*60.)+36.; vec2 d=abs(p-c); float path=max(LN(d.x,1.05)*step(d.y,18.),LN(d.y,1.05)*step(d.x,18.)); path=max(path,LN(length(p-c)-9.6,1.1)); path=smoothstep(.35,.65,path+(mid-.5)*.5*step(.01,path)*step(path,.99)); vec4 g1=TA(6.,p,2.2),g2=TA(6.,p.yx*.31+3.,2.2),s1=TA(15.,p,2.5); vec3 gr=mix(g1.rgb*g1.rgb,g2.rgb*g2.rgb,.45)*(.40+.8*big); vec4 sn=TA(7.,p,2.); vec3 pa=mix(s1.rgb*s1.rgb*1.6,sn.rgb*sn.rgb*.8,.6); col=mix(gr*1.45,pa,path); a=g1; q=mix(TN(6.,p,2.2),TN(7.,p,2.),path); }
 else if(ty==5.||ty==4.||ty==6.){ a=TA(7.,p,2.2); q=TN(7.,p,2.2); float wetB=smoothstep(283.5,287.5,p.x+mid*2.); col=a.rgb*a.rgb*(.75+.5*big)*(1.-.5*wetB); g_rough=mix(.95,.25,wetB); }
 else if(ty==8.){ a=TA(3.,p,3.); q=TN(3.,p,3.); col=a.rgb*a.rgb*.62*(.6+.8*big); float ln=LN(mod(p.x+1.5,3.)-1.5,.05)*step(mod(p.y,12.),5.); col=mix(col,vec3(.6,.44,.08),ln*.7*step(.45,mid)); }
 else { a=TA(2.,p,2.); q=TN(2.,p,2.); col=a.rgb*a.rgb*(.62+.42*big); vec2 f=fract(tuv)*6.; float cd=9.; vec2 it=floor(tuv); 
  #define RD(o) (floor(texture2D(uTile,(it+o+.5)/vec2(${W}.,${H}.)).r*255.+.5)==1.)
  if(RD(vec2(-1,0))) cd=min(cd,f.x); if(RD(vec2(1,0))) cd=min(cd,6.-f.x); if(RD(vec2(0,-1))) cd=min(cd,f.y); if(RD(vec2(0,1))) cd=min(cd,6.-f.y); float cb=smoothstep(.30+px,.30-px,cd); vec4 ca=TA(3.,p,1.); float jn=LN(fract((abs(f.x-3.)>abs(f.y-3.)?p.y:p.x))-.5,.008+px*.5); gran=cb; col=mix(col,ca.rgb*ca.rgb*1.35*(1.-.5*jn),cb); q=mix(q,TN(3.,p,1.),cb); 
  float gum=smoothstep(.05,.03,length(fract(p*1.3)-h22(floor(p*1.3))*.8-.1))*step(.7,h21(floor(p*1.3)+7.)); col*=1.-.35*gum; col*=1.-.25*smoothstep(.55,.75,fbm2(p*.45+30.)); }
 if(ty!=1.&&ty!=5.&&ty!=4.&&ty!=6.) g_rough=q.z; if(!side) g_ao=q.a; vec2 nn=(q.xy*2.-1.)*(1.-paint*.5); float far=smoothstep(25.,90.,distance(vWP,cameraPosition)); nn*=1.-.7*far;
 float pu=side?0.:puddle(p)*smoothstep(.25,.7,g_sky)*((ty==1.||ty==2.||ty==8.||ty==3.)?1.:ty==7.?.35:0.); col*=1.-.55*pu; g_rough=mix(g_rough,.05,pu); nn*=1.-pu; diffuseColor.rgb=col; g_n=vec3(nn.x,0.,nn.y); if(side) g_n=vec3(0.); }`;
const groundMat = (() => { const m = new THREE.MeshStandardMaterial({ roughness: 0.9 }); m.userData.uniforms = { uTile: { value: tileTex } }; return patchStd(m, { id: 'ground', detail: false, fpars: 'uniform sampler2D uTile;', body: GROUND_BODY }); })();
{
  const L = [], q = (v, n) => { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v.flat(), 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute([n, n, n, n].flat(), 3)); g.setIndex([0, 1, 2, 0, 2, 3]); L.push(g); };
  for (let y = 0; y < H; y++) for (let x = 0; x < 48; x++) {
    const t = tile(x, y), Y = t == ROAD ? ROAD_Y : 0, a = x * S, b = a + S, c = y * S, d = c + S; q([[a, Y, d], [b, Y, d], [b, Y, c], [a, Y, c]], [0, 1, 0]);
    if (t != ROAD) { if (x > 0 && tile(x - 1, y) == ROAD) q([[a, ROAD_Y, c], [a, ROAD_Y, d], [a, 0, d], [a, 0, c]], [-1, 0, 0]); if (tile(x + 1, y) == ROAD) q([[b, ROAD_Y, d], [b, ROAD_Y, c], [b, 0, c], [b, 0, d]], [1, 0, 0]); if (y > 0 && tile(x, y - 1) == ROAD) q([[b, ROAD_Y, c], [a, ROAD_Y, c], [a, 0, c], [b, 0, c]], [0, 0, -1]); if (y < H - 1 && tile(x, y + 1) == ROAD) q([[a, ROAD_Y, d], [b, ROAD_Y, d], [b, 0, d], [a, 0, d]], [0, 0, 1]); }
  }
  for (let y = 0; y < H; y++) { const c = y * S, d = c + S; q([[288, 0, d], [302, -2.2, d], [302, -2.2, c], [288, 0, c]], [.15, .98, 0]); }
  const ground = new THREE.Mesh(mergeGeos(L), groundMat); ground.receiveShadow = true; ground.matrixAutoUpdate = false; scene.add(ground);
}
const outer = new THREE.Mesh(new THREE.PlaneGeometry(3000, 3000), stdMat({ roughness: 1 }, { layer: M_GRASS, gain: 1.3 })); outer.rotation.x = -Math.PI / 2; outer.position.set(WX / 2 - 1330, -0.4, WZ / 2); outer.receiveShadow = false; scene.add(outer);
const water = new THREE.Mesh(new THREE.PlaneGeometry(1600, 1600, 1, 1), patchStd(new THREE.MeshStandardMaterial({ color: 0x0a2c38, roughness: 0.06, metalness: 0.1, transparent: true, opacity: 0.94 }), { id: 'water', detail: false, fpars: '', body: `{ vec2 p=vWP.xz; float t=uTime; vec2 g=vec2(0.); float am=1.; for(int i=0;i<5;i++){ float f=float(i); float an=.6+f*1.9; vec2 d=vec2(cos(an),sin(an)); float k=.32*pow(1.75,f); g+=d*cos(dot(p,d)*k+t*sqrt(k)*1.9+f)*.055*am; am*=.86; } g+=(vec2(vnoise(p*2.3+t*.9),vnoise(p*2.3+40.-t*.8))-.5)*.16; float far=smoothstep(30.,220.,distance(vWP,cameraPosition)); g*=1.-.6*far; g_n=vec3(g.x,0.,g.y); float sh=smoothstep(300.,287.,p.x+vnoise(p*.4+t*.2)*3.); float foam=sh*smoothstep(.45,.8,fbm2(p*1.2+vec2(sin(t*.6)*1.2,t*.1))); diffuseColor.rgb=mix(mix(vec3(.012,.055,.075),vec3(.05,.16,.16),sh),vec3(.7),foam*.8); g_rough=mix(.05,.8,foam); g_sky=1.; }` }));
water.rotation.x = -Math.PI / 2; water.position.set(288 + 800, -0.6, WZ / 2); water.receiveShadow = true; scene.add(water);

function signTex(text, col, bg, w = 512, h = 128) {
  return canvasTex(w, h, (g) => {
    g.fillStyle = bg || '#120818'; g.fillRect(0, 0, w, h); g.strokeStyle = col; g.lineWidth = 6; g.shadowColor = col; g.shadowBlur = 18; g.strokeRect(8, 8, w - 16, h - 16);
    g.font = `bold ${Math.floor(h * 0.56)}px system-ui,Arial`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = '#fff'; g.fillText(text, w / 2, h * 0.53, w - 30); g.fillStyle = col; g.globalAlpha = .55; g.fillText(text, w / 2, h * 0.53, w - 30);
  });
}
function addSign(text, col, x, y, z, ry, w = 6, h = 1.5) {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ map: signTex(text, col), toneMapped: false }));
  m.material.color.setScalar(1.7); m.position.set(x, y, z); m.rotation.y = ry; scene.add(m); if (curBld) curBld.signs.push(m); return m;
}

// ---------------- batches ----------------
const pB = new Batch(), metalB = new Batch(M_METAL), bulbB = new Batch(), glowB = new Batch(), poolB = new Batch();
const withMid = (b, m, f) => { const o = b.mid; b.mid = m; f(); b.mid = o; };
const shopNames = [['ШАУРМА', '#ffb02e'], ['АПТЕКА', '#2eff7a'], ['БАР «ЁЖ»', '#ff3fd0'], ['ОТЕЛЬ', '#ffd84f'], ['ЛОМБАРД', '#ff5a3f'], ['КАЗИНО', '#ff3fd0'], ['ПИЦЦА', '#ff8a2e'], ['ТАТУ', '#b46bff'], ['КИНО', '#3fdcff'], ['БАНК', '#7dff8a'], ['КАРАОКЕ', '#ff6ad5'], ['КОФЕЙНЯ', '#ffc27a'], ['ЦВЕТЫ', '#ff7ab8'], ['ПАРИКМАХЕРСКАЯ', '#7ad4ff']];
const bTint = { office: [0xd8e0ea, 0xc8d4e2, 0xe8e4dc, 0x9aa8b8], brick: [0xffffff, 0xf0d8c8, 0xffe0c0, 0xd8c0b8], classic: [0xf2e2c2, 0xe8c8a8, 0xd0dcd0, 0xf0d0c0, 0xdcd4e4, 0xf4ecd8], modern: [0xffffff, 0xe8e4dc, 0xd8dce0, 0xc8c0b4] };
function building(x0, z0, x1, z1, h, style, color, streetFaces, opts = {}) {
  const sx = x1 - x0, sz = z1 - z0, floors = Math.max(1, Math.round((h - 4.5) / 3.5)), store = {}; if (streetFaces && !opts.noStore) for (const f of streetFaces) store[f] = 1;
  const b = makeBld(x0, z0, x1, z1, floors, ST_ID[style], color, store); buildShell(b); curBld = b; for (const q of [pB, metalB, bulbB]) q.tag = b;
  const top = b.roofY * VX + 0.25, H = b.h, dark = new THREE.Color(color).multiplyScalar(style == 'office' ? 0.4 : 0.8).getHex(), cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
  const band = (y, hh, out, col, mid) => withMid(pB, mid, () => { for (let x = x0; x < x1 - .1; x += 4) { pB.box(x + 2, y, z0 - out / 2, 4, hh, out, col); pB.box(x + 2, y, z1 + out / 2, 4, hh, out, col); } for (let z = z0; z < z1 - .1; z += 4) { pB.box(x0 - out / 2, y, z + 2, out, hh, 4, col); pB.box(x1 + out / 2, y, z + 2, out, hh, 4, col); } });
  const stone = style == 'office' ? M_METAL : style == 'classic' ? M_PLASTER : M_CONCRETE;
  if (style != 'modern') { band(H - .2, .42, style == 'office' ? .12 : .42, dark, stone); if (style != 'office') band(H - .52, .2, .24, dark, stone); }
  if (!opts.noStore) band(4.5, .22, .2, style == 'office' ? 0x3a4048 : 0xc8c2b6, stone);
  band(.18, .36, .07, 0x77767a, M_CONCRETE);
  if (style == 'classic' && floors > 2) band(4.5 + 3.5 * (floors - 1), .2, .2, dark, M_PLASTER);
  if (streetFaces) for (const f of streetFaces) {
    const ns = f == 'n' || f == 's', len = ns ? sx : sz, n = Math.round(len / 4), sg = f == 's' || f == 'e' ? 1 : -1, base = ns ? (f == 's' ? z1 : z0) : (f == 'e' ? x1 : x0);
    const at = (B, t, y, o, w, hh, d, c) => ns ? B.box(x0 + t, y, base + sg * o, w, hh, d, c) : B.box(base + sg * o, y, z0 + t, d, hh, w, c);
    for (let fl = 1; fl <= floors; fl++) for (let c = 0; c < n; c++) {
      const y = 4.5 + (fl - 1) * 3.5, t = c * 4 + 2, r = ih(c, fl, b.seed + (ns ? 1 : 2) + sg);
      if (style == 'brick' && (c * 2 + fl) % 5 == 0 && fl < floors + 1) { withMid(pB, M_CONCRETE, () => at(pB, t, y + .42, .6, 2.6, .14, 1.2, 0xb0aca4)); at(metalB, t, y + 1.42, 1.16, 2.6, .05, .05, 0x22242a); for (let k = 0; k <= 8; k++) at(metalB, t - 1.28 + k * .32, y + .95, 1.16, .025, .95, .025, 0x22242a); for (const e of [-1.28, 1.28]) at(metalB, t + e, y + 1.42, .6, .05, .05, 1.15, 0x22242a); if (r < .5) withMid(pB, M_GRASS, () => at(pB, t + (r - .25) * 3, y + .72, .95, .7, .42, .3, 0xffffff)); }
      else if ((style == 'brick' || style == 'classic') && r < .13) { at(pB, t + 1.25, y + .55, .28, .8, .55, .42, 0xd8d8d4); at(metalB, t + 1.25, y + .55, .5, .5, .4, .02, 0x505458); }
      else if (style == 'classic') withMid(pB, M_PLASTER, () => { at(pB, t, y + .42, .13, 1.9, .14, .26, 0xe8e0d0); if (fl == 1 || fl == 3) at(pB, t, y + 3.18, .15, 2.0, .16, .3, 0xe8e0d0); });
      else if (style == 'modern' && fl % 2 == 0 && c % 2 == 0) withMid(pB, M_CONCRETE, () => at(pB, t, y + .9, .25, 3.2, .16, .5, 0xd8d4cc));
    }
    if (style != 'office') at(metalB, len - .22, H / 2, .08, .12, H - .8, .12, 0x6a6e72);
  }
  // roof: stair hut, air handlers, ducts, water tanks, aerials
  const R0 = (a, q) => a + 2.5 + rnd() * Math.max(.1, q - 5); const n = 2 + Math.floor(rnd() * 3);
  for (let i = 0; i < n; i++) {
    const ax = R0(x0, sx), az = R0(z0, sz), k = rnd();
    if (k < .5) { pB.box(ax, top + .75, az, 2.2, 1.3, 1.6, 0xb8bcc0); metalB.cyl(ax - .5, top + 1.42, az, .42, .42, .06, 14, 0x55585c); metalB.cyl(ax + .5, top + 1.42, az, .42, .42, .06, 14, 0x55585c); metalB.box(ax + 2, top + .3, az, 2.2, .35, .35, 0x9a9ea2); }
    else if (k < .75 && style != 'office') { withMid(pB, M_WOOD, () => { pB.cyl(ax, top + 2.4, az, 1.1, 1.1, 2.2, 16, 0xb89878); }); metalB.cyl(ax, top + 3.7, az, .15, 1.2, .5, 16, 0x5a5e62); for (const [dx, dz] of [[-.75, -.75], [.75, -.75], [-.75, .75], [.75, .75]]) metalB.box(ax + dx, top + .65, az + dz, .1, 1.3, .1, 0x3a3c40); }
    else { metalB.cyl(ax, top + 1.6, az, .03, .04, 3.2, 5, 0x9a9ea2); for (let j = 0; j < 4; j++) metalB.box(ax, top + 2 + j * .32, az, 1.1 - j * .2, .02, .02, 0x9a9ea2); }
  }
  withMid(pB, stone == M_METAL ? M_CONCRETE : stone, () => pB.box(x0 + sx / 2 - 1.2 + 1.5, top + 1.2, z0 + Math.min(sz - 3, sz / 2 + 3), 3, 2.4, 2.6, dark));
  if (H > 45 && rnd() < .7) { metalB.cyl(cx + 4, H + 5, cz - 4, .08, .22, 11, 6, 0xc8ccd0); bulbB.sph(cx + 4, H + 10.6, cz - 4, .22, .22, .22, 0xff2020, 6); }
  for (const q of [pB, metalB, bulbB]) q.tag = null; curBld = null;
  footprints.push({ x0, z0, x1, z1, h: H, kind: opts.kind || 'bld' }); return b;
}
function shopSign(x0, z0, x1, z1, f, bl) {
  const [t, c] = shopNames[Math.floor(rnd() * shopNames.length)]; curBld = bl; pB.tag = metalB.tag = bl;
  const ac = pick([0xa02828, 0x2a6a3a, 0x30409a, 0xd0a020, 0x6a2a8a, 0x2a2a2a]), len = (f == 'n' || f == 's') ? x1 - x0 : z1 - z0, w = Math.min(7, len - 1);
  const aw = (px, pz, ry) => { const g = new THREE.PlaneGeometry(w, 1.5, 1, 1); g.rotateX(-Math.PI / 2 + .42); g.rotateY(ry); g.translate(px, 3.35, pz); const g2 = g.clone(); g2.index.array.reverse(); const n = g2.attributes.normal; for (let i = 0; i < n.array.length; i++) n.array[i] *= -1; withMid(pB, M_FABRIC, () => { pB.add(g, ac); pB.add(g2, ac); }); };
  const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, back = (x, z, ns) => metalB.box(x, 4.05, z, ns ? w * .8 + .2 : .16, .95, ns ? .16 : w * .8 + .2, 0x1a1c20);
  if (f == 's') { back(cx, z1 + .1, 1); addSign(t, c, cx, 4.05, z1 + .19, 0, w * .8, .85); aw(cx, z1 + .75, 0); }
  if (f == 'n') { back(cx, z0 - .1, 1); addSign(t, c, cx, 4.05, z0 - .19, Math.PI, w * .8, .85); aw(cx, z0 - .75, Math.PI); }
  if (f == 'e') { back(x1 + .1, cz, 0); addSign(t, c, x1 + .19, 4.05, cz, Math.PI / 2, w * .8, .85); aw(x1 + .75, cz, Math.PI / 2); }
  if (f == 'w') { back(x0 - .1, cz, 0); addSign(t, c, x0 - .19, 4.05, cz, -Math.PI / 2, w * .8, .85); aw(x0 - .75, cz, -Math.PI / 2); }
  curBld = null; pB.tag = metalB.tag = null;
}

// ---------------- street furniture ----------------
const treeList = [];
const leafB = { p: [], n: [], u: [], c: [], w: [] }, frondB = { p: [], n: [], u: [], c: [], w: [] };
function leafCard(L, x, y, z, s, nx, ny, nz, col, w) { // randomly oriented quad, shaded with a spherical normal
  const a = rnd() * 6.28, b = (rnd() - .5) * 2.4, ux = Math.cos(a) * s, uz = Math.sin(a) * s, vx = -Math.sin(a) * Math.sin(b) * s, vy = Math.cos(b) * s, vz = Math.cos(a) * Math.sin(b) * s;
  for (const [i, j] of [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]) { L.p.push(x + ux * i + vx * j, y + vy * j, z + uz * i + vz * j); L.n.push(nx, ny, nz); L.u.push(i * .5 + .5, j * .5 + .5); L.c.push(col[0], col[1], col[2]); L.w.push(w); }
}
function limb(x0, y0, z0, x1, y1, z1, r0, r1, seg = 6) { const l = Math.hypot(x1 - x0, y1 - y0, z1 - z0), g = new THREE.CylinderGeometry(r1, r0, l, seg, 1, true); g.translate(0, l / 2, 0); g.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(x1 - x0, y1 - y0, z1 - z0).normalize())); g.translate(x0, y0, z0); withMid(pB, M_BARK, () => pB.add(g, 0xffffff)); }
function tree(x, z, s = 1, palm) {
  treeList.push({ x, z, s });
  if (palm) {
    const lx = R(-.9, .9), lz = R(-.9, .9), H = 6.4 * s; let a = [x, 0, z]; for (let i = 1; i <= 6; i++) { const t = i / 6, b = [x + lx * t * t, H * t, z + lz * t * t]; limb(...a, ...b, .21 - .015 * i, .205 - .017 * i, 9); a = b; }
    for (let i = 0; i < 17; i++) { const an = i * 2.399, up = 1 - i / 17 * 1.5, L = 2.7 * s * R(.85, 1.1), c = lin(pick([0x4e7a2c, 0x5c8432, 0x44702a])), dx = Math.cos(an), dz = Math.sin(an), N = 5; const P = []; for (let k = 0; k <= N; k++) { const t = k / N; P.push([a[0] + dx * L * t * (1 - .12 * t), a[1] + up * L * .5 * t - L * .85 * t * t, a[2] + dz * L * t * (1 - .12 * t)]); }
      for (let k = 0; k < N; k++) { const w = .55 * s, A = P[k], B = P[k + 1], sx = -dz * w, sz = dx * w, dr = -.12; const V = [[A[0] - sx, A[1] + dr, A[2] - sz, k / N, 0], [B[0] - sx, B[1] + dr, B[2] - sz, (k + 1) / N, 0], [B[0] + sx, B[1] + dr, B[2] + sz, (k + 1) / N, 1], [A[0] + sx, A[1] + dr, A[2] + sz, k / N, 1]]; for (const q of [0, 1, 2, 0, 2, 3]) { const v = V[q]; frondB.p.push(v[0], v[1], v[2]); frondB.n.push(dx * .25, .95, dz * .25); frondB.u.push(v[3], v[4]); frondB.c.push(...c); frondB.w.push(.2 + v[3]); } } }
  } else {
    const H = 2.3 * s, tx = R(-.15, .15), tz = R(-.15, .15); limb(x, 0, z, x + tx, H, z + tz, .19 * s, .14 * s, 8); const tips = [], base = lin(pick([0x44682a, 0x527634, 0x3c5e28, 0x5e7a30, 0x4a7030]));
    const nb = 5; for (let i = 0; i < nb; i++) { const a = i / nb * 6.28 + R(0, .8), r = R(.9, 1.5) * s, y = H + R(1.1, 2.3) * s, ex = x + Math.cos(a) * r, ez = z + Math.sin(a) * r; limb(x + tx, H - .15, z + tz, ex, y, ez, .085 * s, .035 * s, 5); tips.push([ex, y, ez, R(.95, 1.35) * s]); } tips.push([x + tx, H + 2.7 * s, z + tz, 1.35 * s]); limb(x + tx, H, z + tz, x + tx, H + 2.5 * s, z + tz, .11 * s, .04 * s, 5);
    const cs = seed; // the number of leaves depends on the quality level, the city must not
    const n = QUAL >= 2 ? 26 : QUAL == 1 ? 17 : 10, sz = QUAL >= 2 ? .46 : .62; for (const [cx, cy, cz, r] of tips) for (let k = 0; k < n; k++) { const u = Math.random() * 2 - 1, a = Math.random() * 6.28, q = Math.sqrt(1 - u * u), rr = r * Math.pow(Math.random(), .4), dx = q * Math.cos(a), dy = u * .8, dz = q * Math.sin(a); const px = cx + dx * rr, py = cy + dy * rr, pz = cz + dz * rr; let nx = px - x, ny = (py - H - 1.2 * s) * 1.1 + .4, nz = pz - z; const l = Math.hypot(nx, ny, nz) || 1; const sh = .5 + .5 * rr / r, v = .8 + .4 * Math.random(); leafCard(leafB, px, py, pz, sz * s * (.8 + .5 * Math.random()), nx / l, ny / l, nz / l, [base[0] * sh * v, base[1] * sh * v, base[2] * sh * v], .5 + .5 * rr / r); }
    seed = cs;
    withMid(pB, M_SOIL, () => pB.box(x, .02, z, 1.3, .06, 1.3, 0xffffff)); metalB.box(x, .05, z - .68, 1.45, .06, .06, 0x33363a); metalB.box(x, .05, z + .68, 1.45, .06, .06, 0x33363a); metalB.box(x - .68, .05, z, .06, .06, 1.45, 0x33363a); metalB.box(x + .68, .05, z, .06, .06, 1.45, 0x33363a);
  }
  addPole(x, z, 0.24 * s);
}
const lampPos = [];
function lamp(x, z, ax, az) {
  metalB.cyl(x, 3.3, z, 0.08, 0.13, 6.6, 8, 0x2a2c30); metalB.cyl(x, 0.25, z, 0.2, 0.22, 0.5, 8, 0x2a2c30);
  metalB.box(x + ax * 0.75, 6.5, z + az * 0.75, Math.abs(ax) * 1.5 + 0.1, 0.1, Math.abs(az) * 1.5 + 0.1, 0x2a2c30);
  metalB.box(x + ax * 1.45, 6.4, z + az * 1.45, 0.6, 0.18, 0.6, 0x2a2c30);
  bulbB.box(x + ax * 1.45, 6.29, z + az * 1.45, 0.45, 0.04, 0.45, 0xffffff);
  lampPos.push([x + ax * 1.45, z + az * 1.45]);
  const g = new THREE.PlaneGeometry(10, 10); g.rotateX(-Math.PI / 2); g.translate(x + ax * 1.6, 0.04, z + az * 1.6); poolB.add(g, 0xffcf8a);
  addPole(x, z, 0.16);
}
function hydrant(x, z) { pB.cyl(x, 0.35, z, 0.14, 0.16, 0.7, 8, 0xc02020); pB.sph(x, 0.72, z, 0.13, 0.1, 0.13, 0xc02020, 8); pB.cyl(x, 0.45, z, 0.06, 0.06, 0.4, 6, 0xb0a020).rotateZ; addPole(x, z, 0.2); }
function bin(x, z) { pB.cyl(x, 0.45, z, 0.28, 0.24, 0.9, 10, 0x2a5a3a); pB.cyl(x, 0.93, z, 0.3, 0.3, 0.06, 10, 0x1a3a2a); addPole(x, z, 0.3); }
function bench(x, z, ry) {
  const c = Math.cos(ry), s = Math.sin(ry), P = (lx, lz) => [x + lx * c + lz * s, z - lx * s + lz * c];
  for (let i = 0; i < 3; i++) { const [px, pz] = P(0, -0.25 + i * 0.17); withMid(pB, M_WOOD, () => pB.box(px, 0.46, pz, 1.8, 0.05, 0.13, 0xe0c090, ry)); }
  for (let i = 0; i < 2; i++) { const [px, pz] = P(0, 0.12 + 0.0); withMid(pB, M_WOOD, () => pB.box(px, 0.75 + i * 0.18, pz + 0, 1.8, 0.12, 0.04, 0xe0c090, ry)); }
  for (const lx of [-0.75, 0.75]) { const [px, pz] = P(lx, 0); metalB.box(px, 0.25, pz, 0.06, 0.5, 0.55, 0x222222, ry); }
  const [a, b] = P(-0.8, 0), [cc, dd] = P(0.8, 0); addPole(a, b, 0.3); addPole(cc, dd, 0.3); addPole(x, z, 0.3);
}
function busStop(x, z, ry) {
  const c = Math.cos(ry), s = Math.sin(ry), P = (lx, lz) => [x + lx * c + lz * s, z - lx * s + lz * c];
  let [px, pz] = P(0, 0); pB.box(px, 2.55, pz, 4.2, 0.1, 1.7, 0x334455, ry);
  for (const lx of [-2, 2]) { [px, pz] = P(lx, 0.7); metalB.box(px, 1.25, pz, 0.08, 2.5, 0.08, 0x777777, ry); addPole(px, pz, 0.15); }
  [px, pz] = P(0, 0.75); pB.box(px, 1.35, pz, 4, 2.1, 0.04, 0x9fc0dd, ry);
  bench(...P(0, 0.35), ry);
}
function trafficLight(x, z, sx, sz) { // sx/sz: outward signs of the corner
  metalB.cyl(x, 2.3, z, 0.08, 0.1, 4.6, 8, 0x2a2a2a); addPole(x, z, 0.14);
  // EW head facing -sx? head faces outward in x (seen by traffic approaching on that side)
  const heads = [['ew', x + sx * 0.25, z, sx > 0 ? Math.PI / 2 : -Math.PI / 2], ['ns', x, z + sz * 0.25, sz > 0 ? 0 : Math.PI]];
  for (const [ax, hx, hz, ry] of heads) {
    metalB.box(hx, 3.9, hz, ry == 0 || ry == Math.PI ? 0.35 : 0.3, 1.05, ry == 0 || ry == Math.PI ? 0.3 : 0.35, 0x181818);
    const fx = Math.sin(ry) * 0.16, fz = Math.cos(ry) * 0.16;
    ['r', 'y', 'g'].forEach((cc, i) => { const g = new THREE.CylinderGeometry(0.1, 0.1, 0.04, 10); g.rotateX(Math.PI / 2); g.rotateY(ry); g.translate(hx + fx, 4.25 - i * 0.33, hz + fz); TL[ax + cc].add(g); });
  }
}
const TL = {}; for (const k of ['ewr', 'ewy', 'ewg', 'nsr', 'nsy', 'nsg']) TL[k] = new Batch();

// ---------------- build city blocks ----------------
let hospB = null, garB = null;
for (let bx = 0; bx < 5; bx++) for (let by = 0; by < 5; by++) {
  const b = blocks[bx][by];
  const r = { x0: (bx * 10 + 3) * S, x1: Math.min(bx * 10 + 9, 45) * S, z0: (by * 10 + 3) * S, z1: (by * 10 + 9) * S };
  const sx0 = (bx * 10 + 2) * S + 0.8, sx1 = Math.min(bx * 10 + 10, 46) * S - 0.8, sz0 = (by * 10 + 2) * S + 0.8, sz1 = (by * 10 + 10) * S - 0.8;
  // lamps & street furniture along sidewalks
  for (let k = 0; k < 3; k++) {
    const fx = lerp(sx0 + 7, sx1 - 7, k / 2), fz = lerp(sz0 + 7, sz1 - 7, k / 2);
    lamp(fx, sz0, 0, -1); lamp(fx, sz1, 0, 1); lamp(sx0, fz, -1, 0); if (bx < 4) lamp(sx1, fz, 1, 0);
  }
  for (let k = 0; k < 2; k++) {
    const fx = lerp(sx0 + 13, sx1 - 13, k), fz = lerp(sz0 + 13, sz1 - 13, k);
    if (rnd() < 0.7) tree(fx + 3.5, sz0 + 0.4, 0.85); if (rnd() < 0.7) tree(fx - 3.5, sz1 - 0.4, 0.85);
    if (bx < 4 && rnd() < 0.6) tree(sx1 - 0.4, fz + 3.5, 0.85); if (rnd() < 0.6) tree(sx0 + 0.4, fz - 3.5, 0.85);
  }
  hydrant(sx0 + 3, sz0 + 0.2); hydrant(sx1 - 3, sz1 - 0.2); bin(sx0 + 9.5, sz1 - 0.2); bin(sx1 - 9.5, sz0 + 0.2);
  if (rnd() < 0.5) bench((sx0 + sx1) / 2 + 5, sz1 - 1.2, Math.PI);
  if (b.type == 'park') {
    const cx = (r.x0 + r.x1) / 2, cz = (r.z0 + r.z1) / 2;
    for (let i = 0; i < 26; i++) { const x = R(r.x0 + 2, r.x1 - 2), z = R(r.z0 + 2, r.z1 - 2); if (d2(x, z, cx, cz) > 8 && Math.abs(x - cx) > 2.5 && Math.abs(z - cz) > 2.5) tree(x, z, R(0.85, 1.35)); }
    pB.cyl(cx, 0.35, cz, 4.2, 4.4, 0.7, 28, 0xa8a8a8); pB.cyl(cx, 0.72, cz, 4.25, 4.25, 0.06, 28, 0xbbbbbb);
    glowB.cyl(cx, 0.6, cz, 3.9, 3.9, 0.05, 28, 0x3f8fd0); pB.cyl(cx, 1.3, cz, 0.35, 0.6, 1.6, 10, 0xaaaaaa); pB.cyl(cx, 2.15, cz, 1.1, 0.3, 0.2, 14, 0xaaaaaa);
    cgFill(cx - 3.2, cz - 3.2, cx + 3.2, cz + 3.2, 1, 0.8); addPole(cx, cz, 4.3, 0.8);
    for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4; bench(cx + Math.cos(a) * 8, cz + Math.sin(a) * 8, -a + Math.PI / 2); }
    footprints.push({ x0: r.x0, z0: r.z0, x1: r.x1, z1: r.z1, h: 0, kind: 'park' });
  } else if (b.type == 'bld' || b.type == 'hosp' || b.type == 'garage') {
    const lots = []; const sp = b.type == 'bld' ? rnd() : 0;
    if (b.type != 'bld' || sp < 0.2 || r.x1 - r.x0 < 20) lots.push([r.x0, r.z0, r.x1, r.z1]);
    else if (sp < 0.45) { const m = r.x0 + 4 * Math.round((r.x1 - r.x0) * R(0.4, 0.6) / 4); lots.push([r.x0, r.z0, m, r.z1], [m, r.z0, r.x1, r.z1]); }
    else if (sp < 0.7) { const m = r.z0 + 4 * Math.round((r.z1 - r.z0) * R(0.4, 0.6) / 4); lots.push([r.x0, r.z0, r.x1, m], [r.x0, m, r.x1, r.z1]); }
    else { const mx = r.x0 + (r.x1 - r.x0 > 20 ? 20 : 8), mz = r.z0 + 16; lots.push([r.x0, r.z0, mx, mz], [mx, r.z0, r.x1, mz], [r.x0, mz, mx, r.z1], [mx, mz, r.x1, r.z1]); }
    for (const l of lots) {
      const faces = []; if (l[1] == r.z0) faces.push('n'); if (l[3] == r.z1) faces.push('s'); if (l[0] == r.x0) faces.push('w'); if (l[2] == r.x1) faces.push('e');
      if (b.type == 'hosp') { hospB = building(...l, 24, 'modern', 0xf6f8fa, faces, { kind: 'hosp', noStore: true }); continue; }
      if (b.type == 'garage') { garB = building(...l, 9, 'brick', 0xf0e0d0, faces, { kind: 'garage', noStore: true }); continue; }
      const h = Math.round(lerp(10, 72, Math.pow(rnd(), 1.7))), style = h > 38 ? (rnd() < 0.75 ? 'office' : 'brick') : pick(['brick', 'brick', 'classic', 'classic', 'modern', 'office']);
      const bl = building(...l, h, style, pick(bTint[style]), faces);
      for (const f of faces) if (rnd() < 0.55) shopSign(...l, f, bl);
      if (h > 30 && rnd() < 0.35) {
        const t = pick([['НЕОН-КОЛА', '#ff3020'], ['АЭРО-НЕОН', '#3fdcff'], ['ПЕЛЬМЕНИ «ДЕД»', '#ffd84f'], ['БАНК «РУБЛЬ»', '#7dff8a'], ['ТАКСИ 5-55-55', '#ffd84f']]);
        const bbx = (l[0] + l[2]) / 2, bbz = l[1] + 3;
        const hr = bl.h, bw = Math.min(12, l[2] - l[0] - 3); curBld = metalB.tag = bl; for (const e of [-1, 1]) metalB.box(bbx + e * bw * .35, hr + 1.2, bbz, 0.2, 4.6, 0.2, 0x333333); metalB.box(bbx, hr + 4, bbz + .12, bw + .3, bw * .25 + .3, .2, 0x1a1c20);
        addSign(t[0], t[1], bbx, hr + 4, bbz - 0.02, Math.PI, bw, bw * .25); curBld = metalB.tag = null;
      }
    }
    if (b.type == 'hosp') {
      const cx = (r.x0 + r.x1) / 2; curBld = hospB;
      addSign('БОЛЬНИЦА', '#ff3030', cx, 9, r.z1 + 0.08, 0, 10, 2.2);
      const cross = canvasTex(128, 128, g => { g.fillStyle = '#fff'; g.fillRect(0, 0, 128, 128); g.fillStyle = '#e01818'; g.fillRect(44, 10, 40, 108); g.fillRect(10, 44, 108, 40); });
      const cm = new THREE.Mesh(new THREE.PlaneGeometry(5, 5), new THREE.MeshBasicMaterial({ map: cross, toneMapped: false })); cm.position.set(cx, 16, r.z1 + 0.08); scene.add(cm); hospB.signs.push(cm); curBld = null;
      pB.box(cx, 3.3, r.z1 + 2.5, 10, 0.3, 5, 0xdddddd); metalB.box(cx - 4.8, 1.6, r.z1 + 4.8, 0.2, 3.2, 0.2, 0xcccccc); metalB.box(cx + 4.8, 1.6, r.z1 + 4.8, 0.2, 3.2, 0.2, 0xcccccc);
      addPole(cx - 4.8, r.z1 + 4.8, 0.2); addPole(cx + 4.8, r.z1 + 4.8, 0.2);
      POIS.push({ x: cx, z: r.z1 + 3, icon: '✚', name: 'Больница', col: '#ff4040' });
    }
    if (b.type == 'garage') {
      const cx = (r.x0 + r.x1) / 2;
      const gd = canvasTex(256, 128, g => { g.fillStyle = '#6a6a6a'; g.fillRect(0, 0, 256, 128); for (let i = 0; i < 128; i += 9) { g.fillStyle = '#555'; g.fillRect(0, i, 256, 3); } g.fillStyle = '#d0a020'; for (let i = 0; i < 256; i += 32) g.fillRect(i, 0, 16, 7); });
      const gm = new THREE.Mesh(new THREE.PlaneGeometry(10, 5), stdMat({ map: gd })); gm.position.set(cx, 2.5, r.z0 - 0.08); gm.rotation.y = Math.PI; scene.add(gm); garB.signs.push(gm); curBld = garB;
      addSign('ГАРАЖ ВИКТОРА', '#ffb02e', cx, 6.6, r.z0 - 0.09, Math.PI, 9, 1.8); curBld = null;
      POIS.push({ x: cx, z: r.z0 - 3, icon: '🔧', name: 'Гараж', col: '#ffb02e' });
    }
  } else if (b.type == 'yard') {
    const fc = 0x6a6a6a, gate0 = (r.x0 + r.x1) / 2 - 5, gate1 = gate0 + 10;
    const fence = (x0, z0, x1, z1) => { pB.box((x0 + x1) / 2, 1.3, (z0 + z1) / 2, Math.max(0.12, x1 - x0), 2.6, Math.max(0.12, z1 - z0), fc); cgFill(x0 - 0.25, z0 - 0.25, x1 + 0.25, z1 + 0.25, 1, 2.6); };
    fence(r.x0, r.z0, gate0, r.z0); fence(gate1, r.z0, r.x1, r.z0); fence(r.x0, r.z1, r.x1, r.z1); fence(r.x0, r.z0, r.x0, r.z1); fence(r.x1, r.z0, r.x1, r.z1);
    for (let x = r.x0; x <= r.x1; x += 3) metalB.box(x, 1.4, r.z1, 0.1, 2.8, 0.1, 0x444444);
    building(r.x0 + 4, r.z1 - 12.5, r.x1 - 4, r.z1 - 0.5, 8, 'brick', 0xf0e4d8, null, { kind: 'yard', noStore: true });
    addSign('СКЛАД №7', '#ffd84f', (r.x0 + r.x1) / 2, 6.3, r.z1 - 12.62, Math.PI, 8, 1.8);
    const cont = [[r.x0 + 4, r.z0 + 6, 0], [r.x0 + 4, r.z0 + 12, 0], [r.x1 - 10, r.z0 + 8, 0], [r.x0 + 14, r.z0 + 16, 1], [r.x1 - 7, r.z0 + 16, 1]];
    for (const [cx, cz, rot] of cont) {
      const col = pick([0xb03020, 0x2060a0, 0x2a8a4a, 0xd08a20]);
      const g = new THREE.BoxGeometry(6, 2.6, 2.4); if (rot) g.rotateY(Math.PI / 2);
      const ox = rot ? 0 : 3, oz = rot ? 3 : 0; g.translate(cx + ox, 1.3, cz + oz); pB.add(g, col);
      for (let i = 0; i < 12; i++) { const rib = rot ? new THREE.BoxGeometry(2.46, 2.5, 0.06) : new THREE.BoxGeometry(0.06, 2.5, 2.46); rib.translate(cx + (rot ? 0 : 0.25 + i * 0.5), 1.3, cz + (rot ? 0.25 + i * 0.5 : 0)); pB.add(rib, new THREE.Color(col).multiplyScalar(0.8).getHex()); }
      if (rot) cgFill(cx - 1.2, cz, cx + 1.2, cz + 6, 1, 2.6); else cgFill(cx, cz - 1.2, cx + 6, cz + 1.2, 1, 2.6);
    }
    for (let i = 0; i < 7; i++) { const x = i % 2 ? R(r.x0 + 2, r.x0 + 7) : R(r.x1 - 7, r.x1 - 2), z = R(r.z0 + 21, r.z1 - 14); pB.box(x, 0.5, z, 1, 1, 1, 0x9a7040); pB.box(x, 1.05, z, 1.05, 0.1, 0.4, 0x7a5030); cgFill(x - 0.5, z - 0.5, x + 0.5, z + 0.5, 1, 1); }
    footprints.push({ x0: r.x0, z0: r.z0, x1: r.x1, z1: r.z1, h: 0, kind: 'yardlot' });
    POIS.push({ x: YARD_C.x, z: r.z0 - 2, icon: '📦', name: 'Склад №7', col: '#ffd84f' });
  }
}
// traffic lights at intersections
for (let ix = 0; ix < 5; ix++) for (let iy = 0; iy < 6; iy++) {
  const x0 = ix * 60, z0 = iy * 60;
  for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    const x = sx < 0 ? x0 - 0.9 : x0 + 12.9, z = sz < 0 ? z0 - 0.9 : z0 + 12.9;
    if (tileAt(x, z) != WALK) continue; trafficLight(x, z, sx, sz);
  }
}
// ---------------- CLUB ----------------
function CLUB_POLES() { return [{ x: 92.8, z: 90.5 }, { x: 96, z: 87.5 }, { x: 99.2, z: 90.5 }]; }
{
  const { x0, z0, x1, z1 } = CLUB, hh = 9, t = 0.6, dw0 = 93.5, dw1 = 98.5;
  const walls = new Batch(); const wc = 0x2a0a38;
  walls.box((x0 + x1) / 2, hh / 2, z0 + t / 2, x1 - x0, hh, t, wc); walls.box(x0 + t / 2, hh / 2, (z0 + z1) / 2, t, hh, z1 - z0, wc); walls.box(x1 - t / 2, hh / 2, (z0 + z1) / 2, t, hh, z1 - z0, wc);
  walls.box((x0 + dw0) / 2, hh / 2, z1 - t / 2, dw0 - x0, hh, t, wc); walls.box((dw1 + x1) / 2, hh / 2, z1 - t / 2, x1 - dw1, hh, t, wc); walls.box((dw0 + dw1) / 2, (hh + 3.2) / 2, z1 - t / 2, dw1 - dw0, hh - 3.2, t, wc);
  walls.box((x0 + x1) / 2, hh + 0.25, (z0 + z1) / 2, x1 - x0, 0.5, z1 - z0, 0x1a0624);
  walls.mesh(vcMat, { cast: true, receive: true });
  cgFill(x0, z0, x1, z0 + t, 1, hh); cgFill(x0, z0, x0 + t, z1, 1, hh); cgFill(x1 - t, z0, x1, z1, 1, hh);
  cgFill(x0, z1 - t, dw0, z1, 1, hh); cgFill(dw1, z1 - t, x1, z1, 1, hh); cgFill(dw0, z1 - t - 0.5, dw1, z1 + 0.5, 3, 0);
  footprints.push({ x0, z0, x1, z1, h: 9, kind: 'club' });
  const neonP = bmat(0xff3fd0, { toneMapped: false }), neonC = bmat(0x3fdcff, { toneMapped: false }), neonG = bmat(0x2eff7a, { toneMapped: false });
  const nb = (x, y, z, sx, sy, sz, m) => { const o = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), m); o.position.set(x, y, z); scene.add(o); return o; };
  nb((x0 + x1) / 2, hh - 0.3, z1 + 0.05, x1 - x0, 0.2, 0.1, neonP); nb((x0 + x1) / 2, hh - 0.3, z0 - 0.05, x1 - x0, 0.2, 0.1, neonP);
  nb(x0 - 0.05, hh - 0.3, (z0 + z1) / 2, 0.1, 0.2, z1 - z0, neonP); nb(x1 + 0.05, hh - 0.3, (z0 + z1) / 2, 0.1, 0.2, z1 - z0, neonP);
  nb((x0 + x1) / 2, 0.6, z1 + 0.05, x1 - x0, 0.1, 0.1, neonC);
  nb(dw0 - 0.1, 1.6, z1 + 0.06, 0.12, 3.2, 0.1, neonC); nb(dw1 + 0.1, 1.6, z1 + 0.06, 0.12, 3.2, 0.1, neonC); nb(96, 3.3, z1 + 0.06, 5.3, 0.12, 0.1, neonC);
  const clubSign = canvasTex(1024, 256, g => { g.clearRect(0, 0, 1024, 256); g.font = 'italic 900 170px system-ui,Arial'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.shadowColor = '#ff3fd0'; g.shadowBlur = 40; g.fillStyle = '#ffd0f6'; g.fillText('НЕОН', 512, 130); g.shadowBlur = 10; g.fillStyle = '#ff7ae4'; g.fillText('НЕОН', 512, 130); });
  const cs = new THREE.Mesh(new THREE.PlaneGeometry(16, 4), new THREE.MeshBasicMaterial({ map: clubSign, transparent: true, toneMapped: false })); cs.position.set(96, 6.2, z1 + 0.1); scene.add(cs);
  const cs2 = cs.clone(); cs2.position.set(x1 + 0.1, 6.2, 96); cs2.rotation.y = Math.PI / 2; scene.add(cs2);
  const carpet = new THREE.Mesh(new THREE.PlaneGeometry(3.4, 5.5), mat(0xa0102a)); carpet.rotation.x = -Math.PI / 2; carpet.position.set(96, 0.02, z1 + 2.6); carpet.receiveShadow = true; scene.add(carpet);
  for (const x of [93.6, 98.4]) for (const z of [115, 117, 119]) { metalB.cyl(x, 0.5, z, 0.05, 0.08, 1, 8, 0xd4af37); metalB.sph(x, 1.02, z, 0.09, 0.09, 0.09, 0xd4af37); addPole(x, z, 0.12); }
  pB.box(93.6, 0.9, 117, 0.04, 0.04, 4, 0x8a0a2a); pB.box(98.4, 0.9, 117, 0.04, 0.04, 4, 0x8a0a2a);
  // interior
  const floorT = canvasTex(256, 256, g => { g.fillStyle = '#0e0614'; g.fillRect(0, 0, 256, 256); g.strokeStyle = '#3a1450'; g.lineWidth = 2; for (let i = 0; i <= 256; i += 32) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i, 256); g.stroke(); g.beginPath(); g.moveTo(0, i); g.lineTo(256, i); g.stroke(); } }, true);
  floorT.repeat.set(8, 8);
  const fl = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 - 1.2, z1 - z0 - 1.2), stdMat({ map: floorT, roughness: .12, metalness: .2 }, { detail: false })); fl.rotation.x = -Math.PI / 2; fl.position.set(96, 0.03, 96); fl.receiveShadow = true; scene.add(fl);
  for (let i = 0; i < 4; i++) { const m = i % 2 ? neonC : neonP; nb(96, 2 + i * 1.6, z0 + 0.65, x1 - x0 - 2, 0.06, 0.05, m); nb(x1 - 0.65, 2 + i * 1.6, 96, 0.05, 0.06, z1 - z0 - 2, m); nb(x0 + 0.65, 2 + i * 1.6, 96, 0.05, 0.06, z1 - z0 - 2, m); }
  const st = new THREE.Mesh(new THREE.CylinderGeometry(6, 6.2, 0.6, 40), stdMat({ color: 0x1a0822, roughness: 0.22 })); st.position.set(96, 0.3, 90); st.receiveShadow = true; scene.add(st);
  const ring = new THREE.Mesh(new THREE.TorusGeometry(6.1, 0.07, 6, 64), neonP); ring.rotation.x = Math.PI / 2; ring.position.set(96, 0.6, 90); scene.add(ring);
  for (let z = 84; z < 96; z += 0.5) for (let x = 90; x < 102; x += 0.5) if (d2(x + 0.25, z + 0.25, 96, 90) < 6.2) cgFill(x, z, x + 0.5, z + 0.5, 1, 0.6);
  const chrome = stdMat({ color: 0xdddddd, roughness: 0.06, metalness: .9 });
  for (const p of CLUB_POLES()) { const pm = new THREE.Mesh(new THREE.CylinderGeometry(0.045, 0.045, 8.4, 10), chrome); pm.position.set(p.x, 4.8, p.z); scene.add(pm); }
  const bar = new Batch();
  bar.box(81.5, 0.55, 96, 1, 1.1, 22, 0x3a1a0a); bar.box(81.5, 1.15, 96, 1.4, 0.1, 22.4, 0x6a3a1a);
  bar.box(79.1, 2.2, 96, 0.5, 0.06, 20, 0x5a2a10); bar.box(79.1, 3.1, 96, 0.5, 0.06, 20, 0x5a2a10);
  for (let i = 0; i < 9; i++) { bar.cyl(83.2, 0.38, 87 + i * 2.2, 0.04, 0.04, 0.76, 6, 0x999999); bar.cyl(83.2, 0.8, 87 + i * 2.2, 0.22, 0.22, 0.08, 12, 0x8a1a3a); }
  bar.box(96, 0.6, 79.8, 6, 1.2, 1.4, 0x111111);
  for (const z of [83, 89, 101, 107]) { bar.box(112.3, 0.45, z, 1.2, 0.9, 4, 0x6a1a8a); bar.box(112.9, 1.0, z, 0.4, 1.2, 4, 0x6a1a8a); bar.cyl(110, 0.4, z, 0.6, 0.6, 0.06, 16, 0x222222); bar.cyl(110, 0.2, z, 0.05, 0.05, 0.4, 6, 0x888888); }
  bar.mesh(vcMat, { receive: true });
  cgFill(80.9, 84.8, 82.1, 107.2, 1, 1.2); cgFill(93, 79, 99, 80.6, 1, 1.2);
  for (const z of [83, 89, 101, 107]) { cgFill(111.6, z - 2, 113.3, z + 2, 1, 1); addPole(110, z, 0.65); }
  const bottles = new Batch(); for (let s = 0; s < 2; s++) for (let i = 0; i < 26; i++) { const c = pick([0x3fdc6a, 0xd4af37, 0xff5a3f, 0x3fa0ff, 0xffffff, 0x8a3fff]); bottles.cyl(79.1, 2.45 + s * 0.9, 87 + i * 0.7, 0.06, 0.08, 0.4, 8, c); bottles.cyl(79.1, 2.75 + s * 0.9, 87 + i * 0.7, 0.025, 0.05, 0.2, 6, c); }
  bottles.mesh(new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false }));
  const djp = new THREE.Mesh(new THREE.PlaneGeometry(5.6, 0.9), new THREE.MeshBasicMaterial({ map: signTex('DJ ЖЕКА', '#3fdcff'), toneMapped: false })); djp.position.set(96, 0.75, 80.55); scene.add(djp);
  const vipS = new THREE.Mesh(new THREE.PlaneGeometry(5, 1.2), new THREE.MeshBasicMaterial({ map: signTex('VIP', '#ffd84f'), toneMapped: false })); vipS.position.set(113.3, 4, 95); vipS.rotation.y = -Math.PI / 2; scene.add(vipS);
  const barS = new THREE.Mesh(new THREE.PlaneGeometry(6, 1.4), new THREE.MeshBasicMaterial({ map: signTex('БАР', '#ff3fd0'), toneMapped: false })); barS.position.set(78.7, 5, 96); barS.rotation.y = Math.PI / 2; scene.add(barS);
  const exS = new THREE.Mesh(new THREE.PlaneGeometry(4, 1), new THREE.MeshBasicMaterial({ map: signTex('ВЫХОД ⬇', '#2eff7a'), toneMapped: false })); exS.position.set(96, 4.2, z1 - 0.65); exS.rotation.y = Math.PI; scene.add(exS);
  for (let i = 0; i < 4; i++) { const ar = new THREE.Mesh(new THREE.ConeGeometry(0.5, 1, 3), neonG); ar.rotation.x = Math.PI / 2; ar.scale.y = 0.15; ar.position.set(96, 0.06, 104 + i * 2.2); scene.add(ar); }
  POIS.push({ x: 96, z: 118, icon: '💃', name: 'Клуб «Неон»', col: '#ff3fd0' });
}
const discoBall = new THREE.Mesh(new THREE.IcosahedronGeometry(0.8, 2), stdMat({ color: 0xffffff, roughness: 0.06, metalness: .9, flatShading: true, emissive: 0x333333 }));
discoBall.position.set(96, 7.8, 96); scene.add(discoBall);
const clubLights = [0xff3fd0, 0x3fdcff, 0xb46bff].map(c => { return { color: c, position: new THREE.Vector3(96, 7, 96), intensity: 2.2 }; });
const beams = [];
for (let i = 0; i < 6; i++) {
  const g = new THREE.ConeGeometry(1.6, 9, 40, 1, true); g.translate(0, -4.5, 0);
  // light shaft: bright at the lamp, fades along its length and towards the silhouette
  const m = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: { c: { value: new THREE.Color([0xff50c0, 0x40e0ff, 0xffc050, 0x9060ff, 0x50ff90, 0xff5060][i % 6]) } }, transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, vertexShader: 'varying vec3 vN,vV; varying float h; void main(){ vec4 q=modelViewMatrix*vec4(position,1.); vN=normalize(normalMatrix*normal); vV=normalize(-q.xyz); h=-position.y/9.; gl_Position=projectionMatrix*q; }', fragmentShader: 'uniform vec3 c; varying vec3 vN,vV; varying float h; void main(){ float e=pow(abs(dot(normalize(vN),normalize(vV))),2.2); gl_FragColor=vec4(c*e*.22*pow(1.-h,1.4)*smoothstep(0.,.05,h+.03),1.); }' }));
  m.position.set(84 + (i % 3) * 12, 8.8, i < 3 ? 84 : 108); scene.add(m); beams.push(m);
}

// ---------------- SHOPS (enterable) ----------------
const farHide = []; // small stuff that is only drawn near the camera
function makeShop(key, x0, z0, x1, z1, title, col, kind) {
  const hh = 4.6, t = 0.3, dx = (x0 + x1) / 2, dw = 1.2;
  const B2 = new Batch(), goodsB = new Batch(), wc = kind == 'gun' ? 0x9a8a72 : 0xb9b4aa;
  B2.box((x0 + x1) / 2, hh / 2, z0 + t / 2, x1 - x0, hh, t, wc); B2.box(x0 + t / 2, hh / 2, (z0 + z1) / 2, t, hh, z1 - z0, wc); B2.box(x1 - t / 2, hh / 2, (z0 + z1) / 2, t, hh, z1 - z0, wc);
  // front: low wall + top band + pillars, glass in between, door gap
  B2.box((x0 + x1) / 2, 0.35, z1 - t / 2, x1 - x0, 0.7, t, 0x2a2a2a); B2.box((x0 + x1) / 2, 3.9, z1 - t / 2, x1 - x0, 1.4, t, 0x2a2a2a);
  for (const px of [x0 + 0.2, dx - dw - 0.1, dx + dw + 0.1, x1 - 0.2]) B2.box(px, 1.6, z1 - t / 2, 0.3, 3.2, t + 0.04, 0x2a2a2a);
  B2.box((x0 + x1) / 2, hh + 0.2, (z0 + z1) / 2, x1 - x0 + 0.4, 0.4, z1 - z0 + 0.4, 0x3a3a3a);
  // floor & ceiling
  const ft = canvasTex(128, 128, g => { g.fillStyle = kind == 'gun' ? '#8a7258' : '#e8e8e4'; g.fillRect(0, 0, 128, 128); g.strokeStyle = 'rgba(0,0,0,.2)'; g.lineWidth = 2; g.strokeRect(0, 0, 64, 64); g.strokeRect(64, 64, 64, 64); g.strokeRect(64, 0, 64, 64); g.strokeRect(0, 64, 64, 64); }, true);
  ft.repeat.set((x1 - x0) / 1.2, (z1 - z0) / 1.2);
  const fl = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 - 0.6, z1 - z0 - 0.6), stdMat({ map: ft, roughness: .22 }, { detail: false })); fl.rotation.x = -Math.PI / 2; fl.position.set((x0 + x1) / 2, 0.025, (z0 + z1) / 2); fl.receiveShadow = true; scene.add(fl);
  const ceil = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 - 0.6, z1 - z0 - 0.6), mat(0xf4f4f0)); ceil.rotation.x = Math.PI / 2; ceil.position.set((x0 + x1) / 2, hh - 0.02, (z0 + z1) / 2); scene.add(ceil);
  for (let x = x0 + 2.5; x < x1 - 1.5; x += 4) for (let z = z0 + 2.5; z < z1 - 1.5; z += 4) glowB.box(x, hh - 0.06, z, 1.6, 0.04, 0.5, 0xffffff);
  // glass
  const glass = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 - 0.4, 2.5), stdMat({ color: 0x9fc8e0, transparent: true, opacity: 0.22, roughness: 0.06, side: THREE.DoubleSide, depthWrite: false })); glass.position.set((x0 + x1) / 2, 1.95, z1 - t / 2); scene.add(glass);
  // door frame
  metalB.box(dx, 3.25, z1 + 0.02, dw * 2 + 0.2, 0.1, 0.2, 0x999999);
  addSign(title, col, (x0 + x1) / 2, 5.4, z1 + 0.08, 0, Math.min(10, x1 - x0 - 1), 1.3);
  // collision
  cgFill(x0, z0, x1, z0 + t, 1, hh); cgFill(x0, z0, x0 + t, z1, 1, hh); cgFill(x1 - t, z0, x1, z1, 1, hh);
  cgFill(x0, z1 - t, dx - dw, z1, 1, hh); cgFill(dx + dw, z1 - t, x1, z1, 1, hh);
  footprints.push({ x0, z0, x1, z1, h: hh, kind: 'shop' });
  const counter = { x: 0, z: 0 };
  if (kind == 'food') {
    // shelves
    for (let row = 0; row < 3; row++) {
      const sx = x0 + 4 + row * 3.4, sz0 = z0 + 2.5, sz1 = z1 - 4.5;
      B2.box(sx, 0.1, (sz0 + sz1) / 2, 1.1, 0.2, sz1 - sz0, 0x707070); B2.box(sx, 0.9, (sz0 + sz1) / 2, 0.08, 1.8, sz1 - sz0, 0xd0d0d0);
      for (let lv = 0; lv < 4; lv++) {
        B2.box(sx, 0.3 + lv * 0.45, (sz0 + sz1) / 2, 1.0, 0.04, sz1 - sz0, 0xbbbbbb);
        // goods stand in runs of the same product: boxes, tins, bottles
        for (const side of [-1, 1]) for (let z = sz0 + 0.1; z < sz1 - 0.3;) {
          const kindG = Math.floor(rnd() * 3), w = [R(.11, .19), .08, .085][kindG], hg = [R(.2, .32), .12, .27][kindG], c = pick([0x8c2f26, 0x2f5d7c, 0xb8923a, 0x3f6b3c, 0xa85a2c, 0xd9d2c0, 0x54406a, 0xc9b8a0, 0x7a1f2c, 0xe6e2d8, 0x2c4438]), n = 3 + Math.floor(rnd() * 5);
          for (let k = 0; k < n && z < sz1 - .1; k++, z += w + .012) for (const dp of kindG ? [.40, .29] : [.33]) { const X = sx + side * dp, y = .32 + lv * .45; if (rnd() < .06) continue; if (!kindG) { goodsB.box(X, y + hg / 2, z, .22, hg, w, c); goodsB.box(X + side * .111, y + hg * .62, z, .003, hg * .3, w * .8, 0xe8e2d4); } else { goodsB.cyl(X, y + hg * (kindG == 2 ? .36 : .5), z, w / 2, w / 2, hg * (kindG == 2 ? .72 : 1), 8, c); if (kindG == 2) goodsB.cyl(X, y + hg * .86, z, .013, .03, hg * .28, 6, c); else goodsB.cyl(X, y + hg * .5, z, w / 2 + .001, w / 2 + .001, hg * .5, 8, 0xe8e2d4); } }
          z += .03;
        }
      }
      cgFill(sx - 0.6, sz0, sx + 0.6, sz1, 1, 2);
    }
    // fridges on back wall
    for (let x = x0 + 1.2; x < x1 - 1.5; x += 1.4) {
      B2.box(x, 1.1, z0 + 0.75, 1.3, 2.2, 0.9, 0xeeeeee);
      for (let lv = 0; lv < 4; lv++) for (let k = 0; k < 6; k++) B2.cyl(x - 0.5 + k * 0.2, 0.45 + lv * 0.45, z0 + 1.23, 0.042, 0.042, 0.26, 8, pick([0x9c2a22, 0x2f7a40, 0xc49a30, 0x2c5f8c, 0xb8602c, 0xd8d8d0]));
    }
    cgFill(x0, z0, x1, z0 + 1.3, 1, 2.2);
    // counter by the door
    B2.box(x1 - 2.4, 0.5, z1 - 3.2, 3.2, 1.0, 1.0, 0x5a3a2a); B2.box(x1 - 2.4, 1.03, z1 - 3.2, 3.3, 0.06, 1.1, 0x333333);
    B2.box(x1 - 2.9, 1.25, z1 - 3.3, 0.45, 0.35, 0.4, 0x222222); glowB.box(x1 - 2.9, 1.3, z1 - 3.09, 0.3, 0.15, 0.02, 0x3fdc6a);
    for (let k = 0; k < 5; k++) B2.box(x1 - 1.4, 1.2 + k * 0.05, z1 - 3.2, 0.3, 0.04, 0.3, pick([0xff5050, 0xffd050, 0x50a0ff]));
    cgFill(x1 - 4.1, z1 - 3.75, x1 - 0.7, z1 - 2.65, 1, 1.1);
    counter.x = x1 - 2.4; counter.z = z1 - 2.1; counter.clerk = { x: x1 - 2.4, z: z1 - 4.3, a: Math.PI / 2 };
  } else {
    // gun racks on walls
    for (let x = x0 + 1.2; x < x1 - 1.2; x += 0.9) for (let lv = 0; lv < 2; lv++) {
      const y = 1.6 + lv * 1.1, z = z0 + 0.4;
      B2.box(x, y, z, 0.12, 0.06, 1.1, 0x1a1a1a, Math.PI / 2 * 0); B2.box(x, y - 0.06, z + 0.25, 0.05, 0.05, 0.5, 0x6a4020); B2.box(x, y - 0.03, z - 0.5, 0.06, 0.14, 0.3, 0x111111);
    }
    B2.box((x0 + x1) / 2, 2.5, z0 + 0.2, x1 - x0 - 1, 2.2, 0.05, 0x7a5a3a);
    // display counter
    B2.box((x0 + x1) / 2, 0.5, z0 + 4.5, x1 - x0 - 4, 1.0, 1.0, 0x3a2a1a);
    for (let x = x0 + 3; x < x1 - 3; x += 0.8) B2.box(x, 1.02, z0 + 4.5, 0.25, 0.04, 0.12, 0x111111);
    const gl2 = new THREE.Mesh(new THREE.BoxGeometry(x1 - x0 - 4, 0.3, 1.0), stdMat({ color: 0xaaccdd, transparent: true, opacity: 0.25, roughness: 0.06 })); gl2.position.set((x0 + x1) / 2, 1.15, z0 + 4.5); scene.add(gl2);
    cgFill(x0 + 2, z0 + 4, x1 - 2, z0 + 5, 1, 1.3); cgFill(x0, z0, x1, z0 + 0.9, 1, 3);
    // target posters
    const tg = canvasTex(128, 180, g => { g.fillStyle = '#f4f0e0'; g.fillRect(0, 0, 128, 180); g.fillStyle = '#111'; g.beginPath(); g.arc(64, 50, 26, 0, 7); g.fill(); g.fillRect(28, 76, 72, 96); g.strokeStyle = '#e22'; g.lineWidth = 3; for (const r of [10, 22, 34]) { g.beginPath(); g.arc(64, 110, r, 0, 7); g.stroke(); } });
    for (const z of [z0 + 6, z0 + 9]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(0.8, 1.12), stdMat({ map: tg })); p.position.set(x0 + t + 0.02, 2, z); p.rotation.y = Math.PI / 2; scene.add(p); }
    counter.x = (x0 + x1) / 2; counter.z = z0 + 5.6; counter.clerk = { x: (x0 + x1) / 2, z: z0 + 3, a: Math.PI / 2 };
  }
  B2.mesh(vcMat, { receive: true, cast: true });
  if (goodsB.list.length) farHide.push({ m: goodsB.mesh(vcMat, { receive: true, cast: false }), x: (x0 + x1) / 2, z: (z0 + z1) / 2, r: 42 });
  SHOPS[key] = { x0, z0, x1, z1, door: { x: dx, z: z1 }, counter, title, kind };
  POIS.push({ x: dx, z: z1 + 2, icon: kind == 'gun' ? '🔫' : '🛒', name: title, col });
}
{
  const r = { x0: 138, x1: 174, z0: 18, z1: 54 };
  building(r.x0, r.z0, r.x1, 38, 22, 'classic', 0xe8dcc8, ['n', 'w', 'e']);
  makeShop('food', 138, 38.5, 155.5, 54, 'ПРОДУКТЫ 24/7', '#3fdc6a', 'food');
  makeShop('gun', 156.5, 38.5, 174, 54, 'ОРУЖИЕ «КАЛИБР»', '#ff5a3f', 'gun');
  cgFill(155.5, 38.5, 156.5, 54, 1, 4.6); pB.box(156, 2.3, 46, 1, 4.6, 15.5, 0x888888);
}
const inShop = (x, z) => { for (const k in SHOPS) { const s = SHOPS[k]; if (x > s.x0 && x < s.x1 && z > s.z0 && z < s.z1) return s; } return null; };

// ---------------- PIER & BEACH ----------------
{
  const pt = canvasTex(256, 64, g => { g.fillStyle = '#8b5a2b'; g.fillRect(0, 0, 256, 64); for (let i = 0; i < 256; i += 16) { g.fillStyle = 'rgba(0,0,0,.35)'; g.fillRect(i, 0, 2, 64); g.fillStyle = `rgba(255,220,160,${Math.random() * .15})`; g.fillRect(i + 2, 0, 14, 64); for (let k = 0; k < 6; k++) { g.fillStyle = 'rgba(60,30,10,.2)'; g.fillRect(i + 3 + Math.random() * 10, Math.random() * 64, 6, 1); } } }, true);
  pt.repeat.set(6, 1);
  const deck = new THREE.Mesh(new THREE.BoxGeometry(38, 0.3, 8), stdMat({ map: pt })); deck.position.set(307, -0.1, 150); deck.receiveShadow = true; deck.castShadow = true; scene.add(deck);
  for (let x = 290; x <= 324; x += 4) for (const z of [146.3, 153.7]) { pB.cyl(x, -1, z, 0.16, 0.18, 2.6, 8, 0x5a3a1a); pB.box(x, 0.6, z, 0.12, 1.2, 0.12, 0x6a4520); }
  pB.box(307, 1.15, 146.15, 36, 0.08, 0.1, 0x6a4520); pB.box(307, 1.15, 153.85, 36, 0.08, 0.1, 0x6a4520); pB.box(307, 0.7, 146.15, 36, 0.06, 0.06, 0x6a4520); pB.box(307, 0.7, 153.85, 36, 0.06, 0.06, 0x6a4520);
  cgFill(288, 145.8, 326, 146.4, 1, 1.2); cgFill(288, 153.6, 326, 154.2, 1, 1.2);
  addSign('🎣 РЫБАЛКА', '#ffd84f', 290, 3, 145.6, Math.PI, 5, 1.25); pB.cyl(290, 1.5, 145.8, 0.08, 0.08, 3, 6, 0x5a3a1a);
  for (let i = 0; i < 10; i++) { const z = 15 + i * 30 + R(-4, 4); if (Math.abs(z - 150) < 10) continue; tree(281 + R(-2, 3), z, R(0.9, 1.2), true); }
  for (let i = 0; i < 7; i++) { const x = R(279, 286), z = R(165, 300); pB.cyl(x, 1.3, z, 0.04, 0.04, 2.6, 4, 0xdddddd); const g = new THREE.ConeGeometry(1.6, 0.6, 10); g.translate(x, 2.7, z); pB.add(g, pick([0xff4040, 0x40a0ff, 0xffd040])); pB.box(x + 1.2, 0.05, z, 1.8, 0.05, 0.9, pick([0xff8080, 0x80c0ff])); addPole(x, z, 0.1); }
  for (const [rad, hgt, sd, tint] of [[430, 46, 3, 0x9aa88a], [620, 105, 9, 0x8a9a90], [860, 190, 17, 0x8494a0]]) {
    const n = 150, m = 7, P = [], C0 = new THREE.Color(tint), nz = (x, o) => { const i = Math.floor(x), f = x - i, u = f * f * (3 - 2 * f); return lerp(ih(i, sd, o), ih(i + 1, sd, o), u); }; const g = new THREE.PlaneGeometry(1, 1, n, m), q = g.attributes.position;
    for (let j = 0; j <= m; j++) for (let i = 0; i <= n; i++) { const an = lerp(Math.PI * .46, Math.PI * 1.54, i / n), k = 1 - j / m, h = hgt * (.25 + .5 * nz(i * .09, 1) + .33 * nz(i * .27, 2) + .16 * nz(i * .8, 3)) * Math.pow(k, .8 + .5 * nz(i * .3 + j, 5)), rr = rad + (k - 1) * hgt * 1.9 + (nz(i * .5 + j * 7.3, 6) - .5) * hgt * .35; q.setXYZ(j * (n + 1) + i, WX / 2 - 60 + Math.cos(an) * rr, h * Math.min(1, (i / n) * 14, (1 - i / n) * 14) - 2, WZ / 2 + Math.sin(an) * rr); }
    g.index.array.reverse(); g.computeVertexNormals(); const hm = new THREE.Mesh(g, stdMat({ color: C0, roughness: 1, side: THREE.DoubleSide }, { layer: M_GRASS, gain: 1.1 })); hm.matrixAutoUpdate = false; scene.add(hm);
  }
  busStop(118, 117.6, 0);
  POIS.push({ x: 300, z: 150, icon: '🎣', name: 'Пирс', col: '#c9a060' });
}
// ---------------- finalize batches ----------------
finishShells();
pB.mesh(vcMat, { cast: true, receive: true });
metalB.mesh(vcPhong, { cast: true });
const hdrBasic = k => { const m = new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false }); m.color.setScalar(k); return m; };
const bulbMat = hdrBasic(3); bulbB.mesh(bulbMat, { receive: false });
const glowMat = hdrBasic(1.5); glowB.mesh(glowMat, { receive: false });
const poolMat = new THREE.MeshBasicMaterial({ map: dotTex, vertexColors: true, transparent: true, opacity: 0, blending: THREE.AdditiveBlending, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4 });
const poolMesh = poolB.mesh(poolMat, { receive: false }); poolMesh.renderOrder = 1;
// foliage: alpha-tested cards with wind and light shining through
const leafTex = canvasTex(256, 256, g => { for (let i = 0; i < 95; i++) { const a = Math.random() * 6.28, r = Math.pow(Math.random(), .6) * 104, x = 128 + Math.cos(a) * r, y = 128 + Math.sin(a) * r, s = 9 + Math.random() * 11, v = 150 + Math.random() * 105 | 0; g.save(); g.translate(x, y); g.rotate(a + (Math.random() - .5) * 2); g.fillStyle = `rgb(${v * .86 | 0},${v * .94 | 0},${v * .62 | 0})`; g.beginPath(); g.moveTo(-s, 0); g.quadraticCurveTo(-s * .1, -s * .62, s, 0); g.quadraticCurveTo(-s * .1, s * .62, -s, 0); g.fill(); g.strokeStyle = 'rgba(40,60,20,.4)'; g.lineWidth = .8; g.beginPath(); g.moveTo(-s, 0); g.lineTo(s, 0); g.stroke(); g.restore(); } });
const frondTex = canvasTex(256, 128, g => { g.strokeStyle = '#c8c890'; g.lineWidth = 4; g.beginPath(); g.moveTo(0, 64); g.lineTo(250, 64); g.stroke(); for (let x = 6; x < 250; x += 4) for (const s of [-1, 1]) { const L = 58 * Math.sin(Math.min(1, x / 60) * 1.57) * (1 - Math.pow(x / 262, 4)), v = 170 + Math.random() * 80 | 0; g.strokeStyle = `rgb(${v * .9 | 0},${v},${v * .6 | 0})`; g.lineWidth = 3.2; g.beginPath(); g.moveTo(x, 64); g.quadraticCurveTo(x + 14, 64 + s * L * .5, x + 22, 64 + s * L); g.stroke(); } });
const WIND = 'attribute float wnd; '; const WINDM = '{ float w_=wnd*(.6+.4*sin(uTime*.7+position.x*.05)); transformed+=vec3(sin(uTime*1.9+position.x*.7+position.z*.4),sin(uTime*2.7+position.z)*.4,cos(uTime*1.6+position.z*.8))*.055*w_; }';
function foliage(L, tex) {
  if (!L.p.length) return; const g = new THREE.BufferGeometry(); for (const [k, a, n] of [['position', L.p, 3], ['normal', L.n, 3], ['uv', L.u, 2], ['color', L.c, 3], ['wnd', L.w, 1]]) g.setAttribute(k, new THREE.Float32BufferAttribute(a, n));
  const m = patchStd(new THREE.MeshStandardMaterial({ map: tex, vertexColors: true, alphaTest: .42, side: THREE.DoubleSide, roughness: .72 }), { id: 'leaf', detail: false, vpars: WIND, vmain: WINDM, fpars: 'uniform vec3 uAmb;', body: `{ vec3 V=normalize(vWP-cameraPosition); vec3 sn=normalize(vON); normal=normalize((viewMatrix*vec4(sn,0.)).xyz); float th=pow(max(0.,dot(V,uSun)),3.); float back=max(0.,-dot(sn,uSun))*.5+.12; totalEmissiveRadiance+=diffuseColor.rgb*vec3(1.1,1.25,.5)*uAmb*(th*.75+back*.35)*g_far*step(.05,uSun.y); g_rough=.62; }` });
  const o = new THREE.Mesh(g, m); o.castShadow = o.receiveShadow = true; o.customDepthMaterial = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, map: tex, alphaTest: .42, side: THREE.DoubleSide }); o.matrixAutoUpdate = false; scene.add(o);
}
foliage(leafB, leafTex); foliage(frondB, frondTex);
// grass tufts in the parks
if (QUAL >= 1) {
  const bl = []; for (let i = 0; i < 6; i++) { const a = i * 1.05, w = .014, h = .13 + .09 * ih(i, 1, 1), dx = Math.cos(a), dz = Math.sin(a), ox = (ih(i, 2, 3) - .5) * .16, oz = (ih(i, 4, 3) - .5) * .16, b = .09; bl.push([ox - dz * w, 0, oz + dx * w], [ox + dz * w, 0, oz - dx * w], [ox + dx * b, h, oz + dz * b]); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(bl.flat(), 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(bl.map(() => [0, 1, 0]).flat(), 3)); g.setAttribute('wnd', new THREE.Float32BufferAttribute(bl.map(v => v[1] * 5), 1));
  const spots = []; for (let bx = 0; bx < 5; bx++) for (let by = 0; by < 5; by++) if (blocks[bx][by].type == 'park') spots.push([bx * 60 + 18, by * 60 + 18, Math.min(bx * 60 + 54, 270), by * 60 + 54]);
  const N = [0, 5000, 16000, 30000][QUAL], im = new THREE.InstancedMesh(g, patchStd(new THREE.MeshStandardMaterial({ side: THREE.DoubleSide, roughness: .8 }), { id: 'grass', detail: false, vpars: WIND, vmain: WINDM, fpars: 'uniform vec3 uAmb;', body: `{ normal=normalize((viewMatrix*vec4(0.,1.,0.,0.)).xyz); float h=clamp(vOP.y*6.,0.,1.); diffuseColor.rgb=mix(vec3(.05,.085,.02),vec3(.22,.31,.08),h)*(.6+.8*vnoise(vWP.xz*.5)); g_ao=.45+.55*h; vec3 V=normalize(vWP-cameraPosition); totalEmissiveRadiance+=diffuseColor.rgb*uAmb*h*pow(max(0.,dot(V,uSun)),2.)*g_far; }` }), N);
  let c = 0; for (let i = 0; i < N; i++) { const s = spots[i % spots.length], x = R(s[0], s[2]), z = R(s[1], s[3]), cx = Math.floor(x / 60) * 60 + 36, cz = Math.floor(z / 60) * 60 + 36; if (Math.abs(x - cx) < 1.25 || Math.abs(z - cz) < 1.25 || Math.abs(d2(x, z, cx, cz) - 9.6) < 1.3 || d2(x, z, cx, cz) < 4.6) continue; const k = R(.7, 1.6); im.setMatrixAt(c++, new THREE.Matrix4().compose(new THREE.Vector3(x, 0, z), new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), R(0, 6.28)), new THREE.Vector3(k, k * R(.8, 1.3), k))); }
  im.count = c; im.receiveShadow = true; im.frustumCulled = false; scene.add(im);
}
for (let z = 0; z < WZ; z++) for (let x = 0; x < WX; x++) { const h = hg(x + .5, z + .5), c = cg(x + .5, z + .5); if (c == 1 && h >= 4 && h < 60) roofData[z * WX + x] = h; }
roofFill(CLUB.x0, CLUB.z0, CLUB.x1, CLUB.z1, 9); for (const k in SHOPS) roofFill(SHOPS[k].x0, SHOPS[k].z0, SHOPS[k].x1, SHOPS[k].z1, 4.7);
RNG = Math.random;
const TLM = {}; for (const k in TL) TLM[k] = TL[k].mesh(new THREE.MeshBasicMaterial({ color: 0x222222, toneMapped: false }));
// traffic light phase: 0 EW green, 1 EW yellow, 2 NS green, 3 NS yellow
function lightPhase(t) { const c = t % 26; return c < 11 ? 0 : c < 13 ? 1 : c < 24 ? 2 : 3; }
function axisGo(axis, t) { const p = lightPhase(t); return axis == 'ew' ? p == 0 : p == 2; }
function updateTrafficLights(t) {
  const p = lightPhase(t), on = (k, c, v) => TLM[k].material.color.setHex(v ? c : 0x1a1a1a);
  on('ewg', 0x30ff60, p == 0); on('ewy', 0xffc020, p == 1); on('ewr', 0xff2020, p >= 2);
  on('nsg', 0x30ff60, p == 2); on('nsy', 0xffc020, p == 3); on('nsr', 0xff2020, p < 2);
}
