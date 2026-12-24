// 背景場景：全部用幾何圖形與著色器產生，不使用圖片。
import * as THREE from 'three';
import { mulberry32 } from '../audio/random.js';
import { LANDMARKS, pin } from './landmarks.js';

export const BACKDROPS = [
  { id: 'stars', name: '星夜' },
  { id: 'moon', name: '明月', top: 0x010208, low: 0x0b1430, ground: 0x070912, ray: 0xb8c8ff },
  { id: 'fuji', name: '日本和風', top: 0x0a0820, low: 0x7a3448, ground: 0x0c070d, ray: 0xff9a86 },
  { id: 'china', name: '中國古風', top: 0x04090c, low: 0x3a5054, ground: 0x070b0c, ray: 0xe0e4c0 },
  { id: 'taiwan', name: '台灣風情', top: 0x030814, low: 0x2a4468, ground: 0x06090f, ray: 0xa8c8ff },
  { id: 'castle', name: '歐洲童話', top: 0x07041a, low: 0x3c2868, ground: 0x0a0716, ray: 0xd8b8ff },
  { id: 'island', name: '熱帶海島', top: 0x0b0a28, low: 0x9a4a30, ground: 0x3a2808, ray: 0xffa860 },
  { id: 'desert', name: '沙漠星夜', top: 0x04051a, low: 0x5a3420, ground: 0x4a2804, ray: 0xffd090 },
  { id: 'city', name: '未來城市', top: 0x030210, low: 0x2a1450, ground: 0x07060f, ray: 0xa880ff },
  { id: 'forest', name: '螢火森林', top: 0x000302, low: 0x082018, ground: 0x040a07, ray: 0xa0ffc0 },
  { id: 'torii', name: '鳥居庭園', top: 0x05020a, low: 0x240c1e, ground: 0x0b060a },
  { id: 'aurora', name: '極光', top: 0x000207, low: 0x061022, ground: 0x090e18, aurora: 1 },
];

// 各背景的光源位置（遠景群組座標），供體積光使用
const SUNS = { moon: [-9, 15, -45], torii: [14, 17, -50] };
const UP = new THREE.Vector3(0, 1, 0);

const basic = (color, extra = {}) => new THREE.MeshBasicMaterial({ color, fog: false, ...extra });
const mesh = (geo, mat, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); return m; };

/** 遠景圓盤：月亮與柔和光暈 */
function moon(x, y, z, r) {
  const g = new THREE.Group();
  g.add(mesh(new THREE.CircleGeometry(r, 48), basic(0xa8ac96), x, y, z));
  g.add(mesh(new THREE.CircleGeometry(r * 1.5, 48), basic(0x8894c0, { transparent: true, opacity: 0.13, depthWrite: false }), x, y, z - 0.2));
  return g;
}

function mountain(x, z, radius, height, color, snow) {
  const g = new THREE.Group();
  g.add(mesh(new THREE.ConeGeometry(radius, height, 64, 1, true), basic(color), x, height / 2, z));
  if (snow) {
    const cap = 0.3;
    g.add(mesh(new THREE.ConeGeometry(radius * cap * 1.02, height * cap, 64, 1, true), basic(snow), x, height * (1 - cap / 2) + 0.05, z));
  }
  return g;
}

function forest(rnd) {
  const g = new THREE.Group();
  const cone = new THREE.ConeGeometry(1, 1, 7);
  for (let i = 0; i < 90; i++) {
    const x = (rnd() - 0.5) * 80;
    const z = -14 - rnd() * 30;
    const h = 3 + rnd() * 6;
    if (Math.abs(x) < 5 && z > -22) continue;
    const m = mesh(cone, basic(new THREE.Color(0x04140e).lerp(new THREE.Color(0x0e3527), rnd() * 0.6)), x, h / 2, z);
    m.scale.set(0.8 + rnd() * 0.9, h, 0.8 + rnd() * 0.9);
    g.add(m);
  }
  return g;
}

function torii(x, z) {
  const g = new THREE.Group();
  const red = new THREE.MeshBasicMaterial({ color: 0x8e1f18, fog: false });
  const post = new THREE.CylinderGeometry(0.28, 0.34, 6.4, 12);
  g.add(mesh(post, red, -2.6, 3.2, 0), mesh(post, red, 2.6, 3.2, 0));
  g.add(mesh(new THREE.BoxGeometry(7.8, 0.45, 0.7), red, 0, 6.55, 0));
  g.add(mesh(new THREE.BoxGeometry(8.2, 0.22, 0.85), basic(0x200808), 0, 6.9, 0));
  g.add(mesh(new THREE.BoxGeometry(6.2, 0.3, 0.4), red, 0, 5.35, 0));
  g.scale.setScalar(1.35);
  g.position.set(x, 0, z);
  return g;
}

function lantern(x, z) {
  const g = new THREE.Group();
  const stone = basic(0x2a2530);
  g.add(mesh(new THREE.CylinderGeometry(0.16, 0.24, 1.1, 8), stone, 0, 0.55, 0));
  g.add(mesh(new THREE.BoxGeometry(0.55, 0.45, 0.55), basic(0xffb45c), 0, 1.33, 0));
  g.add(mesh(new THREE.ConeGeometry(0.62, 0.4, 4), stone, 0, 1.76, 0));
  g.position.set(x, 0, z);
  return g;
}

