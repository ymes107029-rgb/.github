import { TRACKS, SCENES, AMBIENCE, SFX } from './data.js';
import { compose } from './compose.js';
import { stepTrack, afterEnd, LOOP_MODES } from './playlist.js';
import { loadSettings, saveSettings } from './settings.js';
import { playNote, reverbImpulse } from './synth.js';
import { createLayer } from './ambience.js';
import { renderSfx, MIN_GAP } from './sfx.js';

export const FADE = 1.5;
const LOOKAHEAD = 1.3; // 背景分頁的計時器約 1 秒一次，需大於 1
const TICK_MS = 100;
const BUS_TRIM = { music: 1.1, ambient: 0.9, sfx: 1.2 };

function ramp(param, value, now, seconds) {
  if (param.cancelAndHoldAtTime) param.cancelAndHoldAtTime(now);
  else { const v = param.value; param.cancelScheduledValues(now); param.setValueAtTime(v, now); }
  param.linearRampToValueAtTime(value, now + seconds);
}

export class AudioSystem {
  constructor({ storage = null, createContext, autoTick = true } = {}) {
    this.storage = storage;
    this.settings = loadSettings(storage);
    this.createContext = createContext ?? (() => {
      const Ctx = globalThis.AudioContext ?? globalThis.webkitAudioContext;
      return Ctx ? new Ctx() : null;
    });
    this.autoTick = autoTick;
    this.ctx = null;
    this.playing = false;
    this.position = 0; // 暫停時保存的播放位置
    this.deck = null;
    this.retiring = [];
    this.layers = new Map();
    this.dyingLayers = [];
    this.history = [];
    this.scores = new Map();
    this.lastSfx = {};
    this.windLevel = 0.3;
    this.listeners = new Set();
  }

  /* ---------- 生命週期 ---------- */

  /** 只能在使用者手勢（點擊、觸控、按鍵）中呼叫。可重複呼叫。 */
  unlock() {
    if (!this.ctx) {
      const ctx = this.createContext();
      if (!ctx) return false;
      this.ctx = ctx;
      this.#buildGraph();
      // iOS：在手勢中播放一個無聲緩衝以啟用音訊
      const s = ctx.createBufferSource();
      s.buffer = ctx.createBuffer(1, 1, ctx.sampleRate);
      s.connect(ctx.destination);
      s.start();
      if (this.autoTick) this.timer = setInterval(() => this.tick(), TICK_MS);
      this.#syncAmbience();
    }
    this.resumeContext();
    return true;
  }

  resumeContext() {
    if (this.ctx && this.ctx.state !== 'running' && this.ctx.state !== 'closed') this.ctx.resume?.()?.catch(() => {});
  }

  destroy() {
    clearInterval(this.timer);
    this.deck?.gain.disconnect();
    for (const d of this.retiring) d.gain.disconnect();
    for (const l of [...this.layers.values(), ...this.dyingLayers]) l.dispose();
    this.deck = null; this.retiring = []; this.layers.clear(); this.dyingLayers = [];
    this.ctx?.close?.();
    this.ctx = null;
  }

