// 各風格背景的代表元素：層疊剪影（紙雕風），全部用幾何圖形產生。
// 座標：x 左右、y 高度、z 深度（負值越遠）。每個建造函式回傳 { group, update? }。
import * as THREE from 'three';
import { mulberry32 } from '../audio/random.js';

const mat = (color, extra = {}) => new THREE.MeshBasicMaterial({ color, fog: false, side: THREE.DoubleSide, ...extra });

/** 由 [x, y] 點列圍成的平面剪影 */
function cut(points, color, z, extra) {
  const shape = new THREE.Shape(points.map(([x, y]) => new THREE.Vector2(x, y)));
  const m = new THREE.Mesh(new THREE.ShapeGeometry(shape), mat(color, extra));
  m.position.z = z;
  return m;
}
const rect = (x, y, w, h, color, z, extra) => cut([[x - w / 2, y], [x + w / 2, y], [x + w / 2, y + h], [x - w / 2, y + h]], color, z, extra);
const tri = (x, y, w, h, color, z) => cut([[x - w / 2, y], [x + w / 2, y], [x, y + h]], color, z);

function disc(x, y, r, color, z, halo = 0.14) {
  const g = new THREE.Group();
  const a = new THREE.Mesh(new THREE.CircleGeometry(r, 48), mat(color));
  const b = new THREE.Mesh(new THREE.CircleGeometry(r * 1.6, 48), mat(color, { transparent: true, opacity: halo, depthWrite: false }));
  a.position.set(x, y, z);
  b.position.set(x, y, z - 0.3);
  g.add(a, b);
  return g;
}

/** 起伏山稜：fn(x) 給高度 */
function ridge(fn, color, z, from = -70, to = 70, step = 1) {
  const pts = [[from, -1]];
  for (let x = from; x <= to; x += step) pts.push([x, fn(x)]);
  pts.push([to, -1]);
  return cut(pts, color, z);
}
const hills = (base, amp, seed) => (x) => base + amp * (Math.sin(x * 0.11 + seed) * 0.6 + Math.sin(x * 0.27 + seed * 3) * 0.3 + Math.sin(x * 0.61 + seed * 7) * 0.1);

function dots(list, color, size, z) {
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(list.flatMap(([x, y]) => [x, y, z]), 3));
  const p = new THREE.Points(geo, new THREE.PointsMaterial({ color, size, fog: false, transparent: true, depthWrite: false }));
  p.frustumCulled = false;
  return p;
}

/** 中式／日式塔：一層一層的翹簷 */
function pagoda(x, floors, body, roof, light, z) {
  const g = new THREE.Group();
  let y = 0;
  for (let i = 0; i < floors; i++) {
    const w = 4.2 - i * 0.5;
    g.add(rect(x, y, w * 0.62, 1.7, body, z), rect(x - w * 0.14, y + 0.5, 0.35, 0.6, light, z + 0.05), rect(x + w * 0.14, y + 0.5, 0.35, 0.6, light, z + 0.05));
    g.add(cut([[x - w * 0.72, y + 2.0], [x - w * 0.55, y + 1.65], [x + w * 0.55, y + 1.65], [x + w * 0.72, y + 2.0], [x + w * 0.3, y + 2.35], [x - w * 0.3, y + 2.35]], roof, z + 0.1));
    y += 2.15;
  }
  g.add(rect(x, y, 0.14, 2, roof, z), tri(x, y, 1.1, 0.7, roof, z));
  return g;
}

/** 和風霞雲：直式版面中墊在建築下方 */
function kasumi(w) {
  const g = new THREE.Group();
  for (const [x, y, len, h] of [[0, -0.5, w * 1.5, 0.9], [-w * 0.35, -1.5, w, 0.7], [w * 0.4, -2.3, w * 0.8, 0.55]]) {
    const pts = [];
    for (let i = 0; i <= 12; i++) { const a = -Math.PI / 2 + (i / 12) * Math.PI; pts.push([x + len / 2 + Math.cos(a) * h / 2, y + Math.sin(a) * h / 2]); }
    for (let i = 0; i <= 12; i++) { const a = Math.PI / 2 + (i / 12) * Math.PI; pts.push([x - len / 2 + Math.cos(a) * h / 2, y + Math.sin(a) * h / 2]); }
    g.add(cut(pts, 0x8a4a62, 0.3, { transparent: true, opacity: 0.85 }));
  }
  return g;
}

