// ============================================================
// VOLUMES: ray-marched clouds one can fly through, light shafts in the air, glow around lamps
// ============================================================
const CLOUD = { base: 430, top: 860 };
const noise3D = (() => { // tileable Perlin-Worley shape (R) and fine detail (G)
  const N = 32, a = new Uint8Array(N * N * N * 2), h = (x, y, z, n, s) => ih(((x % n) + n) % n + s * 57, (((y % n) + n) % n) * 131 + ((z % n) + n) % n, s + 11);
  const vn = (x, y, z, n, s) => { x = x / N * n; y = y / N * n; z = z / N * n; const i = Math.floor(x), j = Math.floor(y), k = Math.floor(z), f = q => q * q * (3 - 2 * q), u = f(x - i), v = f(y - j), w = f(z - k); return lerp(lerp(lerp(h(i, j, k, n, s), h(i + 1, j, k, n, s), u), lerp(h(i, j + 1, k, n, s), h(i + 1, j + 1, k, n, s), u), v), lerp(lerp(h(i, j, k + 1, n, s), h(i + 1, j, k + 1, n, s), u), lerp(h(i, j + 1, k + 1, n, s), h(i + 1, j + 1, k + 1, n, s), u), v), w); };
  const cell = (n, s) => { const P = new Float32Array(n * n * n * 3); for (let i = 0; i < P.length; i++) P[i] = ih(i, s, 77); return (x, y, z) => { x = x / N * n; y = y / N * n; z = z / N * n; const i = Math.floor(x), j = Math.floor(y), k = Math.floor(z); let b = 9; for (let c = -1; c < 2; c++) for (let e = -1; e < 2; e++) for (let g = -1; g < 2; g++) { const q = (((i + c + n) % n) * n * n + ((j + e + n) % n) * n + (k + g + n) % n) * 3, dx = i + c + P[q] - x, dy = j + e + P[q + 1] - y, dz = k + g + P[q + 2] - z, d = dx * dx + dy * dy + dz * dz; if (d < b) b = d; } return 1 - Math.min(1, Math.sqrt(b)); }; };
  const w1 = cell(4, 1), w2 = cell(8, 2), w3 = cell(13, 3); let o = 0;
  for (let z = 0; z < N; z++) for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const p = vn(x, y, z, 4, 1) * .55 + vn(x, y, z, 8, 2) * .3 + vn(x, y, z, 16, 3) * .15, b = w1(x, y, z) * .65 + w2(x, y, z) * .35; a[o++] = clamp((p * .5 + b * .62) * 1.15 - .12, 0, 1) * 255; a[o++] = clamp(w2(x, y, z) * .55 + w3(x, y, z) * .45, 0, 1) * 255; }
  const t = new THREE.Data3DTexture(a, N, N, N); t.format = THREE.RGFormat; t.type = THREE.UnsignedByteType; t.minFilter = t.magFilter = THREE.LinearFilter; t.wrapS = t.wrapT = t.wrapR = THREE.RepeatWrapping; t.unpackAlignment = 1; t.needsUpdate = true; return t;
})();
const VOL = { c: null, l: null, u: { tN: { value: noise3D }, tShadow: { value: null }, shM: { value: new THREE.Matrix4() }, sunCol: skyU.sunCol, sunL: { value: new THREE.Color() }, ambC: { value: new THREE.Color() }, cover: skyU.cover, night: skyU.night, lp: { value: [] }, lc: { value: [] }, dens: { value: .01 }, shOn: { value: 1 }, sunV: { value: 1 } } };
for (let i = 0; i < NPL; i++) { VOL.u.lp.value.push(new THREE.Vector4()); VOL.u.lc.value.push(new THREE.Vector3()); }
const vU = (...k) => Object.assign(pU(...k), VOL.u, SKYT_U);
const CSTEPS = [22, 28, 42, 64][QUAL];
const ppCloud = fsMat(`precision highp float; precision highp sampler3D; precision highp sampler2DArray; ${GLSL_NOISE} ${DEPTH_GLSL} ${SKYLUT_GLSL}
uniform mat4 iV; uniform vec3 cam,uSun,sunL,ambC; uniform sampler3D tN; uniform float cover,night,uTime,t;
const float CB=${CLOUD.base}.,CT=${CLOUD.top}.;
float dens(vec3 p,bool full){ float h=(p.y-CB)/(CT-CB); if(h<0.||h>1.) return 0.; vec3 w=vec3(uTime*7.,0.,uTime*2.6); vec3 q=p+w; float wm=texture(tN,vec3(q.xz/6100.,.37)).r; float cv=clamp(.20+cover*.62+(wm-.45)*1.3,0.,1.); float b=texture(tN,q/vec3(1500.,1100.,1500.)).r; b=b*.72+texture(tN,q/vec3(560.,430.,560.)).r*.28;
 float g=smoothstep(0.,.10,h)*smoothstep(1.,.35+.4*cv,h); float d=(b-(1.-cv*.72))*g*3.4; if(d<=0.) return 0.; if(full){ float e=texture(tN,q/vec3(150.)).g*.65+texture(tN,q/vec3(47.)).g*.35; d-=(1.-e)*.42*(1.-.55*d); } return clamp(d,0.,1.); }
void main(){ gl_FragColor=vec4(0.,0.,0.,1.); vec3 pv=vpos(vUv); float dep=texture2D(tD,vUv).r; vec3 w=(iV*vec4(pv,1.)).xyz; vec3 rd=normalize(w-cam); float tm=dep>=1.?1e9:length(w-cam);
 float t0,t1; if(cam.y<CB){ if(rd.y<=.004) return; t0=(CB-cam.y)/rd.y; t1=(CT-cam.y)/rd.y; } else if(cam.y>CT){ if(rd.y>=-.004) return; t0=(CT-cam.y)/rd.y; t1=(CB-cam.y)/rd.y; } else { t0=0.; t1=rd.y>0.?(CT-cam.y)/rd.y:(CB-cam.y)/min(rd.y,-1e-4); }
 t1=min(min(t1,tm),t0+5200.); if(t0>13000.||t1<=t0) return; float st=(t1-t0)/float(CS); float jit=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))));
 float mu=dot(rd,uSun); float ph=mix(.0796*(1.-.36)/pow(1.36-1.2*mu,1.5),.0796*(1.-.09)/pow(1.09+.6*mu,1.5),.45)*3.; float T=1.; vec3 L=vec3(0.); float dw=0.,ds=0.; 
 for(int i=0;i<CS;i++){ // denser samples close to the eye
  float u=(float(i)+jit)/float(CS),x=t0+(t1-t0)*u*(t0<1.?u:1.); float s=t0<1.?(t1-t0)*(2.*u)/float(CS):st; vec3 p=cam+rd*x; float d=dens(p,true); if(d>.002){ 
   float ld=0.; ld+=dens(p+uSun*30.,false)*42.; ld+=dens(p+uSun*85.,false)*70.; ld+=dens(p+uSun*190.,false)*130.; float be=exp(-ld*.030),be2=exp(-ld*.0065)*.36; float pw=1.-exp(-d*s*.09); float h=(p.y-CB)/(CT-CB); vec3 li=sunL*(max(be,be2)*ph*mix(.55,1.,pw)+.035)*2.6+ambC*mix(.42,1.,h); float a=1.-exp(-d*s*.055); L+=T*a*li; dw+=T*a*x; ds+=T*a; T*=1.-a; if(T<.02) break; } }
 if(ds<=.001) return; float dist=dw/ds; float f=1.-exp(-dist*.00016); vec3 sky=skyT(vec3(rd.x,abs(rd.y)*.6+.02,rd.z)); L=mix(L,sky*(1.-T),f); float fd=1.-smoothstep(8000.,13000.,t0); gl_FragColor=vec4(L*fd,mix(1.,T,fd)); }`, vU('tD', 'iP', 'P', 'iV', 'cam', 't'), { CS: CSTEPS });
