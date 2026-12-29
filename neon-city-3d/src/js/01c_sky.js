// ============================================================
// SKY, SUN, IMAGE-BASED LIGHTING, LIGHT POOL
// ============================================================
const sun = new THREE.DirectionalLight(0xfff2d8, 3); scene.add(sun); scene.add(sun.target);
const SHR = QUAL >= 3 ? 60 : QUAL == 2 ? 48 : 36, SHN = QUAL >= 3 ? 4096 : QUAL == 2 ? 2048 : 1024;
sun.castShadow = true; sun.shadow.mapSize.set(SHN, SHN);
{ const sc = sun.shadow.camera; sc.left = -SHR; sc.right = SHR; sc.top = SHR; sc.bottom = -SHR; sc.near = 1; sc.far = 420; sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.05; sun.shadow.radius = 1.6; }
// ---- atmospheric scattering: Rayleigh + Mie + ozone, integrated on the CPU into a small sky table ----
const ATM = (() => {
  const RE = 6371, TOP = 60, HR = 8, HM = 1.2, BR = [5.8e-3, 13.5e-3, 33.1e-3], BM = 4.2e-3, BO = [.65e-3, 1.881e-3, .085e-3];
  const TH = 24, TM = 64, T = new Float32Array(TH * TM * 3); // light that reaches height h from the sun at angle mu
  for (let i = 0; i < TH; i++) for (let j = 0; j < TM; j++) {
    const h = (i / (TH - 1)) ** 2 * TOP + .02, mu = j / (TM - 1) * 1.35 - .35, r = RE + h, k = (i * TM + j) * 3; const b = r * mu, disc = b * b - r * r + RE * RE;
    if (mu < 0 && disc > 0) { T[k] = T[k + 1] = T[k + 2] = 0; continue; }
    const len = -b + Math.sqrt(b * b - r * r + (RE + TOP) ** 2), n = 20; let or = 0, om = 0, oz = 0; for (let q = 0; q < n; q++) { const t = (q + .5) / n * len, hh = Math.max(0, Math.sqrt(r * r + t * t + 2 * r * mu * t) - RE), ds = len / n; or += Math.exp(-hh / HR) * ds; om += Math.exp(-hh / HM) * ds; oz += Math.max(0, 1 - Math.abs(hh - 25) / 15) * ds; }
    for (let c = 0; c < 3; c++) T[k + c] = Math.exp(-(BR[c] * or + BM * 1.1 * om + BO[c] * oz));
  }
  const tr = (h, mu, o) => { const u = Math.sqrt(clamp(h / TOP, 0, 1)) * (TH - 1), v = clamp((mu + .35) / 1.35, 0, 1) * (TM - 1), i = Math.min(TH - 2, u | 0), j = Math.min(TM - 2, v | 0), a = u - i, b = v - j, k = (i * TM + j) * 3, l = k + TM * 3; for (let c = 0; c < 3; c++) o[c] = (T[k + c] * (1 - b) + T[k + 3 + c] * b) * (1 - a) + (T[l + c] * (1 - b) + T[l + 3 + c] * b) * a; return o; };
  const o = [0, 0, 0];
  // sky radiance: direction elevation sine y, azimuth from the sun az, sun elevation sine sy
  function sky(y, az, sy, out) {
    const ch = Math.sqrt(Math.max(0, 1 - y * y)), sc = Math.sqrt(Math.max(0, 1 - sy * sy)), mu = ch * sc * Math.cos(az) + y * sy, r0 = RE + .15, b = r0 * y, len = Math.min(-b + Math.sqrt(b * b - r0 * r0 + (RE + TOP) ** 2), 420), n = 18;
    const g = .78, pr = .0597 * (1 + mu * mu), pm = .1194 * (1 - g * g) * (1 + mu * mu) / ((2 + g * g) * Math.pow(1 + g * g - 2 * g * mu, 1.5)); let or = 0, om = 0, oz = 0, prev = 0; out[0] = out[1] = out[2] = 0;
    for (let i = 0; i < n; i++) { const t1 = len * ((i + 1) / n) ** 2, ds = t1 - prev, t = prev + ds * .5; prev = t1; const r = Math.sqrt(r0 * r0 + t * t + 2 * b * t), h = r - RE, dr = Math.exp(-h / HR) * ds, dm = Math.exp(-h / HM) * ds; or += dr * .5; om += dm * .5; oz += Math.max(0, 1 - Math.abs(h - 25) / 15) * ds; const sm = (r0 * sy + t * mu) / r; tr(h, sm, o); const ms = .10 * Math.exp(Math.min(0, sm) * 9);
      for (let c = 0; c < 3; c++) out[c] += Math.exp(-(BR[c] * or + BM * 1.1 * om + BO[c] * oz)) * ((o[c] * pr + ms * .08) * BR[c] * dr + (o[c] * pm + ms * .08) * BM * dm); or += dr * .5; om += dm * .5; }
    for (let c = 0; c < 3; c++) out[c] *= 21; return out;
  }
  const W = 48, H = 32, data = new Uint16Array(W * H * 4), tex = new THREE.DataTexture(data, W, H, THREE.RGBAFormat, THREE.HalfFloatType); tex.minFilter = tex.magFilter = THREE.LinearFilter; const hf = THREE.DataUtils.toHalfFloat, px = [0, 0, 0];
  const A = { tex, tr, hor: [0, 0, 0], top: [0, 0, 0], sunC: [1, 1, 1], sy: 9, add: [0, 0, 0], grey: 0, row: 0, W, H };
  const rowAt = (j, sy) => { const y = (j / (H - 1)) ** 2; for (let i = 0; i < W; i++) { sky(Math.max(y, .002), i / (W - 1) * Math.PI, sy, px); const l = px[0] * .25 + px[1] * .6 + px[2] * .15, k = (j * W + i) * 4; for (let c = 0; c < 3; c++) data[k + c] = hf(Math.max(0, lerp(px[c], l * 1.05, A.grey)) + A.add[c]); data[k + 3] = hf(1); } };
  // a few rows per frame keep the table fresh; everything at once when the clock jumps
  A.update = (sy, grey, add) => {
    const jump = Math.abs(sy - A.sy) > .03 || Math.abs(grey - A.grey) > .1; A.sy = sy; A.grey = grey; A.add = add; const n = jump ? H : 2; for (let i = 0; i < n; i++) { rowAt(A.row, sy); A.row = (A.row + 1) % H; } tex.needsUpdate = true;
    A.hor.fill(0); for (const a of [.35, 1.1, 1.9, 2.8]) { sky(.05, a, sy, px); for (let c = 0; c < 3; c++) A.hor[c] += px[c] / 4; } sky(.9, 1.5, sy, A.top); for (const v of [A.hor, A.top]) { const l = v[0] * .25 + v[1] * .6 + v[2] * .15; for (let c = 0; c < 3; c++) v[c] = lerp(v[c], l * 1.05, grey) + add[c]; }
    tr(.1, Math.max(-.02, sy), A.sunC);
  };
  return A;
})();
const SKYLUT_GLSL = `uniform sampler2D uSkyT; uniform vec2 uSunAz; vec3 skyT(vec3 d){ vec2 h=normalize(d.xz+vec2(1e-4,0.)); float az=acos(clamp(dot(h,uSunAz),-1.,1.))/3.14159; return texture2D(uSkyT,vec2((az*47.+.5)/48.,(sqrt(clamp(d.y,0.,1.))*31.+.5)/32.)).rgb; }`;
const SKYT_U = { uSkyT: { value: ATM.tex }, uSunAz: { value: new THREE.Vector2(1, 0) } };
const SKY_GLSL = `
uniform vec3 top,hor,sunDir,sunCol,cloudCol; uniform float night,cover,time,flatC;
${GLSL_NOISE} ${SKYLUT_GLSL}
vec3 skyColor(vec3 d,bool full){ float mu=max(dot(d,sunDir),0.);
 vec3 c=skyT(d); c+=sunCol*pow(mu,90.)*.16*(1.-.7*cover);
 float cl=0.; if(d.y>.012){ // thin high clouds; the thick ones are volumetric
  vec2 p=d.xz/(d.y+.12)*1.15; vec2 w=vec2(time*.004,time*.0016); float n=fbm2(p*vec2(1.,1.9)+w); n+=.45*fbm2(p*3.1+w*2.3)-.22; float cv=mix(.12+.3*cover,cover,flatC); cl=smoothstep(.62-.42*cv,1.02-.38*cv,n)*smoothstep(.012,.16,d.y)*mix(.55,.95,flatC);
  float n2=fbm2(p*vec2(1.,1.9)+w+sunDir.xz*.16)+.45*fbm2(p*3.1+w*2.3+sunDir.xz*.3)-.22; float lit=clamp(.62+(n-n2)*2.6,0.,1.5); float edge=pow(mu,10.)*(1.-cl)*1.5; vec3 cc=cloudCol*mix(.38,1.15,lit)*(1.-.35*cover*cl)+sunCol*edge*.4; c=mix(c,cc,cl); }
 if(full){ float disc=smoothstep(.99985,.99994,dot(d,sunDir)); c+=sunCol*disc*90.*(1.-cl); 
  if(night>.35&&d.y>0.){ vec3 q=floor(d*260.); float s=step(.9972,h31(q)); c+=vec3(.9,.95,1.1)*s*h31(q+7.)*(night-.35)*2.2*(1.-cl)*smoothstep(0.,.2,d.y)*(.7+.3*sin(time*3.+h31(q)*60.)); } }
 return c; }`;
