// 程序生成的植物：先算出所有枝段與它們的生長順序，再合併成少量繪製呼叫。
import * as THREE from 'three';
import { mulberry32 } from '../audio/random.js';

const UP = new THREE.Vector3(0, 1, 0);
const CROWN = new THREE.Vector3(0, 2.7, 0);

const SHAPE = {
  sakura: { seed: 7, len: 1.55, radius: 0.46, depth: 8, spread: 0.85, lift: 0 },
  plum: { seed: 19, len: 1.35, radius: 0.38, depth: 7, spread: 1.05, lift: -0.05 },
  maple: { seed: 29, len: 1.45, radius: 0.4, depth: 8, spread: 0.75, lift: 0 },
  bamboo: { seed: 41 },
  ginkgo: { seed: 53, len: 1.6, radius: 0.42, depth: 8, spread: 0.6, lift: 0.14 },
  wisteria: { seed: 61, len: 1.45, radius: 0.44, depth: 7, spread: 1.15, lift: -0.05 },
  willow: { seed: 71, len: 1.6, radius: 0.46, depth: 7, spread: 0.85, lift: 0.1 },
  pine: { seed: 83 },
};

/** 樹形（竹子不適用） */
export const FORMS = [
  { id: 'round', name: '蓬鬆圓冠', flat: 0, spread: 0.95, lift: 0.04, len: 0.98, radial: 0.75 },
  { id: 'umbrella', name: '平展傘形', flat: 0.36, spread: 1.1, lift: 0, len: 1 },
  { id: 'weeping', name: '垂枝', flat: 0.2, spread: 1.05, lift: 0.14, len: 0.95, droop: true },
  { id: 'tall', name: '高聳', flat: 0, spread: 0.68, lift: 0.34, len: 1.06 },
];

/** 回傳 { segments, tips }；每個枝段有生長起訖時間 t0、t1（0~1）。 */
/** 可以切換樹形的植物 */
export const FORM_PLANTS = ['sakura', 'plum', 'maple', 'ginkgo'];

