// 以 canvas 繪製；紅漲綠跌。
import { sma, rsi, macd, kd } from './core.js';

const UP = '#ff5257', DOWN = '#29c27a';

function setup(canvas, height) {
  const ratio = window.devicePixelRatio || 1, width = canvas.clientWidth;
  canvas.style.height = height + 'px';
  canvas.width = width * ratio; canvas.height = height * ratio;
  const g = canvas.getContext('2d');
  g.scale(ratio, ratio);
  return { g, width, height };
}

function panel(canvas, height, n, series, { bars, candles, fixed, zero } = {}) {
  const { g, width } = setup(canvas, height);
  const values = [...series.flatMap(([, v]) => v), ...(candles ?? []).flatMap((c) => [c.high, c.low]), ...(bars ?? []).map((b) => b.v)].filter((v) => v != null);
  if (!values.length) return;
  let lo = fixed?.[0] ?? Math.min(...values), hi = fixed?.[1] ?? Math.max(...values);
  if (zero) { lo = Math.min(lo, 0); hi = Math.max(hi, 0); }
  if (hi === lo) hi = lo + 1;
  const plot = width - 46, step = plot / n;
  const x = (i) => i * step + step / 2;
  const y = (v) => 6 + (1 - (v - lo) / (hi - lo)) * (height - 12);
  g.font = '10px sans-serif'; g.fillStyle = '#8f9bb8'; g.strokeStyle = '#ffffff14';
  for (const v of [hi, (hi + lo) / 2, lo]) {
    g.beginPath(); g.moveTo(0, y(v)); g.lineTo(plot, y(v)); g.stroke();
    g.fillText(v >= 1e6 ? (v / 1e6).toFixed(0) + 'M' : v.toFixed(v >= 1000 ? 0 : 1), plot + 4, y(v) + 3);
  }
  bars?.forEach((b, i) => {
    if (b.v == null) return;
    g.fillStyle = b.up ? UP : DOWN;
    g.fillRect(x(i) - step * 0.35, Math.min(y(b.v), y(Math.max(lo, 0))), step * 0.7, Math.abs(y(b.v) - y(Math.max(lo, 0))) || 1);
  });
  candles?.forEach((c, i) => {
    g.strokeStyle = g.fillStyle = c.close >= c.open ? UP : DOWN;
    g.beginPath(); g.moveTo(x(i), y(c.high)); g.lineTo(x(i), y(c.low)); g.stroke();
    g.fillRect(x(i) - step * 0.35, y(Math.max(c.open, c.close)), step * 0.7, Math.abs(y(c.open) - y(c.close)) || 1);
  });
  for (const [color, v] of series) {
    g.strokeStyle = color; g.lineWidth = 1.2; g.beginPath();
    let pen = false;
    v.forEach((value, i) => { if (value == null) return; pen ? g.lineTo(x(i), y(value)) : g.moveTo(x(i), y(value)); pen = true; });
    g.stroke();
  }
}

export function drawCharts(root, all, visible) {
  const closes = all.map((c) => c.close);
  const cut = (v) => v.slice(-visible);
  const candles = cut(all), n = candles.length;
  const $ = (id) => root.querySelector('#' + id);
  // 指標先用完整歷史計算，再截取顯示區間
  panel($('k'), 240, n, [['#ffd84d', cut(sma(closes, 5))], ['#4dd8ff', cut(sma(closes, 10))], ['#b98cff', cut(sma(closes, 20))], ['#ff9f43', cut(sma(closes, 60))]], { candles });
  panel($('vol'), 70, n, [], { bars: candles.map((c) => ({ v: c.volume, up: c.close >= c.open })), zero: true });
  panel($('rsi'), 80, n, [['#4dd8ff', cut(rsi(closes))]], { fixed: [0, 100] });
  const m = macd(closes);
  panel($('macd'), 90, n, [['#ffd84d', cut(m.dif)], ['#b98cff', cut(m.signal)]], { bars: cut(m.hist).map((v) => ({ v, up: v >= 0 })), zero: true });
  const k = kd(all);
  panel($('kd'), 80, n, [['#ffd84d', cut(k.k)], ['#4dd8ff', cut(k.d)]], { fixed: [0, 100] });
}