  #buildGraph() {
    const ctx = this.ctx;
    this.master = ctx.createGain();
    const limiter = ctx.createDynamicsCompressor();
    limiter.threshold.value = -10;
    limiter.ratio.value = 12;
    this.analyser = ctx.createAnalyser();
    this.analyser.fftSize = 2048;
    this.master.connect(limiter).connect(this.analyser).connect(ctx.destination);
    this.bus = {};
    this.input = {};
    for (const name of ['music', 'ambient', 'sfx']) {
      const g = ctx.createGain();
      g.connect(this.master);
      this.bus[name] = g;
      const input = ctx.createGain();
      input.connect(g);
      if (name !== 'ambient') {
        const verb = ctx.createConvolver();
        verb.buffer = reverbImpulse(ctx);
        const wet = ctx.createGain();
        wet.gain.value = 0.22;
        input.connect(verb).connect(wet).connect(g);
      }
      this.input[name] = input;
      g.gain.value = this.#busLevel(name);
    }
    this.master.gain.value = this.#masterLevel();
  }

  #masterLevel() { return this.settings.muted ? 0 : this.settings.volume.master; }
  #busLevel(name) { return this.settings.enabled[name] ? this.settings.volume[name] * BUS_TRIM[name] : 0; }

  /* ---------- 狀態 ---------- */

  on(fn) { this.listeners.add(fn); return () => this.listeners.delete(fn); }
  #changed() { saveSettings(this.storage, this.settings); for (const fn of this.listeners) fn(this.getState()); }

  getState() {
    const track = TRACKS.find((t) => t.id === this.settings.trackId);
    return {
      ...structuredClone(this.settings),
      track,
      playing: this.playing,
      position: this.getPosition(),
      duration: this.#score(track.id).duration,
      unlocked: !!this.ctx,
    };
  }

  getPosition() {
    const raw = this.playing && this.deck ? this.ctx.currentTime - this.deck.startAt : this.position;
    return Math.max(0, Math.min(raw, this.#score(this.settings.trackId).duration));
  }

  #score(id) {
    if (!this.scores.has(id)) this.scores.set(id, compose(TRACKS.find((t) => t.id === id)));
    return this.scores.get(id);
  }

  /* ---------- 背景音樂 ---------- */

  play(trackId) {
    if (!this.unlock()) return;
    const switching = trackId && trackId !== this.settings.trackId;
    if (switching) this.#select(trackId);
    this.settings.enabled.music = true;
    ramp(this.bus.music.gain, this.#busLevel('music'), this.ctx.currentTime, 0.1);
    if (switching || !this.playing) this.#startDeck(this.position, switching ? FADE : 0.5);
    this.playing = true;
    this.tick();
    this.#changed();
  }

  pause() {
    if (!this.playing) return;
    this.position = this.getPosition();
    this.playing = false;
    this.#retire(0.4);
    this.#changed();
  }

  toggle() { this.playing ? this.pause() : this.play(); }

  #select(trackId, remember = true) {
    if (!TRACKS.some((t) => t.id === trackId)) return;
    if (remember) {
      this.history.push(this.settings.trackId);
      if (this.history.length > TRACKS.length) this.history.shift();
    }
    this.settings.trackId = trackId;
    this.position = 0;
  }

  /** 換曲；播放中會交叉淡化，暫停中只更換曲目。 */
  setTrack(trackId, remember = true) {
    if (trackId === this.settings.trackId) return;
    this.#select(trackId, remember);
    if (this.playing) { this.#startDeck(0, FADE); this.tick(); }
    this.#changed();
  }

  #step(direction) {
    const back = direction < 0 && this.settings.shuffle && this.history.length > 0;
    const id = stepTrack(TRACKS.map((t) => t.id), this.settings.trackId, direction, {
      shuffle: this.settings.shuffle, history: this.history,
    });
    if (back) this.history.pop();
    this.setTrack(id, !back);
  }
  next() { this.#step(1); }
  prev() { this.#step(-1); }

  selectCategory(category) {
    const first = TRACKS.find((t) => t.category === category);
    if (first) this.setTrack(first.id);
  }

  seek(seconds) {
    const max = this.#score(this.settings.trackId).duration - 0.1;
    this.position = Math.max(0, Math.min(seconds, max));
    if (this.playing) { this.#startDeck(this.position, 0.3); this.tick(); }
    this.#changed();
  }

  setLoop(mode) { if (LOOP_MODES.includes(mode)) { this.settings.loop = mode; this.#changed(); } }
  setShuffle(on) { this.settings.shuffle = !!on; this.history = []; this.#changed(); }

  #startDeck(offset, fade) {
    const now = this.ctx.currentTime;
    this.#retire(fade);
    const gain = this.ctx.createGain();
    gain.gain.value = 0;
    gain.gain.setValueAtTime(0, now);
    gain.gain.linearRampToValueAtTime(1, now + fade);
    gain.connect(this.input.music);
    const score = this.#score(this.settings.trackId);
    let index = score.events.findIndex((e) => e.t >= offset - 0.02);
    if (index < 0) index = score.events.length;
    this.deck = { trackId: this.settings.trackId, gain, score, index, startAt: now - offset };
  }

  #retire(fade) {
    const d = this.deck;
    if (!d) return;
    this.deck = null;
    const now = this.ctx.currentTime;
    ramp(d.gain.gain, 0, now, fade);
    d.endAt = now + fade;
    this.retiring.push(d);
    // 快速連續切歌時，最多保留一個淡出中的聲部
    while (this.retiring.length > 1) this.retiring.shift().gain.disconnect();
  }

  /* ---------- 排程 ---------- */

  tick() {
    if (!this.ctx) return;
    const now = this.ctx.currentTime;
    const until = now + LOOKAHEAD;

    this.retiring = this.retiring.filter((d) => (now < d.endAt + 0.05 ? true : (d.gain.disconnect(), false)));
    this.dyingLayers = this.dyingLayers.filter((l) => (now < l.endAt + 0.05 ? true : (l.dispose(), false)));

    if (this.playing && this.deck && now - this.deck.startAt >= this.deck.score.duration) this.#onTrackEnd();

    const d = this.deck;
    if (d) {
      const { events } = d.score;
      while (d.index < events.length && d.startAt + events[d.index].t < until) {
        const e = events[d.index++];
        const at = d.startAt + e.t;
        if (at >= now - 0.05) playNote(this.ctx, d.gain, e.inst, e.midi, Math.max(at, now), e.dur, e.vel);
      }
    }
    for (const layer of this.layers.values()) layer.tick(now, until);
  }

  #onTrackEnd() {
    const ids = TRACKS.map((t) => t.id);
    const id = afterEnd(ids, this.settings.trackId, this.settings.loop, {
      shuffle: this.settings.shuffle, history: this.history,
    });
    if (id === null) {
      this.playing = false;
      this.position = 0;
      this.#retire(0.5);
    } else {
      if (id !== this.settings.trackId) this.#select(id);
      this.position = 0;
      this.#startDeck(0, id === this.deck.trackId ? 0.05 : FADE);
    }
    this.#changed();
  }

  /* ---------- 環境音 ---------- */

  setAmbience(id, level) {
    if (!AMBIENCE.some((a) => a.id === id)) return;
    if (level > 0) this.settings.ambience[id] = Math.min(1, level);
    else delete this.settings.ambience[id];
    this.#syncAmbience();
    this.#changed();
  }

  setWindLevel(v) {
    this.windLevel = Math.max(0, Math.min(1, v));
    this.#syncAmbience();
  }

  #layerGain(id) {
    const base = this.settings.ambience[id] ?? 0;
    return id === 'wind' ? base * (0.5 + this.windLevel * 1.6) : base;
  }

  /** 讓實際播放中的圖層與設定一致；同一種環境音永遠只有一層。 */
  #syncAmbience() {
    if (!this.ctx) return;
    const now = this.ctx.currentTime;
    const on = this.settings.enabled.ambient;
    for (const [id, layer] of this.layers) {
      if (on && this.settings.ambience[id]) continue;
      this.layers.delete(id);
      ramp(layer.out.gain, 0, now, FADE);
      layer.endAt = now + FADE;
      this.dyingLayers.push(layer);
    }
    if (!on) return;
    for (const id of Object.keys(this.settings.ambience)) {
      let layer = this.layers.get(id);
      if (!layer) {
        // 若同種圖層還在淡出，立刻清掉再建新的
        this.dyingLayers = this.dyingLayers.filter((l) => (l.id === id ? (l.dispose(), false) : true));
        layer = createLayer(this.ctx, id, this.input.ambient);
        this.layers.set(id, layer);
        ramp(layer.out.gain, this.#layerGain(id), now, FADE);
      } else ramp(layer.out.gain, this.#layerGain(id), now, 0.3);
    }
  }

  /* ---------- 互動音效 ---------- */

  playSfx(name, plant = 'sakura') {
    if (!SFX.includes(name) || !this.ctx || !this.settings.enabled.sfx || this.settings.muted) return false;
    const now = this.ctx.currentTime;
    if (now - (this.lastSfx[name] ?? -99) < MIN_GAP[name]) return false;
    this.lastSfx[name] = now;
    renderSfx(this.ctx, this.input.sfx, name, plant, now + 0.01);
    return true;
  }

  /* ---------- 音量與開關 ---------- */

  setVolume(name, value) {
    if (!(name in this.settings.volume) || !Number.isFinite(value)) return;
    this.settings.volume[name] = Math.max(0, Math.min(1, value));
    if (this.ctx) {
      const node = name === 'master' ? this.master : this.bus[name];
      ramp(node.gain, name === 'master' ? this.#masterLevel() : this.#busLevel(name), this.ctx.currentTime, 0.08);
    }
    this.#changed();
  }

  setEnabled(name, on) {
    if (!(name in this.settings.enabled)) return;
    on = !!on;
    if (name === 'music') {
      if (!on) { this.resumeMusic = this.playing; this.pause(); this.settings.enabled.music = false; }
      else {
        this.settings.enabled.music = true;
        if (this.resumeMusic) { this.play(); return; }
      }
    } else this.settings.enabled[name] = on;
    if (this.ctx) ramp(this.bus[name].gain, this.#busLevel(name), this.ctx.currentTime, name === 'sfx' ? 0.1 : 0.4);
    if (name === 'ambient') this.#syncAmbience();
    this.#changed();
  }

  setMuted(muted) {
    this.settings.muted = !!muted;
    if (this.ctx) ramp(this.master.gain, this.#masterLevel(), this.ctx.currentTime, 0.15);
    this.#changed();
  }

  /* ---------- 場景同步 ---------- */

  setAuto(on, sceneId) {
    this.settings.auto = !!on;
    if (on && sceneId) this.applyScene(sceneId);
    else this.#changed();
  }

  /** 自動切換開啟時套用推薦曲目與環境音；不會讓暫停中的音樂開始播放。 */
  applyScene(sceneId) {
    const scene = SCENES[sceneId];
    if (!scene || !this.settings.auto) return false;
    this.settings.ambience = { ...scene.ambience };
    this.#syncAmbience();
    this.setTrack(scene.track);
    this.#changed();
    return true;
  }
}
