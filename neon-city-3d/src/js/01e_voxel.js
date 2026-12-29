// ============================================================
// VOXEL BUILDINGS: procedural 25 cm voxel structures (walls, glass, slabs, columns, rooms, stairs, furniture),
// opened lazily chunk by chunk, floating parts detach, weakened buildings collapse into rubble
// ============================================================
const VX = 0.25, CH = 24, GF = 18, FL = 14; // voxel size, chunk (6 m), ground floor / floor height in voxels
const V_WALL = 1, V_GLASS = 2, V_SLAB = 3, V_PART = 4, V_COL = 8, V_STAIR = 9, V_ROOF = 10, V_FURN = 11, V_CORE = 19, V_GONE = 255;
// blocks of the small buildings: tinted boards, white trim, tiles, metal, concrete, planks, plaster, tinted concrete, dark, red, stone
const V_TWOOD = 24, V_TRIM = 25, V_TILE = 26, V_METAL = 27, V_CONC = 28, V_PLANK = 29, V_PLAST = 30, V_TCON = 31, V_DARK = 32, V_RED = 33, V_STONE = 34;
const blds = [], bldGrid = new Uint8Array(CWX * CWZ);
let curBld = null;
const ST_OFFICE = 0, ST_BRICK = 1, ST_CLASSIC = 2, ST_MODERN = 3, ST_TOWER = 4;
const ST_ID = { office: 0, brick: 1, classic: 2, modern: 3 };
const winRect = [[1, 3, 15, 13], [5, 3, 11, 11], [5, 2, 11, 12], [2, 4, 14, 11]]; // window in a 16 x 14 voxel cell
const ih = (a, b, c) => { let h = Math.imul(a, 374761393) ^ Math.imul(b, 668265263) ^ Math.imul(c, 1274126177); h = Math.imul(h ^ (h >>> 13), 1103515245); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
const floorsY = lv => lv ? GF + (lv - 1) * FL : 0, lvOf = y => y < GF ? 0 : 1 + Math.floor((y - GF) / FL); // voxel height of a storey and back
// every building of the game is made of blocks; by: world height of its lowest block
function newBld(o) {
  const b = Object.assign({ id: blds.length + 1, by: 0, store: {}, chunks: new Map(), meshes: new Map(), shell: new Map(), deco: [], signs: [], dirty: false, dead: false, rem: null, col: null }, o);
  b.ny = b.ny || b.roofY + 5; b.h = b.ny * VX; b.cx = (b.x0 + b.x1) / 2; b.cz = (b.z0 + b.z1) / 2;
  b.mz = Math.floor(b.nz / 2); b.corr = b.nz >= 56; b.sx = Math.floor(b.nx / 2) - 5; b.sz = Math.min(b.nz - 22, b.mz + 5); { const d = b.corr ? b.mz - 5 : 0; b.deep = d >= 42 ? [Math.round(d * .5), b.nz - 1 - Math.round((b.nz - b.mz - 5) * .5)] : null; } blds.push(b); return b;
}
function gridBld(b) { cgFill(b.x0, b.z0, b.x1, b.z1, 4, b.h); roofFill(b.x0, b.z0, b.x1, b.z1, b.roofY * VX); for (let z = Math.floor(b.z0 * CR); z < b.z1 * CR; z++) for (let x = Math.floor(b.x0 * CR); x < b.x1 * CR; x++) bldGrid[z * CWX + x] = b.id; }
function makeBld(x0, z0, x1, z1, floors, style, tint, store) {
  const b = newBld({ x0, z0, x1, z1, floors, style, tint, store: store || {}, nx: Math.round((x1 - x0) / VX), nz: Math.round((z1 - z0) / VX), roofY: GF + FL * floors, seed: Math.floor(rnd() * 9973) + 1 });
  gridBld(b); return b;
}
// buildings outside the old city: a 32 m hash instead of the grid
const outH = new Map(), outDead = [];
function hashBld(b) { b.out = true; for (let i = Math.floor(b.x0 / 32); i <= Math.floor(b.x1 / 32); i++) for (let j = Math.floor(b.z0 / 32); j <= Math.floor(b.z1 / 32); j++) { const k = i * 4096 + j; if (!outH.has(k)) outH.set(k, []); outH.get(k).push(b); } return b; }
function outBld(x, z, y) { // y undefined: only buildings that stand on the ground
  const l = outH.get(Math.floor(x / 32) * 4096 + Math.floor(z / 32)); if (l) for (const b of l) { if (b.dead || x < b.x0 || x >= b.x1 || z < b.z0 || z >= b.z1) continue; if (y === undefined ? b.float : y < b.by - .6 || y > b.by + b.h + 1.2) continue; if (b.ms && !inM(b, Math.floor((x - b.x0) / VX), Math.floor((z - b.z0) / VX), y === undefined ? 0 : clamp(lvOf(Math.floor((y - b.by) / VX)), 0, b.floors))) continue; return b; } return null;
}
const bldAt = (x, z, y) => { const X = Math.floor(x * CR), Z = Math.floor(z * CR); return (X < 0 || Z < 0 || X >= CWX || Z >= CWZ) ? outBld(x, z, y) : blds[bldGrid[Z * CWX + X] - 1] || null; };
// round and stepped towers: one outline of 1 m cells for every storey
const mskC = new Map();
function discMask(nc, r) { const k = nc * 1000 + Math.round(r * 4); let m = mskC.get(k); if (m) return m; m = new Uint8Array(nc * nc); for (let z = 0; z < nc; z++) for (let x = 0; x < nc; x++) if (Math.hypot(x + .5 - nc / 2, z + .5 - nc / 2) < r) m[x + z * nc] = 1; mskC.set(k, m); return m; }
const inM = (b, x, z, lv) => x >= 0 && z >= 0 && x < b.nx && z < b.nz && b.ms[lv][(x >> 2) + (z >> 2) * b.nc] == 1;
function towerVox(b, x, y, z) { // the skin of a tower; -1: ordinary inside
  const top = y >= b.roofY, lv = top ? b.floors : lvOf(y), ly = top ? 1 : lv ? (y - GF) % FL : y, M = b.ms[lv], nc = b.nc, i = (x >> 2) + (z >> 2) * nc, inn = M[i];
  if (!top && lv && ly == 0) { if (!inn) return b.ms[lv - 1][i] ? V_ROOF : 0; } else if (!inn) return 0;
  const ax = (x & 3) == 0 && !inM(b, x - 1, z, lv) || (x & 3) == 3 && !inM(b, x + 1, z, lv), az = (z & 3) == 0 && !inM(b, x, z - 1, lv) || (z & 3) == 3 && !inM(b, x, z + 1, lv);
  if (top) return y == b.roofY ? V_ROOF : ax || az ? V_WALL : 0; if (!ax && !az) return -1; if (ax && az) return V_WALL;
  return ((ax ? z : x) & 15) != 0 && ly >= 3 && ly < (lv ? 13 : 15) ? V_GLASS : V_WALL;
}
// original (undamaged) content of a voxel
function procVox(b, x, y, z) {
  const nx = b.nx, nz = b.nz;
  if (x < 0 || y < 0 || z < 0 || x >= nx || z >= nz || y >= b.ny) return 0;
  const ex = x == 0 || x == nx - 1, ez = z == 0 || z == nz - 1, edge = ex || ez;
  if (b.cuts) for (const c of b.cuts) if (y >= c[1] && y < c[4] && x >= c[0] && x < c[3] && z >= c[2] && z < c[5]) return 0;
  if (b.pv) return b.pv(x, y, z);
  if (b.ms) { const t = towerVox(b, x, y, z); if (t >= 0) return t; }
  else if (y >= b.roofY) return y == b.roofY ? V_ROOF : edge ? V_WALL : 0;
  const lv = y < GF ? 0 : 1 + Math.floor((y - GF) / FL), ly = lv ? (y - GF) % FL : y;
  if (edge && !b.ms) {
    if (ex && ez) return V_WALL;
    const u = ex ? z : x, c = u & 15;
    if (b.style == ST_TOWER) return c && ly >= 3 && ly < (lv ? 13 : 15) ? V_GLASS : V_WALL;
    if (!lv) { const f = ez ? (z ? 's' : 'n') : (x ? 'e' : 'w'); return (b.store[f] || b.glf) && c >= 1 && c < 15 && y >= 2 && y < 14 ? V_GLASS : V_WALL; }
    const r = winRect[b.style]; return c >= r[0] && c < r[2] && ly >= r[1] && ly < r[3] ? V_GLASS : V_WALL;
  }
  if (b.float) return ly == 0 ? V_SLAB : 0; // sky bridges are one long gallery
  // staircase shaft
  const sx = x - b.sx, sz = z - b.sz, inS = sx >= 0 && sx < 10 && sz >= 0 && sz < 20, rise = lv ? FL : GF;
  if (ly == 0) { if (lv && inS && sx < 5 && sz >= 3 && sz < GF) return 0; return V_SLAB; }
  if (inS) { if (sx < 5) { const s = sz - 0; if (s >= 1 && s <= rise) { if (ly <= s && ly > s - 3) return V_STAIR; } } return 0; }
  if (sx >= -1 && sx <= 10 && sz >= -1 && sz <= 20) { if (sz == -1 && sx > 0 && sx < 9 && ly < 10) return 0; return V_CORE; }
  if (ly < GF - 1 && sx >= -1 && sx <= 10 && sz < -1 && sz >= -7) return 0; // keep the way to the stairs clear
  // columns every 8 m
  const cx = (x + 1) & 31, cz = (z + 1) & 31; if ((cx < 2) && (cz < 2) && x > 3 && z > 3 && x < nx - 4 && z < nz - 4) return V_COL;
  if (!lv && (b.store.n || b.store.s || b.store.e || b.store.w)) { // open shop floor
    const rx = x >> 3, rz = z >> 3, q = ih(rx, rz, b.seed); const ix = x & 7, iz = z & 7;
    if (q < 0.3 && ix >= 2 && ix < 5 && iz >= 1 && ly < 8) return ly == 1 || ly == 4 || ly == 7 || ix == 3 ? V_FURN + 1 : 0;
    return ly == GF - 1 ? 0 : 0;
  }
  // rooms: corridor in the middle, partitions every 4 or 8 m
  const wide = b.style == ST_OFFICE ? 32 : 16; let part = false, door = false;
  if (b.corr && (z == b.mz - 5 || z == b.mz + 4)) { part = true; const k = x & 15; door = k >= 6 && k < 10 && ly < 9; }
  const inCorr = b.corr && z > b.mz - 5 && z < b.mz + 4;
  if (!inCorr && x % wide == 0) { part = true; const zz = z & 15; door = !b.corr && zz >= 6 && zz < 10 && ly < 9; }
  if (!b.corr && z == b.mz) { part = true; const k = x & 15; door = k >= 6 && k < 10 && ly < 9; }
  if (!inCorr && b.deep && (z == b.deep[0] || z == b.deep[1])) { part = true; const k = x & 15; door = k >= 6 && k < 10 && ly < 9; } // a second row of rooms behind the first
  if (part) return door ? 0 : V_PART + Math.floor(ih(x >> 4, lv, b.seed + (z >> 5)) * 4);
  return 0;
}
const ckey = (cx, cy, cz) => cx + cz * 32 + cy * 1024;
function getChunk(b, cx, cy, cz) {
  const k = ckey(cx, cy, cz); let c = b.chunks.get(k); if (c) return c;
  c = new Uint8Array(CH * CH * CH); let i = 0; const X = cx * CH, Y = cy * CH, Z = cz * CH;
  for (let y = 0; y < CH; y++) for (let z = 0; z < CH; z++) for (let x = 0; x < CH; x++) c[i++] = procVox(b, X + x, Y + y, Z + z);
  b.chunks.set(k, c); return c;
}
function getVox(b, x, y, z) {
  if (x < 0 || y < 0 || z < 0 || x >= b.nx || z >= b.nz || y >= b.ny) return 0;
  const c = b.chunks.get(ckey((x / CH) | 0, (y / CH) | 0, (z / CH) | 0)); return c ? c[x % CH + CH * (z % CH + CH * (y % CH))] : procVox(b, x, y, z);
}
function setVox(b, x, y, z, v) { getChunk(b, (x / CH) | 0, (y / CH) | 0, (z / CH) | 0)[x % CH + CH * (z % CH + CH * (y % CH))] = v; }
const isSolid = v => v != 0 && v != V_GONE;
// top of an undamaged building above a point, measured from its base; 0 outside its outline
function colTop(b, x, z) { if (!b.ms) return (b.roofY + 1) * VX; const X = Math.floor((x - b.x0) / VX), Z = Math.floor((z - b.z0) / VX); for (let lv = b.floors; lv >= 0; lv--) if (inM(b, X, Z, lv)) return (lv == b.floors ? b.roofY + 1 : floorsY(lv + 1) + 1) * VX; return 0; }
function voxSolid(x, y, z) { const b = bldAt(x, z, y); if (!b || b.dead) return false; y -= b.by; if (b.col) return y < b.col.yc - b.col.off && y > .3; if (!b.dirty) return y < (b.ms ? colTop(b, x, z) : b.h) && y > -.3; return isSolid(getVox(b, Math.floor((x - b.x0) / VX), Math.floor(y / VX), Math.floor((z - b.z0) / VX))); }
function voxFloor(x, z, y) { // null: the plain ground
  const b = bldAt(x, z, y), none = b && b.out ? null : 0; if (!b || b.dead || b.col) return b && b.col ? none : null; y -= b.by; if (!b.dirty) { const t = colTop(b, x, z); return y > t - 1.2 && t ? b.by + t : none; }
  const vx = Math.floor((x - b.x0) / VX), vz = Math.floor((z - b.z0) / VX);
  for (let vy = Math.min(b.ny - 1, Math.floor(y / VX)); vy >= 0; vy--) if (isSolid(getVox(b, vx, vy, vz))) return b.by + (vy + 1) * VX;
  return none;
}
// ---------------- the building material: facades with parallax windows and interior mapping + plain voxel surfaces ----------------
const FACADE_BODY = `
{ float kind=floor(vFA.x+.5); vec3 tint=vColor.rgb; float lay; vec3 baseC;
 vec3 an=abs(oN); vec2 uv; vec3 T,B; if(an.y>=an.x&&an.y>=an.z){ uv=vOP.xz; T=vec3(1,0,0);B=vec3(0,0,1);} else if(an.x>an.z){ uv=vec2(vOP.z,vOP.y); T=vec3(0,0,1);B=vec3(0,1,0);} else { uv=vOP.xy; T=vec3(1,0,0);B=vec3(0,1,0);}
 float mac=vnoise(vOP.xz*.31+vOP.y*.43)*.3+.85;
 if(kind>=20.){ lay=kind-20.; vec4 a=texture(uTA,vec3(uv/MS[int(lay)],lay)),q=texture(uTN,vec3(uv/MS[int(lay)],lay)); diffuseColor.rgb=tint*a.rgb*a.rgb*mac*1.25; g_n=(T*(q.x*2.-1.)+B*(q.y*2.-1.)); g_rough=q.z; g_ao=q.a; }
 else if(kind==5.){ vec2 fw=max(fwidth(vOP.xy+vOP.zz),vec2(.002)); float sd=vFA.y; vec3 V=normalize(vWP-cameraPosition); float fr=pow(1.-abs(dot(V,oN)),4.); vec2 g=abs(fract(uv/vec2(1.,1.25)+.5)-.5)*vec2(1.,1.25); float mu=smoothstep(.045,.03,min(g.x,g.y)); float n=vnoise(uv*1.1+sd); float on=step(.42,h11(sd+3.)); vec3 wl=mix(vec3(1.,.66,.34),vec3(1.,.84,.62),h11(sd+9.)); float cur=smoothstep(.35,.6,vnoise(vec2(uv.x*1.3+sd,2.))); vec3 room=mix(vec3(.10,.085,.07),vec3(.42,.38,.33)*(.7+.3*sin(uv.x*40.)),cur*.7); diffuseColor.rgb=mix(vec3(.05,.06,.065),vec3(.78,.76,.70),mu); g_rough=mix(.05,.6,mu); g_metal=0.; totalEmissiveRadiance+=room*(1.-mu)*(uAmb*.55+wl*on*(.05+1.5*uNight)*(.6+.7*n))*(1.-.7*fr); }
 else { bool tw=kind==4.; float seed=floor(vFA.y+.5),nf=floor(vFA.z+.5); float H=vFuv.y,L=vFuv.x; float gf=step(H,4.5); bool store=gf>.5&&vFA.w>.5; float fl=gf>.5?0.:1.+floor((H-4.5)/3.5); float ly=gf>.5?H:mod(H-4.5,3.5); float topY=4.5+nf*3.5; float cell=floor(L/4.); float cx=L-cell*4.; bool par=H>topY;
  vec4 w= store?vec4(.25,.5,3.75,3.5): kind<.5?vec4(.25,.75,3.75,3.25): kind<1.5?vec4(1.25,.75,2.75,2.75): kind<2.5?vec4(1.25,.5,2.75,3.):vec4(.5,1.,3.5,2.75);
  if(tw) w=vec4(.25,.75,4.,gf>.5?3.75:3.25); if(par||(gf>.5&&!store&&!tw)) w=vec4(9.); if(tw) kind=0.;
  lay= store? 14. : kind<.5?9.: kind<1.5?4.: kind<2.5?5.:3.; if(gf>.5&&!store&&kind<1.5) lay=3.;
  vec2 duv=vFuv/MS[int(lay)]; vec4 a=texture(uTA,vec3(duv,lay)),q=texture(uTN,vec3(duv,lay)); vec3 wc=a.rgb*a.rgb*mac; vec2 nn=q.xy*2.-1.; float rg=q.z,ao=q.a,met=0.;
  vec2 fw=max(fwidth(vFuv),vec2(.002)); vec2 pc=vec2(cx,ly); 
  #define BOX(r_) box4(r_,pc,fw)
  #define EDGE(e_,t_) smoothstep(t_+fw.x,t_-fw.x,abs(e_))
  float far=smoothstep(60.,140.,distance(vWP,cameraPosition));
  if(store){ wc=vec3(.09,.09,.10)*(.7+.6*a.r); rg=.28; if(ly>3.62){ vec3 sc=.35+.5*cos(6.28*(h11(seed+1.)+vec3(0.,.33,.67))); wc=mix(vec3(.05),sc*.35,step(.45,h11(seed+3.))); rg=.4; } nn*=.2; }
  else if(kind<.5){ vec3 al=tint*vec3(.62,.66,.70); wc=mix(al,wc*al*1.4,.35); met=tw?.35:.85; rg=.34; float sp=step(ly,.72)+step(3.28,ly); if(!par) { float pn=EDGE(cx-2.,.02)+EDGE(cx,.02)+EDGE(cx-4.,.02); wc*=1.-.6*min(1.,pn); } }
  else if(kind<1.5){ wc*=tint*1.35; vec4 li=vec4(w.x-.2,w.w,w.z+.2,w.w+.25),si=vec4(w.x-.13,w.y-.14,w.z+.13,w.y); float s=max(BOX(li),BOX(si)); wc=mix(wc,vec3(.50,.48,.44)*(.7+.4*a.r),s); nn*=1.-s; float under=smoothstep(.55,.0,w.y-.14-ly)*step(ly,w.y-.14)*smoothstep(w.x-.2,w.x,cx)*smoothstep(w.z+.2,w.z,cx); ao*=1.-under*.45; if(gf>.5) wc*=.85; }
  else if(kind<2.5){ wc*=tint; float tr=BOX((w+vec4(-.18,-.1,.18,.2)))-BOX(w); wc=mix(wc,tint*vec3(.80,.78,.73),clamp(tr,0.,1.)*.85); nn=mix(nn,vec2(0.),clamp(tr,0.,1.)); float bnd=EDGE(ly-3.36,.11)*(1.-gf); wc=mix(wc,tint*.80,bnd); nn.y+=bnd*(ly-3.36)*6.; ao*=1.-.5*smoothstep(.0,.35,ly-2.9)*step(ly,3.25); if(gf>.5){ float r=abs(fract(ly/.5)-.5)*2.; float jt=smoothstep(.93,.99,r); wc*=1.-.5*jt; nn.y+=jt*(fract(ly/.5)>.5?-.6:.6); } }
  else { wc*=tint*1.15; float j=max(EDGE(cx,.02),max(EDGE(cx-4.,.02),EDGE(ly-3.48,.02))); wc*=1.-.55*j; float fin=BOX(vec4(.12,.0,.34,3.5)); wc=mix(wc,wc*.55,fin*.0); }
  // weather streaks and dirt
  float str=fbm2(vec2(L*2.3,H*.16)+seed); wc*=mix(1.,.62+.5*str,.75*(kind<.5?.35:1.)); wc*=mix(.62,1.,smoothstep(0.,1.6,H)); if(par) wc*=.85;
  { float mo=smoothstep(.46,.72,fbm2(vec2(L*.35,H*.22)+seed*.3)*.9+.32*smoothstep(3.2,0.,H)+.10*smoothstep(.35,.0,ly)); wc=mix(wc,vec3(.055,.085,.022)*(.5+a.g),mo*(kind<.5?.45:.72)); rg=mix(rg,.9,mo*.6); met*=1.-mo; }
  float cov=BOX(w); vec3 E=vec3(0.);
  if(cov>.001){ vec3 V=normalize(vWP-cameraPosition); vec3 d=vec3(dot(V,T),V.y,max(.02,dot(V,-oN))); float dp=store?.24:kind<.5?.05:.17; vec2 p=pc+d.xy/d.z*dp*(1.-far); vec2 ov=max(w.xy-p,p-w.zw); float out_=max(ov.x,ov.y);
   vec2 id=vec2(cell+seed*7.,fl+seed*3.); float r1=h21(id),r2=h21(id+17.),r3=h21(id+41.),r4=h21(id+93.);
   if(out_>0.){ wc=mix(wc,(kind<.5?vec3(.25):tint*.42)*(.8+.3*a.r),cov); rg=mix(rg,.8,cov); met*=1.-cov; ao*=mix(1.,.6,cov); nn*=1.-cov; }
   else { vec2 e=min(p-w.xy,w.zw-p); float fr=min(e.x,e.y); float mw=(w.x+w.z)*.5; float mul=tw?min(abs(fract(p.x+.5)-.5)-.02,abs(p.y-2.75)-.02):kind<.5?abs(p.x-2.)-.03: store? min(abs(p.x-2.)-.025,abs(p.y-2.9)-.025): kind<1.5? min(abs(p.x-mw)-.03,abs(p.y-1.75)-.03): kind<2.5?min(abs(p.x-mw)-.03,abs(p.y-2.2)-.03):min(abs(p.x-1.5)-.03,abs(p.x-2.5)-.03); float fm=min(fr-(kind<.5?.04:.07),mul); float fmA=smoothstep(fw.x,-fw.x,fm);
    // interior mapping: a furnished room behind the pane
    float RD=store?7.:4.5+r3*1.5; vec3 ro=vec3(p,0.); float HR=store?4.3:3.3; vec3 tt=vec3(d.x>0.?(4.-ro.x)/d.x:-ro.x/d.x,d.y>0.?(HR-ro.y)/d.y:-(ro.y-.12)/d.y,RD/d.z); float tm=min(tt.x,min(tt.y,tt.z)); vec3 hp=ro+d*tm; vec3 wallC=mix(vec3(.72,.68,.60),.45+.35*cos(6.28*(r2+vec3(0.,.33,.67))),store?.12:kind<.5?.10:.30); vec3 ic; float amb=1.; vec2 lampP=vec2(2.,RD*.45);
    if(tm==tt.y){ if(d.y>0.){ ic=vec3(.8); vec2 lq=abs(vec2(hp.x,hp.z)-lampP); if(store||kind<.5){ vec2 g=abs(fract(vec2(hp.x*.5,hp.z*.4))-.5); ic+=step(g.x,.3)*step(g.y,.12)*5.; } else ic+=step(length(lq),.28)*7.; } else ic=kind<.5?vec3(.18,.2,.24):mix(vec3(.32,.2,.11),vec3(.5,.36,.22),step(.5,fract(hp.x*2.5+floor(hp.z*3.)*.3))); }
    else if(tm==tt.z){ ic=wallC; vec2 b=vec2(hp.x-.6-r1*1.6,hp.y); if(b.x>0.&&b.x<.95&&b.y<2.15) ic=vec3(.30,.19,.11)*(.8+.4*step(.1,min(b.x,.95-b.x))); vec2 pp=abs(vec2(hp.x-2.9,hp.y-1.75)); if(pp.x<.42&&pp.y<.3) ic=.25+.5*cos(6.28*(r4+hp.x*.3+vec3(0.,.4,.7))); }
    else ic=wallC*.85;
    // furniture layer
    float zf=1.4+r1*1.6; float tf=zf/d.z; if(tf<tm){ vec3 f=ro+d*tf; float hh=0.; vec3 fc; if(store){ float sh=step(.15,fract(f.x*.5)); hh=(1.2+.5*h11(floor(f.x*.5)+seed))*sh; vec2 sl=vec2(f.x*7.,f.y*3.2),sf=fract(sl); float it=h21(vec2(floor(sl.x/3.),floor(sl.y))+id); float ix=floor(it*32.); fc=vec3(.50,.48,.44)*(sf.y<.10?1.35:.42); if(sf.y>.10){ vec2 su=(vec2(mod(ix,8.),3.-floor(ix/8.))+vec2(clamp(sf.x,.02,.98),clamp((sf.y-.10)/.90,.01,.985)))/vec2(8.,4.); float lod=log2(max(1.,fw.x*7.*128.*1.2)); vec4 pr=textureLod(uProd,su,lod); fc=mix(fc,pr.rgb*pr.rgb/max(pr.a*pr.a,.05)*1.15,smoothstep(.15,.7,pr.a)); } else if(fract(f.x*7./3.)>.3&&fract(f.x*7./3.)<.6) fc=vec3(.85,.80,.55); } else if(kind<.5){ float k=fract(f.x*.5+r2); hh=k<.62?.78:0.; fc=vec3(.42,.36,.30); if(k>.18&&k<.38){ hh=1.22; fc=f.y>.84?vec3(.02,.03,.04):fc; } if(k>.7&&k<.8){ hh=1.15; fc=vec3(.05,.06,.08); } } else { float k=f.x-.5-r4*1.2; if(k>0.&&k<1.9){ hh=k<.22||k>1.68?.72:(f.y<.5?.5:.92); fc=.32+.26*cos(6.28*(r3+vec3(.1,.4,.65))); } else if(k>2.0&&k<2.35){ hh=1.5; fc=f.y>1.15?vec3(1.,.8,.5)*1.4:vec3(.12); if(f.y<1.15&&abs(k-2.17)>.02) hh=0.; } } if(f.y<hh){ ic=fc; tm=tf; hp=f; } }
    vec3 rel=hp-vec3(lampP.x,HR-.2,lampP.y); float ld=1./(.6+dot(rel,rel)*.28); 
    float litF=store?.86:kind<.5?.42:.46; bool lit=r1<litF; vec3 lc=store?mix(vec3(1.,.93,.82),vec3(1.,.78,.5),step(.6,r2)):kind<.5?mix(vec3(.86,.95,1.),vec3(1.,.9,.74),step(.55,r2)):mix(vec3(1.,.72,.42),vec3(1.,.86,.66),r2); if(kind>.5&&!store&&r4>.93) lc=mix(vec3(.35,.5,1.),vec3(1.,.3,.7),step(.965,r4));
    float lamp=lit?(store?mix(.55,1.7,uNight):mix(.0,1.35,uNight)):0.; vec3 day=uAmb*(1.15*exp(-hp.z*.42)); E=ic*(lc*lamp*(ld*1.6+.12)+day*.55);
    // curtains and blinds
    if(!store){ if(kind<.5){ float bl=w.w-(w.w-w.y)*r3*r3*.9; if(p.y>bl){ float s=.55+.45*step(.35,fract(p.y*16.)); vec3 bc=vec3(.62,.62,.60)*s; E=bc*(uAmb*.22+lc*lamp*.22); } } else { float cw=(w.z-w.x)*mix(.05,.42,r3); float ed=min(p.x-w.x,w.z-p.x); if(ed<cw||r2>.88){ float fold=.7+.3*sin(p.x*46.+sin(p.y*2.)); vec3 cc=mix(vec3(.75,.70,.62),.42+.25*cos(6.28*(r4+vec3(0.,.33,.67))),.6)*fold; E=cc*(uAmb*.16+lc*lamp*.34); } } }
    vec3 frC=kind<.5||store?vec3(.05,.055,.06):kind<1.5?vec3(.72,.71,.68):kind<2.5?mix(vec3(.70,.68,.62),vec3(.12,.2,.16),step(.6,h11(seed))):vec3(.10);
    float dirt=.55+.45*fbm2(vFuv*1.7+seed); vec3 F0=(tw?tint*tint*.62:vec3(.10,.115,.13))*(tw?vec3(1.):kind<.5?mix(vec3(1.),vec3(1.5,1.9,2.3),.6):vec3(1.)); float fre=pow(1.-abs(dot(V,oN)),4.);
    E*=(1.-fmA)*(1.-.75*fre); wc=mix(wc,mix(F0*dirt,frC,fmA),cov); rg=mix(rg,mix(.045+.05*dirt,.5,fmA),cov); met=mix(met,1.-fmA,cov); vec2 pane=vec2(floor((p.x-w.x)*.99),fl)+id; nn=mix(nn,(h22(pane)-.5)*.022*(1.-fmA),cov); ao=mix(ao,mix(1.,.8,fmA)*smoothstep(-.02,.28,w.w-p.y+.02),cov*(1.-.0)); 
   } }
  diffuseColor.rgb=wc; g_rough=rg; g_ao=ao; g_metal=met; g_n=T*nn.x+B*nn.y; totalEmissiveRadiance+=E*cov; } }`;
const FATTR = { vpars: 'attribute vec2 fuv; attribute vec4 fA; varying vec2 vFuv; varying vec4 vFA;', vmain: 'vFuv=fuv; vFA=fA;', fpars: 'varying vec2 vFuv; varying vec4 vFA;  float box4(vec4 r,vec2 p,vec2 f){ return smoothstep(r.x-f.x,r.x+f.x,p.x)*smoothstep(r.z+f.x,r.z-f.x,p.x)*smoothstep(r.y-f.y,r.y+f.y,p.y)*smoothstep(r.w+f.y,r.w-f.y,p.y); } uniform vec3 uAmb; uniform float uClip; uniform sampler2D uProd;', detail: false, body: FACADE_BODY, fclip: 'if(vWP.y<uClip) discard;' };
const PRODU = { value: null };
const mkBldMat = () => { const m = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.8 }); m.userData.uniforms = { uClip: { value: -99 }, uProd: PRODU }; return patchStd(m, Object.assign({ id: 'bld' }, FATTR)); };
const bldMat = mkBldMat();
// ---------------- geometry building ----------------
class QuadBuf {
  constructor() { this.p = []; this.n = []; this.u = []; this.a = []; this.c = []; this.i = []; this.nv = 0; }
  quad(v, n, uv, A, c) { // v: 4 corners CCW
    for (let k = 0; k < 4; k++) { this.p.push(v[k][0], v[k][1], v[k][2]); this.n.push(n[0], n[1], n[2]); this.u.push(uv[k][0], uv[k][1]); this.a.push(A[0], A[1], A[2], A[3]); this.c.push(c[0], c[1], c[2]); }
    const o = this.nv; this.i.push(o, o + 1, o + 2, o, o + 2, o + 3); this.nv += 4; return [this.i.length - 6, 6];
  }
  // takes over the faces of another buffer, returns its range
  join(q) { const o = this.nv, s = this.i.length; for (const k of ['p', 'n', 'u', 'a', 'c']) { const A = this[k], B = q[k]; for (let i = 0; i < B.length; i++) A.push(B[i]); } for (let i = 0; i < q.i.length; i++) this.i.push(q.i[i] + o); this.nv += q.nv; return [s, q.i.length]; }
  geo() {
    const g = new THREE.BufferGeometry(), F = (a, n) => new THREE.BufferAttribute(new Float32Array(a), n);
    g.setAttribute('position', F(this.p, 3)); g.setAttribute('normal', F(this.n, 3)); g.setAttribute('fuv', F(this.u, 2)); g.setAttribute('fA', F(this.a, 4)); g.setAttribute('color', F(this.c, 3));
    g.setIndex(new THREE.BufferAttribute(this.nv > 65535 ? new Uint32Array(this.i) : new Uint16Array(this.i), 1)); return g;
  }
}
let shellBuf = new QuadBuf();
const lin = hex => { const c = new THREE.Color(hex); return [c.r, c.g, c.b]; };
function buildShell(b) {
  const p0 = shellBuf.p.length;
  const T = lin(b.tint), H = b.ny * VX, ry = (b.roofY + 1) * VX, add = (k, i) => { if (!b.shell.has(k)) b.shell.set(k, []); b.shell.get(k).push(i); };
  const cs = CH * VX, ncx = Math.ceil(b.nx / CH), ncz = Math.ceil(b.nz / CH), ncy = Math.ceil(b.ny / CH), W = b.x1 - b.x0, D = b.z1 - b.z0;
  const A = f => [b.style, b.seed, b.floors, b.store[f] || b.glf ? 1 : 0], RA = [20 + M_ROOF, 0, 0, 0], PA = [20 + M_CONCRETE, 0, 0, 0], w1 = [1, 1, 1];
  for (let cy = 0; cy < ncy; cy++) {
    const y0 = cy * cs, y1 = Math.min(H, y0 + cs);
    for (let i = 0; i < ncx; i++) { const a = i * cs, e = Math.min(W, a + cs), X0 = b.x0 + a, X1 = b.x0 + e;
      add(ckey(i, cy, ncz - 1), shellBuf.quad([[X0, y0, b.z1], [X1, y0, b.z1], [X1, y1, b.z1], [X0, y1, b.z1]], [0, 0, 1], [[a, y0], [e, y0], [e, y1], [a, y1]], A('s'), T));
      add(ckey(i, cy, 0), shellBuf.quad([[X1, y0, b.z0], [X0, y0, b.z0], [X0, y1, b.z0], [X1, y1, b.z0]], [0, 0, -1], [[e, y0], [a, y0], [a, y1], [e, y1]], A('n'), T)); }
    for (let i = 0; i < ncz; i++) { const a = i * cs, e = Math.min(D, a + cs), Z0 = b.z0 + a, Z1 = b.z0 + e;
      add(ckey(ncx - 1, cy, i), shellBuf.quad([[b.x1, y0, Z1], [b.x1, y0, Z0], [b.x1, y1, Z0], [b.x1, y1, Z1]], [1, 0, 0], [[e, y0], [a, y0], [a, y1], [e, y1]], A('e'), T));
      add(ckey(0, cy, i), shellBuf.quad([[b.x0, y0, Z0], [b.x0, y0, Z1], [b.x0, y1, Z1], [b.x0, y1, Z0]], [-1, 0, 0], [[a, y0], [e, y0], [e, y1], [a, y1]], A('w'), T)); }
  }
  if (b.float) for (let i = 0; i < ncx; i++) { const X0 = b.x0 + i * cs, X1 = Math.min(b.x1, X0 + cs); for (let j = 0; j < ncz; j++) { const Z0 = b.z0 + j * cs, Z1 = Math.min(b.z1, Z0 + cs); add(ckey(i, 0, j), shellBuf.quad([[X0, 0, Z0], [X1, 0, Z0], [X1, 0, Z1], [X0, 0, Z1]], [0, -1, 0], [[0, 0], [0, 0], [0, 0], [0, 0]], PA, w1)); } }
  const rcy = Math.floor(b.roofY / CH), t = VX, U = [[0, 0], [0, 0], [0, 0], [0, 0]];
  for (let i = 0; i < ncx; i++) for (let j = 0; j < ncz; j++) { const X0 = b.x0 + i * cs, X1 = Math.min(b.x1, X0 + cs), Z0 = b.z0 + j * cs, Z1 = Math.min(b.z1, Z0 + cs), k = ckey(i, rcy, j), kt = ckey(i, Math.floor((b.ny - 1) / CH), j);
    add(k, shellBuf.quad([[X0, ry, Z1], [X1, ry, Z1], [X1, ry, Z0], [X0, ry, Z0]], [0, 1, 0], U, RA, w1));
    const top = (x0, z0, x1, z1) => add(kt, shellBuf.quad([[x0, H, z1], [x1, H, z1], [x1, H, z0], [x0, H, z0]], [0, 1, 0], U, PA, w1));
    if (j == 0) { top(X0, Z0, X1, Z0 + t); add(kt, shellBuf.quad([[X0, ry, b.z0 + t], [X1, ry, b.z0 + t], [X1, H, b.z0 + t], [X0, H, b.z0 + t]], [0, 0, 1], U, PA, w1)); }
    if (j == ncz - 1) { top(X0, Z1 - t, X1, Z1); add(kt, shellBuf.quad([[X1, ry, b.z1 - t], [X0, ry, b.z1 - t], [X0, H, b.z1 - t], [X1, H, b.z1 - t]], [0, 0, -1], U, PA, w1)); }
    if (i == 0) { top(X0, Z0, X0 + t, Z1); add(kt, shellBuf.quad([[b.x0 + t, ry, Z1], [b.x0 + t, ry, Z0], [b.x0 + t, H, Z0], [b.x0 + t, H, Z1]], [1, 0, 0], U, PA, w1)); }
    if (i == ncx - 1) { top(X1 - t, Z0, X1, Z1); add(kt, shellBuf.quad([[b.x1 - t, ry, Z0], [b.x1 - t, ry, Z1], [b.x1 - t, H, Z1], [b.x1 - t, H, Z0]], [-1, 0, 0], U, PA, w1)); } }
  if (b.by) for (let i = p0 + 1; i < shellBuf.p.length; i += 3) shellBuf.p[i] += b.by;
}
// towers: the outline of 1 m cells of every storey, long straight faces are joined inside a chunk
function buildShellM(b) {
  const T = lin(b.tint), nc = b.nc, A = [b.style, b.seed, b.floors, 0], RA = [20 + M_ROOF, 0, 0, 0], PA = [20 + M_CONCRETE, 0, 0, 0], w1 = [1, 1, 1], U = [[0, 0], [0, 0], [0, 0], [0, 0]], add = (k, r) => { if (!b.shell.has(k)) b.shell.set(k, []); b.shell.get(k).push(r); };
  const X = i => b.x0 + i, Z = i => b.z0 + i, Yw = v => b.by + v * VX, at = (M, x, z) => x >= 0 && z >= 0 && x < nc && z < nc && M[x + z * nc] == 1;
  const sides = (M, v0, v1, cy, F, col, inset = 0) => { const y0 = Yw(v0), y1 = Yw(v1), h0 = v0 * VX, h1 = v1 * VX, t = inset; for (let d = 0; d < 4; d++) for (let c = 0; c < nc; c++) for (let i = 0; i < nc;) {
    const hit = q => d < 2 ? at(M, c, q) && !at(M, c + (d ? -1 : 1), q) : at(M, q, c) && !at(M, q, c + (d == 3 ? -1 : 1)); if (!hit(i)) { i++; continue; } let e = i + 1; while (e < nc && hit(e) && (e / 6 | 0) == (i / 6 | 0)) e++;
    const k = d < 2 ? ckey(c / 6 | 0, cy, i / 6 | 0) : ckey(i / 6 | 0, cy, c / 6 | 0), s = t ? -1 : 1; let v, n;
    if (d < 2) { const x = X(c + (d ? 0 : 1)) + (d ? t : -t); n = [d ? -s : s, 0, 0]; v = [[x, y0, Z(i)], [x, y0, Z(e)], [x, y1, Z(e)], [x, y1, Z(i)]]; if ((d == 0) != (t > 0)) v = [v[1], v[0], v[3], v[2]]; add(k, shellBuf.quad(v, n, v.map(p => [p[2] - b.z0, p[1] - b.by]), F, col)); }
    else { const z = Z(c + (d == 3 ? 0 : 1)) + (d == 3 ? t : -t); n = [0, 0, d == 3 ? -s : s]; v = [[X(i), y0, z], [X(e), y0, z], [X(e), y1, z], [X(i), y1, z]]; if ((d == 3) != (t > 0)) v = [v[1], v[0], v[3], v[2]]; add(k, shellBuf.quad(v, n, v.map(p => [p[0] - b.x0, p[1] - b.by]), F, col)); }
    if (t) { const a = d < 2 ? [d ? X(c) : X(c + 1) - t, Z(i), d ? X(c) + t : X(c + 1), Z(e)] : [X(i), d == 3 ? Z(c) : Z(c + 1) - t, X(e), d == 3 ? Z(c) + t : Z(c + 1)]; add(k, shellBuf.quad([[a[0], y1, a[3]], [a[2], y1, a[3]], [a[2], y1, a[1]], [a[0], y1, a[1]]], [0, 1, 0], U, F, col)); }
    i = e; } };
  const flat = (f, v, up, cy, F) => { const y = Yw(v); for (let z = 0; z < nc; z++) for (let x = 0; x < nc;) { if (!f(x, z)) { x++; continue; } let e = x + 1; while (e < nc && f(e, z) && (e / 6 | 0) == (x / 6 | 0)) e++; const q = [[X(x), y, Z(z + 1)], [X(e), y, Z(z + 1)], [X(e), y, Z(z)], [X(x), y, Z(z)]]; add(ckey(x / 6 | 0, cy, z / 6 | 0), shellBuf.quad(up ? q : [q[3], q[2], q[1], q[0]], [0, up ? 1 : -1, 0], U, F, w1)); x = e; } };
  for (let lv = 0; lv <= b.floors;) { let e = lv; while (e < b.floors && b.ms[e + 1] === b.ms[lv]) e++; const M = b.ms[lv], v0 = floorsY(lv), v1 = e == b.floors ? b.ny : floorsY(e + 1) + 1;
    for (let v = v0; v < v1;) { const cy = v / CH | 0, t = Math.min(v1, (cy + 1) * CH); sides(M, v, t, cy, A, T); v = t; }
    if (e == b.floors) { flat((x, z) => at(M, x, z), b.roofY + 1, true, b.roofY / CH | 0, RA); sides(M, b.roofY + 1, b.ny, (b.ny - 1) / CH | 0, PA, w1, VX); }
    else { const N = b.ms[e + 1], y = floorsY(e + 1); flat((x, z) => at(M, x, z) && !at(N, x, z), y + 1, true, y / CH | 0, RA); flat((x, z) => !at(M, x, z) && at(N, x, z), y, false, y / CH | 0, PA); }
    lv = e + 1; }
}
// small buildings: their skin and rooms are meshed from the blocks themselves
function buildShellV(b) { b.dirty = true; b.rem = new Float32Array(b.ny * 4); for (let cy = 0; cy * CH < b.ny; cy++) for (let cz = 0; cz * CH < b.nz; cz++) for (let cx = 0; cx * CH < b.nx; cx++) { const X = cx * CH, Y = cy * CH, Z = cz * CH, S = CH + 2; let i = 0, any = 0; for (let y = -1; y <= CH; y++) for (let z = -1; z <= CH; z++) for (let x = -1; x <= CH; x++) any |= _pad[i++] = procVox(b, X + x, Y + y, Z + z); if (!any) continue; const q = meshVoxels(b, _pad, CH, CH, CH, X, Y, Z, 'q'); if (q.nv) b.shell.set(ckey(cx, cy, cz), [shellBuf.join(q)]); } }
function finishShells(cast = true) { if (!shellBuf.nv) return null; const g = shellBuf.geo(); g.computeBoundingSphere(); const m = new THREE.Mesh(g, bldMat); m.castShadow = cast; m.receiveShadow = true; m.matrixAutoUpdate = false; scene.add(m); for (const b of blds) if (!b.sm) b.sm = m; shellBuf = new QuadBuf(); return m; }
function hideShell(b, k) { const l = b.shell.get(k); if (!l) return; const ix = b.sm.geometry.index; for (const [s, n] of l) for (let i = 0; i < n; i++) ix.array[s + i] = 0; b.shell.delete(k); ix.needsUpdate = true; }
// colours of inner surfaces: [layer, colour]
const VLOOK = (() => { const L = []; L[V_SLAB] = [M_WOOD, 0xffffff]; L[V_COL] = [M_CONCRETE, 0xffffff]; L[V_STAIR] = [M_CONCRETE, 0xe8e4dc]; L[V_ROOF] = [M_CONCRETE, 0xffffff]; L[V_CORE] = [M_PLASTER, 0xd8dcd8]; [0xf4ead8, 0xc9d8dc, 0xe0c8b0, 0xd4dcc4].forEach((c, i) => L[V_PART + i] = [M_PLASTER, c]); [[M_WOOD, 0xd8b890], [M_PLAIN, 0xd8d8d4], [M_FABRIC, 0x202428], [M_FABRIC, 0x40608c], [M_FABRIC, 0x8c3434], [M_GRASS, 0xffffff], [M_PLAIN, 0xc8b48c], [M_PLAIN, 0x0c0d10]].forEach((c, i) => L[V_FURN + i] = c); [[M_WOOD, 0xffffff], [M_PLASTER, 0xf4f0e6], [M_ROOF, 0x9a8c84], [M_METAL, 0xffffff], [M_CONCRETE, 0xe8e4dc], [M_WOOD, 0xe8c8a0], [M_PLASTER, 0xf0e6d4], [M_CONCRETE, 0xffffff], [M_PLAIN, 0x1c1e22], [M_PLAIN, 0xc83424], [M_CONCRETE, 0xa8a098]].forEach((c, i) => L[V_TWOOD + i] = c); return L.map(e => e && [20 + e[0], ...lin(e[1])]); })();
const isTint = v => v == V_TWOOD || v == V_METAL || v == V_TCON, WALL_LAYER = [M_CONCRETE, M_BRICK, M_BRICK, M_CONCRETE, M_CONCRETE], WHITE3 = [1, 1, 1];
const DN = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]];
// surface extraction for a padded voxel block. P has (nx+2)(ny+2)(nz+2) cells; ox.. = voxel coords of the first inner cell
function meshVoxels(b, P, nx, ny, nz, ox, oy, oz, piece) {
  const sx = nx + 2, sy = ny + 2, sz = nz + 2, SX = 1, SZ = sx, SY = sx * sz, q = new QuadBuf(), at = (x, y, z) => P[x + 1 + sx * (z + 1 + sz * (y + 1))];
  const sol = new Uint8Array(P.length); for (let i = 0; i < P.length; i++) { const v = P[i]; sol[i] = v != 0 && v != V_GONE && v != V_GLASS ? 1 : 0; }
  const T = lin(b.tint), dims = [nx, ny, nz], wl = 20 + WALL_LAYER[b.style], outM = (dir, x, y, z) => { const d = DN[dir]; return !inM(b, x + d[0], z + d[2], y >= b.roofY ? b.floors : lvOf(y)); }, sA = { 0: [b.style, b.seed, b.floors, b.store.e ? 1 : 0], 1: [b.style, b.seed, b.floors, b.store.w ? 1 : 0], 4: [b.style, b.seed, b.floors, b.store.s ? 1 : 0], 5: [b.style, b.seed, b.floors, b.store.n ? 1 : 0] };
  const gA = [5, b.seed, 0, 0], look = (v, dir, broken, ext) => {
    if (b.pv) { if (v == V_GLASS) return [gA, WHITE3]; const l = VLOOK[v] || VLOOK[V_CONC]; return [[broken && (v == V_CONC || v == V_TCON || v == V_STONE) ? 20 + M_RUBBLE : l[0], 0, 0, 0], isTint(v) ? T : l.slice(1)]; }
    if (ext) return [sA[dir], T];
    if (broken) return v >= V_FURN && v < V_CORE ? [[VLOOK[v][0], 0, 0, 0], VLOOK[v].slice(1)] : v == V_WALL ? [[wl, 0, 0, 0], b.style == 2 ? [0.95, 0.9, 0.85] : [0.85, 0.82, 0.8]] : [[20 + M_RUBBLE, 0, 0, 0], [1.05, 1.02, 0.98]];
    if (v == V_WALL) return [[20 + M_PLASTER, 0, 0, 0], [0.86, 0.84, 0.78]];
    if (v == V_SLAB && dir != 2) return [[20 + M_PLASTER, 0, 0, 0], [0.95, 0.95, 0.93]];
    if (v == V_SLAB && b.style == ST_OFFICE) return [[20 + M_FABRIC, 0, 0, 0], [0.16, 0.2, 0.26]];
    if (v == V_ROOF && dir == 2) return [[20 + M_ROOF, 0, 0, 0], WHITE3];
    const l = VLOOK[v] || VLOOK[V_COL]; return [[l[0], 0, 0, 0], l.slice(1)];
  };
  const mask = new Int32Array(Math.max(nx * ny, ny * nz, nx * nz));
  for (let dir = 0; dir < 6; dir++) {
    const D = DN[dir], ax = dir < 2 ? 0 : dir < 4 ? 1 : 2, ua = ax == 0 ? 2 : 0, va = ax == 1 ? 2 : 1, nu = dims[ua], nv = dims[va], pos = dir % 2 == 0 ? 1 : 0, step = (ax == 0 ? SX : ax == 1 ? SY : SZ) * (pos ? 1 : -1);
    const c = [0, 0, 0];
    for (let s = 0; s < dims[ax]; s++) {
      c[ax] = s; let any = false; const gl = [ox, oy, oz][ax] + s, lim = ax == 0 ? b.nx : b.nz, bound = ax != 1 && (pos ? gl == lim - 1 : gl == 0);
      for (let v = 0; v < nv; v++) for (let u = 0; u < nu; u++) {
        c[ua] = u; c[va] = v; const o = c[0] + 1 + sx * (c[2] + 1 + sz * (c[1] + 1)), m = P[o]; let r = 0;
        if (m && m != V_GONE) {
          const nb = P[o + step];
          if (b.pv) { if (m == V_GLASS) { if (nb != V_GLASS && !sol[o + step] && ax != 1 && b.outf(ox + c[0] + D[0], oy + c[1], oz + c[2] + D[2])) r = m; } else if (!sol[o + step]) r = nb == V_GONE ? 512 + m : m; }
          else if (m == V_GLASS) { if (nb != V_GLASS && (b.ms ? ax != 1 && outM(dir, ox + c[0], oy + c[1], oz + c[2]) : bound)) r = 1000 + 1; }
          else if (!sol[o + step]) {
            const ext = b.ms ? ax != 1 && outM(dir, ox + c[0], oy + c[1], oz + c[2]) : bound; const broken = nb == V_GONE; r = ext ? 1001 : broken ? 512 + m : m;
          }
        }
        mask[u + v * nu] = r; if (r) any = true;
      }
      if (!any) continue;
      for (let v = 0; v < nv; v++) for (let u = 0; u < nu;) {
        const m = mask[u + v * nu]; if (!m) { u++; continue; }
        let w = 1; while (u + w < nu && mask[u + w + v * nu] == m) w++; let h = 1; outer: while (v + h < nv) { for (let k = 0; k < w; k++) if (mask[u + k + (v + h) * nu] != m) break outer; h++; }
        for (let j = 0; j < h; j++) for (let k = 0; k < w; k++) mask[u + k + (v + j) * nu] = 0;
        const base = [0, 0, 0]; base[ax] = s + pos; const f = (i, j) => { const e = [base[0], base[1], base[2]]; e[ua] = u + i; e[va] = v + j; return [b.x0 + (ox + e[0]) * VX, b.by + (oy + e[1]) * VX, b.z0 + (oz + e[2]) * VX]; };
        emit([f(0, 0), f(w, 0), f(w, h), f(0, h)], m >= 1000 ? V_WALL : m & 511, m >= 512 && m < 1000, m >= 1000); u += w;
      }
    }
    function emit(V, m, broken, ext) {
      // winding: make it face D
      const e1 = [V[1][0] - V[0][0], V[1][1] - V[0][1], V[1][2] - V[0][2]], e2 = [V[2][0] - V[0][0], V[2][1] - V[0][1], V[2][2] - V[0][2]]; let N = [e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0]]; let dt = N[0] * D[0] + N[1] * D[1] + N[2] * D[2];
      if (dt < 0) V = [V[0], V[3], V[2], V[1]]; N = D; // every broken edge follows the block grid
      const [A, C] = look(m, dir, broken, ext && !broken || ext); q.quad(V, N, V.map(p => ax == 0 ? [p[2] - b.z0, p[1] - b.by] : [p[0] - b.x0, p[1] - b.by]), A, C);
    }
  }
  return piece == 'q' ? q : q.nv ? q.geo() : null;
}
const _pad = new Uint8Array((CH + 2) ** 3);
function padChunk(b, cx, cy, cz) {
  const X = cx * CH, Y = cy * CH, Z = cz * CH, S = CH + 2, own = getChunk(b, cx, cy, cz), nb = {};
  const g = (x, y, z) => { const X1 = X + x, Y1 = Y + y, Z1 = Z + z; if (X1 < 0 || Y1 < 0 || Z1 < 0 || X1 >= b.nx || Z1 >= b.nz || Y1 >= b.ny) return 0; return getVox(b, X1, Y1, Z1); };
  for (let y = -1; y <= CH; y++) for (let z = -1; z <= CH; z++) { const row = S * ((z + 1) + S * (y + 1)); if (y >= 0 && z >= 0 && y < CH && z < CH) { const s = CH * (z + CH * y); _pad.set(own.subarray(s, s + CH), row + 1); _pad[row] = g(-1, y, z); _pad[row + S - 1] = g(CH, y, z); } else for (let x = -1; x <= CH; x++) _pad[row + x + 1] = g(x, y, z); }
  return _pad;
}
function buildChunk(b, cx, cy, cz) {
  const k = ckey(cx, cy, cz); if (b.dead || b.col) return;
  const g = meshVoxels(b, padChunk(b, cx, cy, cz), CH, CH, CH, cx * CH, cy * CH, cz * CH); let m = b.meshes.get(k);
  if (m) { m.geometry.dispose(); if (!g) { scene.remove(m); b.meshes.set(k, null); } else m.geometry = g; }
  else if (g) { m = new THREE.Mesh(g, bldMat); m.castShadow = m.receiveShadow = true; m.matrixAutoUpdate = false; m.userData.k = k; scene.add(m); b.meshes.set(k, m); } else b.meshes.set(k, null);
  if (g) g.computeBoundingSphere(); hideShell(b, k);
}
// ---------------- chunk queue: the inside of a building opens up progressively ----------------
const chunkQ = []; const chunkQset = new Set();
function queueChunk(b, cx, cy, cz, pr) { if (cx < 0 || cy < 0 || cz < 0 || cx * CH >= b.nx || cz * CH >= b.nz || cy * CH >= b.ny) return; const id = b.id * 65536 + ckey(cx, cy, cz); if (chunkQset.has(id)) return; chunkQset.add(id); chunkQ.push({ b, cx, cy, cz, pr, id }); }
function queueAround(b, wx, wy, wz, rad) { if (b.pv) return; const cs = CH * VX, X = (wx - b.x0) / cs, Y = (wy - b.by) / cs, Z = (wz - b.z0) / cs, r = rad / cs; for (let y = Math.floor(Y - r * 0.8); y <= Y + r * 0.8; y++) for (let z = Math.floor(Z - r); z <= Z + r; z++) for (let x = Math.floor(X - r); x <= X + r; x++) { const d = Math.hypot(x + 0.5 - X, (y + 0.5 - Y) * 1.3, z + 0.5 - Z); if (d <= r + 0.6 && !b.meshes.has(ckey(x, y, z))) queueChunk(b, x, y, z, d); } }
function processChunks(ms) { if (!chunkQ.length) return; const t0 = performance.now(); chunkQ.sort((a, b) => b.pr - a.pr); while (chunkQ.length && performance.now() - t0 < ms) { const q = chunkQ.pop(); chunkQset.delete(q.id); buildChunk(q.b, q.cx, q.cy, q.cz); } }
// ---------------- damage ----------------
const WEIGHT = v => v == V_WALL ? 1 : v == V_COL ? 9 : v == V_CORE ? 1.5 : v >= V_PART && v < V_PART + 4 ? 0.35 : v == V_TWOOD || v == V_METAL || v == V_CONC || v == V_TCON || v == V_STONE ? 1 : v == V_TRIM || v == V_PLAST ? .5 : 0;
const layerOrig = b => (b.orig || (b.orig = new Map()));
function layerWeight(b, y) { const lv = y < GF ? 0 : 1, ly = lv ? (y - GF) % FL : y, own = b.pv || b.ms, key = own ? y : lv * 100 + ly, M = layerOrig(b); let w = M.get(key); if (w) return w; w = [0, 0, 0, 0]; const yy = own ? y : lv ? GF + ly : ly; for (let z = 0; z < b.nz; z++) for (let x = 0; x < b.nx; x++) { const v = WEIGHT(procVox(b, x, yy, z)); if (v) w[(x * 2 >= b.nx ? 1 : 0) + (z * 2 >= b.nz ? 2 : 0)] += v; } M.set(key, w); return w; }
const dmgStats = { voxels: 0, collapsed: 0 };
// remove a rough sphere of material. Returns the number of removed voxels
function carve(b, wx, wy, wz, r, o = {}) {
  if (b.dead || b.col) return 0;
  const cx = (wx - b.x0) / VX, cy = (wy - b.by) / VX, cz = (wz - b.z0) / VX, R = r / VX, GR = (o.glass ?? 2.1) * R, M = Math.max(R * 1.25, GR);
  const x0 = Math.max(0, Math.floor(cx - M)), x1 = Math.min(b.nx - 1, Math.ceil(cx + M)), y0 = Math.max(0, Math.floor(cy - M)), y1 = Math.min(b.ny - 1, Math.ceil(cy + M)), z0 = Math.max(0, Math.floor(cz - M)), z1 = Math.min(b.nz - 1, Math.ceil(cz + M));
  if (x0 > x1 || y0 > y1 || z0 > z1) return 0;
  if (!b.dirty) b.dirty = true; if (!b.rem) b.rem = new Float32Array(b.ny * 4);
  const out = [], glassOut = []; let n = 0; const touched = new Set();
  for (let y = y0; y <= y1; y++) for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) {
    const dx = x + 0.5 - cx, dy = y + 0.5 - cy, dz = z + 0.5 - cz, d = Math.sqrt(dx * dx + dy * dy + dz * dz); if (d > M) continue; if (d > R * 1.4 && x > 0 && z > 0 && x < b.nx - 1 && z < b.nz - 1 && !b.ms && !b.pv) continue;
    const v = getVox(b, x, y, z); if (!v || v == V_GONE) continue; if (y == 0 && !b.float && v == V_SLAB || b.pv && y < (b.fy || 0)) continue;
    let lim; if (v == V_GLASS) lim = GR * (0.75 + 0.5 * ih(x >> 2, y >> 2, z >> 2)); else lim = R * (v == V_COL ? 0.72 : v >= V_FURN && v < V_CORE ? 1.25 : 1) * (0.78 + 0.3 * ih(x >> 1, y >> 1, z >> 1) + 0.16 * ih(x, y, z));
    if (d > lim && !(R < 1.2 && d < 0.9)) continue;
    setVox(b, x, y, z, V_GONE); n++; const w = WEIGHT(v); if (w) b.rem[y * 4 + (x * 2 >= b.nx ? 1 : 0) + (z * 2 >= b.nz ? 2 : 0)] += w;
    (v == V_GLASS ? glassOut : out).push([x, y, z, v]);
    for (let a = -1; a <= 1; a += 1) { touched.add(ckey(((x + a) / CH) | 0, (y / CH) | 0, (z / CH) | 0)); touched.add(ckey((x / CH) | 0, ((y + a) / CH) | 0, (z / CH) | 0)); touched.add(ckey((x / CH) | 0, (y / CH) | 0, ((z + a) / CH) | 0)); }
  }
  if (!n) return 0; dmgStats.voxels += n; if (b.onHit) b.onHit(wx, wy, wz, r);
  if (r > 0.7) detachFloating(b, cx, cy, cz, R, touched, o);
  // the changed chunks are re-meshed first, over the next few frames (hidden by the fireball)
  for (const k of touched) { const x = k & 31, z = (k >> 5) & 31, y = k >> 10; if (x * CH >= b.nx || z * CH >= b.nz || y * CH >= b.ny) continue; const id = b.id * 65536 + k, pr = -10 + Math.hypot(x + .5 - cx / CH, y + .5 - cy / CH, z + .5 - cz / CH); if (chunkQset.has(id)) { const q = chunkQ.find(q => q.id == id); if (q) q.pr = Math.min(q.pr, pr); } else queueChunk(b, x, y, z, pr); }
  if (o.small) processChunks(3);
  queueAround(b, wx, wy, wz, r > 0.7 ? 15 : 8);
  dropDeco(b, wx, wy, wz, r * 1.15);
  // debris thrown out of the hole
  const nd = Math.min(o.small ? 6 : QUAL >= 2 ? 70 : 34, Math.ceil(out.length * 0.12) + 1);
  for (let i = 0; i < nd && out.length; i++) { const q = out[(Math.random() * out.length) | 0], X = b.x0 + (q[0] + 0.5) * VX, Y = b.by + (q[1] + 0.5) * VX, Z = b.z0 + (q[2] + 0.5) * VX; let dx = X - wx, dy = Y - wy, dz = Z - wz; const l = Math.hypot(dx, dy, dz) || 1, sp = R3(2, 8) * (o.small ? 0.4 : 1); addDebris(X, Y, Z, dx / l * sp - (o.dx || 0) * R3(1, 6), dy / l * sp + R3(1, 5), dz / l * sp - (o.dz || 0) * R3(1, 6), o.small ? R3(0.05, 0.12) : Math.random() < .7 ? .25 : R3(0.09, 0.2), debrisColor(b, q[3])); }
  for (let i = 0; i < Math.min(o.small ? 10 : 60, glassOut.length); i++) { const q = glassOut[(Math.random() * glassOut.length) | 0]; addDebris(b.x0 + q[0] * VX + R3(0, .25), b.by + q[1] * VX + R3(0, .25), b.z0 + q[2] * VX + R3(0, .25), R3(-2, 2) - (o.dx || 0) * 2, R3(-1, 2), R3(-2, 2) - (o.dz || 0) * 2, R3(0.06, 0.2), null, true); }
  if (typeof breakRooms == 'function' && r > .5) breakRooms(b, wx, wy, wz, r);
  if (glassOut.length > 3) sfx.glass(clamp(1 - d2(wx, wz, player.x, player.z) / 90, 0.05, 1));
  if (!o.noCollapse) checkCollapse(b);
  return n;
}
const R3 = (a, b) => a + Math.random() * (b - a);
const debrisColor = (b, v) => v >= V_TWOOD && v <= V_STONE ? (isTint(v) ? b.tint : [0xf0ece2, 0x4e4844, 0, 0xb4b0a8, 0xb08c60, 0xe0d6c4, 0, 0x1c1e22, 0xc83424, 0x8c867e][v - V_TRIM]) : v == V_WALL ? (b.style == ST_BRICK || b.style == ST_CLASSIC ? pick([0x8a4028, 0x7a3622, 0xa8a095, b.tint]) : pick([0x9a968e, 0x86827a, b.tint])) : v >= V_FURN && v < V_CORE ? pick([0x7a5a38, 0xb8b0a0, 0x54565a]) : pick([0x9a968e, 0xaaa69c, 0x807c74]);
// parts that lost every connection to the rest of the house fall as rigid pieces
// bulk read of a voxel box (chunk by chunk, far faster than single lookups)
function readBox(b, X0, Y0, Z0, X1, Y1, Z1) {
  const nx = X1 - X0 + 1, nz = Z1 - Z0 + 1, A = new Uint8Array(nx * nz * (Y1 - Y0 + 1));
  for (let cy = (Y0 / CH) | 0; cy <= (Y1 / CH) | 0; cy++) for (let cz = (Z0 / CH) | 0; cz <= (Z1 / CH) | 0; cz++) for (let cx = (X0 / CH) | 0; cx <= (X1 / CH) | 0; cx++) {
    const c = getChunk(b, cx, cy, cz), x0 = Math.max(X0, cx * CH), x1 = Math.min(X1, cx * CH + CH - 1);
    for (let y = Math.max(Y0, cy * CH); y <= Math.min(Y1, cy * CH + CH - 1); y++) for (let z = Math.max(Z0, cz * CH); z <= Math.min(Z1, cz * CH + CH - 1); z++) { const s = (x0 - cx * CH) + CH * ((z - cz * CH) + CH * (y - cy * CH)); A.set(c.subarray(s, s + x1 - x0 + 1), (x0 - X0) + nx * ((z - Z0) + nz * (y - Y0))); }
  }
  return A;
}
function detachFloating(b, cx, cy, cz, R, touched, o) {
  const m = Math.min(24, Math.ceil(R) + 8), X0 = Math.max(0, Math.floor(cx) - m), X1 = Math.min(b.nx - 1, Math.floor(cx) + m), Y0 = Math.max(0, Math.floor(cy) - m), Y1 = Math.min(b.ny - 1, Math.floor(cy) + m), Z0 = Math.max(0, Math.floor(cz) - m), Z1 = Math.min(b.nz - 1, Math.floor(cz) + m);
  const nx = X1 - X0 + 1, ny = Y1 - Y0 + 1, nz = Z1 - Z0 + 1, N = nx * ny * nz, A = readBox(b, X0, Y0, Z0, X1, Y1, Z1), lab = new Int32Array(N);
  const st = new Int32Array(N), sX = 1, sZ = nx, sY = nx * nz; let id = 0; const comps = [];
  for (let s = 0; s < N; s++) {
    if (!isSolid(A[s]) || lab[s]) continue; id++; let sp = 0, n = 0, anchored = false; st[sp++] = s; lab[s] = id; const start = s; const list = [];
    while (sp) {
      const c = st[--sp], y = (c / sY) | 0, z = ((c % sY) / nx) | 0, x = c % nx; n++; if (list.length < 9000) list.push(c);
      if ((x == 0 && X0 > 0) || (x == nx - 1 && X1 < b.nx - 1) || (z == 0 && Z0 > 0) || (z == nz - 1 && Z1 < b.nz - 1) || (y == 0) || (y == ny - 1 && Y1 < b.ny - 1)) anchored = true;
      if (x > 0 && !lab[c - 1] && isSolid(A[c - 1])) { lab[c - 1] = id; st[sp++] = c - 1; } if (x < nx - 1 && !lab[c + 1] && isSolid(A[c + 1])) { lab[c + 1] = id; st[sp++] = c + 1; }
      if (z > 0 && !lab[c - sZ] && isSolid(A[c - sZ])) { lab[c - sZ] = id; st[sp++] = c - sZ; } if (z < nz - 1 && !lab[c + sZ] && isSolid(A[c + sZ])) { lab[c + sZ] = id; st[sp++] = c + sZ; }
      if (y > 0 && !lab[c - sY] && isSolid(A[c - sY])) { lab[c - sY] = id; st[sp++] = c - sY; } if (y < ny - 1 && !lab[c + sY] && isSolid(A[c + sY])) { lab[c + sY] = id; st[sp++] = c + sY; }
    }
    if (!anchored && n < 9000) comps.push(list);
  }
  let made = 0;
  for (const list of comps) {
    let a0 = 1e9, a1 = -1, b0 = 1e9, b1 = -1, c0 = 1e9, c1 = -1;
    for (const c of list) { const y = (c / sY) | 0, z = ((c % sY) / nx) | 0, x = c % nx; a0 = Math.min(a0, x); a1 = Math.max(a1, x); b0 = Math.min(b0, y); b1 = Math.max(b1, y); c0 = Math.min(c0, z); c1 = Math.max(c1, z); }
    const px = a1 - a0 + 1, py = b1 - b0 + 1, pz = c1 - c0 + 1, big = list.length > 14 && made < 7;
    const P = big ? new Uint8Array((px + 2) * (py + 2) * (pz + 2)).fill(V_GONE) : null;
    for (const c of list) {
      const y = (c / sY) | 0, z = ((c % sY) / nx) | 0, x = c % nx, v = A[c]; if (big) P[x - a0 + 1 + (px + 2) * (z - c0 + 1 + (pz + 2) * (y - b0 + 1))] = v == V_GLASS ? V_GONE : v;
      const X = X0 + x, Y = Y0 + y, Z = Z0 + z; setVox(b, X, Y, Z, V_GONE); const w = WEIGHT(v); if (w) b.rem[Y * 4 + (X * 2 >= b.nx ? 1 : 0) + (Z * 2 >= b.nz ? 2 : 0)] += w; for (let q = -1; q <= 1; q++) { touched.add(ckey(((X + q) / CH) | 0, (Y / CH) | 0, (Z / CH) | 0)); touched.add(ckey((X / CH) | 0, ((Y + q) / CH) | 0, (Z / CH) | 0)); touched.add(ckey((X / CH) | 0, (Y / CH) | 0, ((Z + q) / CH) | 0)); }
    }
    if (big) { const g = meshVoxels(b, P, px, py, pz, X0 + a0, Y0 + b0, Z0 + c0, true); if (g) { made++; addPiece(b, g, b.x0 + (X0 + a0 + px / 2) * VX, b.by + (Y0 + b0 + py / 2) * VX, b.z0 + (Z0 + c0 + pz / 2) * VX, px * VX, py * VX, pz * VX, list.length); } }
    else for (let k = 0; k < Math.min(4, list.length); k++) { const c = list[(Math.random() * list.length) | 0]; addDebris(b.x0 + (X0 + c % nx + .5) * VX, b.by + (Y0 + ((c / sY) | 0) + .5) * VX, b.z0 + (Z0 + (((c % sY) / nx) | 0) + .5) * VX, R3(-1, 1), 0, R3(-1, 1), R3(.1, .25), debrisColor(b, A[c])); }
  }
}
// load-bearing check: when a storey keeps too little of its walls and columns, everything above comes down
function checkCollapse(b) {
  if (!b.rem || b.col || b.dead || b.keep) return;
  if (b.float) { let s = 0; for (const v of b.rem) s += v; if (s > 520) startCollapse(b, 0, null); return; } // a bridge that is cut through falls
  for (let y = 1; y < b.roofY; y++) {
    const r0 = b.rem[y * 4], r1 = b.rem[y * 4 + 1], r2 = b.rem[y * 4 + 2], r3 = b.rem[y * 4 + 3]; if (r0 + r1 + r2 + r3 < 10) continue; const w = layerWeight(b, y), tot = w[0] + w[1] + w[2] + w[3]; if (tot < 40) continue;
    const f = [r0 / w[0], r1 / w[1], r2 / w[2], r3 / w[3]], all = (r0 + r1 + r2 + r3) / tot, tall = 1 - y / b.roofY; const lim = 0.5 - 0.14 * tall; const worst = Math.max(...f);
    if (all > lim || worst > 0.86 && all > 0.26 || (f[0] + f[1] > 1.45 || f[2] + f[3] > 1.45 || f[0] + f[2] > 1.45 || f[1] + f[3] > 1.45)) { startCollapse(b, y, f); return; }
    if (all > lim * 0.6 && !b.creak) { b.creak = 1; sfx.creak(clamp(1 - d2(b.cx, b.cz, player.x, player.z) / 120, 0.1, 1)); if (d2(b.cx, b.cz, player.x, player.z) < 60) toast('Здание трещит — ещё немного, и оно рухнет!', 2.5); }
  }
}
// ---------------- attached details (cornices, balconies, signs, AC units) ----------------
function registerDeco(mesh, list) { let off = 0; const c = new THREE.Vector3(); for (const g of list) { const n = g.index ? g.index.count : g.attributes.position.count; if (g.bldTag) { g.computeBoundingBox(); g.boundingBox.getCenter(c); g.bldTag.deco.push({ mesh, s: off, n, x: c.x, y: c.y, z: c.z, hx: (g.boundingBox.max.x - g.boundingBox.min.x) / 2, hy: (g.boundingBox.max.y - g.boundingBox.min.y) / 2, hz: (g.boundingBox.max.z - g.boundingBox.min.z) / 2 }); } off += n; } }
function killDeco(d) { const ix = d.mesh.geometry.index; for (let i = 0; i < d.n; i++) ix.array[d.s + i] = 0; ix.needsUpdate = true; }
function dropDeco(b, x, y, z, r) {
  for (let i = b.deco.length - 1; i >= 0; i--) { const d = b.deco[i]; const ex = Math.max(0, Math.abs(x - d.x) - d.hx), ey = Math.max(0, Math.abs(y - d.y) - d.hy), ez = Math.max(0, Math.abs(z - d.z) - d.hz); if (d.hx + d.hz > 8 ? false : ex * ex + ey * ey + ez * ez < r * r) { killDeco(d); b.deco.splice(i, 1); for (let k = 0; k < 3; k++) addDebris(d.x + R3(-d.hx, d.hx), d.y, d.z + R3(-d.hz, d.hz), R3(-2, 2), R3(0, 3), R3(-2, 2), R3(.1, .3), 0x8a8a8a); } }
  for (let i = b.signs.length - 1; i >= 0; i--) { const s = b.signs[i]; if (s.position.distanceTo(_t.set(x, y, z)) < r + 1.6) { scene.remove(s); b.signs.splice(i, 1); for (let k = 0; k < 14; k++) part(s.position.x + R3(-2, 2), s.position.y, s.position.z, R3(-3, 3), R3(0, 4), R3(-3, 3), 0x88ccff, .1, R3(.3, .7), 0, -9, true); } }
}
