// ============================================================
// CITY: ground, buildings, props, traffic lights, club, shops
// ============================================================
const footprints = []; // for the map: {x0,z0,x1,z1,h,kind}
const GP = LOWQ ? 32 : 40;
const groundTex = canvasTex(W * GP, H * GP, (g) => {
  const noise = (x, y, w, h, base, rgb, n, a = 0.12, s = 2) => { g.fillStyle = base; g.fillRect(x, y, w, h); for (let i = 0; i < n; i++) { g.fillStyle = `rgba(${rgb},${Math.random() * a})`; g.fillRect(x + Math.random() * w, y + Math.random() * h, s, s); } };
  const u = GP / 6; // px per metre
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const t = tile(x, y), px = x * GP, py = y * GP;
    if (t == ROAD) {
      noise(px, py, GP, GP, '#2b2b30', '255,255,255', 30, 0.07); noise(px, py, 0, 0, '#000', '0,0,0', 0);
      for (let i = 0; i < 4; i++) { g.fillStyle = `rgba(0,0,0,${Math.random() * 0.12})`; g.beginPath(); g.ellipse(px + Math.random() * GP, py + Math.random() * GP, R(2, 8), R(2, 6), R(0, 3), 0, 7); g.fill(); }
    } else if (t == WALK || t == BLD) {
      g.fillStyle = '#9a9a9f'; g.fillRect(px, py, GP, GP);
      for (let i = 0; i < 6; i++) for (let j = 0; j < 6; j++) { const v = 150 + Math.random() * 18 | 0; g.fillStyle = `rgb(${v},${v},${v + 4})`; g.fillRect(px + i * u + 0.5, py + j * u + 0.5, u - 1, u - 1); }
    } else if (t == PARK) {
      noise(px, py, GP, GP, '#3e7a35', '30,70,20', 120, 0.25);
      for (let i = 0; i < 30; i++) { g.fillStyle = `rgba(${pick(['110,170,70', '70,120,40', '140,180,90'])},.35)`; g.fillRect(px + Math.random() * GP, py + Math.random() * GP, 1, 2); }
    } else if (t == SAND) noise(px, py, GP, GP, '#d8c08a', '140,110,60', 120, 0.25);
    else if (t == YARD) { noise(px, py, GP, GP, '#3b3b3d', '0,0,0', 60, 0.2); if (x % 2 == 0) { g.fillStyle = 'rgba(220,190,40,.7)'; g.fillRect(px, py + 3, 1.5, GP - 6); } }
    else { g.fillStyle = '#1c3d5c'; g.fillRect(px, py, GP, GP); }
  }
  // park paths to the centre
  for (let bx = 0; bx < 5; bx++) for (let by = 0; by < 5; by++) if (blocks[bx][by].type == 'park') {
    const cx = (bx * 10 + 6) * GP, cy = (by * 10 + 6) * GP; g.strokeStyle = '#b9a47a'; g.lineWidth = GP * 0.35; g.lineCap = 'round';
    g.beginPath(); g.moveTo(cx, (by * 10 + 3) * GP); g.lineTo(cx, (by * 10 + 9) * GP); g.moveTo((bx * 10 + 3) * GP, cy); g.lineTo((bx * 10 + 9) * GP, cy); g.stroke();
    g.beginPath(); g.arc(cx, cy, GP * 1.6, 0, 7); g.stroke();
  }
  // road markings
  const m = GP / 6;
  for (let iy = 0; iy < 6; iy++) for (let ix = 0; ix < 5; ix++) {
    const x0 = ix * 10 * GP, y0 = iy * 10 * GP;
    // horizontal road segment east of this intersection
    const hx0 = x0 + 2 * GP, hx1 = ix < 4 ? x0 + 10 * GP : 46 * GP, ry = y0;
    g.fillStyle = '#e0bb2a'; for (let x = hx0 + 3 * m; x < hx1 - 3 * m; x += 6 * m) g.fillRect(x, ry + GP - 1.2, 3 * m, 2.4);
    g.fillStyle = 'rgba(235,235,235,.85)'; g.fillRect(hx0, ry + 0.3 * m, hx1 - hx0, 1.5); g.fillRect(hx0, ry + 2 * GP - 0.3 * m - 1.5, hx1 - hx0, 1.5);
    if (iy < 5) {
      const vy0 = y0 + 2 * GP, vy1 = y0 + 10 * GP, rx = x0;
      g.fillStyle = '#e0bb2a'; for (let y = vy0 + 3 * m; y < vy1 - 3 * m; y += 6 * m) g.fillRect(rx + GP - 1.2, y, 2.4, 3 * m);
      g.fillStyle = 'rgba(235,235,235,.85)'; g.fillRect(rx + 0.3 * m, vy0, 1.5, vy1 - vy0); g.fillRect(rx + 2 * GP - 0.3 * m - 1.5, vy0, 1.5, vy1 - vy0);
    }
    // zebra crossings + stop lines on 4 sides
    g.fillStyle = 'rgba(240,240,240,.9)';
    const zb = (x, y, w, h, vert) => { for (let k = 0; k < 7; k++) vert ? g.fillRect(x + k * (w / 7) + 1, y, w / 7 - 3, h) : g.fillRect(x, y + k * (h / 7) + 1, w, h / 7 - 3); };
    if (iy > 0) { zb(x0, y0 - 3.2 * m, 2 * GP, 3 * m, true); g.fillRect(x0 + GP, y0 - 4 * m, GP, 2); }
    if (iy < 5) { zb(x0, y0 + 2 * GP + 0.2 * m, 2 * GP, 3 * m, true); g.fillRect(x0, y0 + 2 * GP + 3.8 * m, GP, 2); }
    if (ix > 0) { zb(x0 - 3.2 * m, y0, 3 * m, 2 * GP, false); g.fillRect(x0 - 4 * m, y0, 2, GP); }
    zb(x0 + 2 * GP + 0.2 * m, y0, 3 * m, 2 * GP, false); g.fillRect(x0 + 2 * GP + 3.8 * m, y0 + GP, 2, GP);
    // manholes
    g.fillStyle = '#1e1e22'; g.beginPath(); g.arc(x0 + 2 * GP + 10 * m, y0 + 0.6 * GP, 0.45 * m, 0, 7); g.fill(); g.strokeStyle = '#3a3a40'; g.lineWidth = 1; g.stroke();
  }
  // curb edge
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (tile(x, y) == WALK) {
    const px = x * GP, py = y * GP; g.fillStyle = '#c4c4c8'; const c = 0.25 * m;
    if (tile(x - 1, y) == ROAD) g.fillRect(px, py, c, GP); if (tile(x + 1, y) == ROAD) g.fillRect(px + GP - c, py, c, GP);
    if (tile(x, y - 1) == ROAD) g.fillRect(px, py, GP, c); if (tile(x, y + 1) == ROAD) g.fillRect(px, py + GP - c, GP, c);
  }
});
groundTex.minFilter = THREE.LinearMipmapLinearFilter;
const ground = new THREE.Mesh(new THREE.PlaneGeometry(WX, WZ), new THREE.MeshLambertMaterial({ map: groundTex }));
ground.rotation.x = -Math.PI / 2; ground.position.set(WX / 2, 0, WZ / 2); ground.receiveShadow = true; scene.add(ground);
const outer = new THREE.Mesh(new THREE.PlaneGeometry(3000, 3000), mat(0x34452c)); outer.rotation.x = -Math.PI / 2; outer.position.set(WX / 2 - 1000, -0.05, WZ / 2); scene.add(outer);
const waterTex = canvasTex(256, 256, (g, w, h) => { const gr = g.createLinearGradient(0, 0, w, h); gr.addColorStop(0, '#1a5480'); gr.addColorStop(1, '#22608c'); g.fillStyle = gr; g.fillRect(0, 0, w, h); for (let i = 0; i < 400; i++) { g.strokeStyle = `rgba(255,255,255,${Math.random() * 0.16})`; g.lineWidth = 1; const x = Math.random() * w, y = Math.random() * h; g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(x + 6, y - 2, x + 12, y); g.stroke(); } }, true);
waterTex.repeat.set(70, 70);
const water = new THREE.Mesh(new THREE.PlaneGeometry(2000, 2000), new THREE.MeshPhongMaterial({ map: waterTex, shininess: 120, specular: 0x9fc4e0, transparent: true, opacity: 0.93 }));
water.rotation.x = -Math.PI / 2; water.position.set(288 + 1000, -0.6, WZ / 2); water.receiveShadow = true; scene.add(water);

