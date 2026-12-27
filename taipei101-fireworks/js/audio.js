// 配樂與音效：全部以 Web Audio 合成，並由煙火事件表觸發爆炸聲。
// 完整合成需數十秒，因此由 tools/audio.mjs 預先輸出為 audio/score.mp3；頁面只即時合成使用者發射的爆炸聲。
import { MIDNIGHT as M, DURATION, rng } from './shared.js';
const hz = m => 440 * 2 ** ((m - 69) / 12);

function noise(ctx, sec, r) { const b = ctx.createBuffer(1, ctx.sampleRate * sec, ctx.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = r() * 2 - 1; return b; }
function impulse(ctx, sec, decay, r) { const b = ctx.createBuffer(2, ctx.sampleRate * sec, ctx.sampleRate); for (let c = 0; c < 2; c++) { const d = b.getChannelData(c); let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / ctx.sampleRate, a = Math.min(.75, .12 + t * .32); lp = lp * a + (r() * 2 - 1) * (1 - a); d[i] = lp * Math.exp(-t * decay) * Math.min(t * 60, 1); } } return b; }

export function boom(ctx, out, nb, t, g, size = 1, pan = 0) {
  const p = ctx.createStereoPanner(); p.pan.value = pan; p.connect(out);
  const n = ctx.createBufferSource(); n.buffer = nb; const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.setValueAtTime(2600 * size, t); f.frequency.exponentialRampToValueAtTime(140, t + .5);
  const a = ctx.createGain(); a.gain.setValueAtTime(0, t); a.gain.linearRampToValueAtTime(g * .8, t + .004); a.gain.exponentialRampToValueAtTime(.0008, t + .75 * size + .2);
  n.connect(f).connect(a).connect(p); n.start(t, (t * 7.3) % 1.5, 1.3);
  const o = ctx.createOscillator(), b = ctx.createGain(); o.frequency.setValueAtTime(92, t); o.frequency.exponentialRampToValueAtTime(34, t + .28);
  b.gain.setValueAtTime(0, t); b.gain.linearRampToValueAtTime(g * .62, t + .006); b.gain.exponentialRampToValueAtTime(.0008, t + .5 * size); o.connect(b).connect(p); o.start(t); o.stop(t + .9);
}
function crackle(ctx, r) { const b = ctx.createBuffer(2, ctx.sampleRate * 2.4, ctx.sampleRate); for (let c = 0; c < 2; c++) { const d = b.getChannelData(c); for (let k = 0; k < 320; k++) { const s = Math.floor((r() ** .8) * 2.2 * ctx.sampleRate), a = (.2 + r() * .8) * (1 - s / d.length); for (let i = 0; i < 260 && s + i < d.length; i++) d[s + i] += (r() * 2 - 1) * a * Math.exp(-i / 34); } } return b; }
export const makeKit = ctx => { return { nb: noise(ctx, 3, rng(4)) }; };

