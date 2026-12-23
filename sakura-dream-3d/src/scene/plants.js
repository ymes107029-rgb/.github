import * as THREE from 'three';
import { mulberry32 } from '../audio/random.js';
import { span } from './growth.js';

const LOOK = {
  sakura: { bark: 0x6b4a3f, flower: 0xffc4d6, leaf: 0x7fbf6a, autumn: 0xd9824a, flowers: 1500, leaves: 450, spread: 0.75, lift: 0.55 },
  plum: { bark: 0x4a332d, flower: 0xf2557f, leaf: 0x6aa85c, autumn: 0xc9a13a, flowers: 700, leaves: 350, spread: 1.0, lift: 0.4 },
  maple: { bark: 0x5d4337, flower: 0xe8a04a, leaf: 0x8cc152, autumn: 0xd6361f, flowers: 120, leaves: 1600, spread: 0.85, lift: 0.5 },
  bamboo: { bark: 0x7fa650, flower: 0xf0e9b8, leaf: 0x6fb05a, autumn: 0xb5b04f, flowers: 90, leaves: 700 },
};

const UP = new THREE.Vector3(0, 1, 0);

function segment(parent, from, to, r0, r1, material, birth) {
  const dir = to.clone().sub(from);
  const len = dir.length();
  const geo = new THREE.CylinderGeometry(r1, r0, len, 7);
  geo.translate(0, len / 2, 0);
  const mesh = new THREE.Mesh(geo, material);
  mesh.position.copy(from);
  mesh.quaternion.setFromUnitVectors(UP, dir.normalize());
  mesh.userData.birth = birth;
  mesh.castShadow = true;
  parent.add(mesh);
  return mesh;
}

function petalGeometry(size) {
  const s = new THREE.Shape();
  s.moveTo(0, -size);
  s.quadraticCurveTo(size, -size * 0.2, size * 0.45, size * 0.9);
  s.lineTo(0, size * 0.55);
  s.lineTo(-size * 0.45, size * 0.9);
  s.quadraticCurveTo(-size, -size * 0.2, 0, -size);
  return new THREE.ShapeGeometry(s, 4);
}