const ray = new THREE.Vector3();
const eye = new THREE.Vector3();
const up = new THREE.Vector3(0, 1, 0);
/** 螢幕座標投影到深度 z 的平面（遠景群組的座標系） */
function unproject({ camera, yaw }, nx, ny, z) {
  ray.set(nx, ny, 0.5).unproject(camera).sub(camera.position).applyAxisAngle(up, -yaw);
  eye.copy(camera.position).applyAxisAngle(up, -yaw);
  const k = (z - eye.z) / ray.z;
  return [eye.x + ray.x * k, eye.y + ray.y * k];
}
/** 把物件底部中央釘在螢幕位置 (nx, ny)，高度佔 h 個螢幕單位 */
export function pin(view, object, nx, ny, h, designHeight, z, scale) {
  const [x, y] = unproject(view, nx, ny, z);
  object.position.set(x, y, z);
  object.scale.setScalar(scale ?? (unproject(view, nx, ny + h, z)[1] - y) / designHeight);
}

/** 讓站在地面的物件水平移到螢幕位置 nx，並放大（底部仍在原高度 y） */
function stand(view, object, nx, y, z, scale = 1, scaleY = scale) {
  const [x] = unproject(view, nx, 0, z);
  object.position.set(x, y, z);
  object.scale.set(scale, scaleY, 1);
}
/** 橫式畫面：回到原本的位置與大小 */
function home(object, x, y, z) { object.position.set(x, y, z); object.scale.setScalar(1); }

function japan() {
  const g = new THREE.Group();
  const sun = disc(0, 0, 4.6, 0xa82c26, 0, 0.22); // 紅日
  g.add(sun);
  // 富士山：凹弧山坡、平頂、鋸齒積雪線
  const profile = (x) => { const k = Math.max(0, 1 - Math.abs(x) / 34); return Math.min(27, 33 * k ** 1.55); };
  const fx = 7;
  g.add(ridge((x) => profile(x - fx), 0x25223f, -66, fx - 34, fx + 34, 0.5));
  const top = [];
  const bottom = [];
  for (let x = -10; x <= 10; x += 0.5) if (profile(x) > 17) top.push([fx + x, profile(x)]);
  for (let i = top.length - 1; i >= 0; i -= 3) bottom.push([top[i][0], 17.8 + [1.9, 0, 1.1, -0.5][(i / 3 | 0) % 4]]);
  g.add(cut([...top, ...bottom], 0xb6aecb, -65.8));
  g.add(ridge(hills(4.2, 2.4, 1), 0x1b1730, -52), ridge(hills(2.2, 1.1, 4), 0x130f22, -40));
  // 五重塔與鳥居各自成組（原點在底部中央），直式畫面可以單獨搬動
  const tower = new THREE.Group().add(pagoda(0, 5, 0x5a1a1c, 0x14080e, 0xd99040, 0));
  const red = 0x9a241b;
  const gate = new THREE.Group().add(
    rect(-2.8, 0, 0.6, 6.4, red, 0), rect(2.8, 0, 0.6, 6.4, red, 0), rect(0, 4.9, 7, 0.45, red, 0), rect(0, 4.9, 0.4, 1.6, red, 0),
    cut([[-4.4, 6.3], [4.4, 6.3], [5.2, 7.2], [-5.2, 7.2]], red, 0.1), cut([[-5, 7.2], [5, 7.2], [5.5, 7.6], [-5.5, 7.6]], 0x1c0806, 0.2));
  const clouds = [kasumi(7.5), kasumi(7.5)];
  tower.add(clouds[0]);
  gate.add(clouds[1]);
  g.add(tower, gate);
  // 山腳的櫻花林
  const rnd = mulberry32(7);
  const blossoms = [];
  for (let i = 0; i < 1400; i++) { const cx = (Math.floor(rnd() * 18) - 9) * 4.4; blossoms.push([cx + (rnd() - 0.5) * 4, 2.3 + rnd() * rnd() * 2.2 + Math.sin(cx) * 0.6]); }
  g.add(dots(blossoms, 0x8c3f62, 0.42, -39));
  const layout = (t, view) => {
    for (const cloud of clouds) cloud.visible = view.portrait;
    if (view.portrait) {
      // 螢幕座標（-1~1）：樹冠上方的左右兩角
      pin(view, tower, -0.66, 0.46, 0.4, 12.75, -36);
      pin(view, gate, 0.56, 0.5, 0.2, 7.6, -30);
      pin(view, sun, 0.62, 0.84, 0.001, 0, -72, 0.55);
    } else {
      tower.position.set(-15, 0, -36);
      gate.position.set(16, 0, -30);
      sun.position.set(-19, 25, -72);
      for (const part of [tower, gate, sun]) part.scale.setScalar(1);
    }
  };
  return { group: g, update: layout, sun };
}