const skyU = Object.assign({ top: { value: new THREE.Color() }, hor: { value: new THREE.Color() }, sunDir: { value: G.uSun.value }, sunCol: { value: new THREE.Color() }, cloudCol: { value: new THREE.Color() }, night: { value: 0 }, cover: { value: 0.3 }, time: { value: 0 }, moonDir: { value: new THREE.Vector3(0, 1, 0) }, ground: { value: new THREE.Color(0x202020) }, full: { value: 1 }, flatC: { value: 0 } }, SKYT_U);
const skyMat = new THREE.ShaderMaterial({
  uniforms: skyU, side: THREE.BackSide, depthWrite: false, toneMapped: false,
  vertexShader: 'varying vec3 vd; void main(){ vd=position; vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position,1.); gl_Position=p.xyww; }',
  fragmentShader: `varying vec3 vd; uniform vec3 moonDir,ground; uniform float full; ${SKY_GLSL}
 void main(){ vec3 d=normalize(vd); vec3 c; if(full<.5&&d.y<0.){ c=mix(hor*.8,ground,smoothstep(0.,-.12,d.y)); }
 else { c=skyColor(vec3(d.x,abs(d.y),d.z),full>.5);
  if(full>.5){ float m=dot(d,moonDir); if(m>.9991){ vec2 q=(d-moonDir*m).xy*30.; float mr=.55+.45*fbm2(q*3.+4.); c+=vec3(1.,.97,.88)*2.6*mr*night*smoothstep(.9991,.9993,m); } c+=vec3(.5,.55,.7)*pow(max(m,0.),220.)*.35*night; }
  else { float az=atan(d.z,d.x); float bh=.05+.16*h11(floor(az*9.))+.07*h11(floor(az*23.)+40.); float b=step(d.y,bh); vec2 wq=vec2(az*60.,d.y*70.); float win=step(.62,h21(floor(wq)))*step(.25,fract(wq.x))*step(.3,fract(wq.y)); c=mix(c,hor*.22*(1.-night)+ground*.5+vec3(1.,.72,.42)*win*night*.9,b); } }
 gl_FragColor=vec4(c,1.); }` });
