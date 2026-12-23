// 端對端測試：真瀏覽器量測實際音訊訊號。需要 Playwright + Chromium。
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';
import { serve } from '../server.js';

const { chromium, devices } = createRequire(import.meta.url)('playwright');
const out = new URL('../test-output/', import.meta.url).pathname;
mkdirSync(out, { recursive: true });

const server = await serve(0);
const url = `http://localhost:${server.address().port}/`;
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
let failed = 0;
const check = (ok, name, detail = '') => { if (!ok) failed++; console.log(`${ok ? '✓' : '✗'} ${name}${detail ? `（${detail}）` : ''}`); };
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

async function open(options) {
  const context = await browser.newContext(options);
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => m.type() === 'error' && errors.push(m.text()));
  page.on('requestfailed', (r) => errors.push(`request failed ${r.url()}`));
  await page.goto(url);
  await page.waitForFunction(() => window.sakura);
  return { context, page, errors };
}

/** 主輸出在一段時間內的最大 RMS */
const level = (page, ms = 800) => page.evaluate(async (ms) => {
  const a = window.sakura.audio.analyser;
  const data = new Float32Array(a.fftSize);
  let max = 0;
  for (let t = 0; t < ms; t += 40) {
    await new Promise((r) => setTimeout(r, 40));
    a.getFloatTimeDomainData(data);
    max = Math.max(max, Math.sqrt(data.reduce((s, v) => s + v * v, 0) / data.length));
  }
  return max;
}, ms);
const state = (page) => page.evaluate(() => {
  const { audio, world } = window.sakura;
  return { ...audio.getState(), ctx: audio.ctx?.state ?? null, decks: (audio.deck ? 1 : 0) + audio.retiring.length,
    layers: [...audio.layers.keys()].sort(), dying: audio.dyingLayers.length,
    growth: world?.state.growth, frozen: world?.state.paused, webgl: !!world };
});

/* ---------- 電腦版 ---------- */
const { context, page, errors } = await open({ viewport: { width: 1280, height: 800 } });
let s = await state(page);
check(s.webgl, '3D 場景建立成功');
check(s.ctx === null && !s.playing, '使用者操作前沒有建立音訊、沒有自動播放');

await page.click('#start-sound');
await wait(2000);
s = await state(page);
check(s.ctx === 'running' && s.playing, '按下開始後播放', s.ctx);
await page.screenshot({ path: `${out}desktop-clean.png` });
await page.click('[data-panel="garden"]');
await page.click('[data-panel="player"]');
let v = await level(page);
check(v > 0.005, '主輸出有聲音訊號', v.toFixed(4));
check(s.position > 1, '播放進度前進', s.position.toFixed(1));
await page.screenshot({ path: `${out}desktop-growing.png` });

await page.click('#play');
const at = (await state(page)).position;
const g0 = (await state(page)).growth;
await wait(800);
s = await state(page);
check(!s.playing && Math.abs(s.position - at) < 0.05, '暫停後進度停住');
check(s.growth > g0, '音樂暫停時 3D 動畫繼續');
await page.click('#play');
await wait(600);
s = await state(page);
check(s.playing && s.position > at && s.position < at + 2, '繼續播放接回原位置', `${at.toFixed(1)}→${s.position.toFixed(1)}`);

await page.click('#freeze');
const g1 = (await state(page)).growth;
const p1 = (await state(page)).position;
await wait(800);
s = await state(page);
check(s.frozen && s.growth === g1 && s.position > p1, '動畫暫停時音樂繼續');
await page.click('#freeze');

await page.click('#next');
check((await state(page)).trackId === 'piano-2', '下一首');
await page.click('#prev');
check((await state(page)).trackId === 'piano-1', '上一首');
for (let i = 0; i < 25; i++) await page.click('#next');
check((await state(page)).decks <= 2, '快速連點下一首不會疊加音源');
await wait(2000);
s = await state(page);
check(s.decks === 1 && s.playing, '淡出結束後只剩一個音樂聲部', `${s.decks}`);

for (const c of ['piano', 'zen', 'forest', 'pure', 'nature', 'night']) {
  await page.click(`[data-category="${c}"]`);
  await wait(1900);
  s = await state(page);
  v = await level(page, 1200);
  check(s.track.category === c && v > 0.003, `分類「${c}」可播放`, v.toFixed(4));
}