export function createPlant(kind, seed = 7) {
  const look = LOOK[kind];
  const rnd = mulberry32(seed);
  const group = new THREE.Group();
  const barkMat = new THREE.MeshStandardMaterial({ color: look.bark, roughness: 0.9 });
  const branches = [];
  const tips = [];
  const jitter = (s) => new THREE.Vector3(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5).multiplyScalar(s);

  if (kind === 'bamboo') {
    for (let i = 0; i < 9; i++) {
      let p = new THREE.Vector3((rnd() - 0.5) * 2.6, 0, (rnd() - 0.5) * 2.6);
      const lean = new THREE.Vector3((rnd() - 0.5) * 0.08, 0, (rnd() - 0.5) * 0.08);
      const joints = 6 + Math.floor(rnd() * 3);
      const delay = rnd() * 0.06;
      for (let j = 0; j < joints; j++) {
        const q = p.clone().add(new THREE.Vector3(lean.x, 0.68, lean.z));
        branches.push(segment(group, p, q.clone().addScaledVector(UP, -0.03), 0.075, 0.068, barkMat, 0.06 + delay + j * 0.045));
        if (j > 2) for (let k = 0; k < 2; k++) tips.push(q.clone().add(jitter(1.1)));
        p = q;
      }
    }
  } else {
    const grow = (from, dir, len, radius, depth) => {
      const to = from.clone().addScaledVector(dir, len);
      branches.push(segment(group, from, to, radius, radius * 0.68, barkMat, 0.06 + depth * 0.085));
      if (depth >= 2) tips.push(to.clone(), from.clone().lerp(to, 0.6));
      if (depth >= 4) return;
      const count = depth === 0 ? 4 : 3;
      for (let i = 0; i < count; i++) {
        const a = (i / count) * Math.PI * 2 + rnd() * 1.5;
        const side = new THREE.Vector3(Math.cos(a), 0, Math.sin(a));
        const nd = dir.clone().multiplyScalar(look.lift).addScaledVector(side, look.spread).add(jitter(0.3));
        nd.y += 0.15;
        grow(from.clone().lerp(to, 0.75 + rnd() * 0.25), nd.normalize(), len * (0.72 + rnd() * 0.12), radius * 0.6, depth + 1);
      }
    };
    grow(new THREE.Vector3(), new THREE.Vector3(0.04, 1, 0).normalize(), 1.6, 0.22, 0);
  }

  const cloud = (count, geo, color, scatter, start, end) => {
    const mat = new THREE.MeshStandardMaterial({ color, side: THREE.DoubleSide, roughness: 0.7, emissive: color, emissiveIntensity: 0.12 });
    const mesh = new THREE.InstancedMesh(geo, mat, count);
    const items = [];
    for (let i = 0; i < count; i++) {
      const tip = tips[Math.floor(rnd() * tips.length)];
      items.push({
        pos: tip.clone().add(jitter(scatter)),
        rot: new THREE.Euler(rnd() * 3, rnd() * 6, rnd() * 3),
        scale: 0.7 + rnd() * 0.6,
        birth: start + rnd() * (end - start),
      });
      mesh.setColorAt(i, new THREE.Color().setScalar(0.85 + rnd() * 0.25));
    }
    mesh.frustumCulled = false;
    group.add(mesh);
    return { mesh, items };
  };

  const leafGeo = kind === 'maple' ? new THREE.CircleGeometry(0.11, 5) : new THREE.PlaneGeometry(0.2, 0.08);
  const leaves = cloud(look.leaves, leafGeo, look.leaf, 0.45, 0.46, 0.68);
  const flowers = cloud(look.flowers, petalGeometry(kind === 'plum' ? 0.065 : 0.075), look.flower, 0.5, 0.7, 0.94);

  const seedMesh = new THREE.Mesh(new THREE.SphereGeometry(0.16, 16, 12), new THREE.MeshStandardMaterial({ color: 0x8a6238 }));
  seedMesh.scale.set(1, 0.75, 1);
  seedMesh.position.y = 0.1;
  group.add(seedMesh);

  const dummy = new THREE.Object3D();
  function layout(cl, g, amount) {
    const visible = Math.floor(cl.items.length * amount);
    cl.items.forEach((it, i) => {
      const k = i < visible ? span(g, it.birth, it.birth + 0.06) : 0;
      dummy.position.copy(it.pos);
      dummy.rotation.copy(it.rot);
      dummy.scale.setScalar(k * it.scale);
      dummy.updateMatrix();
      cl.mesh.setMatrixAt(i, dummy.matrix);
    });
    cl.mesh.instanceMatrix.needsUpdate = true;
  }

  return {
    group,
    flowerColor: look.flower,
    autumnColor: look.autumn,
    update(g, season) {
      seedMesh.visible = g < 0.1;
      for (const b of branches) {
        const k = span(g, b.userData.birth, b.userData.birth + 0.14);
        b.visible = k > 0;
        b.scale.set(0.3 + 0.7 * k, k, 0.3 + 0.7 * k);
      }
      const leafAmount = season === 'winter' ? (kind === 'bamboo' ? 0.6 : 0.03) : 1;
      // 楓樹在秋天紅葉；梅花在冬天盛開
      const flowerAmount = season === 'spring' ? 1 : season === 'winter' ? (kind === 'plum' ? 1 : 0.02) : season === 'summer' ? 0.3 : 0.08;
      leaves.mesh.material.color.setHex(season === 'autumn' ? look.autumn : look.leaf);
      leaves.mesh.material.emissive.copy(leaves.mesh.material.color);
      layout(leaves, g, leafAmount);
      layout(flowers, g, flowerAmount);
    },
    dispose() {
      group.traverse((o) => { o.geometry?.dispose(); o.material?.dispose?.(); });
    },
  };
}
