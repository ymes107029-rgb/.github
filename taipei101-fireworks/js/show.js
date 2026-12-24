// 50 秒的編排：所有波次都落在 120 BPM 的拍點上（每拍 0.5 秒）
import * as THREE from 'three';
import { Choreo } from './fireworks.js';
import { LM } from './city.js';
import { MIDNIGHT as M, DURATION, ledgeY } from './shared.js';

export const C = {
  gold: [1, .60, .20], amber: [1, .42, .10], white: [1, .90, .74], silver: [.82, .90, 1], pink: [1, .20, .46], magenta: [1, .12, .75],
  violet: [.52, .20, 1], blue: [.16, .38, 1], cyan: [.16, .85, 1], green: [.22, 1, .42], red: [1, .13, .08], lemon: [1, .86, .25],
};

export function compose(q) {
  const s = new Choreo(q), all = [0, 1, 2, 3, 4, 5, 6, 7];
  // 午夜：由下而上點燃，兩輪
  all.forEach(i => s.fan(M + i * .125, i, { c0: C.white, c1: C.gold, n: 30, speed: 70, life: 1.7, power: 5.5 }));
  s.spire(M + 1, { n: 110, c0: C.white, power: 7 });
  all.forEach(i => s.fan(M + 2 + (7 - i) * .125, i, { c0: C.gold, c1: C.amber, n: 30, speed: 78, elev: .75, life: 2.0, power: 5 }));
  s.spire(M + 3, { n: 80, c0: C.gold, cone: .9 });
  // 16–20：暖白齊射，低角度長曳光
  for (let b = 0; b < 8; b++) { const t = M + 4 + b * .5; for (const i of all) if ((i + b) % 2 === 0) s.fan(t + (i % 4) * .03, i, { c0: C.white, c1: [1, .70, .42], n: 26, speed: 92, elev: b % 4 < 2 ? .28 : .85, spread: .32, life: 1.6, trail: .6, power: 4.6, tip: b > 4 ? .12 : 0 }); }
  // 20–25：金柳，長時間垂落
  for (let b = 0; b < 5; b++) { const t = M + 8 + b; for (const i of all) if (b === 0 || (i + b) % 2) s.fan(t + (b % 2 ? i : 7 - i) * .06, i, { c0: C.gold, c1: C.amber, n: 26, speed: 74, elev: 1.0, spread: .35, life: 3.0, trail: 1.15, k: .95, power: 4.2, width: .36, flick: .4, light: .8 }); s.spire(t, { n: 46, c0: C.gold, c1: C.amber, life: 2.6 }); }
  // 25–30：粉紫旋舞，光束繞塔盤旋
  for (let b = 0; b < 10; b++) { const t = M + 13 + b * .5; for (const i of all) { const f = (i + b) % 4; const c = [C.pink, C.violet, C.magenta, C.blue][(i + (b >> 1)) % 4]; s.fan(t + i * .04, i, { faces: [f, (f + 2) % 4], c0: c, c1: [C.magenta, C.blue, C.violet, C.cyan][(i + (b >> 1)) % 4], n: 30, speed: 80, elev: .5, spread: .5, life: 1.5, power: 6 }); }
    if (b % 2 === 0) s.spire(t, { n: 60, c0: C.magenta, c1: C.violet, cone: 1.35, speed: 48 });
    if (b % 2 === 0) for (const f of [0, 1, 2, 3]) s.fan(t + .25, 8, { faces: [f], c0: C.pink, c1: C.violet, n: 9, speed: 46, elev: .6, life: 1.2, power: 6 }); }
  // 30–35：青藍綠球形花，環繞塔身
  const pal = [[C.cyan, C.blue], [C.green, C.cyan], [C.blue, C.violet], [C.silver, C.cyan], [C.lemon, C.green]];
  for (let b = 0; b < 10; b++) { const t = M + 17.5 + b * .5;
    for (let j = 0; j < 4; j++) { const f = (j + b) % 4, lv = (b * 3 + j * 2) % 8, p = pal[(b + j) % 5]; s.shell(t + j * .05, lv, f, ((b * 37 + j * 53) % 100) / 60 - .8, { c0: p[0], c1: p[1], n: 110, speed: 60, life: 1.9, core: j % 2 ? C.white : null, ring: (b + j) % 5 === 0, flick: j === 2 ? .8 : 0 }); }
    if (b > 1) for (const i of all) if ((i + b) % 4 === 0) s.fan(t, i, { c0: C.silver, c1: C.blue, n: 18, speed: 70, elev: .9, life: 1.3, power: 4.6 }); }
  // 35–44：終場。全樓層火牆 → 彩色花海 → 白金總攻
  for (let b = 0; b < 8; b++) { const t = M + 23 + b * .5; for (const i of all) { const c = b % 4 < 2 ? [C.white, C.gold] : [C.lemon, C.red]; s.fan(t + (b % 2 ? i : 7 - i) * .035, i, { c0: c[0], c1: c[1], n: 22, speed: 82, elev: .35 + (b % 3) * .3, life: 1.7, power: 4.4, light: .8 }); }
    for (let j = 0; j < 3; j++) { const p = [C.red, C.pink, C.lemon, C.cyan, C.violet, C.green][(b + j * 2) % 6]; s.shell(t, (b * 5 + j * 3) % 8, (b + j) % 4, ((b * 29 + j * 47) % 100) / 62 - .8, { c0: p, c1: C.white, n: 90, speed: 58 }, 96, .8); }
    s.spire(t, { n: 60, c0: b % 2 ? C.lemon : C.white, c1: C.red, cone: .7 }); }
  for (let b = 0; b < 14; b++) { const t = M + 27 + b * .25; for (const i of all) if ((i + b) % 2 === 0) s.fan(t, i, { ...(([a, z]) => ({ c0: a, c1: z }))([[C.white, C.gold], [C.gold, C.red], [C.pink, C.magenta], [C.silver, C.blue]][(b >> 1) % 4]), n: 22, speed: 100, elev: .2 + (b % 5) * .24, spread: .4, life: 1.8, trail: .6, power: 4.0, tip: .07, light: .7 }); if (b % 2 === 0) s.spire(t, { n: 80, c0: C.white, cone: .55, speed: 84, life: 2.2 }); }
  // 最後一擊：金冠大柳
  const E = M + 31; for (const i of all) s.fan(E, i, { c0: i % 2 ? C.gold : [1, .74, .42], c1: i % 2 ? C.red : C.amber, n: 40, speed: 112, elev: .8, spread: .6, life: 3.6, trail: 1.3, k: .95, power: 3.6, flick: .8, light: 1.0 });
  for (let j = 0; j < 8; j++) s.shell(E - .9 + (j % 2) * .1, 7 - (j >> 1), j % 4, j % 2 ? .6 : -.6, { c0: C.gold, c1: C.amber, n: 120, speed: 62, life: 3.4, trail: 1.1, k: 1.0, grav: 6, flick: .7 }, 104, 1.0);
  s.spire(E, { n: 220, c0: C.white, c1: C.gold, cone: 1.0, speed: 92, life: 3.4, power: 7 });
  cityShow(s); roofShow(s);
  return s;
}