// ---------------- facade textures (4 cols x 4 floors per texture; 4 m x 3.5 m cells) ----------------
const WINW = 16, WINH = 14;
function facade(kind) {
  const lit = []; for (let i = 0; i < 16; i++) lit.push(Math.random() < 0.42 ? pick(kind == 'office' ? ['#cfe6ff', '#e8f2ff', '#bcd8ff'] : ['#ffd38a', '#ffe9b8', '#ffc97a', '#ffb6d9']) : null);
  const map = canvasTex(512, 512, g => {
    if (kind == 'office') {
      g.fillStyle = '#d8dde4'; g.fillRect(0, 0, 512, 512);
      for (let cy = 0; cy < 4; cy++) for (let cx = 0; cx < 4; cx++) {
        const x = cx * 128, y = cy * 128, gr = g.createLinearGradient(x, y, x + 128, y + 128);
        gr.addColorStop(0, '#5d7c99'); gr.addColorStop(0.45, '#2c4257'); gr.addColorStop(0.55, '#3c5874'); gr.addColorStop(1, '#22364a');
        g.fillStyle = gr; g.fillRect(x + 4, y + 22, 120, 102);
        g.fillStyle = '#8c98a6'; g.fillRect(x + 62, y + 22, 4, 102);
        g.fillStyle = 'rgba(255,255,255,.12)'; g.beginPath(); g.moveTo(x + 4, y + 124); g.lineTo(x + 50, y + 22); g.lineTo(x + 70, y + 22); g.lineTo(x + 24, y + 124); g.fill();
      }
    } else if (kind == 'brick') {
      g.fillStyle = '#c9b8a6'; g.fillRect(0, 0, 512, 512);
      for (let y = 0; y < 512; y += 8) for (let x = -(y / 8 % 2) * 10; x < 512; x += 20) { const v = 190 + Math.random() * 40 | 0; g.fillStyle = `rgb(${v},${v - 20 | 0},${v - 35 | 0})`; g.fillRect(x + 1, y + 1, 18, 6); }
      for (let cy = 0; cy < 4; cy++) for (let cx = 0; cx < 4; cx++) {
        const x = cx * 128, y = cy * 128;
        g.fillStyle = '#eeeeee'; g.fillRect(x + 30, y + 26, 68, 84); g.fillRect(x + 24, y + 108, 80, 8);
        const gr = g.createLinearGradient(x, y + 30, x + 60, y + 106); gr.addColorStop(0, '#4a5868'); gr.addColorStop(1, '#202a36'); g.fillStyle = gr; g.fillRect(x + 35, y + 31, 58, 74);
        g.fillStyle = '#eeeeee'; g.fillRect(x + 62, y + 31, 4, 74); g.fillRect(x + 35, y + 60, 58, 3);
        g.fillStyle = 'rgba(80,40,20,.35)'; g.fillRect(x + 28, y + 18, 72, 8);
      }
    } else {
      g.fillStyle = '#e4ddd0'; g.fillRect(0, 0, 512, 512);
      for (let cy = 0; cy < 4; cy++) { g.fillStyle = 'rgba(0,0,0,.12)'; g.fillRect(0, cy * 128 + 122, 512, 6); g.fillStyle = 'rgba(255,255,255,.4)'; g.fillRect(0, cy * 128 + 118, 512, 4); }
      for (let cy = 0; cy < 4; cy++) for (let cx = 0; cx < 4; cx++) {
        const x = cx * 128, y = cy * 128;
        g.fillStyle = '#7a6a58'; g.fillRect(x + 36, y + 20, 56, 90);
        const gr = g.createLinearGradient(x, y + 20, x + 50, y + 110); gr.addColorStop(0, '#56677a'); gr.addColorStop(1, '#232c38'); g.fillStyle = gr;
        g.beginPath(); g.moveTo(x + 40, y + 108); g.lineTo(x + 40, y + 40); g.arc(x + 64, y + 40, 24, Math.PI, 0); g.lineTo(x + 88, y + 108); g.fill();
        g.fillStyle = '#efe8da'; g.fillRect(x + 62, y + 22, 4, 86); g.fillRect(x + 32, y + 106, 64, 6);
        g.fillStyle = '#4f6b4a'; g.fillRect(x + 22, y + 22, 12, 86); g.fillRect(x + 94, y + 22, 12, 86);
      }
    }
  }, true);
  const em = canvasTex(512, 512, g => {
    g.fillStyle = '#000'; g.fillRect(0, 0, 512, 512);
    for (let i = 0; i < 16; i++) if (lit[i]) {
      const x = (i % 4) * 128, y = Math.floor(i / 4) * 128; g.fillStyle = lit[i];
      if (kind == 'office') g.fillRect(x + 4, y + 22, 120, 102); else if (kind == 'brick') g.fillRect(x + 35, y + 31, 58, 74); else { g.beginPath(); g.moveTo(x + 40, y + 108); g.lineTo(x + 40, y + 40); g.arc(x + 64, y + 40, 24, Math.PI, 0); g.lineTo(x + 88, y + 108); g.fill(); }
      g.fillStyle = 'rgba(0,0,0,.35)'; g.fillRect(x + 40 + Math.random() * 40, y + 60, 14, 60);
    }
  }, true);
  return new THREE.MeshLambertMaterial({ map, emissiveMap: em, emissive: 0xffffff, emissiveIntensity: 0, vertexColors: true });
}
const FAC = { office: facade('office'), brick: facade('brick'), classic: facade('classic') };
const storeTex = canvasTex(512, 128, g => {
  g.fillStyle = '#2a2a2e'; g.fillRect(0, 0, 512, 128);
  for (let i = 0; i < 4; i++) {
    const x = i * 128; const gr = g.createLinearGradient(x, 20, x, 128); gr.addColorStop(0, '#3d5468'); gr.addColorStop(1, '#1c2633');
    g.fillStyle = gr; g.fillRect(x + 6, 22, 116, 100);
    for (let k = 0; k < 6; k++) { g.fillStyle = `hsl(${Math.random() * 360},45%,${35 + Math.random() * 25}%)`; g.fillRect(x + 12 + Math.random() * 90, 70 + Math.random() * 40, 10 + Math.random() * 14, 12 + Math.random() * 20); }
    g.fillStyle = 'rgba(255,255,255,.1)'; g.fillRect(x + 6, 22, 116, 8); g.fillStyle = '#555'; g.fillRect(x + 62, 22, 3, 100);
  }
  g.fillStyle = '#111'; g.fillRect(0, 0, 512, 18);
}, true);
const storeEm = canvasTex(512, 128, g => { g.fillStyle = '#000'; g.fillRect(0, 0, 512, 128); for (let i = 0; i < 4; i++) { if (Math.random() < 0.75) { g.fillStyle = pick(['#ffe2a8', '#fff4d8', '#ffd0a0']); g.fillRect(i * 128 + 6, 22, 116, 100); } } }, true);
const storeMat = new THREE.MeshLambertMaterial({ map: storeTex, emissiveMap: storeEm, emissive: 0xffffff, emissiveIntensity: 0.25 });