function china() {
  const g = new THREE.Group();
  const sun = disc(0, 0, 4.2, 0xb8b294, 0, 0.16);
  g.add(sun);
  // 水墨山峰：陡峭的圓頂石峰，越遠越淡
  const peaks = (list) => (x) => list.reduce((h, [c, w, p]) => Math.max(h, p * Math.exp(-(((x - c) / w) ** 4))), 1.5);
  g.add(ridge(peaks([[-34, 7, 22], [-20, 4, 15], [27, 5, 25], [39, 8, 17], [4, 5, 12]]), 0x2b3b42, -68, -70, 70, 0.6));
  g.add(ridge(peaks([[-26, 5, 15], [-44, 6, 19], [18, 4, 13], [34, 5, 11]]), 0x1c2a30, -54, -70, 70, 0.6));
  g.add(ridge(peaks([[-21, 3.5, 7], [-29, 6, 4.5], [16, 6, 4], [30, 5, 7]]), 0x101a1e, -40, -70, 70, 0.6));
  // 山頂涼亭
  const house = new THREE.Group();
  house.add(rect(-15.5, 6.6, 0.25, 1.8, 0x4a1c16, -39), rect(-12.5, 6.6, 0.25, 1.8, 0x4a1c16, -39), rect(-14, 7, 0.9, 1, 0xd59a48, -39.1));
  house.add(cut([[-17.4, 8.9], [-16.2, 8.3], [-11.8, 8.3], [-10.6, 8.9], [-13, 9.5], [-14, 10.8], [-15, 9.5]], 0x0a0f12, -38.9));
  house.position.set(14, -6.6, 39); // 底部中央移到群組原點
  const tower = new THREE.Group().add(pagoda(0, 4, 0x3a1612, 0x080c0e, 0xc8883c, 0));
  // 直式專用：涼亭與寶塔各自立在一座石峰上
  const crag = (w) => cut([[-w, -16], [-w * 0.9, -5], [-w * 0.6, -1.2], [-w * 0.45, 0], [w * 0.45, 0], [w * 0.65, -1.6], [w * 0.95, -6], [w, -16]], 0x141f24, -0.2);
  const rocks = [crag(4.4), crag(4.2)];
  const perch = new THREE.Group().add(house, rocks[0]);
  tower.add(rocks[1]);
  g.add(perch, tower);
  // 飛鶴
  const birds = new THREE.Group();
  for (const [x, y, s] of [[-8, 19, 1.2], [-4.6, 20.6, 0.95], [-11, 21.4, 0.8], [-6.8, 22.8, 0.65]]) {
    const bird = cut([[-1.6, 0.6], [-0.5, 0.15], [0, 0.35], [0.9, 0.2], [0.35, 0], [1.6, 0.7], [0.3, -0.35], [-0.3, -0.25]], 0x8f9ca2, 0);
    bird.scale.setScalar(s);
    bird.position.set(x, y, -58);
    birds.add(bird);
  }
  g.add(birds);
  return { group: g, sun, update: (t, view) => {
    for (const rock of rocks) rock.visible = view.portrait;
    if (view.portrait) {
      pin(view, perch, -0.62, 0.5, 0.24, 4.4, -39);
      pin(view, tower, 0.64, 0.42, 0.36, 10.6, -44);
      pin(view, sun, 0.2, 0.76, 0, 1, -74, 0.8);
    } else { home(perch, -21, 6.6, -39); home(tower, 20, 0, -44); home(sun, 15, 24, -74); }
    birds.position.set(Math.sin(t * 0.12) * 3 + (view.portrait ? 4 : 0), Math.sin(t * 0.4) * 0.4 + (view.portrait ? 6 : 0), 0); birds.children.forEach((b, i) => { b.scale.y = b.scale.x * (0.6 + 0.4 * Math.sin(t * 3 + i)); }); } };
}