// 兩側城市上空的大型花：依當下鏡頭方位左右對稱排開，填滿橫式畫面
function cityShow(s) {
  const pair = (t, lat, y, depth, o, odd = 0) => {
    const T = Math.min(t + .5, DURATION), x = hermite(k => k[1][0], T), z = hermite(k => k[1][2], T), l = Math.hypot(x, z), f = [-x / l, -z / l], n = [-f[1], f[0]];
    for (const q of [-1, 1]) { // 兩側的高低、遠近與大小各自不同，避免鏡像感
      const j = s.r(), L = lat * q + (s.r() - .5) * 90, D = depth + (s.r() - .5) * 160, g = .95 + j * .55, sp = o.speed || 112;
      s.city(t + (q > 0 ? odd : 0) + s.r() * .08, [n[0] * L + f[0] * D, y + (s.r() - .4) * 90, n[1] * L + f[1] * D], { ...o, speed: sp * g, n: Math.round((o.n || 120) * (.75 + j * .6)) });
    }
  };
  const P = [[C.pink, C.violet], [C.cyan, C.blue], [C.lemon, C.green], [C.red, C.amber], [C.violet, C.cyan], [C.green, C.lemon], [C.magenta, C.pink], [C.blue, C.silver]];
  const willow = { c0: C.gold, c1: C.amber, life: 3.5, trail: 1.3, k: 1.05, grav: 7, flick: .7, power: 4.4, n: 120, speed: 104 };
  // 歸零：由內而外依序綻放
  [[190, 330], [360, 390], [540, 320]].forEach(([l, y], i) => pair(M + .35 + i * .3, l, y, 160 + i * 60, { c0: [C.gold, C.red, C.gold][i], c1: [C.amber, C.gold, C.amber][i], core: C.white, speed: 118 }));
  for (let b = 0; b < 3; b++) pair(M + 2 + b * .75, 250 + (b % 2) * 210, 300 + b * 35, 260, { c0: [C.silver, C.lemon, C.red][b], c1: [C.blue, C.amber, C.gold][b], flick: b === 0 ? .9 : 0 }, .12);
  for (let b = 0; b < 4; b++) pair(M + 4.5 + b, 330 + (b % 2) * 170, 340 + (b % 3) * 45, 360, { c0: b % 2 ? C.red : C.silver, c1: b % 2 ? C.gold : C.cyan, ring: b === 2, core: b % 2 ? C.lemon : null }, .2);
  for (let b = 0; b < 5; b++) pair(M + 8 + b, 270 + (b % 2) * 200, 370 + (b % 3) * 30, 300, willow, .3);
  for (let b = 0; b < 9; b++) { const p = P[[0, 4, 6, 7][b % 4]]; pair(M + 13.25 + b * .5, 210 + (b * 2 % 3) * 130, 250 + (b % 3) * 40, 60 + (b % 2) * 160, { c0: p[0], c1: p[1], speed: 100, ring: b % 4 === 3 }, .12); }
  for (let b = 0; b < 6; b++) { const p = P[(b * 3 + 1) % 8]; pair(M + 17.75 + b * .85, 240 + (b % 3) * 130, 300 + (b % 2) * 70, 240, { c0: p[0], c1: p[1], core: b % 2 ? C.white : null, flick: b % 3 === 0 ? .8 : 0 }, .2); }
  // 終場：滿天花海，色彩逐拍輪替
  for (let b = 0; b < 16; b++) { const p = P[(b * 5 + 3) % 8]; pair(M + 23.25 + b * .5, 200 + (b * 2 % 5) * 95, 330 + (b * 3 % 4) * 42, 180 + (b % 3) * 120, { c0: p[0], c1: b % 3 ? p[1] : C.gold, core: b % 4 === 0 ? C.white : null, ring: b % 6 === 5, n: 110, sat: 1.3 }, .14); }
  [[230, 420], [430, 380], [640, 420]].forEach(([l, y], i) => pair(M + 31 + i * .22, l, y, 200 + i * 60, { ...willow, n: 160, speed: 128, life: 4 }));
}

