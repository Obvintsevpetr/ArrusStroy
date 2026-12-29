// ============================================================
// SMALL BUILDINGS OUT OF BLOCKS: village houses, hangars, the control tower, petrol stations, the club and the shops.
// Each has a function that tells which block stands at (x, y, z), and a list of rooms for the furnisher (02e_rooms)
// ============================================================
// a: {x0,z0,by,nx,ny,nz,tint,pv,outf,rooms,...}
function smallBld(a) { const b = newBld(Object.assign({ floors: 0, style: ST_MODERN, roofY: a.ny, seed: 700 + blds.length, x1: a.x0 + a.nx * VX, z1: a.z0 + a.nz * VX }, a)); buildShellV(b); return b; }
// a wooden house: gable roof, two layers of wall, trimmed windows, stairs, chimney, porch down to the ground
function woodHouse(cx, cz, w, d, two, tint, turn, k, shed) {
  const U = Math.round(w * 2) * 2, V = Math.round(d * 2) * 2, H = two ? 22 : 11, side = k > .5 ? 1 : -1, m = 4; // u runs along the ridge, v across
  const hU = U * VX / 2, hV = V * VX / 2, W = (u, v) => turn ? [cx + v, cz + u] : [cx + u, cz + v]; let lo = 1e9, hi = -1e9; for (const u of [-hU, 0, hU]) for (const v of [-hV, 0, hV]) { const t = terrH(...W(u, v)); lo = Math.min(lo, t); hi = Math.max(hi, t); }
  lo -= .3; const F = Math.max(2, Math.ceil((hi + .12 - lo) / VX) - 1), dU = shed ? U >> 1 : Math.floor(U * .3), tgr = terrH(...W((dU - U / 2) * VX, side * (hV + 1.6))), n = Math.max(0, Math.ceil((lo + (F + 1) * VX - tgr) / VX)), po = 5 + n + 1, sv = side > 0 ? m : po;
  const NU = U + m * 2, NV = V + m + po, slope = .84, ridge = Math.floor((V / 2 + 2) * slope), top = F + H + 1 + ridge, pu = Math.floor(U * .58), pv2 = V >> 1, fp = !shed, NY = top + (fp ? 6 : 2);
  const win = (q, L) => { const c = (q - 3) % 10, i = Math.floor((q - 3) / 10); if (q < 3 || q > L - 5 || (i + 1) * 10 > L - 3) return 0; return c >= 2 && c < 7 ? 1 : c == 1 || c == 7 ? 2 : 0; };
  const at = (u, v, y) => { // u, v from the corner of the house
    const inH = u >= 0 && v >= 0 && u < U && v < V, rv = Math.abs(v + .5 - V / 2), ry = F + H + 1 + Math.floor((V / 2 + 2 - rv) * slope), dv = side > 0 ? v - V : -1 - v;
    if (fp && u >= 1 && u < 5 && v >= pv2 - 2 && v < pv2 + 2 && y > F) { const hole = y < F + 5 && u > 1 && u < 5 && v > pv2 - 2 && v < pv2 + 1; if (y < NY - 1 && !hole && (y < F + 7 || u < 4)) return y == NY - 2 || y <= F + H ? V_STONE : V_RED; if (hole) return 0; } // fireplace and chimney
    if (u >= -2 && u < U + 2 && rv < V / 2 + 2 && y <= ry && y > ry - 2 && y > F + H - 1) return y == ry && rv < 1 ? V_TRIM : V_TILE;
    if (!inH) { if (dv >= 0 && Math.abs(u - dU) < 5) { const t = dv < 5 ? F : F - (dv - 4); if (dv < 5 && (Math.abs(u - dU) == 4) && dv == 4 && y > F && y < F + 10) return V_TRIM; if (dv < 5 && y == F + 10 && !shed) return V_TILE; if (y <= t) return y == t ? V_PLANK : V_STONE; } return 0; }
    if (y < F) return V_STONE; if (y == F) return V_PLANK;
    const e0 = u == 0 || v == 0 || u == U - 1 || v == V - 1, e1 = u == 1 || v == 1 || u == U - 2 || v == V - 2, ly = y - F - 1, st = ly % 11;
    if (y > F + H) return y >= ry ? 0 : u == 0 || u == U - 1 ? V_TWOOD : y == F + H + 1 ? V_PLAST : 0; // gable, ceiling
    const door = Math.abs(u - dU) < 4 && ly < 9 && (side > 0 ? v >= V - 2 : v < 2); if (door) return Math.abs(u - dU) == 3 || ly == 8 ? (e0 ? V_TRIM : 0) : 0;
    if (e0 || e1) {
      const cu = Math.min(u, U - 1 - u), cv = Math.min(v, V - 1 - v); if (e0 && cu < 2 && cv < 2) return V_TRIM;
      const lng = cv < 2 && cu >= 2, sh = cu < 2 && cv >= 2, q = lng ? win(u, U) : sh ? win(v, V) : 0; let gl = q; if (sh && u < 6 && Math.abs(v - pv2) < 8) gl = 0; if (shed && lng) gl = 0;
      if (lng && Math.abs(u - dU) < 6 && (side > 0) == (v > V / 2) && ly < 11) gl = 0;
      if (gl == 1 && st >= 3 && st < 8) return e0 ? V_GLASS : 0; if (e0 && gl && st >= 2 && st < 9) return V_TRIM; if (e0 && ly == 11) return V_TRIM; return e0 ? V_TWOOD : V_PLAST;
    }
    if (shed) return 0; if (two && ly == 10) { const sv0 = side > 0 ? 2 : V - 6; return u >= 8 && u < 17 && v >= sv0 && v < sv0 + 4 ? 0 : V_PLANK; }
    if (two && ly < 11) { const sv0 = side > 0 ? 2 : V - 6, s = u - 7; if (v >= sv0 && v < sv0 + 4 && s >= 0 && s < 11) return ly == s || ly == s - 1 ? V_PLANK : ly < s - 1 && v == (side > 0 ? sv0 + 3 : sv0) ? V_TWOOD : 0; }
    if (u == pu) { const a = v < pv2 ? v - (pv2 >> 1) : v - pv2 - (pv2 >> 1); return Math.abs(a) < 2.5 && st < 9 ? 0 : V_PLAST; } if (u > pu && v == pv2) return V_PLAST; return 0;
  };
  const ox = cx - (turn ? (V / 2 + sv) : (U / 2 + m)) * VX, oz = cz - (turn ? (U / 2 + m) : (V / 2 + sv)) * VX, R = [];
  const room = (u0, v0, u1, v1, y, type) => { const a = turn ? [v0 + sv, u0 + m, v1 + sv, u1 + m] : [u0 + m, v0 + sv, u1 + m, v1 + sv]; R.push({ x0: a[0], z0: a[1], x1: a[2], z1: a[3], y, h: 10, type, k: R.length }); };
  if (shed) room(2, 2, U - 2, V - 2, F, 'shed'); else { room(2, 2, pu, V - 2, F, 'cottage'); room(pu + 1, 2, U - 2, pv2, F, 'bedroom'); room(pu + 1, pv2 + 1, U - 2, V - 2, F, 'bath'); if (two) { room(2, 2, pu, V - 2, F + 11, 'study'); room(pu + 1, 2, U - 2, pv2, F + 11, 'kids'); room(pu + 1, pv2 + 1, U - 2, V - 2, F + 11, 'bedroom'); } }
  const b = smallBld({ x0: ox, z0: oz, by: lo, nx: turn ? NV : NU, nz: turn ? NU : NV, ny: NY, tint, rooms: R, fy: 0, kind: 'house', mainV: V_TWOOD,
    pv: (x, y, z) => turn ? at(z - m, x - sv, y) : at(x - m, z - sv, y), outf: (x, y, z) => { const u = (turn ? z : x) - m, v = (turn ? x : z) - sv; return u < 0 || v < 0 || u >= U || v >= V; } });
  b.door = W((dU + .5 - U / 2) * VX, side * hV); if (fp) b.fire = [...W((2.5 - U / 2) * VX, 0), lo + (F + 1) * VX]; b.floor0 = lo + (F + 1) * VX; return b;
}
// arched hangar, open to the south
function arcHangar(x0, z0, w, d, tint) {
  const NX = w * 4, NZ = d * 4, H = Math.round(w * .36 * 4), s = 6, NY = H + s + 3, c = NX / 2, by = -.23;
  const el = (x, y, t) => { const a = (x + .5 - c) / (c - t), q = Math.max(0, y - s) / (H - t); return a * a + q * q <= 1; };
  const ox = NX - 38, at = (x, y, z) => {
    if (y == 0) return V_CONC; const o = el(x, y, 0), i = el(x, y, 2); if (!o) return 0; const rib = z % 24 < 2;
    if (!i) { if (y > H * .72 && z % 24 > 5 && z % 24 < 20 && Math.abs(x - c) > 10 && Math.abs(x - c) < 26) return V_GLASS; return y < s ? V_CONC : V_METAL; }
    if (rib && !el(x, y, 4)) return V_DARK; if (z < 1) return y > 14 && y < 24 && x % 16 > 3 && x % 16 < 13 ? V_GLASS : y < 4 ? V_CONC : V_METAL; if (z == NZ - 1 && y > H * .78) return V_RED;
    // a glazed office in the corner
    if (x >= ox && x < NX - 8 && z < 30 && y < 14) { if (y == 13) return V_PLAST; const W = x == ox, S = z == 29; if (W || S) { if (S && x >= ox + 4 && x < ox + 8 && y < 10) return 0; return y > 4 && y < 10 && (S ? x : z) % 6 > 0 ? V_GLASS : V_TRIM; } }
    return 0; };
  return smallBld({ x0, z0, by, nx: NX, ny: NY, nz: NZ, tint, pv: at, outf: (x, y, z) => x < 0 || z < 0 || x >= NX || z >= NZ || !el(x, y, 0) || (z >= 30 && y < 14) || x < ox && y < 14 && z > 0, kind: 'hangar', mainV: V_METAL, limC: .3,
    rooms: [{ x0: 2, z0: 1, x1: ox - 3, z1: NZ - 6, y: 0, h: 14, type: 'hangar', k: 1 }, { x0: ox - 3, z0: 31, x1: NX - 2, z1: NZ - 6, y: 0, h: 14, type: 'hangar', k: 3 }, { x0: ox + 1, z0: 2, x1: NX - 9, z1: 29, y: 0, h: 11, type: 'office', k: 2 }] });
}
// airfield control tower: a low office block, stairs winding up the shaft, a glazed cabin
function ctrlTower(x0, z0) {
  const NX = 72, NZ = 48, NY = 68, at = (x, y, z) => {
    const sx = x - 24, sz = z - 12, inS = sx >= 0 && sz >= 0 && sx < 24 && sz < 24, eS = inS && (sx < 2 || sz < 2 || sx > 21 || sz > 21), cx = x - 18, cz = z - 6, inC = cx >= 0 && cz >= 0 && cx < 36 && cz < 36, eC = inC && (cx == 0 || cz == 0 || cx == 35 || cz == 35);
    let ring = -1; if (inS && !eS) { const a = sx - 2, c = sz - 2, q = (v, l) => v < 5 ? l * 10 : l * 10 + v - 4; if (c < 5 && a < 15) ring = q(a, 0); else if (a >= 15 && c < 15) ring = q(c, 1); else if (c >= 15 && a >= 5) ring = q(19 - a, 2); else if (a < 5 && c >= 5) ring = q(19 - c, 3); }
    if (y == 0) return V_CONC;
    if (y > 50) { if (y == 63) return cx > -2 && cz > -2 && cx < 38 && cz < 38 ? V_TILE : 0; if (y > 63) return 0; if (!inC) return 0; if (eC) return (cx < 1 || cx > 34) && (cz < 1 || cz > 34) || y < 53 || y > 60 ? V_TCON : (cx + cz) % 9 == 0 ? V_TRIM : V_GLASS; return 0; }
    if (inS && !eS) { if (ring >= 0) { for (const h of [ring, ring + 40]) if (h <= 50 && y <= h && y > h - 3 && h > 0) return y == h ? V_CONC : V_STONE; if (y == 50) return ring + 40 <= 50 && ring >= 1 ? 0 : ring > 34 ? 0 : V_PLANK; return 0; } return y == 50 ? V_PLANK : 0; }
    if (y >= 48) return inC ? (y == 50 ? V_PLANK : y == 49 ? V_TCON : eS ? V_TCON : 0) : 0;
    if (eS) { const dr = sz > 21 && sx >= 3 && sx < 7 && y < 10; if (dr) return 0; if (y > 18 && y % 14 > 4 && y % 14 < 11 && sx > 8 && sx < 15 && (sz == 0 || sz == 23)) return V_GLASS; if (y > 18 && y % 14 > 4 && y % 14 < 11 && sx > 8 && sx < 15 && (sz == 1 || sz == 22)) return 0; return V_TCON; }
    if (y > 15) return 0; if (y >= 14) return y == 14 ? V_TCON : x == 0 || z == 0 || x == NX - 1 || z == NZ - 1 ? V_TRIM : 0;
    if (x == 0 || z == 0 || x == NX - 1 || z == NZ - 1) { const q = x == 0 || x == NX - 1 ? z : x; if (z == NZ - 1 && x >= 26 && x < 32 && y < 10) return 0; return y > 4 && y < 11 && q % 10 > 1 && q % 10 < 9 ? V_GLASS : V_TCON; }
    if ((x == 24 || x == 47) && (z < 12 || z > 35)) return z > 38 && z < 44 && y < 10 || z < 9 && z > 3 && y < 10 ? 0 : V_PLAST; return 0; };
  return smallBld({ x0, z0, by: -.23, nx: NX, ny: NY, nz: NZ, tint: 0xe8e0d0, pv: at, kind: 'ctrl', mainV: V_TCON, outf: (x, y, z) => { if (x < 0 || z < 0 || x >= NX || z >= NZ) return true; if (y > 50) { const a = x - 18, c = z - 6; return a < 0 || c < 0 || a > 35 || c > 35; } if (y > 15) return x < 24 || z < 12 || x > 47 || z > 35; return false; },
    rooms: [{ x0: 1, z0: 1, x1: 24, z1: 47, y: 0, h: 13, type: 'office', k: 1 }, { x0: 48, z0: 1, x1: 71, z1: 47, y: 0, h: 13, type: 'staff', k: 2 }, { x0: 25, z0: 36, x1: 47, z1: 47, y: 0, h: 13, type: 'hall', k: 3 }, { x0: 19, z0: 7, x1: 53, z1: 41, y: 50, h: 11, type: 'control', k: 4 }] });
}
// petrol station: the kiosk and the roof over the pumps
function stationBld(x, z, dir) {
  const NX = 80, NZ = 64, z0 = z - 8, kz = z - dir * 5.2, by = -.2, V = v => Math.floor((v - z0) / VX), back = V(kz - dir * 2.3), front = V(kz + dir * 1.05), zi = V(z + dir * 2.4), kx0 = 24, kx1 = 56, lo = Math.min(back, front), hi = Math.max(back, front);
  const at = (X, y, Z) => {
    if (y >= 20 && Math.abs(Z + .5 - zi) < 16 && y < 23) { const e = X == 0 || X == NX - 1 || Math.abs(Z + .5 - zi) > 15; return e && y == 21 ? V_RED : V_TRIM; }
    if (Math.abs(Z + .5 - zi) < 1 && y < 20 && y > 0) for (const p of [-7.3, -2.3, 2.3, 7.3]) if (Math.abs(X + .5 - 40 - p * 4) < 1) return y < 3 ? V_RED : V_TRIM;
    if (X < kx0 - 2 || X >= kx1 + 2 || Z < lo - 2 || Z > hi + 2) return 0; const in_ = X >= kx0 && X < kx1 && Z >= lo && Z <= hi; if (y == 14 || y == 15) return y == 15 || in_ ? (Z == front + dir * 2 ? V_RED : V_TRIM) : V_TRIM; if (!in_ || y > 15) return 0; if (y == 0) return V_CONC;
    if (Z == back || X == kx0 || X == kx1 - 1) return y < 3 ? V_RED : V_PLAST; if (Z == front) { const q = Math.abs(X + .5 - 40); return q < 5 && y < 11 ? 0 : y < 3 ? V_RED : y > 11 ? V_TRIM : q % 5 < 1 ? V_TRIM : V_GLASS; } return 0; };
  return smallBld({ x0: x - 10, z0, by, nx: NX, ny: 24, nz: NZ, tint: 0xf4f4f0, pv: at, outf: (X, y, Z) => X < kx0 || X >= kx1 || Z < lo || Z > hi, kind: 'fuel', mainV: V_TRIM, rooms: [], limC: .5 });
}
// walls of the club and the shops; they stand in the city grid and never fall as a whole
const KEEPB = [];
function hallBld(x0, z0, x1, z1, o) {
  const NX = Math.round((x1 - x0) / VX), NZ = Math.round((z1 - z0) / VX), t = o.t, b = smallBld(Object.assign({ x0, z0, by: 0, nx: NX, nz: NZ, ny: o.hv + 2, keep: true, rooms: [], pv: (x, y, z) => { if (y >= o.hv) return y > o.hv ? o.roof : V_PLAST; const e = Math.min(x, z, NX - 1 - x, NZ - 1 - z); if (e >= t) return 0; const f = z >= NZ - t && x >= t && x < NX - t ? o.front(x, y) : -1; return f >= 0 ? f : o.wall; }, outf: () => true }, o));
  for (let j = 0; j < NZ / 2; j++) for (let i = 0; i < NX / 2; i++) if (i == 0 || j == 0 || i == NX / 2 - 1 || j == NZ / 2 - 1) { const k = (z0 * 2 + j) * CWX + x0 * 2 + i; if (CG[k] == 1 && HG[k] > 14) { CG[k] = 4; bldGrid[k] = b.id; HG[k] = b.h * 4; } } KEEPB.push(b); return b;
}
const keepAt = (x, z, y) => { for (const b of KEEPB) if (x > b.x0 && x < b.x1 && z > b.z0 && z < b.z1 && y < b.h + 1.2) return b; return null; };
const keepSolid = (x, y, z) => { const b = y > 3 && keepAt(x, z, y); return !!b && isSolid(getVox(b, Math.floor((x - b.x0) / VX), Math.floor(y / VX), Math.floor((z - b.z0) / VX))); };
