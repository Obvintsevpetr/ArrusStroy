// ============================================================
// POST PIPELINE: HDR scene -> SSAO -> fog + screen-space puddle reflections -> bloom + god rays -> grade
// ============================================================
const PXW = { value: .002 }; // width of one pixel one metre away
const HALF = THREE.HalfFloatType, LIN = THREE.LinearFilter;
const PP = { w: 2, h: 2, rt: null, ao: null, ao2: null, comp: null, blooms: [], rays: null, ldr: null, vol: null, vol2: null, sh1: null, sh2: null };
const mkRT = (w, h, o) => new THREE.WebGLRenderTarget(Math.max(2, w | 0), Math.max(2, h | 0), Object.assign({ type: HALF, format: THREE.RGBAFormat, minFilter: LIN, magFilter: LIN, depthBuffer: false, stencilBuffer: false }, o || {}));
function onResizeTargets() {
  const w = Math.max(16, Math.round(AW * PXR() * dynScale)), h = Math.max(16, Math.round(AH * PXR() * dynScale));
  if (PP.w == w && PP.h == h && PP.rt) return; PP.w = w; PP.h = h;
  for (const k of ['rt', 'ao', 'ao2', 'comp', 'rays', 'ldr', 'vol', 'vol2', 'sh1', 'sh2']) if (PP[k]) { if (PP[k].depthTexture) PP[k].depthTexture.dispose(); PP[k].dispose(); PP[k] = null; } PP.blooms.forEach(b => b.dispose()); PP.blooms = [];
  const dt = new THREE.DepthTexture(w, h, THREE.UnsignedIntType); dt.minFilter = dt.magFilter = THREE.NearestFilter;
  PP.rt = mkRT(w, h, { depthBuffer: true, depthTexture: dt, samples: 4 });
  if (QUAL >= 1) { PP.ao = mkRT(w / 2, h / 2, { type: THREE.UnsignedByteType }); PP.ao2 = mkRT(w / 2, h / 2, { type: THREE.UnsignedByteType }); }
  PP.comp = mkRT(w, h); { const k = (QUAL >= 3 ? 2 : QUAL ? 3 : 4) * dynScale; PP.vol = mkRT(w / k, h / k); if (QUAL < 2) PP.vol2 = mkRT(w / k, h / k); if (QUAL) { PP.sh1 = mkRT(w / 3, h / 3); PP.sh2 = mkRT(w / 3, h / 3); } }
  let bw = w / 2, bh = h / 2; for (let i = 0; i < (QUAL ? 6 : 4); i++) { PP.blooms.push(mkRT(bw, bh)); bw /= 2; bh /= 2; }
  if (QUAL >= 1) PP.rays = mkRT(w / 3, h / 3);
  if (QUAL < 2) PP.ldr = mkRT(w, h, { type: THREE.UnsignedByteType });
}
const PU = { tC: { value: null }, tD: { value: null }, tAO: { value: null }, tB: { value: null }, tR: { value: null }, px: { value: new THREE.Vector2() }, iP: { value: new THREE.Matrix4() }, P: { value: new THREE.Matrix4() }, iV: { value: new THREE.Matrix4() }, V: { value: new THREE.Matrix4() }, VP0: { value: new THREE.Matrix4() }, cam: { value: new THREE.Vector3() }, dir: { value: new THREE.Vector2() }, t: { value: 0 }, fogC: { value: new THREE.Color() }, fogS: { value: new THREE.Color() }, fogD: { value: 0.0016 }, fogM: { value: 0 }, sunS: { value: new THREE.Vector3() }, sunC: { value: new THREE.Color() }, exp: { value: 1 }, hurt: { value: 0 }, mb: { value: 0 }, dust: { value: 0 }, first: { value: 0 }, inside: { value: 0 }, mbn: { value: 2.2 }, tV: { value: null }, tS: { value: null }, seaOn: { value: 0 }, grS: { value: new THREE.Vector3(1, 1, 1) }, grM: { value: new THREE.Vector3(1, 1, 1) }, grH: { value: new THREE.Vector3(1, 1, 1) }, grP: { value: new THREE.Vector4(1.08, 1, 0, .75) } };
const pU = (...k) => { const o = {}; for (const q of k) o[q] = PU[q]; return Object.assign(o, G, SKYT_U); };
const DEPTH_GLSL = `varying vec2 vUv; uniform sampler2D tD; uniform mat4 iP,P; vec3 vpos(vec2 u){ float d=texture2D(tD,u).r; vec4 q=iP*vec4(vec3(u,d)*2.-1.,1.); return q.xyz/q.w; }`;
const ppAO = fsMat(`precision highp float; ${DEPTH_GLSL} uniform vec2 px; uniform float t;
void main(){ float d=texture2D(tD,vUv).r; if(d>=1.){ gl_FragColor=vec4(1.); return; } vec3 p=vpos(vUv);
 vec3 r=vpos(vUv+vec2(px.x,0.))-p,l=p-vpos(vUv-vec2(px.x,0.)),u=vpos(vUv+vec2(0.,px.y))-p,b=p-vpos(vUv-vec2(0.,px.y)); vec3 dx=abs(r.z)<abs(l.z)?r:l, dy=abs(u.z)<abs(b.z)?u:b; vec3 n=normalize(cross(dx,dy));
 float a=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))))*6.2831; float occ=0.,occ2=0.; float ps=P[1][1]*.5/max(.3,-p.z);
 for(int i=0;i<NS;i++){ float k=(float(i)+.5)/float(NS); float th=a+float(i)*2.39996; float big=mod(float(i),2.); float rad=mix(.5,2.6,big)*sqrt(k); vec2 o=vec2(cos(th),sin(th))*min(rad*ps,.22); o.x*=px.x/px.y; vec3 q=vpos(vUv+o)-p; float dd=dot(q,q); float R=mix(.6,3.2,big); float c=max(0.,dot(q,n)-.02+p.z*.0007)/(dd+.02); occ+=c*max(0.,1.-dd/(R*R))*mix(.55,1.6,big); }
 float ao=clamp(1.-occ*1.15/float(NS)*2.,0.,1.); gl_FragColor=vec4(ao*ao*.35+ao*.65,clamp(-p.z/200.,0.,1.),0.,1.); }`, pU('tD', 'iP', 'P', 'px', 't'), { NS: QUAL >= 3 ? 20 : QUAL == 2 ? 14 : 9 });
