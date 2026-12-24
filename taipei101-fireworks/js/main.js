// 介面、播放控制、自由視角與使用者發射的煙火
import * as THREE from 'three';
import { createEngine } from './engine.js';
import { DURATION, ledgeY } from './shared.js';
import { fit, C } from './show.js';
import { Choreo, WIND } from './fireworks.js';
import { boom, makeKit } from './audio.js';

/* 舞台尺寸與座標：手機直拿時舞台旋轉 90 度，觸控座標一併換算 */
const V = { w: 1, h: 1, turn: false };
const at = e => V.turn ? [e.clientY, innerWidth - e.clientX] : [e.clientX, e.clientY];
const $ = id => document.getElementById(id), canvas = $('view');
const I = {
  play: '<svg viewBox="0 0 24 24"><path class="f" d="M8 5l11 7-11 7z"/></svg>', pause: '<svg viewBox="0 0 24 24"><path d="M8 5v14M16 5v14"/></svg>', replay: '<svg viewBox="0 0 24 24"><path d="M5 12a7 7 0 1 0 2.2-5.1M5 4v4h4"/></svg>',
  on: '<svg viewBox="0 0 24 24"><path class="f" d="M4 10v4h3l4 4V6L7 10z"/><path d="M15 9a4 4 0 0 1 0 6M17.5 6.5a8 8 0 0 1 0 11"/></svg>', off: '<svg viewBox="0 0 24 24"><path class="f" d="M4 10v4h3l4 4V6L7 10z"/><path d="M15 9.5l5 5M20 9.5l-5 5"/></svg>',
  full: '<svg viewBox="0 0 24 24"><path d="M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5"/></svg>',
};
const mobile = matchMedia('(pointer:coarse)').matches, quality = mobile ? .6 : 1;
const S = { t: .5, playing: false, started: false, free: false, muted: false, ended: false, kind: 'peony', color: 'gold', scale: 1, level: 0, hq: false };
let eng, score = null, ac = null, src = null, gain = null, kit = null, lastTouch = 0;

/* ---------- 聲音 ---------- */
function stopAudio() { if (src) { src.onended = null; try { src.stop(); } catch {} src = null; } }
function syncAudio() {
  stopAudio(); if (!ac || !score || !S.playing || S.t >= DURATION) return;
  src = ac.createBufferSource(); src.buffer = score; src.connect(gain); src.start(0, S.t);
  src.t0 = ac.currentTime - S.t;
}
function unlockAudio() {
  if (ac) return; const A = window.AudioContext || window.webkitAudioContext; if (!A) return;
  ac = new A(); gain = ac.createGain(); gain.gain.value = S.muted ? 0 : 1; gain.connect(ac.destination); kit = makeKit(ac); ac.resume().then(syncAudio, () => {});
}

/* ---------- 視角 ---------- */
const orbit = { th: .7, ph: .2, r: 620, y: 290, tth: .7, tph: .2, tr: 620, ty: 290 };
function enterFree(fromCamera = true) {
  if (S.free) return; S.free = true;
  if (fromCamera) { const p = eng.camera.position, d = new THREE.Vector3(p.x, p.y - 290, p.z); orbit.r = orbit.tr = Math.min(Math.max(d.length(), 130), 1100); orbit.th = orbit.tth = Math.atan2(d.x, d.z); orbit.ph = orbit.tph = Math.asin(d.y / d.length()); orbit.y = 290; eng.camera.up.set(0, 1, 0); }
  $('mode').setAttribute('aria-pressed', 'true'); $('mode').textContent = '電影運鏡'; $('palette').hidden = false; hint('拖曳環繞，點一下夜空發射煙火');
}
function leaveFree() { S.free = false; $('mode').setAttribute('aria-pressed', 'false'); $('mode').textContent = '自由視角'; $('palette').hidden = true; }
function freeCamera(dt) {
  const o = orbit, k = 1 - Math.exp(-dt * 7); o.th += (o.tth - o.th) * k; o.ph += (o.tph - o.ph) * k; o.r += (o.tr - o.r) * k;
  const c = eng.camera, ce = Math.cos(o.ph); c.position.set(Math.sin(o.th) * ce * o.r, Math.max(290 + Math.sin(o.ph) * o.r, 14), Math.cos(o.th) * ce * o.r);
  c.up.set(0, 1, 0); c.lookAt(0, 290, 0); c.fov = fit(46, c.aspect);
}

