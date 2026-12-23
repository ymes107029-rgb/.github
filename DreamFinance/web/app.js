import * as data from './data.js';
import { report, fmt, yi, isMajor, DISCLAIMER } from './core.js';
import { drawCharts } from './chart.js';
import * as ann from './announce.js';

const { store } = data;
const view = document.getElementById('view');
const MARKET = { twse: '上市', tpex: '上櫃', us: '美股' };
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const safeURL = (u) => (/^https?:\/\//i.test(u ?? '') ? esc(u) : '#');
const trend = (v) => (v > 0 ? 'up' : v < 0 ? 'down' : 'sub');
const change = (c, p) => (c == null ? '—' : `${c > 0 ? '▲' : c < 0 ? '▼' : ''}${Math.abs(c).toFixed(2)}（${p > 0 ? '+' : ''}${fmt(p, '%')}）`);
const id = (s) => `${s.market}:${s.code}`;
const link = (s) => `#/stock/${s.market}/${encodeURIComponent(s.code)}/${encodeURIComponent(s.name)}`;

const lists = () => store.get('lists', [{ name: '我的自選股', items: [] }]);
const allStocks = () => [...new Map(lists().flatMap((l) => l.items).map((s) => [id(s), s])).values()];

let generation = 0; // 換頁後丟棄舊請求的結果
const alive = (g) => g === generation;

function row(s, extra = '') {
  return `<div class="row"><a class="row" style="flex:1;border:0;padding:0" href="${link(s)}" data-quote="${esc(id(s))}">
    <span><b>${esc(s.name)}</b><br><span class="sub">${esc(s.code)}・${MARKET[s.market]}</span></span><span class="right sub">載入中…</span></a>${extra}</div>`;
}

async function fillQuotes(stocks, g) {
  for (const s of stocks) {
    let html;
    try {
      const q = await data.quote(s);
      html = `<b class="num ${trend(q.change)}">${q.price.toFixed(2)}</b><br><span class="num ${trend(q.change)}" style="font-size:12px">${change(q.change, q.pct)}</span><br><span class="sub">${q.label} ${esc(q.date)}</span>`;
      checkAlerts(s, q);
    } catch (e) { html = `<span class="warn">${esc(e.message)}</span>`; }
    if (!alive(g)) return;
    const el = view.querySelector(`[data-quote="${CSS.escape(id(s))}"] .right`);
    if (el) el.innerHTML = html;
  }
}

// 只有網頁開著時才檢查；同一資料日期只提醒一次。
function checkAlerts(s, q) {
  const alerts = store.get('alerts', []);
  for (const a of alerts.filter((x) => x.stock === id(s))) {
    const hit = { above: q.price >= a.value, below: q.price <= a.value, rise: q.pct >= a.value, fall: q.pct <= -a.value }[a.kind];
    if (hit && a.last !== q.date) {
      a.last = q.date;
      const note = document.createElement('div');
      note.className = 'card warn';
      note.textContent = `🔔 ${s.name} ${ALERTS[a.kind]} ${a.value}（目前 ${q.price}）`;
      view.prepend(note);
    }
  }
  store.set('alerts', alerts);
}
const ALERTS = { above: '價格高於', below: '價格低於', rise: '漲幅超過 %', fall: '跌幅超過 %' };

async function home(g) {
  const watch = allStocks().slice(0, 6);
  view.innerHTML = `<div class="grid"><div class="card"><h2>市場指數</h2><div id="idx"><span class="sub">載入中…</span></div></div>
    <div class="card"><h2>自選股摘要</h2>${watch.map((s) => row(s)).join('') || '<span class="sub">到「自選股」搜尋並加入股票。</span>'}</div></div>
    ${ann.supported() ? '<div class="card"><h2>自選股重大訊息</h2><div id="ann"><span class="sub">讀取中…</span></div></div>' : ''}
    <p class="sub">${DISCLAIMER}</p>`;
  const list = [['加權指數', 'twse', 'TAIEX'], ['櫃買指數', 'tpex', 'TPEx'], ['S&P 500', 'us', '^GSPC'], ['道瓊工業', 'us', '^DJI'], ['那斯達克', 'us', '^IXIC']];
  const rows = await Promise.all(list.map(async ([name, market, code]) => {
    try {
      const q = data.quoteFrom(await data.history({ market, code }, 20));
      return `<div class="row"><span>${name}<br><span class="sub">${q.date} 收盤・FinMind</span></span><span class="right num ${trend(q.change)}"><b>${q.price.toFixed(2)}</b><br>${change(q.change, q.pct)}</span></div>`;
    } catch (e) { return `<div class="row"><span>${name}</span><span class="warn">${esc(e?.message ?? '沒有資料')}</span></div>`; }
  }));
  if (!alive(g)) return;
  view.querySelector('#idx').innerHTML = rows.join('');
  ann.load().then((d) => {
    const box = alive(g) && view.querySelector('#ann');
    if (!box) return;
    const items = ann.filter(d?.items, { codes: twCodes() }).slice(0, 8);
    box.innerHTML = d ? (annList(items) || '<span class="sub">近期沒有自選股的重大訊息。</span>') + annStamp(d) : annMissing();
  });
  await fillQuotes(watch, g);
}

async function watch(g) {
  const all = lists();
  const index = Math.min(store.get('list', 0), all.length - 1);
  const current = all[index];
  view.innerHTML = `<div class="chips">${all.map((l, i) => `<button data-list="${i}" class="${i === index ? 'on' : ''}">${esc(l.name)}</button>`).join('')}
      <button id="newlist">＋清單</button>${all.length > 1 ? '<button id="dellist">刪除清單</button>' : ''}</div>
    <div class="card"><input id="q" type="search" placeholder="搜尋代號或名稱（美股輸入代號）"><div id="results"></div></div>
    <div class="card">${current.items.map((s, i) => row(s, `<button data-del="${i}" aria-label="刪除">✕</button>`)).join('') || '<span class="sub">這個清單還沒有股票。</span>'}</div>`;
  const save = () => { store.set('lists', all); route(); };
  view.querySelectorAll('[data-list]').forEach((b) => (b.onclick = () => { store.set('list', Number(b.dataset.list)); route(); }));
  view.querySelectorAll('[data-del]').forEach((b) => (b.onclick = () => { current.items.splice(Number(b.dataset.del), 1); save(); }));
  view.querySelector('#newlist').onclick = () => { const name = prompt('清單名稱')?.trim(); if (name) { all.push({ name, items: [] }); store.set('list', all.length - 1); save(); } };
  const del = view.querySelector('#dellist');
  if (del) del.onclick = () => { if (confirm(`刪除「${current.name}」？`)) { all.splice(index, 1); store.set('list', 0); save(); } };
  let timer, typed = 0;
  view.querySelector('#q').oninput = (event) => {
    clearTimeout(timer);
    const mine = ++typed;
    timer = setTimeout(async () => {
      const box = view.querySelector('#results');
      try {
        const found = await data.search(event.target.value);
        if (mine !== typed || !alive(g)) return;
        box.innerHTML = found.map((s, i) => `<div class="row"><span>${esc(s.name)} <span class="sub">${esc(s.code)}・${MARKET[s.market]}</span></span><button data-add="${i}">加入</button></div>`).join('');
        box.querySelectorAll('[data-add]').forEach((b) => (b.onclick = () => {
          const s = found[Number(b.dataset.add)];
          if (!current.items.some((x) => id(x) === id(s))) current.items.push(s);
          save();
        }));
      } catch (e) { box.innerHTML = `<p class="warn">${esc(e.message)}</p>`; }
    }, 400);
  };
  await fillQuotes(current.items, g);
}

const markdown = (text) => text.split('\n').map((l) => l.startsWith('## ') || l.startsWith('# ') ? `<h2>${esc(l.replace(/^#+ /, ''))}</h2>`
  : l.startsWith('###') ? `<h3>${esc(l.replace(/^#+ /, ''))}</h3>` : l === '---' ? '<hr>' : l ? `<div>${esc(l.replace(/^- /, '• '))}</div>` : '').join('');

const newsList = (items) => items.map((n) => `<div class="row"><span><a href="${safeURL(n.url)}" target="_blank" rel="noopener noreferrer">${esc(n.title)}</a><br>
  <span class="sub">${esc(n.source)}・${esc(n.date)}${isMajor(n.title) ? '・需留意' : ''}</span></span></div>`).join('') || '<span class="sub">沒有取得近期新聞</span>';

async function stock(g, market, code, name) {
  const s = { market, code, name };
  view.innerHTML = '<p class="sub">載入中…</p>';
  const [set, q, announced] = await Promise.all([data.dataset(s), data.quote(s).catch(() => null), ann.load()]);
  if (!alive(g)) return;
  const mine = market === 'us' ? [] : ann.filter(announced?.items, { codes: new Set([code]) });
  // 公告併入分析報告的新聞事件
  set.news = [...mine.map((a) => ({ title: a.title, source: '重大訊息', url: ann.MOPS, date: a.date })), ...set.news];
  let tab = 'chart', visible = 66;
  const p = set.financials.at(-1), v = set.valuation;
  const line = (k, value) => `<div class="row"><span>${k}</span><span class="num">${value}</span></div>`;
  view.innerHTML = `<div class="card">${q ? `<div class="big num ${trend(q.change)}">${q.price.toFixed(2)} <span class="sub">${market === 'us' ? 'USD' : 'TWD'}</span></div>
      <div class="num ${trend(q.change)}">${change(q.change, q.pct)}</div><div class="sub">開 ${fmt(q.open)}　高 ${fmt(q.high)}　低 ${fmt(q.low)}<br>${q.label} ${esc(q.date)}</div>` : '<span class="warn">沒有報價資料</span>'}</div>
    <div class="chips"><button data-tab="chart">走勢</button><button data-tab="base">基本面</button><button data-tab="news">新聞</button><button data-tab="analysis">分析</button><button data-tab="alert">提醒</button></div>
    <div id="body"></div>${set.issues.map((i) => `<p class="warn">${esc(i)}</p>`).join('')}`;
  const body = view.querySelector('#body');
  function show() {
    view.querySelectorAll('[data-tab]').forEach((b) => b.classList.toggle('on', b.dataset.tab === tab));
    if (tab === 'chart') {
      if (!set.candles.length) return void (body.innerHTML = '<div class="card sub">沒有歷史行情</div>');
      body.innerHTML = `<div class="chips">${[[22, '1月'], [66, '3月'], [132, '6月'], [250, '1年']].map(([n, t]) => `<button data-n="${n}" class="${n === visible ? 'on' : ''}">${t}</button>`).join('')}</div>
        <div class="grid"><div class="card"><h2>K 線</h2><div class="sub">黃 MA5・藍 MA10・紫 MA20・橘 MA60</div><canvas id="k"></canvas><h3>成交量</h3><canvas id="vol"></canvas></div>
        <div class="card"><h3>RSI(14)</h3><canvas id="rsi"></canvas><h3>MACD（黃 DIF・紫 訊號）</h3><canvas id="macd"></canvas><h3>KD（黃 K・藍 D）</h3><canvas id="kd"></canvas></div></div>
        <p class="sub">歷史日線：FinMind，未還原除權息。</p>`;
      body.querySelectorAll('[data-n]').forEach((b) => (b.onclick = () => { visible = Number(b.dataset.n); show(); }));
      drawCharts(body, set.candles, visible);
    } else if (tab === 'base') {
      body.innerHTML = '<div class="grid">' + ((v ? `<div class="card"><h2>估值（${v.date}）</h2>${line('本益比', fmt(v.pe))}${line('股價淨值比', fmt(v.pb))}${line('殖利率', fmt(v.yield, '%'))}</div>` : '')
        + (p ? `<div class="card"><h2>最近一期（${p.period}）</h2>${line('營業收入', yi(p.revenue))}${line('EPS', fmt(p.eps))}${line('毛利率', fmt(p.grossMargin, '%'))}${line('營業利益率', fmt(p.opMargin, '%'))}${line('單季 ROE', fmt(p.roe, '%'))}${line('負債比率', fmt(p.debt, '%'))}</div>
          <div class="card"><h2>現金流量（年初至今累計）</h2>${line('營業活動', yi(p.opCash))}${line('投資活動', yi(p.invCash))}${line('籌資活動', yi(p.finCash))}</div>
          <div class="card"><h2>營收與 EPS</h2>${set.financials.slice(-8).map((x) => line(x.period, `${yi(x.revenue)}／EPS ${fmt(x.eps)}`)).join('')}</div>` : '')
        || `<div class="card sub">${market === 'us' ? '網頁版不提供美股基本面。' : '沒有取得基本面資料（ETF 沒有財報）。'}</div>`) + '</div>';
    } else if (tab === 'news') {
      body.innerHTML = (market === 'us' ? '' : `<div class="card"><h2>重大訊息公告</h2>${mine.length ? annList(mine) + annStamp(announced) : announced ? '<span class="sub">近期沒有這檔股票的公告。</span>' : annMissing()}</div>`)
        + `<div class="card"><h2>新聞</h2>${newsList(set.news.filter((n) => n.source !== '重大訊息'))}</div>`;
    } else if (tab === 'analysis') {
      body.innerHTML = `<div class="card">${markdown(report('綜合觀察', 20, [set]))}</div>`;
    } else {
      const mine = store.get('alerts', []).filter((a) => a.stock === id(s));
      body.innerHTML = `<div class="card"><select id="kind">${Object.entries(ALERTS).map(([k, t]) => `<option value="${k}">${t}</option>`).join('')}</select>
        <input id="value" type="number" inputmode="decimal" placeholder="數值"><button id="add">新增提醒</button>
        ${mine.map((a, i) => `<div class="row"><span>${ALERTS[a.kind]} ${a.value}</span><button data-rm="${i}">✕</button></div>`).join('')}
        <p class="warn">網頁版只有在您打開網頁時才會檢查提醒，不會推播通知。</p></div>`;
      body.querySelector('#add').onclick = () => {
        const value = Number(body.querySelector('#value').value);
        if (!(value > 0)) return;
        store.set('alerts', [...store.get('alerts', []), { stock: id(s), kind: body.querySelector('#kind').value, value }]);
        show();
      };
      body.querySelectorAll('[data-rm]').forEach((b) => (b.onclick = () => {
        const target = mine[Number(b.dataset.rm)], rest = store.get('alerts', []);
        rest.splice(rest.findIndex((a) => a.stock === target.stock && a.kind === target.kind && a.value === target.value), 1);
        store.set('alerts', rest);
        show();
      }));
    }
  }
  view.querySelectorAll('[data-tab]').forEach((b) => (b.onclick = () => { tab = b.dataset.tab; show(); }));
  show();
  if (q) checkAlerts(s, q);
}

const twCodes = () => new Set(allStocks().filter((s) => s.market !== 'us').map((s) => s.code));
const annList = (items) => items.map((a) => `<details class="row ann"><summary><b>${esc(a.name)} ${esc(a.code)}</b>　${esc(a.title)}<br>
  <span class="sub">${esc(a.date)} ${esc(a.time)}・${MARKET[a.market]}${isMajor(a.title) ? '・<span class="warn">需留意</span>' : ''}</span></summary>
  <div class="detail">${esc(a.detail)}</div><a href="${ann.MOPS}" target="_blank" rel="noopener noreferrer">公開資訊觀測站</a></details>`).join('');
const annMissing = () => (ann.supported()
  ? '<span class="sub">尚未下載到公告。請關閉後從桌面圖示重新開啟 Dream Finance。</span>'
  : '<span class="sub">重大訊息公告僅 Windows 安裝版提供。</span>');
const annStamp = (d) => `<p class="sub">下載時間 ${esc(d.updatedAt)}${d.errors?.length ? `・<span class="warn">部分來源失敗：${esc(d.errors.join('、'))}</span>` : ''}・臺灣證券交易所、櫃買中心開放資料</p>`;

const KINDS = { daily: ['每日報告', 1], weekly: ['每週報告', 5], monthly: ['每月報告', 20], full: ['綜合觀察', 20] };

async function reports(g) {
  const stocks = allStocks(), saved = store.get('reports', []), hasKey = !!store.get('keys', {}).claude;
  view.innerHTML = `<div class="card"><select id="kind">${Object.entries(KINDS).map(([k, [t]]) => `<option value="${k}">${t}</option>`).join('')}</select>
    <p class="sub">選擇股票（最多 4 檔；選 2 檔以上會附比較）</p>
    ${stocks.map((s, i) => `<label class="row"><span><input type="checkbox" value="${i}">${esc(s.name)}（${esc(s.code)}）</span></label>`).join('') || '<p class="sub">請先加入自選股</p>'}
    <label><input type="checkbox" id="ai" ${hasKey ? '' : 'disabled'}>使用 Claude AI（資料會送到 Anthropic，費用由您的金鑰支付）</label><br><br>
    <button id="run">產生報告</button><p id="msg" class="warn"></p></div>
    <div id="history">${saved.map((r, i) => `<details class="card"><summary>${esc(r.title)}<br><span class="sub">${esc(r.at)}・${esc(r.engine)}</span></summary>${markdown(r.body)}<button data-rm="${i}">刪除</button></details>`).join('')}</div>`;
  view.querySelectorAll('[data-rm]').forEach((b) => (b.onclick = () => { saved.splice(Number(b.dataset.rm), 1); store.set('reports', saved); route(); }));
  view.querySelector('#run').onclick = async (event) => {
    const chosen = [...view.querySelectorAll('input[value]:checked')].map((c) => stocks[Number(c.value)]).slice(0, 4);
    const msg = view.querySelector('#msg');
    if (!chosen.length) return void (msg.textContent = '請至少選一檔股票');
    event.target.disabled = true; msg.textContent = '分析中…';
    const sets = [];
    for (const s of chosen) sets.push(await data.dataset(s));
    const [label, days] = KINDS[view.querySelector('#kind').value];
    let body = report(label, days, sets), engine = '內建規則分析', warning = '';
    if (view.querySelector('#ai').checked) {
      try { body = `${await data.claude(body, `請依資料撰寫「${label}」。`)}\n---\n${body}`; engine = 'Claude'; }
      catch (e) { warning = `AI 分析失敗，已改存內建分析：${e.message}`; }
    }
    store.set('reports', [{ title: `${label}・${chosen.map((s) => s.code).join('、')}`, at: new Date().toLocaleString('zh-TW'), engine, body }, ...store.get('reports', [])].slice(0, 30));
    if (alive(g)) { await route(); if (warning) view.querySelector('#msg').textContent = warning; }
  };
}

async function newsPage(g) {
  const stocks = allStocks().slice(0, 8);
  view.innerHTML = `<div class="card"><h2>重大訊息公告</h2>
      <div class="chips"><button data-scope="mine">自選股</button><button data-scope="all">全部</button><button id="reload">重新讀取</button></div>
      <input id="find" type="search" placeholder="搜尋代號、公司或主旨"><div id="ann"><span class="sub">讀取中…</span></div></div>`
    + (stocks.length ? '<div id="feed"></div>' : '<div class="card sub">加入自選股後，這裡會顯示相關新聞。</div>');
  let announcements = null, scope = twCodes().size ? 'mine' : 'all';
  const showAnnouncements = () => {
    const box = view.querySelector('#ann');
    view.querySelectorAll('[data-scope]').forEach((b) => b.classList.toggle('on', b.dataset.scope === scope));
    if (!announcements) return void (box.innerHTML = annMissing());
    const items = ann.filter(announcements.items, { codes: scope === 'mine' ? twCodes() : null, keyword: view.querySelector('#find').value });
    box.innerHTML = `<p class="sub">共 ${items.length} 則${items.length > 100 ? '，顯示最新 100 則' : ''}</p>` + annList(items.slice(0, 100)) + annStamp(announcements);
  };
  const reload = () => ann.load().then((d) => { if (alive(g)) { announcements = d; showAnnouncements(); } });
  view.querySelectorAll('[data-scope]').forEach((b) => (b.onclick = () => { scope = b.dataset.scope; showAnnouncements(); }));
  view.querySelector('#find').oninput = showAnnouncements;
  view.querySelector('#reload').onclick = reload;
  reload();
  for (const s of stocks) {
    let html;
    try { html = newsList((await data.news(s)).slice(0, 6)); } catch (e) { html = `<span class="warn">${esc(e.message)}</span>`; }
    if (!alive(g)) return;
    view.querySelector('#feed').insertAdjacentHTML('beforeend', `<div class="card"><h2>${esc(s.name)}</h2>${html}</div>`);
  }
}

function settings() {
  const keys = store.get('keys', {});
  const field = (k, t) => `<label>${t}<input type="password" id="${k}" value="${esc(keys[k])}" autocomplete="off" autocapitalize="off"></label>`;
  view.innerHTML = `<div class="card"><h2>API 金鑰（全部選填）</h2>${field('finmind', 'FinMind（提高呼叫上限）')}${field('finnhub', 'Finnhub（美股即時與新聞）')}${field('claude', 'Claude（AI 分析，按量付費）')}
      <button id="save">儲存</button><span id="ok" class="sub"></span>
      <p class="warn">金鑰以明文存在這支手機的瀏覽器中。不要在公用裝置輸入。</p></div>
    <div class="card"><h2>加到 iPhone 主畫面</h2>用 Safari 開啟本頁 → 分享按鈕 → 「加入主畫面」。<br><span class="sub">主畫面版本與 Safari 的資料分開儲存，請固定使用其中一種。</span></div>
    <div class="card"><h2>資料來源</h2>台股行情、估值、財報、新聞與指數：FinMind（盤後資料，非即時）<br>美股日線：FinMind；即時報價與新聞：Finnhub<br>
      <button id="clear">清除快取</button></div><p class="sub">${DISCLAIMER}</p>`;
  view.querySelector('#save').onclick = () => {
    store.set('keys', Object.fromEntries(['finmind', 'finnhub', 'claude'].map((k) => [k, view.querySelector('#' + k).value.trim()])));
    data.clearCache();
    view.querySelector('#ok').textContent = ' 已儲存';
  };
  view.querySelector('#clear').onclick = () => data.clearCache();
}

const pages = { home, watch, reports, news: newsPage, settings, stock };
const titles = { home: 'Dream Finance', watch: '自選股', reports: '分析中心', news: '財經新聞', settings: '設定' };

async function route() {
  const [page = 'home', ...args] = location.hash.slice(2).split('/').filter(Boolean).map(decodeURIComponent);
  const g = ++generation;
  document.getElementById('title').textContent = page === 'stock' ? `${args[2]} ${args[1]}` : titles[page] ?? 'Dream Finance';
  document.getElementById('back').hidden = page !== 'stock';
  document.querySelectorAll('#tabs a').forEach((a) => a.classList.toggle('on', a.getAttribute('href') === '#/' + page));
  window.scrollTo(0, 0);
  await (pages[page] ?? home)(g, ...args);
}
document.getElementById('back').onclick = () => history.back();
window.addEventListener('hashchange', route);
// 視窗大小改變時重畫圖表
let resizing, lastWidth = window.innerWidth;
window.addEventListener('resize', () => {
  clearTimeout(resizing);
  resizing = setTimeout(() => {
    if (window.innerWidth === lastWidth) return;
    lastWidth = window.innerWidth;
    view.querySelector('[data-n].on')?.click();
  }, 200);
});
route();