export async function renderScore(sounds, sampleRate = 44100) {
  const ctx = new OfflineAudioContext(2, Math.ceil((DURATION + 2) * sampleRate), sampleRate), r = rng(2027), { nb } = makeKit(ctx), cr = crackle(ctx, r);
  const master = ctx.createDynamicsCompressor(); master.threshold.value = -15; master.ratio.value = 3.2; master.attack.value = .006; master.release.value = .22; master.connect(ctx.destination);
  const verb = ctx.createConvolver(); verb.buffer = impulse(ctx, 3.2, 1.9, r); const vg = ctx.createGain(); vg.gain.value = .55; verb.connect(vg).connect(master);
  const bus = (g, wet) => { const b = ctx.createGain(); b.gain.value = g; b.connect(master); const w = ctx.createGain(); w.gain.value = wet; b.connect(w).connect(verb); return b; };
  const music = bus(.60, .5), fx = bus(.80, .42), amb = bus(.5, .3);
  const tone = (type, m, t, d, g, { a = .01, rel = .15, det = 0, cut = 0, cut2 = 0, pan = 0, out = music } = {}) => {
    const o = ctx.createOscillator(), e = ctx.createGain(), p = ctx.createStereoPanner(); o.type = type; o.frequency.value = hz(m); o.detune.value = det; p.pan.value = pan;
    e.gain.setValueAtTime(0, t); e.gain.linearRampToValueAtTime(g, t + a); e.gain.setValueAtTime(g, Math.max(t + a, t + d - rel)); e.gain.linearRampToValueAtTime(0, t + d);
    let n = o; if (cut) { const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.setValueAtTime(cut, t); f.frequency.linearRampToValueAtTime(cut2 || cut, t + d); n = o.connect(f); }
    n.connect(e).connect(p).connect(out); o.start(t); o.stop(t + d + .02);
  };
  const bell = (m, t, g, d = 1.4, pan = 0) => { // 鋼琴／鐘琴音色：FM
    const c = ctx.createOscillator(), mo = ctx.createOscillator(), mg = ctx.createGain(), e = ctx.createGain(), p = ctx.createStereoPanner(), f = hz(m); c.frequency.value = f; mo.frequency.value = f * 2; p.pan.value = pan;
    mg.gain.setValueAtTime(f * 1.5, t); mg.gain.exponentialRampToValueAtTime(f * .04, t + d * .5); e.gain.setValueAtTime(0, t); e.gain.linearRampToValueAtTime(g, t + .004); e.gain.exponentialRampToValueAtTime(.0005, t + d);
    mo.connect(mg).connect(c.frequency); c.connect(e).connect(p).connect(music); c.start(t); mo.start(t); c.stop(t + d); mo.stop(t + d);
  };
  const pad = (ch, t, d, g, c1, c2) => ch.forEach((m, i) => { for (const s of [-1, 1]) tone('sawtooth', m, t, d + .25, g, { a: .18, rel: .3, det: s * (6 + i), cut: c1, cut2: c2, pan: s * .55 }); });
  const drum = (t, g, f = 1) => { const o = ctx.createOscillator(), e = ctx.createGain(); o.frequency.setValueAtTime(150 * f, t); o.frequency.exponentialRampToValueAtTime(48 * f, t + .13); e.gain.setValueAtTime(g, t); e.gain.exponentialRampToValueAtTime(.001, t + .42); o.connect(e).connect(music); o.start(t); o.stop(t + .45); hiss(t, g * .22, .05, 1800); };
  const hiss = (t, g, d, hp) => { const n = ctx.createBufferSource(), f = ctx.createBiquadFilter(), e = ctx.createGain(); n.buffer = nb; f.type = 'highpass'; f.frequency.value = hp; e.gain.setValueAtTime(g, t); e.gain.exponentialRampToValueAtTime(.0005, t + d); n.connect(f).connect(e).connect(music); n.start(t, r() * 1.5, d + .05); };

  // 前奏：B 小調低鳴，零星琴音
  pad([35, 47, 54], 0, 4, .035, 260, 420); pad([31, 43, 50, 59], 4, 4, .038, 380, 620); pad([33, 45, 52, 61], 8, 3.9, .045, 500, 2600);
  [[1, 78], [2.5, 73], [3.5, 74], [5, 78], [6, 81], [7, 79], [8, 81], [9, 83], [10, 85], [10.5, 86], [11, 88], [11.5, 90]].forEach(([t, m]) => bell(m - 12, t, .16, 2.6, (r() - .5) * .8));
  for (let i = 0; i < 10; i++) { const last = i >= 7; bell(last ? 81 : 69, 2 + i, last ? .24 : .13, .5); drum(2 + i, .28 + i * .05, .8); }
  for (let t = 9; t < 11.9; t += t < 10.5 ? .25 : .125) hiss(t, .03 + (t - 9) * .05, .09, 1400);
  { const n = ctx.createBufferSource(), f = ctx.createBiquadFilter(), e = ctx.createGain(); n.buffer = nb; n.loop = true; f.type = 'bandpass'; f.Q.value = 1.4; f.frequency.setValueAtTime(300, 8); f.frequency.exponentialRampToValueAtTime(6500, 11.95); e.gain.setValueAtTime(0, 8); e.gain.linearRampToValueAtTime(.26, 11.9); e.gain.linearRampToValueAtTime(0, 12.02); n.connect(f).connect(e).connect(music); n.start(8); n.stop(12.1); }

  // 主題：D – A/C♯ – Bm – G，每小節 2 秒
  const CH = [[38, [62, 66, 69, 74]], [37, [61, 64, 69, 73]], [35, [62, 66, 71, 74]], [31, [59, 62, 67, 74]], [38, [62, 66, 69, 74]], [42, [61, 66, 69, 73]], [31, [59, 62, 67, 71]], [33, [61, 64, 69, 76]]];
  const MEL = [[0, 78, 1.5], [1.5, 76, .5], [2, 74, 1], [3, 76, 1], [4, 73, 1.5], [5.5, 74, .5], [6, 76, 2], [8, 74, 1.5], [9.5, 78, .5], [10, 81, 1], [11, 78, 1], [12, 79, 1.5], [13.5, 78, .5], [14, 76, 2], [16, 78, 1.5], [17.5, 81, .5], [18, 86, 1], [19, 85, 1], [20, 81, 1.5], [21.5, 78, .5], [22, 81, 2], [24, 83, 1.5], [25.5, 81, .5], [26, 79, 1], [27, 78, 1], [28, 76, 2], [30, 81, 2]];
  for (let b = 0; b < 16; b++) {
    const t = M + b * 2, [root, ch] = CH[b % 8], big = b >= 11 ? 1.18 : 1, calm = b >= 4 && b < 6;
    pad(ch, t, 2, .030 * big, 1500 + b * 90, 2300 + b * 140);
    for (const [q, d] of [[0, .9], [1, .45], [1.5, .45]]) { tone('sawtooth', root, t + q, d, .15 * big, { cut: 520, cut2: 240 }); tone('sine', root, t + q, d, .11 * big); }
    for (let i = 0; i < 16; i++) { const m = ch[[0, 1, 2, 3, 2, 1, 2, 3][i % 8]] + (i % 8 > 3 ? 12 : 0) + 12; bell(m, t + i * .125, (i % 4 ? .032 : .06) * big, .8, Math.sin(i * 1.3) * .7); }
    if (!calm) for (let q = 0; q < 4; q++) { drum(t + q * .5, .50 * big); hiss(t + q * .5 + .25, .07, .07, 7000); if (q % 2) hiss(t + q * .5, .22 * big, .20, 1500); }
    else { drum(t, .5); drum(t + 1.5, .35, .8); }
    if (b % 4 === 0) hiss(t, .30, 1.9, 4500);
    if (b % 4 === 3) for (let i = 0; i < 6; i++) drum(t + 1.25 + i * .125, .26 + i * .05, 1.5 - i * .1);
  }
  for (const o of [0, 1]) for (const [b, m, d] of MEL) { // 旋律每拍 0.5 秒，奏兩遍，第二遍加高八度
    const t = M + o * 16 + b * .5, L = d * .5 + .10; for (const s of [-1, 1]) { tone('sawtooth', m, t, L, .068, { a: .03, det: s * 8, cut: 2600, cut2: 3400, pan: s * .3 }); if (o) tone('sawtooth', m - 12, t, L, .042, { a: .03, det: s * 11, cut: 2400, pan: s * .45 }); } bell(m, t, .13, 1.3); if (o) bell(m + 12, t, .05, 1);
  }
  // 尾聲（44–50 秒）：主題收束，G – A – D，鼓點與琴音一路維持到最後的定音
  const E = M + 32; hiss(E, .34, 2.4, 3500); drum(E, .9, .8);
  [[31, [59, 62, 67, 71, 74]], [33, [61, 64, 69, 73, 76]]].forEach(([root, ch], b) => {
    const t = E + b * 2; pad(ch, t, 2, .040, 3000, 3800);
    for (const [q, d] of [[0, .9], [1, .45], [1.5, .45]]) { tone('sawtooth', root, t + q, d, .16, { cut: 620, cut2: 300 }); tone('sine', root, t + q, d, .12); }
    for (let i = 0; i < 16; i++) bell(ch[[0, 1, 2, 3, 4, 3, 2, 1][i % 8]] + 12, t + i * .125, i % 4 ? .05 : .085, 1, Math.sin(i * 1.3) * .7);
    for (let q = 0; q < 4; q++) { drum(t + q * .5, .48); hiss(t + q * .5 + .25, .07, .07, 7000); if (q % 2) hiss(t + q * .5, .2, .2, 1500); }
  });
  for (let i = 0; i < 8; i++) { drum(E + 3 + i * .125, .26 + i * .05, 1.5 - i * .08); hiss(E + 3 + i * .125, .05 + i * .02, .09, 1800); }
  for (const [b, m, d] of [[0, 83, 1.5], [1.5, 81, .5], [2, 79, 1], [3, 78, 1], [4, 76, 1], [5, 78, .5], [5.5, 79, .5], [6, 81, 2], [8, 86, 4]]) {
    const t = E + b * .5, L = d * .5 + .12; for (const v of [-1, 1]) { tone('sawtooth', m, t, L, .075, { a: .03, det: v * 8, cut: 3000, cut2: 3600, pan: v * .3 }); tone('sawtooth', m - 12, t, L, .046, { a: .03, det: v * 11, cut: 2400, pan: v * .45 }); } bell(m, t, .15, 1.8); bell(m + 12, t, .06, 1.2);
  }
  { const t = E + 4; pad([50, 57, 62, 66, 69, 74, 78], t, 3.2, .052, 3800, 2600); for (const m of [26, 38]) tone('sawtooth', m, t, 3, .13, { rel: 1.2, cut: 600, cut2: 260 }); tone('sine', 38, t, 3, .16, { rel: 1.2 }); // 定音
    drum(t, 1, .8); hiss(t, .42, 2.6, 3500); for (let i = 0; i < 14; i++) bell([74, 78, 81, 86, 90, 93, 98][i % 7], t + i * .125, .13 - i * .004, 2.4, (i % 2 - .5) * .8); }

  // 爆炸：合併 70 毫秒內的事件，避免上千個音源
  const ev = [...sounds].sort((a, b) => a.t - b.t), grp = []; for (const s of ev) { const l = grp[grp.length - 1]; if (l && s.t - l.t < .07) l.e += s.g * s.g; else grp.push({ t: s.t, e: s.g * s.g, k: s.k }); }
  for (const s of grp) boom(ctx, fx, nb, s.t + .05, Math.min(.16 + Math.sqrt(s.e) * .17, .55), s.k === 'burst' ? 1.25 : .85, (r() - .5) * 1.2);
  boom(ctx, fx, nb, M, .9, 1.8); boom(ctx, fx, nb, M + 31, .95, 2); boom(ctx, fx, nb, M + 31.12, .7, 1.6, .5);
  for (const [t, g] of [[13, .16], [15.2, .2], [18.5, .26], [21, .34], [23, .34], [30.5, .28], [33, .32], [36, .26], [40, .3], [42, .34], [44, .5], [45.6, .42], [47.4, .3]]) { const n = ctx.createBufferSource(), a = ctx.createGain(); n.buffer = cr; a.gain.value = g; n.connect(a).connect(fx); n.start(t); }

  // 城市底噪與人群歡呼（歸零與終場各一波）
  { const n = ctx.createBufferSource(), f = ctx.createBiquadFilter(), e = ctx.createGain(); n.buffer = nb; n.loop = true; f.type = 'lowpass'; f.frequency.value = 260; e.gain.setValueAtTime(0, 0); e.gain.linearRampToValueAtTime(.13, 1.5); e.gain.setValueAtTime(.13, 48); e.gain.linearRampToValueAtTime(0, 51.5); n.connect(f).connect(e).connect(amb); n.start(0); n.stop(52); }
  for (const [t0, len, g] of [[M - .1, 6.5, .30], [M + 31.2, 6.4, .34], [M + 35.6, 5, .36]]) {
    for (const fc of [900, 1500, 2600]) { const n = ctx.createBufferSource(), f = ctx.createBiquadFilter(), e = ctx.createGain(); n.buffer = nb; n.loop = true; f.type = 'bandpass'; f.frequency.value = fc; f.Q.value = 1.1; e.gain.setValueAtTime(0, t0); e.gain.linearRampToValueAtTime(g * 500 / fc, t0 + .5); e.gain.linearRampToValueAtTime(0, t0 + len); n.connect(f).connect(e).connect(amb); n.start(t0, r()); n.stop(t0 + len); }
    for (let i = 0; i < 46; i++) { const t = t0 + r() * r() * 3.4, d = .7 + r() * 1.7, o = ctx.createOscillator(), f = ctx.createBiquadFilter(), e = ctx.createGain(), p = ctx.createStereoPanner(), b = 230 + r() * 420; o.type = 'sawtooth'; o.frequency.setValueAtTime(b * .8, t); o.frequency.linearRampToValueAtTime(b * 1.3, t + d * .3); o.frequency.linearRampToValueAtTime(b * .85, t + d); f.type = 'bandpass'; f.Q.value = 3.5; f.frequency.value = 700 + r() * 1100; p.pan.value = r() * 2 - 1; e.gain.setValueAtTime(0, t); e.gain.linearRampToValueAtTime(g * .075, t + .12); e.gain.linearRampToValueAtTime(0, t + d); o.connect(f).connect(e).connect(p).connect(amb); o.start(t); o.stop(t + d + .02); }
  }
  const buf = await ctx.startRendering(); let pk = 0; const N = buf.length, fade = sampleRate * 2;
  for (let c = 0; c < 2; c++) { const d = buf.getChannelData(c); for (let i = 0; i < N; i++) { const v = Math.abs(d[i]); if (v > pk) pk = v; } }
  for (let c = 0; c < 2; c++) { const d = buf.getChannelData(c), k = 1.25 / pk; for (let i = 0; i < N; i++) d[i] = Math.tanh(d[i] * k) * 1.05 * Math.min(1, (N - i) / fade); }
  return buf;
}
