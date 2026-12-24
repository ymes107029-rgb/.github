import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { mulberry32 } from '../audio/random.js';
import { GROW_SECONDS, crossed, span } from './growth.js';
import { createBackdrop } from './backdrop.js';
import { buildSkeleton, buildGeometry, buildBlossoms, FORM_PLANTS } from './tree.js';
import { woodMaterial, wireMaterial, blossomMaterial, petalMaterial } from './materials.js';
import { createWater, createRays, createBeat, shotAt } from './cinema.js';
import { FOLIAGE, LEAF_SHAPE, SKY, STYLES } from './palette.js';

const TREE_TOP = 9;

function points(count, spread, height, color, size, seed) {
  const rnd = mulberry32(seed);
  const pos = new Float32Array(count * 3);
  for (let i = 0; i < count; i++) pos.set([(rnd() - 0.5) * spread, rnd() * height, (rnd() - 0.5) * spread], i * 3);
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  return new THREE.Points(geo, new THREE.PointsMaterial({ color, size, transparent: true, opacity: 0.85, fog: false }));
}

/** 低多邊形石頭與光環 */
function createRocks() {
  const rnd = mulberry32(5);
  const group = new THREE.Group();
  const solidMat = new THREE.MeshStandardMaterial({ color: 0x4a3c48, flatShading: true, roughness: 0.95, transparent: true });
  const lineMat = new THREE.LineBasicMaterial({ color: 0x55ff8a, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false });
  for (let i = 0; i < 16; i++) {
    const geo = new THREE.IcosahedronGeometry(0.16 + rnd() * 0.22, 0);
    const a = (i / 16) * Math.PI * 2 + rnd() * 0.5;
    const d = 0.55 + rnd() * 1.1;
    const solid = new THREE.Mesh(geo, solidMat);
    solid.position.set(Math.cos(a) * d, 0.08, Math.sin(a) * d);
    solid.rotation.set(rnd() * 3, rnd() * 3, rnd() * 3);
    solid.scale.y = 0.7;
    const wire = new THREE.LineSegments(new THREE.WireframeGeometry(geo), lineMat);
    wire.position.copy(solid.position);
    wire.rotation.copy(solid.rotation);
    wire.scale.copy(solid.scale);
    group.add(solid, wire);
  }
  const ring = new THREE.LineLoop(
    new THREE.BufferGeometry().setFromPoints(Array.from({ length: 128 }, (_, i) => {
      const a = (i / 128) * Math.PI * 2;
      return new THREE.Vector3(Math.cos(a) * 2.2, 0.02, Math.sin(a) * 2.2);
    })),
    lineMat,
  );
  group.add(ring);
  return { group, solidMat, lineMat };
}