/* ---------- 自己放煙火 ---------- */
const COLORS = { gold: ['#ffb64d', C.gold, C.amber], red: ['#ff4a3a', C.red, C.pink], pink: ['#ff5c9e', C.pink, C.violet], blue: ['#5a86ff', C.blue, C.cyan], green: ['#5cf08a', C.green, C.cyan], white: ['#fff3dc', C.white, C.gold] };
const KINDS = { peony: '菊花', willow: '金柳', ring: '光環', salvo: '齊射' };
const drop = l => { eng.scene.remove(l.show.group); if (l.show.fog) eng.fogScene.remove(l.show.fog); l.show.dispose(); eng.live.delete(l); };
let seed = 1; const now = () => performance.now() / 1000;
function launch(x, y) {
  const live = [...eng.live]; if (live.length > (mobile ? 5 : 9)) { drop(live[0]); }
  const ray = new THREE.Raycaster(); ray.setFromCamera(new THREE.Vector2(x / V.w * 2 - 1, 1 - y / V.h * 2), eng.camera);
  const n = eng.camera.position.clone().setY(0).normalize(), P = new THREE.Vector3(); if (!ray.ray.intersectPlane(new THREE.Plane(n, -35), P)) return;
  P.y = Math.min(Math.max(P.y, 60), 760); const lat = Math.hypot(P.x, P.z); if (lat > 420) { P.x *= 420 / lat; P.z *= 420 / lat; }
  const c = new Choreo(quality, seed++ * 7919), t = now(), [, c0, c1] = COLORS[S.color]; let lv = 0;
  for (let i = 0; i < 8; i++) if (Math.abs(ledgeY(i) + 40 - P.y) < Math.abs(ledgeY(lv) + 40 - P.y)) lv = i;
  if (S.kind === 'salvo') { for (let i = 0; i < 8; i++) c.fan(t + i * .07, i, { c0, c1, n: 26, speed: 84, elev: .6 }); c.spire(t + .6, { c0, c1, n: 80 }); thump(0, .5); thump(.3, .5); }
  else {
    const f = ((Math.round(Math.atan2(P.x, P.z) / (Math.PI / 2)) % 4) + 4) % 4, o = c.port(lv, f, 0).p, k = .75, g = 9.8, T = 1, e = (1 - Math.exp(-k * T)) / k, w = (T - e) * .9; // 反解彈道：一秒後抵達點擊處
    const v = [(P.x - o[0] - WIND[0] * w) / e, (P.y - o[1] + g / k * (T - e)) / e, (P.z - o[2] - WIND[2] * w) / e];
    c.spark(o, t, v, k, 1.02, .5, .5, 0, [1, .8, .5], 6, [1, .6, .3], g); c.light(t, lv, [1, .8, .5], .3, .2);
    const base = { lv, c0, c1, n: 170, speed: 78, life: 2.1 };
    c.burst(P.toArray(), t + T, S.kind === 'willow' ? { ...base, speed: 66, life: 3.8, trail: 1.3, k: 1, grav: 6, flick: .7 } : S.kind === 'ring' ? { ...base, n: 90, ring: true, core: C.white } : { ...base, core: C.white });
    thump(0, .25); thump(T, .75);
  }
  const show = c.build(eng.liveClock); eng.scene.add(show.group); if (show.fog) eng.fogScene.add(show.fog); eng.live.add({ show, end: t + 13 });
}
function thump(dt, g) { if (ac && gain) boom(ac, gain, kit.nb, ac.currentTime + dt + .02, g, 1.2, Math.random() - .5); }

/* ---------- 介面 ---------- */
let hintTimer; function hint(s) { $('hint').textContent = s; $('hint').classList.add('on'); clearTimeout(hintTimer); hintTimer = setTimeout(() => $('hint').classList.remove('on'), 4200); }
const wake = () => { lastTouch = performance.now(); $('ui').classList.remove('idle'); };
function icons() { $('play').innerHTML = S.ended ? I.replay : S.playing ? I.pause : I.play; $('play').setAttribute('aria-label', S.ended ? '重播' : S.playing ? '暫停' : '播放'); $('sound').innerHTML = S.muted ? I.off : I.on; $('sound').setAttribute('aria-label', S.muted ? '開啟聲音' : '關閉聲音'); $('full').innerHTML = I.full; }
function setPlaying(p) { S.playing = p; if (!p && !S.ended) hint('時間已凍結，拖曳可環繞煙火'); syncAudio(); icons(); }
function replay() { S.t = 0; S.ended = false; leaveFree(); setPlaying(true); }
function toggle() { S.ended ? replay() : setPlaying(!S.playing); }
function seek(t) { S.t = Math.min(Math.max(t, 0), DURATION - .05); S.ended = false; syncAudio(); icons(); }
function pick(box, map, key) { box.innerHTML = Object.entries(map).map(([k, v]) => key === 'color' ? `<button data-k="${k}" style="--c:${v[0]}" aria-label="${{ gold: '金', red: '紅', pink: '粉紫', blue: '藍', green: '綠', white: '白' }[k]}"></button>` : `<button data-k="${k}">${v}</button>`).join(''); const paint = () => { for (const b of box.children) b.setAttribute('aria-pressed', b.dataset.k === S[key]); }; box.onclick = e => { const b = e.target.closest('button'); if (b) { S[key] = b.dataset.k; paint(); wake(); } }; paint(); }

