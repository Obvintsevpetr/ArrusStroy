// ============================================================
// MATERIALS: procedural PBR texture arrays (generated on the GPU) and the
// patched standard material shared by the whole world
// ============================================================
const M_PLAIN = 0, M_ASPHALT = 1, M_PAVING = 2, M_CONCRETE = 3, M_BRICK = 4, M_PLASTER = 5, M_GRASS = 6, M_SAND = 7, M_WOOD = 8, M_METAL = 9, M_RUBBLE = 10, M_ROOF = 11, M_FABRIC = 12, M_BARK = 13, M_TILES = 14, M_SOIL = 15;
const MAT_LAYERS = 16, MAT_RES = 512;
const GLSL_NOISE = `
float h11(float p){ p=fract(p*.1031); p*=p+33.33; p*=p+p; return fract(p); }
float h21(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
vec2 h22(vec2 p){ vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973)); q+=dot(q,q.yzx+33.33); return fract((q.xx+q.yz)*q.zy); }
float h31(vec3 q){ q=fract(q*.1031); q+=dot(q,q.zyx+31.32); return fract((q.x+q.y)*q.z); }
float vnoise(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float fbm2(vec2 p){ float a=.5,s=0.; for(int i=0;i<5;i++){ s+=a*vnoise(p); p=p*2.03+17.; a*=.5; } return s; }
// the same noise with octaves finer than a pixel replaced by their mean: no sparkling far away. w = pixel size in noise units
float fbmF(vec2 p,float w){ float a=.5,s=0.; for(int i=0;i<5;i++){ float k=smoothstep(.25,.8,w); s+=a*(k>=1.?.5:mix(vnoise(p),.5,k)); p=p*2.03+17.; w*=2.03; a*=.5; } return s; }
`;
const genShader = `precision highp float; precision highp int; varying vec2 vUv; uniform int layer; uniform int pass; uniform sampler2D src; uniform float res;
${GLSL_NOISE}
// tileable noise, period n
float tn(vec2 uv,float n){ vec2 p=uv*n,i=floor(p),f=fract(p); f=f*f*f*(f*(f*6.-15.)+10.); 
 #define H(o) h21(mod(i+o,n)+n*7.13)
 return mix(mix(H(vec2(0)),H(vec2(1,0)),f.x),mix(H(vec2(0,1)),H(vec2(1)),f.x),f.y); }
float tf(vec2 uv,float n,int o){ float a=.5,s=0.,t=0.; for(int i=0;i<8;i++){ if(i>=o)break; s+=a*tn(uv+float(i)*.37,n); t+=a; n*=2.; a*=.55; } return s/t; }
vec3 vor(vec2 uv,float n){ vec2 p=uv*n,i=floor(p),f=fract(p); float a=9.,b=9.,id=0.; for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){ vec2 g=vec2(x,y); vec2 c=mod(i+g,n); vec2 o=h22(c+n*3.1); float d=length(g+o-f); if(d<a){b=a;a=d;id=h21(c+5.);} else if(d<b)b=d; } return vec3(a,b,id); }
vec4 alb(vec2 uv,out float rough){
 vec3 c=vec3(.75); float h=.5; rough=.8; float n=tf(uv,4.,6), f=tf(uv+.3,32.,4);
 if(layer==0){ c=vec3(.97+.03*n); h=.5+.05*f; rough=.55+.1*n; }
 else if(layer==1){ vec3 v=vor(uv,70.); vec3 w=vor(uv+.4,120.); float st=smoothstep(.62,.1,v.x); float s2=smoothstep(.6,.1,w.x); h=.35+.35*st*(.5+.5*v.z)+.2*s2; c=mix(vec3(.085),mix(vec3(.2),vec3(.42,.40,.37),v.z*v.z),st*.55)*(.75+.5*n); c*=.85+.3*w.z*s2;
   float cr=abs(tf(uv+.1,3.,5)-.5); float ck=smoothstep(.012,.0,cr)*smoothstep(.45,.6,tf(uv+.7,2.,2)); h-=ck*.4; c*=1.-.6*ck; rough=.82-.12*st+.1*(n-.5); }
 else if(layer==2){ vec2 p=uv*4.; vec2 i=floor(p),q=fract(p); float e=min(min(q.x,1.-q.x),min(q.y,1.-q.y)); float r=h21(i+3.); float j=smoothstep(.008,.035,e); h=j*(.75+.08*r)+.1*f; c=mix(vec3(.14,.13,.12),vec3(.50,.49,.47)*(.8+.28*r),j)*(.72+.5*n)*(.9+.2*f); float sp=smoothstep(.1,.04,vor(uv,18.).x)*.6; c*=1.-sp*.35; rough=.78+.12*f; }
 else if(layer==3){ float st=tf(vec2(uv.x,uv.y*.25),8.,5); c=vec3(.52,.51,.49)*(.7+.45*n)*(.85+.25*st); vec3 v=vor(uv,40.); float pore=smoothstep(.12,.03,v.x)*step(.6,v.z); h=.6+.15*f-.35*pore+.1*n; c*=1.-.45*pore; float cr=abs(tf(uv+.2,3.,6)-.5); float ck=smoothstep(.006,.0,cr)*smoothstep(.5,.62,tf(uv+.8,2.,2)); h-=ck*.3; c*=1.-.5*ck; rough=.82+.1*f; }
 else if(layer==4){ vec2 p=uv*vec2(8.,24.); float row=floor(p.y); p.x+=mod(row,2.)*.5; vec2 i=vec2(mod(floor(p.x),8.),row),q=fract(p); vec2 d=min(q,1.-q)*vec2(.25,.0833); float e=min(d.x,d.y)+(.0+.003*(f-.5)); float m=smoothstep(.003,.0075,e); float r=h21(i+9.),r2=h21(i+31.); vec3 b=mix(vec3(.60,.24,.15),vec3(.38,.14,.10),r); b=mix(b,vec3(.66,.36,.22),step(.82,r2)); b=mix(b,vec3(.20,.12,.11),step(.92,r)); b*=.7+.55*f; c=mix(vec3(.55,.52,.47)*(.75+.4*f),b,m); h=m*(.62+.16*r+.16*f)+(1.-m)*.18*f; rough=mix(.95,.82,m); c*=.8+.35*n; }
 else if(layer==5){ c=vec3(.82,.80,.76)*(.86+.2*n); float g=tf(uv,64.,3); h=.5+.22*g+.12*n; float dr=tf(vec2(uv.x,uv.y*.12),16.,4); c*=.9+.16*dr; float cr=abs(tf(uv+.33,4.,6)-.5); float ck=smoothstep(.004,.0,cr)*smoothstep(.55,.64,tf(uv+.1,2.,2)); h-=.3*ck; c*=1.-.45*ck; rough=.88; }
 else if(layer==6){ float b=0.; for(int k=0;k<3;k++){ float fk=float(k); vec2 q=uv+vec2(fk*.17,fk*.31); b=max(b,tn(vec2(q.x+tn(q,16.)*.03,q.y)*vec2(1.,1.),90.+fk*20.)*tn(q.yx,30.)); } c=mix(vec3(.05,.085,.02),vec3(.20,.29,.075),b)*(.65+.7*n); c=mix(c,vec3(.30,.27,.12),smoothstep(.62,.8,tf(uv+.5,5.,3))*.45); h=b; rough=.95; }
 else if(layer==7){ float rp=sin((uv.y+tf(uv,4.,3)*.16)*6.2831*10.)*.5+.5; c=vec3(.70,.57,.38)*(.8+.3*n)*(.85+.25*f); h=.4+.25*rp+.25*f; rough=.97; }
 else if(layer==8){ vec2 p=vec2(uv.x*6.,uv.y); float i=floor(p.x),q=fract(p.x); float r=h11(i+2.); float g=tf(vec2(uv.x*1.,uv.y*.125+r),64.,3); float ring=sin((uv.x*40.+tf(vec2(uv.x,uv.y*.5)+r,8.,3)*9.))*.5+.5; c=mix(vec3(.27,.155,.08),vec3(.50,.32,.18),.35*r+.35*g+.3*ring); float e=min(q,1.-q); float j=smoothstep(.01,.035,e); h=j*(.6+.15*g)+.05*ring; c*=mix(.25,1.,j); rough=.5+.25*g; }
 else if(layer==9){ float s=tf(vec2(uv.x*.06,uv.y),128.,2); c=vec3(.80)*(.88+.14*s)*(.9+.15*n); h=.5+.08*s; float ru=smoothstep(.62,.78,tf(uv,6.,6)); c=mix(c,vec3(.32,.15,.07)*(.6+.8*f),ru*.7); rough=mix(.38+.18*s,.92,ru); h-=ru*.12*f; }
 else if(layer==10){ vec3 v=vor(uv,9.),w=vor(uv+.3,23.); h=.35*(1.-v.x)+.3*(1.-w.x)+.35*n; c=mix(vec3(.46,.44,.41),vec3(.36,.33,.30),v.z)*(.55+.7*h); c=mix(c,vec3(.45,.21,.14),step(.84,w.z)*.8); c*=.75+.45*f; rough=.96; }
 else if(layer==11){ vec3 v=vor(uv,60.); h=.5*(1.-v.x)+.2*n; c=vec3(.27,.265,.26)*(.55+.8*v.z)*(.65+.6*n); rough=.95; }
 else if(layer==12){ vec2 p=uv*64.; float a=sin(p.x*6.2831)*.5+.5,b=sin(p.y*6.2831)*.5+.5; float ck=mod(floor(p.x)+floor(p.y),2.); h=mix(a,b,ck)*.8; c=vec3(.88)*(.72+.35*h)*(.9+.15*n); rough=.96; }
 else if(layer==13){ float g=tf(vec2(uv.x,uv.y*.25),16.,5); float r=abs(sin((uv.x+.08*tf(uv,4.,3))*6.2831*7.)); h=.55*r+.45*g; c=mix(vec3(.09,.065,.045),vec3(.33,.26,.19),h)*(.7+.5*n); rough=.96; }
 else if(layer==14){ vec2 p=uv*4.; vec2 q=fract(p); float e=min(min(q.x,1.-q.x),min(q.y,1.-q.y)); float j=smoothstep(.008,.022,e); float r=h21(floor(p)); c=mix(vec3(.35),vec3(.86,.85,.82)*(.92+.1*r),j)*(.92+.1*n); h=j*.6; rough=mix(.9,.16+.12*n,j); }
 else { c=mix(vec3(.13,.085,.05),vec3(.30,.21,.13),n)*(.6+.7*f); h=n*.5+f*.4; rough=.97; }
 return vec4(clamp(c,0.,1.),clamp(h,0.,1.)); }
void main(){ float r; 
 if(pass==0){ vec4 a=alb(vUv,r); gl_FragColor=vec4(sqrt(a.rgb),a.a); return; }
 vec4 a=alb(vUv,r); float e=1./res; 
 #define HH(o) texture2D(src,fract(vUv+o*e)).a
 float hx=HH(vec2(1,0))-HH(vec2(-1,0)), hy=HH(vec2(0,1))-HH(vec2(0,-1)); hx+=.5*(HH(vec2(2,0))-HH(vec2(-2,0))); hy+=.5*(HH(vec2(0,2))-HH(vec2(0,-2)));
 vec2 n=vec2(-hx,-hy)*.85; n/=max(1.,length(n)*1.08); float av=(HH(vec2(5,0))+HH(vec2(-5,0))+HH(vec2(0,5))+HH(vec2(0,-5)))*.25; float ao=clamp(1.-(av-a.a)*1.6,.35,1.);
 gl_FragColor=vec4(n*.5+.5,r,ao); }`;
