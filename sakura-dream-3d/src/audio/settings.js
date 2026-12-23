import { TRACKS, AMBIENCE, SCENES } from './data.js';
import { LOOP_MODES } from './playlist.js';

export const STORAGE_KEY = 'sakura-dream-3d.audio.v1';

export const DEFAULTS = {
  volume: { master: 0.8, music: 0.6, ambient: 0.5, sfx: 0.6 },
  enabled: { music: true, ambient: true, sfx: true },
  muted: false,
  trackId: 'piano-1',
  loop: 'all',
  shuffle: false,
  auto: true,
  ambience: { ...SCENES.spring.ambience },
};

export function sanitize(raw) {
  const out = structuredClone(DEFAULTS);
  if (!raw || typeof raw !== 'object') return out;
  for (const k of Object.keys(out.volume)) {
    const v = raw.volume?.[k];
    if (Number.isFinite(v)) out.volume[k] = Math.min(1, Math.max(0, v));
  }
  for (const k of Object.keys(out.enabled)) {
    if (typeof raw.enabled?.[k] === 'boolean') out.enabled[k] = raw.enabled[k];
  }
  for (const k of ['muted', 'shuffle', 'auto']) if (typeof raw[k] === 'boolean') out[k] = raw[k];
  if (TRACKS.some((t) => t.id === raw.trackId)) out.trackId = raw.trackId;
  if (LOOP_MODES.includes(raw.loop)) out.loop = raw.loop;
  if (raw.ambience && typeof raw.ambience === 'object') {
    out.ambience = {};
    for (const { id } of AMBIENCE) {
      const v = raw.ambience[id];
      if (Number.isFinite(v) && v > 0) out.ambience[id] = Math.min(1, v);
    }
  }
  return out;
}

export function loadSettings(storage) {
  try { return sanitize(JSON.parse(storage?.getItem(STORAGE_KEY))); } catch { return sanitize(null); }
}

export function saveSettings(storage, settings) {
  try { storage?.setItem(STORAGE_KEY, JSON.stringify(settings)); } catch { /* 無痕模式等情況：略過 */ }
}
