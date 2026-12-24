// 光影引擎測試：倒影、體積光、運鏡、律動、自動降載與巔峰模式。
import { createRequire } from 'node:module';
import { serve } from '../server.js';

const { chromium, devices } = createRequire(import.meta.url)('playwright');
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
  page.on('console', (m) => m.type() === 'error' && errors.push(m.text().slice(0, 500)));
  await page.goto(url);
  await page.waitForFunction(() => window.sakura?.vfx);
  await page.click('#start-quiet');
  return { context, page, errors };
}

const { context, page, errors } = await open({ viewport: { width: 760, height: 720 } });
await page.evaluate(() => {
  const { world } = window.sakura;
  world.load.auto = false;
  world.setBackdrop('fuji');
  world.setPaused(true);
  world.state.growth = 1;
});
await wait(500);
/** 暫停狀態下比較開關前後的畫面，分上下半部 */
const diff = (key) => page.evaluate(async (key) => {
  const { world } = window.sakura;
  const frames = () => new Promise((r) => { let n = 4; const f = () => (--n ? requestAnimationFrame(f) : r()); requestAnimationFrame(f); });
  const shot = () => { const c = Object.assign(document.createElement('canvas'), { width: 160, height: 150 }); world.capture(c); return c.getContext('2d').getImageData(0, 0, 160, 150).data; };
  await frames(); const a = shot();
  world.setCinema(key, true); await frames(); const b = shot();
  world.setCinema(key, false); await frames(); const c = shot();
  const part = (x, y, from, to) => { let n = 0; for (let i = from * 640; i < to * 640; i += 4) if (Math.abs(x[i] - y[i]) + Math.abs(x[i + 1] - y[i + 1]) + Math.abs(x[i + 2] - y[i + 2]) > 18) n++; return n / ((to - from) * 160); };
  return { top: part(a, b, 0, 60), bottom: part(a, b, 100, 150), restored: part(a, c, 0, 150) };
}, key);
const m = await diff('mirror');
check(m.bottom > 0.3 && m.top < 0.02 && m.restored < 0.01, '倒影只改變水面，關閉後完全還原', JSON.stringify(m));
const r = await diff('rays');
check(r.top > 0.1 && r.restored < 0.01, '體積光照亮天空側，關閉後完全還原', JSON.stringify(r));

const memory = () => page.evaluate(() => ({ ...window.sakura.world.renderer.info.memory }));
const m0 = await memory();
await page.evaluate(async () => { for (let i = 0; i < 12; i++) for (const k of ['mirror', 'rays', 'camera', 'beat']) window.sakura.world.setCinema(k, i % 2 === 0); await new Promise((r) => setTimeout(r, 400)); });
const m1 = await memory();
check(m1.geometries <= m0.geometries && m1.textures <= m0.textures, '反覆開關不累積資源', `${m0.textures} → ${m1.textures}`);

// 節拍：餵入假的低頻脈衝
const beat = await page.evaluate(async () => {
  const { world } = window.sakura;
  world.setPaused(false);
  let loud = false;
  world.setSpectrum(() => new Uint8Array(1024).fill(loud ? 220 : 40));
  world.setCinema('beat', true);
  const uniform = () => { let v = 0; world.scene.traverse((o) => { if (o.material?.uniforms?.uBeat) v = Math.max(v, o.material.uniforms.uBeat.value); }); return v; };
  await new Promise((r) => setTimeout(r, 1800));
  const quiet = uniform();
  loud = true;
  let peak = 0;
  for (let i = 0; i < 15; i++) { await new Promise((r) => setTimeout(r, 40)); peak = Math.max(peak, uniform()); }
  world.setCinema('beat', false);
  return { quiet, peak };
});
check(beat.peak > beat.quiet + 0.4, '律動跟著音樂低頻變化', JSON.stringify(beat));

