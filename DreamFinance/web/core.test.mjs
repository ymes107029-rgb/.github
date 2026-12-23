import test from 'node:test';
import assert from 'node:assert/strict';
import { sma, rsi, macd, kd, maxDrawdown, financialsFrom, candlesFrom, report } from './core.js';

test('指標與 iOS 版一致', () => {
  assert.deepEqual(sma([1, 2, 3, 4, 5], 3), [null, null, 2, 3, 4]);
  const up = Array.from({ length: 30 }, (_, i) => i + 1);
  assert.equal(rsi(up).at(-1), 100);
  assert.equal(rsi([...up].reverse()).at(-1), 0);
  const m = macd(Array.from({ length: 60 }, (_, i) => i + 1));
  assert.ok(Math.abs(m.dif.at(-1) - 7) < 1e-6 && m.signal[32] === null && m.signal[33] !== null);
  const c = Array.from({ length: 9 }, () => ({ high: 20, low: 10, close: 20 }));
  assert.ok(Math.abs(kd(c).k[8] - 200 / 3) < 1e-9);
  assert.equal(maxDrawdown([100, 120, 60, 90]), 50);
});

test('資料整理與缺資料處理', () => {
  assert.equal(candlesFrom([{ date: 'x', open: 0, max: 0, min: 0, close: 0 }]).length, 0);
  const [p] = financialsFrom([{ date: 'd', type: 'Revenue', value: 200 }, { date: 'd', type: 'GrossProfit', value: 100 }], [], []);
  assert.equal(p.grossMargin, 50);
  assert.equal(p.debt, null);
  const text = report('綜合觀察', 20, [{ name: 'A', code: 'A', candles: [], financials: [], news: [], issues: ['x'], valuation: null }]);
  for (const s of ['無歷史行情', '未取得財務資料', '資料缺口：x']) assert.ok(text.includes(s));
});

test('重大訊息篩選與排序', async () => {
  const { filter } = await import('./announce.js');
  const items = [{ code: '2330', name: '台積電', title: '甲', date: '2026-12-01', time: '09:00' }, { code: '2882', name: '國泰金', title: '乙', date: '2026-12-02', time: '08:00' }];
  assert.deepEqual(filter(items).map((a) => a.code), ['2882', '2330']);
  assert.equal(filter(items, { codes: new Set(['2330']) }).length, 1);
  assert.equal(filter(items, { keyword: '國泰' })[0].code, '2882');
  assert.deepEqual(filter(undefined), []);
});
