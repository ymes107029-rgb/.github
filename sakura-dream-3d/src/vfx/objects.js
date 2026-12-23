// 以幾何物件與專屬著色器製作的特效。每個建造函式回傳 { object, update(f) }。
// f = { t 時間, u 觸發後秒數, I 強度, color, env }
import * as THREE from 'three';
import { mulberry32 } from '../audio/random.js';

const NOISE = `
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(hash(i), hash(i+vec2(1,0)), f.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p) { return noise(p)*0.55 + noise(p*2.1)*0.3 + noise(p*4.3)*0.15; }`;

/** 通用發光面：frag 內可用 uv(vUv)、vP(模型座標)、t、u、col；需設定 m（透明度），可改 col。 */
function glow(frag, { additive = true, side = THREE.DoubleSide, vert = '' } = {}) {
  return new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, side, blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending,
    uniforms: { t: { value: 0 }, u: { value: 0 }, uI: { value: 1 }, uColor: { value: new THREE.Color() } },
    vertexShader: `uniform float t; uniform float u; varying vec2 vUv; varying vec3 vP; varying vec3 vN; varying vec3 vView;
      void main() { vUv = uv; vec3 p = position; ${vert} vP = p; vec4 mv = modelViewMatrix*vec4(p,1.0); vView = -mv.xyz; vN = normalize(normalMatrix*normal); gl_Position = projectionMatrix*mv; }`,
    fragmentShader: `uniform float t; uniform float u; uniform float uI; uniform vec3 uColor; varying vec2 vUv; varying vec3 vP; varying vec3 vN; varying vec3 vView; ${NOISE}
      void main() { vec2 uv = vUv; vec3 col = uColor; float m = 0.0; ${frag} if (m <= 0.003) discard; gl_FragColor = vec4(col, m*uI); }`,
  });
}

const sync = (mat, f) => { mat.uniforms.t.value = f.t; mat.uniforms.u.value = f.u; mat.uniforms.uI.value = Math.min(f.I, 2); mat.uniforms.uColor.value.copy(f.color); };

/** 單一或多個網格 + 共用材質；each(f, group) 可做額外動畫 */
function build(meshes, mat, each) {
  const object = new THREE.Group();
  object.add(...meshes);
  return { object, update(f) { sync(mat, f); each?.(f, object); } };
}

function floor(radius, frag, y = 0.05, opts) {
  const mat = glow(`vec2 g = (uv-0.5)*2.0*${radius.toFixed(1)}; float r = length(g); float an = atan(g.y,g.x); ${frag} m = min(1.0, m*1.15);`, opts);
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(radius * 2, radius * 2), mat);
  mesh.rotation.x = -Math.PI / 2;
  mesh.position.y = y;
  return { mesh, mat };
}
const floorEffect = (radius, frag, each, y, opts) => () => { const f = floor(radius, frag, y, opts); return build([f.mesh], f.mat, each); };

/** 永遠面向鏡頭的圓形光 */
function billboard(size, frag, place) {
  return (env) => {
    const mat = glow(frag);
    const mesh = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), mat);
    mesh.renderOrder = 5;
    return build([mesh], mat, (f) => { place(mesh, f, env); mesh.quaternion.copy(env.camera.quaternion); mesh.scale.multiplyScalar(size); });
  };
}

function curveTube(points, radius, mat, segments = 80) {
  return new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(points), segments, radius, 6), mat);
}

function instanced(geo, mat, count, place) {
  const mesh = new THREE.InstancedMesh(geo, mat, count);
  mesh.frustumCulled = false;
  const dummy = new THREE.Object3D();
  return {
    mesh,
    layout(t) {
      for (let i = 0; i < count; i++) { dummy.position.set(0, 0, 0); dummy.rotation.set(0, 0, 0); dummy.scale.setScalar(1); place(dummy, i, t); dummy.updateMatrix(); mesh.setMatrixAt(i, dummy.matrix); }
      mesh.instanceMatrix.needsUpdate = true;
    },
  };
}

