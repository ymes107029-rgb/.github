import test from 'node:test';
import assert from 'node:assert/strict';
import { TRACKS, CATEGORIES, AMBIENCE, SCENES } from '../src/audio/data.js';
import { compose } from '../src/audio/compose.js';
import { stepTrack, afterEnd } from '../src/audio/playlist.js';
import { sanitize, loadSettings, saveSettings, DEFAULTS } from '../src/audio/settings.js';
import { crossed, stageName } from '../src/scene/growth.js';

const ids = ['a', 'b', 'c'];

test('上一首、下一首會頭尾相接', () => {
  assert.equal(stepTrack(ids, 'c', 1), 'a');
  assert.equal(stepTrack(ids, 'a', -1), 'c');
});
test('隨機播放不重複目前曲目，上一首回到歷史', () => {
  for (const r of [0, 0.5, 0.999]) assert.notEqual(stepTrack(ids, 'b', 1, { shuffle: true, random: () => r }), 'b');
  assert.equal(stepTrack(ids, 'b', -1, { shuffle: true, history: ['c', 'a'] }), 'a');
});
test('三種循環模式', () => {
  assert.equal(afterEnd(ids, 'b', 'one'), 'b');
  assert.equal(afterEnd(ids, 'c', 'all'), 'a');
  assert.equal(afterEnd(ids, 'c', 'off'), null);
  assert.equal(afterEnd(ids, 'a', 'off'), 'b');
});
test('每個分類都有曲目，樂譜可重現且互不相同', () => {
  for (const c of CATEGORIES) assert.ok(TRACKS.some((t) => t.category === c.id));
  const signatures = new Set();
  for (const t of TRACKS) {
    const s = compose(t);
    assert.deepEqual(s, compose(t));
    assert.ok(s.duration > 60 && s.events.length > 50);
    assert.ok(s.events.every((e) => e.t >= 0 && e.t < s.duration && Number.isFinite(e.midi) && e.vel > 0 && e.vel <= 1));
    signatures.add(JSON.stringify(s.events));
  }
  assert.equal(signatures.size, TRACKS.length);
});
test('場景推薦引用的曲目與環境音都存在', () => {
  for (const s of Object.values(SCENES)) {
    assert.ok(TRACKS.some((t) => t.id === s.track));
    for (const id of Object.keys(s.ambience)) assert.ok(AMBIENCE.some((a) => a.id === id));
  }
});
test('設定：壞資料回到預設、數值夾在範圍內', () => {
  assert.deepEqual(sanitize('x'), sanitize(null));
  const s = sanitize({ volume: { music: 9, sfx: -1, master: 'a' }, trackId: 'nope', loop: 'x', ambience: { rain: 2, zzz: 1 } });
  assert.equal(s.volume.music, 1);
  assert.equal(s.volume.sfx, 0);
  assert.equal(s.volume.master, DEFAULTS.volume.master);
  assert.equal(s.trackId, DEFAULTS.trackId);
  assert.deepEqual(s.ambience, { rain: 1 });
});
test('設定：儲存後可讀回；儲存空間壞掉不丟錯', () => {
  const map = new Map();
  const storage = { getItem: (k) => map.get(k) ?? null, setItem: (k, v) => map.set(k, v) };
  const s = sanitize({ muted: true, shuffle: true, ambience: {} });
  saveSettings(storage, s);
  assert.deepEqual(loadSettings(storage), s);
  const broken = { getItem() { throw new Error(); }, setItem() { throw new Error(); } };
  assert.doesNotThrow(() => saveSettings(broken, s));
  assert.deepEqual(loadSettings(broken), sanitize(null));
});
test('成長里程碑只觸發一次', () => {
  assert.deepEqual(crossed(0, 0.02).map((m) => m.sfx), ['sprout']);
  assert.deepEqual(crossed(0.02, 0.09), []);
  assert.equal(crossed(0, 1).length, 8);
  assert.equal(stageName(0), '骨架');
  assert.equal(stageName(1), '飄落');
});
