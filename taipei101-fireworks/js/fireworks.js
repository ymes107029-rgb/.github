// 煙火引擎：每顆星火的位置是時間的解析函數（空氣阻力 + 重力 + 風），
// 因此可任意倒轉、凍結與逐格輸出；拖尾沿真實軌跡彎曲。
import * as THREE from 'three';
import { G, LIB, rng, ledgeY, ledgeR } from './shared.js';

export const WIND = [2.6, 0, -1.1];
const SEG = 9;
const KEYS = { aP: 4, aV: 4, aT: 4, aC: 4, aD: 4 };
// aP: 起點 xyz, 點燃時刻 | aV: 初速 xyz, 阻力 | aT: 壽命, 拖尾秒數, 線寬, 閃爍 | aC: 起始色, 亮度 | aD: 結束色, 重力

const strip = (() => {
  const p = [], ix = [];
  for (let i = 0; i <= SEG; i++) p.push(i / SEG, -1, 0, i / SEG, 1, 0);
  for (let i = 0; i < SEG; i++) { const a = i * 2; ix.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
  return { p: new THREE.Float32BufferAttribute(p, 3), ix };
})();

const VERT = LIB + `
uniform float uClock;uniform vec2 uRes;
attribute vec4 aP,aV,aT,aC,aD;
varying vec3 vC;varying vec2 vQ;varying float vHot;
vec3 path(float t){float k=aV.w,e=(1.-exp(-k*t))/k,g=aD.w;
  vec3 p=aP.xyz+aV.xyz*e;p.y-=g/k*(t-e);p+=vec3(${WIND.map(v => v.toFixed(2)).join(',')})*(t-e)*.9;return p;}
void main(){
  float age=uClock-aP.w,life=aT.x,tr=aT.y,s=position.x;
  vC=vec3(0);vQ=vec2(s,position.y);vHot=0.;
  if(age<=0.||age>life+tr){gl_Position=vec4(2,2,2,1);return;}
  float hi=min(age,life),lo=max(age-tr,0.);
  float t=mix(hi,lo,s);
  vec3 p=path(t),q=path(t+.015);
  vec4 a=viewMatrix*vec4(p,1),b=viewMatrix*vec4(q,1);
  if(a.z>-3.){gl_Position=vec4(2,2,2,1);return;}
  vec4 ca=projectionMatrix*a,cb=projectionMatrix*vec4(b.xy,min(b.z,-1.),1);
  vec2 asp=vec2(uRes.x/uRes.y,1.);
  vec2 d=(cb.xy/cb.w-ca.xy/ca.w)*asp;float dl=length(d);d=dl>1e-6?d/dl:vec2(0,1);
  // 世界寬度換算像素，低於下限時以亮度補償，避免細線閃爍
  float world=aT.z*(1.-.62*s);
  float px=world*projectionMatrix[1][1]*uRes.y*.5/-a.z;
  float mn=.62*uRes.y/1280.+.35;float w=clamp(px,mn,uRes.y*.012);
  float comp=clamp(px/w,.34,1.);
  vec2 nrm=vec2(-d.y,d.x)*w*2./uRes.y/asp;
  float cap=(s<.01?1.:0.)*w*2./uRes.y;
  ca.xy+=(nrm*position.y+d/asp*cap)*ca.w;gl_Position=ca;
  float u=clamp(t/life,0.,1.);
  float emit=age-t;                                  // 該點離開星火後經過的時間
  float cool=exp(-emit/max(tr,.01)*2.6);
  float fade=(.25+.75*smoothstep(0.,.16,t))*pow(1.-u,.55)*(1.-smoothstep(.0,1.,s)*.75);
  if(age>life)fade*=exp(-(age-life)*4.);
  float fl=1.;
  if(aT.w>0.){float r=h11(floor((age+aP.x*.37)*26.)+aP.w*91.+aV.x*3.);fl=mix(1.,step(.55,r)*2.4,smoothstep(.25,.7,u)*aT.w);}
  vec3 col=mix(aC.rgb,aD.rgb,smoothstep(.15,.85,u));
  col=mix(col*vec3(.85,.42,.20),col,cool*.7+.3);      // 尾端降溫偏紅
  vHot=cool*(1.-u*.6);
  float dist=-a.z;
  vC=col*aC.w*fade*(.22+.9*cool)*comp*fl*exp(-dist*.00009);
}`;
const FRAG = `
varying vec3 vC;varying vec2 vQ;varying float vHot;
float h(float p){p=fract(p*.1031);p*=p+33.33;p*=p+p;return fract(p);}
void main(){float r=abs(vQ.y);float a=exp(-r*r*4.5)-.011;if(a<=0.)discard;
  float core=exp(-r*r*16.)*vHot;
  float lum=dot(vC,vec3(.3,.5,.2));
  gl_FragColor=vec4(vC*a+vec3(1.,.93,.82)*lum*core*.9,1);}`;

const mats = [];
function material(clock) {
  const m = new THREE.ShaderMaterial({ uniforms: { ...G, uClock: clock }, vertexShader: VERT, fragmentShader: FRAG,
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide });
  mats.push(m); return m;
}

export class Sparks { // 一批星火的暫存
  constructor() { this.d = { aP: [], aV: [], aT: [], aC: [], aD: [] }; this.t0 = 1e9; this.t1 = -1e9; }
  add(p, t, v, k, life, trail, width, flick, c0, power, c1, grav) {
    const d = this.d; d.aP.push(p[0], p[1], p[2], t); d.aV.push(v[0], v[1], v[2], k); d.aT.push(life, trail, width, flick);
    d.aC.push(c0[0], c0[1], c0[2], power); d.aD.push(c1[0], c1[1], c1[2], grav);
    this.t0 = Math.min(this.t0, t); this.t1 = Math.max(this.t1, t + life + trail);
  }
  get n() { return this.d.aP.length / 4; }
  mesh(mat) {
    // 打亂順序：降低細節時只取前段，仍均勻分布在四面
    const n = this.n, r = rng(n + 1), ord = Array.from({ length: n }, (_, i) => i); for (let i = n - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [ord[i], ord[j]] = [ord[j], ord[i]]; }
    const g = new THREE.InstancedBufferGeometry(); g.setIndex(strip.ix); g.setAttribute('position', strip.p);
    for (const k in KEYS) g.setAttribute(k, new THREE.InstancedBufferAttribute(Float32Array.from(ord.flatMap(i => this.d[k].slice(i * 4, i * 4 + 4))), KEYS[k]));
    g.instanceCount = n; const m = new THREE.Mesh(g, mat); m.frustumCulled = false; m.renderOrder = 6; m.userData = { t0: this.t0, t1: this.t1, n }; return m;
  }
}

export const at = (p, v, k, g, t) => { // 與著色器相同的彈道，供二次爆開使用
  const e = (1 - Math.exp(-k * t)) / k, w = (t - e) * .9;
  return [p[0] + v[0] * e + WIND[0] * w, p[1] + v[1] * e - g / k * (t - e), p[2] + v[2] * e + WIND[2] * w];
};
export const vel = (v, k, g, t) => { const e = Math.exp(-k * t); return [v[0] * e, v[1] * e - g / k * (1 - e), v[2] * e]; };

// 柔邊粒子：煙霧（受煙火照亮）與發射瞬間的閃光
function puffs(list, clock, smoke) {
  const g = new THREE.InstancedBufferGeometry(), q = new THREE.PlaneGeometry(2, 2); g.setIndex(q.index); g.setAttribute('position', q.attributes.position);
  const A = [], B = [], C = []; for (const e of list) { A.push(...e.p, e.t); B.push(...e.v, e.size); C.push(...e.c, e.life); }
  g.setAttribute('aA', new THREE.InstancedBufferAttribute(new Float32Array(A), 4)); g.setAttribute('aB', new THREE.InstancedBufferAttribute(new Float32Array(B), 4)); g.setAttribute('aC', new THREE.InstancedBufferAttribute(new Float32Array(C), 4));
  g.instanceCount = list.length;
  const m = new THREE.ShaderMaterial({ uniforms: { ...G, uClock: clock, uNoise: { value: smoke ? noiseTex() : null } }, transparent: true, depthWrite: false,
    blending: smoke ? THREE.CustomBlending : THREE.AdditiveBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor,
    vertexShader: LIB + `uniform float uClock;attribute vec4 aA,aB,aC;varying vec2 vU;varying vec3 vL;varying float vA,vS;varying vec3 vK;
void main(){float age=uClock-aA.w,L=aC.w;if(age<=0.||age>L){gl_Position=vec4(2,2,2,1);return;}
  float u=age/L;vU=position.xy;vS=h11(aA.w*17.3+aA.x);
  ${smoke ? `vec3 p=aA.xyz+aB.xyz*(1.-exp(-age*1.1))/1.1+vec3(${(WIND[0] * 3.2).toFixed(2)},1.1,${(WIND[2] * 3.2).toFixed(2)})*age;
  float sz=aB.w*(.30+.95*(1.-exp(-age*.75))+.10*age);
  vA=smoothstep(0.,.10,u)*pow(1.-u,1.15);
  vec3 s=mix(vec3(.150,.100,.070),vec3(.070,.064,.072),smoothstep(120.,520.,p.y));vec3 dir=vec3(0);
  for(int i=0;i<LV;i++){vec3 o=vec3(p.x*.45,uFireY[i]+10.,p.z*.45)-p;float q=dot(o,o);vec3 e=uFire[i]*460./(q+900.);s+=e*.115;dir+=normalize(o)*dot(e,vec3(1));}
  vL=s;vK=(viewMatrix*vec4(normalize(dir+vec3(0,.001,0)),0)).xyz;
  float an=vS*6.28+age*(vS-.5)*.16;vec2 r=mat2(cos(an),-sin(an),sin(an),cos(an))*position.xy;` : `vec3 p=aA.xyz;float sz=aB.w*(1.+u*.6);
  vA=exp(-age*9.)*smoothstep(0.,.03,age);vL=aC.rgb;vK=vec3(0);vec2 r=position.xy;`}
  vec4 mv=viewMatrix*vec4(p,1);vA*=smoothstep(4.,${smoke ? '60.' : '20.'},-mv.z);
  mv.xy+=r*sz;${smoke ? '' : 'mv.z+=6.;'}gl_Position=projectionMatrix*mv;}`,
    fragmentShader: LIB + `uniform sampler2D uNoise;varying vec2 vU;varying vec3 vL,vK;varying float vA,vS;
void main(){float r=length(vU);if(r>1.)discard;
  ${smoke ? `vec2 o=vec2(vS*7.1,vS*3.7);float n=texture2D(uNoise,vU*.33+o).r,n2=texture2D(uNoise,vU*.8+o.yx+n*.15).r;
  float d=smoothstep(1.,.05,r+(n-.5)*1.1)*smoothstep(.18,.85,n*.6+n2*.55);
  float a=d*vA*.36;
  float sh=.72+.75*dot(vU*.8,vK.xy)+(n2-.5)*.7;
  gl_FragColor=vec4(vL*max(sh,.12)*a,a);` : `float e=1.-r;float a=e*e*(.035/(r*r+.05)+.10);gl_FragColor=vec4(vL*max(a,0.)*vA,1);`}
}` });
  const o = new THREE.Mesh(g, m); o.frustumCulled = false; o.renderOrder = smoke ? 4 : 7; return o;
}
let _n; function noiseTex() {
  if (_n) return _n; const S = 256, r = rng(9), out = new Uint8Array(S * S * 4), acc = new Float32Array(S * S);
  let amp = 1, tot = 0;
  for (let f = 4; f <= 64; f *= 2) {
    const l = Float32Array.from({ length: f * f }, r);
    for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) {
      const u = x / S * f, v = y / S * f, i = u | 0, j = v | 0; let a = u - i, b = v - j; a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b);
      const i1 = (i + 1) % f, j1 = (j + 1) % f;
      acc[y * S + x] += amp * ((l[j * f + i] * (1 - a) + l[j * f + i1] * a) * (1 - b) + (l[j1 * f + i] * (1 - a) + l[j1 * f + i1] * a) * b);
    } tot += amp; amp *= .55;
  }
  for (let i = 0; i < S * S; i++) { const v = Math.max(0, Math.min(1, (acc[i] / tot - .5) * 1.7 + .5)) * 255; out[i * 4] = out[i * 4 + 1] = out[i * 4 + 2] = v; out[i * 4 + 3] = 255; }
  _n = new THREE.DataTexture(out, S, S); _n.wrapS = _n.wrapT = THREE.RepeatWrapping; _n.magFilter = THREE.LinearFilter; _n.minFilter = THREE.LinearMipmapLinearFilter; _n.generateMipmaps = true; _n.needsUpdate = true; return _n;
}