const ppBlur = fsMat(`varying vec2 vUv; uniform sampler2D tC; uniform vec2 dir; void main(){ vec2 c=texture2D(tC,vUv).rg; float s=c.r,w=1.; for(int i=1;i<=3;i++){ for(int k=-1;k<=1;k+=2){ vec2 q=texture2D(tC,vUv+dir*float(i*k)).rg; float ww=exp(-abs(q.g-c.g)*600./(1.+c.g*30.))*(1.-float(i)*.2); s+=q.r*ww; w+=ww; } } gl_FragColor=vec4(s/w,c.g,0.,1.); }`, pU('tC', 'dir'));
const ppComp = fsMat(`precision highp float; precision highp sampler2DArray; ${GLSL_NOISE} #define HM_STEPS 4
${GLSL_WORLD} ${DEPTH_GLSL} uniform sampler2D tC,tAO; uniform mat4 iV,V; uniform vec3 cam,fogC,fogS; uniform float fogD,fogM,dust,inside; uniform vec2 px; uniform float t; uniform sampler2D tV,tS; ${SKYLUT_GLSL}
void main(){ vec4 c4=texture2D(tC,vUv); vec3 c=min(c4.rgb,vec3(60.)); float isW=clamp(1.-c4.a,0.,1.); float d=texture2D(tD,vUv).r; vec3 p=vpos(vUv); vec3 w=(iV*vec4(p,1.)).xyz; vec3 vd=normalize(w-cam); float dist=d>=1.?9000.:length(w-cam);
#ifdef AO
 if(d<1.){ float ao=texture2D(tAO,vUv).r; ao=mix(ao,1.,smoothstep(90.,200.,dist)); float lum=dot(c,vec3(.3,.6,.1)); c*=mix(ao,1.,clamp(lum*.35-.1,0.,.75)); }
#endif
#ifdef SSR
 if(d<1.&&dist>.6&&(isW>.5?dist<2600.:(w.y<.06&&w.y>-.9&&dist<95.&&w.z>0.&&w.x<336.&&(w.z<312.||(w.z>420.&&w.z<460.&&w.x<235.)||(w.z>340.&&w.z<412.&&w.x>40.&&w.x<235.))))){ vec3 n=normalize(cross(dFdx(w),dFdy(w))); if(abs(n.y)>.93||isW>.5){ float pu=max(puddle(w.xz),uWet*.42*(.6+.4*vnoise(w.xz*3.)))*smoothstep(.25,.75,skyVis(w,vec3(0.,1.,0.))); pu=max(pu,isW*.8);
   if(pu>.02){ vec3 nn=vec3(0.,1.,0.); float full=puddle(w.xz); vec2 rp=vec2(0.); if(uRain>.05){ vec2 cell=floor(w.xz*3.),f=fract(w.xz*3.)-.5; float ph=fract(uTime*1.4+h21(cell)); float rr=length(f-(h22(cell)-.5)*.5); rp=normalize(f+1e-4)*sin((rr-ph*.5)*60.)*exp(-abs(rr-ph*.5)*22.)*(1.-ph)*.12*uRain; }
    if(isW>.5) nn=normalize(vec3(n.x*sign(n.y),abs(n.y)*1.6,n.z*sign(n.y))); float wob=mix(.05,.006,full)*(1.-isW); nn.xz+=(vec2(vnoise(w.xz*7.+uTime*.3),vnoise(w.xz*7.+31.-uTime*.25))-.5)*mix(wob,.10/(1.+dist*.02),isW)+rp; nn=normalize(nn); vec3 rd=reflect(vd,nn); float fr=.03+.97*pow(1.-max(0.,dot(-vd,nn)),5.); 
    vec3 ro=p,rv=(V*vec4(rd,0.)).xyz; float st=.25+dist*.02; float jit=fract(52.98*fract(dot(gl_FragCoord.xy,vec2(.0671,.00583)))); vec3 q=ro+rv*st*(.3+.5*jit); vec3 hit=vec3(0.); float ha=0.;
    for(int i=0;i<SSR;i++){ q+=rv*st; st*=1.13; vec4 cq=P*vec4(q,1.); vec2 u=cq.xy/cq.w*.5+.5; if(u.x<0.||u.y<0.||u.x>1.||u.y>1.||cq.w<0.) break; float dz=vpos(u).z-q.z; if(dz>0.&&dz<st*2.2+.4){ vec3 lo=q-rv*st/1.13,hi=q; for(int k=0;k<5;k++){ vec3 m=(lo+hi)*.5; vec4 cm=P*vec4(m,1.); vec2 um=cm.xy/cm.w*.5+.5; if(vpos(um).z>m.z){ hi=m; u=um; } else lo=m; } vec2 e=smoothstep(vec2(0.),vec2(.12),u)*smoothstep(vec2(0.),vec2(.12),1.-u); hit=texture2D(tC,u).rgb; ha=e.x*e.y; break; } }
    vec3 refl=isW>.5?min(hit,vec3(12.)):mix(fogC*1.1,min(hit,vec3(12.)),ha); if(isW>.5) pu=ha; float k=clamp(pu*mix(fr*1.6,fr*2.6+.05,full),0.,.92); c=mix(c*mix(1.,.72,full),refl,k); } } }
#endif
 // exponential height fog with sun in-scattering
 float hA=max(0.,cam.y),hB=max(0.,d>=1.?cam.y+vd.y*dist:w.y); float fd=fogD*mix(1.,.0,inside); float od; float k=.0075; float dy=hB-hA; od=abs(dy)>.5? fd*dist*(exp(-hA*k)-exp(-hB*k))/(k*dy) : fd*dist*exp(-hA*k); 
 // mist lying in the valleys
 { float k2=.034; float o2=abs(dy)>.5? fogM*dist*(exp(-hA*k2)-exp(-hB*k2))/(k2*dy) : fogM*dist*exp(-hA*k2); od+=max(0.,o2)*smoothstep(50.,420.,dist)*(1.-inside); }
 if(d<1.){ // aerial perspective: distant things take the colour of the sky behind them, blue light is scattered most
  vec3 ex=exp(-od*vec3(.72,.95,1.30)); float mu=max(dot(vd,uSun),0.); vec3 fc=mix(fogC,skyT(vec3(vd.x,max(vd.y,.03),vd.z)),smoothstep(60.,700.,dist))+fogS*(pow(mu,8.)*.34+pow(mu,2.)*.08); c=c*ex+fc*(1.-ex); }
 else { float mu=max(dot(vd,uSun),0.); float f=(1.-exp(-min(od,30.)*.18))*smoothstep(.35,.0,vd.y)*.85; c=mix(c,fogC+fogS*pow(mu,8.)*.3,f); }
 // volumetric clouds behind solid things only when the ray really gets that far
 { float ce=cam.y<CLB?(vd.y>.004?(CLB-cam.y)/vd.y:1e9):cam.y>CLT?(vd.y<-.004?(CLT-cam.y)/vd.y:1e9):0.; if((d>=1.||dist>ce)&&inside<.5){ vec4 v=texture2D(tV,vUv); c=c*v.a+v.rgb; } }
#ifdef SHAFT
 c+=texture2D(tS,vUv).rgb*(1.-inside*.6);
#endif
 gl_FragColor=vec4(c,1.); }`, pU('tC', 'tD', 'tAO', 'iP', 'P', 'iV', 'V', 'cam', 'fogC', 'fogS', 'fogD', 'fogM', 'px', 't', 'dust', 'inside', 'tV', 'tS'), Object.assign({ CLB: '430.', CLT: '860.' }, QUAL >= 1 ? { AO: 1, SHAFT: 1 } : {}, QUAL >= 1 ? { SSR: QUAL >= 3 ? 36 : QUAL == 2 ? 26 : 16 } : {}));
