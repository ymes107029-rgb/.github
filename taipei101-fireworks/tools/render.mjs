// 逐格輸出影片：node tools/render.mjs 寬 高 fps 輸出資料夾 起始格 結束格（可多個行程分段平行，已存在的影格會略過）
import fs from 'fs'; import { serve, open } from './shot.mjs';
const [w, h, fps, out, a, z] = process.argv.slice(2).map((v, i) => i === 3 ? v : +v); fs.mkdirSync(out, { recursive: true });
const s = await serve(), { b, p } = await open(s, w, h); await p.shot(a / fps);
for (let f = a; f < z; f++) { const n = `${out}/${String(f).padStart(5, '0')}.jpg`; if (fs.existsSync(n)) continue; fs.writeFileSync(n + '.tmp', await p.shot(f / fps, 'image/jpeg')); fs.renameSync(n + '.tmp', n); }
await b.close(); s.close();
