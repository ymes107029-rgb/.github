// 原創生成式作曲：由固定種子產生樂譜，不使用任何既有旋律或音檔。
import { mulberry32 } from './random.js';

const STYLES = {
  piano: { scale: [0, 2, 4, 5, 7, 9, 11], chords: [0, 5, 3, 4, 0, 2, 3, 4], lead: 'piano', comp: 'piano', arp: 2, density: 0.65 },
  zen: { scale: [0, 1, 5, 7, 8], chords: [0, 2, 0, 3, 1, 0, 3, 0], lead: 'flute', comp: 'koto', arp: 1, density: 0.35 },
  forest: { scale: [0, 2, 3, 5, 7, 9, 10], chords: [0, 3, 6, 0, 2, 3, 4, 0], lead: 'flute', comp: 'harp', arp: 2, density: 0.55 },
  pure: { scale: [0, 2, 4, 5, 7, 9, 11], chords: [0, 3, 5, 4, 0, 3, 1, 4], lead: 'bell', comp: null, arp: 0, density: 0.3 },
  nature: { scale: [0, 2, 4, 7, 9], chords: [0, 2, 3, 1, 0, 3, 2, 0], lead: 'marimba', comp: 'harp', arp: 1, density: 0.3 },
  night: { scale: [0, 2, 4, 6, 7, 9, 11], chords: [0, 4, 5, 2, 0, 1, 5, 4], lead: 'bell', comp: 'harp', arp: 1, density: 0.28 },
};

const BARS = 24;

export function compose(track) {
  const style = STYLES[track.category];
  const rnd = mulberry32(track.seed);
  const beat = 60 / track.bpm;
  const bar = beat * 4;
  const n = style.scale.length;
  const midi = (degree, octave = 0) =>
    track.root + style.scale[((degree % n) + n) % n] + 12 * (Math.floor(degree / n) + octave);
  const events = [];
  const add = (t, dur, note, vel, inst) => events.push({ t, dur, midi: note, vel, inst });
  let degree = n;

  for (let b = 0; b < BARS; b++) {
    const t0 = b * bar;
    const chord = style.chords[b % style.chords.length];
    const tones = [chord, chord + 2, chord + 4];
    const closing = b === BARS - 1;

    for (const d of tones) add(t0, bar * 0.95, midi(d), 0.16, 'pad');
    add(t0, bar * 0.9, midi(chord, -1), 0.22, style.comp === 'koto' ? 'koto' : 'pad');

    if (style.comp && style.arp && !closing) {
      const steps = style.arp * 4;
      const pattern = [0, 2, 4, 7, 4, 2, 4, 2];
      for (let i = 0; i < steps; i++) {
        if (style.arp === 1 && rnd() < 0.3) continue;
        add(t0 + i * (bar / steps), beat * 0.9, midi(chord + pattern[i % pattern.length]), 0.2 + rnd() * 0.06, style.comp);
      }
    }
    // 旋律：前四小節留白，之後以級進為主，強拍落在和弦音上。
    if (b >= 4 && !closing) {
      for (let i = 0; i < 4; i++) {
        if (rnd() > style.density + (i === 0 ? 0.2 : 0)) continue;
        degree += Math.floor(rnd() * 5) - 2;
        if (i === 0) degree = tones[Math.floor(rnd() * 3)] + n;
        degree = Math.max(n - 2, Math.min(2 * n + 1, degree));
        add(t0 + i * beat, beat * (rnd() < 0.3 ? 2 : 1.1), midi(degree), 0.3 + rnd() * 0.1, style.lead);
      }
    }
  }
  events.sort((a, b) => a.t - b.t);
  return { duration: BARS * bar, events };
}
