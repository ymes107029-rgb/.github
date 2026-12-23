// 純計算與資料整理（不碰 DOM、不連網），可用 node 測試。指標算法與 iOS 版 Indicators.swift 相同。
export function sma(v, n) {
  let sum = 0;
  return v.map((x, i) => { sum += x; if (i >= n) sum -= v[i - n]; return i >= n - 1 ? sum / n : null; });
}
export function ema(v, n) {
  const out = v.map(() => null);
  if (v.length < n) return out;
  let prev = v.slice(0, n).reduce((a, b) => a + b, 0) / n;
  out[n - 1] = prev;
  for (let i = n; i < v.length; i++) out[i] = prev = (v[i] - prev) * (2 / (n + 1)) + prev;
  return out;
}
export function rsi(c, n = 14) {
  const out = c.map(() => null);
  if (c.length <= n) return out;
  let g = 0, l = 0;
  const val = () => (g === 0 && l === 0 ? 50 : l === 0 ? 100 : 100 - 100 / (1 + g / l));
  for (let i = 1; i < c.length; i++) {
    const d = c[i] - c[i - 1], up = Math.max(d, 0), dn = Math.max(-d, 0);
    if (i <= n) { g += up / n; l += dn / n; } else { g = (g * (n - 1) + up) / n; l = (l * (n - 1) + dn) / n; }
    if (i >= n) out[i] = val();
  }
  return out;
}
export function macd(c) {
  const f = ema(c, 12), s = ema(c, 26);
  const dif = c.map((_, i) => (f[i] == null || s[i] == null ? null : f[i] - s[i]));
  const signal = c.map(() => null);
  const start = dif.findIndex((x) => x != null);
  if (start >= 0) ema(dif.slice(start), 9).forEach((x, i) => (signal[start + i] = x));
  return { dif, signal, hist: dif.map((d, i) => (d == null || signal[i] == null ? null : d - signal[i])) };
}
export function kd(candles, n = 9) {
  const k = candles.map(() => null), d = candles.map(() => null);
  let pk = 50, pd = 50;
  for (let i = n - 1; i < candles.length; i++) {
    const w = candles.slice(i - n + 1, i + 1);
    const low = Math.min(...w.map((x) => x.low)), high = Math.max(...w.map((x) => x.high));
    const rsv = high === low ? 50 : ((candles[i].close - low) / (high - low)) * 100;
    pk = (pk * 2) / 3 + rsv / 3; pd = (pd * 2) / 3 + pk / 3;
    k[i] = pk; d[i] = pd;
  }
  return { k, d };
}
export function volatility(closes, window = 60) {
  const c = closes.slice(-(window + 1));
  if (c.length < 20) return null;
  const r = c.slice(1).map((x, i) => x / c[i] - 1);
  const mean = r.reduce((a, b) => a + b, 0) / r.length;
  return Math.sqrt(r.reduce((a, x) => a + (x - mean) ** 2, 0) / (r.length - 1)) * Math.sqrt(252) * 100;
}
export function maxDrawdown(c) {
  let peak = c[0], worst = 0;
  for (const x of c) { peak = Math.max(peak, x); worst = Math.max(worst, ((peak - x) / peak) * 100); }
  return c.length ? worst : null;
}
export const returnPct = (c, days) => (c.length > days ? (c.at(-1) / c[c.length - 1 - days] - 1) * 100 : null);

export function candlesFrom(rows, us) {
  const pick = us ? ['Open', 'High', 'Low', 'Close', 'Volume'] : ['open', 'max', 'min', 'close', 'Trading_Volume'];
  return rows.map((r) => { const [open, high, low, close, volume] = pick.map((k) => Number(r[k])); return { date: r.date, open, high, low, close, volume: volume || 0 }; })
    .filter((x) => x.open > 0 && x.close > 0 && x.low > 0 && x.high >= Math.max(x.open, x.close) && x.low <= Math.min(x.open, x.close))
    .sort((a, b) => a.date.localeCompare(b.date));
}

export function financialsFrom(income, balance, cash) {
  const t = {};
  for (const r of [...income, ...balance, ...cash]) (t[r.date] ??= {})[r.type] = Number(r.value);
  return [...new Set(income.map((r) => r.date))].sort().map((date) => {
    const v = t[date], pct = (a, b) => (a == null || !b ? null : (a / b) * 100);
    const net = v.IncomeAfterTaxes ?? v.IncomeFromContinuingOperations;
    return { period: date, revenue: v.Revenue ?? null, eps: v.EPS ?? null,
      grossMargin: pct(v.GrossProfit, v.Revenue), opMargin: pct(v.OperatingIncome, v.Revenue),
      roe: pct(net, v.Equity), debt: pct(v.Liabilities, v.TotalAssets),
      opCash: v.CashFlowsFromOperatingActivities ?? v.NetCashInflowFromOperatingActivities ?? null,
      invCash: v.CashProvidedByInvestingActivities ?? null, finCash: v.CashFlowsProvidedFromFinancingActivities ?? null };
  });
}

