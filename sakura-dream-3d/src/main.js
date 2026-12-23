import { AudioSystem } from './audio/AudioSystem.js';
import { PLANTS, SCENES } from './audio/data.js';
import { createWorld } from './scene/world.js';
import { stageName, stageIndex, STAGES, GROW_SECONDS } from './scene/growth.js';
import { FORMS, FORM_PLANTS } from './scene/tree.js';
import { BACKDROPS } from './scene/backdrop.js';
import { STYLES } from './scene/palette.js';
import { mountPlayer } from './ui/player.js';

const $ = (id) => document.getElementById(id);
const VIEW_KEY = 'sakura-dream-3d.view.v1';
let storage = null;
try { storage = window.localStorage; } catch { /* 沙盒環境可能禁止 */ }

const view = { plant: 'sakura', form: 'round', style: 'natural', backdrop: 'stars', season: 'spring', night: false, wind: 30 };
try {
  const saved = JSON.parse(storage?.getItem(VIEW_KEY));
  if (PLANTS.some((p) => p.id === saved?.plant)) view.plant = saved.plant;
  if (['spring', 'summer', 'autumn', 'winter'].includes(saved?.season)) view.season = saved.season;
  if (FORMS.some((f) => f.id === saved?.form)) view.form = saved.form;
  if (STYLES.some((s) => s.id === saved?.style)) view.style = saved.style;
  if (BACKDROPS.some((b) => b.id === saved?.backdrop)) view.backdrop = saved.backdrop;
  if (typeof saved?.night === 'boolean') view.night = saved.night;
  if (Number.isFinite(saved?.wind)) view.wind = Math.max(0, Math.min(100, saved.wind));
} catch { /* 使用預設值 */ }
const saveView = () => { try { storage?.setItem(VIEW_KEY, JSON.stringify(view)); } catch { /* 略過 */ } };
const sceneId = () => (view.night ? 'night' : view.season);

const audio = new AudioSystem({ storage });

let world = null;
let toastTimer;
function toast(text) {
  $('toast').textContent = text;
  $('toast').classList.add('show');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => $('toast').classList.remove('show'), 1800);
}

try {
  world = createWorld($('scene'), {
    onMilestone: (m) => { audio.playSfx(m.sfx, view.plant); toast(m.label); },
    onPetal: () => audio.playSfx('petal', view.plant),
    onClick: () => { audio.playSfx('click', view.plant); toast(`${PLANTS.find((p) => p.id === view.plant).name}｜${stageName(world.state.growth)}`); },
  });
  world.setForm(view.form);
  world.setStyle(view.style);
  world.setBackdrop(view.backdrop);
  world.setPlant(view.plant);
  world.setSeason(view.season, view.night);
  world.setWind(view.wind / 100);
} catch (error) {
  console.error(error);
  $('no-webgl').hidden = false;
}
audio.setWindLevel(view.wind / 100);

mountPlayer(audio, { getScene: sceneId });

const syncWeather = () => {
  const s = audio.settings;
  world?.setWeather(!!s.ambience.rain, !!s.ambience.snow || view.season === 'winter');
};
audio.on(syncWeather);

/* ---------- 場景控制 ---------- */
function choices(container, items, current, pick) {
  container.replaceChildren(...items.map((item) => {
    const b = document.createElement('button');
    b.textContent = item.name;
    b.dataset.id = item.id;
    b.setAttribute('aria-pressed', item.id === current());
    b.onclick = () => {
      if (item.id === current()) return;
      pick(item.id);
      for (const other of container.children) other.setAttribute('aria-pressed', other.dataset.id === current());
    };
    return b;
  }));
}

choices($('plants'), PLANTS, () => view.plant, (id) => {
  view.plant = id;
  audio.unlock();
  audio.playSfx('switchPlant', id);
  world?.setPlant(id);
  syncForms();
  saveView();
});
// 竹子、松樹、紫藤、柳樹的外形固定
const syncForms = () => { for (const b of $('forms').children) b.disabled = !FORM_PLANTS.includes(view.plant); };
choices($('forms'), FORMS, () => view.form, (id) => {
  view.form = id;
  audio.unlock();
  audio.playSfx('switchPlant', view.plant);
  world?.setForm(id);
  saveView();
});
choices($('styles'), STYLES, () => view.style, (id) => {
  view.style = id;
  audio.unlock();
  audio.playSfx('click', view.plant);
  world?.setStyle(id);
  saveView();
});
syncForms();
choices($('backdrops'), BACKDROPS, () => view.backdrop, (id) => {
  view.backdrop = id;
  audio.unlock();
  audio.playSfx('click', view.plant);
  world?.setBackdrop(id);
  saveView();
});

