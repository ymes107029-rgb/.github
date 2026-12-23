// 特效端對端測試：86 種逐一渲染，量測畫面是否真的改變、彼此是否不同、資源是否釋放。
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';
import { serve } from '../server.js';
import { EFFECTS } from '../src/vfx/catalog.js';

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
  page.setDefaultTimeout(60000);
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => ['error', 'warning'].includes(m.type()) && /error|shader|THREE/i.test(m.text()) && errors.push(m.text().slice(0, 600)));
  await page.goto(url);
  await page.waitForFunction(() => window.sakura?.vfx);
  await page.click('#start-quiet');
  return { context, page, errors };
}

const { context, page, errors } = await open({ viewport: { width: 640, height: 430 } });
await page.evaluate(() => window.sakura.world.setPaused(true));

// 1. 每種特效畫一張，與「沒有特效」比較像素
const result = await page.evaluate(async (ids) => {
  const { vfx, world } = window.sakura;
  const make = () => Object.assign(document.createElement('canvas'), { width: 192, height: 128 });
  const pixels = (c) => c.getContext('2d').getImageData(0, 0, c.width, c.height).data;
  const base = pixels(world.capture(make()));
  const again = pixels(world.capture(make()));
  const diff = (a, b) => { let n = 0; for (let i = 0; i < a.length; i += 4) if (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2]) > 24) n++; return n / (a.length / 4); };
  const images = ids.map((id) => { const c = make(); vfx.thumbnail(id, c); return { id, data: pixels(c), url: c.toDataURL() }; });
  const rows = images.map((a) => {
    let nearest = 1; let twin = '';
    for (const b of images) if (a !== b) { const d = diff(a.data, b.data); if (d < nearest) { nearest = d; twin = b.id; } }
    return { id: a.id, changed: diff(base, a.data), nearest, twin, url: a.url };
  });
  return { noise: diff(base, again), rows };
}, EFFECTS.map((e) => e.id));
check(errors.length === 0, '沒有著色器或程式錯誤', errors.slice(0, 3).join(' | '));
const invisible = result.rows.filter((r) => r.changed <= Math.max(0.004, result.noise * 1.5));
check(invisible.length === 0, `${result.rows.length} 種特效都實際改變畫面`, invisible.map((r) => `${r.id}:${r.changed.toFixed(4)}`).join(' ') || `基準雜訊 ${result.noise.toFixed(4)}`);
const twins = result.rows.filter((r) => r.nearest < 0.002);
check(twins.length === 0, '沒有兩種特效畫面相同', twins.map((r) => `${r.id}=${r.twin}`).join(' '));
const sheet = await context.newPage();
await sheet.setViewportSize({ width: 1580, height: 900 });
await sheet.setContent(`<body style="margin:0;background:#333;color:#fff;font:13px sans-serif;display:flex;flex-wrap:wrap;gap:4px">${result.rows.map((r) => `<figure style="margin:0;width:192px"><img src="${r.url}"><figcaption>${EFFECTS.find((e) => e.id === r.id).name}</figcaption></figure>`).join('')}</body>`);
await sheet.screenshot({ path: `${out}vfx-sheet.png`, fullPage: true });
await sheet.close();

// 2. 反覆開關全部特效，GPU 資源不可持續增加
const memory = () => page.evaluate(() => { const m = window.sakura.world.renderer.info.memory; return { g: m.geometries, t: m.textures }; });
const cycle = () => page.evaluate(async (ids) => {
  const { vfx } = window.sakura;
  for (let i = 0; i < ids.length; i += 8) { vfx.setActive(ids.slice(i, i + 8)); await new Promise((r) => setTimeout(r, 200)); }
  vfx.disableAll();
  await new Promise((r) => setTimeout(r, 400));
}, EFFECTS.map((e) => e.id));
await cycle(); const first = await memory();
await cycle(); await cycle(); const third = await memory();
check(third.g <= first.g && third.t <= first.t, '反覆開關後資源沒有增加', `${first.g}/${first.t} → ${third.g}/${third.t}`);
await page.evaluate((ids) => window.sakura.vfx.setActive(ids), EFFECTS.map((e) => e.id));
await wait(2000);
const many = await page.evaluate(() => window.sakura.vfx.particleCount);
check(many <= 24000, '全部同時開啟時粒子有上限', `${many}`);

// 3. 介面操作
await page.evaluate(() => { window.sakura.vfx.disableAll(); window.sakura.world.setPaused(false); });
await page.setViewportSize({ width: 960, height: 640 });
await page.click('[data-panel="vfx"]');
check(await page.locator('#vfx .fx').count() === 8, '分類列出特效卡片');
await page.waitForFunction(() => [...document.querySelectorAll('#vfx .thumb')].every((c) => c.dataset.ready), null, { timeout: 90000 });
check(true, '縮圖已用實際畫面產生');
const card = page.locator('.fx[data-id="stardust"]');
await card.locator('.on').click();
check(await page.evaluate(() => window.sakura.vfx.isOn('stardust')), '開啟按鈕');
await card.locator('.tune').click();
await card.locator('input[data-key="intensity"]').fill('1.7');
await card.locator('input[data-key="speed"]').fill('2');
await card.locator('input[type="color"]').fill('#ff0000');
const p = await page.evaluate(() => window.sakura.vfx.get('stardust'));
check(p.intensity === 1.7 && p.speed === 2 && p.color === '#ff0000', '強度、速度、顏色可調整', JSON.stringify(p));
await card.locator('.off').click();
check(!(await page.evaluate(() => window.sakura.vfx.isOn('stardust'))), '關閉按鈕');
await card.locator('.on').click();
await page.locator('.fx[data-id="vortex"] .see').click();
let live = await page.evaluate(() => [...window.sakura.vfx.live.keys()]);
check(live.join() === 'vortex', '單獨預覽只顯示一種', live.join());
await page.screenshot({ path: `${out}vfx-preview.png` });
await page.click('#end-preview');
live = await page.evaluate(() => [...window.sakura.vfx.live.keys()]);
check(live.join() === 'stardust', '結束預覽回到組合', live.join());

