// 光影引擎：水面倒影、體積光、電影運鏡、音樂律動。每一項都可獨立開關。
import * as THREE from 'three';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';

const PLANT_LAYER = 1;
const RINGS = 6;

/** 水面：以鏡像鏡頭重畫場景，再用波紋扭曲取樣 */
export function createWater({ renderer, scene, camera, small, pointScale }) {
  const target = new THREE.WebGLRenderTarget(16, 16, { type: THREE.HalfFloatType });
  const mirror = new THREE.PerspectiveCamera();
  const uniforms = {
    uMirror: { value: target.texture }, uMatrix: { value: new THREE.Matrix4() }, uTime: { value: 0 }, uOpacity: { value: 1 },
    uDeep: { value: new THREE.Color() }, uSky: { value: new THREE.Color() }, uBeat: { value: 0 },
    uRings: { value: Array.from({ length: RINGS }, () => new THREE.Vector3(0, 0, -99)) }, // x, z, 觸發時間
  };
  const mesh = new THREE.Mesh(new THREE.CircleGeometry(90, 96), new THREE.ShaderMaterial({
    uniforms, transparent: true,
    vertexShader: `uniform mat4 uMatrix; varying vec4 vProj; varying vec3 vWorld;
      void main() { vec4 w = modelMatrix * vec4(position, 1.0); vWorld = w.xyz; vProj = uMatrix * w; gl_Position = projectionMatrix * viewMatrix * w; }`,
    fragmentShader: `
      uniform sampler2D uMirror; uniform float uTime; uniform float uOpacity; uniform vec3 uDeep; uniform vec3 uSky; uniform float uBeat; uniform vec3 uRings[${RINGS}];
      varying vec4 vProj; varying vec3 vWorld;
      float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
      float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(hash(i), hash(i+vec2(1,0)), f.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y); }
      vec2 swell(vec2 p) {
        float e = 0.08; vec2 a = vec2(uTime*0.22, uTime*0.13);
        #define H(q) (noise((q)*1.3 + a)*0.6 + noise((q)*3.1 - a*1.7)*0.28 + noise((q)*7.0 + a*2.3)*0.12)
        float h = H(p); return vec2(H(p + vec2(e,0.0)) - h, H(p + vec2(0.0,e)) - h) / e;
      }
      void main() {
        vec2 p = vWorld.xz; vec3 toEye = cameraPosition - vWorld; float dist = length(toEye);
        float near = 1.0 / (1.0 + dist*0.05);
        vec2 n = swell(p) * 0.016;
        float crest = 0.0;
        // 點擊、落花與節拍造成的漣漪
        for (int i = 0; i < ${RINGS}; i++) {
          float age = uTime - uRings[i].z; if (age < 0.0 || age > 5.0) continue;
          vec2 d = p - uRings[i].xy; float r = length(d) + 0.001; float front = r - age*1.5;
          float w = sin(front*9.0) * exp(-front*front*2.6) * exp(-age*0.9);
          n += d/r * w * 0.075; crest += max(w, 0.0);
        }
        // 細小落花漣漪：每格一圈
        vec2 g = p*0.9; vec2 cell = floor(g); float ph = hash(cell); float k = fract(uTime*0.28 + ph); vec2 c = cell + 0.3 + 0.4*vec2(hash(cell+3.1), hash(cell+7.7));
        vec2 dd = g - c; float rr = length(dd) + 0.001; float drop = smoothstep(0.03, 0.0, abs(rr - k*0.28))*(1.0-k)*step(0.55, hash(cell + floor(uTime*0.28 + ph)))*smoothstep(9.0, 3.0, length(p));
        n += dd/rr*drop*0.03; crest += drop*0.35;
        vec2 uv = vProj.xy / vProj.w + n * vec2(0.55, 1.0) * (0.35 + near);
        // 垂直方向微模糊，讓倒影像水而不是鏡子
        vec3 refl = vec3(0.0); for (int i = -2; i <= 2; i++) refl += texture2D(uMirror, clamp(uv + vec2(0.0, float(i)*0.0022*(1.0+dist*0.05)), 0.001, 0.999)).rgb * (i == 0 ? 0.36 : (abs(i) == 1 ? 0.22 : 0.10));
        float cosine = clamp(toEye.y / dist, 0.0, 1.0); float fres = 0.5 + 0.45*pow(1.0 - cosine, 3.0);
        vec3 col = mix(uDeep, refl, fres);
        col += (uSky*0.6 + 0.12) * crest * 0.55;
        // 水面上的細碎閃光
        float glint = pow(noise(p*9.0 + uTime*0.9)*noise(p*13.0 - uTime*0.7), 7.0) * 9.0 * smoothstep(16.0, 2.0, length(p));
        col += (uSky + 0.35) * glint * (0.35 + uBeat*0.6);
        gl_FragColor = vec4(col, uOpacity);
      }`,
  }));
  mesh.rotation.x = -Math.PI / 2;
  mesh.renderOrder = -0.5;
  mesh.visible = false;
  scene.add(mesh);

  const plane = new THREE.Plane();
  const clip = new THREE.Vector4();
  const q = new THREE.Vector4();
  const look = new THREE.Vector3();
  let skip = false;
  let next = 0;
  return {
    mesh,
    uniforms,
    resize(w, h) { const k = small ? 0.45 : 0.6; target.setSize(Math.max(2, Math.round(w * k)), Math.max(2, Math.round(h * k))); },
    ring(x, z) { uniforms.uRings.value[next].set(x, z, uniforms.uTime.value); next = (next + 1) % RINGS; },
    /** targetY：主鏡頭注視高度；bufferHeight：主畫面高度，用來換算花朵大小 */
    render(targetY, bufferHeight, hide) {
      if (small && (skip = !skip)) return; // 手機隔幀更新倒影
      mirror.position.set(camera.position.x, -camera.position.y, camera.position.z);
      mirror.lookAt(look.set(0, -targetY, 0));
      mirror.updateMatrixWorld();
      mirror.projectionMatrix.copy(camera.projectionMatrix);
      uniforms.uMatrix.value.set(0.5, 0, 0, 0.5, 0, 0.5, 0, 0.5, 0, 0, 0.5, 0.5, 0, 0, 0, 1)
        .multiply(mirror.projectionMatrix).multiply(mirror.matrixWorldInverse);
      // 斜切近平面：只畫水面以上（略高一點，排除貼地的特效）
      plane.set(look.set(0, 1, 0), -0.09).applyMatrix4(mirror.matrixWorldInverse);
      clip.set(plane.normal.x, plane.normal.y, plane.normal.z, plane.constant);
      const e = mirror.projectionMatrix.elements;
      q.set((Math.sign(clip.x) + e[8]) / e[0], (Math.sign(clip.y) + e[9]) / e[5], -1, (1 + e[10]) / e[14]);
      clip.multiplyScalar(2 / clip.dot(q));
      e[2] = clip.x; e[6] = clip.y; e[10] = clip.z + 1; e[14] = clip.w;
      mirror.projectionMatrixInverse.copy(mirror.projectionMatrix).invert();

      const shown = hide.map((o) => o.visible);
      hide.forEach((o) => { o.visible = false; });
      mesh.visible = false;
      const size = pointScale.value;
      pointScale.value = size * target.height / bufferHeight;
      const before = renderer.getRenderTarget();
      renderer.setRenderTarget(target);
      renderer.clear();
      renderer.render(scene, mirror);
      renderer.setRenderTarget(before);
      pointScale.value = size;
      mesh.visible = true;
      hide.forEach((o, i) => { o.visible = shown[i]; });
    },
  };
}

