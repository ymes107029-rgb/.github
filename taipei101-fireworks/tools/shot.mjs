// 用法：node tools/shot.mjs 寬 高 輸出資料夾 t1 t2 ...
import http from 'http'; import fs from 'fs'; import path from 'path'; import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright'); const root = path.resolve(import.meta.dirname, '..');
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.css': 'text/css', '.mp3': 'audio/mpeg' };
export const serve = () => new Promise(r => { const s = http.createServer((q, a) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); if (!f.startsWith(root) || !fs.existsSync(f)) { a.writeHead(404); return a.end(); } a.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(a); }).listen(0, '127.0.0.1', () => r(s)); });
export async function open(s, w, h, q = 1) {
  const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), p = await b.newPage();
  p.on('console', m => ['error', 'warning'].includes(m.type()) && !/ReadPixels|GPU stall/.test(m.text()) && console.log(m.text().slice(0, 1500))); p.on('pageerror', e => console.log('ERR', e.message));
  await p.goto(`http://127.0.0.1:${s.address().port}/tools/dev.html?q=${q}`); await p.waitForFunction('window.ready', null, { timeout: 120000 });
  await p.evaluate(([w, h]) => eng.resize(w, h), [w, h]);
  p.shot = async (t, type = 'image/png') => Buffer.from((await p.evaluate(([t, type]) => { eng.renderAt(t); return document.getElementById('c').toDataURL(type, .96); }, [t, type])).split(',')[1], 'base64');
  return { b, p };
}
if (process.argv[1] === import.meta.filename) {
  const [w, h, out, ...ts] = process.argv.slice(2); fs.mkdirSync(out, { recursive: true }); const s = await serve(), t0 = Date.now(), { b, p } = await open(s, +w, +h);
  console.log('init', Date.now() - t0, await p.evaluate(() => eng.stats));
  for (const t of ts) { const a = Date.now(); fs.writeFileSync(`${out}/${String(t).padStart(5, '0')}.png`, await p.shot(+t)); console.log(t, Date.now() - a, 'ms'); }
  await b.close(); s.close();
}