ppComp.extensions = { derivatives: true };
const ppDown = fsMat(`varying vec2 vUv; uniform sampler2D tC; uniform vec2 px; uniform float first; void main(){ vec3 s=vec3(0.); float w=0.; 
#define T(x,y,k) { vec3 a=texture2D(tC,vUv+vec2(x,y)*px).rgb; float ww=k; if(first>.5){ a=min(a,vec3(40.)); ww/=1.+dot(a,vec3(.3,.6,.1)); } s+=a*ww; w+=ww; }
 T(-1.,-1.,1.) T(1.,-1.,1.) T(-1.,1.,1.) T(1.,1.,1.) T(-2.,0.,.5) T(2.,0.,.5) T(0.,-2.,.5) T(0.,2.,.5) T(0.,0.,1.)
 s/=w; if(first>.5){ float l=max(max(s.r,s.g),s.b); s*=smoothstep(.7,2.6,l)*.95+.03; } gl_FragColor=vec4(s,1.); }`, pU('tC', 'px', 'first'));
const ppUp = fsMat(`varying vec2 vUv; uniform sampler2D tC; uniform vec2 px; void main(){ vec3 s=texture2D(tC,vUv).rgb*4.; for(int i=0;i<4;i++){ vec2 o=vec2(i<2?-1.:1.,mod(float(i),2.)*2.-1.); s+=texture2D(tC,vUv+o*px).rgb+2.*texture2D(tC,vUv+(i<2?vec2(o.y,0.):vec2(0.,o.y))*px).rgb; } gl_FragColor=vec4(s/16.*.9,1.); }`, pU('tC', 'px')); ppUp.blending = THREE.CustomBlending; ppUp.blendSrc = THREE.OneFactor; ppUp.blendDst = THREE.OneFactor; ppUp.transparent = true;
const ppRays = fsMat(`varying vec2 vUv; uniform sampler2D tC,tD; uniform vec3 sunS; void main(){ vec2 d=(sunS.xy-vUv)*.95/float(28); vec2 u=vUv+d*fract(52.98*fract(dot(gl_FragCoord.xy,vec2(.0671,.00583)))); vec3 s=vec3(0.); float w=1.; for(int i=0;i<28;i++){ if(u.x>0.&&u.x<1.&&u.y>0.&&u.y<1.&&texture2D(tD,u).r>=1.) s+=min(texture2D(tC,u).rgb,vec3(5.))*w; w*=.95; u+=d; } gl_FragColor=vec4(s/28.*sunS.z*smoothstep(1.1,.1,distance(vUv,sunS.xy)),1.); }`, pU('tC', 'tD', 'sunS'));
const ppFinal = fsMat(`precision highp float; ${DEPTH_GLSL} uniform sampler2D tC,tB,tR; uniform mat4 iV,VP0; uniform vec2 px; uniform vec3 sunC; uniform float t,exp_,hurt,mb,mbn,dust; uniform vec3 grS,grM,grH; uniform vec4 grP;
float hh(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
vec3 aces(vec3 v){ v=mat3(.59719,.07600,.02840,.35458,.90834,.13383,.04823,.01566,.83777)*v; vec3 a=v*(v+.0245786)-.000090537,b=v*(.983729*v+.4329510)+.238081; v=a/b; return clamp(mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602)*v,0.,1.); }
void main(){ vec2 q=vUv-.5; float r2=dot(q,q); vec3 c;
#ifdef MB
 vec2 vel=vec2(0.); if(mb>.01){ vec4 w=iV*vec4(vpos(vUv),1.); vec4 p0=VP0*w; if(-vpos(vUv).z>mbn) vel=clamp((vUv-(p0.xy/p0.w*.5+.5))*mb,-.045,.045); }
 if(dot(vel,vel)>1e-6){ c=vec3(0.); float j=hh(gl_FragCoord.xy+t)-.5; for(int i=0;i<MB;i++) c+=texture2D(tC,vUv+vel*((float(i)+j)/float(MB-1)-.5)).rgb; c/=float(MB); } else
#endif
 { vec2 ca=q*r2*.006; c=vec3(texture2D(tC,vUv+ca).r,texture2D(tC,vUv).g,texture2D(tC,vUv-ca).b); }
#ifdef SHARP
 { vec3 b=texture2D(tC,vUv+vec2(px.x,0.)).rgb+texture2D(tC,vUv-vec2(px.x,0.)).rgb+texture2D(tC,vUv+vec2(0.,px.y)).rgb+texture2D(tC,vUv-vec2(0.,px.y)).rgb; vec3 dl=c-b*.25; c+=clamp(dl*.35,-.12*c-.01,.12*c+.01); }
#endif
 c+=texture2D(tB,vUv).rgb*.13;
#ifdef RAYS
 c+=texture2D(tR,vUv).rgb*sunC;
#endif
 c*=exp_; c=mix(c,vec3(.32,.28,.23)*exp_*.6,dust*.75); c=aces(c*1.35);
 float l=dot(c,vec3(.2126,.7152,.0722)); // colour grading: separate tints for shadows, midtones and highlights, then contrast and saturation
 vec3 wS=vec3(smoothstep(.45,.0,l)),wH=vec3(smoothstep(.35,.95,l)); c*=mix(vec3(1.),grS,wS); c*=mix(vec3(1.),grH,wH); c=pow(max(c,vec3(0.)),1./grM); c=mix(c,c*c*(3.-2.*c),grP.y); l=dot(c,vec3(.2126,.7152,.0722)); float sat=max(max(c.r,c.g),c.b)-min(min(c.r,c.g),c.b); c=max(vec3(0.),mix(vec3(l),c,grP.x+(1.-sat)*.10));
 c*=1.-r2*grP.w; c=mix(c,vec3(l*.5+.25,.02,.02),clamp(hurt*r2*2.2,0.,.8)); c=mix(c*12.92,1.055*pow(max(c,vec3(1e-5)),vec3(1./2.4))-.055,step(.0031308,c)); c+=(hh(gl_FragCoord.xy+fract(t)*61.)-.5)*.012;
 gl_FragColor=vec4(c,1.); }`, Object.assign(pU('tC', 'tD', 'tB', 'tR', 'iP', 'P', 'iV', 'VP0', 'px', 'sunC', 't', 'hurt', 'mb', 'mbn', 'dust', 'grS', 'grM', 'grH', 'grP'), { exp_: PU.exp }), Object.assign({}, QUAL >= 1 ? { RAYS: 1, MB: QUAL >= 2 ? 11 : 7 } : {}, { SHARP: 1 }));