function changeScene() {
  audio.unlock();
  world?.setSeason(view.season, view.night);
  audio.applyScene(sceneId());
  syncWeather();
  saveView();
}
choices($('seasons'), ['spring', 'summer', 'autumn', 'winter'].map((id) => ({ id, name: SCENES[id].name })), () => view.season, (id) => {
  view.season = id;
  changeScene();
});
$('night').checked = view.night;
$('night').onchange = (e) => { view.night = e.target.checked; changeScene(); };

let windMark = view.wind;
$('wind').value = view.wind;
$('wind').oninput = (e) => {
  view.wind = Number(e.target.value);
  world?.setWind(view.wind / 100);
  audio.unlock();
  audio.setWindLevel(view.wind / 100);
  if (view.wind - windMark >= 10) { audio.playSfx('windUp', view.plant); windMark = view.wind; }
  else if (view.wind < windMark) windMark = view.wind;
  saveView();
};

$('replant').onclick = () => { audio.unlock(); world?.replant(); };
$('freeze').onclick = () => {
  const paused = !world?.state.paused;
  world?.setPaused(paused);
  $('freeze').textContent = paused ? '▶ 繼續動畫' : '⏸ 暫停動畫';
  $('freeze').setAttribute('aria-pressed', paused);
};

for (const toggle of document.querySelectorAll('[data-panel]')) {
  toggle.onclick = () => {
    const target = $(toggle.dataset.panel);
    const open = target.classList.toggle('open');
    toggle.setAttribute('aria-expanded', open);
    for (const other of document.querySelectorAll('[data-panel]')) {
      // 寬螢幕可同時開兩個面板；手機一次只開一個
      if (other === toggle || !open || window.innerWidth > 760) continue;
      $(other.dataset.panel).classList.remove('open');
      other.setAttribute('aria-expanded', false);
    }
    world?.setInset(open && window.innerWidth <= 760 ? target.offsetHeight : 0);
  };
}

/* ---------- 音訊啟動（瀏覽器規定必須由使用者操作） ---------- */
$('start-sound').onclick = () => {
  audio.setMuted(false);
  audio.unlock();
  if (audio.settings.auto) audio.applyScene(sceneId());
  if (audio.settings.enabled.music) audio.play(); // 尊重使用者先前關閉的開關
  $('welcome').hidden = true;
  world?.replant();
};
$('start-quiet').onclick = () => {
  audio.setMuted(true);
  if (audio.settings.auto) audio.applyScene(sceneId());
  $('welcome').hidden = true;
  world?.replant();
};
// 轉成橫向或桌面寬度時，取消鏡頭偏移
window.addEventListener('resize', () => {
  const panel = document.querySelector('.panel.open');
  world?.setInset(panel && window.innerWidth <= 760 ? panel.offsetHeight : 0);
});
// 手機鎖屏或切換 App 後，音訊可能被系統中斷，下次操作時恢復
for (const type of ['pointerup', 'keydown']) window.addEventListener(type, () => audio.resumeContext());
document.addEventListener('visibilitychange', () => { if (!document.hidden) audio.resumeContext(); });

const stageItems = STAGES.map((s) => Object.assign(document.createElement('li'), { textContent: s.name }));
$('stages').firstElementChild.replaceChildren(...stageItems);
setInterval(() => {
  const g = world?.state.growth ?? 0;
  const now = stageIndex(g);
  stageItems.forEach((li, i) => { li.className = i < now ? 'done' : i === now ? 'now' : ''; });
  $('stages').style.setProperty('--progress', `${g * 100}%`);
  $('stages').lastElementChild.textContent = `00:${String(Math.floor(g * GROW_SECONDS)).padStart(2, '0')}`;
}, 150);

syncWeather();
window.sakura = { audio, world }; // 供測試與除錯