/** 體積光：先把植物畫成低解析度遮罩，再從光源方向累積，枝葉會真的切出光束 */
export function createRays({ renderer, scene, camera, small, pointScale }) {
  const mask = new THREE.WebGLRenderTarget(16, 16);
  const pass = new ShaderPass(new THREE.ShaderMaterial({
    uniforms: { tDiffuse: { value: null }, uMask: { value: mask.texture }, uSun: { value: new THREE.Vector2(0.5, 0.9) }, uColor: { value: new THREE.Color(0xffe0ea) },
      uPower: { value: 1 }, uAspect: { value: 1 }, uTime: { value: 0 } },
    vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.0); }',
    fragmentShader: `uniform sampler2D tDiffuse; uniform sampler2D uMask; uniform vec2 uSun; uniform vec3 uColor; uniform float uPower; uniform float uAspect; uniform float uTime; varying vec2 vUv;
      const int N = ${small ? 18 : 36};
      void main() {
        vec3 base = texture2D(tDiffuse, vUv).rgb; vec2 stepv = (uSun - vUv) * 0.92 / float(N);
        float jitter = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453); vec2 p = vUv + stepv*jitter; float sum = 0.0; float w = 1.0;
        for (int i = 0; i < N; i++) {
          vec2 d = (p - uSun)*vec2(uAspect, 1.0); float light = exp(-dot(d,d)*5.0);
          sum += (1.0 - texture2D(uMask, p).a) * light * w; w *= 0.965; p += stepv;
        }
        vec2 dir = (vUv - uSun)*vec2(uAspect, 1.0);
        // 光束形狀完全由枝葉遮擋決定，不加人工放射條紋；只有緩慢的霧氣明暗
        float haze = 0.92 + 0.08*sin(vUv.x*5.0 + uTime*0.3)*sin(vUv.y*4.0 - uTime*0.2);
        float shaft = sum/float(N) * haze * exp(-length(dir)*0.9);
        gl_FragColor = vec4(base + uColor*shaft*uPower*(1.0 - 0.45*dot(base, vec3(0.333))), 1.0);
      }`,
  }));
  const clear = new THREE.Color();
  const cam = camera.clone();
  return {
    pass,
    resize(w, h) { const k = 300 / Math.max(w, h); mask.setSize(Math.max(2, Math.round(w * k)), Math.max(2, Math.round(h * k))); pass.uniforms.uAspect.value = w / h; },
    render(plantGroup, bufferHeight) {
      plantGroup.traverse((o) => o.layers.enable(PLANT_LAYER));
      cam.copy(camera, false);
      cam.layers.set(PLANT_LAYER);
      const size = pointScale.value;
      const background = scene.background;
      const alpha = renderer.getClearAlpha();
      renderer.getClearColor(clear);
      const before = renderer.getRenderTarget();
      pointScale.value = size * mask.height / bufferHeight * 1.2;
      scene.background = null;
      renderer.setClearColor(0x000000, 0);
      renderer.setRenderTarget(mask);
      renderer.clear();
      renderer.render(scene, cam);
      renderer.setRenderTarget(before);
      renderer.setClearColor(clear, alpha);
      scene.background = background;
      pointScale.value = size;
    },
  };
}