export function buildSkeleton(kind, formId = 'round') {
  if (!FORM_PLANTS.includes(kind)) formId = { wisteria: 'umbrella', willow: 'weeping' }[kind] ?? 'round';
  const shape = SHAPE[kind];
  const form = FORMS.find((f) => f.id === formId) ?? FORMS[0];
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
  } else if (kind === 'pine') {
    const height = 6.4;
    let p = new THREE.Vector3();
    for (let i = 0; i < 12; i++) {
      const q = new THREE.Vector3((rnd() - 0.5) * 0.14, ((i + 1) / 12) * height, (rnd() - 0.5) * 0.14);
      segments.push({ a: p, b: q, r0: 0.34 * (1 - i / 13), r1: 0.34 * (1 - (i + 1) / 13), t0: i, t1: i + 1, depth: 1 });
      p = q;
      if (i < 2) continue;
      const reach = 2.9 * (1 - i / 12.6);
      for (let k = 0; k < 7; k++) {
        const a = (k / 7) * Math.PI * 2 + i * 0.9 + rnd() * 0.4;
        const end = q.clone().add(new THREE.Vector3(Math.cos(a) * reach, -reach * 0.22 + rnd() * 0.2, Math.sin(a) * reach));
        const mid = q.clone().lerp(end, 0.55).add(new THREE.Vector3(0, -0.12, 0));
        segments.push({ a: q, b: mid, r0: 0.06, r1: 0.035, t0: i + 1, t1: i + 2, depth: 3 });
        segments.push({ a: mid, b: end, r0: 0.035, r1: 0.012, t0: i + 2, t1: i + 3, depth: 4 });
        tips.push({ p: mid, t: i + 2 }, { p: end, t: i + 3 }, { p: q.clone().lerp(mid, 0.5), t: i + 1.5 });
      }
    }
    tips.push({ p: p.clone().add(new THREE.Vector3(0, 0.15, 0)), t: 13 });
  } else {
    const grow = (from, dir, len, radius, depth, t) => {
      const end = from.clone().addScaledVector(dir, len).add(jitter(len * 0.18));
      const mid = from.clone().lerp(end, 0.5).add(jitter(len * 0.16));
      const d = len * (depth < 2 ? 1.25 : 1);
      segments.push({ a: from, b: mid, r0: radius, r1: radius * 0.85, t0: t, t1: t + d / 2, depth });
      segments.push({ a: mid, b: end, r0: radius * 0.85, r1: radius * 0.68, t0: t + d / 2, t1: t + d, depth });
      if (depth >= shape.depth - (form.radial ? 4 : 3)) tips.push({ p: mid, t: t + d / 2 });
      if (depth >= shape.depth) { tips.push({ p: end, t: t + d }); return; }
      const count = depth === 0 ? 3 : 2 + (rnd() < 0.4 ? 1 : 0);
      const turn = rnd() * Math.PI * 2;
      for (let i = 0; i < count; i++) {
        const a = turn + (i / count) * Math.PI * 2;
        const next = dir.clone()
          .addScaledVector(new THREE.Vector3(Math.cos(a), 0, Math.sin(a)), shape.spread * form.spread)
          .add(jitter(0.55));
        next.y += (depth < 3 ? 0.45 : 0.12) + shape.lift + (depth > 0 && depth < 5 ? form.lift : 0);
        next.y *= depth > 2 ? 1 - form.flat : 1;
        // 由樹冠中心向外輻射生長，形成圓弧狀外形（含下緣垂下的枝）
        if (form.radial && depth >= 2) next.normalize().addScaledVector(end.clone().sub(CROWN).normalize(), form.radial);
        grow(end, next.normalize(), len * (0.74 + rnd() * 0.1), radius * 0.62, depth + 1, t + d);
      }
    };
    grow(new THREE.Vector3(), new THREE.Vector3(0.08, 1, 0).normalize(), shape.len * form.len, shape.radius, 0, 0);
    if (form.droop) {
      // 垂枝：部分枝梢再往下垂出細長的枝條
      for (const tip of tips.filter((_, i) => i % (kind === 'willow' ? 3 : 7) === 0)) {
        let p = tip.p;
        let time = tip.t;
        const out = new THREE.Vector3(p.x, 0, p.z).normalize().multiplyScalar(0.16);
        const drop = Math.max(0.12, (p.y - 1.1) / ((kind === 'willow' ? 4 : 6) + rnd() * 5));
        for (let j = 0; j < 5; j++) {
          const q = p.clone().addScaledVector(out, 1 - j / 5).add(jitter(0.08));
          q.y -= drop * (0.5 + j * 0.25);
          if (q.y < 0.6) break;
          segments.push({ a: p, b: q, r0: 0.012, r1: 0.008, t0: time, t1: time + 0.25, depth: 9 });
          time += 0.25;
          p = q;
          tips.push({ p, t: time, hanging: true });
        }
      }
    }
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

/** 幾大團不對稱的花雲（每團再由許多小花簇組成），團與團之間留縫露出枝幹。 */
function cloudClumps(tips, rnd) {
  const reach = tips.map((t) => Math.hypot(t.p.x, t.p.z)).sort((a, b) => a - b);
  const R = reach[Math.floor(reach.length * 0.85)];
  const top = Math.max(...tips.map((t) => t.p.y));
  // [x, y（距樹頂）, z, 半徑, 小花簇數]，皆以樹冠半徑為單位
  const lobes = [
    [-0.12, -0.12, 0.05, 0.5, 46],
    [-0.68, -0.62, 0.12, 0.38, 28],
    [0.64, -0.46, -0.08, 0.42, 32],
    [0.2, -0.38, 0.55, 0.34, 22],
    [-0.1, -0.44, -0.58, 0.36, 22],
    [0.45, -0.85, 0.3, 0.24, 12],
    [-0.42, -0.92, -0.2, 0.2, 10],
  ];
  return lobes.flatMap(([x, y, z, r, n]) => Array.from({ length: n }, () => {
    const a = rnd() * Math.PI * 2;
    const v = rnd() * 2 - 1;
    const h = Math.sqrt(1 - v * v);
    const d = r * R * (0.3 + 0.7 * Math.sqrt(rnd()));
    return {
      p: new THREE.Vector3(x * R + Math.cos(a) * h * d, top + y * R + v * d * 0.72, z * R + Math.sin(a) * h * d),
      r: R * (0.07 + rnd() * 0.07),
      t: 0.8 + rnd() * 0.2,
      light: 0.5 + v * 0.4 + (rnd() - 0.5) * 0.3,
    };
  }));
}

/** 花（或葉）。style：cloud 花雲、hang 垂掛花串（紫藤）、預設聚在枝梢。aBirth 為 0~1 的綻放順序。 */
export function buildBlossoms({ tips }, count, { seed = 3, scatter = 0.3, style = 'tips' } = {}) {
  const rnd = mulberry32(seed);
  const position = new Float32Array(count * 3);
  const birth = new Float32Array(count);
  const tone = new Float32Array(count);
  const size = new Float32Array(count);
  const clouds = style === 'cloud' ? cloudClumps(tips, rnd) : [];
  const clumps = (style === 'even' ? [] : tips).filter((t) => !t.hanging).filter(() => rnd() < 0.07)
    .map((t) => ({ ...t, r: scatter * (1.1 + rnd() * 1.2), light: rnd() }));
  const racemes = style === 'hang'
    ? tips.filter(() => rnd() < 0.16).map((t) => ({ ...t, len: Math.min(t.p.y - 0.9, 0.6 + rnd() * 1.3), light: rnd() }))
    : [];
  for (let i = 0; i < count; i++) {
    let x, y, z, born, shade;
    if (racemes.length && rnd() < 0.82) {
      const s = racemes[Math.floor(rnd() * racemes.length)];
      const u = rnd();
      const w = 0.17 * (1 - u * 0.85);
      x = s.p.x + (rnd() - 0.5) * w * 2;
      y = s.p.y - u * Math.max(0.2, s.len);
      z = s.p.z + (rnd() - 0.5) * w * 2;
      born = s.t * 0.6 + u * 0.4;
      shade = 0.75 - u * 0.7 + (s.light - 0.5) * 0.3;
    } else {
      const lobed = clouds.length > 0 && rnd() < 0.86;
      const clumped = lobed || (!clouds.length && clumps.length > 0 && rnd() < 0.62);
      const pool = lobed ? clouds : clumped ? clumps : tips;
      const s = pool[Math.floor(rnd() * pool.length)];
      const radius = clumped ? s.r : scatter * (s.hanging ? 0.45 : 0.9);
      // 少數花瓣飛散在外，讓輪廓毛茸茸的
      const stray = rnd() < 0.05 ? 2.2 : 1;
      const r = radius * Math.cbrt(rnd()) * stray;
      const a = rnd() * Math.PI * 2;
      const v = rnd() * 2 - 1;
      const h = Math.sqrt(1 - v * v);
      x = s.p.x + Math.cos(a) * h * r;
      y = s.p.y + v * r * 0.8;
      z = s.p.z + Math.sin(a) * h * r;
      born = s.t * 0.6 + rnd() * 0.4;
      shade = clumped ? s.light * 0.7 + v * 0.2 + 0.1 : 0.3;
    }
    position.set([x, y, z], i * 3);
    birth[i] = born;
    tone[i] = Math.min(1, Math.max(0, shade + (rnd() - 0.5) * 0.7)); // 深淺交錯
    size[i] = 0.55 + rnd() * 0.85;
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(position, 3));
  g.setAttribute('aBirth', new THREE.BufferAttribute(birth, 1));
  g.setAttribute('aTone', new THREE.BufferAttribute(tone, 1));
  g.setAttribute('aSize', new THREE.BufferAttribute(size, 1));
  return g;
}
