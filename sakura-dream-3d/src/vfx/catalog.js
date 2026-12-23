// 特效資料庫（純資料）。每一筆 id 在 particles.js、screen.js、objects.js 其中一處有唯一實作。
export const CATEGORIES = [
  ['magic', '魔法粒子'], ['light', '光影發光'], ['petal', '花瓣葉片'], ['fantasy', '魔法幻想'],
  ['weather', '天氣自然'], ['water', '水與液體'], ['growth', '植物生長'], ['special', '特殊視覺'],
  ['cosmos', '天空宇宙'], ['ground', '環境地面'], ['touch', '互動觸發'], ['cinema', '電影場景'],
].map(([id, name]) => ({ id, name }));

// id, 名稱, 預設顏色（null = 不可調色）, 是否可重播
const LIST = {
  magic: [['stardust', '星塵', '#cfe4ff'], ['spores', '螢光孢子', '#9dffb0'], ['pixies', '精靈光點', '#ffe9a0'], ['ascend', '能量上升流', '#66e0ff'],
    ['vortex', '粒子漩渦', '#ff8ad0'], ['rainbow', '彩虹粒子', null], ['sparks', '魔法火花', '#ffb347', true], ['orbits', '軌道光珠', '#a8b8ff']],
  light: [['bloom', 'Bloom 柔光', null], ['sunrays', '陽光光束', '#ffd9a0'], ['spotlight', '舞台聚光', '#e8f0ff'], ['halo', '樹冠光暈', '#ff9ec4'],
    ['aura', '呼吸靈光', '#80ffcc'], ['neon', '霓虹光環', '#ff3df0'], ['outline', '枝幹輪廓光', '#6affff']],
  petal: [['petalRain', '花瓣雨', '#ffb3cc'], ['petalTornado', '花瓣龍捲', '#ff85ad'], ['goldLeaves', '金色落葉', '#ffc233'], ['mapleDance', '楓葉旋舞', '#ff4a20'],
    ['petalCarpet', '花瓣地毯', '#ff9fbe'], ['petalRibbon', '花瓣緞帶', '#ffd0e0'], ['dandelion', '蒲公英種子', '#f4f8ff']],
  fantasy: [['magicCircle', '魔法陣', '#b36bff', true], ['energyRings', '能量環', '#8a5cff'], ['violetOrbs', '紫色光點', '#b070ff'], ['butterflies', '光之蝴蝶', '#7fd4ff'],
    ['runes', '符文環繞', '#ffd36b'], ['orb', '能量核心球', '#5cf0ff'], ['portal', '傳送門', '#c050ff'], ['crystals', '懸浮水晶', '#9fe8ff']],
  weather: [['snow', '飄雪', '#ffffff'], ['blizzard', '暴風雪', '#dcecff'], ['rain', '細雨', '#8fc0ff'], ['lightning', '閃電', '#c8d8ff', true],
    ['fog', '體積霧', '#8d86b8'], ['windLines', '風之線條', '#e0fff4'], ['rainbowArc', '彩虹橋', null]],
  water: [['ripples', '水面漣漪', '#6fd8ff'], ['drips', '水滴飛濺', '#a8e4ff'], ['bubbles', '上升氣泡', '#c4f4ff'], ['fountain', '噴泉', '#7ec8ff'],
    ['stream', '環繞水流', '#3fb8ff'], ['caustics', '水光波紋', '#57ffe8'], ['dew', '枝梢露珠', '#e4fbff']],
  growth: [['pulse', '生長光脈', '#7dff8a', true], ['buds', '新芽閃爍', '#d4ff70'], ['roots', '根系蔓延', '#62f0a0', true], ['vines', '藤蔓纏繞', '#4fd060', true],
    ['bloomRings', '綻放光圈', '#ff9ad0'], ['sap', '樹液流光', '#ffcf5a'], ['seedBurst', '種子能量爆發', '#b8ff66', true]],
  special: [['holo', '全息掃描', '#38f8ff'], ['glitch', '故障訊號', null], ['pixel', '像素化', null], ['ink', '水墨畫風', '#f2ead8'],
    ['chroma', '色差分離', null], ['kaleido', '萬花筒', null], ['heat', '熱浪扭曲', null]],
  cosmos: [['meteors', '流星雨', '#d8ecff', true], ['galaxy', '銀河漩渦', '#a890ff'], ['constellation', '星座連線', '#9fc4ff'], ['planets', '行星環繞', '#ffb070'],
    ['nebula', '星雲', '#e0508c'], ['blackhole', '黑洞吸積盤', '#ff8830'], ['fireworks', '煙火', null, true]],
  ground: [['glowGrass', '發光草地', '#4cff9a'], ['cracks', '地裂金光', '#ffc040'], ['grid', '能量網格', '#2ad4ff'], ['frost', '冰霜蔓延', '#bfe8ff', true],
    ['lava', '熔岩紋路', '#ff4a10'], ['mushrooms', '螢光蘑菇', '#40e8d0'], ['lanterns', '天燈', '#ffa040']],
  touch: [['shockwave', '點擊衝擊波', '#ffffff', true], ['flowerBurst', '花朵爆發', '#ff9ec8', true], ['tapCircle', '地面召喚陣', '#50ffd0', true], ['dragTrail', '拖曳光軌', '#ffe070'],
    ['starTouch', '觸碰星芒', '#fff0b0', true], ['hearts', '愛心氣球', '#ff5c8a', true], ['equalizer', '音樂律動環', '#60a8ff']],
  cinema: [['letterbox', '電影黑邊', null], ['dof', '淺景深', null], ['vignette', '暗角', null], ['grain', '膠片顆粒', null],
    ['grade', '色彩分級', '#ffd9b0'], ['anamorphic', '寬銀幕光條', '#6090ff'], ['dolly', '推軌運鏡', null]],
};

export const EFFECTS = CATEGORIES.flatMap((c) => LIST[c.id].map(([id, name, color, replay]) => ({ id, name, category: c.id, color, replay: !!replay })));
export const byId = Object.fromEntries(EFFECTS.map((e) => [e.id, e]));
