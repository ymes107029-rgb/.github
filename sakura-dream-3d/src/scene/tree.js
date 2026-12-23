// 程序生成的植物：先算出所有枝段與它們的生長順序，再合併成少量繪製呼叫。
import * as THREE from 'three';
import { mulberry32 } from '../audio/random.js';

const UP = new THREE.Vector3(0, 1, 0);

const SHAPE = {
  sakura: { seed: 7, len: 1.55, radius: 0.46, depth: 8, spread: 0.82, flat: 0.3 },
  plum: { seed: 19, len: 1.35, radius: 0.38, depth: 7, spread: 1.05, flat: 0.35 },
  maple: { seed: 29, len: 1.45, radius: 0.4, depth: 8, spread: 0.72, flat: 0.35 },
  bamboo: { seed: 41 },
};

/** 回傳 { segments, tips }；每個枝段有生長起訖時間 t0、t1（0~1）。 */
export function buildSkeleton(kind) {
  const shape = SHAPE[kind];
  const rnd = mulberry32(shape.seed);
  const jitter = (s) => new THREE.Vector3(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5).multiplyScalar(s);
  const segments = [];
  const tips = [];

  if (kind === 'bamboo') {
    for (let i = 0; i < 11; i++) {
      let p = new THREE.Vector3((rnd() - 0.5) * 3, 0, (rnd() - 0.5) * 3);
      const lean = new THREE.Vector3((rnd() - 0.5) * 0.1, 0.66, (rnd() - 0.5) * 0.1);
      const joints = 6 + Math.floor(rnd() * 4);
      let t = rnd() * 1.5;
      for (let j = 0; j < joints; j++) {
        const q = p.clone().add(lean);
        segments.push({ a: p, b: q.clone().addScaledVector(UP, -0.03), r0: 0.08, r1: 0.072, t0: t, t1: t + 1, depth: 1 });
        t += 1;
        if (j > 2) {
          for (let k = 0; k < 2; k++) {
            const end = q.clone().add(new THREE.Vector3((rnd() - 0.5) * 1.3, rnd() * 0.4, (rnd() - 0.5) * 1.3));
            segments.push({ a: q, b: end, r0: 0.018, r1: 0.006, t0: t, t1: t + 1, depth: 6 });
            tips.push({ p: end, t: t + 1 });
          }
        }
        p = q;
      }
    }
  } else {
    const grow = (from, dir, len, radius, depth, t) => {
      const end = from.clone().addScaledVector(dir, len).add(jitter(len * 0.18));
      const mid = from.clone().lerp(end, 0.5).add(jitter(len * 0.16));
      const d = len * (depth < 2 ? 1.25 : 1);
      segments.push({ a: from, b: mid, r0: radius, r1: radius * 0.85, t0: t, t1: t + d / 2, depth });
      segments.push({ a: mid, b: end, r0: radius * 0.85, r1: radius * 0.68, t0: t + d / 2, t1: t + d, depth });
      if (depth >= shape.depth - 3) tips.push({ p: mid, t: t + d / 2 });
      if (depth >= shape.depth) { tips.push({ p: end, t: t + d }); return; }
      const count = depth === 0 ? 3 : 2 + (rnd() < 0.4 ? 1 : 0);
      const turn = rnd() * Math.PI * 2;
      for (let i = 0; i < count; i++) {
        const a = turn + (i / count) * Math.PI * 2;
        const next = dir.clone()
          .addScaledVector(new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), shape.spread)
          .add(jitter(0.55));
        next.y += depth < 3 ? 0.45 : 0.12;
        next.y *= depth > 2 ? 1 - shape.flat * 0.6 : 1;
        grow(end, next.normalize(), len * (0.74 + rnd() * 0.1), radius * 0.62, depth + 1, t + d);
      }
    };
    grow(new THREE.Vector3(), new THREE.Vector3(0.08, 1, 0).normalize(), shape.len, shape.radius, 0, 0);
  }

  const max = Math.max(...segments.map((s) => s.t1));
  for (const s of segments) { s.t0 /= max; s.t1 /= max; }
  for (const t of tips) t.t /= max;
  return { segments, tips };
}