const FSQ = (() => { // full screen triangle helper
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 3, -1, 0, -1, 3, 0], 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute([0, 0, 2, 0, 0, 2], 2));
  const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), sc = new THREE.Scene(), m = new THREE.Mesh(g); m.frustumCulled = false; sc.add(m);
  return { draw(material, target) { m.material = material; renderer.setRenderTarget(target || null); renderer.render(sc, cam); } };
})();
const FSV = 'varying vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position.xy,0.,1.); }';
const fsMat = (frag, uniforms, defines) => new THREE.ShaderMaterial({ vertexShader: FSV, fragmentShader: frag, uniforms, defines: defines || {}, depthTest: false, depthWrite: false, toneMapped: false });
const [texA, texN] = (() => {
  const N = MAT_RES, rt = new THREE.WebGLRenderTarget(N, N, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false, wrapS: THREE.RepeatWrapping, wrapT: THREE.RepeatWrapping }), rt2 = rt.clone();
  const m = fsMat(genShader, { layer: { value: 0 }, pass: { value: 0 }, src: { value: null }, res: { value: N } });
  const A = new Uint8Array(N * N * 4 * MAT_LAYERS), B = new Uint8Array(N * N * 4 * MAT_LAYERS);
  const su = renderer.shadowMap.enabled; renderer.shadowMap.enabled = false;
  for (let l = 0; l < MAT_LAYERS; l++) {
    m.uniforms.layer.value = l; m.uniforms.pass.value = 0; m.uniforms.src.value = null; FSQ.draw(m, rt); renderer.readRenderTargetPixels(rt, 0, 0, N, N, A.subarray(l * N * N * 4, (l + 1) * N * N * 4));
    m.uniforms.pass.value = 1; m.uniforms.src.value = rt.texture; FSQ.draw(m, rt2); renderer.readRenderTargetPixels(rt2, 0, 0, N, N, B.subarray(l * N * N * 4, (l + 1) * N * N * 4));
  }
  renderer.setRenderTarget(null); renderer.shadowMap.enabled = su; rt.dispose(); rt2.dispose(); m.dispose();
  return [A, B].map(d => { const t = new THREE.DataArrayTexture(d, N, N, MAT_LAYERS); t.format = THREE.RGBAFormat; t.type = THREE.UnsignedByteType; t.wrapS = t.wrapT = THREE.RepeatWrapping; t.minFilter = THREE.LinearMipmapLinearFilter; t.magFilter = THREE.LinearFilter; t.generateMipmaps = true; t.anisotropy = Math.min(8, MAXANI); t.needsUpdate = true; return t; });
})();
// roof height map (1 m per texel): long-range sun shadows + sky occlusion under roofs and along walls
const roofData = new Float32Array(WX * WZ), roofSoft = new Float32Array(WX * WZ * 2);
const roofTex = new THREE.DataTexture(roofSoft, WX, WZ, THREE.RGFormat, THREE.FloatType); roofTex.minFilter = roofTex.magFilter = renderer.extensions.has('OES_texture_float_linear') ? THREE.LinearFilter : THREE.NearestFilter;
let roofDirty = false;
function roofFill(x0, z0, x1, z1, h) { for (let z = Math.max(0, Math.round(z0)); z < Math.min(WZ, Math.round(z1)); z++) for (let x = Math.max(0, Math.round(x0)); x < Math.min(WX, Math.round(x1)); x++) roofData[z * WX + x] = h; roofDirty = true; }
function updateRoofTex() {
  if (!roofDirty) return; roofDirty = false;
  const tmp = new Float32Array(WX * WZ), rad = 5, w = 1 / (rad * 2 + 1);
  for (let z = 0; z < WZ; z++) { let s = 0; for (let x = -rad; x <= rad; x++) s += Math.min(18, roofData[z * WX + clamp(x, 0, WX - 1)]); for (let x = 0; x < WX; x++) { tmp[z * WX + x] = s * w; s += Math.min(18, roofData[z * WX + Math.min(WX - 1, x + rad + 1)]) - Math.min(18, roofData[z * WX + Math.max(0, x - rad)]); } }
  for (let x = 0; x < WX; x++) { let s = 0; for (let z = -rad; z <= rad; z++) s += tmp[clamp(z, 0, WZ - 1) * WX + x]; for (let z = 0; z < WZ; z++) { const i = z * WX + x; roofSoft[i * 2] = roofData[i]; roofSoft[i * 2 + 1] = s * w; s += tmp[Math.min(WZ - 1, z + rad + 1) * WX + x] - tmp[Math.max(0, z - rad) * WX + x]; } }
  roofTex.needsUpdate = true;
}
// ---------------- globals shared by every patched material ----------------
const G = {
  uTime: { value: 0 }, uWet: { value: 0.25 }, uNight: { value: 0 }, uSun: { value: new THREE.Vector3(0, 1, 0) }, uRoof: { value: roofTex }, uTA: { value: texA }, uTN: { value: texN }, uRain: { value: 0 },
  uShC: { value: new THREE.Vector4(0, 0, 0, 50) }, uAmb: { value: new THREE.Color(1, 1, 1) },
  uHoles: { value: Array.from({ length: 16 }, () => new THREE.Vector4()) }, uHN: { value: 0 },
};
const GLSL_WORLD = `
uniform float uTime,uWet,uNight,uRain; uniform vec3 uSun; uniform sampler2D uRoof; uniform vec4 uShC; uniform mediump sampler2DArray uTA; uniform mediump sampler2DArray uTN;
const vec2 WS=vec2(${WX}.,${WZ}.);
const float MS[16]=float[16](2.,2.2,2.,3.,2.,2.5,2.2,2.6,1.2,1.5,1.6,2.4,.6,1.4,2.,2.5);
float roofH(vec2 p){ vec2 u=p/WS; if(u.x<0.||u.y<0.||u.x>1.||u.y>1.) return 0.; return texture2D(uRoof,u).r; }
// soft shadows from the city height map, used beyond the shadow map
float farShadow(vec3 p){ if(uSun.y<.02) return 1.; float s=1.; vec3 q=p+vec3(0.,.4,0.); float st=1.2; for(int i=0;i<HM_STEPS;i++){ q+=uSun*st; float h=roofH(q.xz); s=min(s,1.-clamp((h-q.y)*.45/(1.+float(i)*.25)+.0,0.,1.)); if(q.y>75.||s<.02) break; st*=1.28; } return s; }
float skyVis(vec3 p,vec3 n){ vec2 u=(p.xz+n.xz*1.2)/WS; if(u.x<0.||u.y<0.||u.x>1.||u.y>1.) return 1.; vec2 h=texture2D(uRoof,u).rg; float under=smoothstep(-.1,.9,h.r-p.y-.3); float wall=clamp((h.g-p.y)/18.,0.,1.); return mix(1.-wall*.5,.24,under); }
float puddle(vec2 p){ float n=fbm2(p*.16)+.25*fbm2(p*.9); return smoothstep(.86-.30*uWet,.91-.28*uWet,n); }
`;
// jagged holes shot into a building that is not made of voxels; uCut: visible heights and how far this part has fallen
const HOLE_GLSL = `{ if(vWP.y<uCut.x||vWP.y>uCut.y) discard; vec3 hp=vWP-vec3(0.,uCut.z,0.); float sc=0.; for(int i=0;i<16;i++){ if(i>=uHN) break; vec4 h=uHoles[i]; vec3 d=hp-h.xyz; float q=dot(d,d)/(h.w*h.w); if(q<2.6){ float n=(vnoise(hp.xz*.8+hp.y*.6)+vnoise(hp.zy*1.9+hp.x*1.3)*.6+vnoise(hp.xy*4.7+hp.z*3.)*.3-.95)*.36; float k=sqrt(q)+n; vec3 e=(floor((hp+.013)*2.)+.5)*.5-h.xyz; float kc=length(e)/h.w+(h21(floor((hp.xz+.013)*2.)+floor((hp.y+.013)*2.)*7.)-.5)*.16; if(kc<1.) discard; sc=max(sc,smoothstep(1.5,1.,k)); } } diffuseColor.rgb*=1.-.86*sc; g_rough=mix(g_rough,.95,sc); g_metal*=1.-sc; totalEmissiveRadiance*=1.-sc; }`;
// Chunk surgery for MeshStandardMaterial
const patchStd = (m, o) => {
  const key = 'nc' + JSON.stringify(o) + (o.body ? o.id : '');
  m.customProgramCacheKey = () => key + QUAL;
  m.onBeforeCompile = sh => {
    for (const k in G) sh.uniforms[k] = G[k];
    if (m.userData.uniforms) Object.assign(sh.uniforms, m.userData.uniforms);
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', `#include <common>\nvarying vec3 vOP; varying vec3 vON; varying vec3 vWP; ${o.mid ? 'attribute float mid; varying float vMid;' : ''} ${o.vpars || ''} uniform float uTime;`)
      .replace('#include <beginnormal_vertex>', `#include <beginnormal_vertex>\nvON=objectNormal; ${o.vnormal || ''}`)
      .replace('#include <begin_vertex>', `#include <begin_vertex>\nvOP=position; ${o.mid ? 'vMid=mid;' : ''} ${o.vmain || ''}`)
      .replace('#include <project_vertex>', `#include <project_vertex>\n{ vec4 wp_=vec4(transformed,1.);\n#ifdef USE_INSTANCING\n wp_=instanceMatrix*wp_;\n#endif\n vWP=(modelMatrix*wp_).xyz; }`);
    let f = sh.fragmentShader;
    f = f.replace('#include <common>', `#include <common>\n#define HM_STEPS ${QUAL >= 2 ? 18 : QUAL == 1 ? 12 : 8}\n${GLSL_NOISE}${GLSL_WORLD}
varying vec3 vOP; varying vec3 vON; varying vec3 vWP; ${o.mid ? 'varying float vMid;' : ''} float g_far=1.; float g_sky=1.; vec3 g_n=vec3(0.); float g_ao=1.; float g_rough=.5; float g_metal=0.;
${o.holes ? 'uniform vec4 uHoles[16]; uniform int uHN; uniform vec4 uCut;' : ''}${o.fpars || ''}`);
    f = f.replace('#include <shadowmap_pars_fragment>', THREE.ShaderChunk.shadowmap_pars_fragment.replace('float shadow = 1.0;', 'float shadow = g_far;'));
    f = f.replace('#include <map_fragment>', `#include <map_fragment>`);
    f = f.replace('#include <roughnessmap_fragment>', `float roughnessFactor=roughness;\n g_rough=roughness;`);
    f = f.replace('#include <metalnessmap_fragment>', `float metalnessFactor=metalness; g_metal=metalness;`);
    f = f.replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
vec3 wN=inverseTransformDirection(normal,viewMatrix); vec3 oN=normalize(vON); g_far=farShadow(vWP+wN*.15); g_sky=skyVis(vWP,wN); ${o.detail === false ? '' : `{ // tri-planar (dominant axis) detail from the texture arrays
 float lay=${o.two ? 'vMid<6.?0.:' + (o.two).toFixed(1) : o.mid ? 'floor(vMid+.5)' : (o.layer || 0).toFixed(1)}; float sc=MS[int(lay)]*${(o.scl || 1).toFixed(3)}; vec3 an=abs(oN); vec2 uv; vec3 T,B; if(an.y>=an.x&&an.y>=an.z){ uv=vOP.xz; T=vec3(1,0,0);B=vec3(0,0,1);} else if(an.x>an.z){ uv=vec2(vOP.z,vOP.y); T=vec3(0,0,1);B=vec3(0,1,0);} else { uv=vOP.xy; T=vec3(1,0,0);B=vec3(0,1,0);} uv/=sc;
 vec4 a=texture(uTA,vec3(uv,lay)); vec4 q=texture(uTN,vec3(uv,lay)); float mac=vnoise(vOP.xz*.35+vOP.y*.5)*.24+.88; if(lay>.5) diffuseColor.rgb*=a.rgb*a.rgb*mac*${(o.gain || 1.25).toFixed(2)}; else diffuseColor.rgb*=.94+.06*a.r;
 vec2 nn=q.xy*2.-1.; g_n=(T*nn.x+B*nn.y)*(lay<.5?.15:${(o.nrm ?? 1).toFixed(2)}); g_ao=q.a; if(lay>.5){ g_rough=q.z; } }`}
${o.body || ''}
${o.holes ? HOLE_GLSL : ''}
{ // rain-wet surfaces: darker and glossier where the sky can reach them
 float up=clamp(wN.y,0.,1.); float w=uWet*smoothstep(.2,.8,g_sky)*(.35+.65*up); diffuseColor.rgb*=1.-.38*w; g_rough=mix(g_rough,g_rough*.42,w); }
normal=normalize(normal+(viewMatrix*vec4(g_n,0.)).xyz);
roughnessFactor=clamp(g_rough,.03,1.); metalnessFactor=g_metal;`);
    f = f.replace('#include <aomap_fragment>', `${o.matte ? 'reflectedLight.directSpecular*=mix(.10,1.,smoothstep(.72,.5,g_rough)); reflectedLight.indirectSpecular*=mix(.25,1.,smoothstep(.72,.5,g_rough));' : ''} reflectedLight.indirectDiffuse*=g_sky*g_ao*mix(vec3(1.34,1.12,.88),vec3(1.),uNight); reflectedLight.indirectSpecular*=g_ao*mix(1.,g_sky,.85);`);
    f = f.replace('#include <fog_fragment>', '').replace('#include <tonemapping_fragment>', '').replace('#include <clipping_planes_fragment>', o.fclip || '');
    sh.fragmentShader = f;
    if (o.after) o.after(sh);
  };
  return m;
};
let patchId = 0;
function stdMat(opt = {}, patch = {}) {
  const m = new THREE.MeshStandardMaterial(opt); if (patch.body) patch.id = patchId++;
  return patchStd(m, patch);
}
// skinned/instanced helpers need the deformed normal, not the bind normal
const vcMat = stdMat({ vertexColors: true, roughness: 0.75 }, { mid: true });
const vcPhong = stdMat({ vertexColors: true, roughness: 0.38, metalness: 0.65 }, { mid: true });
const holeU = m => { m.userData.uniforms = Object.assign(m.userData.uniforms || {}, { uCut: { value: new THREE.Vector4(-1e5, 1e5, 0, 0) } }); return m; };
const mkH = (o) => { const f = () => { const m = holeU(stdMat(Object.assign({ vertexColors: true, side: THREE.DoubleSide }, o), { mid: true, holes: true })); m.userData.mk = f; return m; }; return f(); };
const vcMatH = mkH({ roughness: .75 }), vcPhongH = mkH({ roughness: .38, metalness: .65 });