function bind() {
  pick($('kinds'), KINDS, 'kind'); pick($('colors'), COLORS, 'color'); icons();
  $('start').onclick = () => { unlockAudio(); S.started = true; S.t = 0; $('intro').classList.add('go'); $('intro').inert = true; $('ui').hidden = false; setPlaying(true); wake(); canvas.tabIndex = 0; };
  $('quality').onclick = e => { const b = e.target.closest('button'); if (b) setHQ(b.dataset.q === 'high'); };
  $('play').onclick = toggle; $('mode').onclick = () => S.free ? leaveFree() : enterFree();
  $('sound').onclick = () => { S.muted = !S.muted; if (gain) gain.gain.value = S.muted ? 0 : 1; icons(); };
  $('full').onclick = () => { const d = document; (d.fullscreenElement ? d.exitFullscreen() : d.documentElement.requestFullscreen?.() ?? Promise.reject()).catch(() => hint('此瀏覽器不支援全螢幕')); };
  $('seek').oninput = e => { seek(+e.target.value); wake(); };
  addEventListener('pointermove', wake); addEventListener('pointerdown', wake);
  addEventListener('keydown', e => { if (!S.started) return; wake(); if (e.target.closest?.('button,input') && e.code !== 'KeyM') return; if (e.code === 'Space') { e.preventDefault(); toggle(); } else if (e.code === 'ArrowRight') seek(S.t + 3); else if (e.code === 'ArrowLeft') seek(S.t - 3); else if (e.code === 'KeyM') $('sound').click(); else if (e.code === 'KeyF') $('full').click(); });
  const pts = new Map(); let moved = 0, pinch = 0;
  canvas.onpointerdown = e => { if (!S.started) return; canvas.setPointerCapture(e.pointerId); pts.set(e.pointerId, at(e)); if (pts.size === 1) moved = 0; pinch = 0; };
  canvas.onpointermove = e => {
    const p = pts.get(e.pointerId); if (!p) return; const [cx, cy] = at(e), dx = cx - p[0], dy = cy - p[1]; p[0] = cx; p[1] = cy; moved += Math.abs(dx) + Math.abs(dy); if (moved < 8) return; enterFree();
    if (pts.size === 2) { const [a, b] = [...pts.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (pinch) orbit.tr = Math.min(Math.max(orbit.tr * pinch / d, 110), 1500); pinch = d; }
    else { orbit.tth -= dx * .005; orbit.tph = Math.min(Math.max(orbit.tph + dy * .004, -.42), 1.25); }
  };
  canvas.onpointerup = e => { if (!pts.delete(e.pointerId)) return; if (moved < 8 && S.free) launch(...at(e)); };
  canvas.onpointercancel = e => pts.delete(e.pointerId);
  canvas.addEventListener('wheel', e => { if (!S.started) return; e.preventDefault(); enterFree(); wake(); orbit.tr = Math.min(Math.max(orbit.tr * Math.exp(e.deltaY * .001), 110), 1500); }, { passive: false });
  addEventListener('resize', resize);
  document.addEventListener('visibilitychange', () => { if (document.hidden && S.playing) setPlaying(false); });
}
function resize() {
  V.turn = mobile && innerWidth < innerHeight; V.w = V.turn ? innerHeight : innerWidth; V.h = V.turn ? innerWidth : innerHeight;
  const st = $('stage'); st.className = (V.turn ? 'turn ' : '') + (V.h < 480 ? 'short' : ''); st.style.cssText = `width:${V.w}px;height:${V.h}px;--vw:${innerWidth}px`;
  const d = (S.hq ? Math.min(Math.max(devicePixelRatio || 1, 1.5), 2.5) : Math.min(devicePixelRatio || 1, 2)) * S.scale; eng.resize(Math.max(2, Math.round(V.w * d)), Math.max(2, Math.round(V.h * d))); }

// [解析度倍率, 火花與煙霧比例]
const LEVELS_ = [[1, 1], [.85, .9], [.72, .8], [.6, .65], [.5, .5], [.4, .4]];
function setLevel(i) { S.level = i; S.scale = LEVELS_[i][0]; eng.fogDiv = i < 2 ? 2 : 3; eng.detail(LEVELS_[i][1]); resize(); }
/** 高畫質：完整火花、超取樣解析度，且不自動降載 */
function setHQ(on) {
  S.hq = on; if (on) { S.auto = S.level; setLevel(0); } else setLevel(S.auto ?? 0);
  for (const b of $('quality').children) b.setAttribute('aria-pressed', (b.dataset.q === 'high') === on);
  try { localStorage.setItem('t101-hq', on ? '1' : ''); } catch {}
}
/** 載入時以最重的終場實測繪圖速度，直接選定合適等級 */
function calibrate() {
  const gl = eng.renderer.getContext(), px = new Uint8Array(4), cost = () => { const a = performance.now(); for (let i = 0; i < 3; i++) eng.renderAt(43.6 + i * .016); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); return (performance.now() - a) / 3; };
  cost(); for (let i = 0; i < LEVELS_.length; i++) { setLevel(i); if (i) cost(); if (cost() < 13) break; }
}