function taiwan() {
  const g = new THREE.Group();
  const sun = disc(0, 0, 2.8, 0x9ea4a8, 0);
  g.add(sun);
  // 阿里山：層層山巒
  g.add(ridge(hills(11, 4, 2), 0x1a2a40, -68), ridge(hills(6.5, 3, 5), 0x122033, -56));
  // 台北 101：八節斗形樓身加塔尖
  const x = 0;
  const site = 11; // 橫式時大樓所在位置
  const lights = [];
  const towerLights = [];
  const tower = new THREE.Group();
  g.add(tower);
  tower.add(cut([[x - 2.6, 0], [x + 2.6, 0], [x + 1.9, 6], [x - 1.9, 6]], 0x123a44, 0));
  for (let i = 0; i < 8; i++) {
    const y = 6 + i * 2.2;
    tower.add(cut([[x - 1.55, y], [x + 1.55, y], [x + 2.05, y + 2.15], [x - 2.05, y + 2.15]], 0x17505a, 0), rect(x, y + 2.0, 4.2, 0.18, 0x6fc4b8, 0.1));
    for (let k = -1.2; k <= 1.2; k += 0.6) towerLights.push([x + k, y + 1]);
  }
  tower.add(rect(x, 23.6, 1.8, 1.4, 0x17505a, 0), rect(x, 25, 0.7, 1.6, 0x17505a, 0), rect(x, 26.6, 0.14, 3, 0x8fd8cc, 0), dots(towerLights, 0xffc86a, 0.24, 0.2));
  // 市區樓房與燈火
  const rnd = mulberry32(101);
  for (let i = 0; i < 46; i++) {
    const bx = -42 + i * 1.85 + rnd();
    if (Math.abs(bx - site) < 3.4) continue;
    const h = 1.6 + rnd() * 4.8;
    g.add(rect(bx, 0, 1.4 + rnd(), h, 0x0b121c, -42));
    for (let k = 0; k < 7; k++) lights.push([bx + (rnd() - 0.5) * 1.1, 0.4 + rnd() * (h - 0.6)]);
  }
  g.add(dots(lights, 0xffc86a, 0.24, -41.8));
  // 平溪天燈
  const lanterns = new THREE.Group();
  for (let i = 0; i < 16; i++) {
    const l = cut([[-0.45, 0], [0.45, 0], [0.65, 0.75], [0.4, 1.25], [-0.4, 1.25], [-0.65, 0.75]], 0xd9772e, 0);
    l.userData = { x: -34 + rnd() * 50, y: rnd() * 26, s: 0.6 + rnd() * 0.8, v: 0.5 + rnd() * 0.5 };
    l.scale.setScalar(l.userData.s);
    lanterns.add(l);
  }
  lanterns.position.z = -38;
  g.add(lanterns);
  return { group: g, sun, update: (t, view) => {
    if (view.portrait) { stand(view, tower, 0.66, 0, -46, 0.88, 0.86); pin(view, sun, -0.05, 0.8, 0, 1, -74, 0.9); } else { home(tower, site, 0, -46); home(sun, -22, 26, -74); }
    const spread = view.portrait ? 0.4 : 1; // 直式時天燈集中在畫面內
    lanterns.children.forEach((l, i) => l.position.set(l.userData.x * spread + Math.sin(t * 0.3 + i) * 0.8, 7 + ((l.userData.y + t * l.userData.v) % 26), 0));
  } };
}

