// 特效管理中心介面
import { CATEGORIES, EFFECTS, byId } from './catalog.js';
import { THEMES, COMBOS, ULTIMATE, PEAK, CINEMA } from './presets.js';

const CINEMA_KEY = 'sakura-dream-3d.cinema.v1';
const MINE_KEY = 'sakura-dream-3d.vfx.mine.v1';
const el = (tag, props = {}, ...children) => {
  const node = Object.assign(document.createElement(tag), props);
  node.append(...children);
  return node;
};

export function mountVfx(root, vfx, { applyPreset, currentView, storage, toast, onPeak = () => {} }) {
  let category = CATEGORIES[0].id;
  let auto = null;
  let mine = [];
  try { mine = (JSON.parse(storage?.getItem(MINE_KEY)) ?? []).filter((c) => c?.name && Array.isArray(c.effects)); } catch { /* 略過 */ }
  const saveMine = () => { try { storage?.setItem(MINE_KEY, JSON.stringify(mine)); } catch { /* 略過 */ } };

  const thumbs = new Map();
  const queue = [];
  let drawing = false;
  function drawNext() {
    const id = queue.shift();
    if (id === undefined) { drawing = false; return; }
    const canvas = thumbs.get(id);
    if (canvas && !canvas.dataset.ready && root.classList.contains('open')) {
      vfx.thumbnail(id, canvas);
      canvas.dataset.ready = '1';
    }
    requestAnimationFrame(drawNext);
  }
  function requestThumbs() {
    for (const e of EFFECTS.filter((x) => x.category === category)) if (!thumbs.get(e.id)?.dataset.ready && !queue.includes(e.id)) queue.push(e.id);
    if (!drawing && queue.length) { drawing = true; requestAnimationFrame(drawNext); }
  }

  const button = (text, onclick, extra = {}) => el('button', { textContent: text, onclick, type: 'button', ...extra });

  function card(e) {
    let canvas = thumbs.get(e.id);
    if (!canvas) thumbs.set(e.id, (canvas = el('canvas', { width: 192, height: 128, className: 'thumb' })));
    canvas.title = `預覽 ${e.name}`;
    canvas.onclick = () => vfx.preview(e.id);
    const p = vfx.get(e.id);
    const slider = (label, key, min, max) => {
      const input = el('input', { type: 'range', min, max, step: 0.1, value: p[key] });
      input.dataset.key = key;
      input.oninput = () => vfx.set(e.id, key, Number(input.value));
      return el('label', { className: 'slider' }, label, input);
    };
    const controls = el('div', { className: 'fx-controls' }, slider('強度', 'intensity', 0.1, 2), slider('速度', 'speed', 0.2, 3));
    if (e.color) {
      const input = el('input', { type: 'color', value: p.color });
      input.oninput = () => vfx.set(e.id, 'color', input.value);
      controls.append(el('label', { className: 'slider' }, '顏色', input, button('原色', () => { vfx.set(e.id, 'color', e.color); input.value = e.color; }, { className: 'small' })));
    }
    if (e.replay) controls.append(button('↻ 重播', () => vfx.replay(e.id), { className: 'small replay' }));
    const node = el('div', { className: 'fx' }, canvas,
      el('div', { className: 'fx-head' }, el('b', { textContent: e.name })),
      el('div', { className: 'chips' },
        button('開啟', () => { stopAuto(); vfx.preview(null); vfx.enable(e.id); }, { className: 'small on' }),
        button('關閉', () => { stopAuto(); vfx.disable(e.id); }, { className: 'small off' }),
        button('預覽', () => vfx.preview(e.id), { className: 'small see' }),
        button('調整', () => node.classList.toggle('more'), { className: 'small tune' })),
      controls);
    node.dataset.id = e.id;
    return node;
  }

  const list = el('div', { className: 'fx-list' });
  const tabs = el('div', { className: 'chips' });
  const current = el('div', { className: 'chips', id: 'vfx-current' });
  const banner = el('div', { className: 'preview-bar', hidden: true });
  const count = el('small', {});
  const mineBox = el('div', { className: 'chips' });

  function refresh() {
    for (const node of list.children) {
      const id = node.dataset.id;
      node.classList.toggle('active', vfx.isOn(id));
      node.querySelector('.on').setAttribute('aria-pressed', vfx.isOn(id));
      node.querySelector('.off').disabled = !vfx.isOn(id);
    }
    current.replaceChildren(...[...vfx.active].map((id) => button(`${byId[id].name} ✕`, () => { stopAuto(); vfx.disable(id); }, { className: 'small' })));
    if (!vfx.active.size) current.append(el('small', { textContent: '尚未開啟任何特效' }));
    count.textContent = `已開啟 ${vfx.active.size} 種｜粒子約 ${vfx.particleCount ?? 0} 顆`;
    const p = vfx.previewing;
    banner.hidden = !p;
    if (p) {
      banner.replaceChildren(el('b', { textContent: `單獨預覽中：${byId[p].name}` }), el('small', { textContent: '可拖曳旋轉場景' }),
        button('加入組合', () => { vfx.preview(null); vfx.enable(p); }, { className: 'small' }),
        button('回到組合', () => vfx.preview(null), { className: 'small', id: 'end-preview' }));
    }
  }

  function showCategory(id) {
    category = id;
    for (const b of tabs.children) b.setAttribute('aria-pressed', b.dataset.id === id);
    list.replaceChildren(...EFFECTS.filter((e) => e.category === id).map(card));
    queue.length = 0;
    requestThumbs();
    refresh();
  }
  tabs.append(...CATEGORIES.map((c) => { const b = button(c.name, () => showCategory(c.id), { className: 'small' }); b.dataset.id = c.id; return b; }));

  const usePreset = (preset) => {
    stopAuto();
    if (preset.view) applyPreset(preset);
    const skip = vfx.world.small ? preset.skipOnSmall ?? [] : [];
    vfx.setActive(preset.effects.filter((id) => !skip.includes(id)), preset.colors, preset.levels ?? {});
    showCategory(category);
    toast(preset.name);
  };

  function renderMine() {
    mineBox.replaceChildren(...mine.map((combo, i) => el('span', { className: 'mine' },
      button(combo.name, () => usePreset(combo), { className: 'small' }),
      button('✕', () => { mine.splice(i, 1); saveMine(); renderMine(); }, { className: 'small', ariaLabel: `刪除 ${combo.name}` }))));
  }

  /* 光影引擎與巔峰模式 */
  const { world } = vfx;
  let beforePeak = null;
  const cinemaBox = el('div', { className: 'chips', id: 'cinema' }, ...CINEMA.map(([key, name]) => button(name, () => setCinema({ [key]: !world.cinema[key] }), { id: `cinema-${key}` })));
  const peakButton = button('', () => (peakOn() ? endPeak() : startPeak()), { className: 'wide peak', id: 'peak' });
  const peakOn = () => CINEMA.every(([key]) => world.cinema[key]);
  function setCinema(changes) {
    for (const [key, on] of Object.entries(changes)) world.setCinema(key, on);
    CINEMA.forEach(([key], i) => cinemaBox.children[i].setAttribute('aria-pressed', world.cinema[key]));
    peakButton.textContent = peakOn() ? '⏹ 結束巔峰模式' : '👑 巔峰模式';
    document.body.classList.toggle('cinema', world.cinema.camera);
    try { storage?.setItem(CINEMA_KEY, JSON.stringify(world.cinema)); } catch { /* 略過 */ }
  }
  const allCinema = (on) => Object.fromEntries(CINEMA.map(([key]) => [key, on]));
  function startPeak() {
    stopAuto();
    const pick = (key) => Object.fromEntries([...vfx.active].map((id) => [id, vfx.get(id)[key]]));
    beforePeak = { ids: [...vfx.active], colors: pick('color'), levels: pick('intensity') };
    usePreset(PEAK);
    setCinema(allCinema(true));
    if (!world.state.paused) world.state.growth = Math.min(world.state.growth, 0.55); // 從開花瞬間開場
    onPeak();
  }
  function endPeak() {
    setCinema(allCinema(false));
    if (beforePeak) vfx.setActive(beforePeak.ids, beforePeak.colors, beforePeak.levels);
    else vfx.disableAll();
    beforePeak = null;
  }
  let savedCinema = {};
  try { savedCinema = JSON.parse(storage?.getItem(CINEMA_KEY)) ?? {}; } catch { /* 略過 */ }
  setCinema(Object.fromEntries(CINEMA.map(([key]) => [key, savedCinema[key] === true])));

  /* 自動播放 */
  const seconds = el('input', { type: 'range', min: 4, max: 40, value: 12, id: 'auto-seconds' });
  const secondsLabel = el('span', { textContent: '12 秒' });
  const mode = el('select', { id: 'auto-mode' }, el('option', { value: 'themes', textContent: '循環五大主題特效' }), el('option', { value: 'category', textContent: '逐一展示目前分類' }));
  const autoButton = button('▶ 自動播放', () => (auto ? stopAuto() : startAuto()), { id: 'auto-play', ariaPressed: 'false' });
  function step() {
    if (mode.value === 'themes') {
      const theme = THEMES[auto.index % THEMES.length];
      vfx.setActive(theme.effects, theme.colors, {});
    } else {
      const effects = EFFECTS.filter((e) => e.category === category);
      vfx.setActive([effects[auto.index % effects.length].id]);
    }
    auto.index++;
  }
  function startAuto() {
    const pick = (key) => Object.fromEntries([...vfx.active].map((id) => [id, vfx.get(id)[key]]));
    auto = { index: 0, before: [...vfx.active], colors: pick('color'), levels: pick('intensity') };
    step();
    auto.timer = setInterval(step, Number(seconds.value) * 1000);
    autoButton.textContent = '⏹ 停止自動播放';
    autoButton.ariaPressed = 'true';
  }
  function stopAuto() {
    if (!auto) return;
    clearInterval(auto.timer);
    const { before, colors, levels } = auto;
    auto = null;
    vfx.setActive(before, colors, levels);
    autoButton.textContent = '▶ 自動播放';
    autoButton.ariaPressed = 'false';
  }
  seconds.oninput = () => {
    secondsLabel.textContent = `${seconds.value} 秒`;
    if (auto) { clearInterval(auto.timer); auto.timer = setInterval(step, Number(seconds.value) * 1000); }
  };

  const quality = el('select', { id: 'vfx-quality' }, el('option', { value: 'high', textContent: '高品質' }), el('option', { value: 'mid', textContent: '中（手機建議）' }), el('option', { value: 'low', textContent: '省電' }));
  quality.value = vfx.quality >= 1 ? 'high' : 'mid';
  quality.onchange = () => vfx.setQuality(quality.value);

  root.replaceChildren(
    el('h1', { textContent: '特效管理中心' }), count, banner,
    button('⛔ 關閉全部特效', () => { stopAuto(); beforePeak = null; setCinema(allCinema(false)); vfx.disableAll(); }, { className: 'wide', id: 'vfx-off' }),
    peakButton, el('h2', { textContent: '光影引擎（可單獨開關）' }), cinemaBox,
    button('✨ 極致華麗（特效全開）', () => usePreset(ULTIMATE), { className: 'wide ultimate', id: 'ultimate' }),
    el('h2', { textContent: '五大主題（一鍵切換，含背景與音樂）' }),
    el('div', { className: 'chips', id: 'themes' }, ...THEMES.map((t) => button(t.name, () => usePreset(t)))),
    el('h2', { textContent: '組合範例' }),
    el('div', { className: 'chips', id: 'combos' }, ...COMBOS.map((c) => button(c.name, () => usePreset(c)))),
    el('h2', { textContent: '目前組合（點一下移除）' }), current,
    button('💾 儲存這個組合', () => {
      if (!vfx.active.size) { toast('請先開啟特效'); return; }
      const effects = [...vfx.active];
      let n = 1;
      while (mine.some((c) => c.name === `我的組合 ${n}`)) n++;
      mine.push({ name: `我的組合 ${n}`, effects, colors: Object.fromEntries(effects.map((id) => [id, vfx.get(id).color])), levels: Object.fromEntries(effects.map((id) => [id, vfx.get(id).intensity])), view: currentView() });
      saveMine();
      renderMine();
    }, { className: 'wide', id: 'save-combo' }), mineBox,
    el('h2', { textContent: '自動播放' }), mode, el('label', { className: 'slider' }, '循環時間', seconds, secondsLabel), autoButton,
    el('h2', { textContent: '效能' }), quality,
    el('h2', { textContent: '全部特效' }), tabs, list,
  );

  vfx.on(refresh);
  renderMine();
  showCategory(category);
  return { onOpen: requestThumbs, stopAuto };
}