await page.evaluate(() => { window.sakura.world.state.growth = 1; });
for (const name of ['粉色夢幻', '魔法森林', '星空宇宙', '冰雪水晶', '黃金森林']) {
  await page.click(`#themes button:has-text("${name}")`);
  await wait(3000);
  const s = await page.evaluate(() => ({ fx: window.sakura.vfx.live.size, track: window.sakura.audio.getState().trackId }));
  check(s.fx >= 6 && await page.evaluate(() => window.sakura.world.state.growth) === 1, `主題 ${name}（保留生長進度）`, `${s.fx} 種特效、曲目 ${s.track}`);
  await page.screenshot({ path: `${out}theme-${name}.png` });
}
await page.click('#ultimate');
await wait(3000);
const ult = await page.evaluate(() => ({ n: window.sakura.vfx.live.size, plant: window.sakura.world.state.plant ?? window.sakura.world.state.kind, bloom: window.sakura.vfx.get('bloom').intensity, small: window.sakura.world.small, p: window.sakura.vfx.particleCount }));
check(ult.n === (ult.small ? 18 : 22) && ult.bloom === 0.25 && ult.p <= 24000, '極致華麗：一鍵全開且強度分級', JSON.stringify(ult));
await page.screenshot({ path: `${out}ultimate.png` });
for (const [name, size] of [['櫻花樹', 4], ['魔法樹', 4], ['楓樹', 3], ['冰雪樹', 4]]) {
  await page.click(`#combos button:has-text("${name}")`);
  check(await page.evaluate(() => window.sakura.vfx.live.size) === size, `組合 ${name}`);
}
await page.click('#save-combo');
await page.click('#vfx-off');
check(await page.evaluate(() => window.sakura.vfx.live.size) === 0, '一鍵關閉全部');
await page.click('#vfx .mine button:has-text("我的組合 1")');
check(await page.evaluate(() => window.sakura.vfx.live.size) === 4, '可重新套用儲存的組合');
await page.locator('#auto-seconds').fill('4');
await page.click('#auto-play');
const a1 = await page.evaluate(() => [...window.sakura.vfx.active].join());
await wait(5500);
const a2 = await page.evaluate(() => [...window.sakura.vfx.active].join());
check(a1 !== a2, '自動播放依循環時間切換');
await page.click('#auto-play');
check(await page.evaluate(() => window.sakura.vfx.active.size) === 4, '停止後回到原本組合');

// 4. 點擊互動與旋轉
await page.click('[data-panel="vfx"]');
await page.evaluate(() => {
  const { vfx, world } = window.sakura;
  vfx.setActive(['tapCircle', 'flowerBurst', 'dragTrail']);
  world.setPlant('sakura');
  world.state.growth = 1;
  window.taps = [];
  const real = vfx.tap.bind(vfx);
  vfx.tap = (k, q) => { window.taps.push(k); real(k, q); };
});
await wait(2000);
await page.mouse.click(480, 260);
await page.mouse.click(760, 500);
await wait(600);
const taps = await page.evaluate(() => window.taps);
check(taps.includes('flower') && taps.includes('ground'), '點擊花朵與地面分別觸發', taps.join());
const yaw = await page.evaluate(() => window.sakura.world.yaw());
await page.mouse.move(300, 300);
await page.mouse.down();
await page.mouse.move(600, 340, { steps: 6 });
const trail = await page.evaluate(() => window.sakura.vfx.trailOn);
await page.mouse.up();
check(trail === 1 && Math.abs(await page.evaluate(() => window.sakura.world.yaw()) - yaw) > 0.3, '拖曳同時旋轉與產生光軌');
await page.reload();
await page.waitForFunction(() => window.sakura?.vfx);
check(await page.evaluate(() => window.sakura.vfx.active.size) === 3, '重新整理後記住特效設定');
check(errors.length === 0, '電腦版沒有錯誤', errors.slice(0, 3).join(' | '));
await context.close();

// 5. 手機模擬
const phone = await open({ ...devices['iPhone 13'] });
await phone.page.click('[data-panel="vfx"]');
await phone.page.click('#themes button:has-text("冰雪水晶")');
await wait(3000);
const m = await phone.page.evaluate(() => ({ q: window.sakura.vfx.quality, wide: document.documentElement.scrollWidth <= innerWidth }));
check(m.q < 1 && m.wide, '手機自動降低特效品質且版面不超出', `品質 ${m.q}`);
await phone.page.screenshot({ path: `${out}vfx-phone.png` });
check(phone.errors.length === 0, '手機版沒有錯誤', phone.errors.slice(0, 3).join(' | '));
await phone.context.close();

await browser.close();
server.close();
console.log(failed ? `\n${failed} 項失敗` : '\n全部通過');
process.exit(failed ? 1 : 0);