function signTex(text, col, bg, w = 512, h = 128) {
  return canvasTex(w, h, (g) => {
    g.fillStyle = bg || '#120818'; g.fillRect(0, 0, w, h); g.strokeStyle = col; g.lineWidth = 6; g.shadowColor = col; g.shadowBlur = 18; g.strokeRect(8, 8, w - 16, h - 16);
    g.font = `bold ${Math.floor(h * 0.56)}px system-ui,Arial`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = '#fff'; g.fillText(text, w / 2, h * 0.53, w - 30); g.fillStyle = col; g.globalAlpha = .55; g.fillText(text, w / 2, h * 0.53, w - 30);
  });
}
function addSign(text, col, x, y, z, ry, w = 6, h = 1.5) {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ map: signTex(text, col), toneMapped: false }));
  m.position.set(x, y, z); m.rotation.y = ry; scene.add(m); return m;
}

// ---------------- batches ----------------
const FB = { office: new Batch(), brick: new Batch(), classic: new Batch() };
const pB = new Batch(), metalB = new Batch(), bulbB = new Batch(), storeB = new Batch(), glowB = new Batch(), poolB = new Batch();
const shopNames = [['ШАУРМА', '#ffb02e'], ['АПТЕКА', '#2eff7a'], ['БАР «ЁЖ»', '#ff3fd0'], ['ОТЕЛЬ', '#ffd84f'], ['ЛОМБАРД', '#ff5a3f'], ['КАЗИНО', '#ff3fd0'], ['ПИЦЦА', '#ff8a2e'], ['ТАТУ', '#b46bff'], ['КИНО', '#3fdcff'], ['БАНК', '#7dff8a'], ['КАРАОКЕ', '#ff6ad5'], ['КОФЕЙНЯ', '#ffc27a'], ['ЦВЕТЫ', '#ff7ab8'], ['ПАРИКМАХЕРСКАЯ', '#7ad4ff']];
const bTint = { office: [0xd8e0ea, 0xc8d4e2, 0xe0e4e8, 0xb8c4d0], brick: [0xd09070, 0xc08068, 0xe0a080, 0xb07a60, 0xd8b090], classic: [0xf0e6d0, 0xe8d8c0, 0xd8e0d0, 0xf0d8c8, 0xe0d0e8] };
function facadeBox(batch, x0, z0, x1, z1, y0, h, color) {
  const sx = x1 - x0, sz = z1 - z0, g = new THREE.BoxGeometry(sx, h, sz), uv = g.attributes.uv;
  const faces = [[sz, h], [sz, h], [0, 0], [0, 0], [sx, h], [sx, h]];
  for (let f = 0; f < 6; f++) for (let i = 0; i < 4; i++) { const k = f * 4 + i, [fw, fh] = faces[f]; uv.setXY(k, uv.getX(k) * fw / WINW, uv.getY(k) * fh / WINH + (f == 2 || f == 3 ? 0 : (y0 > 0 ? 0 : 0))); }
  g.translate((x0 + x1) / 2, y0 + h / 2, (z0 + z1) / 2); batch.add(g, color);
}
function building(x0, z0, x1, z1, h, style, color, streetFaces, opts = {}) {
  const sx = x1 - x0, sz = z1 - z0;
  facadeBox(FB[style], x0, z0, x1, z1, 0, h, color);
  const dark = new THREE.Color(color).multiplyScalar(style == 'office' ? 0.55 : 0.75).getHex();
  // plinth & cornice
  pB.box((x0 + x1) / 2, 0.3, (z0 + z1) / 2, sx + 0.16, 0.6, sz + 0.16, 0x6a6a70);
  pB.box((x0 + x1) / 2, h + 0.25, (z0 + z1) / 2, sx + 0.5, 0.5, sz + 0.5, dark);
  pB.box((x0 + x1) / 2, h + 0.7, (z0 + z1) / 2, sx - 0.2, 0.4, sz - 0.2, 0x4a4a50);
  if (style == 'classic') pB.box((x0 + x1) / 2, 4.1, (z0 + z1) / 2, sx + 0.3, 0.3, sz + 0.3, dark);
  // storefronts on street faces
  if (streetFaces && !opts.noStore) for (const f of streetFaces) {
    const len = (f == 'n' || f == 's') ? sx : sz;
    const g = new THREE.PlaneGeometry(len - 0.4, 3.6); const uv = g.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setX(i, uv.getX(i) * (len - 0.4) / 8);
    if (f == 's') g.translate((x0 + x1) / 2, 2.4, z1 + 0.05); if (f == 'n') { g.rotateY(Math.PI); g.translate((x0 + x1) / 2, 2.4, z0 - 0.05); }
    if (f == 'e') { g.rotateY(Math.PI / 2); g.translate(x1 + 0.05, 2.4, (z0 + z1) / 2); } if (f == 'w') { g.rotateY(-Math.PI / 2); g.translate(x0 - 0.05, 2.4, (z0 + z1) / 2); }
    storeB.add(g);
  }
  // balconies (brick) on street faces
  if (style == 'brick' && streetFaces) for (const f of streetFaces) {
    const len = (f == 'n' || f == 's') ? sx : sz, n = Math.floor(len / 4);
    for (let fl = 1; fl < Math.floor(h / 3.5); fl++) for (let c = 0; c < n; c++) if ((c + fl) % 3 == 0) {
      const t = (c + 0.5) * 4 - len / 2 + (len - n * 4) / 2, y = fl * 3.5;
      if (f == 's' || f == 'n') { const z = f == 's' ? z1 + 0.55 : z0 - 0.55, x = (x0 + x1) / 2 + t; pB.box(x, y, z, 3, 0.15, 1.1, 0x9a9a9a); metalB.box(x, y + 0.55, z + (f == 's' ? 0.52 : -0.52), 3, 0.05, 0.05, 0x222222); metalB.box(x, y + 0.3, z + (f == 's' ? 0.52 : -0.52), 3, 0.5, 0.02, 0x333333); }
      else { const x = f == 'e' ? x1 + 0.55 : x0 - 0.55, z = (z0 + z1) / 2 + t; pB.box(x, y, z, 1.1, 0.15, 3, 0x9a9a9a); metalB.box(x + (f == 'e' ? 0.52 : -0.52), y + 0.55, z, 0.05, 0.05, 3, 0x222222); metalB.box(x + (f == 'e' ? 0.52 : -0.52), y + 0.3, z, 0.02, 0.5, 3, 0x333333); }
    }
  }
  // rooftop
  const n = 1 + Math.floor(rnd() * 3);
  for (let i = 0; i < n; i++) {
    const ax = x0 + 3 + rnd() * (sx - 6), az = z0 + 3 + rnd() * (sz - 6), k = rnd();
    if (k < 0.45) { pB.box(ax, h + 1.5, az, 2.2, 1.2, 1.6, 0xb8bcc0); metalB.cyl(ax, h + 2.12, az, 0.5, 0.5, 0.05, 12, 0x555555); }
    else if (k < 0.75) { pB.cyl(ax, h + 2.6, az, 1.1, 1.1, 2.2, 12, 0x7a5a3a); pB.cyl(ax, h + 3.9, az, 0.2, 1.2, 0.5, 12, 0x6a4a2a); for (const [dx, dz] of [[-0.8, -0.8], [0.8, -0.8], [-0.8, 0.8], [0.8, 0.8]]) metalB.box(ax + dx, h + 1.3, az + dz, 0.12, 1.2, 0.12, 0x333333); }
    else { pB.box(ax, h + 2.2, az, 3, 2.6, 2.6, dark); pB.box(ax + 1.51, h + 1.9, az, 0.02, 1.9, 0.9, 0x5a4a3a); }
  }
  if (h > 40 && rnd() < 0.6) { metalB.cyl((x0 + x1) / 2, h + 7, (z0 + z1) / 2, 0.12, 0.25, 12, 6, 0x999999); bulbB.sph((x0 + x1) / 2, h + 13.1, (z0 + z1) / 2, 0.35, 0.35, 0.35, 0xff2020, 6); }
  if (h > 25) metalB.box(x0 + 0.5, h / 2, (z0 + z1) / 2, 0.12, h - 2, 0.12, 0x555555);
  cgFill(x0, z0, x1, z1, 1, Math.min(60, h + 1));
  footprints.push({ x0, z0, x1, z1, h, kind: opts.kind || 'bld' });
}
function shopSign(x0, z0, x1, z1, f) {
  const [t, c] = shopNames[Math.floor(rnd() * shopNames.length)];
  const ac = pick([0xa02828, 0x2a6a3a, 0x30409a, 0xd0a020, 0x6a2a8a, 0x1a1a1a]);
  const len = (f == 'n' || f == 's') ? x1 - x0 : z1 - z0, w = Math.min(7, len - 1);
  // awning: sloped box + valance
  const aw = (px, pz, ry) => { const g = new THREE.BoxGeometry(w, 0.08, 1.6); g.rotateX(0.25); g.rotateY(ry); g.translate(px, 4.35, pz); pB.add(g, ac); };
  if (f == 's') { addSign(t, c, (x0 + x1) / 2, 5.3, z1 + 0.07, 0, w * 0.8, 1.1); aw((x0 + x1) / 2, z1 + 0.75, 0); }
  if (f == 'n') { addSign(t, c, (x0 + x1) / 2, 5.3, z0 - 0.07, Math.PI, w * 0.8, 1.1); aw((x0 + x1) / 2, z0 - 0.75, Math.PI); }
  if (f == 'e') { addSign(t, c, x1 + 0.07, 5.3, (z0 + z1) / 2, Math.PI / 2, w * 0.8, 1.1); aw(x1 + 0.75, (z0 + z1) / 2, Math.PI / 2); }
  if (f == 'w') { addSign(t, c, x0 - 0.07, 5.3, (z0 + z1) / 2, -Math.PI / 2, w * 0.8, 1.1); aw(x0 - 0.75, (z0 + z1) / 2, -Math.PI / 2); }
}