// light in dusty air: the sun's shadow map cuts it into shafts, lamps get their own halo
const ppShaft = QUAL < 1 ? null : fsMat(`precision highp float; precision highp sampler2DArray; ${GLSL_NOISE}
#define HM_STEPS 6
${GLSL_WORLD} ${DEPTH_GLSL} uniform mat4 iV,shM; uniform vec3 cam,sunL; uniform sampler2D tShadow; uniform float dens,shOn,inside,t; uniform vec4 lp[NL]; uniform vec3 lc[NL];
float unp(vec4 v){ return dot(v,vec4(255./256./16777216.,255./256./65536.,255./256./256.,255./256.)); }
float vis(vec3 p){ vec4 s=shM*vec4(p,1.); s.xyz/=s.w; if(s.x>0.&&s.x<1.&&s.y>0.&&s.y<1.&&s.z<1.) return step(s.z-.0006,unp(texture2D(tShadow,s.xy))); return roofH(p.xz)>p.y?0.:1.; }
void main(){ vec3 pv=vpos(vUv); float d=texture2D(tD,vUv).r; vec3 w=(iV*vec4(pv,1.)).xyz; vec3 rd=w-cam; float tm=length(rd); rd/=tm; if(d>=1.) tm=1e4; float R=min(tm,110.); float jit=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715)))+t*.618);
 float mu=dot(rd,uSun); float ph=min(.0796*(1.-.5)/pow(1.5-1.41*mu,1.5)*4.,.75)+.05; vec3 L=vec3(0.); float pr=0.; for(int i=0;i<SS;i++){ float u=(float(i)+jit)/float(SS); float x=R*u*u; float s=2.*u*R/float(SS); vec3 p=cam+rd*x; float dn=dens*exp(-max(p.y,0.)*.028)*(.6+.8*vnoise(p.xz*.13+vec2(uTime*.25,p.y*.2))); if(shOn>.01) L+=sunL*vis(p)*ph*dn*s*shOn;
  #ifdef LAMPS
  for(int k=0;k<NL;k++){ vec3 q=lp[k].xyz-p; float r2=dot(q,q); if(r2<lp[k].w) L+=lc[k]*dn*s*.030/(r2*.35+.5)*smoothstep(lp[k].w,0.,r2); }
  #endif
 } gl_FragColor=vec4(L,1.); }`, vU('tD', 'iP', 'P', 'iV', 'cam', 't', 'inside'), Object.assign({ SS: QUAL >= 3 ? 28 : QUAL == 2 ? 18 : 10, NL: NPL }, QUAL >= 1 ? { LAMPS: 1 } : {}));
