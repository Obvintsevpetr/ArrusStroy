// ============================================================
// MORE WEAPONS (revolver, sniper rifle, machine gun), silencers and extended magazines
// ============================================================
Object.assign(WEAPONS, {
  revolver: { name: 'Револьвер «Гроза»', icon: '🔫', mag: 6, dmg: 78, head: 3, rate: 0.42, auto: false, spread: 0.006, pellets: 1, range: 160, recoil: 2.2, snd: 'pistol', reload: 2.1, oneHand: true, price: 1100, ammo: [18, 55], hip: [0.13, -0.135, -0.3] },
  sniper: { name: 'Снайперская «Ворон»', icon: '🎯', mag: 5, dmg: 160, head: 3, rate: 1.15, auto: false, spread: 0.03, pellets: 1, range: 900, recoil: 3, snd: 'rifle', reload: 2.6, oneHand: false, price: 4800, ammo: [15, 160], hip: [0.15, -0.16, -0.3], scope: 14 },
  lmg: { name: 'Пулемёт «Шторм»', icon: '⚙️', mag: 100, dmg: 27, head: 3, rate: 0.075, auto: true, spread: 0.024, pellets: 1, range: 220, recoil: 0.7, snd: 'rifle', reload: 4.2, oneHand: false, price: 6200, ammo: [100, 180], hip: [0.17, -0.19, -0.26] },
});
WORDER.push('revolver', 'sniper', 'lmg');
{
  const mk = (kind, f) => { const g = new THREE.Group(), r = { g, kind, muzzle: [0, 0, -0.4], eject: [0.03, 0.04, 0], ads: [0, -0.07, -0.24] }; f(g, r); g.traverse(o => { if (o.isMesh) { o.castShadow = false; o.renderOrder = 5; } }); g.scale.setScalar(.88); g.visible = false; camera.add(g); VM[kind] = r; };
  const steel = stdMat({ color: 0x9aa0a8, roughness: .25, metalness: .95 }), black = phong(0x141518, 40), green = stdMat({ color: 0x39402c, roughness: .65 }), glassL = stdMat({ color: 0x3a60b0, roughness: .03, metalness: .8 });
  mk('revolver', (g, r) => {
    cylz(g, steel, .0085, .17, 0, .04, -.12, 16); box(g, steel, .012, .012, .17, 0, .054, -.12); cylz(g, steel, .006, .12, 0, .024, -.1, 10); const cy = cylz(g, steel, .024, .05, 0, .03, -.005, 18); for (let i = 0; i < 6; i++) { const a = i / 6 * 6.283; cylz(g, black, .006, .052, Math.cos(a) * .016, .03 + Math.sin(a) * .016, -.005, 8); }
    box(g, steel, .02, .012, .1, 0, .06, 0); box(g, steel, .02, .055, .02, 0, .03, .03); box(g, steel, .008, .02, .014, 0, .068, .042, -.5); const t = new THREE.Mesh(new THREE.TorusGeometry(.019, .003, 6, 14, Math.PI), steel); t.rotation.set(0, Math.PI / 2, Math.PI); t.position.set(0, .004, .008); g.add(t); box(g, wood, .028, .1, .04, 0, -.032, .056, .35); box(g, black, .004, .012, .01, 0, .066, -.2);
    r.handR = handAt(g, .002, -.04, .062, .32, 0); r.handL = handAt(g, -.035, -.045, .03, .3, .6, true); r.muzzle = [0, .04, -.21]; r.ads = [0, -.066, -.24];
  });
  mk('sniper', (g, r) => {
    cylz(g, black, .011, .62, 0, .03, -.52, 14); cylz(g, black, .02, .08, 0, .03, -.84, 14); box(g, green, .05, .06, .5, 0, .008, -.12); box(g, green, .046, .05, .26, 0, .005, -.42); box(g, green, .045, .1, .28, 0, -.01, .3); box(g, black, .048, .11, .02, 0, -.01, .45); box(g, green, .04, .03, .16, 0, .055, .28); box(g, black, .034, .09, .044, 0, -.05, .1, .3); box(g, black, .03, .06, .08, 0, -.045, -.06);
    cylz(g, black, .019, .26, 0, .1, -.05, 18); cylz(g, black, .028, .07, 0, .1, -.2, 18); cylz(g, black, .025, .05, 0, .1, .09, 18); cylz(g, glassL, .025, .004, 0, .1, -.236, 18); cylz(g, glassL, .021, .004, 0, .1, .116, 18); for (const z of [-.12, .02]) box(g, black, .02, .04, .02, 0, .075, z); cylz(g, black, .009, .03, .03, .1, -.05, 10).rotation.y = Math.PI / 2; cylz(g, steel, .006, .06, .04, .04, .04, 8).rotation.y = Math.PI / 2; for (const s of [-1, 1]) { const b = cylz(g, black, .005, .22, s * .03, -.06, -.6, 8); b.rotation.x = 1.2; b.rotation.y = s * .2; }
    r.handR = handAt(g, .002, -.05, .105, .3, 0); r.handL = handAt(g, -.005, -.035, -.36, 0, .3, true); r.muzzle = [0, .03, -.9]; r.ads = [0, -.1, -.16];
  });
  mk('lmg', (g, r) => {
    box(g, black, .065, .08, .36, 0, .015, -.02); box(g, black, .06, .02, .3, 0, .065, -.02); cylz(g, black, .012, .5, 0, .03, -.46, 14); for (let i = 0; i < 9; i++) cylz(g, gunMetal2, .021, .012, 0, .03, -.26 - i * .032, 14); cylz(g, black, .018, .07, 0, .03, -.72, 12); box(g, green, .11, .13, .15, -.045, -.085, -.07); for (let i = 0; i < 6; i++) cylz(g, stdMat({ color: 0xc09030, roughness: .3, metalness: .8 }), .006, .05, -.05 + i * .008, .02 + i * .008, -.06, 6); box(g, black, .035, .09, .045, 0, -.05, .1, .3); box(g, black, .045, .09, .24, 0, -.005, .29); box(g, black, .012, .05, .14, 0, .1, -.13); for (const s of [-1, 1]) { const b = cylz(g, black, .006, .26, s * .035, -.07, -.56, 8); b.rotation.x = 1.25; b.rotation.y = s * .25; }
    r.handR = handAt(g, .002, -.05, .105, .3, 0); r.handL = handAt(g, -.01, -.055, -.24, 0, .3, true); r.muzzle = [0, .03, -.77]; r.ads = [0, -.12, -.2];
  });
}
// attachments
const canSil = k => ['pistol', 'smg', 'rifle', 'sniper'].includes(k), canExt = k => ['pistol', 'smg', 'rifle', 'shotgun', 'lmg'].includes(k);
const magOf = k => { const w = WEAPONS[k]; return player.mods && player.mods.ext && player.mods.ext[k] ? Math.round(w.mag * 1.6) : w.mag; };
const silenced = k => !!(player.mods && player.mods.sil && player.mods.sil[k]);
const SILM = {}; for (const k of WORDER) if (canSil(k)) { const m = VM[k].muzzle, s = cylz(VM[k].g, phong(0x0e0f10, 30), .017, .15, m[0], m[1], m[2] - .06, 16); s.renderOrder = 5; s.castShadow = false; s.visible = false; SILM[k] = s; }
// one light mesh per gun for display walls: hands are left out, colours are baked into the vertices
const gunGeos = {};
function gunGeo(k) {
  if (gunGeos[k]) return gunGeos[k]; const v = VM[k], L = [], skip = new Set(); for (const h of [v.handR, v.handL]) if (h) h.traverse(o => skip.add(o)); if (SILM[k]) skip.add(SILM[k]);
  const M = new THREE.Matrix4(), walk = (o, m) => { o.updateMatrix(); const w = m.clone().multiply(o.matrix); if (o.isMesh && !skip.has(o)) { const g = o.geometry.clone(); g.applyMatrix4(w); colorize(g, '#' + o.material.color.getHexString()); L.push(g); } for (const c of o.children) if (!skip.has(c)) walk(c, w); };
  for (const c of v.g.children) if (!skip.has(c)) walk(c, M); return gunGeos[k] = mergeGeos(L);
}