const sky = new THREE.Mesh(new THREE.SphereGeometry(500, 32, 20), skyMat); sky.renderOrder = -10; sky.frustumCulled = false; scene.add(sky);
// environment: the sky (plus a rough skyline) prefiltered for reflections and ambient light
const pmrem = new THREE.PMREMGenerator(renderer); let envRT = null, envTod = -9;
const envScene = new THREE.Scene(), envSky = new THREE.Mesh(new THREE.SphereGeometry(50, 32, 20), skyMat.clone()); envSky.material.uniforms = Object.assign({}, skyU, { full: { value: 0 } }); envScene.add(envSky);
function updateEnv(force) {
  if (!force && Math.abs(tod - envTod) < 0.006) return; envTod = tod;
  const old = envRT; envRT = pmrem.fromScene(envScene, 0, 0.1, 100); scene.environment = envRT.texture; if (old) old.dispose();
}
// ---------------- light pool: a fixed number of real lights follows the most relevant sources ----------------
const NPL = QUAL >= 3 ? 7 : QUAL == 2 ? 6 : QUAL == 1 ? 4 : 2;
const poolL = []; for (let i = 0; i < NPL; i++) { const l = new THREE.PointLight(0xffffff, 0, 20, 2); l.position.set(0, -50, 0); scene.add(l); poolL.push(l); }
const lightReq = []; // {x,y,z,color,I,dist,pri}
function reqLight(x, y, z, color, I, dist, pri = 1) { if (I > 0.01) lightReq.push({ x, y, z, color, I, dist, pri }); }
const flashLight = { position: new THREE.Vector3(), intensity: 0, color: 0xffb060 };
const interiorLight = { position: new THREE.Vector3(), intensity: 0, distance: 20, color: 0xfff2e0 };
function commitLights() {
  const cx = camPos.x, cy = camPos.y, cz = camPos.z;
  if (flashLight.intensity > 0.01) reqLight(flashLight.position.x, flashLight.position.y, flashLight.position.z, flashLight.color, flashLight.intensity * 5, 34, 60);
  if (interiorLight.intensity > 0.01) reqLight(interiorLight.position.x, interiorLight.position.y, interiorLight.position.z, interiorLight.color, interiorLight.intensity * 2.4, interiorLight.distance, 40);
  for (const r of lightReq) r.s = r.pri * r.I * r.dist / (6 + Math.hypot(r.x - cx, r.y - cy, r.z - cz));
  lightReq.sort((a, b) => b.s - a.s);
  for (let i = 0; i < NPL; i++) { const l = poolL[i], r = lightReq[i]; if (r) { l.position.set(r.x, r.y, r.z); l.color.setHex(r.color); l.intensity = r.I; l.distance = r.dist; } else l.intensity = 0; }
  lightReq.length = 0;
}
