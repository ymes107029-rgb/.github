// 組裝場景並提供 renderAt(t)：畫面完全由時間決定
import * as THREE from 'three';
import { G, LEVELS, MIDNIGHT } from './shared.js';
import { createTower } from './tower.js';
import { createCity } from './city.js';
import { createSky, createHill } from './nature.js';
import { createFestive } from './festive.js';
import { compose, cameraAt, ledAt, cityAt } from './show.js';
import { createBeams } from './beams.js';
import { sumLights, pickSats } from './fireworks.js';
import { createPost } from './post.js';

export async function createEngine(canvas, quality, onStep = async () => {}) {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance', preserveDrawingBuffer: false });
  renderer.outputColorSpace = THREE.LinearSRGBColorSpace; renderer.info.autoReset = false;
  const scene = new THREE.Scene(), camera = new THREE.PerspectiveCamera(45, 1, 2, 40000), clock = { value: 0 };
  scene.add(createSky()); await onStep(.12);
  const tower = createTower(); scene.add(tower.mesh); await onStep(.25);
  const city = createCity(quality); scene.add(city.group); await onStep(.5);
  const beams = createBeams(); scene.add(beams.mesh, createFestive());
  const hill = createHill(quality); scene.add(hill.group); await onStep(.72);
  const choreo = compose(quality), show = choreo.build(clock); scene.add(show.group); await onStep(.9);
  // 煙霧在低解析度緩衝繪製（塔身只寫入深度負責遮擋），再以全螢幕四邊形疊回，順序仍在火花之前
  const fogScene = new THREE.Scene(), fogRT = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter, colorSpace: THREE.NoColorSpace });
  const mask = new THREE.Mesh(tower.mesh.geometry, new THREE.MeshBasicMaterial({ colorWrite: false, side: THREE.DoubleSide })); mask.frustumCulled = false; mask.renderOrder = -1;
  fogScene.add(mask, show.fog);
  const veil = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({ uniforms: { t: { value: fogRT.texture } }, transparent: true, depthTest: false, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor,
    vertexShader: 'varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0,1);}', fragmentShader: 'uniform sampler2D t;varying vec2 v;void main(){gl_FragColor=texture2D(t,v);}' }));
  veil.frustumCulled = false; veil.renderOrder = 4; scene.add(veil);
  const post = createPost(renderer, 4); let W = 1, H = 1; const live = new Set();
  const fire = G.uFire.value, dir = new THREE.Vector3();
  const api = {
    fogDiv: 2, renderer, scene, fogScene, camera, tower, choreo, live, stats: { sparks: show.count, buildings: city.count },
    /** 載入時先把所有煙火上傳並編譯，避免播放中才停頓 */
    warm() { const u = show.update; show.update = () => show.warm(); for (const t of [43.5, 6]) api.renderAt(t); show.update = u; },
    /** 細節 0–1：依比例減少火花與煙霧 */
    detail(d) { show.detail(d); },
    resize(w, h) { W = w; H = h; renderer.setPixelRatio(1); renderer.setSize(w, h, false); post.size(w, h); const k = api.fogDiv; fogRT.setSize(Math.max(2, Math.ceil(w / k)), Math.max(2, Math.ceil(h / k))); G.uRes.value.set(w, h); camera.aspect = w / h; },
    /** t：演出秒數；free：自由視角時由外部控制相機 */
    renderAt(t, { free = false, now = 0, fade = 1 } = {}) {
      clock.value = t; G.uTime.value = t; show.update(t); beams.update(t); cityAt(t, G); pickSats(show.sats, t, G);
      for (const v of fire) v.set(0, 0, 0); sumLights(show.lights, t, fire);
      for (const l of live) { l.show.update(now); sumLights(l.show.lights, now, fire); }
      let e = 0; G.uGlow.value.set(0, 0, 0); for (let i = 0; i < LEVELS; i++) { G.uGlow.value.addScaledVector(fire[i], 1 / 3); e += fire[i].x * .3 + fire[i].y * .5 + fire[i].z * .2; }
      for (const c of G.uSatC.value) G.uGlow.value.addScaledVector(c, .16);
      const led = ledAt(t); tower.setLed(led.lines); tower.u.uLedAmt.value = led.amt; tower.u.uSweep.value = led.sweep; if (led.col) tower.u.uLedCol.value.set(...led.col);
      const shake = t > MIDNIGHT ? Math.min(e / 14, 1) : 0;
      if (!free) cameraAt(t, camera, W / H, shake);
      camera.updateProjectionMatrix(); camera.updateMatrixWorld();
      camera.getWorldDirection(dir); // 背對象山時不送出樹冠
      hill.slope.visible = dir.x * (640 - camera.position.x) + dir.z * (768 - camera.position.z) > -900;
      hill.leaves.visible = camera.position.x * .64 + camera.position.z * .768 > 250;
      renderer.info.reset(); renderer.setRenderTarget(fogRT); renderer.setClearColor(0, 0); renderer.clear(); renderer.render(fogScene, camera); renderer.setClearColor(0, 1); post.render(scene, camera, 1.28 / (1 + e * .062), t, fade);
    },
  };
  return api;
}