const seekEnd = () => page.evaluate(() => window.sakura.audio.seek(999));
await page.evaluate(() => { const a = window.sakura.audio; a.setTrack('piano-1'); a.setLoop('one'); });
await seekEnd(); await wait(700);
s = await state(page);
check(s.playing && s.trackId === 'piano-1' && s.position < 2, '單曲循環');
await page.evaluate(() => { const a = window.sakura.audio; a.setTrack('night-2'); a.setLoop('all'); });
await seekEnd(); await wait(700);
s = await state(page);
check(s.playing && s.trackId === 'piano-1', '全部循環：最後一首接回第一首');
await page.evaluate(() => { const a = window.sakura.audio; a.setTrack('night-2'); a.setLoop('off'); });
await seekEnd(); await wait(700);
s = await state(page);
check(!s.playing && s.position === 0, '不循環：最後一首播完停止');
await page.evaluate(() => { const a = window.sakura.audio; a.setLoop('all'); a.setTrack('piano-1'); a.setShuffle(true); });
await page.click('#next');
check((await state(page)).trackId !== 'piano-1', '隨機播放');
await page.evaluate(() => window.sakura.audio.setShuffle(false));
await page.click('#play');

const setSlider = (sel, value) => page.$eval(sel, (el, value) => { el.value = value; el.dispatchEvent(new Event('input', { bubbles: true })); }, value);
await wait(2000);
await setSlider('[data-volume="ambient"]', 0);
await wait(300);
const loud = await level(page, 3000);
await setSlider('[data-volume="music"]', 10);
await wait(3000);
const soft = await level(page, 3000);
check(soft < loud * 0.6, '音樂音量調整有效', `${loud.toFixed(4)}→${soft.toFixed(4)}`);
await setSlider('[data-volume="music"]', 60);
await setSlider('[data-volume="ambient"]', 50);

for (const id of ['wind', 'leaves', 'birds', 'insects', 'stream', 'rain', 'snow', 'waves']) {
  if (!(await state(page)).layers.includes(id)) await page.click(`[data-ambience="${id}"]`);
}
await wait(2000);
s = await state(page);
check(s.layers.length === 8, '八種環境音同時混合');
for (let i = 0; i < 12; i++) await page.click('[data-ambience="rain"]');
await wait(2000);
s = await state(page);
check(s.layers.length === 8 && s.dying === 0, '重複開關同一環境音不會疊加');
const peak = await level(page, 3000);
check(peak < 0.5, '全部一起播放不會過大聲', peak.toFixed(3));

await page.click('#mute'); await wait(500);
v = await level(page);
check(v < 0.0005, '全部靜音', v.toFixed(5));
await page.click('#mute'); await wait(500);
check((await level(page)) > 0.005, '解除靜音');

await page.click('#on-ambient'); await wait(2000);
s = await state(page);
check(s.layers.length === 0 && s.dying === 0 && s.playing, '關閉環境音不影響音樂');
await page.click('#on-ambient');
check((await state(page)).layers.length === 8, '重新開啟環境音');
await page.click('#on-music'); await wait(600);
s = await state(page);
check(!s.playing && s.layers.length === 8, '關閉背景音樂不影響環境音');
await page.click('#on-music');
check((await state(page)).playing, '重新開啟背景音樂');

await wait(2600);
const fired = await page.evaluate(async () => {
  const a = window.sakura.audio;
  const names = ['sprout', 'branch', 'leaf', 'bloom', 'petal', 'windUp', 'click', 'switchPlant'];
  const first = names.map((n) => a.playSfx(n, 'sakura'));
  return { first: first.every(Boolean), repeat: a.playSfx('click') || a.playSfx('petal') };
});
check(fired.first && !fired.repeat, '八種互動音效可觸發，且有最短間隔');

// 介面操作是否真的觸發音效
await page.evaluate(() => {
  const a = window.sakura.audio;
  window.log = [];
  const original = a.playSfx.bind(a);
  a.playSfx = (n, p) => { window.log.push(`${n}:${p}`); return original(n, p); };
});
await page.click('#plants [data-id="maple"]');
await page.evaluate(() => window.sakura.world.setGrowth(0.7));
await wait(1500);
await page.mouse.click(640, 420);
await setSlider('#wind', 90);
await page.evaluate(() => window.sakura.world.setGrowth(0.015));
await wait(600);
const log = await page.evaluate(() => window.log);
for (const n of ['switchPlant', 'click', 'windUp', 'sprout']) check(log.includes(`${n}:maple`), `介面觸發音效 ${n}`);