// 地標屋頂的小型噴花，與主秀同拍
function roofShow(s) {
  const roofs = LM.filter(l => l[2] > 105 && !(l[0] > 400 && l[1] > -200)), r = s.r;
  const cues = [[0, C.white, C.gold], [.5, C.gold, C.amber], [2, C.gold, C.red], [4, C.silver, C.blue], [5, C.white, C.cyan], [6, C.silver, C.blue], [8, C.gold, C.amber], [10, C.gold, C.amber], [13, C.pink, C.violet], [14, C.magenta, C.blue], [15, C.pink, C.violet], [16, C.violet, C.cyan], [17.5, C.cyan, C.green], [19, C.green, C.lemon], [20.5, C.cyan, C.blue], [23, C.red, C.gold], [24, C.lemon, C.red], [25, C.pink, C.gold], [26, C.cyan, C.violet], [27, C.white, C.gold], [28, C.gold, C.red], [29, C.pink, C.magenta], [30, C.white, C.gold], [31, C.gold, C.amber]];
  cues.forEach(([a, c0, c1], j) => roofs.forEach(([x, z, h, w], i) => {
    if ((i + j) % 2 || (a > 20 && x === 300)) return; const t = M + a + (i % 4) * .06, N = 30;
    for (let k = 0; k < N; k++) { const u = k / (N - 1) * 2 - 1, an = u * .8 + (r() - .5) * .3, sp = 30 + r() * 30, d = i * 1.3; s.spark([x + u * w * .22 * Math.cos(d), h + 17, z + u * w * .22 * Math.sin(d)], t + r() * .08, [Math.sin(an) * sp * Math.cos(d), Math.cos(an) * sp, Math.sin(an) * sp * Math.sin(d)], .9, 1.2 + r() * .7, .55, .22 + r() * .12, .3, c0, 4, c1, 9.8); }
    s.flash.push({ p: [x, h + 18, z], t, v: [0, 0, 0], size: 16, c: c0.map(v => v * 1.8), life: .6 });
  }));
}

