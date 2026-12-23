import { mulberry32 } from './random.js';

export const mtof = (m) => 440 * 2 ** ((m - 69) / 12);

const noiseCache = new WeakMap();
export function noiseBuffer(ctx, color = 'white') {
  let set = noiseCache.get(ctx);
  if (!set) noiseCache.set(ctx, (set = {}));
  if (set[color]) return set[color];
  const len = ctx.sampleRate * 4;
  const buf = ctx.createBuffer(1, len, ctx.sampleRate);
  const d = buf.getChannelData(0);
  const rnd = mulberry32(color === 'white' ? 5 : 9);
  let last = 0;
  for (let i = 0; i < len; i++) {
    const w = rnd() * 2 - 1;
    if (color === 'brown') { last = (last + 0.02 * w) / 1.02; d[i] = last * 3.5; } else d[i] = w;
  }
  // 頭尾交叉淡化，讓循環點沒有爆音
  const fade = 2048;
  for (let i = 0; i < fade; i++) {
    const a = i / fade;
    d[i] = d[i] * a + d[len - fade + i] * (1 - a);
  }
  set[color] = buf;
  return buf;
}

export function reverbImpulse(ctx, seconds = 2.2) {
  const len = Math.floor(ctx.sampleRate * seconds);
  const buf = ctx.createBuffer(2, len, ctx.sampleRate);
  const rnd = mulberry32(3);
  for (let c = 0; c < 2; c++) {
    const d = buf.getChannelData(c);
    for (let i = 0; i < len; i++) d[i] = (rnd() * 2 - 1) * (1 - i / len) ** 3;
  }
  return buf;
}

/** 一次性的音：振盪器 → 包絡 → dest，結束後自動拆線。 */
export function tone(ctx, dest, { freq, t, peak = 0.2, attack = 0.01, decay = 0.5, type = 'sine', glideTo, glide = 0.1, detune = 0 }) {
  const osc = ctx.createOscillator();
  const g = ctx.createGain();
  osc.type = type;
  osc.detune.value = detune;
  osc.frequency.setValueAtTime(freq, t);
  if (glideTo) osc.frequency.exponentialRampToValueAtTime(glideTo, t + glide);
  g.gain.setValueAtTime(0, t);
  g.gain.linearRampToValueAtTime(peak, t + attack);
  g.gain.exponentialRampToValueAtTime(0.0001, t + attack + decay);
  osc.connect(g).connect(dest);
  osc.start(t);
  osc.stop(t + attack + decay + 0.05);
  osc.onended = () => { osc.disconnect(); g.disconnect(); };
}

/** 一次性的濾波噪音。 */
export function burst(ctx, dest, { t, peak = 0.1, attack = 0.005, decay = 0.1, freq = 2000, q = 1, type = 'bandpass', sweepTo }) {
  const src = ctx.createBufferSource();
  const f = ctx.createBiquadFilter();
  const g = ctx.createGain();
  src.buffer = noiseBuffer(ctx);
  f.type = type;
  f.Q.value = q;
  f.frequency.setValueAtTime(freq, t);
  if (sweepTo) f.frequency.exponentialRampToValueAtTime(sweepTo, t + attack + decay);
  g.gain.setValueAtTime(0, t);
  g.gain.linearRampToValueAtTime(peak, t + attack);
  g.gain.exponentialRampToValueAtTime(0.0001, t + attack + decay);
  src.connect(f).connect(g).connect(dest);
  src.start(t, (t * 1.37) % 2);
  src.stop(t + attack + decay + 0.05);
  src.onended = () => { src.disconnect(); f.disconnect(); g.disconnect(); };
}

export function playNote(ctx, dest, inst, note, t, dur, vel) {
  const f = mtof(note);
  const v = vel * 0.5;
  switch (inst) {
    case 'piano':
      tone(ctx, dest, { freq: f, t, peak: v, decay: dur + 0.9, type: 'triangle' });
      tone(ctx, dest, { freq: f * 2.002, t, peak: v * 0.25, decay: dur * 0.6 + 0.3 });
      break;
    case 'koto':
      tone(ctx, dest, { freq: f, t, peak: v, attack: 0.004, decay: dur + 0.6, type: 'triangle', detune: 3 });
      tone(ctx, dest, { freq: f * 3, t, peak: v * 0.2, attack: 0.002, decay: 0.2 });
      break;
    case 'harp':
      tone(ctx, dest, { freq: f, t, peak: v, decay: dur + 0.7 });
      tone(ctx, dest, { freq: f * 2, t, peak: v * 0.2, decay: 0.4 });
      break;
    case 'flute':
      tone(ctx, dest, { freq: f * 0.985, glideTo: f, t, peak: v * 0.8, attack: 0.12, decay: dur + 0.5 });
      burst(ctx, dest, { t, peak: v * 0.08, attack: 0.1, decay: dur * 0.6, freq: f * 2, q: 8 });
      break;
    case 'bell':
      tone(ctx, dest, { freq: f * 2, t, peak: v * 0.6, decay: dur + 1.8 });
      tone(ctx, dest, { freq: f * 5.52, t, peak: v * 0.1, decay: 0.7 });
      break;
    case 'marimba':
      tone(ctx, dest, { freq: f, t, peak: v, attack: 0.004, decay: 0.7 });
      tone(ctx, dest, { freq: f * 4, t, peak: v * 0.2, attack: 0.002, decay: 0.12 });
      break;
    default: // pad
      tone(ctx, dest, { freq: f, t, peak: v * 0.45, attack: dur * 0.3, decay: dur * 0.85, type: 'triangle', detune: -6 });
      tone(ctx, dest, { freq: f, t, peak: v * 0.45, attack: dur * 0.3, decay: dur * 0.85, detune: 7 });
  }
}
