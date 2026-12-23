import { CATEGORIES, TRACKS, AMBIENCE } from '../audio/data.js';
import { LOOP_MODES } from '../audio/playlist.js';

const LOOP_LABEL = { all: '🔁 全部循環', one: '🔂 單曲循環', off: '➡️ 不循環' };
export const clock = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

export function mountPlayer(audio, { getScene }) {
  const $ = (id) => document.getElementById(id);

  $('categories').replaceChildren(...CATEGORIES.map((c) => {
    const b = document.createElement('button');
    b.textContent = c.name;
    b.dataset.category = c.id;
    b.onclick = () => audio.selectCategory(c.id);
    return b;
  }));
  $('ambience').replaceChildren(...AMBIENCE.map((a) => {
    const b = document.createElement('button');
    b.textContent = a.name;
    b.dataset.ambience = a.id;
    b.onclick = () => {
      audio.unlock();
      audio.setAmbience(a.id, audio.settings.ambience[a.id] ? 0 : 0.8);
    };
    return b;
  }));
  $('track-list').replaceChildren(...TRACKS.map((t) => {
    const o = document.createElement('option');
    o.value = t.id;
    o.textContent = `${CATEGORIES.find((c) => c.id === t.category).name}｜${t.name}`;
    return o;
  }));

  $('track-list').onchange = (e) => audio.setTrack(e.target.value);
  $('play').onclick = () => audio.toggle();
  $('prev').onclick = () => { audio.unlock(); audio.prev(); };
  $('next').onclick = () => { audio.unlock(); audio.next(); };
  $('loop').onclick = () => audio.setLoop(LOOP_MODES[(LOOP_MODES.indexOf(audio.settings.loop) + 1) % LOOP_MODES.length]);
  $('shuffle').onclick = () => audio.setShuffle(!audio.settings.shuffle);
  $('mute').onclick = () => { audio.unlock(); audio.setMuted(!audio.settings.muted); };
  $('auto').onchange = (e) => audio.setAuto(e.target.checked, getScene());
  for (const name of ['music', 'ambient', 'sfx']) {
    $(`on-${name}`).onchange = (e) => { audio.unlock(); audio.setEnabled(name, e.target.checked); };
  }
  for (const input of document.querySelectorAll('[data-volume]')) {
    input.oninput = () => audio.setVolume(input.dataset.volume, input.value / 100);
  }

  let seeking = false;
  $('progress').oninput = () => { seeking = true; };
  $('progress').onchange = (e) => { seeking = false; audio.seek((e.target.value / 1000) * audio.getState().duration); };

  function renderTime() {
    const duration = audio.getState().duration;
    const pos = audio.getPosition();
    $('time').textContent = `${clock(pos)} / ${clock(duration)}`;
    if (!seeking) $('progress').value = Math.round((pos / duration) * 1000);
  }

  function render(s = audio.getState()) {
    $('track-name').textContent = s.track.name;
    $('track-category').textContent = CATEGORIES.find((c) => c.id === s.track.category).name;
    $('track-list').value = s.trackId;
    $('play').textContent = s.playing ? '⏸' : '▶';
    $('play').setAttribute('aria-label', s.playing ? '暫停' : s.position > 0 ? '繼續' : '播放');
    $('loop').textContent = LOOP_LABEL[s.loop];
    $('shuffle').setAttribute('aria-pressed', s.shuffle);
    $('shuffle').textContent = `🔀 隨機：${s.shuffle ? '開' : '關'}`;
    $('mute').setAttribute('aria-pressed', s.muted);
    $('mute').textContent = s.muted ? '🔇 解除靜音' : '🔊 全部靜音';
    $('auto').checked = s.auto;
    for (const name of ['music', 'ambient', 'sfx']) $(`on-${name}`).checked = s.enabled[name];
    for (const input of document.querySelectorAll('[data-volume]')) input.value = Math.round(s.volume[input.dataset.volume] * 100);
    for (const b of $('categories').children) b.setAttribute('aria-pressed', b.dataset.category === s.track.category);
    for (const b of $('ambience').children) b.setAttribute('aria-pressed', !!s.ambience[b.dataset.ambience]);
    renderTime();
  }

  audio.on(render);
  setInterval(renderTime, 250);
  render();
}