// ---------------- street furniture ----------------
const treeList = [];
function tree(x, z, s = 1, palm) {
  treeList.push({ x, z, s });
  if (palm) {
    for (let i = 0; i < 6; i++) pB.cyl(x + i * 0.05, 0.5 + i, z, 0.17 - i * 0.012, 0.2 - i * 0.012, 1.05, 7, 0x8a6a3a);
    for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2; const g = new THREE.BoxGeometry(3.2 * s, 0.05, 0.8 * s); g.translate(1.5 * s, 0, 0); g.rotateZ(-0.4 - (i % 2) * 0.2); g.rotateY(a); g.translate(x + 0.3, 6.2 * s, z); pB.add(g, i % 2 ? 0x3c8a30 : 0x2f7a28); }
  } else {
    pB.cyl(x, 1.5 * s, z, 0.15 * s, 0.24 * s, 3 * s, 7, 0x5a3e25);
    const cols = [0x2f6e2f, 0x3a7d32, 0x2a5e2a, 0x467f2e, 0x356e2a];
    for (let i = 0; i < 5; i++) pB.ico(x + R(-0.9, 0.9) * s, (3.6 + R(-0.3, 1.2)) * s, z + R(-0.9, 0.9) * s, R(1.1, 1.7) * s, pick(cols), R(0.8, 1.05), 1);
    pB.box(x, 0.03, z, 1.4, 0.06, 1.4, 0x3a3a3a);
  }
  addPole(x, z, 0.3 * s);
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
  for (let i = 0; i < 3; i++) { const [px, pz] = P(0, -0.25 + i * 0.17); pB.box(px, 0.46, pz, 1.8, 0.05, 0.13, 0x8a5a2a, ry); }
  for (let i = 0; i < 2; i++) { const [px, pz] = P(0, 0.12 + 0.0); pB.box(px, 0.75 + i * 0.18, pz + 0, 1.8, 0.12, 0.04, 0x8a5a2a, ry); }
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
    else if (sp < 0.45) { const m = Math.round(r.x0 + (r.x1 - r.x0) * R(0.4, 0.6)); lots.push([r.x0, r.z0, m, r.z1], [m, r.z0, r.x1, r.z1]); }
    else if (sp < 0.7) { const m = Math.round(r.z0 + (r.z1 - r.z0) * R(0.4, 0.6)); lots.push([r.x0, r.z0, r.x1, m], [r.x0, m, r.x1, r.z1]); }
    else { const mx = (r.x0 + r.x1) / 2, mz = (r.z0 + r.z1) / 2; lots.push([r.x0, r.z0, mx, mz], [mx, r.z0, r.x1, mz], [r.x0, mz, mx, r.z1], [mx, mz, r.x1, r.z1]); }
    for (const l of lots) {
      const faces = []; if (l[1] == r.z0) faces.push('n'); if (l[3] == r.z1) faces.push('s'); if (l[0] == r.x0) faces.push('w'); if (l[2] == r.x1) faces.push('e');
      if (b.type == 'hosp') { building(...l, 24, 'office', 0xf2f4f6, faces, { kind: 'hosp', noStore: true }); continue; }
      if (b.type == 'garage') { building(...l, 9, 'brick', 0xa08a70, faces, { kind: 'garage', noStore: true }); continue; }
      const h = Math.round(lerp(10, 72, Math.pow(rnd(), 1.7))), style = h > 38 ? (rnd() < 0.75 ? 'office' : 'brick') : pick(['brick', 'classic', 'classic', 'office']);
      building(...l, h, style, pick(bTint[style]), faces);
      for (const f of faces) if (rnd() < 0.55) shopSign(...l, f);
      if (h > 30 && rnd() < 0.35) {
        const t = pick([['НЕОН-КОЛА', '#ff3020'], ['АЭРО-НЕОН', '#3fdcff'], ['ПЕЛЬМЕНИ «ДЕД»', '#ffd84f'], ['БАНК «РУБЛЬ»', '#7dff8a'], ['ТАКСИ 5-55-55', '#ffd84f']]);
        const bbx = (l[0] + l[2]) / 2, bbz = l[1] + 3;
        metalB.box(bbx - 4, h + 2.5, bbz, 0.25, 4, 0.25, 0x333333); metalB.box(bbx + 4, h + 2.5, bbz, 0.25, 4, 0.25, 0x333333);
        addSign(t[0], t[1], bbx, h + 5, bbz - 0.15, Math.PI, 12, 3);
      }
    }
    if (b.type == 'hosp') {
      const cx = (r.x0 + r.x1) / 2;
      addSign('БОЛЬНИЦА', '#ff3030', cx, 9, r.z1 + 0.08, 0, 10, 2.2);
      const cross = canvasTex(128, 128, g => { g.fillStyle = '#fff'; g.fillRect(0, 0, 128, 128); g.fillStyle = '#e01818'; g.fillRect(44, 10, 40, 108); g.fillRect(10, 44, 108, 40); });
      const cm = new THREE.Mesh(new THREE.PlaneGeometry(5, 5), new THREE.MeshBasicMaterial({ map: cross, toneMapped: false })); cm.position.set(cx, 16, r.z1 + 0.08); scene.add(cm);
      pB.box(cx, 3.3, r.z1 + 2.5, 10, 0.3, 5, 0xdddddd); metalB.box(cx - 4.8, 1.6, r.z1 + 4.8, 0.2, 3.2, 0.2, 0xcccccc); metalB.box(cx + 4.8, 1.6, r.z1 + 4.8, 0.2, 3.2, 0.2, 0xcccccc);
      addPole(cx - 4.8, r.z1 + 4.8, 0.2); addPole(cx + 4.8, r.z1 + 4.8, 0.2);
      POIS.push({ x: cx, z: r.z1 + 3, icon: '✚', name: 'Больница', col: '#ff4040' });
    }
    if (b.type == 'garage') {
      const cx = (r.x0 + r.x1) / 2;
      const gd = canvasTex(256, 128, g => { g.fillStyle = '#6a6a6a'; g.fillRect(0, 0, 256, 128); for (let i = 0; i < 128; i += 9) { g.fillStyle = '#555'; g.fillRect(0, i, 256, 3); } g.fillStyle = '#d0a020'; for (let i = 0; i < 256; i += 32) g.fillRect(i, 0, 16, 7); });
      const gm = new THREE.Mesh(new THREE.PlaneGeometry(10, 5), new THREE.MeshLambertMaterial({ map: gd })); gm.position.set(cx, 2.5, r.z0 - 0.08); gm.rotation.y = Math.PI; scene.add(gm);
      addSign('ГАРАЖ ВИКТОРА', '#ffb02e', cx, 6.6, r.z0 - 0.09, Math.PI, 9, 1.8);
      POIS.push({ x: cx, z: r.z0 - 3, icon: '🔧', name: 'Гараж', col: '#ffb02e' });
    }
  } else if (b.type == 'yard') {
    const fc = 0x6a6a6a, gate0 = (r.x0 + r.x1) / 2 - 5, gate1 = gate0 + 10;
    const fence = (x0, z0, x1, z1) => { pB.box((x0 + x1) / 2, 1.3, (z0 + z1) / 2, Math.max(0.12, x1 - x0), 2.6, Math.max(0.12, z1 - z0), fc); cgFill(x0 - 0.25, z0 - 0.25, x1 + 0.25, z1 + 0.25, 1, 2.6); };
    fence(r.x0, r.z0, gate0, r.z0); fence(gate1, r.z0, r.x1, r.z0); fence(r.x0, r.z1, r.x1, r.z1); fence(r.x0, r.z0, r.x0, r.z1); fence(r.x1, r.z0, r.x1, r.z1);
    for (let x = r.x0; x <= r.x1; x += 3) metalB.box(x, 1.4, r.z1, 0.1, 2.8, 0.1, 0x444444);
    building(r.x0 + 4, r.z1 - 12, r.x1 - 4, r.z1 - 1, 10, 'brick', 0x9a8a7a, null, { kind: 'yard', noStore: true });
    addSign('СКЛАД №7', '#ffd84f', (r.x0 + r.x1) / 2, 7, r.z1 - 12.09, Math.PI, 8, 1.8);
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
  const fl = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 - 1.2, z1 - z0 - 1.2), new THREE.MeshPhongMaterial({ map: floorT, shininess: 90 })); fl.rotation.x = -Math.PI / 2; fl.position.set(96, 0.03, 96); fl.receiveShadow = true; scene.add(fl);
  for (let i = 0; i < 4; i++) { const m = i % 2 ? neonC : neonP; nb(96, 2 + i * 1.6, z0 + 0.65, x1 - x0 - 2, 0.06, 0.05, m); nb(x1 - 0.65, 2 + i * 1.6, 96, 0.05, 0.06, z1 - z0 - 2, m); nb(x0 + 0.65, 2 + i * 1.6, 96, 0.05, 0.06, z1 - z0 - 2, m); }
  const st = new THREE.Mesh(new THREE.CylinderGeometry(6, 6.2, 0.6, 40), new THREE.MeshPhongMaterial({ color: 0x1a0822, shininess: 120 })); st.position.set(96, 0.3, 90); st.receiveShadow = true; scene.add(st);
  const ring = new THREE.Mesh(new THREE.TorusGeometry(6.1, 0.07, 6, 64), neonP); ring.rotation.x = Math.PI / 2; ring.position.set(96, 0.6, 90); scene.add(ring);
  for (let z = 84; z < 96; z += 0.5) for (let x = 90; x < 102; x += 0.5) if (d2(x + 0.25, z + 0.25, 96, 90) < 6.2) cgFill(x, z, x + 0.5, z + 0.5, 1, 0.6);
  const chrome = new THREE.MeshPhongMaterial({ color: 0xdddddd, shininess: 200, specular: 0xffffff });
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
const discoBall = new THREE.Mesh(new THREE.IcosahedronGeometry(0.8, 2), new THREE.MeshPhongMaterial({ color: 0xffffff, shininess: 250, specular: 0xffffff, flatShading: true, emissive: 0x333333 }));
discoBall.position.set(96, 7.8, 96); scene.add(discoBall);
const clubLights = [0xff3fd0, 0x3fdcff, 0xb46bff].map(c => { const l = new THREE.PointLight(c, 2.2, 24, 1.6); l.position.set(96, 7, 96); scene.add(l); return l; });
const beams = [];
for (let i = 0; i < 6; i++) {
  const g = new THREE.ConeGeometry(1.6, 9, 16, 1, true); g.translate(0, -4.5, 0);
  const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ color: [0xff3fd0, 0x3fdcff, 0xffd84f][i % 3], transparent: true, opacity: 0.1, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, toneMapped: false }));
  m.position.set(84 + (i % 3) * 12, 8.8, i < 3 ? 84 : 108); scene.add(m); beams.push(m);
}

