// ============================================================
// AUDIO (procedural, WebAudio)
// ============================================================
let AC = null, noiseBuf = null, master = null, engine = null, clubLoop = null;
function initAudio() {
  if (AC) return;
  try {
    AC = new (window.AudioContext || window.webkitAudioContext)(); master = AC.createGain(); master.gain.value = 0.7; master.connect(AC.destination);
    noiseBuf = AC.createBuffer(1, AC.sampleRate, AC.sampleRate); const d = noiseBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    const o = AC.createOscillator(), o2 = AC.createOscillator(), f = AC.createBiquadFilter(), g = AC.createGain(); o.type = 'sawtooth'; o2.type = 'square'; f.type = 'lowpass'; f.frequency.value = 400; g.gain.value = 0;
    const g2 = AC.createGain(); g2.gain.value = 0.3; o.connect(f); o2.connect(g2); g2.connect(f); f.connect(g); g.connect(master); o.start(); o2.start(); engine = { o, o2, f, g };
  } catch (e) { AC = null; }
}
function noise(dur, freq, vol, delay = 0, type = 'lowpass') { if (!AC) return; const s = AC.createBufferSource(); s.buffer = noiseBuf; const f = AC.createBiquadFilter(); f.type = type; f.frequency.value = freq; const g = AC.createGain(); const t = AC.currentTime + delay; g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur); s.connect(f); f.connect(g); g.connect(master); s.start(t, Math.random() * 0.5); s.stop(t + dur); }
function tone(fr, dur, type = 'sine', vol = 0.15, delay = 0, slide) { if (!AC) return; const o = AC.createOscillator(), g = AC.createGain(); o.type = type; const t = AC.currentTime + delay; o.frequency.setValueAtTime(fr, t); if (slide) o.frequency.exponentialRampToValueAtTime(slide, t + dur); g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur); o.connect(g); g.connect(master); o.start(t); o.stop(t + dur); }
const sfx = {
  pistol: (v = 1) => { noise(0.16, 3200, 0.55 * v); tone(140, 0.08, 'square', 0.12 * v, 0, 60); noise(0.4, 900, 0.12 * v, 0.03); },
  smg: (v = 1) => { noise(0.09, 4200, 0.42 * v); tone(180, 0.05, 'square', 0.08 * v, 0, 80); },
  shotgun: (v = 1) => { noise(0.35, 1800, 0.8 * v); tone(70, 0.25, 'sine', 0.5 * v, 0, 40); noise(0.7, 600, 0.2 * v, 0.05); },
  rifle: (v = 1) => { noise(0.14, 3600, 0.6 * v); tone(110, 0.09, 'square', 0.12 * v, 0, 50); noise(0.5, 800, 0.15 * v, 0.03); },
  pump: () => { noise(0.06, 2500, 0.2, 0.0, 'bandpass'); noise(0.06, 1800, 0.2, 0.18, 'bandpass'); },
  launch: () => { noise(.5, 1400, .7); tone(120, .35, 'sawtooth', .2, 0, 40); noise(.9, 500, .3, .05); }, cannon: () => { noise(.9, 900, 1); tone(60, .7, 'sine', .9, 0, 24); noise(1.8, 260, .5, .08); }, plant: () => { tone(900, .05, 'square', .06); tone(1300, .06, 'square', .06, .1); }, smash: () => { noise(.16, 1500, .6); tone(80, .16, 'square', .22, 0, 40); noise(.4, 500, .25, .04); },
  glass: (v = 1) => { noise(.28, 5200, .32 * v, 0, 'highpass'); for (let i = 0; i < 5; i++) tone(2200 + Math.random() * 3600, .12, 'triangle', .035 * v, .03 + Math.random() * .3); }, rumble: (v = 1) => { noise(.7, 200, .5 * v); tone(44, .5, 'sine', .4 * v, 0, 26); }, creak: (v = 1) => { tone(170, 1.1, 'sawtooth', .07 * v, 0, 70); tone(240, .8, 'sawtooth', .05 * v, .35, 95); noise(.8, 300, .2 * v, .2); },
  collapse: (v = 1) => { for (let i = 0; i < 11; i++) { noise(1.3 + Math.random(), 160 + Math.random() * 420, .55 * v * (1 - i * .06), i * .36); tone(30 + Math.random() * 26, .9, 'sine', .5 * v, i * .4, 20); } noise(5.5, 1100, .16 * v, .5); },
  boom: (v = 1) => { noise(.09, 6000, .7 * v); noise(1.4, 380, 0.9 * v); tone(50, 0.9, 'sine', 0.6 * v, 0, 25); },
  coin: () => { tone(988, 0.08, 'square', 0.05); tone(1318, 0.14, 'square', 0.05, 0.07); },
  buy: () => { tone(660, 0.1, 'triangle', 0.1); tone(880, 0.1, 'triangle', 0.1, 0.08); tone(1320, 0.2, 'triangle', 0.1, 0.16); },
  fish: () => [523, 659, 784, 1046].forEach((f, i) => tone(f, 0.18, 'triangle', 0.12, i * 0.09)),
  horn: (v = 1) => { tone(330, 0.4, 'square', 0.08 * v); tone(415, 0.4, 'square', 0.08 * v); },
  hit: () => { tone(110, 0.15, 'sawtooth', 0.15); noise(0.1, 900, 0.2); }, flesh: () => noise(0.08, 700, 0.25),
  splash: (v = 1) => noise(0.5, 1500, 0.3 * v), plop: () => { tone(500, 0.12, 'sine', 0.12, 0, 150); noise(0.15, 1200, 0.12); },
  whoosh: () => noise(0.35, 2000, 0.18, 0, 'bandpass'), reel: () => { for (let i = 0; i < 8; i++) noise(0.02, 5000, 0.08, i * 0.05, 'highpass'); },
  reload: () => { noise(0.05, 3000, 0.15, 0, 'bandpass'); noise(0.05, 2000, 0.2, 0.35, 'bandpass'); }, click: () => noise(0.03, 4000, 0.15, 0, 'highpass'),
  holster: () => noise(0.12, 1200, 0.1, 0, 'bandpass'),
  crash: () => { noise(0.45, 900, 0.5); tone(70, 0.3, 'square', 0.1); noise(0.3, 4000, 0.15, 0.05, 'highpass'); }, step: (v = 1) => noise(0.05, 500 + Math.random() * 300, 0.035 * v),
  win: () => [392, 523, 659, 784, 1046].forEach((f, i) => tone(f, 0.3, 'triangle', 0.12, i * 0.12)), fail: () => [400, 300, 200].forEach((f, i) => tone(f, 0.35, 'sawtooth', 0.08, i * 0.2)),
  siren: () => { tone(700, 0.25, 'square', 0.03, 0, 950); tone(950, 0.25, 'square', 0.03, 0.25, 700); },
  scream: (v = 1) => tone(R(700, 1000), 0.6, 'sawtooth', 0.03 * v, 0, R(400, 600)), door: () => { noise(0.08, 1500, 0.15); tone(90, 0.1, 'sine', 0.12, 0.05); },
  phone: () => { tone(1200, 0.15, 'sine', 0.1); tone(1200, 0.15, 'sine', 0.1, 0.3); }, ui: () => tone(880, 0.05, 'sine', 0.06),
};
function setClubMusic(on, vol) {
  if (!AC) return;
  if (on && !clubLoop) {
    let step = 0; clubLoop = { vol: 1, id: 0 };
    clubLoop.id = setInterval(() => {
      const v = clubLoop.vol; if (v < 0.02) { step++; return; }
      if (step % 2 == 0) { tone(55, 0.25, 'sine', 0.55 * v); tone(110, 0.06, 'sine', 0.3 * v); }
      if (step % 2 == 1) noise(0.04, 9000, 0.06 * v); if (step % 8 == 4) noise(0.15, 2500, 0.15 * v);
      const bass = [55, 55, 65.4, 49][Math.floor(step / 8) % 4]; if (step % 4 == 2) tone(bass * 2, 0.2, 'sawtooth', 0.07 * v);
      if (step % 16 == 0) tone(bass * 8, 0.5, 'triangle', 0.04 * v);
      step++;
    }, 235);
  }
  if (clubLoop) clubLoop.vol = on ? vol : 0;
}