for (const id of ['umbrella', 'weeping', 'tall', 'round']) {
  await page.click(`#forms [data-id="${id}"]`);
  check(await page.evaluate((id) => window.sakura.world.state.form === id, id), `樹形切換：${id}`);
}
for (const id of ['crimson', 'moon', 'violet', 'gold', 'aurora', 'snow', 'natural']) {
  await page.click(`#styles [data-id="${id}"]`);
  check(await page.evaluate((id) => window.sakura.world.state.style === id, id), `光色切換：${id}`);
}

for (const id of ['moon', 'fuji', 'china', 'taiwan', 'castle', 'island', 'desert', 'city', 'forest', 'torii', 'aurora', 'stars']) {
  await page.click(`#backdrops [data-id="${id}"]`);
  check(await page.evaluate((id) => window.sakura.world.state.backdrop === id, id), `背景切換：${id}`);
}
for (const id of ['wisteria', 'ginkgo', 'pine', 'willow', 'plum', 'bamboo', 'sakura', 'maple']) {
  await page.click(`#plants [data-id="${id}"]`);
  await page.evaluate(() => window.sakura.world.setGrowth(0.95));
  await wait(500);
  check(await page.evaluate((id) => window.sakura.world.state.kind === id, id), `植物切換：${id}`);
}

const expected = { summer: ['forest-1', 'birds,insects,leaves'], autumn: ['piano-2', 'leaves,wind'], winter: ['pure-2', 'snow,wind'], spring: ['piano-1', 'birds,wind'] };
for (const [season, [track, layers]] of Object.entries(expected)) {
  await page.click(`#seasons [data-id="${season}"]`);
  s = await state(page);
  check(s.trackId === track && s.layers.join() === layers, `場景同步：${season}`);
}
await page.click('#night');
s = await state(page);
check(s.trackId === 'night-1' && s.layers.join() === 'insects,wind', '場景同步：夜晚');
await page.click('#night');
await page.click('#auto');
await page.click('#seasons [data-id="winter"]');
check((await state(page)).trackId === 'piano-1', '關閉自動切換後不換曲');

await page.evaluate(() => window.sakura.audio.setAuto(false));
const shot = async (name, growth, wait_ = 900) => {
  await page.evaluate((g) => { window.sakura.world.setPaused(false); window.sakura.world.setGrowth(g); }, growth);
  await wait(wait_);
  await page.screenshot({ path: `${out}${name}.png` });
};
const closePanels = async () => { for (const n of ['garden', 'player']) await page.click(`[data-panel="${n}"]`); };
const pick = async (sel) => { await closePanels(); await page.click(sel); await closePanels(); };
if (await page.$eval('#plants [data-id="sakura"]', (b) => b.getAttribute('aria-pressed') !== 'true')) await page.click('#plants [data-id="sakura"]');
await page.click('#seasons [data-id="spring"]');
await closePanels();
for (const [name, g] of [['s1-sprout', 0.08], ['s2-skeleton', 0.34], ['s3-wood', 0.48], ['s4-blossom', 0.72], ['s5-petals', 0.97]]) await shot(name, g);
for (const [id, season] of [['plum', 'winter'], ['maple', 'autumn'], ['bamboo', 'summer']]) {
  await closePanels();
  await page.click(`#plants [data-id="${id}"]`);
  await page.click(`#seasons [data-id="${season}"]`);
  await closePanels();
  await shot(id, 0.97);
}
await closePanels();
await setSlider('[data-volume="master"]', 33);
await page.reload();
await page.waitForFunction(() => window.sakura);
s = await state(page);
check(s.volume.master === 0.33 && !s.auto && !s.playing && s.ctx === null, '重新整理後保留設定且不自動播放');
check(errors.length === 0, '電腦版沒有 JavaScript 錯誤', errors.slice(0, 3).join(' | '));

