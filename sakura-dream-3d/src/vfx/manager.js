// VFX 管理中心：啟用/停用、強度、速度、顏色、重播、單獨預覽、資源釋放。
import * as THREE from 'three';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import { EFFECTS, byId } from './catalog.js';
import { PARTICLES, SHAPES, SHAPE_HELPERS } from './particles.js';
import { SCREEN } from './screen.js';
import { OBJECTS } from './objects.js';
import { mulberry32 } from '../audio/random.js';

export const VFX_KEY = 'sakura-dream-3d.vfx.v1';
const MAX_PARTICLES = 24000;
const clamp = (v, a, b) => Math.min(b, Math.max(a, v));

export class VfxManager {
  constructor(world, { storage = null, spectrum = () => null } = {}) {
    this.world = world;
    this.storage = storage;
    this.live = new Map(); // id -> { time, age, handle }
    this.active = new Set();
    this.params = {};
    this.previewing = null;
    this.listeners = new Set();
    this.quality = world.small ? 0.45 : 1;
    this.group = new THREE.Group();
    world.scene.add(this.group);
    this.env = {
      camera: world.camera,
      plant: () => world.plantInfo(),
      yaw: () => world.yaw(),
      spectrum,
      hit: new THREE.Vector3(0, 3.6, 0),
      ground: new THREE.Vector3(1.8, 0, 1.8),
    };
    this.trail = Array.from({ length: 64 }, () => new THREE.Vector3(0, -10, 0));
    this.trailOn = 0;
    try {
      const saved = JSON.parse(storage?.getItem(VFX_KEY));
      for (const id of saved?.active ?? []) if (byId[id]) this.active.add(id);
      for (const [id, p] of Object.entries(saved?.params ?? {})) if (byId[id]) this.params[id] = this.#clean(id, p);
    } catch { /* 使用預設值 */ }
    world.onFrame((dt) => this.update(dt));
    world.onPlantChange(() => this.#rebuild());
    this.#sync();
  }

  #clean(id, p) {
    return {
      intensity: Number.isFinite(p?.intensity) ? clamp(p.intensity, 0.1, 2) : 1,
      speed: Number.isFinite(p?.speed) ? clamp(p.speed, 0.2, 3) : 1,
      color: /^#[0-9a-f]{6}$/i.test(p?.color) ? p.color : byId[id].color,
    };
  }

