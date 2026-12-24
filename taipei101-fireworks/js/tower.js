// 台北 101：依真實比例建構的塔身、斗形量體、如意、古錢幣、塔冠與塔尖
import * as THREE from 'three';
import { G, LIB, BASE_TOP, MOD_H, MOD_W0, MOD_W1 } from './shared.js';

const T = { GLASS: 0, TRIM: 1, CROWN: 2, DARK: 3, SPIRE: 4, METAL: 5 };

// 方形平面 + 四角雙層鋸齒退縮
function plan(w, c) {
  const q = [[w, w - 2 * c], [w - c, w - 2 * c], [w - c, w - c], [w - 2 * c, w - c], [w - 2 * c, w]];
  const out = [];
  for (let k = 0; k < 4; k++) {
    const cs = [1, 0, -1, 0][k], sn = [0, 1, 0, -1][k];
    for (const [x, z] of q) out.push([x * cs - z * sn, x * sn + z * cs]);
  }
  return out;
}

class Builder {
  pos = []; nor = []; uv = []; info = [];
  tri(a, b, c, n, ua, ub, uc, info) {
    this.pos.push(...a, ...b, ...c); this.nor.push(...n, ...n, ...n);
    this.uv.push(...ua, ...ub, ...uc); for (let i = 0; i < 3; i++) this.info.push(...info);
  }
  quad(a, b, c, d, ua, ub, uc, ud, info) {
    const u = new THREE.Vector3(...b).sub(new THREE.Vector3(...a));
    const v = new THREE.Vector3(...d).sub(new THREE.Vector3(...a));
    const n = v.cross(u).normalize().toArray();
    this.tri(a, c, b, n, ua, uc, ub, info); this.tri(a, d, c, n, ua, ud, uc, info);
  }
  // 上下兩個平面之間的柱體；y0Real/height 供著色器計算樓層
  loft(p0, y0, p1, y1, type, mod = 0, cap = true) {
    const n = p0.length, cx = p0.reduce((s, p) => s + p[0], 0) / n, cz = p0.reduce((s, p) => s + p[1], 0) / n;
    for (let i = 0; i < n; i++) {
      const j = (i + 1) % n, a = p0[i], b = p0[j], c = p1[j], d = p1[i];
      const len = Math.hypot(b[0] - a[0], b[1] - a[1]);
      const mx = (a[0] + b[0]) / 2, mz = (a[1] + b[1]) / 2, tx = (b[0] - a[0]) / len, tz = (b[1] - a[1]) / len;
      const along = p => (p[0] - mx) * tx + (p[1] - mz) * tz;
      const info = [type, mod, y0, y1 - y0, len];
      this.quad([a[0], y0, a[1]], [b[0], y0, b[1]], [c[0], y1, c[1]], [d[0], y1, d[1]],
        [along(a), y0], [along(b), y0], [along(c), y1], [along(d), y1], info);
    }
    if (cap) {
      const info = [T.DARK, mod, y0, 1, 0];
      for (let i = 0; i < n; i++) {
        const j = (i + 1) % n;
        this.tri([cx, y1, cz], [p1[j][0], y1, p1[j][1]], [p1[i][0], y1, p1[i][1]], [0, 1, 0], [0, 0], p1[j], p1[i], info);
        this.tri([cx, y0, cz], [p0[i][0], y0, p0[i][1]], [p0[j][0], y0, p0[j][1]], [0, -1, 0], [0, 0], p0[i], p0[j], info);
      }
    }
  }
  geometry(g, m, type, mod = 0) {
    g = g.index ? g.toNonIndexed() : g; g.applyMatrix4(m);
    const p = g.attributes.position, n = g.attributes.normal;
    for (let i = 0; i < p.count; i++) {
      this.pos.push(p.getX(i), p.getY(i), p.getZ(i)); this.nor.push(n.getX(i), n.getY(i), n.getZ(i));
      this.uv.push(0, p.getY(i)); this.info.push(type, mod, 0, 1, 0);
    }
  }
}

