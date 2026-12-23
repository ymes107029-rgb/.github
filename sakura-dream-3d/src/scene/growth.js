// 純邏輯：成長階段與事件，不依賴 Three.js，方便測試。
export const GROW_SECONDS = 24;

export const STAGES = [
  { id: 'skeleton', name: '骨架', from: 0 },
  { id: 'wood', name: '樹幹', from: 0.42 },
  { id: 'blossoms', name: '開花', from: 0.56 },
  { id: 'petals', name: '飄落', from: 0.82 },
];

export const MILESTONES = [
  { at: 0.02, sfx: 'sprout', label: '種子發芽' },
  { at: 0.1, sfx: 'branch', label: '樹枝生長' },
  { at: 0.2, sfx: 'branch', label: '樹枝生長' },
  { at: 0.3, sfx: 'branch', label: '樹枝生長' },
  { at: 0.43, sfx: 'leaf', label: '樹幹成形' },
  { at: 0.57, sfx: 'leaf', label: '花苞生成' },
  { at: 0.65, sfx: 'bloom', label: '花朵綻放' },
  { at: 0.82, sfx: 'bloom', label: '滿開' },
];

/** 回傳 (from, to] 區間內跨過的里程碑。 */
export const crossed = (from, to) => MILESTONES.filter((m) => m.at > from && m.at <= to);

export const span = (g, a, b) => Math.max(0, Math.min(1, (g - a) / (b - a)));

export const stageIndex = (g) => STAGES.findLastIndex((s) => g >= s.from);
export const stageName = (g) => STAGES[stageIndex(g)].name;
