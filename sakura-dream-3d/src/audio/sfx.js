// 植物互動音效。每種植物有自己的樂器與音高，聲音刻意柔和。
import { playNote, tone, burst, mtof } from './synth.js';

export const VOICES = {
  sakura: { inst: 'bell', notes: [72, 76, 79, 84] },
  plum: { inst: 'koto', notes: [69, 70, 74, 76] },
  maple: { inst: 'marimba', notes: [60, 64, 67, 71] },
  bamboo: { inst: 'flute', notes: [62, 67, 69, 74] },
  wisteria: { inst: 'harp', notes: [68, 72, 75, 80] },
  ginkgo: { inst: 'piano', notes: [65, 69, 72, 77] },
  pine: { inst: 'koto', notes: [50, 57, 62, 65] },
  willow: { inst: 'harp', notes: [57, 60, 64, 69] },
};

/** 同一音效的最短間隔（秒），避免連點時變吵。 */
export const MIN_GAP = { sprout: 0.8, branch: 0.35, leaf: 0.35, bloom: 0.8, petal: 2.5, windUp: 0.9, click: 0.12, switchPlant: 0.25 };

export function renderSfx(ctx, dest, name, plant, t) {
  const v = VOICES[plant] ?? VOICES.sakura;
  const [a, b, c, d] = v.notes;
  const note = (m, at, vel = 0.3, dur = 0.3) => playNote(ctx, dest, v.inst, m, t + at, dur, vel);
  switch (name) {
    case 'sprout':
      tone(ctx, dest, { freq: mtof(a - 24), glideTo: mtof(a), glide: 0.45, t, peak: 0.12, attack: 0.05, decay: 0.5 });
      note(c, 0.4);
      break;
    case 'branch':
      burst(ctx, dest, { t, peak: 0.07, decay: 0.07, freq: 700, q: 4 });
      burst(ctx, dest, { t: t + 0.09, peak: 0.05, decay: 0.05, freq: 950, q: 4 });
      note(a - 12, 0.05, 0.22);
      break;
    case 'leaf':
      burst(ctx, dest, { t, peak: 0.05, attack: 0.04, decay: 0.18, freq: 4500, q: 1 });
      note(b, 0.02, 0.2); note(c, 0.1, 0.18);
      break;
    case 'bloom':
      [a, b, c, d].forEach((m, i) => note(m, i * 0.11, 0.26, 0.6));
      break;
    case 'petal':
      note(d, 0, 0.1);
      burst(ctx, dest, { t, peak: 0.015, attack: 0.1, decay: 0.3, freq: 5000, q: 2 });
      break;
    case 'windUp':
      burst(ctx, dest, { t, peak: 0.09, attack: 0.45, decay: 0.7, freq: 300, sweepTo: 1400, q: 1.5 });
      break;
    case 'click':
      note(c, 0, 0.28, 0.15);
      break;
    case 'switchPlant':
      note(a, 0, 0.26); note(c, 0.12, 0.26); note(d, 0.24, 0.22);
      break;
    default:
      throw new Error(`未知的音效：${name}`);
  }
}