// 編排器：提供各種效果，並同步記錄光源、煙霧與音效事件
export class Choreo {
  constructor(quality = 1, seed = 88) { this.r = rng(seed); this.q = quality; this.buckets = new Map(); this.lights = []; this.smoke = []; this.flash = []; this.sounds = []; this.sats = []; }
  bucket(t) { const k = Math.floor(t * 2); if (!this.buckets.has(k)) this.buckets.set(k, new Sparks()); return this.buckets.get(k); }
  spark(p, t, ...a) { this.bucket(t).add(p, t, ...a); }
  light(t, lv, c, e, decay = .5) { this.lights.push({ t, lv, c, e, d: decay }); }
  // 在第 lv 層第 f 面、沿邊 u(-1..1) 的發射點與朝外座標系
  port(lv, f, u) {
    const R = ledgeR(lv) + .6, a = f * Math.PI / 2, n = [Math.sin(a), 0, Math.cos(a)], s = [Math.cos(a), 0, -Math.sin(a)];
    // 四角缺口：越靠角落越向內退
    const w = R * .94 * u, in_ = lv < 8 ? Math.max(0, Math.abs(w) - (R - 5.8)) * .9 : 0;
    return { p: [n[0] * (R - in_) + s[0] * w, ledgeY(lv) + .8, n[2] * (R - in_) + s[2] * w], n, s };
  }
  /** 扇形彗星：整層四面齊射 */
  fan(t, lv, o = {}) {
    const { faces = [0, 1, 2, 3], n = 26, speed = 74, elev = .55, spread = .42, fan = .75, life = 1.8, trail = .85, k = .92, grav = 9.8, width = .25, power = 6, c0 = [1, .86, .62], c1 = [1, .55, .22], flick = 0, jitter = .10, light = 1, tip = 0 } = o;
    const r = this.r, N = Math.max(4, Math.round(n * 2 * this.q));
    for (const f of faces) {
      for (let i = 0; i < N; i++) {
        const u = (i + r()) / N * 2 - 1, { p, n: nn, s } = this.port(lv, f, u);
        const el = elev + (r() - .5) * 2 * spread, ya = u * fan + (r() - .5) * .34, sp = speed * (.55 + Math.sqrt(r()) * .68), ce = Math.cos(el);
        const v = [(nn[0] * Math.cos(ya) + s[0] * Math.sin(ya)) * ce * sp, Math.sin(el) * sp, (nn[2] * Math.cos(ya) + s[2] * Math.sin(ya)) * ce * sp];
        const t0 = t + r() * jitter, L = life * (.7 + r() * .5);
        this.spark(p, t0, v, k, L, trail, width * (.6 + r() * r() * 1.5), flick, c0, power * (.45 + r() * .95), c1, grav);
        if (tip && r() < tip) this.crackle(at(p, v, k, grav, L * .86), t0 + L * .86, c0);
      }
      for (let j = 0; j < 2; j++) { const { p, n: nn } = this.port(lv, f, (r() - .5) * 1.5); this.puff(p, t, nn, 1); }
      const { p } = this.port(lv, f, 0); for (const u of [-.75, 0, .75]) { const q = this.port(lv, f, u).p; this.flash.push({ p: q, t, v: [0, 0, 0], size: 7.5, c: c0.map(x => x * power * .30), life: .6 }); }
    }
    this.light(t + .04, lv, c0, light * power * .17 * Math.sqrt(n / 26) * faces.length / 4, Math.min(life * .42, 1.1));
    this.sounds.push({ t, y: ledgeY(lv), g: .5 * light, k: 'mortar' });
  }
  crackle(p, t, c) { const r = this.r; for (let i = 0; i < 4; i++) { const a = r() * 6.283, u = r() * 2 - 1, q = Math.sqrt(1 - u * u) * 15; this.spark(p, t + r() * .12, [Math.cos(a) * q, u * 15, Math.sin(a) * q], 3, .32 + r() * .25, .09, .34, 1, [1, .95, .85], 8, c, 6); } }
  puff(p, t, n, e = 1) { const r = this.r; if (r() > .95 * this.q) return; this.smoke.push({ p: [p[0] + n[0] * 6, p[1] + 3, p[2] + n[2] * 6], t: t + .05, v: [n[0] * (12 + r() * 26) + (r() - .5) * 10, 3 + r() * 9, n[2] * (12 + r() * 26) + (r() - .5) * 10], size: (18 + r() * 20) * e, c: [0, 0, 0], life: 8 + r() * 6 }); }
  /** 球形花：菊、牡丹、柳、環 */
  burst(p, t, o = {}) {
    const { n = 90, speed = 46, c0 = [1, .3, .3], c1 = c0, life = 1.7, trail = .5, k = 1.45, grav = 7, power = 6.5, width = .28, flick = 0, ring = false, lv = 7, light = 1, core = null, sat = 0, fl = 22 } = o, tail = ring ? Math.min(trail, .16) : trail;
    const r = this.r, N = Math.round(n * (ring ? .7 : 1.5) * this.q), tilt = r() * 3;
    for (let i = 0; i < N; i++) {
      let d; const a = i * 2.39996 + tilt, u = 1 - 2 * (i + .5) / N, q = Math.sqrt(1 - u * u);
      if (ring) { const b = i / N * 6.283; d = [Math.cos(b), Math.sin(b) * Math.sin(tilt), Math.sin(b) * Math.cos(tilt)]; } else d = [Math.cos(a) * q, u, Math.sin(a) * q];
      const s = speed * (.92 + r() * .14); this.spark(p, t, [d[0] * s, d[1] * s, d[2] * s], k, life * (.82 + r() * .3), tail, width, flick, c0, power * (.8 + r() * .4), c1, grav);
      if (core && i % 3 === 0) this.spark(p, t, [d[0] * s * .45, d[1] * s * .45, d[2] * s * .45], k, life * .7, trail * .7, width, flick, core, power, core, grav);
    }
    this.flash.push({ p, t, v: [0, 0, 0], size: fl, c: c0.map(x => x * 2.4 + .8), life: .7 });
    if (sat) this.sats.push({ t, p, c: c0, e: sat, d: life * .42 }); else this.light(t, lv, c0, light * 1.5, life * .45);
    this.sounds.push({ t, y: p[1], g: (sat ? .42 : .9) * light, k: 'burst' });
    for (let i = 0; i < 2; i++) this.smoke.push({ p, t: t + .05, v: [(r() - .5) * 16, (r() - .5) * 10, (r() - .5) * 16], size: 28, c: [0, 0, 0], life: 11 });
  }
  /** 由樓層射出彗星，頂點爆開 */
  shell(t, lv, f, u, o = {}, sp = 84, el = .72, yaw = 0) {
    const { p, n, s } = this.port(lv, f, u), c = Math.cos(el), v = [(n[0] * Math.cos(yaw) + s[0] * Math.sin(yaw)) * c * sp, Math.sin(el) * sp, (n[2] * Math.cos(yaw) + s[2] * Math.sin(yaw)) * c * sp];
    this.spark(p, t, v, .75, 1.05, .5, .5, 0, [1, .8, .5], 5, [1, .6, .3], 9.8);
    this.sounds.push({ t, y: p[1], g: .4, k: 'mortar' }); this.light(t, lv, [1, .8, .5], .3, .2);
    this.burst(at(p, v, .75, 9.8, 1), t + 1, { lv, ...o });
  }
  /** 城市屋頂升空、在塔身兩側綻放的大型花：t 為爆開時刻，to 為爆點 */
  city(t, to, o = {}) {
    const T = 1.25, k = .6, g = 9.8, r = this.r, from = [to[0] + (r() - .5) * 50, 46, to[2] + (r() - .5) * 50], e = (1 - Math.exp(-k * T)) / k, w = (T - e) * .9;
    const v = [(to[0] - from[0] - WIND[0] * w) / e, (to[1] - from[1] + g / k * (T - e)) / e, (to[2] - from[2] - WIND[2] * w) / e];
    this.spark(from, t - T, v, k, T, .55, .75, 0, [1, .78, .48], 4.2, [1, .55, .25], g);
    this.burst(to, t, { n: 120, speed: 112, k: 1.25, grav: 9, life: 2.1, trail: .6, width: .62, power: 5.4, fl: 40, sat: 1.7, ...o });
  }
  /** 塔尖噴泉 */
  spire(t, o = {}) {
    const { n = 60, speed = 62, c0 = [1, .9, .7], c1 = [1, .6, .25], life = 1.8, cone = .5, power = 6, dur = .2 } = o, r = this.r;
    for (let i = 0; i < n * 1.6 * this.q; i++) { const a = r() * 6.283, e = Math.pow(r(), .6) * cone, s = speed * (.6 + r() * .5); this.spark([0, 507, 0], t + r() * dur, [Math.sin(e) * Math.cos(a) * s, Math.cos(e) * s, Math.sin(e) * Math.sin(a) * s], 1.0, life * (.7 + r() * .5), .75, .27, 0, c0, power, c1, 9.8); }
    this.flash.push({ p: [0, 508, 0], t, v: [0, 0, 0], size: 15, c: c0.map(x => x * 2.4), life: .7 });
    this.light(t, 9, c0, .9, .5); this.sounds.push({ t, y: 508, g: .5, k: 'mortar' });
    this.smoke.push({ p: [0, 512, 0], t, v: [0, 8, 0], size: 20, c: [0, 0, 0], life: 7 });
  }
  build(clock) {
    const grp = new THREE.Group(), mat = material(clock), ms = [...this.buckets.values()].filter(b => b.n).map(b => b.mesh(mat));
    ms.forEach(m => grp.add(m));
    const sr = rng(3), smoke = this.smoke.map(e => [sr(), e]).sort((a, b) => a[0] - b[0]).map(e => e[1]), fog = smoke.length ? puffs(smoke, clock, true) : null;
    if (this.flash.length) grp.add(puffs(this.flash, clock, false));
    this.lights.sort((a, b) => a.t - b.t);
    return { group: grp, fog, warm() { for (const m of ms) m.visible = true; }, detail(d) { for (const m of ms) m.geometry.instanceCount = Math.ceil(m.userData.n * d); if (fog) fog.geometry.instanceCount = Math.ceil(smoke.length * d); }, count: ms.reduce((s, m) => s + m.geometry.instanceCount, 0), update: t => { for (const m of ms) m.visible = t >= m.userData.t0 && t <= m.userData.t1; }, lights: this.lights, sats: this.sats.sort((a, b) => a.t - b.t),
      dispose() { if (fog) { fog.geometry.dispose(); fog.material.dispose(); } grp.traverse(o => { if (o.geometry) { o.geometry.dispose(); } if (o.material) o.material.dispose(); }); } };
  }
}

export function sumLights(list, t, out) {
  for (const l of list) { const a = t - l.t; if (a < 0) break; if (a > l.d * 7) continue; const k = l.e * Math.min(a / .05, 1) * Math.exp(-a / l.d); out[l.lv].x += l.c[0] * k; out[l.lv].y += l.c[1] * k; out[l.lv].z += l.c[2] * k; }
}

const cand = [];
export function pickSats(list, t, G) { // 取當下最亮的六朵作為城市的局部光源
  cand.length = 0; for (const l of list) { const a = t - l.t; if (a < 0) break; if (a < l.d * 7) cand.push([l.e * Math.min(a / .05, 1) * Math.exp(-a / l.d), l]); }
  cand.sort((a, b) => b[0] - a[0]);
  for (let i = 0; i < 6; i++) { const c = cand[i]; if (c) { G.uSat.value[i].set(...c[1].p); G.uSatC.value[i].set(...c[1].c).multiplyScalar(c[0]); } else G.uSatC.value[i].set(0, 0, 0); }
}
