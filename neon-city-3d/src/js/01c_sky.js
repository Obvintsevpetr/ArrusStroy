// ============================================================
// SKY, SUN, IMAGE-BASED LIGHTING, LIGHT POOL
// ============================================================
const sun = new THREE.DirectionalLight(0xfff2d8, 3); scene.add(sun); scene.add(sun.target);
const SHR = QUAL >= 3 ? 60 : QUAL == 2 ? 48 : 36, SHN = QUAL >= 3 ? 4096 : QUAL == 2 ? 2048 : 1024;
sun.castShadow = true; sun.shadow.mapSize.set(SHN, SHN);
{ const sc = sun.shadow.camera; sc.left = -SHR; sc.right = SHR; sc.top = SHR; sc.bottom = -SHR; sc.near = 1; sc.far = 420; sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.05; sun.shadow.radius = 1.6; }
const SKY_GLSL = `
uniform vec3 top,hor,sunDir,sunCol,cloudCol; uniform float night,cover,time;
${GLSL_NOISE}
vec3 skyColor(vec3 d,bool full){ float h=max(d.y,0.); float mu=max(dot(d,sunDir),0.);
 vec3 c=mix(hor,top,1.-exp(-h*4.2)); c+=hor*exp(-h*14.)*.35;
 c+=sunCol*(pow(mu,6.)*.10+pow(mu,48.)*.25)*(1.-.5*cover);
 float cl=0.; if(d.y>.012){ vec2 p=d.xz/(d.y+.12)*1.15; vec2 w=vec2(time*.004,time*.0016); float n=fbm2(p+w); n+=.45*fbm2(p*3.1+w*2.3)-.22; cl=smoothstep(.62-.42*cover,.98-.38*cover,n)*smoothstep(.012,.13,d.y);
  float n2=fbm2(p+w+sunDir.xz*.16)+.45*fbm2(p*3.1+w*2.3+sunDir.xz*.3)-.22; float lit=clamp(.62+(n-n2)*2.6,0.,1.5); float edge=pow(mu,10.)*(1.-cl)*1.5; vec3 cc=cloudCol*mix(.38,1.15,lit)*(1.-.35*cover*cl)+sunCol*edge*.4; c=mix(c,cc,cl*.95); }
 if(full){ float disc=smoothstep(.99985,.99994,dot(d,sunDir)); c+=sunCol*disc*90.*(1.-cl); 
  if(night>.05&&d.y>0.){ vec3 q=floor(d*260.); float s=step(.9972,h31(q)); c+=vec3(.9,.95,1.1)*s*h31(q+7.)*night*1.6*(1.-cl)*smoothstep(0.,.2,d.y)*(.7+.3*sin(time*3.+h31(q)*60.)); } }
 return c; }`;
const skyU = { top: { value: new THREE.Color() }, hor: { value: new THREE.Color() }, sunDir: { value: G.uSun.value }, sunCol: { value: new THREE.Color() }, cloudCol: { value: new THREE.Color() }, night: { value: 0 }, cover: { value: 0.3 }, time: { value: 0 }, moonDir: { value: new THREE.Vector3(0, 1, 0) }, ground: { value: new THREE.Color(0x202020) }, full: { value: 1 } };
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
