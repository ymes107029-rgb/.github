// 八種環境音，全部即時合成。每層：持續噪音床 + 由 tick() 排程的零星事件。
import { noiseBuffer, tone, burst } from './synth.js';

export function createLayer(ctx, id, dest, random = Math.random) {
  const out = ctx.createGain();
  out.gain.value = 0;
  out.connect(dest);
  const nodes = [];
  const r = (a, b) => a + random() * (b - a);

  function bed({ color = 'white', type = 'lowpass', freq = 800, q = 0.7, gain = 0.2, lfoRate, lfoDepth = 0, sweep = 0 }) {
    const src = ctx.createBufferSource();
    const f = ctx.createBiquadFilter();
    const g = ctx.createGain();
    src.buffer = noiseBuffer(ctx, color);
    src.loop = true;
    f.type = type;
    f.frequency.value = freq;
    f.Q.value = q;
    g.gain.value = gain;
    src.connect(f).connect(g).connect(out);
    nodes.push(src, f, g);
    if (lfoRate) {
      const lfo = ctx.createOscillator();
      const amt = ctx.createGain();
      lfo.frequency.value = lfoRate;
      amt.gain.value = gain * lfoDepth;
      lfo.connect(amt).connect(g.gain);
      lfo.start();
      nodes.push(lfo, amt);
      if (sweep) {
        const amt2 = ctx.createGain();
        amt2.gain.value = sweep;
        lfo.connect(amt2).connect(f.frequency);
        nodes.push(amt2);
      }
    }
    src.start(ctx.currentTime, random() * 3);
  }

  let next = null;
  let gap = null;
  let emit = null;

  switch (id) {
    case 'wind':
      bed({ color: 'brown', freq: 420, gain: 0.45, lfoRate: 0.11, lfoDepth: 0.6, sweep: 180 });
      break;
    case 'leaves':
      bed({ type: 'highpass', freq: 3500, gain: 0.012 });
      gap = () => r(0.4, 2.2);
      emit = (t) => {
        for (let i = 0; i < 9; i++) burst(ctx, out, { t: t + i * r(0.03, 0.09), peak: r(0.02, 0.07), decay: r(0.05, 0.14), freq: r(3000, 7000), q: 0.8 });
      };
      break;
    case 'birds':
      gap = () => r(1.2, 4.5);
      emit = (t) => {
        const base = r(2200, 4200);
        const n = 2 + Math.floor(random() * 4);
        for (let i = 0; i < n; i++) tone(ctx, out, { freq: base * r(0.9, 1.1), glideTo: base * r(1.15, 1.5), glide: 0.07, t: t + i * 0.13, peak: 0.09, attack: 0.012, decay: 0.08 });
      };
      break;
    case 'insects':
      gap = () => r(0.45, 0.8);
      emit = (t) => {
        const f = random() < 0.7 ? 4300 : 5100;
        for (let i = 0; i < 4; i++) tone(ctx, out, { freq: f, t: t + i * 0.055, peak: 0.035, attack: 0.008, decay: 0.03 });
      };
      break;
    case 'stream':
      bed({ type: 'bandpass', freq: 900, q: 0.6, gain: 0.16, lfoRate: 0.7, lfoDepth: 0.25, sweep: 200 });
      gap = () => r(0.05, 0.18);
      emit = (t) => tone(ctx, out, { freq: r(350, 900), glideTo: r(900, 1700), glide: 0.05, t, peak: r(0.01, 0.045), decay: 0.06 });
      break;
    case 'rain':
      bed({ type: 'lowpass', freq: 4200, gain: 0.14 });
      gap = () => r(0.02, 0.09);
      emit = (t) => burst(ctx, out, { t, peak: r(0.03, 0.12), decay: 0.025, freq: r(1500, 6000), q: 3 });
      break;
    case 'snow':
      bed({ color: 'brown', freq: 240, gain: 0.3, lfoRate: 0.07, lfoDepth: 0.5 });
      gap = () => r(1.5, 4);
      emit = (t) => tone(ctx, out, { freq: r(1800, 3200), t, peak: 0.018, attack: 0.05, decay: 1.2 });
      break;
    case 'waves':
      bed({ color: 'brown', freq: 700, gain: 0.4, lfoRate: 0.12, lfoDepth: 0.9, sweep: 350 });
      bed({ type: 'bandpass', freq: 2200, q: 0.5, gain: 0.05, lfoRate: 0.12, lfoDepth: 0.95 });
      break;
    default:
      throw new Error(`未知的環境音：${id}`);
  }

  return {
    id,
    out,
    tick(now, until) {
      if (!emit) return;
      if (next === null || next < now - 0.05) next = now + gap() * 0.4;
      while (next < until) { emit(next); next += gap(); }
    },
    dispose() {
      for (const n of nodes) { try { n.stop?.(); } catch { /* 已停止 */ } n.disconnect(); }
      out.disconnect();
    },
  };
}
