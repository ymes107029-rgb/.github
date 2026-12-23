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
    track: 'piano-2', ambience: { leaves: 0.9, birds: 0.4 }, effects: ['goldLeaves', 'sunrays', 'sparks', 'cracks', 'grade', 'bloom'], colors: { grade: '#ffc060' } },
];

export const COMBOS = [
  { id: 'c-sakura', name: '櫻花樹', view: { plant: 'sakura' }, effects: ['ascend', 'petalRain', 'bloom', 'stardust'], colors: { ascend: '#ff9ac8' } },
  { id: 'c-magic', name: '魔法樹', view: { plant: 'plum' }, effects: ['magicCircle', 'energyRings', 'violetOrbs', 'fog'] },
  { id: 'c-maple', name: '楓樹', view: { plant: 'maple', season: 'autumn' }, effects: ['goldLeaves', 'sunrays', 'halo'], colors: { halo: '#ffaa50' } },
  { id: 'c-ice', name: '冰雪樹', view: { plant: 'sakura', season: 'winter', style: 'snow' }, effects: ['snow', 'crystals', 'halo', 'fog'], colors: { halo: '#70b8ff', fog: '#8098c0' } },
];