function castle() {
  const g = new THREE.Group();
  const sun = disc(0, 0, 5, 0xb9b6a0, 0, 0.18);
  g.add(sun);
  g.add(ridge(hills(9, 3.5, 3), 0x231c45, -66));
  // 城堡坐落在右側山丘（自成一組，中心在 x = 17）
  const keep = new THREE.Group();
  const inner = new THREE.Group();
  inner.position.set(-17, 0, 52);
  keep.add(inner);
  g.add(keep);
  inner.add(ridge((x) => 2 + 8 * Math.exp(-(((x - 17) / 13) ** 2)), 0x17122e, -52));
  const wall = 0x3b3163;
  const roof = 0x6b2f6e;
  const windows = [];
  inner.add(rect(17, 8, 12, 6, wall, -51.5));
  for (let x = 11.4; x <= 22.8; x += 1.4) inner.add(rect(x, 14, 0.8, 0.8, wall, -51.5));
  for (const [x, w, h] of [[10.6, 2.6, 11], [23.4, 2.6, 10], [14.4, 2.2, 13], [19.8, 2.4, 14.5], [17, 3, 17]]) {
    inner.add(rect(x, 8, w, h, wall, -51), tri(x, 8 + h, w * 1.35, w * 1.8, roof, -50.9), rect(x, 8 + h + w * 1.6, 0.1, 1.4, 0xbba0d8, -50.8), cut([[x, 8 + h + w * 1.6 + 1.4], [x + 1.2, 8 + h + w * 1.6 + 1.05], [x, 8 + h + w * 1.6 + 0.7]], 0xb04060, -50.8));
    for (let y = 9.6; y < 8 + h - 0.8; y += 2.6) windows.push([x, y]);
  }
  inner.add(cut([[15.8, 8], [18.2, 8], [18.2, 10.4], [17, 11.4], [15.8, 10.4]], 0xd89a50, -50.7));
  for (const [x, y] of windows) inner.add(rect(x, y, 0.45, 0.9, 0xe8b060, -50.6));
  g.add(ridge(hills(2, 1.2, 9), 0x0e0b1f, -38));
  const rnd = mulberry32(5);
  for (let i = 0; i < 34; i++) { const x = -44 + rnd() * 52; const h = 2 + rnd() * 3; g.add(tri(x, 1.2, h * 0.5, h, 0x0a0818, -37)); }
  return { group: g, sun, update: (time, view) => {
    if (view.portrait) { stand(view, keep, 0.44, 0, -52, 0.84, 0.85); pin(view, sun, -0.55, 0.72, 0, 1, -74, 0.85); } else { home(keep, 17, 0, -52); home(sun, -12, 24, -74); }
  } };
}