/* ---------- 離線算圖：每一首、每個環境音、每個音效 ---------- */
const results = await page.evaluate(async () => {
  const [{ TRACKS, AMBIENCE, SFX, PLANTS }, { compose }, synth, { createLayer }, { renderSfx }] = await Promise.all(
    ['data', 'compose', 'synth', 'ambience', 'sfx'].map((m) => import(`./src/audio/${m}.js`)));
  const render = async (seconds, build) => {
    const ctx = new OfflineAudioContext(1, 22050 * seconds, 22050);
    build(ctx);
    const d = (await ctx.startRendering()).getChannelData(0);
    let peak = 0, sum = 0;
    for (const v of d) { peak = Math.max(peak, Math.abs(v)); sum += v * v; }
    return { peak, rms: Math.sqrt(sum / d.length) };
  };
  const list = [];
  for (const t of TRACKS) {
    const score = compose(t);
    list.push({ name: `曲目 ${t.name}`, ...await render(Math.ceil(score.duration), (ctx) => {
      for (const e of score.events) synth.playNote(ctx, ctx.destination, e.inst, e.midi, e.t, e.dur, e.vel);
    }) });
  }
  for (const a of AMBIENCE) {
    list.push({ name: `環境音 ${a.name}`, ...await render(10, (ctx) => {
      const layer = createLayer(ctx, a.id, ctx.destination);
      layer.out.gain.value = 1;
      layer.tick(0, 10);
    }) });
  }
  for (const n of SFX) for (const p of PLANTS) {
    list.push({ name: `音效 ${n}/${p.name}`, ...await render(3, (ctx) => renderSfx(ctx, ctx.destination, n, p.id, 0.01)) });
  }
  return list;
});
const bad = results.filter((r) => !(r.rms > 0.0005 && r.peak <= 1));
check(bad.length === 0, `離線算圖 ${results.length} 項皆有聲音且不破音`, bad.map((b) => `${b.name} peak=${b.peak.toFixed(2)} rms=${b.rms.toFixed(5)}`).join('; '));
for (const r of results.filter((x) => !x.name.startsWith('音效'))) console.log(`    ${r.name}: rms ${r.rms.toFixed(3)} peak ${r.peak.toFixed(2)}`);
await context.close();

/* ---------- 手機模擬 ---------- */
for (const device of ['iPhone 13', 'Pixel 7']) {
  const { defaultBrowserType, ...options } = devices[device];
  const m = await open(options);
  await m.page.screenshot({ path: `${out}${device.replace(' ', '')}-welcome.png` });
  await m.page.tap('#start-sound');
  await wait(2000);
  check((await state(m.page)).playing && (await level(m.page)) > 0.005, `${device}：觸控後有聲音`);
  await m.page.tap('[data-panel="player"]');
  await m.page.tap('#next');
  check((await state(m.page)).trackId === 'piano-2', `${device}：播放器可操作`);
  await m.page.screenshot({ path: `${out}${device.replace(' ', '')}-player.png` });
  const overflow = await m.page.evaluate(() => {
    const p = document.getElementById('player');
    return p.scrollWidth - p.clientWidth;
  });
  check(overflow <= 0, `${device}：面板沒有橫向超出`, `${overflow}px`);
  await m.page.tap('[data-panel="garden"]');
  await m.page.screenshot({ path: `${out}${device.replace(' ', '')}-garden.png` });
  check(m.errors.length === 0, `${device}：沒有 JavaScript 錯誤`, m.errors.join(' | '));
  await m.context.close();
}

/* ---------- 安靜進入 ---------- */
const q = await open({});
await q.page.click('#start-quiet');
s = await state(q.page);
check(s.ctx === null && s.muted && !s.playing, '安靜瀏覽不建立音訊');
await q.page.evaluate(() => { const a = window.sakura.audio; a.setEnabled('music', false); a.setEnabled('ambient', false); });
await q.page.reload();
await q.page.waitForFunction(() => window.sakura);
await q.page.click('#start-sound');
await wait(500);
s = await state(q.page);
check(!s.playing && !s.enabled.music && !s.enabled.ambient && s.layers.length === 0, '按「開始」尊重先前關閉的開關');
await q.context.close();

await browser.close();
server.close();
console.log(failed ? `\n${failed} 項失敗` : '\n全部通過');
process.exit(failed ? 1 : 0);