// 城市燈光秀的狀態：光波、外牆燈光量與每段主色
const WAVES = [[M, 1.5], [M + 4, .7], [M + 8, .9], [M + 13, 1], [M + 17.5, 1], [M + 23, 1.1], [M + 27, 1.2], [M + 31, 1.5]];
const TONES = [[0, C.amber, C.gold], [M, C.gold, C.white], [M + 4, C.silver, C.blue], [M + 8, C.gold, C.red], [M + 13, C.magenta, C.violet], [M + 17.5, C.cyan, C.green], [M + 23, C.red, C.lemon], [M + 27, C.pink, C.cyan], [M + 31, C.gold, C.red]];
export function cityAt(t, G) {
  const ss = (a, b) => { const u = Math.min(Math.max((t - a) / (b - a), 0), 1); return u * u * (3 - 2 * u); };
  let w = null; for (const e of WAVES) if (t >= e[0]) w = e;
  if (w) { const a = t - w[0]; G.uShow.value.set(a * 850, w[1] * Math.exp(-a * .42) * Math.min(a / .15, 1) * (1 - ss(w[0] + 3.2, w[0] + 4)), 0, 0); }
  else { const a = t % 1; G.uShow.value.set(a * 1500, t < 2 ? 0 : .5 * Math.exp(-a * 3.2) * Math.min(a / .08, 1), 0, 0); } // 倒數：每秒一圈
  G.uShow.value.z = .45 * ss(2, 4) + .55 * ss(M, M + .5) - .35 * ss(46, 50); G.uShow.value.w = t * 2;
  let i = 0; while (i < TONES.length - 1 && t >= TONES[i + 1][0]) i++;
  const p = TONES[Math.max(i - 1, 0)], c = TONES[i], k = i ? ss(c[0], c[0] + .5) : 1;
  for (let j = 0; j < 3; j++) { G.uShowA.value.setComponent(j, p[1][j] + (c[1][j] - p[1][j]) * k); G.uShowB.value.setComponent(j, p[2][j] + (c[2][j] - p[2][j]) * k); }
}