function renderVolumes() {
  const u = VOL.u; FSQ.draw(ppCloud, PP.vol); if (PP.vol2) { PU.tC.value = PP.vol.texture; PU.px.value.set(1 / PP.vol.width, 1 / PP.vol.height); FSQ.draw(ppSoft4, PP.vol2); }
  if (ppShaft) { u.tShadow.value = sun.shadow.map ? sun.shadow.map.texture : null; u.shM.value.copy(sun.shadow.matrix); u.shOn.value = u.tShadow.value && sun.intensity > .4 ? 1 : 0; for (let i = 0; i < NPL; i++) { const l = poolL[i]; u.lp.value[i].set(l.position.x, l.position.y, l.position.z, l.intensity > 0 ? Math.min(l.distance, 16) ** 2 : 0); u.lc.value[i].set(l.color.r, l.color.g, l.color.b).multiplyScalar(l.intensity); } FSQ.draw(ppShaft, PP.sh1); PU.tC.value = PP.sh1.texture; PU.px.value.set(1 / PP.sh1.width, 1 / PP.sh1.height); FSQ.draw(ppSoft, PP.sh2); }
}
const ppSoft = fsMat('varying vec2 vUv; uniform sampler2D tC; uniform vec2 px; void main(){ vec3 s=vec3(0.); for(int x=-1;x<=1;x++) for(int y=-1;y<=1;y++) s+=texture2D(tC,vUv+vec2(x,y)*px*1.3).rgb; gl_FragColor=vec4(s/9.,1.); }', pU('tC', 'px'));
const ppSoft4 = fsMat('varying vec2 vUv; uniform sampler2D tC; uniform vec2 px; void main(){ vec4 s=texture2D(tC,vUv)*4.; for(int i=0;i<4;i++){ vec2 o=vec2(i<2?-1.:1.,mod(float(i),2.)*2.-1.); s+=texture2D(tC,vUv+o*px); s+=2.*texture2D(tC,vUv+(i<2?vec2(o.y,0.):vec2(0.,o.y))*px); } gl_FragColor=s/16.; }', pU('tC', 'px'));