export function createWorld(canvas, { onMilestone, onPetal, onClick, onDrag }) {
  const frameHooks = [];
  const plantHooks = [];
  const fx = { bloom: 0, dolly: 0, lift: 0, tilt: 0, calm: 0 }; // 由特效系統控制的鏡頭與光暈偏移
  const small = Math.min(window.innerWidth, window.innerHeight) < 700;
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
  let ratio = Math.min(window.devicePixelRatio, small ? 1.5 : 2);
  renderer.setPixelRatio(ratio);
  renderer.toneMapping = THREE.NoToneMapping;
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x000000);
  const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 200);
  const hemi = new THREE.HemisphereLight(0xd8c8ff, 0x100808, 1.1);
  const sun = new THREE.DirectionalLight(0xffdde8, 1.6);
  sun.position.set(5, 8, 6);
  scene.add(hemi, sun);

  const composer = new EffectComposer(renderer);
  composer.setPixelRatio(ratio);
  // 電腦版開多重取樣，枝幹與特效邊緣更細緻
  if (!small) composer.renderTarget1.samples = composer.renderTarget2.samples = 4;
  composer.addPass(new RenderPass(scene, camera));
  const bloom = new UnrealBloomPass(new THREE.Vector2(256, 256), 0.7, 0.45, 0.5);
  composer.addPass(bloom);
  const output = new OutputPass();
  composer.addPass(output);
  const passes = [];
  /** 後製特效插在色彩輸出之後，依固定順序排列 */
  function addPass(pass, order) {
    passes.push({ pass, order });
    passes.sort((a, b) => a.order - b.order);
    for (const item of passes) composer.removePass(item.pass);
    for (const item of passes) composer.addPass(item.pass);
    resize();
  }
  function removePass(pass) {
    composer.removePass(pass);
    passes.splice(passes.findIndex((i) => i.pass === pass), 1);
  }

  const ground = new THREE.Mesh(new THREE.CircleGeometry(9, 96), new THREE.MeshStandardMaterial({ roughness: 1, transparent: true }));
  ground.rotation.x = -Math.PI / 2;
  const rocks = createRocks();
  const stars = points(350, 70, 30, 0xffffff, 0.09, 1);
  stars.position.set(0, -2, -22);
  const snow = points(900, 16, TREE_TOP, 0xffffff, 0.05, 2);
  const rain = points(1100, 16, TREE_TOP, 0x86b4e8, 0.035, 3);
  const backdrop = createBackdrop();
  let setting = backdrop.set('stars');
  // 落在地上的花瓣光點
  const fallen = points(260, 1, 0, 0xffffff, 0.045, 4);
  {
    const rnd = mulberry32(31);
    const p = fallen.geometry.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const a = rnd() * Math.PI * 2;
      const d = 0.5 + Math.sqrt(rnd()) * 3.6;
      p.setXYZ(i, Math.cos(a) * d, 0.04, Math.sin(a) * d);
    }
  }
  scene.add(ground, rocks.group, stars, snow, rain, fallen, backdrop.group);

  const u = {
    uGrow: { value: 0 }, uWood: { value: -1 }, uBloom: { value: 0 }, uFall: { value: 0 }, uTime: { value: 0 },
    uWind: { value: 0.3 }, uDrift: { value: 0.1 }, uScale: { value: 600 }, uPoint: { value: 0.085 }, uShape: { value: 0 }, uTop: { value: 6 }, uRadius: { value: 4 }, uBeat: { value: 0 },
    uGlow: { value: 0.84 }, uBark: { value: new THREE.Color(0x38241f) }, uRim: { value: new THREE.Color() },
    uWire: { value: new THREE.Color() }, uColorA: { value: new THREE.Color() }, uColorB: { value: new THREE.Color() }, uColorC: { value: new THREE.Color() },
  };
  const materials = { wood: woodMaterial(u), wire: wireMaterial(u), blossom: blossomMaterial(u), petal: petalMaterial(u) };

  const state = { kind: 'sakura', form: 'round', style: 'natural', backdrop: 'stars', season: 'spring', night: false, growth: 0, wind: 0.3, paused: false, rain: false, snow: false, time: 0 };
  const water = createWater({ renderer, scene, camera, small, pointScale: u.uScale });
  const rays = createRays({ renderer, scene, camera, small, pointScale: u.uScale });
  const readBeat = createBeat();
  const cinema = { mirror: false, rays: false, camera: false, beat: false };
  let cineTime = 0;
  let cineBlend = 0;
  let cineHold = 0; // 使用者操作鏡頭後，暫停運鏡的秒數
  let lookY = 3;
  let spectrum = () => null;
  let plant = null;
  let top = 6;
  let radius = 4; // 樹冠半徑，用來讓窄螢幕也能完整入鏡

  function buildPlant(kind) {
    plant?.group.traverse((o) => o.geometry?.dispose());
    if (plant) scene.remove(plant.group);
    const skeleton = buildSkeleton(kind, state.form);
    const { solid, wire } = buildGeometry(skeleton);
    const full = { bamboo: 7000, plum: 17000, pine: 30000, willow: 24000, ginkgo: 34000 }[kind] ?? 52000;
    const count = Math.round(full * (small ? 0.55 : 1));
    const cloudy = FORM_PLANTS.includes(kind) && state.form === 'round';
    const flowers = buildBlossoms(skeleton, count, {
      scatter: { bamboo: 0.35, pine: 0.3, willow: 0.16 }[kind] ?? 0.34,
      style: kind === 'wisteria' ? 'hang' : ['pine', 'bamboo', 'willow'].includes(kind) ? 'even' : cloudy ? 'cloud' : 'tips',
    });
    u.uPoint.value = { bamboo: 0.1, pine: 0.11, willow: 0.11, ginkgo: 0.09 }[kind] ?? 0.072;
    top = Math.max(...skeleton.tips.map((t) => t.p.y));
    radius = Math.max(...skeleton.tips.map((t) => Math.hypot(t.p.x, t.p.z)));

    const rnd = mulberry32(11);
    const petalCount = small ? 700 : 1400;
    const pos = new Float32Array(petalCount * 3);
    const seeds = new Float32Array(petalCount);
    for (let i = 0; i < petalCount; i++) {
      const tip = skeleton.tips[Math.floor(rnd() * skeleton.tips.length)].p;
      pos.set([tip.x + (rnd() - 0.5), Math.max(1, tip.y), tip.z + (rnd() - 0.5)], i * 3);
      seeds[i] = rnd();
    }
    const petals = new THREE.BufferGeometry();
    petals.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    petals.setAttribute('aSeed', new THREE.BufferAttribute(seeds, 1));

    const group = new THREE.Group();
    const parts = [
      new THREE.Mesh(solid, materials.wood),
      new THREE.LineSegments(wire, materials.wire),
      new THREE.Points(flowers, materials.blossom),
      new THREE.Points(petals, materials.petal),
    ];
    for (const part of parts) { part.frustumCulled = false; group.add(part); }
    scene.add(group);
    // 供特效使用：枝梢位置、枝幹上的取樣點（含生長順序）
    const tips = new Float32Array(skeleton.tips.length * 3);
    skeleton.tips.forEach((t, i) => tips.set([t.p.x, t.p.y, t.p.z], i * 3));
    const path = [];
    for (const s of skeleton.segments) {
      if (s.depth > 4) continue;
      for (let k = 0; k < 1; k += s.depth < 3 ? 0.12 : 0.34) {
        path.push(s.a.x + (s.b.x - s.a.x) * k, s.a.y + (s.b.y - s.a.y) * k, s.a.z + (s.b.z - s.a.z) * k, s.t0 + (s.t1 - s.t0) * k);
      }
    }
    const span1 = path.reduce((m, v, i) => (i % 4 === 3 ? Math.max(m, v) : m), 0.001);
    for (let i = 3; i < path.length; i += 4) path[i] /= span1; // 生長順序正規化成 0~1
    plant = { group, flowers, count, info: { tips, path: new Float32Array(path), wire, top, radius } };
    u.uTop.value = top;
    u.uRadius.value = radius;
    u.uShape.value = LEAF_SHAPE[kind];
    u.uBark.value.setHex(kind === 'bamboo' ? 0x4f7a34 : 0x38241f);
    for (const hook of plantHooks) hook();
  }

  function applyLook() {
    const mood = SKY[state.night ? 'night' : state.season];
    const foliage = FOLIAGE[state.kind][state.season];
    const style = STYLES.find((s) => s.id === state.style) ?? STYLES[0];
    scene.background.setHex(mood.sky);
    ground.material.color.setHex(setting.ground ?? mood.ground);
    water.uniforms.uDeep.value.setHex(setting.low ?? 0x0a0a18).multiplyScalar(0.12);
    water.uniforms.uSky.value.setHex(setting.low ?? 0x5a4a78);
    rays.pass.uniforms.uColor.value.setHex(setting.ray ?? style.ray ?? 0xffc4d8);
    fallen.material.color.copy(new THREE.Color((style.colors ?? foliage.colors)[2]));
    u.uRim.value.setHex(style.rim ?? mood.rim);
    u.uWire.value.setHex(style.wire);
    rocks.lineMat.color.setHex(style.wire);
    [u.uColorA, u.uColorB, u.uColorC].forEach((c, i) => c.value.setHex((style.colors ?? foliage.colors)[i]));
    plant.flowers.setDrawRange(0, Math.floor(plant.count * foliage.density));
    stars.material.opacity = state.night ? 1 : 0.55;
    stars.material.size = state.night ? 0.085 : 0.065;
    u.uGlow.value = state.night ? 0.76 : 0.84;
  }

  function fall(cloud, speed, dt) {
    const p = cloud.geometry.attributes.position;
    for (let i = 0; i < p.count; i++) {
      let y = p.getY(i) - speed * dt;
      let x = p.getX(i) + state.wind * 1.5 * dt;
      if (y < 0) y += TREE_TOP;
      if (x > 8) x -= 16;
      p.setY(i, y);
      p.setX(i, x);
    }
    p.needsUpdate = true;
  }

  /** 由成長值推導所有畫面參數 */
  function applyGrowth() {
    const g = state.growth;
    u.uGrow.value = span(g, 0.02, 0.4) * 1.08 - 0.001;
    const wood = span(g, 0.42, 0.57);
    u.uWood.value = wood >= 1 ? 20 : wood <= 0 ? -1 : wood * (top + 0.6);
    u.uBloom.value = span(g, 0.56, 0.86);
    u.uFall.value = span(g, 0.8, 0.95);
    const solid = span(g, 0.42, 0.52);
    ground.material.opacity = solid;
    ground.visible = solid > 0 && !cinema.mirror;
    water.mesh.visible = solid > 0 && cinema.mirror;
    water.uniforms.uOpacity.value = solid;
    rocks.solidMat.opacity = solid;
    rocks.lineMat.opacity = (1 - solid) * span(g, 0, 0.04);
    stars.visible = state.night || g > 0.5 || state.backdrop !== 'stars';
    backdrop.group.visible = state.backdrop !== 'stars' && g > 0.01;
    fallen.material.opacity = span(g, 0.84, 1) * 0.8;
    fallen.visible = g > 0.84 && state.season !== 'winter';
    // 有遠景時收斂光暈，避免整片背景泛白
    bloom.strength = (0.8 - 0.14 * span(g, 0.52, 0.68)) * (state.backdrop === 'stars' ? 1 : 0.75) + fx.bloom * 0.22;
    bloom.strength *= 1 - fx.calm * 0.6; // 特效很多時收斂基礎光暈，保留花與枝幹的細節
    bloom.radius = (state.backdrop === 'stars' ? 0.4 : 0.2) + Math.min(fx.bloom, 1) * 0.2;
    bloom.threshold = 0.5 + fx.calm * 0.25;
  }

  let petalClock = 0;
  function step(dt) {
    state.time += dt;
    u.uTime.value = state.time;
    if (state.growth < 1) {
      const before = state.growth;
      state.growth = Math.min(1, state.growth + dt / GROW_SECONDS);
      for (const m of crossed(before, state.growth)) onMilestone(m);
    }
    if (u.uFall.value > 0.5) {
      petalClock += dt * (0.5 + state.wind);
      if (petalClock > 4) { petalClock = 0; onPetal(); }
    }
    snow.visible = state.snow;
    rain.visible = state.rain;
    if (state.snow) fall(snow, 0.7, dt);
    if (state.rain) fall(rain, 8, dt);
  }

  // 鏡頭：隨成長拉遠，滿開後緩緩推近；使用者拖曳與縮放疊加在上面
  const orbit = { yaw: 0.35, pitch: 0.07, zoom: 1 };
  let inset = 0; // 畫面底部被面板蓋住的高度
  let tilt = 0; // 地面特效開啟時抬高鏡頭俯視
  function placeCamera(dt) {
    const g = state.growth;
    if (!state.paused && !drag) orbit.yaw += dt * 0.035;
    const open = span(g, 0.03, 0.42);
    const push = span(g, 0.82, 1);
    const ease = (x) => x * x * (3 - 2 * x);
    // 讓整個樹冠寬度放得進畫面所需的距離
    const fit = (radius * 1.2) / (Math.tan((camera.fov * Math.PI) / 360) * camera.aspect);
    const full = Math.max(12.5, top * 2.3, Math.min(fit, 27));
    let dist = (6 + (full - 6) * ease(open) - 1.4 * ease(push)) * orbit.zoom * (1 + fx.dolly);
    let target = 0.9 + ease(open) * (top * 0.39);
    tilt += (fx.tilt - tilt) * (dt ? Math.min(1, dt * 2.5) : 1);
    let pitch = Math.min(1.2, orbit.pitch + tilt);
    // 電影運鏡：樹長成後淡入，使用者一碰就讓出控制權
    if (!state.paused) cineHold = Math.max(0, cineHold - dt);
    const wantCine = cinema.camera && !cineHold && !drag && g > 0.5 ? 1 : 0;
    cineBlend += (wantCine - cineBlend) * Math.min(1, dt * (wantCine ? 0.7 : 4));
    if (cineBlend > 0.001) {
      if (!state.paused) { cineTime += dt; orbit.yaw += dt * 0.07 * cineBlend; }
      const shot = shotAt(cineTime);
      const k = cineBlend;
      dist *= 1 + (shot.dist - 1) * k;
      target += (top * shot.look - target) * k;
      pitch += (shot.pitch - pitch) * k;
    }
    lookY = target;
    camera.position.set(
      Math.sin(orbit.yaw) * Math.cos(pitch) * dist,
      Math.max(0.45, target * 0.7 + Math.sin(pitch) * dist + fx.lift),
      Math.cos(orbit.yaw) * Math.cos(pitch) * dist,
    );
    camera.lookAt(0, target, 0);
    backdrop.update(state.time, orbit.yaw, camera);
    // 有遠景時地面要延伸到地平線
    ground.scale.setScalar(state.backdrop !== 'stars' ? 10 : Math.max(1, dist / 13)); // 鏡頭拉遠時地面跟著放大，避免露出下緣
  }

  function resize() {
    const w = canvas.clientWidth || 1;
    const h = canvas.clientHeight || 1;
    renderer.setSize(w, h, false);
    composer.setSize(w, h);
    camera.aspect = w / h;
    if (inset) camera.setViewOffset(w, h, 0, inset / 2, w, h);
    else camera.clearViewOffset();
    camera.updateProjectionMatrix();
    u.uScale.value = (h * ratio) / (2 * Math.tan((camera.fov * Math.PI) / 360));
    water.resize(w * ratio, h * ratio);
    rays.resize(w * ratio, h * ratio);
  }

  // 自動降載：連續偏慢就降低解析度（最多三級），不讓畫面卡住
  const load = { auto: true, level: 0, time: 0, frames: 0, base: ratio };
  function watchLoad(ms) {
    if (!load.auto || load.level >= 3 || ms > 1000 || document.hidden) return;
    load.time += ms;
    load.frames++;
    if (load.time < 2500) return;
    if (load.time / load.frames > 38) {
      load.level++;
      ratio = Math.max(0.6, load.base * [1, 0.8, 0.62, 0.5][load.level]);
      renderer.setPixelRatio(ratio);
      composer.setPixelRatio(ratio);
      resize();
    }
    load.time = load.frames = 0;
  }

  const sunPoint = new THREE.Vector3();
  /** 倒影、體積光與律動，在主畫面之前更新 */
  function light(dt) {
    const beat = cinema.beat ? readBeat(spectrum(), dt, state.time) : { level: 0, hit: false };
    u.uBeat.value = beat.level;
    const bufferHeight = canvas.height;
    water.uniforms.uTime.value = state.time;
    water.uniforms.uBeat.value = beat.level;
    if (beat.hit && cinema.mirror) water.ring(0, 0);
    if (cinema.rays) {
      backdrop.sun(sunPoint, orbit.yaw).project(camera);
      const r = rays.pass.uniforms;
      // 光源在畫面外時夾在邊緣附近，光束仍從該方向射入
      r.uSun.value.set(Math.max(-0.1, Math.min(1.1, sunPoint.x * 0.5 + 0.5)), Math.max(0.35, Math.min(1.12, sunPoint.y * 0.5 + 0.5)));
      r.uPower.value = (0.8 + beat.level * 0.6) * span(state.growth, 0.4, 0.6);
      r.uTime.value = state.time;
      rays.render(plant.group, bufferHeight);
    }
    if (water.mesh.visible) water.render(lookY, bufferHeight, [fallen]);
  }

  let last = performance.now();
  function frame(now) {
    watchLoad(now - last);
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    if (!state.paused) step(dt);
    applyGrowth();
    placeCamera(dt);
    for (const hook of frameHooks) hook(state.paused ? 0 : dt);
    light(state.paused ? 0 : dt);
    composer.render();
    requestAnimationFrame(frame);
  }

  // 拖曳旋轉、滾輪縮放、輕點植物
  let drag = null;
  canvas.addEventListener('pointerdown', (e) => { drag = { x: e.clientX, y: e.clientY, moved: 0 }; canvas.setPointerCapture(e.pointerId); });
  canvas.addEventListener('pointermove', (e) => {
    if (!drag) return;
    cineHold = 5;
    const dx = e.clientX - drag.x;
    const dy = e.clientY - drag.y;
    drag.moved += Math.abs(dx) + Math.abs(dy);
    orbit.yaw -= dx * 0.006;
    orbit.pitch = Math.max(0, Math.min(0.6, orbit.pitch + dy * 0.004));
    drag.x = e.clientX;
    drag.y = e.clientY;
    aim(e);
    const hit = ray.ray.intersectPlane(new THREE.Plane().setFromNormalAndCoplanarPoint(camera.getWorldDirection(new THREE.Vector3()), new THREE.Vector3(0, top * 0.6, 0)), new THREE.Vector3());
    if (hit) onDrag?.(hit);
  });
  const ray = new THREE.Raycaster();
  function aim(e) {
    const r = canvas.getBoundingClientRect();
    ray.setFromCamera(new THREE.Vector2(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1), camera);
  }
  canvas.addEventListener('pointerup', (e) => {
    if (drag && drag.moved < 8) {
      aim(e);
      const grown = span(state.growth, 0, 0.4);
      const canopy = new THREE.Sphere(new THREE.Vector3(0, top * 0.75 * grown, 0), radius * grown);
      const trunk = new THREE.Box3(new THREE.Vector3(-1.2, 0, -1.2), new THREE.Vector3(1.2, 0.8 + top * 0.6 * grown, 1.2));
      const point = new THREE.Vector3();
      if (state.growth > 0.6 && ray.ray.intersectSphere(canopy, point)) onClick({ kind: 'flower', point });
      else if (ray.ray.intersectBox(trunk, point)) onClick({ kind: 'plant', point });
      else if (ray.ray.intersectPlane(new THREE.Plane(new THREE.Vector3(0, 1, 0), 0), point) && point.length() < 9) { water.ring(point.x, point.z); onClick({ kind: 'ground', point }); }
    }
    drag = null;
  });
  canvas.addEventListener('pointercancel', () => { drag = null; });
  canvas.addEventListener('wheel', (e) => { e.preventDefault(); cineHold = 5; orbit.zoom = Math.max(0.6, Math.min(1.6, orbit.zoom + e.deltaY * 0.001)); }, { passive: false });

  buildPlant(state.kind);
  applyLook();
  new ResizeObserver(resize).observe(canvas);
  resize();
  requestAnimationFrame(frame);

  return {
    state,
    small,
    scene,
    camera,
    fx,
    addPass,
    removePass,
    renderer,
    yaw: () => orbit.yaw,
    size: () => renderer.getDrawingBufferSize(new THREE.Vector2()),
    plantInfo: () => plant.info,
    onFrame: (hook) => frameHooks.push(hook),
    onPlantChange: (hook) => plantHooks.push(hook),
    /** 供縮圖與測試使用：固定鏡頭與植物，畫一張並縮小回傳 */
    capture(target, { prepare } = {}) {
      const growth = state.growth;
      state.growth = 1;
      applyGrowth();
      placeCamera(0);
      prepare?.(); // 特效在此更新，可能改變光暈與鏡頭，所以之後要再套用一次
      applyGrowth();
      placeCamera(0);
      composer.render();
      const ctx = target.getContext('2d');
      const scale = Math.max(target.width / canvas.width, target.height / canvas.height);
      const sw = target.width / scale;
      const sh = target.height / scale;
      ctx.drawImage(canvas, (canvas.width - sw) / 2, (canvas.height - sh) / 2, sw, sh, 0, 0, target.width, target.height);
      state.growth = growth;
      applyGrowth();
      placeCamera(0);
      return target;
    },
    passList: () => passes.map((i) => i.pass),
    cinema,
    load,
    /** 開關光影引擎的單一項目：mirror / rays / camera / beat */
    setCinema(key, on) {
      if (!(key in cinema) || cinema[key] === !!on) return;
      cinema[key] = !!on;
      if (key === 'rays') on ? addPass(rays.pass, -2) : removePass(rays.pass);
      if (key === 'camera') { cineTime = 0; cineHold = 0; }
    },
    setSpectrum(read) { spectrum = read; },
    seekShot(t) { cineTime = t; cineBlend = cinema.camera ? 1 : 0; },
    setPlant(kind) { state.kind = kind; buildPlant(kind); state.growth = 0; applyLook(); },
    setForm(form) { state.form = form; buildPlant(state.kind); state.growth = 0; applyLook(); },
    setStyle(style) { state.style = style; applyLook(); },
    setBackdrop(id) { state.backdrop = id; setting = backdrop.set(id); applyLook(); },
    setSeason(season, night) { state.season = season; state.night = night; applyLook(); },
    setWind(v) { state.wind = v; u.uWind.value = v; u.uDrift.value = v * 0.6; },
    setInset(px) { inset = px; resize(); },
    setWeather(rainOn, snowOn) { state.rain = rainOn; state.snow = snowOn; },
    setPaused(p) { state.paused = p; },
    replant() { state.growth = 0; },
    setGrowth(g) { state.growth = g; },
  };
}
