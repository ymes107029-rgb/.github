// 組裝場景並提供 renderAt(t)：畫面完全由時間決定
import * as THREE from 'three';
import { G, LEVELS, MIDNIGHT } from './shared.js';
import { createTower } from './tower.js';
import { createCity } from './city.js';
import { createSky, createHill } from './nature.js';
import { compose, cameraAt, ledAt } from './show.js';
import { sumLights } from './fireworks.js';
import { createPost } from './post.js';

export async function createEngine(canvas, quality, onStep = async () => {}) {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance', preserveDrawingBuffer: false });
  renderer.outputColorSpace = THREE.LinearSRGBColorSpace; renderer.info.autoReset = false;
  const scene = new THREE.Scene(), camera = new THREE.PerspectiveCamera(45, 1, 2, 40000), clock = { value: 0 };
  scene.add(createSky()); await onStep(.12);
  const tower = createTower(); scene.add(tower.mesh); await onStep(.25);
  const city = createCity(quality); scene.add(city.group); await onStep(.5);
  const hill = createHill(quality); scene.add(hill.group); await onStep(.72);
  const choreo = compose(quality), show = choreo.build(clock); scene.add(show.group); await onStep(.9);
  const post = createPost(renderer); let W = 1, H = 1; const live = new Set();
  const fire = G.uFire.value;
  const api = {
    renderer, scene, camera, tower, choreo, live, stats: { sparks: show.count, buildings: city.count },
    resize(w, h) { W = w; H = h; renderer.setPixelRatio(1); renderer.setSize(w, h, false); post.size(w, h); G.uRes.value.set(w, h); camera.aspect = w / h; },
    /** t：演出秒數；free：自由視角時由外部控制相機 */
    renderAt(t, { free = false, now = 0, fade = 1 } = {}) {
      clock.value = t; G.uTime.value = t; show.update(t);
      for (const v of fire) v.set(0, 0, 0); sumLights(show.lights, t, fire);
      for (const l of live) { l.show.update(now); sumLights(l.show.lights, now, fire); }
      let e = 0; G.uGlow.value.set(0, 0, 0); for (let i = 0; i < LEVELS; i++) { G.uGlow.value.addScaledVector(fire[i], 1 / 3); e += fire[i].x * .3 + fire[i].y * .5 + fire[i].z * .2; }
      const led = ledAt(t); tower.setLed(led.lines); tower.u.uLedAmt.value = led.amt; tower.u.uSweep.value = led.sweep; if (led.col) tower.u.uLedCol.value.set(...led.col);
      const shake = t > MIDNIGHT ? Math.min(e / 14, 1) : 0;
      if (!free) cameraAt(t, camera, W / H, shake);
      camera.updateProjectionMatrix(); camera.updateMatrixWorld();
      hill.leaves.visible = camera.position.x * .64 + camera.position.z * .768 > 250;
      renderer.info.reset(); post.render(scene, camera, 1.28 / (1 + e * .062), t, fade);
    },
  };
  return api;
}