  get(id) { return (this.params[id] ??= this.#clean(id, {})); }

  on(fn) { this.listeners.add(fn); return () => this.listeners.delete(fn); }
  #changed() {
    try { this.storage?.setItem(VFX_KEY, JSON.stringify({ active: [...this.active], params: this.params })); } catch { /* 略過 */ }
    for (const fn of this.listeners) fn();
  }

  /** 目前實際要顯示的特效：預覽中只顯示預覽的那一個 */
  #wanted() { return this.previewing ? new Set([this.previewing]) : this.active; }

  isOn(id) { return this.active.has(id); }
  enable(id) { if (byId[id] && !this.active.has(id)) { this.active.add(id); this.#sync(); this.#changed(); } }
  disable(id) { if (this.active.delete(id)) { this.#sync(); this.#changed(); } }
  disableAll() { this.active.clear(); this.previewing = null; this.#sync(); this.#changed(); }
  /** levels：有給就套用各特效強度（未列出的回到 1），沒給就保留使用者設定 */
  setActive(ids, colors = {}, levels = null) {
    this.previewing = null;
    this.active = new Set(ids.filter((id) => byId[id]));
    for (const id of this.active) {
      this.get(id).color = colors[id] ?? byId[id].color;
      if (levels) this.params[id] = this.#clean(id, { ...this.get(id), intensity: levels[id] ?? 1 });
    }
    this.#sync();
    this.#changed();
  }
  preview(id) { this.previewing = byId[id] ? id : null; this.#sync(); if (id) this.replay(id); this.#changed(); }
  set(id, key, value) {
    if (!byId[id]) return;
    this.params[id] = this.#clean(id, { ...this.get(id), [key]: value });
    this.#changed();
  }
  replay(id) { const fx = this.live.get(id); if (fx) { fx.age = 0; fx.time = 0; } }

  #sync() {
    const wanted = this.#wanted();
    for (const id of [...this.live.keys()]) if (!wanted.has(id)) this.#destroy(id);
    for (const id of wanted) if (!this.live.has(id)) this.#create(id);
    this.#budget();
    this.#tilt();
    this.#finish();
    this.world.fx.calm = Math.min(1, Math.max(0, (this.live.size - 4) / 8));
  }

  /** 有特效時加一道高光柔化，疊很多層也不會整片爆白（保留色相） */
  #finish() {
    if (this.live.size && !this.finish) {
      this.finish = new ShaderPass(new THREE.ShaderMaterial({
        uniforms: { tDiffuse: { value: null } },
        vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.0); }',
        fragmentShader: `uniform sampler2D tDiffuse; varying vec2 vUv;
          void main() { vec3 c = texture2D(tDiffuse, vUv).rgb; float peak = max(c.r, max(c.g, c.b)); float knee = 0.72;
            if (peak > knee) { float soft = knee + (0.98-knee)*(1.0 - exp(-(peak-knee)/0.55)); c *= soft/peak; }
            gl_FragColor = vec4(c, 1.0); }`,
      }));
      this.world.addPass(this.finish, -1);
    } else if (!this.live.size && this.finish) {
      this.world.removePass(this.finish);
      this.finish.dispose();
      this.finish = null;
    }
  }

  /** 有地面類特效時讓鏡頭俯視，否則平視角度幾乎看不到地面 */
  #tilt() {
    this.world.fx.tilt = [...this.live.keys()].some((id) => FLOOR.has(id)) ? 0.27 : 0;
  }

  #rebuild() {
    for (const id of [...this.live.keys()]) this.#destroy(id);
    this.#sync();
  }

  #create(id) {
    const fx = { time: 0, age: 0 };
    if (PARTICLES[id]) fx.handle = this.#particles(id);
    else if (SCREEN[id]) fx.handle = this.#screen(id);
    else if (OBJECTS[id]) fx.handle = OBJECTS[id](this.env);
    else fx.handle = this.#worldEffect(id);
    if (fx.handle.object) this.group.add(fx.handle.object);
    // 點擊類特效啟用時先示範一次
    this.live.set(id, fx);
  }