function island() {
  const g = new THREE.Group();
  // 夕陽與海面
  const sun = disc(0, 0, 6, 0xd8702c, 0, 0.25);
  g.add(sun);
  g.add(rect(0, -0.5, 160, 8, 0x0d3550, -60), rect(0, 7.45, 160, 0.12, 0x4f8ca0, -59.8));
  const glints = new THREE.Group();
  const rnd = mulberry32(31);
  for (let i = 0; i < 70; i++) {
    const k = rnd();
    const y = 0.8 + k * 6.4;
    const near = i < 40; // 太陽倒影
    const w = near ? (1 - k) * 4 + 0.8 : 0.8 + rnd() * 1.6;
    const s = rect(near ? 17 + (rnd() - 0.5) * (2 + (1 - k) * 4) : (rnd() - 0.5) * 80, y, w, 0.14, near ? 0xd8904a : 0x3f7a92, -59, { transparent: true, opacity: 0.8 });
    glints.add(s);
  }
  g.add(glints);
  // 帆船
  const boat = new THREE.Group().add(cut([[-2.5, 1], [2.5, 1], [1.5, 0], [-1.5, 0]], 0x08131c, 0), tri(0.3, 1.3, 3.2, 4.6, 0xd8d0c4, 0), rect(0.1, 1, 0.14, 5.4, 0x08131c, 0.1));
  g.add(boat);
  // 棕櫚樹
  const palm = (x, h, lean, z) => {
    const p = new THREE.Group();
    const trunk = [];
    for (let i = 0; i <= 10; i++) { const k = i / 10; trunk.push([x + lean * k * k - 0.45 * (1 - k * 0.5), h * k]); }
    for (let i = 10; i >= 0; i--) { const k = i / 10; trunk.push([x + lean * k * k + 0.45 * (1 - k * 0.5), h * k]); }
    p.add(cut(trunk, 0x0a0f10, z));
    for (const a of [-2.75, -2.2, -1.57, -0.9, -0.35, 0.15, 3.3]) {
      const up = [];
      const down = [];
      for (let i = 0; i <= 8; i++) {
        const k = i / 8;
        const px = x + lean + Math.cos(a) * 5.4 * k;
        const py = h - Math.sin(a) * 3.2 * k - 2.6 * k * k;
        const w = Math.sin(k * Math.PI) * 0.8 + 0.05;
        up.push([px, py + w * 0.4]);
        down.unshift([px, py - w * (i % 2 ? 1 : 0.45)]);
      }
      p.add(cut([...up, ...down], 0x0b2018, z + 0.1));
    }
    return p;
  };
  const palms = [palm(0, 13, 3.4, 0), palm(0, 9, -1.5, 0), palm(0, 11, -3.6, 0)];
  g.add(...palms);
  g.add(ridge((x) => 0.6 + 1.8 * Math.exp(-(((x + 18) / 9) ** 2)) + 1.6 * Math.exp(-(((x - 20) / 10) ** 2)), 0x1d150f, -30));
  return { group: g, sun, update: (t, view) => {
    if (view.portrait) {
      pin(view, sun, 0.04, 0.62, 0, 1, -76, 0.85);
      stand(view, palms[0], -1.02, 0, -32, 0.95, 1.3);
      stand(view, palms[1], -0.62, 0, -31, 0.8, 0.8);
      stand(view, palms[2], 1.04, 0, -33, 0.95, 1.6);
      stand(view, boat, 0.55, 2.2, -58, 1);
      glints.position.x = -14;
    } else {
      home(sun, 19, 11, -76); home(palms[0], -15, 0, -32); home(palms[1], -20, 0, -31); home(palms[2], 19, 0, -33); home(boat, -19.5, 6.6, -58);
      glints.position.x = 0;
    }
    glints.children.forEach((s, i) => { s.material.opacity = 0.35 + 0.5 * Math.abs(Math.sin(t * 1.4 + i * 2.1)); s.scale.x = 1 + 0.15 * Math.sin(t * 0.9 + i); });
  } };
}

function desert() {
  const g = new THREE.Group();
  const sun = disc(0, 0, 3.4, 0xb8aa80, 0);
  g.add(sun);
  const pyramids = [];
  // 金字塔：亮面與暗面
  for (const [site, h, w, z] of [[20, 18, 31, -66], [-19, 12, 20, -62], [33, 8, 15, -58]]) {
    const x = 0;
    const p = new THREE.Group();
    p.userData = { site, z };
    pyramids.push(p);
    g.add(p);
    p.add(cut([[x - w / 2, 0], [x, h], [x + w * 0.14, 0]], 0x5a3c26, 0), cut([[x, h], [x + w / 2, 0], [x + w * 0.14, 0]], 0x2c1b14, 0.05));
  }
  g.add(ridge(hills(3.6, 1.7, 2), 0x3a2416, -46), ridge(hills(1.8, 1.2, 6), 0x24150e, -36));
  // 駱駝商隊
  const camels = new THREE.Group();
  const camel = [[0, 0], [0.25, 0], [0.35, 1], [0.9, 1.05], [1.0, 0], [1.25, 0], [1.3, 1.1], [1.75, 1.3], [2.0, 2.3], [2.55, 2.35], [2.6, 2.0], [2.15, 1.95], [1.95, 0.95], [1.9, 0], [1.65, 0], [1.55, 0.8], [1.3, 0.75]];
  const body = [[0.2, 0.9], [0.3, 1.8], [0.75, 2.45], [1.15, 1.85], [1.6, 2.35], [2.0, 1.7], [1.9, 1.0], [1.2, 0.8]];
  for (let i = 0; i < 4; i++) {
    const c = new THREE.Group().add(cut(camel, 0x0e0806, 0), cut(body, 0x0e0806, 0.01));
    c.position.set(-22 + i * 3.6, 0, 0);
    camels.add(c);
  }
  g.add(camels);
  return { group: g, sun, update: (t, view) => {
    if (view.portrait) {
      stand(view, pyramids[0], 0.42, 0, -66, 1, 1.6);
      stand(view, pyramids[1], -0.66, 0, -62, 1.05, 1.85);
      pyramids[2].visible = false;
      pin(view, sun, -0.3, 0.8, 0, 1, -76, 0.9);
      camels.position.set(((t * 0.35) % 12) + 9, 2.4, -44.5);
    } else {
      for (const p of pyramids) { home(p, p.userData.site, 0, p.userData.z); p.visible = true; }
      home(sun, -16, 23, -76);
      camels.position.set(((t * 0.35) % 16) - 4, 3.6, -40);
    } camels.children.forEach((c, i) => { c.position.y = Math.abs(Math.sin(t * 2 + i)) * 0.12; }); } };
}

