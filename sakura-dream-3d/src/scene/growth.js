// 純邏輯：成長階段與事件，不依賴 Three.js，方便測試。
export const GROW_SECONDS = 40;

export const MILESTONES = [
  { at: 0.02, sfx: 'sprout', label: '種子發芽' },
  { at: 0.18, sfx: 'branch', label: '樹枝生長' },
  { at: 0.3, sfx: 'branch', label: '樹枝生長' },
  { at: 0.42, sfx: 'branch', label: '樹枝生長' },
  { at: 0.52, sfx: 'leaf', label: '葉片生成' },
  { at: 0.62, sfx: 'leaf', label: '葉片生成' },
  { at: 0.74, sfx: 'bloom', label: '花朵綻放' },
  { at: 0.9, sfx: 'bloom', label: '滿開' },
];

/** 回傳 (from, to] 區間內跨過的里程碑。 */
export const crossed = (from, to) => MILESTONES.filter((m) => m.at > from && m.at <= to);

export const span = (g, a, b) => Math.max(0, Math.min(1, (g - a) / (b - a)));

export const stageName = (g) =>
  g < 0.1 ? '種子' : g < 0.5 ? '長枝' : g < 0.72 ? '長葉' : g < 0.95 ? '開花' : '滿開';