export function createBackdrop() {
  const rnd = mulberry32(23);
  const uniforms = { uTop: { value: new THREE.Color() }, uLow: { value: new THREE.Color() }, uAurora: { value: 0 }, uTime: { value: 0 } };
  const sky = new THREE.Mesh(new THREE.SphereGeometry(150, 48, 32), new THREE.ShaderMaterial({
    uniforms, side: THREE.BackSide, depthWrite: false,
    vertexShader: `varying vec3 vDir; void main() { vDir = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
    fragmentShader: `
      uniform vec3 uTop; uniform vec3 uLow; uniform float uAurora; uniform float uTime; varying vec3 vDir;
      void main() {
        vec3 d = normalize(vDir);
        vec3 c = mix(uLow, uTop, smoothstep(0.0, 0.35, d.y));
        float a = atan(d.x, -d.z);
        for (int i = 0; i < 3; i++) {
          float f = float(i);
          float y = 0.1 + f * 0.07 + 0.035 * sin(a * (3.0 + f) + uTime * 0.25 + f * 2.0);
          float band = smoothstep(0.0, 0.015, d.y - y) * exp(-(d.y - y) * 16.0);
          float rays = 0.6 + 0.4 * sin(a * 45.0 + sin(a * 9.0 + uTime * 0.4) * 3.0);
          c += uAurora * 0.38 * band * rays * mix(vec3(0.05, 0.55, 0.3), vec3(0.3, 0.15, 0.55), f / 2.0);
        }
        gl_FragColor = vec4(c, 1.0);
      }`,
  }));
  sky.renderOrder = -1;

  const moons = { moon: moon(0, 0, 0, 2.4), torii: moon(0, 0, 0, 2.2) };
  const scenery = {
    moon: new THREE.Group().add(moons.moon, mountain(-22, -60, 20, 9, 0x070b18), mountain(18, -62, 24, 11, 0x0a1022)),
    forest: forest(rnd),
    torii: new THREE.Group().add(torii(0, -13), lantern(-4.6, -6), lantern(4.6, -6), lantern(-6.5, -13), lantern(6.5, -13), moons.torii),
    aurora: new THREE.Group().add(mountain(-24, -62, 22, 10, 0x0b1424, 0x52708c), mountain(20, -66, 28, 13, 0x0d1728, 0x5c7c98)),
  };

  const animated = {};
  // 直式畫面把月亮移到樹冠上方
  for (const [id, nx, ny] of [['moon', -0.5, 0.78], ['torii', 0.5, 0.78]]) {
    const m = moons[id];
    animated[id] = (time, view) => { if (view.portrait) pin(view, m, nx, ny, 0, 1, SUNS[id][2], 1); else m.position.set(...SUNS[id]); };
    animated[id].sun = () => m.position.toArray();
  }
  for (const [id, build] of Object.entries(LANDMARKS)) {
    const { group, update, sun } = build();
    scenery[id] = group;
    animated[id] = update;
    if (update && sun) update.sun = () => sun.position.toArray();
  }

  // 直式畫面把山與樹拉高、收窄，才能從樹冠後面露出來
  const reshape = (id, sx, sy, part) => {
    const before = animated[id];
    animated[id] = (time, view) => { before?.(time, view); part.scale.set(view.portrait ? sx : 1, view.portrait ? sy : 1, 1); };
    if (before?.sun) animated[id].sun = before.sun;
  };
  for (const [id, sx, sy] of [['moon', 0.5, 2], ['aurora', 0.5, 1.9], ['forest', 0.8, 2.3]]) {
    const range = new THREE.Group().add(...scenery[id].children.filter((c) => c !== moons[id]));
    scenery[id].add(range);
    reshape(id, sx, sy, range);
  }

  // 螢火蟲
  const flies = 140;
  const home = new Float32Array(flies * 3);
  for (let i = 0; i < flies; i++) home.set([(rnd() - 0.5) * 24, 0.3 + rnd() * 5, -12 + rnd() * 16], i * 3);
  const flyGeo = new THREE.BufferGeometry();
  flyGeo.setAttribute('position', new THREE.BufferAttribute(home.slice(), 3));
  const fireflies = new THREE.Points(flyGeo, new THREE.PointsMaterial({ color: 0xd8ff6a, size: 0.07, fog: false }));
  fireflies.frustumCulled = false;
  scenery.forest.add(fireflies);

  const far = new THREE.Group(); // 跟著鏡頭方位轉動，遠景永遠在樹的後方
  far.add(...Object.values(scenery));
  const group = new THREE.Group().add(sky, far);
  let current = BACKDROPS[0];

  return {
    group,
    set(id) {
      current = BACKDROPS.find((b) => b.id === id) ?? BACKDROPS[0];
      for (const [name, part] of Object.entries(scenery)) part.visible = name === current.id;
      sky.visible = current.id !== 'stars';
      if (sky.visible) {
        uniforms.uTop.value.setHex(current.top);
        uniforms.uLow.value.setHex(current.low);
        uniforms.uAurora.value = current.aurora ?? 0;
      }
      return current;
    },
    /** 光源的世界座標 */
    sun(out, yaw) { return out.fromArray(animated[current.id]?.sun?.() ?? SUNS[current.id] ?? [-13, 27, -60]).applyAxisAngle(UP, yaw); },
    update(time, yaw, camera) {
      far.rotation.y = yaw;
      sky.position.copy(camera.position);
      sky.rotation.y = yaw;
      uniforms.uTime.value = time;
      camera.updateMatrixWorld();
      animated[current.id]?.(time, { camera, yaw, portrait: camera.aspect < 0.8 });
      if (current.id !== 'forest') return;
      const p = flyGeo.attributes.position;
      for (let i = 0; i < flies; i++) {
        p.setXYZ(i, home[i * 3] + Math.sin(time * 0.5 + i) * 0.5, home[i * 3 + 1] + Math.sin(time * 0.9 + i * 2.3) * 0.3, home[i * 3 + 2] + Math.cos(time * 0.4 + i * 1.7) * 0.5);
      }
      p.needsUpdate = true;
    },
  };
}