function city() {
  const g = new THREE.Group();
  const sun = disc(0, 0, 3.2, 0x7a5cc0, 0, 0.2);
  const blocks = new THREE.Group();
  g.add(sun, blocks);
  const rnd = mulberry32(2077);
  const windows = [[], []];
  const neon = [0x18a8c0, 0xb02890, 0x5050d0];
  for (const [z, shade, maxH, count] of [[-66, 0x1a1844, 24, 34], [-52, 0x0f1030, 17, 30], [-40, 0x080a1c, 9, 34]]) {
    for (let i = 0; i < count; i++) {
      const x = -52 + (i / count) * 104 + rnd() * 2;
      const w = 1.8 + rnd() * 2.4;
      const h = 3 + rnd() ** 2 * maxH;
      blocks.add(rect(x, 0, w, h, shade, z));
      if (rnd() < 0.35) blocks.add(rect(x, h, w, 0.16, neon[Math.floor(rnd() * 3)], z + 0.05));
      if (rnd() < 0.18) blocks.add(rect(x, h, 0.14, 2.5, neon[Math.floor(rnd() * 3)], z + 0.05));
      for (let k = 0; k < h * 1.6; k++) windows[rnd() < 0.7 ? 0 : 1].push([x + (rnd() - 0.5) * w * 0.8, 0.3 + rnd() * (h - 0.6), z + 0.1]);
    }
  }
  const lit = windows.map((list, i) => {
    const geo = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(list.flat(), 3));
    const p = new THREE.Points(geo, new THREE.PointsMaterial({ color: i ? 0x40d8e8 : 0xd8a860, size: 0.24, fog: false, transparent: true }));
    p.frustumCulled = false;
    blocks.add(p);
    return p;
  });
  // 飛行車燈
  const cars = new THREE.Group();
  for (let i = 0; i < 9; i++) { const c = rect(0, 0, 1.1, 0.14, i % 2 ? 0xe05080 : 0x60e0f0, 0); c.userData = { y: 8 + rnd() * 17, v: (2 + rnd() * 4) * (i % 2 ? 1 : -1), p: rnd() * 80 }; cars.add(c); }
  cars.position.z = -46;
  g.add(cars);
  return { group: g, sun, update: (t, view) => {
    blocks.scale.y = view.portrait ? 1.35 : 1; // 直式時高樓拉高，從樹冠上方露出天際線
    if (view.portrait) pin(view, sun, 0.58, 0.8, 0, 1, -76, 0.9); else home(sun, 18, 26, -76);
    lit[1].material.opacity = 0.6 + 0.4 * Math.sin(t * 2.3); cars.children.forEach((c) => c.position.set(((((c.userData.p + t * c.userData.v) % 80) + 80) % 80) - 40, c.userData.y, 0)); } };
}

export const LANDMARKS = { fuji: japan, china, taiwan, castle, island, desert, city };