  #destroy(id) {
    const { handle } = this.live.get(id);
    this.live.delete(id);
    if (handle.object) {
      this.group.remove(handle.object);
      handle.object.traverse((o) => {
        if (!handle.keepGeometry) o.geometry?.dispose();
        for (const m of [o.material].flat()) m?.dispose?.();
        if (o.isInstancedMesh) o.dispose();
      });
    }
    handle.dispose?.();
  }

  #screen(id) {
    const pass = new ShaderPass(new THREE.ShaderMaterial({
      uniforms: { tDiffuse: { value: null }, uTime: { value: 0 }, uI: { value: 1 }, uColor: { value: new THREE.Color() }, uRes: { value: new THREE.Vector2(800, 600) } },
      vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.0); }',
      fragmentShader: `uniform sampler2D tDiffuse; uniform float uTime; uniform float uI; uniform vec3 uColor; uniform vec2 uRes; varying vec2 vUv;
        vec3 src(vec2 uv) { return texture2D(tDiffuse, uv).rgb; }
        void main() { vec3 col = vec3(0.0); ${SCREEN[id]} gl_FragColor = vec4(col, 1.0); }`,
    }));
    const order = Object.keys(SCREEN);
    this.world.addPass(pass, order.indexOf(id));
    return {
      update: (f) => { const u = pass.uniforms; u.uTime.value = f.t; u.uI.value = f.I; u.uColor.value.copy(f.color); u.uRes.value.copy(this.world.size()); },
      dispose: () => { this.world.removePass(pass); pass.dispose(); },
    };
  }

  /** 直接調整場景本身的兩個特效 */
  #worldEffect(id) {
    if (id === 'bloom') {
      return {
        update: (f) => { this.world.fx.bloom = f.I * (0.75 + 0.25 * Math.sin(f.t * 1.8)); },
        dispose: () => { this.world.fx.bloom = 0; },
      };
    }
    if (id === 'dolly') {
      return {
        update: (f) => { this.world.fx.dolly = Math.sin(f.t * 0.45) * 0.28 * f.I; this.world.fx.lift = Math.sin(f.t * 0.31) * 0.9 * f.I; },
        dispose: () => { this.world.fx.dolly = 0; this.world.fx.lift = 0; },
      };
    }
    throw new Error(`特效沒有實作：${id}`);
  }

  #particles(id) {
    const def = PARTICLES[id];
    const plant = this.env.plant();
    const max = def.even ? def.count : Math.max(16, Math.round(def.count * (def.count < 200 ? 1 : this.quality)));
    const geo = new THREE.InstancedBufferGeometry();
    const quad = new THREE.PlaneGeometry(2, 2);
    geo.index = quad.index;
    geo.setAttribute('position', quad.attributes.position);
    const rnd = mulberry32(id.length * 97 + id.charCodeAt(0));
    const seed = new Float32Array(max * 4);
    const anchor = new Float32Array(max * 3);
    const at = new Float32Array(max);
    for (let i = 0; i < max; i++) {
      seed.set([rnd(), rnd(), rnd(), rnd()], i * 4);
      if (def.even) seed[i * 4] = (i + 0.5) / max; // 均勻排列（符文、光軌）
      const tips = plant.tips.length / 3;
      // perAnchor：多顆粒子共用同一個枝梢（水滴與它的水花）
      const group = def.perAnchor ? Math.floor(seed[i * 4] * def.perAnchor) : i;
      const k = def.perAnchor ? Math.floor(((group * 0.618) % 1) * tips) : Math.floor(rnd() * tips);
      if (def.path) {
        const j = Math.floor(rnd() * plant.path.length / 4) * 4;
        anchor.set(plant.path.subarray(j, j + 3), i * 3);
        at[i] = plant.path[j + 3];
      } else anchor.set(plant.tips.subarray(k * 3, k * 3 + 3), i * 3);
    }
    geo.setAttribute('aSeed', new THREE.InstancedBufferAttribute(seed, 4));
    geo.setAttribute('aAnchor', new THREE.InstancedBufferAttribute(anchor, 3));
    geo.setAttribute('aAt', new THREE.InstancedBufferAttribute(at, 1));
    geo.instanceCount = max;
    const trail = id === 'dragTrail';
    const mat = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, side: THREE.DoubleSide,
      blending: def.normal ? THREE.NormalBlending : THREE.AdditiveBlending,
      uniforms: {
        uTime: { value: 0 }, uAge: { value: 0 }, uI: { value: 1 }, uColor: { value: new THREE.Color() },
        uTop: { value: plant.top }, uRadius: { value: plant.radius }, uHit: { value: this.env.hit },
        ...(trail ? { uTrail: { value: this.trail }, uTrailOn: { value: 0 } } : {}),
      },
      vertexShader: `
        attribute vec4 aSeed; attribute vec3 aAnchor; attribute float aAt;
        uniform float uTime; uniform float uAge; uniform float uI; uniform vec3 uColor; uniform float uTop; uniform float uRadius; uniform vec3 uHit;
        ${trail ? 'uniform vec3 uTrail[64]; uniform float uTrailOn;' : ''}
        varying vec2 q; varying float vA; varying vec3 vC; varying vec4 vS;
        void main() {
          vec4 s = aSeed; vec3 anchor = aAnchor; float at = aAt; float t = uTime; float u = uAge; vec2 q0 = position.xy;
          vec3 p = vec3(0.0); float size = 0.1; float a = 1.0; float ang = 0.0; vec2 sq = vec2(1.0); vec3 c = uColor; bool flatQuad = false;
          ${def.move}
          q = position.xy; vA = a * min(uI, 1.0) * ${def.normal ? '1.0' : '0.8'}; vC = c * max(1.0, 0.6 + uI*0.4); vS = s;
          size *= 0.45 + 0.55*uI;
          vec2 off = mat2(cos(ang), sin(ang), -sin(ang), cos(ang)) * (position.xy * sq) * size;
          if (flatQuad) gl_Position = projectionMatrix * viewMatrix * vec4(p + vec3(off.x, 0.0, off.y), 1.0);
          else { vec4 mv = viewMatrix * vec4(p, 1.0); mv.xy += off; gl_Position = projectionMatrix * mv; }
        }`,
      fragmentShader: `
        uniform float uTime; varying vec2 q; varying float vA; varying vec3 vC; varying vec4 vS;
        ${SHAPE_HELPERS}
        void main() {
          vec4 s = vS; float t = uTime; float m = 0.0;
          ${def.boxy ? 'float wd = 0.4 + 0.24*sqrt(max(0.0, 1.0-pow((q.y-0.15)/0.8, 2.0))); m = fill(abs(q.x), wd)*fill(abs(q.y-0.02), 0.72) + fill(abs(q.y+0.76),0.045)*fill(abs(q.x),0.3) + halo(q, 0.3);' : SHAPES[def.shape]}
          m *= vA;
          if (m <= 0.004) discard;
          gl_FragColor = vec4(vC, clamp(m, 0.0, 1.0));
        }`,
    });
    const mesh = new THREE.Mesh(geo, mat);
    mesh.frustumCulled = false;
    mesh.renderOrder = 4;
    return {
      object: mesh, max,
      update: (f) => {
        const u = mat.uniforms;
        u.uTime.value = f.t; u.uAge.value = f.u; u.uI.value = f.I; u.uColor.value.copy(f.color);
        if (trail) u.uTrailOn.value = this.trailOn;
      },
    };
  }

  /** 控制同時顯示的粒子總數 */
  #budget() {
    const particles = [...this.live.values()].filter((fx) => fx.handle.max);
    const total = particles.reduce((n, fx) => n + fx.handle.max, 0);
    const limit = MAX_PARTICLES * this.quality;
    const scale = total > limit ? limit / total : 1;
    for (const fx of particles) fx.handle.object.geometry.instanceCount = fx.handle.max < 200 ? fx.handle.max : Math.floor(fx.handle.max * scale);
    this.particleCount = Math.round(Math.min(total, limit));
  }

  /** 手動品質：high / mid / low（手機預設 mid 的量） */
  setQuality(level) {
    this.quality = { high: 1, mid: 0.45, low: 0.2 }[level] ?? this.quality;
    this.#rebuild();
    this.#changed();
  }

  /** 用目前植物實際渲染一張縮圖：暫時只顯示這個特效，畫完立刻還原 */
  thumbnail(id, canvas) {
    const wasLive = this.live.has(id);
    if (wasLive) this.#destroy(id);
    const hidden = [...this.live.values()];
    const shown = hidden.map((fx) => fx.handle.object?.visible);
    const passes = this.world.passList().map((pass) => [pass, pass.enabled]);
    const saved = { ...this.world.fx };
    const hit = this.env.hit.clone();
    hidden.forEach((fx) => { if (fx.handle.object) fx.handle.object.visible = false; });
    passes.forEach(([pass]) => { pass.enabled = false; });
    Object.assign(this.world.fx, { bloom: 0, dolly: 0, lift: 0, tilt: FLOOR.has(id) ? 0.27 : 0, calm: 0 });
    this.env.hit.set(1.2, this.env.plant().top * 0.6, 1.6);

    this.#create(id);
    const temp = this.live.get(id);
    const p = this.get(id);
    const age = THUMB_AGE[id] ?? 1.3;
    if (id === 'dragTrail') for (let i = 0; i < 64; i++) { const a = 1.6 - i * 0.05; this.trail[i].set(Math.cos(a) * 2.6, this.env.plant().top * 0.5 + Math.sin(a * 2), Math.sin(a) * 2.6); }
    if (id === 'dragTrail') this.trailOn = 1;
    this.world.capture(canvas, {
      prepare: () => temp.handle.update({ t: age + 2, u: age, I: Math.max(1.2, p.intensity), color: color.set(p.color ?? '#ffffff'), env: this.env }),
    });
    this.#destroy(id);

    hidden.forEach((fx, i) => { if (fx.handle.object) fx.handle.object.visible = shown[i] ?? true; });
    passes.forEach(([pass, enabled]) => { pass.enabled = enabled; });
    Object.assign(this.world.fx, saved);
    this.env.hit.copy(hit);
    if (wasLive) { this.#create(id); this.#budget(); }
    return canvas;
  }

  /* ---------- 互動 ---------- */

  /** kind: 'flower' | 'plant' | 'ground' */
  tap(kind, point) {
    const restart = (ids) => ids.forEach((id) => this.replay(id));
    if (kind === 'ground') { this.env.ground.set(point.x, 0, point.z); restart(['tapCircle']); }
    else this.env.hit.copy(point);
    if (kind === 'flower') restart(['flowerBurst', 'starTouch', 'hearts', 'shockwave']);
    if (kind === 'plant') restart(['shockwave', 'starTouch', 'hearts', 'sparks', 'seedBurst', 'pulse']);
  }

  drag(point) {
    this.trail.pop();
    this.trail.unshift(point.clone());
    if (this.trailOn < 0.05) for (const p of this.trail) p.copy(point);
    this.trailOn = 1;
    this.dragging = 0.1;
  }

  update(dt) {
    // 沒有拖曳時，光軌沿著植物周圍自動飛行，方便預覽
    this.dragging = Math.max(0, (this.dragging ?? 0) - dt);
    if (!this.dragging && this.live.has('dragTrail')) {
      this.wander = (this.wander ?? 0) + dt * 1.6;
      const { radius, top } = this.env.plant();
      this.trail.pop();
      this.trail.unshift(new THREE.Vector3(Math.cos(this.wander) * radius * 1.1, top * 0.55 + Math.sin(this.wander * 1.7) * 1.4, Math.sin(this.wander) * radius * 1.1));
      this.trailOn = 1;
    }
    for (const [id, fx] of this.live) {
      const p = this.get(id);
      fx.time += dt * p.speed;
      fx.age += dt * p.speed;
      // 一次性特效在啟用期間定時重播
      if (byId[id].replay && fx.age > (REPEAT[id] ?? Infinity)) fx.age = 0;
      fx.handle.update({ t: fx.time, u: fx.age, I: p.intensity, color: color.set(p.color ?? '#ffffff'), env: this.env });
    }
  }
}

const color = new THREE.Color();
const FLOOR = new Set(['magicCircle', 'ripples', 'caustics', 'cracks', 'grid', 'frost', 'lava', 'mushrooms', 'glowGrass', 'petalCarpet', 'roots', 'tapCircle', 'stream']);
const REPEAT = { shockwave: 3.5, flowerBurst: 3, tapCircle: 4.5, starTouch: 2.4, hearts: 5, frost: 11, roots: 12, vines: 14, magicCircle: 30 };
const THUMB_AGE = { shockwave: 0.45, flowerBurst: 0.6, tapCircle: 0.8, starTouch: 0.55, hearts: 2, sparks: 0.5, frost: 4, roots: 4, vines: 6.5, seedBurst: 0.8, fireworks: 1.1, meteors: 1.4, lightning: 2.25, petalCarpet: 20, constellation: 4, rainbowArc: 4, magicCircle: 3 };
