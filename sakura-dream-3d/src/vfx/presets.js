// 主題與組合範例（純資料）
export const THEMES = [
  { id: 'pink', name: '粉色夢幻', view: { plant: 'sakura', style: 'natural', backdrop: 'stars', season: 'spring', night: false },
    track: 'piano-1', ambience: { birds: 0.6, wind: 0.5 }, effects: ['bloom', 'petalRain', 'halo', 'stardust', 'hearts', 'petalCarpet'] },
  { id: 'magic', name: '魔法森林', view: { plant: 'willow', style: 'aurora', backdrop: 'forest', season: 'summer', night: true },
    track: 'forest-1', ambience: { insects: 0.7, stream: 0.5 }, effects: ['spores', 'magicCircle', 'butterflies', 'mushrooms', 'fog', 'pixies', 'glowGrass'] },
  { id: 'cosmos', name: '星空宇宙', view: { plant: 'wisteria', style: 'violet', backdrop: 'stars', season: 'spring', night: true },
    track: 'night-1', ambience: { wind: 0.3 }, effects: ['galaxy', 'meteors', 'nebula', 'planets', 'constellation', 'orbits', 'grid'] },
  { id: 'ice', name: '冰雪水晶', view: { plant: 'sakura', style: 'moon', backdrop: 'aurora', season: 'winter', night: true },
    track: 'pure-2', ambience: { snow: 0.8, wind: 0.6 }, effects: ['snow', 'crystals', 'frost', 'fog', 'halo', 'dew'], colors: { halo: '#7cc8ff', fog: '#7090c0' } },
  { id: 'gold', name: '黃金森林', view: { plant: 'ginkgo', style: 'gold', backdrop: 'fuji', season: 'autumn', night: false },
    track: 'piano-2', ambience: { leaves: 0.9, birds: 0.4 }, effects: ['goldLeaves', 'sunrays', 'sparks', 'cracks', 'grade', 'bloom'], colors: { grade: '#ffdc98' } },
];

export const COMBOS = [
  { id: 'c-sakura', name: '櫻花樹', view: { plant: 'sakura' }, effects: ['ascend', 'petalRain', 'bloom', 'stardust'], colors: { ascend: '#ff9ac8' } },
  { id: 'c-magic', name: '魔法樹', view: { plant: 'plum' }, effects: ['magicCircle', 'energyRings', 'violetOrbs', 'fog'] },
  { id: 'c-maple', name: '楓樹', view: { plant: 'maple', season: 'autumn' }, effects: ['goldLeaves', 'sunrays', 'halo'], colors: { halo: '#ffaa50' } },
  { id: 'c-ice', name: '冰雪樹', view: { plant: 'sakura', season: 'winter', style: 'snow' }, effects: ['snow', 'crystals', 'halo', 'fog'], colors: { halo: '#70b8ff', fog: '#8098c0' } },
];

// 巔峰模式搭配的特效：為倒影與體積光留出空間，只留最有層次的幾種
export const PEAK = {
  id: 'peak', name: '巔峰模式',
  effects: ['bloom', 'stardust', 'pixies', 'orbits', 'butterflies', 'petalRain', 'magicCircle', 'dew', 'buds', 'meteors', 'fireworks', 'lanterns', 'vignette'],
  levels: { bloom: 1.3, stardust: 0.9, pixies: 0.7, orbits: 0.7, butterflies: 0.7, petalRain: 0.5, magicCircle: 0.5, dew: 0.5, buds: 0.4, lanterns: 0.8, vignette: 0.55 },
  colors: { pixies: '#ffe6b0', orbits: '#d0b8ff', butterflies: '#b8e4ff', magicCircle: '#e090ff' },
  skipOnSmall: ['fireworks'],
};
export const CINEMA = [['mirror', '🌊 水面倒影'], ['rays', '🌤 體積光束'], ['camera', '🎬 電影運鏡'], ['beat', '🎵 音樂律動']];

// 極致華麗：只開特效，不更換目前的植物、背景和音樂。強度逐一調過，層次分明不搶主角。
export const ULTIMATE = {
  id: 'ultimate', name: '極致華麗',
  effects: ['bloom', 'halo', 'sunrays', 'stardust', 'pixies', 'orbits', 'butterflies', 'petalRain', 'petalRibbon', 'petalCarpet',
    'magicCircle', 'energyRings', 'dew', 'buds', 'sap', 'meteors', 'fireworks', 'lanterns', 'ripples', 'constellation', 'vignette', 'grade'],
  levels: { bloom: 0.25, halo: 0.35, sunrays: 0.4, stardust: 0.9, pixies: 0.6, orbits: 0.6, butterflies: 0.7, petalRain: 0.55, petalRibbon: 0.35, petalCarpet: 0.8,
    magicCircle: 0.55, energyRings: 0.25, dew: 0.6, buds: 0.35, sap: 0.5, lanterns: 0.7, ripples: 0.45, vignette: 0.8, grade: 0.45 },
  colors: { sunrays: '#ffd2dc', pixies: '#ffe6b0', orbits: '#d0b8ff', butterflies: '#b8e4ff', petalRibbon: '#ffe4ee', magicCircle: '#e090ff', energyRings: '#ff9ad0', ripples: '#ffb8e0', grade: '#ffe0ee' },
  // 手機省下最吃效能的幾項
  skipOnSmall: ['sunrays', 'fireworks', 'constellation', 'grade'],
};