const MAJOR = ['重大', '停牌', '停工', '火災', '併購', '收購', '下市', '減資', '增資', '裁員', '訴訟', '檢調', '掏空', 'bankruptcy', 'merger', 'acquisition', 'lawsuit', 'recall', 'layoff', 'investigation', 'halt'];
export const isMajor = (title) => MAJOR.some((w) => title.toLowerCase().includes(w));

export const fmt = (v, suffix = '') => (v == null || !Number.isFinite(v) ? '無資料' : v.toFixed(2) + suffix);
export const yi = (v) => (v == null ? '無資料' : (v / 1e8).toFixed(2) + ' 億');

export const DISCLAIMER = '本報告僅整理已取得的歷史資料，資料可能延遲、缺漏或有誤；不構成投資建議，也無法預測未來漲跌。';

export function report(label, days, sets) {
  const out = [`# ${label}`];
  if (sets.length > 1) {
    out.push('## 比較（不同市場與產業的指標不宜直接比較）');
    for (const s of sets) { const c = s.candles.map((x) => x.close); out.push(`- ${s.code}：20日 ${fmt(returnPct(c, 20), '%')}、RSI ${fmt(rsi(c).at(-1))}、本益比 ${fmt(s.valuation?.pe)}、年化波動 ${fmt(volatility(c), '%')}`); }
  }
  for (const s of sets) {
    const c = s.candles.map((x) => x.close), last = c.at(-1);
    out.push(`## ${s.name}（${s.code}）`, '### 市場趨勢');
    if (last == null) out.push('- 無歷史行情，無法判讀趨勢。');
    else {
      out.push(`- 最新收盤 ${fmt(last)}；近 ${days} 個交易日變動 ${fmt(returnPct(c, days), '%')}。`);
      const a = sma(c, 20).at(-1), b = sma(c, 60).at(-1);
      out.push(a == null || b == null ? '- 歷史資料不足 60 日，無法判斷均線排列。'
        : `- ${last > a && a > b ? '均線偏多排列' : last < a && a < b ? '均線偏空排列' : '價格與均線交錯，方向不明確'}。均線是落後指標，不代表之後走勢。`);
    }
    out.push('### 技術指標');
    if (last == null) out.push('- 無資料');
    else {
      const m = macd(c), k = kd(s.candles);
      out.push(`- ${[5, 10, 20, 60].map((n) => `MA${n} ${fmt(sma(c, n).at(-1))}`).join('、')}`,
        `- RSI(14) ${fmt(rsi(c).at(-1))}`, `- MACD DIF ${fmt(m.dif.at(-1))}、訊號 ${fmt(m.signal.at(-1))}、柱 ${fmt(m.hist.at(-1))}`,
        `- KD(9) K ${fmt(k.k.at(-1))}、D ${fmt(k.d.at(-1))}`);
    }
    const p = s.financials.at(-1);
    out.push('### 基本面');
    if (s.valuation) out.push(`- 本益比 ${fmt(s.valuation.pe)}、股價淨值比 ${fmt(s.valuation.pb)}、殖利率 ${fmt(s.valuation.yield, '%')}`);
    if (p) out.push(`- ${p.period}：營收 ${yi(p.revenue)}、EPS ${fmt(p.eps)}、毛利率 ${fmt(p.grossMargin, '%')}、營業利益率 ${fmt(p.opMargin, '%')}、單季 ROE ${fmt(p.roe, '%')}、負債比率 ${fmt(p.debt, '%')}`);
    if (!p && !s.valuation) out.push('- 未取得財務資料。');
    out.push('### 新聞事件');
    out.push(...(s.news.length ? s.news.slice(0, 6).map((n) => `- ${n.date}〔${n.source}〕${n.title}${isMajor(n.title) ? '（需留意）' : ''}`) : ['- 未取得近期新聞（不代表沒有事件）。']));
    out.push('### 風險因素');
    const risks = [];
    if (volatility(c) != null) risks.push(`- 近 60 日年化波動率 ${fmt(volatility(c), '%')}`);
    if (c.length) risks.push(`- 近一年內最大回撤 ${fmt(maxDrawdown(c.slice(-250)), '%')}`);
    if (p?.eps < 0) risks.push('- 最近一期 EPS 為負');
    if (s.valuation?.pe > 40) risks.push(`- 本益比 ${fmt(s.valuation.pe)} 偏高`);
    risks.push(...s.issues.map((i) => `- 資料缺口：${i}`));
    out.push(...(risks.length ? risks : ['- 依現有資料未標記特定風險；不代表沒有風險。']));
    out.push('### 後續觀察重點');
    const recent = s.candles.slice(-20);
    if (recent.length) out.push(`- 近 20 日高點 ${fmt(Math.max(...recent.map((x) => x.high)))}、低點 ${fmt(Math.min(...recent.map((x) => x.low)))}`);
    out.push('- 下一期營收與財報公告');
    out.push('### 資料日期與來源');
    out.push(s.candles.length ? `- 行情：${s.source}，${s.candles[0].date}～${s.candles.at(-1).date}` : '- 未取得行情', ...(p ? [`- 財報：${s.source}，期末日 ${p.period}`] : []));
  }
  out.push('---', DISCLAIMER);
  return out.join('\n');
}