/** 實心樹幹（aCenter 供「由細變粗」使用）與發光線框。 */
export function buildGeometry({ segments }) {
  const solid = { position: [], normal: [], aCenter: [], aT: [] };
  const wire = { position: [], aCenter: [], aT: [] };
  const index = [];
  const q = new THREE.Quaternion();
  const n = new THREE.Vector3();
  const v = new THREE.Vector3();
  const push = (target, p, c, t, normal) => {
    target.position.push(p.x, p.y, p.z);
    target.aCenter.push(c.x, c.y, c.z);
    target.aT.push(t);
    if (normal) target.normal.push(normal.x, normal.y, normal.z);
  };

  for (const s of segments) {
    const sides = s.depth < 2 ? 14 : s.depth < 4 ? 7 : 3;
    const dir = s.b.clone().sub(s.a).normalize();
    q.setFromUnitVectors(UP, dir);
    const ringCount = s.depth < 2 ? 9 : s.depth < 3 ? 4 : 1;
    const rings = [];
    for (let r = 0; r <= ringCount; r++) {
      const k = r / ringCount;
      const center = s.a.clone().lerp(s.b, k);
      const radius = s.r0 + (s.r1 - s.r0) * k;
      const t = s.t0 + (s.t1 - s.t0) * k;
      const ring = [];
      for (let i = 0; i < sides; i++) {
        const a = (i / sides) * Math.PI * 2;
        n.set(Math.cos(a), 0, Math.sin(a)).applyQuaternion(q);
        v.copy(center).addScaledVector(n, radius);
        ring.push({ p: v.clone(), c: center, t, n: n.clone() });
      }
      rings.push(ring);
    }
    const base = solid.aT.length;
    for (const ring of rings) for (const e of ring) push(solid, e.p, e.c, e.t, e.n);
    for (let r = 0; r < ringCount; r++) {
      for (let i = 0; i < sides; i++) {
        const a = base + r * sides + i;
        const b = base + r * sides + ((i + 1) % sides);
        index.push(a, a + sides, b, b, a + sides, b + sides);
      }
    }
    const line = (e, f) => { push(wire, e.p, e.c, e.t); push(wire, f.p, f.c, f.t); };
    if (s.depth < 4) {
      rings.forEach((ring, r) => ring.forEach((e, i) => {
        line(e, ring[(i + 1) % sides]);
        if (r < ringCount) line(e, rings[r + 1][i]);
      }));
    } else {
      line({ p: s.a, c: s.a, t: s.t0 }, { p: s.b, c: s.b, t: s.t1 });
    }
  }

  const toGeometry = (data, idx) => {
    const g = new THREE.BufferGeometry();
    for (const [name, array] of Object.entries(data)) g.setAttribute(name, new THREE.Float32BufferAttribute(array, name === 'aT' ? 1 : 3));
    if (idx) g.setIndex(idx);
    return g;
  };
  return { solid: toGeometry(solid, index), wire: toGeometry(wire) };
}

/** 花（或葉）：聚集在枝梢周圍，aBirth 為 0~1 的綻放順序。 */
export function buildBlossoms({ tips }, count, seed = 3, scatter = 0.3) {
  const rnd = mulberry32(seed);
  const position = new Float32Array(count * 3);
  const birth = new Float32Array(count);
  const tone = new Float32Array(count);
  const size = new Float32Array(count);
  for (let i = 0; i < count; i++) {
    const tip = tips[Math.floor(rnd() * tips.length)];
    const r = scatter * Math.cbrt(rnd());
    const a = rnd() * Math.PI * 2;
    const y = rnd() * 2 - 1;
    const h = Math.sqrt(1 - y * y);
    position.set([tip.p.x + Math.cos(a) * h * r, tip.p.y + y * r * 0.8, tip.p.z + Math.sin(a) * h * r], i * 3);
    birth[i] = tip.t * 0.6 + rnd() * 0.4;
    tone[i] = rnd();
    size[i] = 0.6 + rnd() * 0.8;
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(position, 3));
  g.setAttribute('aBirth', new THREE.BufferAttribute(birth, 1));
  g.setAttribute('aTone', new THREE.BufferAttribute(tone, 1));
  g.setAttribute('aSize', new THREE.BufferAttribute(size, 1));
  return g;
}