const circle = (r, n = 20) => Array.from({ length: n }, (_, i) => [Math.cos(i / n * 6.28318) * r, Math.sin(i / n * 6.28318) * r]);

export function createTower() {
  const b = new Builder(), M = () => new THREE.Matrix4();
  const face = (k, x, y, r, s = 1) => // 第 k 面、面內水平 x、高 y、離軸心 r
    M().makeRotationY(k * Math.PI / 2).multiply(M().makeTranslation(x, y, r)).multiply(M().makeScale(s, s, s));

  // 基座：向上收分
  b.loft(plan(33, 3), 0, plan(31.6, 3), 14, T.GLASS, -2, false);
  b.loft(plan(32.6, 3), 14, plan(32.6, 3), 15, T.TRIM, -1);
  b.loft(plan(31.4, 3), 15, plan(23.8, 2.7), BASE_TOP - 8, T.GLASS, -1, false);
  b.loft(plan(24.6, 2.7), BASE_TOP - 8, plan(24.6, 2.7), BASE_TOP - 7, T.TRIM, -1);
  b.loft(plan(21.6, 2.6), BASE_TOP - 7, plan(21.6, 2.6), BASE_TOP, T.DARK, -1);
  // 裙樓
  const rect = (x0, z0, x1, z1) => [[x0, z0], [x1, z0], [x1, z1], [x0, z1]];
  b.loft(rect(34, -52, 120, 40), 0, rect(34, -52, 120, 40), 27, T.GLASS, -2);
  b.loft(rect(33, -53, 121, 41), 27, rect(33, -53, 121, 41), 28.2, T.TRIM, -1);
  b.loft(rect(46, -40, 108, 28), 28, rect(46, -40, 108, 28), 33, T.GLASS, -2);
  b.loft(rect(62, -24, 92, 12), 33, rect(70, -16, 84, 4), 40, T.GLASS, -2);
  for (let i = 0; i < 9; i++) b.loft(rect(38, -46 + i * 9, 44, -42 + i * 9), 28, rect(38, -46 + i * 9, 44, -42 + i * 9), 30.4, T.METAL, -1);

  // 八個斗
  for (let i = 0; i < 8; i++) {
    const y0 = BASE_TOP + i * MOD_H, y1 = y0 + MOD_H;
    b.loft(plan(MOD_W0 - .5, 2.7), y0, plan(MOD_W0 - .5, 2.7), y0 + 1.6, T.DARK, i, false);
    b.loft(plan(MOD_W0, 2.7), y0 + 1.6, plan(MOD_W1, 2.9), y1 - 1.6, T.GLASS, i, false);
    b.loft(plan(MOD_W1 + .3, 2.9), y1 - 1.6, plan(MOD_W1 + 1, 2.9), y1 - .9, T.METAL, i);
    b.loft(plan(MOD_W1 + 1, 2.9), y1 - .9, plan(MOD_W1 + 1, 2.9), y1 - .55, T.TRIM, i);
    b.loft(plan(MOD_W1 + .7, 2.9), y1 - .55, plan(MOD_W1 + .7, 2.9), y1 + .9, T.METAL, i);
    for (let k = 0; k < 4; k++) {
      // 面中央的如意：環 + 雙捲雲
      const r = MOD_W1 + 1.4;
      b.geometry(new THREE.TorusGeometry(1.7, .38, 8, 24), face(k, 0, y1 - 1.6, r), T.TRIM, i);
      for (const s of [-1, 1]) {
        b.geometry(new THREE.TorusGeometry(1.15, .3, 6, 18, 4.6), face(k, s * 3.0, y1 - .9, r).multiply(M().makeRotationZ(s > 0 ? 2.2 : -.6)), T.TRIM, i);
        b.geometry(new THREE.TorusGeometry(.6, .24, 6, 14), face(k, s * 5.1, y1 - .7, r), T.TRIM, i);
        // 突出的雙豎梃
        const lean = Math.atan2(MOD_W1 - MOD_W0, MOD_H - 3.2);
        for (const x of [6.4, 7.3])
          b.geometry(new THREE.BoxGeometry(.32, MOD_H - 3.6, .7), face(k, s * x, (y0 + y1) / 2, (MOD_W0 + MOD_W1) / 2 + .15).multiply(M().makeRotationX(lean)), T.METAL, i);
      }
      // 四角龍頭
      const c = M().makeRotationY(k * Math.PI / 2 + Math.PI / 4).multiply(M().makeTranslation(0, y1 + .6, (MOD_W1 - 1.7) * Math.SQRT2));
      b.geometry(new THREE.TorusGeometry(1.5, .42, 6, 16, 4.2).rotateY(Math.PI / 2), c, T.TRIM, i);
    }
  }
  // 26 樓古錢幣（外圓內方）
  for (let k = 0; k < 4; k++) {
    const y = BASE_TOP - 4, r = 25.6;
    b.geometry(new THREE.CylinderGeometry(6.0, 6.0, .7, 40).rotateX(Math.PI / 2), face(k, 0, y, r - .5), T.METAL, 0);
    b.geometry(new THREE.TorusGeometry(6, .6, 10, 48), face(k, 0, y, r), T.TRIM, 0);
    b.geometry(new THREE.TorusGeometry(4.6, .2, 8, 40), face(k, 0, y, r), T.TRIM, 0);
    for (let e = 0; e < 4; e++)
      b.geometry(new THREE.BoxGeometry(4, .5, .6), face(k, 0, y, r).multiply(M().makeRotationZ(e * Math.PI / 2)).multiply(M().makeTranslation(0, 1.8, 0)), T.TRIM, 0);
  }

  // 塔冠：91 樓以上逐段收縮
  const Y = BASE_TOP + 8 * MOD_H + .9;
  const seg = (w0, w1, a, h, t) => b.loft(plan(w0, w0 * .1), Y + a, plan(w1, w1 * .1), Y + a + h, t, 8);
  seg(18.5, 18, 0, 5, T.GLASS); seg(18.8, 18.8, 5, .8, T.TRIM);
  seg(12.2, 13.4, 5.8, 28, T.CROWN);
  seg(14.6, 14.6, 33.8, .9, T.TRIM); seg(13.4, 13, 34.7, 1.6, T.METAL);
  seg(9.2, 9.8, 36.3, 10, T.CROWN); seg(10.8, 10.8, 46.3, .7, T.TRIM);
  seg(6.2, 5.4, 47, 7, T.CROWN); seg(6.4, 6.4, 54, .5, T.TRIM);
  // 塔尖：節狀收分
  let y = Y + 54.5;
  const top = 503, n = 11;
  for (let i = 0; i < n; i++) {
    const h = (top - y) / (n - i), r = 3.3 * Math.pow(1 - i / n, .85) + .5;
    b.loft(circle(r), y, circle(r * .9), y + h * .82, T.SPIRE, 9);
    b.loft(circle(r * 1.28), y + h * .82, circle(r * 1.28), y + h, T.TRIM, 9);
    y += h;
  }
  b.loft(circle(.45, 10), top, circle(.12, 10), 508, T.SPIRE, 9);

  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(b.pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(b.nor, 3));
  g.setAttribute('aUv', new THREE.Float32BufferAttribute(b.uv, 2));
  const inf = new Float32Array(b.info), a = new Float32Array(inf.length / 5 * 4), l = new Float32Array(inf.length / 5);
  for (let i = 0; i < l.length; i++) { a.set(inf.subarray(i * 5, i * 5 + 4), i * 4); l[i] = inf[i * 5 + 4]; }
  g.setAttribute('aInfo', new THREE.BufferAttribute(a, 4));
  g.setAttribute('aLen', new THREE.BufferAttribute(l, 1));

  // LED 外牆：以 2D 畫布當作點陣內容
  const cv = document.createElement('canvas'); cv.width = 96; cv.height = 640;
  const ctx = cv.getContext('2d', { willReadFrequently: true });
  const tex = new THREE.CanvasTexture(cv);
  tex.colorSpace = THREE.NoColorSpace; tex.generateMipmaps = true; tex.minFilter = THREE.LinearMipmapLinearFilter; tex.anisotropy = 8;
  let last = null;
  const setLed = lines => {
    const key = lines.join('|'); if (key === last) return; last = key;
    ctx.fillStyle = '#000'; ctx.fillRect(0, 0, 96, 640);
    ctx.fillStyle = '#fff'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    const n = lines.length;
    lines.forEach((s, i) => {
      const big = n <= 2, hgt = big ? 230 : 150;
      const cy = n === 1 ? 250 : 80 + i * 160;
      const cjk = /[^\x00-\x7f]/.test(s);
      ctx.save(); ctx.translate(48, cy);
      ctx.font = `900 ${cjk ? 88 : 100}px "Noto Sans TC","WenQuanYi Zen Hei",sans-serif`;
      const m = ctx.measureText(s).width;
      ctx.scale(Math.min(cjk ? 1 : 1.35, 90 / m), cjk ? 1.45 : hgt / 88);
      ctx.fillText(s, 0, cjk ? 0 : 5); ctx.restore();
    });
    tex.needsUpdate = true;
  };
  setLed(['']);

  const mat = new THREE.ShaderMaterial({
    uniforms: { ...G, uLed: { value: tex }, uLedAmt: { value: 0 }, uLedCol: { value: new THREE.Vector3(1, .9, .8) }, uSweep: { value: -1 } },
    vertexShader: LIB + `
attribute vec2 aUv;attribute vec4 aInfo;attribute float aLen;
varying vec2 vU;varying vec3 vP,vN;flat varying vec4 vI;flat varying float vL;
void main(){vU=aUv;vP=position;vN=normal;vI=aInfo;vL=aLen;gl_Position=projectionMatrix*viewMatrix*vec4(position,1);}`,
    fragmentShader: LIB + `
uniform sampler2D uLed;uniform float uLedAmt,uSweep;uniform vec3 uLedCol;
varying vec2 vU;varying vec3 vP,vN;flat varying vec4 vI;flat varying float vL;
vec3 fireOnTower(vec3 p,vec3 n,vec3 v,float gloss){
  vec3 s=vec3(0);vec2 o=normalize(n.xz+vec2(1e-4));p.xz*=1.;
  vec3 r=reflect(v,n);
  for(int i=0;i<LV;i++){vec3 d=vec3(o.x*46.,uFireY[i]+14.,o.y*46.)-p;float q=dot(d,d);vec3 l=d/sqrt(q);
    float a=430./(q+900.);
    s+=uFire[i]*a*(.12+.55*max(dot(n,l),0.)+gloss*pow(max(dot(r,l),0.),7.));}
  return s;}
void main(){
  vec3 n=normalize(vN),v=normalize(vP-cameraPosition);
  float fr=pow(1.-abs(dot(n,v)),4.);
  int ty=int(vI.x+.5);float loc=clamp((vU.y-vI.z)/max(vI.w,.01),0.,1.);
  vec3 c=vec3(0);
  vec3 env=mix(vec3(.10,.052,.026),vec3(.010,.016,.032),smoothstep(-.35,.45,reflect(v,n).y));
  if(ty==0){
    float bay=1.45,fl=4.2;
    vec2 q=vec2(vU.x/bay+.5,(vU.y-vI.z)/fl),w=fwidth(q);
    float mull=pulse(q.x+.04,.11,w.x),slab=pulse(q.y,.24,w.y),rail=pulse(q.y-.60,.05,w.y);
    // 室內燈光：以四個帷幕單元為一間
    vec2 rm=vec2(floor(q.x/2.),floor(q.y));float sd=dot(rm,vec2(1.,57.))+vI.y*91.+floor(n.x*3.+n.z*7.)*13.;
    float far=smoothstep(.5,2.2,max(w.x/3.,w.y));
    float on=step(vI.y<-1.5?.35:.86,h11(sd+3.1)),br=.25+.75*h11(sd+9.7);
    vec3 warm=mix(vec3(1.,.66,.34),vec3(.80,.93,1.),step(.55,h11(sd+5.)));
    float ceil_=.55+.45*smoothstep(.3,.95,fract(q.y));
    vec3 room=mix(warm*on*br*ceil_,vec3(.88,.78,.62)*(vI.y<-1.5?.42:.07),far);
    float glassM=(1.-mull)*(1.-slab)*(1.-rail*.6);
    vec3 tint=vec3(.10,.30,.29);
    // 樓層間玻璃微小角度差，讓反光有破碎感
    float jit=mix(h21(vec2(floor(q.x/2.),floor(q.y)+vI.y*8.)),.5,far);
    c=tint*.030*(.8+.4*jit)+env*(.35+2.6*fr)*(.85+.3*jit)*glassM;
    c+=room*glassM*.36;
    // 每一斗底部向上打的冷白洗牆燈
    float wash=exp(-loc*3.0)*1.5+.12+.25*smoothstep(.90,1.,loc);float edge=smoothstep(.30,.5,abs(vU.x)/max(vL,.01));
    if(vI.y<-.5)wash=.10+.25*exp(-loc*5.);
    vec3 wc=vec3(.50,.86,.92);
    float frame=mull*.8+slab*.65+rail*.4;
    c+=wc*wash*(.045+.30*frame+.05*(.7+.6*jit)*glassM)*(.85+.5*edge);
    // LED 外牆
    if(vI.y>-.5&&vI.y<7.5&&vL>20.){
      vec2 cell=vec2(.72,1.05);vec2 g=vec2(vU.x,vU.y)/cell,gw=fwidth(g);
      vec2 sn=mix((floor(g)+.5)*cell,vU,clamp(max(gw.x,gw.y)*1.6-.3,0.,1.));
      vec2 tuv=vec2(.5-sn.x/42.,(sn.y-${BASE_TOP.toFixed(1)})/${(8 * MOD_H).toFixed(1)});
      float led=textureLod(uLed,clamp(tuv,0.,1.),log2(max(fwidth(vU.x)/42.*96.,1.))).r*step(abs(sn.x),20.8);
      float dots=pulse(g.x,.62,gw.x)*pulse(g.y,.62,gw.y)*2.2;
      // 字幕只亮在最正對鏡頭的那一面，避免轉角處兩面並排成重複字
      vec2 cd=normalize(cameraPosition.xz);float one=smoothstep(-.10,-.02,dot(normalize(n.xz),cd)-max(abs(cd.x),abs(cd.y)));
      led*=one;c*=1.-.45*min(uLedAmt,1.)*one;
      c+=uLedCol*led*dots*uLedAmt*1.5;
      float sd2=uSweep-vU.y;float sw=smoothstep(-4.,2.,sd2)*exp(-max(sd2,0.)*.10)*step(0.,uSweep);
      c+=vec3(.6,.85,1.)*sw*dots*.35;
    }
    c+=fireOnTower(vP,n,v,.9)*(vec3(.13,.17,.17)*(glassM*.7+.3)+vec3(.30)*frame);
  }else if(ty==1){
    vec3 lc=vI.y>7.5?vec3(1.,.70,.33):vI.y<-.5?vec3(1.,.80,.55):vec3(.74,.95,1.);
    c=lc*(vI.y>8.5?.55:vI.y>7.5?.8:.58)*(.55+.45*abs(n.y<.5?1.:.3));
    c+=fireOnTower(vP,n,v,.5)*.42;
  }else if(ty==2){
    // 金色塔冠：每片百葉由下方燈帶照亮，中間露出深色縫隙與直立柱
    float q=(vU.y-vI.z)/1.75,w=fwidth(q),f=fract(q),near=1.-smoothstep(.12,.5,w);
    float lou=pulse(q,.62,w);
    float roll=mix(.62,exp(-f*3.4)*1.25+.16*smoothstep(.45,.62,f),near);
    float cx=vU.x/2.4+.5,cw=fwidth(cx),col=pulse(cx,.90,cw),fin=pulse(cx*4.,.80,cw*4.);
    float lamp=mix(1.,.62+.62*exp(-pow((fract(cx)-.45)*3.2,2.)),1.-smoothstep(.1,.5,cw));
    float grad=.50+.75*exp(-loc*2.4)+.30*loc*loc;
    float edge=smoothstep(.52,.40,abs(vU.x)/max(vL,.01));
    vec3 gold=mix(vec3(1.,.44,.10),vec3(1.,.70,.32),roll*.9);
    c=gold*lou*roll*lamp*grad*(.35+.65*col)*(.86+.14*fin)*(.62+.38*edge)*1.55*(.62+.38*max(n.x*.35+n.z*.9,0.));
    c+=vec3(1.,.42,.12)*(1.-lou)*.035*grad+env*.10*fr;
    c+=fireOnTower(vP,n,v,.5)*(.05+.26*lou*(.5+.5*roll));
  }else if(ty==4){
    float fc=pow(max(dot(n,-v),0.),1.4),seg=fract((vP.y-440.)/1.4),sw=fwidth((vP.y-440.)/1.4);
    float up=exp(-loc*2.2);
    c=mix(vec3(1.,.74,.44),vec3(1.,.93,.84),smoothstep(445.,490.,vP.y))*(.05+.42*fc)*(.38+.95*up);
    c*=.78+.22*pulse((vP.y-440.)/1.4,.86,sw);c+=env*.8*(1.-fc)*.4;
    c+=fireOnTower(vP,n,v,.3)*.4;
  }else if(ty==5){
    c=vec3(.10,.15,.16)*(.40+.5*fr)+env*.5+vec3(.30,.50,.54)*(vI.y<-.5?.02:.16);
    c+=fireOnTower(vP,n,v,.6)*.34;
  }else{
    float up=max(n.y,0.);
    c=vec3(.020,.026,.030)+vec3(.45,.75,.80)*(vI.y<-.5?.010:.05)*up+env*.12;
    c+=fireOnTower(vP,n,v,.1)*.22;
    c+=fireLight(vP,n)*.03*up;
    // 平台鋪面：分格、磨損與邊緣地燈
    vec2 g=vP.xz/2.2,gw=fwidth(g);float seam=pulse(g.x,.95,gw.x)*pulse(g.y,.95,gw.y);
    c*=mix(1.,(.45+.55*seam)*(.65+.7*vn(vP.xz*.9)*vn(vP.xz*3.1+7.)+.3*h21(floor(g))),up);
    vec2 dg=abs(fract(vP.xz/4.4)-.5);float r=max(abs(vP.x),abs(vP.z));
    if(vI.y>-.5&&vI.y<7.5)c+=vec3(.75,.95,1.)*up*smoothstep(.10,.02,length(dg))*smoothstep(23.6,24.2,r)*smoothstep(26.4,25.8,r)*.9;
  }
  gl_FragColor=vec4(haze(c,vP),1);
}`,
    side: THREE.DoubleSide,
  });
  const mesh = new THREE.Mesh(g, mat); mesh.frustumCulled = false;
  return { mesh, setLed, u: mat.uniforms };
}