// 運鏡關鍵格：[秒, 相機位置, 注視點, 視角]
const K = [
  [0.0, [678, 190, 817], [0, 300, 0], 31],
  [2.2, [645, 204, 803], [0, 292, 0], 33],
  [4.6, [490, 262, 760], [0, 266, 0], 37],
  [7.6, [270, 285, 610], [0, 264, 0], 39],
  [10.4, [142, 262, 398], [0, 275, 0], 44],
  [12.0, [116, 236, 332], [0, 288, 0], 47],
  [14.2, [100, 208, 280], [0, 302, 0], 50],
  [16.4, [78, 186, 188], [0, 296, 0], 54],
  [18.4, [44, 172, 172], [0, 306, 0], 58],
  [20.2, [-62, 178, 188], [0, 314, 0], 56],
  [22.6, [-176, 190, 270], [0, 318, 0], 52],
  [25.0, [-250, 300, 200], [0, 352, 0], 46],
  [27.0, [-190, 432, 122], [0, 400, 0], 48],
  [29.0, [-190, 540, -20], [0, 402, 0], 50],
  [31.0, [-300, 500, -190], [0, 330, 0], 48],
  [33.4, [-330, 380, -330], [0, 300, 0], 46],
  [35.6, [-110, 272, -430], [0, 308, 0], 46],
  [38.4, [215, 246, -425], [0, 318, 0], 46],
  [41.0, [440, 254, -310], [0, 322, 0], 46],
  [43.6, [550, 268, -60], [0, 326, 0], 47],
  [46.5, [610, 288, 140], [0, 314, 0], 45],
  [50.0, [670, 312, 280], [0, 302, 0], 43],
];
function hermite(get, t) { // 非等距 Catmull-Rom，速度連續
  let i = 0; while (i < K.length - 2 && t > K[i + 1][0]) i++;
  const a = K[Math.max(i - 1, 0)], b = K[i], c = K[i + 1], d = K[Math.min(i + 2, K.length - 1)], h = c[0] - b[0], u = Math.min(Math.max((t - b[0]) / h, 0), 1);
  const P = [a, b, c, d].map(get), m1 = i ? (P[2] - P[0]) / (c[0] - a[0]) : 0, m2 = i < K.length - 2 ? (P[3] - P[1]) / (d[0] - b[0]) : 0, u2 = u * u, u3 = u2 * u;
  return (2 * u3 - 3 * u2 + 1) * P[1] + (u3 - 2 * u2 + u) * h * m1 + (-2 * u3 + 3 * u2) * P[2] + (u3 - u2) * h * m2;
}
export function cameraAt(t, cam, aspect, shake = 0) {
  t = Math.min(Math.max(t, 0), DURATION);
  const p = [0, 1, 2].map(j => hermite(k => k[1][j], t)), g = [0, 1, 2].map(j => hermite(k => k[2][j], t));
  const n = (f, s) => Math.sin(t * f + s) * .6 + Math.sin(t * f * 2.3 + s * 2) * .4;
  const a = .35;
  cam.position.set(p[0] + n(1.1, 0) * .8, p[1] + n(.9, 2) * .7, p[2] + n(1.0, 4) * .8);
  cam.up.set(Math.sin(t * .4) * .012, 1, 0);
  cam.lookAt(g[0] + n(1.7, 1) * a + n(9, 1) * shake * .22, g[1] + n(1.4, 3) * a + n(11, 5) * shake * .25, g[2]);
  // 橫式：歸零前後拉寬，讓塔尖到「2027」完整入鏡
  const ss = (a, b) => { const u = Math.min(Math.max((t - a) / (b - a), 0), 1); return u * u * (3 - 2 * u); }, wide = aspect > 1 ? 1 + .42 * ss(10, 12.4) * (1 - ss(15.2, 17.6)) : 1;
  cam.fov = fit(Math.atan(Math.tan(hermite(k => k[3], t) * Math.PI / 360) * wide) * 360 / Math.PI, aspect);
}
// 直式螢幕放寬垂直視角，讓塔身仍完整入鏡
export const fit = (f, aspect) => { const h = Math.tan(f * Math.PI / 360) * (aspect < 1 ? Math.pow(1 / aspect, .42) : 1); return Math.atan(h) * 360 / Math.PI; };

export function ledAt(t) {
  const d = M - t;
  if (t < 2) return { lines: ['臺', '北', '一', '〇'], amt: 0, sweep: -1 };
  if (d > 0) { const n = Math.ceil(d), f = n - d; return { lines: [String(n)], amt: 1 - .55 * f * f, sweep: 113 + f * 290, col: n <= 3 ? [1, .55, .40] : [1, .93, .84] }; }
  const a = -d;
  if (a > 5 && a < 27) return { lines: [''], amt: 0, sweep: -1, col: [1, .9, .8] };
  if (a < 23) return { lines: ['2', '0', '2', '7'], amt: Math.min(a * 2, 1) * (.72 + .28 * Math.cos(a * Math.PI * 4)) * Math.min((5 - a) * 2, 1), sweep: -1, col: [1, .84, .62] };
  if (a < 31) return { lines: ['2', '0', '2', '7'], amt: Math.min((a - 27) * 2, 1), sweep: -1, col: [1, .9, .75] };
  return { lines: ['新', '年', '快', '樂'], amt: Math.min((a - 31) * .8, 1.7), sweep: -1, col: [1, .84, .55] };
}
