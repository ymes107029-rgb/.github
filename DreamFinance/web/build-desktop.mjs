// 打包成單一 HTML（電腦上雙擊即可開啟）。執行：npx --yes esbuild@0.24.0 app.js --bundle --format=iife --charset=utf8 --outfile=/tmp/df.js && node build-desktop.mjs /tmp/df.js
import { readFileSync, writeFileSync } from 'node:fs';
import { createHash } from 'node:crypto';

const script = readFileSync(process.argv[2], 'utf8').replace(/<\/script/gi, '<\\/script');
const hash = createHash('sha256').update('\n' + script).digest('base64');
const icon = 'data:image/png;base64,' + readFileSync('icon.png').toString('base64');
const html = readFileSync('index.html', 'utf8')
  .replace("script-src 'self'", () => `script-src 'sha256-${hash}' file:`)
  .replace(/<link rel="manifest"[^>]*>\n/, '')
  .replace(/<link rel="apple-touch-icon"[^>]*>\n/, '')
  .replace('href="icon.png"', () => `href="${icon}"`)
  .replace('<link rel="stylesheet" href="style.css">', () => `<style>\n${readFileSync('style.css', 'utf8')}</style>`)
  .replace('<script type="module" src="app.js"></script>\n', '')
  .replace('</body>', () => `<script>\n${script}</script>\n</body>`);
writeFileSync('DreamFinance-desktop.html', html);
