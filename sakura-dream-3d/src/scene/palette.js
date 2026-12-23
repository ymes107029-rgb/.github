// 各植物在四季的花葉顏色（深、中、亮）與密度
const P = (a, b, c, density = 1) => ({ colors: [a, b, c], density });

export const FOLIAGE = {
  sakura: {
    spring: P(0xd93a6a, 0xff7fa8, 0xffd9e6),
    summer: P(0x1f6b3a, 0x46a85a, 0xc4ec9a, 0.8),
    autumn: P(0x9c3b1e, 0xe0702c, 0xffc27a, 0.75),
    winter: P(0x8fa6c8, 0xd4e2f4, 0xffffff, 0.3),
  },
  plum: {
    spring: P(0xb8204c, 0xf2557f, 0xffc2d2, 0.7),
    summer: P(0x275c33, 0x4f9348, 0xb5da8c, 0.7),
    autumn: P(0x8a6a1a, 0xc9a13a, 0xffe29a, 0.55),
    winter: P(0xa80f36, 0xf0305c, 0xffb3c4),
  },
  maple: {
    spring: P(0x4f8a2c, 0x8cc152, 0xe2f7a0),
    summer: P(0x1d5a2a, 0x3b9440, 0x9fd66a),
    autumn: P(0xa5150f, 0xec4a1f, 0xffb03a),
    winter: P(0x6b2a22, 0x9a4a35, 0xd9a58a, 0.12),
  },
  bamboo: {
    spring: P(0x2f7a3c, 0x6fc05a, 0xd8f59a),
    summer: P(0x1f6436, 0x45a350, 0xa8e07a),
    autumn: P(0x6e7a26, 0xb5b04f, 0xf2e58c),
    winter: P(0x2f5c4c, 0x5f8f7a, 0xd8efe6, 0.7),
  },
};

export const LEAF_SHAPE = { sakura: 0, plum: 0, maple: 1, bamboo: 2 };

export const SKY = {
  spring: { sky: 0x070406, ground: 0x1c1216, rim: 0xff8fb0 },
  summer: { sky: 0x030806, ground: 0x0f1a13, rim: 0x8fe0a0 },
  autumn: { sky: 0x090503, ground: 0x1f140c, rim: 0xffb070 },
  winter: { sky: 0x04070d, ground: 0x2a3242, rim: 0xa8c8ff },
  night: { sky: 0x02030b, ground: 0x0d101f, rim: 0x8090ff },
};

/** 光色樣式：null 表示依植物與季節的自然配色 */
export const STYLES = [
  { id: 'natural', name: '自然', colors: null, wire: 0x4dd97a },
  { id: 'crimson', name: '緋紅', colors: [0x8f0a2e, 0xf0245c, 0xffb0c0], wire: 0xff5c7a, rim: 0xff4060 },
  { id: 'moon', name: '月光藍', colors: [0x1c4fb8, 0x4fb4ff, 0xe0f6ff], wire: 0x58c8ff, rim: 0x70b8ff },
  { id: 'violet', name: '紫藤', colors: [0x4b1f9c, 0x9a62f2, 0xeed8ff], wire: 0xb288ff, rim: 0xa880ff },
  { id: 'gold', name: '黃金', colors: [0xb05a00, 0xffb11f, 0xfff2b8], wire: 0xffc44d, rim: 0xffb040 },
  { id: 'aurora', name: '極光', colors: [0x2448d8, 0x1fe0b0, 0xff8fe0], wire: 0x4dffd0, rim: 0x60ffd0 },
  { id: 'snow', name: '純白', colors: [0x8c94b0, 0xd8dcf0, 0xffffff], wire: 0xd8e8ff, rim: 0xc8d8ff },
];