export const OBJECTS = {
  /* ---------- 光影 ---------- */
  sunrays: (env) => {
    const mat = glow(`float x = uv.x*9.0; float beam = pow(noise(vec2(x*1.3, t*0.18)), 3.0)*1.6; m = beam*smoothstep(0.0,0.45,uv.y)*smoothstep(1.0,0.7,uv.y)*smoothstep(0.0,0.2,uv.x)*smoothstep(1.0,0.8,uv.x)*0.55;`);
    const mesh = new THREE.Mesh(new THREE.PlaneGeometry(16, 16), mat);
    const holder = new THREE.Group();
    mesh.position.set(0, 5.5, -2.5);
    mesh.rotation.z = -0.55;
    holder.add(mesh);
    return build([holder], mat, () => { holder.rotation.y = env.yaw(); });
  },
  spotlight: (env) => {
    const mat = glow(`float rim = pow(abs(dot(normalize(vN), normalize(vView))), 2.0); m = rim*pow(uv.y,1.5)*0.3*(0.85+0.15*noise(vec2(uv.x*30.0, uv.y*6.0 - t)));`);
    const cone = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 4.2, 11, 48, 1, true), mat);
    cone.position.y = 5.5;
    const pool = floor(4.4, `m = smoothstep(4.3,0.5,r)*0.22 + smoothstep(0.12,0.0,abs(r-4.0))*0.35;`);
    return build([cone, pool.mesh], mat, (f, g) => { sync(pool.mat, f); g.children[0].rotation.z = Math.sin(f.t * 0.6) * 0.07; });
  },
  halo: billboard(1, `vec2 q = uv*2.0-1.0; float r = length(q); m = smoothstep(1.0,0.0,r)*0.28 + smoothstep(0.09,0.0,abs(r-0.72 - 0.02*sin(t)))*0.22*(0.6+0.4*sin(atan(q.y,q.x)*12.0 + t));`,
    (mesh, f, env) => { mesh.position.set(0, env.plant().top * 0.75, 0); mesh.scale.setScalar(env.plant().radius * 2.9); }),
  aura: (env) => {
    const mat = glow(`float rim = pow(1.0-abs(dot(normalize(vN), normalize(vView))), 2.5); float b = 0.55+0.45*sin(t*1.6); float fl = fbm(vec2(atan(vP.z,vP.x)*3.0, vP.y*3.0 - t*1.2)); m = rim*b*(0.4+fl)*0.8;`);
    const mesh = new THREE.Mesh(new THREE.SphereGeometry(1, 48, 32), mat);
    return build([mesh], mat, (f) => { const p = env.plant(); mesh.position.y = p.top * 0.6; const k = 1 + 0.06 * Math.sin(f.t * 1.6); mesh.scale.set(p.radius * 1.25 * k, p.top * 0.68 * k, p.radius * 1.25 * k); });
  },
  neon: () => {
    const mat = glow(`float chase = fract(uv.x*3.0 - t*0.5); m = 0.35 + 0.65*pow(chase, 6.0); col = mix(uColor, vec3(1.0), pow(chase, 14.0));`);
    const rings = [2.0, 2.7, 3.4].map((r, i) => { const m = new THREE.Mesh(new THREE.TorusGeometry(r, 0.035, 8, 128), mat); m.rotation.x = Math.PI / 2; m.position.y = 0.3 + i * 0.05; return m; });
    return build(rings, mat, (f) => rings.forEach((m, i) => { m.position.y = 0.4 + (i + 1) * 0.7 + Math.sin(f.t * 1.2 + i * 2) * 0.5; m.rotation.z = f.t * (i % 2 ? -0.7 : 0.7); m.rotation.x = Math.PI / 2 + Math.sin(f.t * 0.8 + i) * 0.14; }));
  },
  outline: (env) => {
    const mat = new THREE.LineBasicMaterial({ transparent: true, blending: THREE.AdditiveBlending, depthWrite: false });
    const geo = env.plant().wire;
    const lines = new THREE.LineSegments(geo, mat);
    const copy = new THREE.LineSegments(geo, mat);
    const object = new THREE.Group().add(lines, copy);
    return { object, keepGeometry: true, update(f) { mat.color.copy(f.color); mat.opacity = Math.min(1, f.I * (0.45 + 0.25 * Math.sin(f.t * 3))); copy.scale.setScalar(1.012 + 0.006 * Math.sin(f.t * 5)); } };
  },

  /* ---------- 魔法幻想 ---------- */
  magicCircle: floorEffect(3.6, `float grow = clamp(u*0.8,0.0,1.0); float a1 = an + t*0.25; float a2 = an - t*0.4;
    float l = smoothstep(0.045,0.0,abs(r-3.3)) + smoothstep(0.03,0.0,abs(r-3.05)) + smoothstep(0.03,0.0,abs(r-2.0)) + smoothstep(0.025,0.0,abs(r-0.9));
    for (int i = 0; i < 2; i++) { float o = a1 + float(i)*3.14159/3.0; float seg = mod(o, 2.0944) - 1.0472; l += smoothstep(0.035,0.0,abs(r*cos(seg) - 2.0*cos(1.0472))) * step(r,2.02); }
    float glyph = step(0.6, noise(vec2(floor(a2*22.0/6.2832*3.0), floor(r*11.0)))) * step(2.2,r)*step(r,2.85);
    float spokes = step(0.985, cos(a2*12.0)) * step(0.9,r)*step(r,2.0);
    m = (l + glyph*0.8 + spokes*0.7)*step(r, grow*3.6)*(0.75+0.25*sin(t*3.0)) ;`),
  energyRings: (env) => {
    const mat = glow(`float seg = step(0.35, noise(vec2(uv.x*40.0 - t*6.0, floor(t*3.0)))); m = 0.25 + 0.75*seg*(1.0 - abs(uv.y-0.5));`);
    const meshes = [0, 1, 2, 3].map(() => { const m = new THREE.Mesh(new THREE.TorusGeometry(1, 0.007, 6, 128), mat); m.rotation.x = Math.PI / 2; return m; });
    return build(meshes, mat, (f) => meshes.forEach((m, i) => { const k = (f.t * 0.28 + i / 4) % 1; const p = env.plant(); m.position.y = 0.1 + k * (p.top + 0.6); const s = 0.6 + Math.sin(k * Math.PI) * p.radius; m.scale.set(s, s, 1 + 3 * (1 - k)); }));
  },
  orb: (env) => {
    const mat = glow(`float rim = pow(1.0-abs(dot(normalize(vN), normalize(vView))), 1.6); float arcs = smoothstep(0.08,0.0,abs(fbm(vP.xy*4.0 + t*1.4) - 0.5)); m = rim*0.9 + arcs*0.8 + 0.08; col = mix(uColor, vec3(1.0), arcs*0.6);`);
    const orb = new THREE.Mesh(new THREE.IcosahedronGeometry(0.42, 4), mat);
    const rings = [0, 1].map(() => new THREE.Mesh(new THREE.TorusGeometry(0.68, 0.01, 6, 64), mat));
    orb.add(...rings);
    return build([orb], mat, (f) => { const a = f.t * 0.6; const r = env.plant().radius * 0.95; orb.position.set(Math.cos(a) * r, 1.9 + Math.sin(f.t * 1.7) * 0.4, Math.sin(a) * r); orb.scale.setScalar(0.85 + 0.15 * Math.sin(f.t * 5)); rings[0].rotation.set(f.t * 2, f.t, 0); rings[1].rotation.set(0, f.t * 1.6, f.t * 2.3); });
  },
  portal: (env) => {
    const mat = glow(`vec2 q = uv*2.0-1.0; float r = length(q); float an = atan(q.y,q.x); float swirl = fbm(vec2(an*2.0 + r*7.0 - t*2.0, r*5.0 - t)); m = step(r,1.0)*(smoothstep(0.55,0.95,r)*swirl*1.5 + smoothstep(0.06,0.0,abs(r-0.95)) + swirl*swirl*0.35*(1.0-r)); col = mix(uColor, vec3(1.0,0.9,1.0), smoothstep(0.06,0.0,abs(r-0.95)));`);
    const disc = new THREE.Mesh(new THREE.PlaneGeometry(5.6, 7), mat);
    const holder = new THREE.Group().add(disc);
    disc.position.set(0, 3.4, -4.2);
    return build([holder], mat, () => { holder.rotation.y = env.yaw(); });
  },
  crystals: (env) => {
    const mat = glow(`vec3 n = normalize(cross(dFdx(vView), dFdy(vView))); float facet = abs(n.z); m = 0.28 + 0.6*pow(1.0-facet, 1.5) + 0.5*pow(max(0.0, sin(t*2.0 + vP.y*9.0)), 20.0); col = mix(uColor, vec3(1.0), pow(1.0-facet,3.0));`);
    const inst = instanced(new THREE.OctahedronGeometry(0.2, 0), mat, 26, (d, i, t) => { const a = i * 2.4 + t * 0.22; const r = env.plant().radius * (0.75 + (i % 5) * 0.13); d.position.set(Math.cos(a) * r, 0.6 + ((i * 0.37) % 1) * env.plant().top + Math.sin(t + i) * 0.2, Math.sin(a) * r); d.rotation.set(0.3, t * 0.9 + i, 0.2); d.scale.set(0.6 + (i % 3) * 0.25, 1.4 + (i % 4) * 0.35, 0.6 + (i % 3) * 0.25); });
    // InstancedMesh 需要自己的頂點著色器
    mat.vertexShader = mat.vertexShader.replace('vec4(p,1.0)', 'instanceMatrix*vec4(p,1.0)');
    return build([inst.mesh], mat, (f) => inst.layout(f.t));
  },

  /* ---------- 天氣、水 ---------- */
  lightning: (env) => {
    const mat = new THREE.LineBasicMaterial({ transparent: true, blending: THREE.AdditiveBlending, depthWrite: false });
    const geo = new THREE.BufferGeometry();
    const pos = new Float32Array(600 * 3);
    geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    const lines = new THREE.LineSegments(geo, mat);
    lines.frustumCulled = false;
    const flashMat = glow(`m = 0.16*smoothstep(1.0,0.0,length(uv*2.0-1.0));`);
    const flash = new THREE.Mesh(new THREE.PlaneGeometry(40, 30), flashMat);
    let strike = -1;
    return {
      object: new THREE.Group().add(lines, flash),
      update(f) {
        const n = Math.floor(f.u / 1.1);
        const phase = f.u - n * 1.1;
        if (n !== strike) {
          strike = n;
          const rnd = mulberry32(n + 5);
          let k = 0;
          const bolt = (x, y, z, steps, spread) => {
            for (let i = 0; i < steps && k < 594; i++) {
              const nx = x + (rnd() - 0.5) * spread;
              const ny = y - (env.plant().top + 6) / 18;
              pos.set([x, y, z, nx, ny, z], k); k += 6;
              if (spread > 1 && rnd() < 0.18) bolt(nx, ny, z, 5, 0.7);
              x = nx; y = ny;
            }
          };
          for (let j = 0; j < 2; j++) bolt((rnd() - 0.5) * 12, env.plant().top + 6, -4 - rnd() * 3, 18, 1.5);
          pos.fill(0, k);
          geo.attributes.position.needsUpdate = true;
        }
        const on = phase < 0.32 ? 1 - phase / 0.32 * (0.5 + 0.5 * Math.abs(Math.sin(phase * 60))) : 0;
        mat.color.copy(f.color); mat.opacity = Math.min(1, on * f.I);
        sync(flashMat, f); flashMat.uniforms.uI.value = on * f.I;
        flash.position.set(0, 6, -9); flash.quaternion.copy(env.camera.quaternion);
      },
    };
  },
  fog: (env) => {
    const mat = glow(`float n = fbm(vec2(uv.x*7.0 + t*0.12 + vP.z, uv.y*4.0 - t*0.05)); m = smoothstep(0.35,0.85,n)*smoothstep(0.0,0.3,uv.y)*smoothstep(1.0,0.45,uv.y)*smoothstep(0.0,0.25,uv.x)*smoothstep(1.0,0.75,uv.x)*0.34;`, { additive: false });
    const holder = new THREE.Group();
    const sheets = [-3, -1, 1.4, 3.2].map((z, i) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(18, 5.5), mat); m.position.set(0, 1.4 + (i % 2) * 0.7, z); holder.add(m); return m; });
    return build([holder], mat, (f) => { holder.rotation.y = env.yaw(); sheets.forEach((m, i) => { m.position.x = Math.sin(f.t * 0.15 + i * 2.1) * 2; }); });
  },
  rainbowArc: (env) => {
    const mat = glow(`float r = length(vP.xy); float k = (r - 6.0)/1.3; col = 0.5 + 0.5*cos(6.2832*(k*0.85 + vec3(0.0,0.67,0.33))); float sweep = smoothstep(0.0, 0.1, u*0.5 - (1.0-uv.x)); m = smoothstep(0.0,0.2,k)*smoothstep(1.0,0.8,k)*0.5*(0.85+0.15*sin(t + atan(vP.y,vP.x)*9.0));`);
    const arc = new THREE.Mesh(new THREE.RingGeometry(6, 7.3, 128, 1, 0, Math.PI), mat);
    const holder = new THREE.Group().add(arc);
    arc.position.set(0, -0.3, -6);
    return build([holder], mat, () => { holder.rotation.y = env.yaw(); });
  },
  ripples: floorEffect(5.5, `float w = 0.0; for (int i = 0; i < 4; i++) { float fi = float(i); float k = fract(t*0.35 + fi*0.25); float n = floor(t*0.35 + fi*0.25) + fi*13.0; vec2 c = (vec2(hash(vec2(n,1.0)), hash(vec2(n,2.0)))-0.5)*6.0;
      float d = length(g-c); w += (smoothstep(0.05,0.0,abs(d - k*2.4)) + smoothstep(0.035,0.0,abs(d - k*1.7))*0.6)*(1.0-k); } m = w*0.9*smoothstep(5.5,4.0,r);`),
  caustics: floorEffect(5.0, `vec2 p = g*1.5; float v = 1e3; for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 c = floor(p) + vec2(i,j); vec2 o = c + 0.5 + 0.42*sin(t*1.3 + 6.2832*vec2(hash(c), hash(c+7.0))); v = min(v, length(p-o)); }
      m = pow(v, 3.0)*1.3*smoothstep(5.0,2.0,r);`),

  /* ---------- 植物生長 ---------- */
  pulse: (env) => {
    const mat = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
      uniforms: { t: { value: 0 }, u: { value: 0 }, uI: { value: 1 }, uColor: { value: new THREE.Color() } },
      vertexShader: 'attribute float aT; varying float vT; void main() { vT = aT; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.0); }',
      fragmentShader: 'uniform float u; uniform float uI; uniform vec3 uColor; varying float vT; void main() { float m = 0.0; for (int i = 0; i < 3; i++) { float head = fract(u*0.32 + float(i)/3.0)*1.3; float d = head - vT; if (d > 0.0) m += exp(-d*22.0); } if (m < 0.02) discard; gl_FragColor = vec4(mix(uColor, vec3(1.0), m*0.4), m*uI); }',
    });
    const lines = new THREE.LineSegments(env.plant().wire, mat);
    return { object: new THREE.Group().add(lines), keepGeometry: true, update(f) { sync(mat, f); } };
  },
  roots: () => {
    const mat = glow(`float grow = clamp(u*0.28,0.0,1.0); if (uv.x > grow) discard; float flow = pow(fract(uv.x*3.0 - t*0.7), 8.0); m = (0.45 + flow)*(1.0-uv.x*0.65);`);
    const rnd = mulberry32(17);
    const tubes = Array.from({ length: 13 }, (_, i) => {
      let a = (i / 13) * Math.PI * 2 + rnd() * 0.3;
      const pts = [];
      for (let j = 0; j < 7; j++) { const d = 0.25 + j * (0.45 + rnd() * 0.2); a += (rnd() - 0.5) * 0.45; pts.push(new THREE.Vector3(Math.cos(a) * d, 0.06 + (j === 0 ? 0.2 : rnd() * 0.04), Math.sin(a) * d)); }
      return curveTube(pts, 0.028, mat);
    });
    return build(tubes, mat);
  },
  vines: (env) => {
    const mat = glow(`float grow = clamp(u*0.16,0.0,1.0); if (uv.x > grow) discard; m = 0.75 + 0.25*sin(uv.x*120.0 - t*3.0); col = mix(uColor*0.6, uColor, sin(uv.x*40.0)*0.5+0.5);`, { additive: false });
    const leafMat = mat;
    const h = Math.min(4, env.plant().top * 0.7);
    const spiral = (offset) => Array.from({ length: 60 }, (_, i) => { const k = i / 59; const a = k * 16 + offset; const r = 0.62 - k * 0.3; return new THREE.Vector3(Math.cos(a) * r, k * h, Math.sin(a) * r); });
    const tubes = [spiral(0), spiral(Math.PI)].map((p) => curveTube(p, 0.035, mat, 240));
    const leaves = [...spiral(0), ...spiral(Math.PI)].filter((_, i) => i % 3 === 1).map((p, i) => { const m = new THREE.Mesh(new THREE.CircleGeometry(0.12, 4), leafMat); m.position.copy(p).multiplyScalar(1.02); m.scale.set(1, 0.5, 1); m.rotation.set(rotate(i), i, i * 0.7); m.userData.k = p.y / h; return m; });
    return build([...tubes, ...leaves], mat, (f) => leaves.forEach((m) => { m.visible = m.userData.k < f.u * 0.16; }));
  },
  bloomRings: (env) => {
    const mat = glow(`vec2 q = uv*2.0-1.0; float r = length(q); float an = atan(q.y,q.x); float edge = 0.7 + 0.18*abs(cos(an*2.5)); m = smoothstep(0.1,0.0,abs(r-edge)) + smoothstep(0.3,0.0,r)*0.5;`);
    const geo = new THREE.PlaneGeometry(1, 1);
    const inst = instanced(geo, mat, 22, (d, i, t) => { const tips = env.plant().tips; const cycle = t * 0.45 + i * 0.137; const n = Math.floor(cycle) * 31 + i * 17; const j = (n % (tips.length / 3)) * 3; const k = cycle % 1; d.position.set(tips[j], tips[j + 1], tips[j + 2]); d.quaternion.copy(env.camera.quaternion); d.rotateZ(k * 2); d.scale.setScalar(Math.sin(k * Math.PI) * 0.9); });
    mat.vertexShader = mat.vertexShader.replace('vec4(p,1.0)', 'instanceMatrix*vec4(p,1.0)');
    return build([inst.mesh], mat, (f) => inst.layout(f.t));
  },
  seedBurst: (env) => {
    const mat = glow(`float k = fract(u/2.6); float rim = pow(1.0-abs(dot(normalize(vN), normalize(vView))), 2.0); float ray = step(0.7, noise(vec2(atan(vP.z,vP.x)*14.0, vP.y*14.0))); m = (rim + ray*0.5)*(1.0-k);`);
    const dome = new THREE.Mesh(new THREE.SphereGeometry(1, 48, 24, 0, Math.PI * 2, 0, Math.PI / 2), mat);
    const pillarMat = glow(`float k = fract(u/2.6); m = (1.0-uv.y)*(1.0-k)*0.8*abs(dot(normalize(vN), normalize(vView)));`);
    const pillar = new THREE.Mesh(new THREE.CylinderGeometry(0.5, 0.5, 8, 32, 1, true), pillarMat);
    pillar.position.y = 4;
    return build([dome, pillar], mat, (f) => { const k = (f.u / 2.6) % 1; dome.scale.setScalar(0.2 + (1 - (1 - k) ** 3) * env.plant().radius * 1.6); pillar.scale.set(1 - k * 0.8, 1, 1 - k * 0.8); sync(pillarMat, f); });
  },

  /* ---------- 宇宙、地面 ---------- */
  constellation: (env) => {
    const rnd = mulberry32(41);
    const pts = [];
    const stars = [];
    for (let c = 0; c < 6; c++) {
      let x = (c - 2.5) * 2.7 + (rnd() - 0.5);
      let y = 3.5 + rnd() * 3.5 + (c % 2) * 1.5;
      for (let i = 0; i < 5; i++) {
        const nx = x + (rnd() - 0.4) * 1.8;
        const ny = y + (rnd() - 0.5) * 1.8;
        if (i < 4) pts.push(x, y, -8, nx, ny, -8);
        stars.push(x, y, -8);
        x = nx; y = ny;
      }
    }
    const lineMat = new THREE.LineBasicMaterial({ transparent: true, blending: THREE.AdditiveBlending, depthWrite: false });
    const geo = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(pts, 3));
    const starMat = new THREE.PointsMaterial({ size: 0.34, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false });
    const starGeo = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(stars, 3));
    const holder = new THREE.Group().add(new THREE.LineSegments(geo, lineMat), new THREE.Points(starGeo, starMat));
    return { object: holder, update(f) { holder.rotation.y = env.yaw(); lineMat.color.copy(f.color); starMat.color.copy(f.color); lineMat.opacity = Math.min(1, f.I * (0.35 + 0.2 * Math.sin(f.t))); starMat.opacity = Math.min(1, f.I); geo.setDrawRange(0, Math.min(pts.length / 3, Math.floor(f.u * 14) * 2)); } };
  },
  planets: (env) => {
    const mat = glow(`float band = fbm(vec2(vP.y*16.0, vP.x*2.0 + t*0.3)); float light = max(0.08, dot(normalize(vN), normalize(vec3(0.6,0.5,0.6)))); float hue = vP.z > -9.0 ? 0.0 : 1.0; col = mix(uColor, uColor.brg, step(0.55, band))*light*(0.6+band*0.8); m = 1.0;`, { additive: false });
    const specs = [[0.55, 1.0, 0.32], [0.34, 1.35, 0.55], [0.24, 1.7, 0.8], [0.42, 1.55, 0.2]];
    const planets = specs.map(([r], i) => { const p = new THREE.Mesh(new THREE.SphereGeometry(r, 32, 16), mat); if (i === 0) { const ring = new THREE.Mesh(new THREE.RingGeometry(r * 1.45, r * 2.1, 48), mat); ring.rotation.x = 1.25; p.add(ring); } return p; });
    const orbits = specs.map(([, d]) => { const l = new THREE.Mesh(new THREE.TorusGeometry(1, 0.0016, 4, 160), mat); l.rotation.x = Math.PI / 2; return l; });
    return build([...planets, ...orbits], mat, (f) => specs.forEach(([, d, sp], i) => { const R = env.plant().radius * d; const a = f.t * sp + i * 2; const y = env.plant().top * 0.55 + i * 0.3; planets[i].position.set(Math.cos(a) * R, y, Math.sin(a) * R); planets[i].rotation.y = f.t; orbits[i].position.y = y; orbits[i].scale.setScalar(R); }));
  },
  cracks: floorEffect(5.0, `vec2 p = g*1.1 + vec2(fbm(g*2.0), fbm(g*2.0+9.0))*0.8; float d1 = 8.0, d2 = 8.0; for (int j=-1;j<=1;j++) for (int i=-1;i<=1;i++) { vec2 c = floor(p)+vec2(i,j); float d = length(p - c - vec2(hash(c), hash(c+3.0))); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d; }
      float line = smoothstep(0.06,0.0,d2-d1); float flow = 0.5+0.5*sin(r*3.0 - t*3.0); m = line*(0.35+flow)*smoothstep(5.0,1.0,r);`),
  grid: floorEffect(9.0, `vec2 a = abs(fract(g*1.2)-0.5); float line = smoothstep(0.44,0.49,max(a.x,a.y)); float wave = smoothstep(0.7,0.0,abs(r - mod(t*3.0, 11.0))); m = (line*(0.3+wave*1.2) + wave*0.08)*smoothstep(9.0,4.0,r); col = mix(uColor, vec3(1.0), wave*line*0.6);`),
  frost: floorEffect(5.2, `float reach = min(5.0, u*1.1); float n = fbm(g*3.0); float feather = smoothstep(0.08,0.0,abs(fbm(vec2(an*9.0, r*1.6))-0.5)); float fill = smoothstep(reach, reach-1.2, r + n*1.4); m = fill*(0.06 + feather*0.3 + 0.5*step(0.95, hash(floor(g*40.0)))*(0.5+0.5*sin(t*4.0+hash(floor(g*40.0))*30.0))); col = mix(uColor, vec3(1.0), feather*0.5);`),
  lava: floorEffect(4.6, `vec2 p = g*0.9 + vec2(t*0.1, -t*0.07); float n = fbm(p + fbm(p*2.0 + t*0.2)*1.4); float hot = smoothstep(0.09,0.0,abs(n-0.5)); float pool = smoothstep(0.62,0.8,n); m = (hot + pool*0.55)*smoothstep(4.6,2.5,r)*smoothstep(0.3,0.8,r); col = mix(uColor, vec3(1.0,0.85,0.3), hot*hot + pool*0.3);`),
  mushrooms: () => {
    const capMat = glow(`float spot = step(0.72, noise(vec2(atan(vP.z,vP.x)*5.0, vP.y*40.0))); col = mix(uColor, vec3(1.0), spot*0.7); m = 0.55 + 0.45*vP.y*6.0 + spot*0.4;`, { additive: false });
    capMat.vertexShader = capMat.vertexShader.replace('vec4(p,1.0)', 'instanceMatrix*vec4(p,1.0)');
    const stemMat = new THREE.MeshBasicMaterial({ color: 0xb8c8c0 });
    const spot = (i) => { const a = i * 2.39996; const r = 1.3 + ((i * 0.618) % 1) * 3.2; return [Math.cos(a) * r, Math.sin(a) * r, 0.5 + ((i * 0.37) % 1) * 1.1]; };
    const caps = instanced(new THREE.SphereGeometry(0.17, 16, 8, 0, Math.PI * 2, 0, Math.PI / 2), capMat, 40, (d, i, t) => { const [x, z, s] = spot(i); const k = 1 + 0.12 * Math.sin(t * 2.2 + i); d.position.set(x, 0.2 * s, z); d.scale.set(s * k, s, s * k); });
    const stems = instanced(new THREE.CylinderGeometry(0.035, 0.05, 0.2, 8), stemMat, 40, (d, i) => { const [x, z, s] = spot(i); d.position.set(x, 0.1 * s, z); d.scale.setScalar(s); });
    stems.layout(0);
    return build([caps.mesh, stems.mesh], capMat, (f) => caps.layout(f.t));
  },

  /* ---------- 互動 ---------- */
  shockwave: (env) => {
    const mat = glow(`float k = clamp(u/1.3,0.0,1.0); float rim = pow(1.0-abs(dot(normalize(vN), normalize(vView))), 3.0); m = rim*(1.0-k)*1.4;`);
    const shell = new THREE.Mesh(new THREE.SphereGeometry(1, 48, 32), mat);
    const ring = floor(6, `float k = clamp(u/1.3,0.0,1.0); m = smoothstep(0.3,0.0,abs(r - k*6.0))*(1.0-k)*step(0.001,u);`);
    return build([shell, ring.mesh], mat, (f) => { const k = Math.min(1, f.u / 1.3); shell.position.copy(env.hit); shell.scale.setScalar(0.1 + k * 3.6); shell.visible = f.u > 0 && k < 1; sync(ring.mat, f); ring.mesh.position.set(env.hit.x, 0.05, env.hit.z); });
  },
  tapCircle: (env) => {
    const f0 = floor(1.8, `float k = clamp(u/3.0,0.0,1.0); float open = clamp(u*2.5,0.0,1.0); float a1 = an + u*2.0; float star = smoothstep(0.04,0.0,abs(r*cos(mod(a1, 1.2566)-0.6283) - 1.0*open*cos(0.6283))); m = (smoothstep(0.05,0.0,abs(r-1.6*open)) + smoothstep(0.03,0.0,abs(r-1.3*open)) + star*step(r,1.3) + step(0.9,cos(an*24.0 - u*4.0))*step(1.35,r)*step(r,1.55)*open)*(1.0-k*k)*step(0.001,u);`);
    const beamMat = glow(`float k = clamp(u/3.0,0.0,1.0); m = (1.0-uv.y)*(1.0-k)*0.4*step(0.001,u)*(0.7+0.3*noise(vec2(uv.x*24.0, uv.y*4.0 - t*4.0)));`);
    const beam = new THREE.Mesh(new THREE.CylinderGeometry(1.25, 1.25, 3, 40, 1, true), beamMat);
    return build([f0.mesh, beam], f0.mat, (f) => { f0.mesh.position.set(env.ground.x, 0.06, env.ground.z); beam.position.set(env.ground.x, 1.5, env.ground.z); sync(beamMat, f); });
  },
  equalizer: (env) => {
    const mat = glow(`m = 0.35 + 0.65*smoothstep(0.0,1.0,uv.y); col = mix(uColor, vec3(1.0,0.5,0.8), vP.y + 0.5);`);
    mat.vertexShader = mat.vertexShader.replace('vec4(p,1.0)', 'instanceMatrix*vec4(p,1.0)');
    const levels = new Float32Array(64);
    const inst = instanced(new THREE.BoxGeometry(0.11, 1, 0.11), mat, 64, (d, i, t) => { const a = (i / 64) * Math.PI * 2; const h = 0.06 + levels[i] * 1.8; d.position.set(Math.cos(a) * 3.3, h / 2, Math.sin(a) * 3.3); d.scale.y = h; d.rotation.y = -a; });
    return build([inst.mesh], mat, (f) => {
      const data = env.spectrum();
      for (let i = 0; i < 64; i++) {
        const sound = data ? data[2 + (i % 32) * 3] / 255 : 0;
        const idle = 0.12 + 0.1 * Math.sin(f.t * 3 + i * 0.6) * Math.sin(f.t * 1.3 + i * 0.21);
        levels[i] += (Math.max(sound * sound, idle) - levels[i]) * 0.35;
      }
      inst.layout(f.t);
    });
  },
};

function rotate(i) { return (i % 5) * 0.3; }