/* ---------- 主迴圈 ---------- */
let prev = 0, slow = 0;
function frame(ms) {
  requestAnimationFrame(frame); const raw = (ms - prev) / 1000, dt = Math.min(raw, .25); prev = ms; if (document.hidden) return;
  // 持續跟不上時逐級降載：先降解析度，再減少火花；只降不升，避免來回切換造成停頓
  if (S.started && S.playing && !S.hq) { slow = raw > .024 ? slow + 1 : Math.max(0, slow - .34); if (slow > 14 && S.level < LEVELS_.length - 1) { setLevel(S.level + 1); slow = -10; } }
  if (!S.started) S.t = .6 + .5 * Math.sin(ms / 2600);
  else if (S.playing) {
    S.t += dt; if (src) { const a = ac.currentTime - src.t0; if (Math.abs(a - S.t) > .25) S.t = a; else S.t += (a - S.t) * .03; }
    if (S.t >= DURATION && !S.ended) { S.ended = true; stopAudio(); icons(); wake(); enterFree(); hint('新年快樂！點一下夜空，放你自己的煙火'); }
  }
  if (S.free) freeCamera(dt);
  const n = now(); eng.liveClock.value = n; for (const l of eng.live) if (n > l.end) { drop(l); }
  eng.renderAt(S.t, { free: S.free, now: n });
  const s = Math.min(S.t, DURATION), k = $('seek'); if (document.activeElement !== k || S.playing) k.value = s; k.style.setProperty('--p', s / DURATION * 100 + '%'); $('clock').textContent = '0:' + String(Math.floor(s)).padStart(2, '0');
  if (S.playing && !S.free && performance.now() - lastTouch > 2600) $('ui').classList.add('idle');
}

(async () => {
  { const e = eng; eng = { resize() {} }; resize(); eng = e; }
  const step = async p => { $('bar').style.width = p * 100 + '%'; await new Promise(r => setTimeout(r)); };
  try {
    await Promise.race([Promise.all([document.fonts.load('900 88px "Noto Sans TC"', '新年快樂臺北一〇0123456789')]), new Promise(r => setTimeout(r, 2500))]).catch(() => {});
    eng = await createEngine(canvas, 1, step); resize(); eng.liveClock = { value: 0 };
    bind(); $('startText').textContent = '正在裝填煙火'; await step(.92); eng.warm(); calibrate(); let hq = false; try { hq = !!localStorage.getItem('t101-hq'); } catch {} setHQ(hq); window.show = { eng, S }; requestAnimationFrame(frame);
    $('startText').textContent = '正在載入配樂'; await step(.95);
    try { score = await new OfflineAudioContext(2, 1, 44100).decodeAudioData(await (await fetch('audio/score.mp3')).arrayBuffer()); } catch (e) { console.warn('配樂無法載入', e); $('intro').querySelector('small').textContent = '配樂載入失敗，將以無聲播放'; }
    await step(1); $('startText').textContent = '開始倒數'; $('start').disabled = false;
  } catch (e) { console.error(e); $('startText').textContent = '此裝置無法顯示 3D 畫面'; $('intro').querySelector('small').textContent = '請改用支援 WebGL 2 的瀏覽器，並開啟硬體加速。'; }
})();