// 運鏡腳本：秒、距離倍率、俯仰角、注視高度（佔樹高比例）
const SHOTS = [
  [0, 1.12, -0.12, 0.40], // 貼水面的全景
  [9, 0.80, -0.05, 0.55], // 推近樹冠
  [17, 0.50, -0.20, 0.72], // 從枝下仰望花海
  [25, 0.72, 0.18, 0.60], // 拉出並上升
  [34, 1.08, 0.52, 0.34], // 高空俯瞰法陣與倒影
  [44, 1.22, 0.10, 0.36], // 降回水面
  [52, 1.12, -0.12, 0.40],
];
const LENGTH = SHOTS[SHOTS.length - 1][0];
export function shotAt(time) {
  const t = ((time % LENGTH) + LENGTH) % LENGTH;
  const i = SHOTS.findIndex((s, n) => t < SHOTS[n + 1][0]);
  const [a, b] = [SHOTS[i], SHOTS[i + 1]];
  const k = (t - a[0]) / (b[0] - a[0]);
  const e = k * k * k * (k * (k * 6 - 15) + 10); // 起停都平滑
  return { dist: a[1] + (b[1] - a[1]) * e, pitch: a[2] + (b[2] - a[2]) * e, look: a[3] + (b[3] - a[3]) * e };
}

/** 從頻譜取低頻，與近期平均比較得到 0~1 的節拍強度 */
export function createBeat() {
  let average = 0;
  let level = 0;
  let cool = 0;
  return (data, dt, time) => {
    cool -= dt;
    let sum = 0;
    if (data) for (let i = 2; i < 40; i++) sum += data[i];
    const energy = sum / (38 * 255);
    let hit = false;
    if (energy > 0.02) {
      const rise = Math.max(0, energy - average) * 7;
      average += (energy - average) * Math.min(1, dt * 2.2);
      level = Math.max(Math.min(1, rise), level - dt * 2.4);
      if (rise > 0.35 && cool <= 0) { hit = true; cool = 0.9; }
    } else {
      level = 0.16 + 0.14 * Math.sin(time * 1.4); // 沒有音樂時緩慢呼吸
    }
    return { level, hit };
  };
}