const ppFXAA = fsMat(`varying vec2 vUv; uniform sampler2D tC; uniform vec2 px; void main(){ vec3 m=texture2D(tC,vUv).rgb,nw=texture2D(tC,vUv+vec2(-1.,-1.)*px).rgb,ne=texture2D(tC,vUv+vec2(1.,-1.)*px).rgb,sw=texture2D(tC,vUv+vec2(-1.,1.)*px).rgb,se=texture2D(tC,vUv+px).rgb; vec3 L=vec3(.299,.587,.114); float a=dot(nw,L),b=dot(ne,L),c=dot(sw,L),d=dot(se,L),e=dot(m,L); float mn=min(e,min(min(a,b),min(c,d))),mx=max(e,max(max(a,b),max(c,d))); vec2 dr=vec2(-((a+b)-(c+d)),(a+c)-(b+d)); float rd=max((a+b+c+d)*.03125,.0078); dr=clamp(dr/(min(abs(dr.x),abs(dr.y))+rd),-8.,8.)*px; vec3 A=.5*(texture2D(tC,vUv+dr*(-.1667)).rgb+texture2D(tC,vUv+dr*.1667).rgb); vec3 B=A*.5+.25*(texture2D(tC,vUv-dr*.5).rgb+texture2D(tC,vUv+dr*.5).rgb); float lb=dot(B,L); gl_FragColor=vec4(lb<mn||lb>mx?A:B,1.); }`, pU('tC', 'px'));
const _m4 = new THREE.Matrix4();
const shadowY = (x, z) => player.car && player.car.type == 'jet' ? player.car.y : outGround(x, z);
let shTick = 0;
function renderFrame(dt) {
  if (!PP.rt) onResizeTargets(); PXW.value = 2 * Math.tan(camera.fov * Math.PI / 360) / PP.h;
  renderer.info.reset(); updateRoofTex();
  // shadow camera: snapped to texels, slightly ahead of the viewer
  camera.updateMatrixWorld(); const e = camera.matrixWorld.elements, fx = -e[8], fz = -e[10], fl = Math.hypot(fx, fz) || 1, k = SHR * 0.55;
  const L = G.uSun.value, tx = camPos.x + fx / fl * k, tz = camPos.z + fz / fl * k;
  { const st = SHR * 2 / SHN * 4; const sx = Math.round(tx / st) * st, sz = Math.round(tz / st) * st; const gy = camPos.y > 45 || !inGrid(sx, sz) ? Math.round(shadowY(camPos.x, camPos.z)) : 0; sun.target.position.set(sx, gy, sz); sun.position.set(sx + sunLight.x * 200, gy + sunLight.y * 200, sz + sunLight.z * 200); sun.target.updateMatrixWorld(); }
  if (QUAL >= 2 || (shTick++ & 1) == 0) renderer.shadowMap.needsUpdate = true;
  camera.matrixWorldInverse.copy(camera.matrixWorld).invert();
  updateTerrain(); updateFlora(); updateSea(); renderer.setRenderTarget(PP.rt); renderer.clear(); renderer.render(scene, camera);
  const su = renderer.shadowMap.enabled, ac = renderer.autoClear; renderer.shadowMap.enabled = false; renderer.autoClear = false;
  PU.P.value.copy(camera.projectionMatrix); PU.iP.value.copy(camera.projectionMatrixInverse); PU.iV.value.copy(camera.matrixWorld); PU.V.value.copy(camera.matrixWorldInverse); PU.cam.value.copy(camPos); PU.t.value = time % 1000; PU.tD.value = PP.rt.depthTexture;
  if (PP.ao) { PU.px.value.set(1 / PP.w, 1 / PP.h); FSQ.draw(ppAO, PP.ao); PU.tC.value = PP.ao.texture; PU.dir.value.set(2 / PP.w, 0); FSQ.draw(ppBlur, PP.ao2); PU.tC.value = PP.ao2.texture; PU.dir.value.set(0, 2 / PP.h); FSQ.draw(ppBlur, PP.ao); PU.tAO.value = PP.ao.texture; }
  renderVolumes(); PU.tV.value = (PP.vol2 || PP.vol).texture; if (PP.sh2) PU.tS.value = PP.sh2.texture;
  PU.tC.value = PP.rt.texture; PU.px.value.set(1 / PP.w, 1 / PP.h); FSQ.draw(ppComp, PP.comp);
  let src = PP.comp; PU.first.value = 1;
  for (const b of PP.blooms) { PU.tC.value = src.texture; PU.px.value.set(1 / src.width, 1 / src.height); FSQ.draw(ppDown, b); src = b; PU.first.value = 0; }
  for (let i = PP.blooms.length - 1; i > 0; i--) { PU.tC.value = PP.blooms[i].texture; PU.px.value.set(1 / PP.blooms[i].width, 1 / PP.blooms[i].height); FSQ.draw(ppUp, PP.blooms[i - 1]); }
  if (PP.rays) { _v4.set(L.x, L.y, L.z, 0).applyMatrix4(camera.matrixWorldInverse); const vis = _v4.z < 0 && L.y > -0.02; _v4.w = 1; if (vis) { _v4.set(_v4.x, _v4.y, _v4.z, 0).applyMatrix4(camera.projectionMatrix); PU.sunS.value.set(_v4.x / _v4.w * 0.5 + 0.5, _v4.y / _v4.w * 0.5 + 0.5, 1); } else PU.sunS.value.z = 0; PU.tC.value = PP.comp.texture; FSQ.draw(ppRays, PP.rays); PU.tR.value = PP.rays.texture; }
  PU.tC.value = PP.comp.texture; PU.tB.value = PP.blooms[0].texture; PU.px.value.set(1 / PP.w, 1 / PP.h);
  FSQ.draw(ppFinal, PP.ldr); if (PP.ldr) { PU.tC.value = PP.ldr.texture; FSQ.draw(ppFXAA, null); }
  PU.VP0.value.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse);
  renderer.shadowMap.enabled = su; renderer.autoClear = ac;
}
const _v4 = new THREE.Vector4(), sunLight = new THREE.Vector3(0.5, 0.8, 0.3);
// dynamic resolution + automatic quality fallback
const perf = { acc: 0, n: 0, slow: 0, fps: 60 };
function perfTick(rawDt) {
  if (rawDt > 0.5 || document.hidden) return; perf.acc += rawDt; perf.n++;
  if (perf.acc < 1.5) return; const fps = perf.fps = perf.n / perf.acc; perf.acc = 0; perf.n = 0;
  if (window.__noDyn) return; if (FLORA.list[0].visible) floraLoad(fps);
  if (fps < 42 && dynScale > 0.56) { dynScale = Math.max(0.56, dynScale - (fps < 28 ? 0.18 : 0.08)); onResizeTargets(); }
  else if (fps > 57 && dynScale < 1) { dynScale = Math.min(1, dynScale + 0.04); onResizeTargets(); }
}
gfxReady = true;