// ---------------- SHOPS (enterable) ----------------
function makeShop(key, x0, z0, x1, z1, title, col, kind) {
  const hh = 4.6, t = 0.3, dx = (x0 + x1) / 2, dw = 1.2;
  const B2 = new Batch(), wc = kind == 'gun' ? 0x9a8a72 : 0xd8d4cc;
  B2.box((x0 + x1) / 2, hh / 2, z0 + t / 2, x1 - x0, hh, t, wc); B2.box(x0 + t / 2, hh / 2, (z0 + z1) / 2, t, hh, z1 - z0, wc); B2.box(x1 - t / 2, hh / 2, (z0 + z1) / 2, t, hh, z1 - z0, wc);
  // front: low wall + top band + pillars, glass in between, door gap
  B2.box((x0 + x1) / 2, 0.35, z1 - t / 2, x1 - x0, 0.7, t, 0x2a2a2a); B2.box((x0 + x1) / 2, 3.9, z1 - t / 2, x1 - x0, 1.4, t, 0x2a2a2a);
  for (const px of [x0 + 0.2, dx - dw - 0.1, dx + dw + 0.1, x1 - 0.2]) B2.box(px, 1.6, z1 - t / 2, 0.3, 3.2, t + 0.04, 0x2a2a2a);
  B2.box((x0 + x1) / 2, hh + 0.2, (z0 + z1) / 2, x1 - x0 + 0.4, 0.4, z1 - z0 + 0.4, 0x3a3a3a);
  // floor & ceiling
  const ft = canvasTex(128, 128, g => { g.fillStyle = kind == 'gun' ? '#8a7258' : '#e8e8e4'; g.fillRect(0, 0, 128, 128); g.strokeStyle = 'rgba(0,0,0,.2)'; g.lineWidth = 2; g.strokeRect(0, 0, 64, 64); g.strokeRect(64, 64, 64, 64); g.strokeRect(64, 0, 64, 64); g.strokeRect(0, 64, 64, 64); }, true);
  ft.repeat.set((x1 - x0) / 1.2, (z1 - z0) / 1.2);
  const fl = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 - 0.6, z1 - z0 - 0.6), new THREE.MeshPhongMaterial({ map: ft, shininess: 60 })); fl.rotation.x = -Math.PI / 2; fl.position.set((x0 + x1) / 2, 0.025, (z0 + z1) / 2); fl.receiveShadow = true; scene.add(fl);
  const ceil = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 - 0.6, z1 - z0 - 0.6), mat(0xf4f4f0)); ceil.rotation.x = Math.PI / 2; ceil.position.set((x0 + x1) / 2, hh - 0.02, (z0 + z1) / 2); scene.add(ceil);
  for (let x = x0 + 2.5; x < x1 - 1.5; x += 4) for (let z = z0 + 2.5; z < z1 - 1.5; z += 4) glowB.box(x, hh - 0.06, z, 1.6, 0.04, 0.5, 0xffffff);
  // glass
  const glass = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0 - 0.4, 2.5), new THREE.MeshPhongMaterial({ color: 0x9fc8e0, transparent: true, opacity: 0.22, shininess: 200, specular: 0xffffff, side: THREE.DoubleSide, depthWrite: false })); glass.position.set((x0 + x1) / 2, 1.95, z1 - t / 2); scene.add(glass);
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
        for (let z = sz0 + 0.15; z < sz1 - 0.15; z += R(0.16, 0.3)) for (const side of [-1, 1]) { const hgt = R(0.15, 0.34); B2.box(sx + side * 0.28, 0.32 + lv * 0.45 + hgt / 2, z, 0.3, hgt, R(0.08, 0.14), pick([0xd03030, 0x30a0d0, 0xe0c020, 0x30b050, 0xe07020, 0xffffff, 0x8040c0, 0xf0a0c0])); }
      }
      cgFill(sx - 0.6, sz0, sx + 0.6, sz1, 1, 2);
    }
    // fridges on back wall
    for (let x = x0 + 1.2; x < x1 - 1.5; x += 1.4) {
      B2.box(x, 1.1, z0 + 0.75, 1.3, 2.2, 0.9, 0xeeeeee);
      for (let lv = 0; lv < 4; lv++) for (let k = 0; k < 6; k++) glowB.cyl(x - 0.5 + k * 0.2, 0.45 + lv * 0.45, z0 + 1.05, 0.05, 0.05, 0.3, 6, pick([0xff3030, 0x30ff60, 0xffe030, 0x30a0ff, 0xff8a30]));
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
    const gl2 = new THREE.Mesh(new THREE.BoxGeometry(x1 - x0 - 4, 0.3, 1.0), new THREE.MeshPhongMaterial({ color: 0xaaccdd, transparent: true, opacity: 0.25, shininess: 200 })); gl2.position.set((x0 + x1) / 2, 1.15, z0 + 4.5); scene.add(gl2);
    cgFill(x0 + 2, z0 + 4, x1 - 2, z0 + 5, 1, 1.3); cgFill(x0, z0, x1, z0 + 0.9, 1, 3);
    // target posters
    const tg = canvasTex(128, 180, g => { g.fillStyle = '#f4f0e0'; g.fillRect(0, 0, 128, 180); g.fillStyle = '#111'; g.beginPath(); g.arc(64, 50, 26, 0, 7); g.fill(); g.fillRect(28, 76, 72, 96); g.strokeStyle = '#e22'; g.lineWidth = 3; for (const r of [10, 22, 34]) { g.beginPath(); g.arc(64, 110, r, 0, 7); g.stroke(); } });
    for (const z of [z0 + 6, z0 + 9]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(0.8, 1.12), new THREE.MeshLambertMaterial({ map: tg })); p.position.set(x0 + t + 0.02, 2, z); p.rotation.y = Math.PI / 2; scene.add(p); }
    counter.x = (x0 + x1) / 2; counter.z = z0 + 5.6; counter.clerk = { x: (x0 + x1) / 2, z: z0 + 3, a: Math.PI / 2 };
  }
  B2.mesh(vcMat, { receive: true, cast: false });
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
  const deck = new THREE.Mesh(new THREE.BoxGeometry(38, 0.3, 8), new THREE.MeshLambertMaterial({ map: pt })); deck.position.set(307, -0.1, 150); deck.receiveShadow = true; deck.castShadow = true; scene.add(deck);
  for (let x = 290; x <= 324; x += 4) for (const z of [146.3, 153.7]) { pB.cyl(x, -1, z, 0.16, 0.18, 2.6, 8, 0x5a3a1a); pB.box(x, 0.6, z, 0.12, 1.2, 0.12, 0x6a4520); }
  pB.box(307, 1.15, 146.15, 36, 0.08, 0.1, 0x6a4520); pB.box(307, 1.15, 153.85, 36, 0.08, 0.1, 0x6a4520); pB.box(307, 0.7, 146.15, 36, 0.06, 0.06, 0x6a4520); pB.box(307, 0.7, 153.85, 36, 0.06, 0.06, 0x6a4520);
  cgFill(288, 145.8, 326, 146.4, 1, 1.2); cgFill(288, 153.6, 326, 154.2, 1, 1.2);
  addSign('🎣 РЫБАЛКА', '#ffd84f', 290, 3, 145.6, Math.PI, 5, 1.25); pB.cyl(290, 1.5, 145.8, 0.08, 0.08, 3, 6, 0x5a3a1a);
  for (let i = 0; i < 10; i++) { const z = 15 + i * 30 + R(-4, 4); if (Math.abs(z - 150) < 10) continue; tree(281 + R(-2, 3), z, R(0.9, 1.2), true); }
  for (let i = 0; i < 7; i++) { const x = R(279, 286), z = R(165, 300); pB.cyl(x, 1.3, z, 0.04, 0.04, 2.6, 4, 0xdddddd); const g = new THREE.ConeGeometry(1.6, 0.6, 10); g.translate(x, 2.7, z); pB.add(g, pick([0xff4040, 0x40a0ff, 0xffd040])); pB.box(x + 1.2, 0.05, z, 1.8, 0.05, 0.9, pick([0xff8080, 0x80c0ff])); addPole(x, z, 0.1); }
  for (let i = 0; i < 22; i++) { const a = R(Math.PI * 0.55, Math.PI * 1.45), d = R(520, 760); const g = new THREE.ConeGeometry(R(70, 150), R(40, 130), 9); g.translate(WX / 2 + Math.cos(a) * d, 20, WZ / 2 + Math.sin(a) * d); pB.add(g, pick([0x3a5532, 0x44603a, 0x324a2c])); }
  busStop(118, 117.6, 0);
  POIS.push({ x: 300, z: 150, icon: '🎣', name: 'Пирс', col: '#c9a060' });
}
// ---------------- finalize batches ----------------
for (const k in FB) FB[k].mesh(FAC[k], { cast: true, receive: true });
const storeMesh = storeB.mesh(storeMat);
pB.mesh(vcMat, { cast: true, receive: true });
metalB.mesh(vcPhong, { cast: true });
const bulbMat = new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false }); bulbB.mesh(bulbMat);
const glowMat = new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false }); glowB.mesh(glowMat);
const poolMat = new THREE.MeshBasicMaterial({ map: dotTex, vertexColors: true, transparent: true, opacity: 0, blending: THREE.AdditiveBlending, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4 });
const poolMesh = poolB.mesh(poolMat);
const TLM = {}; for (const k in TL) TLM[k] = TL[k].mesh(new THREE.MeshBasicMaterial({ color: 0x222222, toneMapped: false }));
// traffic light phase: 0 EW green, 1 EW yellow, 2 NS green, 3 NS yellow
function lightPhase(t) { const c = t % 26; return c < 11 ? 0 : c < 13 ? 1 : c < 24 ? 2 : 3; }
function axisGo(axis, t) { const p = lightPhase(t); return axis == 'ew' ? p == 0 : p == 2; }
function updateTrafficLights(t) {
  const p = lightPhase(t), on = (k, c, v) => TLM[k].material.color.setHex(v ? c : 0x1a1a1a);
  on('ewg', 0x30ff60, p == 0); on('ewy', 0xffc020, p == 1); on('ewr', 0xff2020, p >= 2);
  on('nsg', 0x30ff60, p == 2); on('nsy', 0xffc020, p == 3); on('nsr', 0xff2020, p < 2);
}
