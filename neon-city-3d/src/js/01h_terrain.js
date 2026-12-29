// ============================================================
// LAND AROUND THE CITY: eroded height map, regions, colliders, bridges, terrain chunks with LOD
// ============================================================
const SEA_Y = -0.6, TN = TERR.N, TC = TERR.CELL, TX0 = TERR.X0, TZ0 = TERR.Z0, TSIZE = (TN - 1) * TC;
const terrA = (() => {
  const s = atob(TERR.D), F = [], q = new Int32Array(TN * TN), a = new Float32Array(TN * TN);
  for (let e = -128; e < 128; e++) F.push(e + Math.round((e / 16) ** 3));
  for (let j = 0, k = 0; j < TN; j++) for (let i = 0; i < TN; i++, k++) { const l = i ? q[k - 1] : 0, t = j ? q[k - TN] : 0, c = i && j ? q[k - TN - 1] : 0; q[k] = (i && j ? l + t - c : i ? l : t) + F[s.charCodeAt(k)]; a[k] = q[k] * TERR.STEP; }
  return a;
})();
// exact height of the drawn triangles
function terrH(x, z) {
  let u = clamp((x - TX0) / TC, 0, TN - 1.001), v = clamp((z - TZ0) / TC, 0, TN - 1.001); const i = u | 0, j = v | 0, k = j * TN + i; u -= i; v -= j;
  const a = terrA[k], b = terrA[k + 1], c = terrA[k + TN], d = terrA[k + TN + 1]; return u + v < 1 ? a + (b - a) * u + (c - a) * v : d + (c - d) * (1 - u) + (b - d) * (1 - v);
}
function terrSlope(x, z) { return Math.hypot(terrH(x + 5, z) - terrH(x - 5, z), terrH(x, z + 5) - terrH(x, z - 5)) / 10; }
// ---- bridges: the deck height is a function of x ----
const BRIDGES = [{ x0: 276, x1: 778, z: 246, hw: 5.6, y0: .02, y1: 1.46, h: 10.5 }, { x0: 968, x1: 1092, z: 246, hw: 5.6, y0: 1.46, y1: 1.46, h: 8 }];
const bridgeAt = (x, z) => { for (const b of BRIDGES) if (x > b.x0 && x < b.x1 && Math.abs(z - b.z) < b.hw) return b; return null; };
const deckH = (b, x) => { const u = (x - b.x0) / (b.x1 - b.x0), e = Math.min(1, Math.min(u, 1 - u) * (b.x1 - b.x0) / Math.min(150, (b.x1 - b.x0) * .46)); return lerp(b.y0, b.y1, u) + b.h * e * e * (3 - 2 * e); };
// ---- colliders of the outer world (towers, hangars, houses): 32 m hash ----
const OBS = new Map(), OBS_LIST = [];
function addObs(o) { if (o.r) { o.x0 = o.x - o.r; o.x1 = o.x + o.r; o.z0 = o.z - o.r; o.z1 = o.z + o.r; } o.y0 = o.y0 ?? -50; OBS_LIST.push(o); for (let i = Math.floor(o.x0 / 32); i <= Math.floor(o.x1 / 32); i++) for (let j = Math.floor(o.z0 / 32); j <= Math.floor(o.z1 / 32); j++) { const k = i * 4096 + j; if (!OBS.has(k)) OBS.set(k, []); OBS.get(k).push(o); } return o; }
function obsAt(x, z, y) { const l = OBS.get(Math.floor(x / 32) * 4096 + Math.floor(z / 32)); if (l) for (const o of l) { if (y !== undefined && (y < o.y0 || y > o.h || o.S && o.S.holes && o.S.holes.length && inHole(o.S, x, y, z))) continue; if (o.r ? (x - o.x) ** 2 + (z - o.z) ** 2 < o.r * o.r : x > o.x0 && x < o.x1 && z > o.z0 && z < o.z1) return o; } return null; }
const inGrid = (x, z) => x >= 0 && z >= 0 && x < WX && z < WZ;
let swimOK = false; // only the player can swim
function outCode(x, z) { if (Math.abs(x - TX0 - TSIZE / 2) > TSIZE / 2 - 40 || Math.abs(z - TZ0 - TSIZE / 2) > TSIZE / 2 - 40) return 1; const o = obsAt(x, z); if (o && o.y0 < 6) return 1; if (outBld(x, z)) return 4; if (bridgeAt(x, z)) return 0; return terrH(x, z) < SEA_Y - .55 ? 2 : 0; }
function outTop(x, z) { const o = obsAt(x, z); return o ? o.h : 999; }
const outGround = (x, z) => { const b = bridgeAt(x, z); return b ? deckH(b, x) : terrH(x, z); };
// ---- height texture for the shaders ----
const terrTex = (() => { const h = new Uint16Array(TN * TN); for (let i = 0; i < h.length; i++) h[i] = THREE.DataUtils.toHalfFloat(terrA[i]); const t = new THREE.DataTexture(h, TN, TN, THREE.RedFormat, THREE.HalfFloatType); t.minFilter = t.magFilter = THREE.LinearFilter; t.needsUpdate = true; return t; })();
const TERR_U = { uTerr: { value: terrTex } };
const TERR_GLSL = `uniform sampler2D uTerr; const vec3 TO=vec3(${TX0}.,${TZ0}.,${TSIZE}.); float terrT(vec2 p){ return texture2D(uTerr,((p-TO.xy)/${TC}.+.5)/${TN}.).r; }`;
// ---------------- the land itself ----------------
const RUNWAY = { x0: -640, x1: 235, z: 440, hw: 20 }, APRON = { x0: 40, z0: 340, x1: 235, z1: 412 };
// what grows at a place: x cover, y tall red grass, z golden grass, w flowers
const FLORA_T = `vec4 floraT(vec2 p){ float a=vnoise(p*.0135+7.),b=vnoise(p*.041+3.),c=vnoise(p*.13+11.); float r=smoothstep(.60,.70,a*.66+b*.34+(c-.5)*.12); float g=smoothstep(.53,.70,vnoise(p*.0085+21.)*.7+b*.3+(c-.5)*.2)*(1.-r); float w=smoothstep(.56,.72,vnoise(p*.027+51.)*.7+c*.3)*(1.-r); return vec4(.72+.28*smoothstep(.25,.6,b)+r*.2,r,g,w); }`;
const TERRAIN_BODY = `{ vec2 p=vWP.xz; float D=distance(vWP,cameraPosition); float e=${TC}.; float hx=terrT(p+vec2(e,0.))-terrT(p-vec2(e,0.)),hz=terrT(p+vec2(0.,e))-terrT(p-vec2(0.,e)); vec3 N=normalize(vec3(-hx,2.*e,-hz)); float h=vWP.y;
 float pw=max(length(dFdx(p)),length(dFdy(p))); float big=fbmF(p*.011,pw*.011),mid=fbmF(p*.07,pw*.07),fine=fbmF(p*.6,pw*.6); vec3 rk=vWP*vec3(1.,1.,1.); float strat=fbmF(vec2(h*.09+mid*2.,big*3.),max(fwidth(h)*.09,pw*.05));
 // rock relief finer than the height map
 if(N.y<.93){ float rw=pw*.045; float r1=fbmF(p*.045+h*.03,rw),r2=fbmF((p+vec2(4.,0.))*.045+h*.03,rw),r3=fbmF((p+vec2(0.,4.))*.045+h*.03,rw); N=normalize(N+vec3(r1-r2,0.,r1-r3)*3.2*smoothstep(.97,.8,N.y)); }
 float sl=1.-N.y; vec3 an=abs(N); vec3 tw=pow(an,vec3(4.)); tw/=tw.x+tw.y+tw.z;
 #define TS(l,s) texture(uTA,vec3(p/s,l))
 vec4 g1=TS(6.,2.3),g2=texture(uTA,vec3(p.yx/13.+.3,6.)); vec3 grass=mix(g1.rgb*g1.rgb,g2.rgb*g2.rgb,.35+.5*smoothstep(20.,160.,D))*(.55+.95*big)*vec3(.92,.98,1.02); grass=mix(grass,grass*vec3(1.22,1.06,.66),smoothstep(.5,.72,mid)*.55);
 { vec4 fl=floraT(p); float gl=dot(grass,vec3(.3,.6,.1)); float fk=1.-smoothstep(330.,370.,h); grass=mix(grass,grass*vec3(.80,.92,.62),.55*fk); grass=mix(grass,gl*vec3(2.0,1.42,.46),fl.z*.75*fk); grass=mix(grass,gl*vec3(1.75,.40,.20),fl.y*.80*fk*smoothstep(.72,.90,N.y)*smoothstep(260.,120.,h)*smoothstep(3.,8.,h+step(p.x,262.)*8.)); }
 vec4 so=TS(15.,3.1); vec3 forest=vec3(.018,.036,.016)*(.6+1.1*mid); grass=mix(grass,forest,smoothstep(.46,.6,fbm2(p*.0062+3.))*smoothstep(2.5,14.,h)*smoothstep(330.,220.,h)*.8);
 vec4 rA=texture(uTA,vec3(vWP.zy/7.,10.)),rB=texture(uTA,vec3(vWP.xy/7.,10.)),rC=texture(uTA,vec3(p/7.,10.)); vec4 rr=rA*tw.x+rB*tw.z+rC*tw.y; rr.rgb=mix(vec3(dot(rr.rgb,vec3(.34))),rr.rgb,.15); vec3 rock=rr.rgb*rr.rgb*mix(vec3(.40,.41,.42),vec3(.25,.265,.29),strat)*(.75+.7*strat); { float wr=smoothstep(.36,.66,vnoise(p*.0011+4.)*.75+big*.25); rock*=mix(vec3(1.),mix(vec3(1.62,1.02,.66),vec3(1.30,.92,.70),strat),wr*.85*smoothstep(520.,260.,h)); }
 vec3 moss=vec3(.058,.092,.030)*(.6+.9*fine); rock=mix(rock,moss,smoothstep(.68,.28,sl+mid*.25)*smoothstep(420.,160.,h)*.85);
 vec3 c=mix(grass,rock,smoothstep(.16,.34,sl+(mid-.5)*.18)); float ro=.94;
 vec4 sa=TS(7.,2.4); float beach=smoothstep(3.2,1.1,h+(mid-.5)*2.)*step(-30.,h)*smoothstep(.3,.15,sl)*smoothstep(268.,300.,p.x); c=mix(c,sa.rgb*sa.rgb*(.8+.4*big),beach); float wet=smoothstep(.5,-.5,h)*step(280.,p.x); c*=1.-.5*wet; ro=mix(ro,.3,wet);
 float snow=smoothstep(330.,430.,h+(mid-.5)*150.+(big-.5)*120.)*smoothstep(.52,.32,sl); vec3 sn=vec3(.80,.86,.95)*(.88+.2*fine); c=mix(c,sn,snow); ro=mix(ro,.62,snow);
 // airfield, roads and the harbour district are painted into the ground
 float px=max(length(dFdx(p)),length(dFdy(p))); float pave=0.; vec3 pc=vec3(0.); float pr=.85; float ln=0.; vec4 as=TS(1.,2.); vec4 co=TS(3.,3.);
 #define BOX(a,b) (min(min(p.x-(a).x,(b).x-p.x),min(p.y-(a).y,(b).y-p.y)))
 #define AA(d) smoothstep(-px,px,d)
 float rw=BOX(vec2(-640.,420.),vec2(235.,460.)),ap=BOX(vec2(40.,340.),vec2(235.,412.)),tx=max(BOX(vec2(60.,405.),vec2(84.,425.)),BOX(vec2(196.,405.),vec2(220.,425.))),rd=max(BOX(vec2(120.,311.),vec2(132.,345.)),max(BOX(vec2(0.,311.),vec2(12.,424.)),BOX(vec2(20.,311.),vec2(56.,331.))));
 if(p.x<262.&&p.y>300.&&p.y<480.){ float a=AA(max(max(rw,tx),rd)); pave=a; pc=as.rgb*as.rgb*(.55+.8*big); if(rw>0.){ float tr=exp(-pow(abs(p.y-440.)/5.,2.))*smoothstep(-640.,-480.,p.x)*.4; pc*=1.-tr; float w=max(.12,px); ln=max(ln,smoothstep(w,0.,abs(abs(p.y-440.)-18.6)-.25)); ln=max(ln,smoothstep(w,0.,abs(p.y-440.)-.35)*step(fract(p.x/40.),.6)); float th=max(step(abs(p.x+626.),8.),step(abs(p.x-221.),8.)); ln=max(ln,th*step(.35,fract((p.y-440.)/3.6))*step(abs(p.y-440.),17.)); ln=max(ln,step(abs(abs(p.x+202.)-300.),22.)*step(abs(abs(p.y-440.)-6.),1.5)); }
  if(rd>0.&&p.y<340.) ln=max(ln,smoothstep(.12+px,.0,abs(p.x-126.)-.06)*step(fract(p.y/6.),.5));
  float cp=AA(ap)*(1.-AA(max(rw,tx))); vec2 sb=abs(fract(p/6.)-.5)*6.; float jt=smoothstep(.05+px,0.,3.-max(sb.x,sb.y)); vec3 cc=co.rgb*co.rgb*(.42+.35*big)*(1.-.45*jt)*(.92+.16*h21(floor(p/6.))); cc*=1.-.35*smoothstep(.62,.75,fbm2(p*.2+5.)); pc=mix(pc,cc,cp); pave=max(pave,AA(ap)); if(cp>.5){ float yl=smoothstep(.12+px,0.,abs(p.y-376.)-.08); yl=max(yl,smoothstep(.12+px,0.,abs(length(p-vec2(140.,376.))-9.)-.08)); pc=mix(pc,vec3(.62,.42,.04),yl*.8); } }
 else if(p.x>760.&&p.x<1300.&&p.y>50.&&p.y<632.&&h>.6){ vec4 pv=TS(2.,2.4); pave=1.; pc=pv.rgb*pv.rgb*(.7+.4*big); 
  float r=max(max(BOX(vec2(772.,240.),vec2(978.,252.)),BOX(vec2(1082.,240.),vec2(1288.,252.))),max(BOX(vec2(874.,72.),vec2(886.,612.)),BOX(vec2(1174.,72.),vec2(1186.,612.)))); r=max(r,max(BOX(vec2(800.,400.),vec2(966.,412.)),BOX(vec2(1094.,400.),vec2(1270.,412.)))); r=max(r,max(BOX(vec2(800.,100.),vec2(966.,112.)),BOX(vec2(1094.,100.),vec2(1270.,112.)))); float ra=AA(r); pc=mix(pc,as.rgb*as.rgb*(.6+.7*big),ra); float kerb=smoothstep(.35+px,.1,abs(r)); pc=mix(pc,vec3(.42),kerb*.8);
  if(r>.5){ bool vv=abs(p.x-880.)<6.||abs(p.x-1180.)<6.; float q=vv?p.x-(p.x<1000.?880.:1180.):min(min(abs(p.y-246.),abs(p.y-406.)),abs(p.y-106.)); float al=vv?p.y:p.x; ln=smoothstep(.1+px,0.,abs(q)-.06)*step(fract(al/6.),.5); }
  float gr=max(BOX(vec2(900.,120.),vec2(960.,232.)),BOX(vec2(1100.,262.),vec2(1166.,392.))); gr=max(gr,BOX(vec2(1100.,424.),vec2(1166.,600.))); pc=mix(pc,grass*1.1,AA(gr)); vec2 cl=p/44.+vec2(.13,.31),ci=floor(cl); vec2 cf=abs(fract(cl)-.5)*44.; float lw=20.-length(max(cf-vec2(11.),0.))-11.; lw=min(lw,-r-7.); if(h21(ci+4.)>.36){ pc=mix(pc,grass*1.15,AA(lw)); pc=mix(pc,vec3(.36,.37,.38),smoothstep(.3+px,.05,abs(lw))*.9); } }
 if(p.x>760.&&p.x<1300.&&p.y>50.&&p.y<632.&&h>.6){ pc=mix(pc,vec3(dot(pc,vec3(.33)))*vec3(.94,.98,1.04),.6); float mm=smoothstep(.52,.76,fbm2(p*.09)*.8+vnoise(p*.6)*.42)*.7; mm=max(mm,smoothstep(.028,.0,abs(vnoise(p*.55+9.)-.5))*step(.42,vnoise(p*.11+20.))*.6); pc=mix(pc,mix(vec3(.034,.062,.013),vec3(.090,.105,.024),vnoise(p*1.7)),mm); }
 c=mix(c,pc,pave); c=mix(c,vec3(.70),ln*pave*smoothstep(.25,.5,fine+.12)*.9); ro=mix(ro,pr,pave);
 if(pave>.5){ N=vec3(0.,1.,0.); float pu=puddle(p); c*=1.-.5*pu; ro=mix(ro,.05,pu); }
 vec4 nq=pave>.5?texture(uTN,vec3(p/2.,1.)):texture(uTN,vec3(p/2.3,snow>.5?7.:6.)); vec2 nn=(nq.xy*2.-1.)*(1.-smoothstep(12.,70.,D))*(pave>.5?.6:.9);
 diffuseColor.rgb=c; g_rough=ro; g_ao=mix(.75+.25*N.y,1.,.5)*mix(nq.a,1.,smoothstep(20.,80.,D)); normal=normalize((viewMatrix*vec4(normalize(N+vec3(nn.x,0.,nn.y)*(1.-.5*snow)),0.)).xyz); g_n=vec3(0.);
#ifdef MSH
 // mountains throw shadows across the valleys
 if(uSun.y>.02&&D>30.){ float s=1.; float st=26.; vec3 q=vWP+N*6.; for(int i=0;i<MSH;i++){ q+=uSun*st; s=min(s,1.-clamp((terrT(q.xz)-q.y)/(8.+float(i)*7.),0.,1.)); st*=1.42; if(q.y>860.||s<.02) break; } g_far*=s; }
#endif
 }`;
