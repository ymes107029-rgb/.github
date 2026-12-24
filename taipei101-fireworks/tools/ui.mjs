// 介面冒煙測試：開始、暫停、環繞、點擊發射、播放結束、重播
import fs from 'fs'; import { createRequire } from 'module'; import { serve } from './shot.mjs';
const { chromium, devices } = createRequire(import.meta.url)('playwright'); const [, , out, only] = process.argv; fs.mkdirSync(out, { recursive: true }); const s = await serve(); let bad = 0; const ok = (c, m) => { console.log(c ? 'PASS' : 'FAIL', m); if (!c) bad++; };
for (const [name, o] of [['phone', { viewport: { width: 390, height: 780 }, isMobile: true, hasTouch: true }], ['desk', { viewport: { width: 560, height: 340 } }]]) {
  if (only && only !== name) continue;
  const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] }), c = await b.newContext(o), p = await c.newPage(), errs = [];
  p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && !/ERR_|Failed to load/.test(m.text()) && errs.push(m.text()));
  await p.goto(`http://127.0.0.1:${s.address().port}/index.html`); await p.waitForSelector('#start:not([disabled])', { timeout: 120000 }); await p.screenshot({ path: `${out}/${name}-0.png` });
  await p.click('[data-q=high]'); ok(await p.evaluate(() => show.S.hq && show.S.level === 0), name + ' 切換高畫質'); await p.click('[data-q=auto]'); ok(await p.evaluate(() => !show.S.hq), name + ' 切回自動');
  await p.click('#start'); await p.waitForTimeout(2500); ok(await p.evaluate(() => show.S.playing && show.S.t > .5), name + ' 播放前進');
  await p.evaluate(() => { const k = document.getElementById('seek'); k.value = 27; k.dispatchEvent(new Event('input')); }); await p.waitForTimeout(1200); await p.click('#play', { force: true }); await p.waitForTimeout(500);
  const t = await p.evaluate(() => show.S.t); await p.waitForTimeout(800); ok(t > 26.9 && t === await p.evaluate(() => show.S.t), name + ' 跳轉與凍結');
  const W = o.viewport.width, H = o.viewport.height; await p.mouse.move(W / 2, H / 2); await p.mouse.down(); await p.mouse.move(W / 2 + 120, H / 2 + 20, { steps: 4 }); await p.mouse.up(); await p.waitForTimeout(900); ok(await p.evaluate(() => show.S.free), name + ' 拖曳進入自由視角');
  if (name === 'phone') ok(await p.evaluate(() => { const c = document.getElementById('view'); return c.width > c.height && document.getElementById('stage').classList.contains('turn'); }), 'phone 直拿時仍為橫式');
  await p.mouse.click(W * .7, H * .25); await p.waitForTimeout(200); ok(await p.evaluate(() => show.eng.live.size) === 1, name + ' 點擊發射'); await p.waitForTimeout(1700); await p.screenshot({ path: `${out}/${name}-1.png` });
  await p.evaluate(() => { const k = document.getElementById('seek'); k.value = 49.9; k.dispatchEvent(new Event('input')); }); await p.click('#play'); await p.waitForTimeout(1500); ok(await p.evaluate(() => show.S.ended), name + ' 結束'); await p.screenshot({ path: `${out}/${name}-2.png` });
  await p.click('#play'); await p.waitForTimeout(700); ok(await p.evaluate(() => !show.S.ended && show.S.t < 5 && !show.S.free), name + ' 重播');
  ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth), name + ' 無橫向溢出'); ok(!errs.length, name + ' 無錯誤 ' + errs.join('|').slice(0, 600)); await b.close();
}
s.close(); process.exit(bad ? 1 : 0);
