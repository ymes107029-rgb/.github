export const CATEGORIES = [
  { id: 'piano', name: '夢幻鋼琴' },
  { id: 'zen', name: '日式禪風' },
  { id: 'forest', name: '奇幻森林' },
  { id: 'pure', name: '輕柔純音樂' },
  { id: 'nature', name: '大自然氛圍' },
  { id: 'night', name: '夜晚星空' },
];

export const TRACKS = [
  { id: 'piano-1', category: 'piano', name: '櫻色晨光', seed: 11, bpm: 76, root: 60 },
  { id: 'piano-2', category: 'piano', name: '暖楓午後', seed: 23, bpm: 66, root: 55 },
  { id: 'zen-1', category: 'zen', name: '枯山水', seed: 31, bpm: 56, root: 62 },
  { id: 'zen-2', category: 'zen', name: '竹林月影', seed: 47, bpm: 60, root: 57 },
  { id: 'forest-1', category: 'forest', name: '精靈小徑', seed: 53, bpm: 84, root: 57 },
  { id: 'forest-2', category: 'forest', name: '苔原深處', seed: 61, bpm: 72, root: 52 },
  { id: 'pure-1', category: 'pure', name: '雲朵呼吸', seed: 71, bpm: 64, root: 60 },
  { id: 'pure-2', category: 'pure', name: '初雪寂靜', seed: 83, bpm: 52, root: 58 },
  { id: 'nature-1', category: 'nature', name: '山間清風', seed: 97, bpm: 58, root: 55 },
  { id: 'nature-2', category: 'nature', name: '溪谷微光', seed: 101, bpm: 62, root: 60 },
  { id: 'night-1', category: 'night', name: '星河夢境', seed: 113, bpm: 54, root: 57 },
  { id: 'night-2', category: 'night', name: '流星低語', seed: 127, bpm: 60, root: 53 },
];

export const AMBIENCE = [
  { id: 'wind', name: '微風' },
  { id: 'leaves', name: '樹葉摩擦' },
  { id: 'birds', name: '鳥鳴' },
  { id: 'insects', name: '蟲鳴' },
  { id: 'stream', name: '溪流' },
  { id: 'rain', name: '下雨' },
  { id: 'snow', name: '下雪' },
  { id: 'waves', name: '海浪' },
];

export const SFX = ['sprout', 'branch', 'leaf', 'bloom', 'petal', 'windUp', 'click', 'switchPlant'];

export const PLANTS = [
  { id: 'sakura', name: '櫻花' },
  { id: 'plum', name: '梅花' },
  { id: 'maple', name: '楓樹' },
  { id: 'bamboo', name: '竹子' },
  { id: 'wisteria', name: '紫藤' },
  { id: 'ginkgo', name: '銀杏' },
  { id: 'pine', name: '松樹' },
  { id: 'willow', name: '柳樹' },
];

/** 場景推薦：曲目與環境音（數值為該環境音的音量 0~1） */
export const SCENES = {
  spring: { name: '春天', track: 'piano-1', ambience: { birds: 0.8, wind: 0.6 } },
  summer: { name: '夏天', track: 'forest-1', ambience: { leaves: 0.7, insects: 0.7, birds: 0.5 } },
  autumn: { name: '秋天', track: 'piano-2', ambience: { leaves: 1, wind: 0.5 } },
  winter: { name: '冬天', track: 'pure-2', ambience: { snow: 0.8, wind: 0.8 } },
  night: { name: '夜晚', track: 'night-1', ambience: { insects: 0.7, wind: 0.3 } },
};