const terrMat = (() => { const m = new THREE.MeshStandardMaterial({ roughness: 1 }); m.userData.uniforms = TERR_U; m.defines = Object.assign(m.defines || {}, QUAL >= 1 ? { MSH: QUAL >= 2 ? 14 : 9 } : {});
  return patchStd(m, { id: 'terrain', matte: true, detail: false, vpars: `uniform sampler2D uTerr;`, fpars: TERR_GLSL + FLORA_T, body: TERRAIN_BODY,
    vmain: `{ vec3 w=(modelMatrix*vec4(position,1.)).xyz; ivec2 ip=ivec2(floor((w.xz-vec2(${TX0}.,${TZ0}.))/${TC}.+.5)); transformed.y=texelFetch(uTerr,clamp(ip,ivec2(0),ivec2(${TN - 1})),0).r-position.y; }` }); })();
const TCH = 64, terrChunks = [];
{
  const lods = [1, 2, 4, 8, 16].map(st => { // one grid per level, shared by all chunks; the rim hangs down to hide cracks
    const n = TCH / st, P = [], I = []; for (let j = -1; j <= n + 1; j++) for (let i = -1; i <= n + 1; i++) { const rim = i < 0 || j < 0 || i > n || j > n; P.push(clamp(i, 0, n) * st * TC, rim ? 6 * st + 4 : 0, clamp(j, 0, n) * st * TC); }
    const w = n + 3; for (let j = 0; j < w - 1; j++) for (let i = 0; i < w - 1; i++) { const a = j * w + i; I.push(a, a + w, a + 1, a + 1, a + w, a + w + 1); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(new Float32Array(P.length).map((_, i) => i % 3 == 1 ? 1 : 0), 3)); g.setIndex(I); return g;
  });
  for (let cj = 0; cj < (TN - 1) / TCH; cj++) for (let ci = 0; ci < (TN - 1) / TCH; ci++) {
    let lo = 1e9, hi = -1e9; for (let j = 0; j <= TCH; j += 2) for (let i = 0; i <= TCH; i += 2) { const h = terrA[(cj * TCH + j) * TN + ci * TCH + i]; lo = Math.min(lo, h); hi = Math.max(hi, h); }
    if (hi < SEA_Y - 6) continue; const m = new THREE.Mesh(lods[0], terrMat); m.position.set(TX0 + ci * TCH * TC, 0, TZ0 + cj * TCH * TC); m.receiveShadow = true; m.frustumCulled = false; m.updateMatrix(); m.matrixAutoUpdate = false; scene.add(m);
    const s = TCH * TC; terrChunks.push({ m, lods, box: new THREE.Box3(new THREE.Vector3(m.position.x, lo - 30, m.position.z), new THREE.Vector3(m.position.x + s, hi + 2, m.position.z + s)) });
  }
}
const _fr = new THREE.Frustum(), _fm = new THREE.Matrix4(), farPops = []; // farPops: {m, x, z, r, d} – things of the outer world with their own draw distance
function updateTerrain() {
  _fm.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse); _fr.setFromProjectionMatrix(_fm); const k = [420, 700, 1100, 1600][QUAL];
  for (const c of terrChunks) { c.m.visible = _fr.intersectsBox(c.box); if (!c.m.visible) continue; const d = c.box.distanceToPoint(camPos); c.m.geometry = c.lods[Math.min(4, d < k * .5 ? 0 : d < k ? 1 : d < k * 2.2 ? 2 : d < k * 4.5 ? 3 : 4)]; }
  for (const f of farPops) { const d = Math.hypot(f.x - camPos.x, f.z - camPos.z) - f.r; f.m.visible = d < f.d; if (f.sh === undefined) f.sh = f.m.castShadow; f.m.castShadow = f.sh && d < 60; }
}
// names of the places outside the city grid
function regionName(x, z) { const b = bridgeAt(x, z); if (b) return x < 800 ? 'Мост «Прилив»' : 'Канальный мост'; if (x > 760 && x < 1300 && z > 50 && z < 630) return 'Сити-Бэй'; if (x > -700 && x < 265 && z >= WZ && z < 560) return 'Аэродром «Чайка»'; if (x > 1160 && x < 1290 && z > -660 && z < -400) return 'Посёлок Красный Берег'; const h = terrH(x, z); if (h < SEA_Y) return z < -380 ? 'Фьорд' : 'Залив Неон'; return h > 380 ? 'Снежные вершины' : h > 60 ? 'Горы' : 'Предгорья'; }
