// 效能量測：第一次進入各時間點（含編譯與上傳）與穩定後的每格耗時。node tools/bench.mjs [寬 高 畫質]
import { serve, open } from './shot.mjs';
const [w = 390, h = 780, q = .5] = process.argv.slice(2).map(Number), s = await serve(), { b, p } = await open(s, w, h, q);
console.log(await p.evaluate(async () => {
  const gl = eng.renderer.getContext(), px = new Uint8Array(4), run = t => { const a = performance.now(); eng.renderAt(t); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); return performance.now() - a; };
  if (eng.warm) { const a = performance.now(); eng.warm(); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); console.warn('warm ' + (performance.now() - a | 0)); }
  run(6); run(6.1); const o = [];
  for (const t of [6, 12.4, 18, 23, 28, 33, 40, 44]) { const first = run(t), r = [1, 2, 3, 4].map(i => run(t + i * .016)).sort((a, b) => a - b); o.push(`t=${t}  首次 ${first | 0} ms  穩定 ${r[1] | 0} ms  三角形 ${eng.renderer.info.render.triangles / 1000 | 0}k`); }
  return o.join('\n');
})); await b.close(); s.close();