// 巔峰模式
await page.click('[data-panel="vfx"]');
await page.locator('.fx[data-id="spores"] .on').click();
await page.click('#peak');
let s = await page.evaluate(() => ({ c: window.sakura.world.cinema, n: window.sakura.vfx.live.size, panel: !!document.querySelector('.panel.open'), g: window.sakura.world.state.growth }));
check(Object.values(s.c).every(Boolean) && s.n >= 12 && !s.panel && s.g < 0.7, '巔峰模式：四項全開、收起面板、從開花開場', JSON.stringify(s));
await page.evaluate(() => { window.sakura.world.state.growth = 1; window.sakura.world.seekShot(0); });
await wait(300);
const y = () => page.evaluate(() => window.sakura.world.camera.position.toArray());
const p0 = await y();
await page.evaluate(() => window.sakura.world.seekShot(34));
await wait(400);
const p1 = await y();
check(p1[1] - p0[1] > 3 && p0[1] >= 0.45, '運鏡從水面升到高空，鏡頭不會入水', `${p0[1].toFixed(1)} → ${p1[1].toFixed(1)}`);
await wait(4300);
check(await page.evaluate(() => document.body.classList.contains('idle')), '沒操作時介面淡出');
await page.mouse.move(200, 200);
await page.mouse.down(); await page.mouse.move(330, 200, { steps: 4 }); await page.mouse.up();
check(!(await page.evaluate(() => document.body.classList.contains('idle'))), '一操作介面就回來');
await page.waitForFunction(() => window.sakura.world.camera.position.y < 7, null, { timeout: 8000 }).then(() => check(true, '拖曳時運鏡讓出控制權'), () => check(false, '拖曳時運鏡讓出控制權'));

await page.reload();
await page.waitForFunction(() => window.sakura?.vfx);
check(await page.evaluate(() => Object.values(window.sakura.world.cinema).every(Boolean)), '重新整理後記住光影設定');
await page.click('#start-quiet');
await page.click('[data-panel="vfx"]');
await page.click('#vfx-off');
s = await page.evaluate(() => ({ c: window.sakura.world.cinema, n: window.sakura.vfx.live.size }));
check(!Object.values(s.c).some(Boolean) && s.n === 0, '一鍵關閉包含光影引擎');
await page.locator('.fx[data-id="spores"] .on').click();
await page.click('#peak');
await page.click('[data-panel="vfx"]');
await page.click('#peak');
check((await page.evaluate(() => [...window.sakura.vfx.active].join())) === 'spores', '結束巔峰模式回到原本的特效');
check(errors.length === 0, '電腦版沒有錯誤', errors.slice(0, 2).join(' | '));
await context.close();

// 直式與橫式來回切換，背景排版要跟著換、不可殘留
const turn = await open({ viewport: { width: 390, height: 700 } });
const rotated = await turn.page.evaluate(() => { const w = window.sakura.world; w.load.auto = false; w.setPaused(true); w.state.growth = 1; return true; });
const layout = () => turn.page.evaluate(async () => {
  const { world } = window.sakura;
  const out = {};
  for (const id of ['moon', 'fuji', 'china', 'taiwan', 'castle', 'island', 'desert', 'city', 'forest', 'torii', 'aurora']) {
    world.setBackdrop(id);
    await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)));
    const list = [];
    world.scene.traverseVisible((o) => { if (o.isGroup) list.push(...o.position.toArray(), ...o.scale.toArray()); });
    out[id] = list.map((v) => v.toFixed(2)).join();
  }
  return out;
});
const upright = await layout();
await turn.page.setViewportSize({ width: 700, height: 390 }); await wait(300);
const flat = await layout();
await turn.page.setViewportSize({ width: 390, height: 700 }); await wait(300);
const again = await layout();
const ids = Object.keys(upright);
check(rotated && ids.every((id) => upright[id] !== flat[id] && upright[id] === again[id]), '11 種背景直式與橫式各有排版，轉回來不殘留', ids.filter((id) => upright[id] === flat[id] || upright[id] !== again[id]).join());
await turn.context.close();

const phone = await open({ ...devices['iPhone 13'] });
await phone.page.click('[data-panel="vfx"]');
await phone.page.click('#peak');
// 軟體渲染很慢，正好驗證自動降載
await phone.page.waitForFunction(() => window.sakura.world.load.level > 0, null, { timeout: 30000 }).then(() => check(true, '畫面偏慢時自動降低解析度'), () => check(false, '畫面偏慢時自動降低解析度'));
check(phone.errors.length === 0, '手機版沒有錯誤', phone.errors.slice(0, 2).join(' | '));
await browser.close();
server.close();
console.log(failed ? `\n${failed} 項失敗` : '\n全部通過');
process.exit(failed ? 1 : 0);
