import test from 'node:test';
import assert from 'node:assert/strict';
import { EFFECTS, CATEGORIES, byId } from '../src/vfx/catalog.js';
import { PARTICLES, SHAPES } from '../src/vfx/particles.js';
import { SCREEN } from '../src/vfx/screen.js';
import { THEMES, COMBOS } from '../src/vfx/presets.js';
import { readFileSync } from 'node:fs';

const objectIds = [...readFileSync(new URL('../src/vfx/objects.js', import.meta.url), 'utf8')
  .split('export const OBJECTS = {')[1].matchAll(/^ {2}(\w+):/gm)].map((m) => m[1]);
const sceneIds = ['bloom', 'dolly'];

test('特效資料庫共 86 種、分 12 類、id 與名稱不重複', () => {
  assert.equal(EFFECTS.length, 86);
  assert.equal(CATEGORIES.length, 12);
  assert.equal(new Set(EFFECTS.map((e) => e.id)).size, 86);
  assert.equal(new Set(EFFECTS.map((e) => e.name)).size, 86);
  for (const c of CATEGORIES) assert.ok(EFFECTS.filter((e) => e.category === c.id).length >= 7, c.name);
});
test('每一種特效恰好有一個實作', () => {
  const all = [...Object.keys(PARTICLES), ...Object.keys(SCREEN), ...objectIds, ...sceneIds];
  assert.deepEqual([...all].sort(), EFFECTS.map((e) => e.id).sort());
});
test('粒子與後製特效的公式彼此不同，形狀都存在', () => {
  assert.equal(new Set(Object.values(PARTICLES).map((p) => p.move)).size, Object.keys(PARTICLES).length);
  assert.equal(new Set(Object.values(SCREEN)).size, Object.keys(SCREEN).length);
  for (const p of Object.values(PARTICLES)) assert.ok(SHAPES[p.shape], p.shape);
});
test('五種主題與四種組合只引用存在的特效', () => {
  assert.equal(THEMES.length, 5);
  assert.equal(COMBOS.length, 4);
  for (const preset of [...THEMES, ...COMBOS]) for (const id of preset.effects) assert.ok(byId[id], `${preset.name}: ${id}`);
});
