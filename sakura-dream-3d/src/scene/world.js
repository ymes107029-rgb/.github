import * as THREE from 'three';
import { createPlant } from './plants.js';
import { GROW_SECONDS, crossed } from './growth.js';

const SKIES = {
  spring: { sky: 0xbfe3f5, ground: 0x9fcf83, sun: 1.9, amb: 1.3 },
  summer: { sky: 0x8fd0f2, ground: 0x6fb35a, sun: 2.3, amb: 1.2 },
  autumn: { sky: 0xf3d2ae, ground: 0xc9a262, sun: 1.8, amb: 1.1 },
  winter: { sky: 0xc9d6e3, ground: 0xeef3f8, sun: 1.3, amb: 1.4 },
  night: { sky: 0x101535, ground: 0x2a3550, sun: 0.45, amb: 0.55 },
};

function points(count, spread, height, color, size) {
  const pos = new Float32Array(count * 3);
  for (let i = 0; i < count; i++) pos.set([(Math.random() - 0.5) * spread, Math.random() * height, (Math.random() - 0.5) * spread], i * 3);
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  return new THREE.Points(geo, new THREE.PointsMaterial({ color, size, transparent: true, opacity: 0.85 }));
}

export function createWorld(canvas, { onMilestone, onPetal, onClick }) {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  renderer.shadowMap.enabled = true;
  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(45, 1, 0.1, 200);
  const hemi = new THREE.HemisphereLight(0xffffff, 0x667755, 1.3);
  const sun = new THREE.DirectionalLight(0xfff2e0, 1.9);
  sun.position.set(5, 9, 6);
  sun.castShadow = true;
  Object.assign(sun.shadow.camera, { left: -6, right: 6, top: 8, bottom: -4 });
  scene.add(hemi, sun);

  const ground = new THREE.Mesh(new THREE.CircleGeometry(24, 64), new THREE.MeshStandardMaterial({ roughness: 1 }));
  ground.rotation.x = -Math.PI / 2;
  ground.receiveShadow = true;
  const stars = points(400, 60, 25, 0xffffff, 0.12);
  stars.position.set(0, 4, -20);
  const snow = points(700, 14, 9, 0xffffff, 0.07);
  const rain = points(900, 14, 9, 0x9cc4ee, 0.045);
  scene.add(ground, stars, snow, rain);

  const petals = [];
  const petalMat = new THREE.MeshBasicMaterial({ color: 0xffc4d6, side: THREE.DoubleSide });
  const petalGeo = new THREE.CircleGeometry(0.055, 6);
  for (let i = 0; i < 70; i++) {
    const m = new THREE.Mesh(petalGeo, petalMat);
    m.userData.phase = Math.random() * 10;
    m.position.y = -1;
    petals.push(m);
    scene.add(m);
  }
  const resetPetal = (m, high) => m.position.set((Math.random() - 0.5) * 4, high ? 2 + Math.random() * 2.5 : Math.random() * 4.5, (Math.random() - 0.5) * 4);

  const state = { kind: 'sakura', season: 'spring', night: false, growth: 0, wind: 0.3, paused: false, rain: false, snow: false, time: 0 };
  let plant = createPlant(state.kind);
  scene.add(plant.group);
  let dirty = true;
  let petalClock = 0;
  const orbit = { yaw: 0.5, pitch: 0.18, dist: 11 };

  function applySky() {
    const s = SKIES[state.night ? 'night' : state.season];
    scene.background = new THREE.Color(s.sky);
    scene.fog = new THREE.Fog(s.sky, 16, 42);
    ground.material.color.setHex(state.night && state.season === 'winter' ? 0x8592ad : s.ground);
    sun.intensity = s.sun;
    hemi.intensity = s.amb;
    stars.visible = state.night;
    stars.material.fog = false;
    petalMat.color.setHex(state.season === 'autumn' ? plant.autumnColor : plant.flowerColor);
    dirty = true;
  }

  function fall(cloud, speed, dt) {
    const p = cloud.geometry.attributes.position;
    for (let i = 0; i < p.count; i++) {
      let y = p.getY(i) - speed * dt;
      let x = p.getX(i) + state.wind * 1.5 * dt;
      if (y < 0) y += 9;
      if (x > 7) x -= 14;
      p.setY(i, y);
      p.setX(i, x);
    }
    p.needsUpdate = true;
  }

  function step(dt) {
    state.time += dt;
    if (state.growth < 1) {
      const before = state.growth;
      state.growth = Math.min(1, state.growth + dt / GROW_SECONDS);
      for (const m of crossed(before, state.growth)) onMilestone(m);
      dirty = true;
    }
    const sway = Math.sin(state.time * 1.3) * 0.5 + Math.sin(state.time * 2.9) * 0.2;
    plant.group.rotation.z = sway * 0.02 * (0.2 + state.wind * 2);

    const petalsOn = state.growth > 0.8 && state.season !== 'winter' && state.kind !== 'bamboo';
    for (const m of petals) {
      if (!petalsOn) { m.visible = false; continue; }
      if (!m.visible) { m.visible = true; resetPetal(m, false); }
      m.position.y -= (0.35 + (m.userData.phase % 1) * 0.3) * dt;
      m.position.x += (state.wind * 1.8 + Math.sin(state.time * 2 + m.userData.phase) * 0.3) * dt;
      m.rotation.set(state.time * 1.5 + m.userData.phase, state.time + m.userData.phase, 0);
      if (m.position.y < 0 || m.position.x > 7) resetPetal(m, true);
    }
    if (petalsOn) {
      petalClock += dt * (0.5 + state.wind);
      if (petalClock > 4) { petalClock = 0; onPetal(); }
    }
    snow.visible = state.snow;
    rain.visible = state.rain;
    if (state.snow) fall(snow, 0.7, dt);
    if (state.rain) fall(rain, 7, dt);
  }

  let inset = 0; // 畫面底部被面板蓋住的高度
  function resize() {
    const w = canvas.clientWidth || 1;
    const h = canvas.clientHeight || 1;
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    if (inset) camera.setViewOffset(w, h, 0, inset / 2, w, h);
    else camera.clearViewOffset();
    camera.updateProjectionMatrix();
  }

  let last = performance.now();
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    if (!state.paused) step(dt);
    if (dirty) { plant.update(state.growth, state.season); dirty = false; }
    const far = camera.aspect < 1 ? 1.35 : 1;
    camera.position.set(
      Math.sin(orbit.yaw) * Math.cos(orbit.pitch) * orbit.dist * far,
      2.3 + Math.sin(orbit.pitch) * orbit.dist * far,
      Math.cos(orbit.yaw) * Math.cos(orbit.pitch) * orbit.dist * far,
    );
    camera.lookAt(0, camera.aspect < 1 ? 1.6 : 2.2, 0);
    renderer.render(scene, camera);
    requestAnimationFrame(frame);
  }

  // 拖曳旋轉、滾輪縮放、輕點植物
  let drag = null;
  canvas.addEventListener('pointerdown', (e) => { drag = { x: e.clientX, y: e.clientY, moved: 0 }; canvas.setPointerCapture(e.pointerId); });
  canvas.addEventListener('pointermove', (e) => {
    if (!drag) return;
    const dx = e.clientX - drag.x;
    const dy = e.clientY - drag.y;
    drag.moved += Math.abs(dx) + Math.abs(dy);
    orbit.yaw -= dx * 0.006;
    orbit.pitch = Math.max(0.02, Math.min(0.7, orbit.pitch + dy * 0.004));
    drag.x = e.clientX;
    drag.y = e.clientY;
  });
  const ray = new THREE.Raycaster();
  canvas.addEventListener('pointerup', (e) => {
    if (drag && drag.moved < 8) {
      const r = canvas.getBoundingClientRect();
      ray.setFromCamera(new THREE.Vector2(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1), camera);
      // 樹枝很細，以植物整體的包圍範圍判定點擊
      const box = new THREE.Box3(new THREE.Vector3(-2.2, 0, -2.2), new THREE.Vector3(2.2, 0.4 + 4.8 * state.growth, 2.2));
      if (ray.ray.intersectsBox(box)) onClick();
    }
    drag = null;
  });
  canvas.addEventListener('pointercancel', () => { drag = null; });
  canvas.addEventListener('wheel', (e) => { e.preventDefault(); orbit.dist = Math.max(6, Math.min(18, orbit.dist + e.deltaY * 0.01)); }, { passive: false });

  new ResizeObserver(resize).observe(canvas);
  resize();
  applySky();
  requestAnimationFrame(frame);

  return {
    state,
    setPlant(kind) {
      scene.remove(plant.group);
      plant.dispose();
      state.kind = kind;
      plant = createPlant(kind);
      scene.add(plant.group);
      state.growth = 0;
      applySky();
    },
    setSeason(season, night) { state.season = season; state.night = night; applySky(); },
    setWind(v) { state.wind = v; },
    setInset(px) { inset = px; resize(); },
    setWeather(rainOn, snowOn) { state.rain = rainOn; state.snow = snowOn; },
    setPaused(p) { state.paused = p; },
    replant() { state.growth = 0; dirty = true; },
    setGrowth(g) { state.growth = g; dirty = true; },
  };
}
