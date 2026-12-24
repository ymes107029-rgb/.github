// 台北盆地：街廓、三萬多棟建築、地標、車流、路燈與遠山
import * as THREE from 'three';
import { G, LIB, rng, riverD, RIVER_W, WHEEL } from './shared.js';

// 象山：第一幕的前景山稜，位於塔的東南側
const DX = 0.64, DZ = 0.768;
export function hillH(x, z) {
  const a = x * DX + z * DZ, b = -x * DZ + z * DX;
  const s = a < 1010 ? 210 : 620;
  const e = Math.exp(-(((a - 1010) / s) ** 2)) * Math.exp(-((b / 640) ** 2));
  const w = Math.sin(x * .021 + 1.3) * Math.cos(z * .017) * 9 + Math.sin(x * .053 + z * .041) * 4 + Math.sin(b * .011 + .6) * 12;
  return e * (163 + w);
}

const R = 5200; // 有真實街廓的半徑
function lines(r) {
  const L = []; let p = -R, i = 0;
  while (p < R) { const av = i % 5 === 2; L.push({ p, w: av ? 38 : 11 + r() * 4, av }); p += (av ? 100 : 74) + r() * 48; i++; }
  // 讓塔落在街廓中央，並強制兩側為大道（信義路、市府路）
  const keep = L.filter(l => Math.abs(l.p) > 230);
  keep.push({ p: -160, w: 42, av: true }, { p: 180, w: 42, av: true });
  return keep.sort((a, b) => a.p - b.p);
}

const FACADE = LIB + `
varying vec3 vP,vN,vF;varying vec2 vU;flat varying vec4 vS;flat varying vec3 vD;
void main(){
  vec3 n=normalize(vN),v=normalize(vP-cameraPosition);
  float sd=vS.x,st=vS.y,H=vD.y;vec3 c;
  vec3 fl=vF;
  if(n.y>.5){
    float g=vn(vU*.23+sd*40.),b=step(.80,h21(floor(vU/3.4)+sd*77.))*smoothstep(9.,2.,fwidth(vU.x)*4.);
    c=vec3(.016,.017,.020)*(.6+.9*g)+vec3(.05,.045,.04)*b*.5+vec3(.05,.028,.014)*.35;
    c+=fl*vec3(.055)*(.6+g+b);
  }else{
    float fh=st<1.?3.2:st<2.?3.7:4.0,bw=st<1.?2.7:st<2.?1.6:3.1;
    vec2 q=vec2(vU.x/bw,vU.y/fh),w=fwidth(q);
    vec2 id=floor(q);
    float win,on,k=sd*311.+floor(n.x*2.+n.z*5.)*17.;
    float far=smoothstep(.45,1.6,max(w.x,w.y));
    float lit=vS.z;
    if(st<1.){ // 住宅：零散暖色窗
      win=pulse(q.x-.2,.56,w.x)*pulse(q.y-.30,.46,w.y);on=step(1.-lit,h21(id+k));
    }else if(st<2.){ // 辦公：整層水平帶
      win=pulse(q.x-.06,.88,w.x)*pulse(q.y-.34,.50,w.y);
      on=step(1.-lit,h21(vec2(floor(id.x/9.),id.y)+k))*(.55+.45*h21(id+k));
    }else{ // 玻璃帷幕塔
      win=pulse(q.x-.05,.90,w.x)*pulse(q.y-.18,.72,w.y);
      on=step(1.-lit,h21(vec2(floor(id.x/3.),id.y)+k))*(.4+.6*h21(id*1.7+k));
    }
    float t=h21(floor(id/vec2(2.,1.))+k+4.);
    vec3 warm=t<.62?vec3(1.,.60,.27):t<.88?vec3(1.,.82,.60):vec3(.68,.86,1.);
    vec3 avg=mix(vec3(1.,.62,.32),vec3(.82,.90,1.),step(.70,h21(floor(vU/vec2(23.,19.))+k+2.)));
    float cl=h21(floor(vU/vec2(17.,13.))+k);
    vec3 em=mix(warm*on*(.45+.9*h21(id+k+9.)),avg*lit*(.15+2.4*cl*cl*cl),far);
    vec3 wall=mix(vec3(.050,.045,.042),vec3(.030,.040,.050),step(1.,st))*(.6+.6*h11(sd*91.));
    // 夜空與城市環境光：各面明暗不同，樓板線與窗框在近處浮現
    float nr=1.-smoothstep(.10,.55,max(w.x,w.y));
    c=wall*(.30+.34*max(n.x*.75+n.z*.25,0.)+.16*max(-n.z,0.))*mix(vec3(1.,.80,.66),vec3(.62,.80,1.15),clamp(vU.y/max(H,1.),0.,1.));
    c*=1.+nr*(1.1*pulse(q.y,.07,w.y)-.45*win+.35*(vn(vU*vec2(.9,.12)+sd*30.)-.5));
    // 街道暖光向上洗到低樓層
    float base=exp(-vP.y/16.);c+=wall*vec3(1.,.55,.24)*(base*2.6+.42*exp(-vP.y/70.)+.10);
    // 室內：靠天花板較亮，部分拉上窗簾
    vec2 iq=fract(q);float cur=step(.62,h21(id+k+31.));
    em*=mix(1.,(.62+.75*smoothstep(.30,.80,iq.y))*mix(1.,.50+.32*step(.5,fract(iq.x*5.)),cur)*(.72+.5*vn(vU*2.3+id)),nr);
    c+=em*win*(st<1.?1.15:.95);
    // 一樓店面
    float shop=step(vP.y,4.6)*step(.3,h11(floor(vU.x/7.)+k));
    c+=mix(vec3(1.,.72,.42),.5+.5*cos(6.28*(h11(floor(vU.x/7.)+k*1.3)+vec3(0,.33,.67))),.35)*shop*.8;
    float fr=pow(1.-abs(dot(n,v)),3.);
    c+=(vec3(.085,.048,.026)*.5+uGlow*.02)*fr*step(1.,st)*(1.-win*.4);
    // 高樓的輪廓燈
    if(vS.w>.5){
      float e=smoothstep(1.2,.3,vD.x*.5-abs(vU.x))+smoothstep(2.4,.8,H-vU.y);
      vec3 a=vS.w<1.5?vec3(1.,.78,.48):vS.w<2.5?vec3(.62,.82,1.):vec3(1.,.66,.52);
      // 燈光秀：依大樓各自的花樣隨拍點流動
      float ph=uShow.w*.5,md=fract(sd*7.31),hy=vU.y/max(H,1.),pt;
      if(md<.34)pt=pow(.5+.5*sin(6.283*(hy*1.6-ph+sd*3.)),4.);
      else if(md<.67)pt=pow(.5+.5*sin(6.283*(vU.x/max(vD.x,1.)*.8+hy*1.2-ph)),3.);
      else pt=step(.62,h21(floor(vec2(vU.x/5.,vU.y/7.))+floor(uShow.w)*3.7+sd*50.))*exp(-fract(uShow.w)*1.8)*1.3;
      vec3 sc=mix(uShowA,uShowB,smoothstep(.2,.8,fract(sd*3.7+hy*.35+ph*.25)));
      vec2 lg=vec2(vU.x/1.5,vU.y/2.);float ld=pulse(lg.x,.55,fwidth(lg.x))*pulse(lg.y,.45,fwidth(lg.y));
      c=mix(c,c*.6,uShow.z*.6);c+=sc*pt*(ld*1.15+.05)*uShow.z*.85;
      a=mix(a,sc*1.5,uShow.z*.85);
      c+=a*min(e,1.)*(.20+.13*uShow.z);
      c+=a*pulse(vU.x/(vD.x*.25)+.03,.05,fwidth(vU.x/(vD.x*.25)))*.10;
      c+=a*exp(-(H-vU.y)*.10)*.24;
    }
    float wv=cityWave(vP.xz);
    c+=mix(uShowA,uShowB,.5+.5*sin(length(vP.xz)*.006))*wv*(win*(.35+.9*h21(id+k+3.))*1.1+.035+shop*.3);
    c+=fl*(wall*1.4+vec3(.16,.17,.19)*win*step(1.,st)*(.5+2.*fr));
  }
  gl_FragColor=vec4(haze(c,vP),1);
}`;

// 信義計畫區地標（近似位置與高度）
export const LM = [
  // x, z, 高, 寬, 深, 收分, 樣式, 輪廓燈
  [-255, -330, 272, 56, 44, .62, 2, 1], [300, -300, 212, 48, 44, .92, 2, 2], [-330, 60, 154, 46, 46, 1, 1, 1],
  [300, -520, 235, 42, 42, .85, 2, 1], [-450, -250, 188, 40, 52, 1, 1, 0], [-300, -620, 176, 46, 40, .9, 2, 2],
  [460, -140, 168, 40, 40, 1, 1, 3], [90, -480, 142, 60, 40, 1, 1, 0], [-60, -330, 118, 70, 46, 1, 1, 1],
  [-560, 90, 198, 38, 38, .8, 2, 1], [480, 150, 126, 44, 36, 1, 1, 0], [-720, -520, 266, 50, 46, .75, 2, 2],
  [700, -640, 186, 44, 44, 1, 2, 1], [-200, -900, 164, 54, 40, 1, 1, 0], [-960, 220, 172, 44, 44, .9, 2, 3],
  [340, 330, 96, 50, 44, 1, 1, 0], [-420, 420, 108, 48, 40, 1, 1, 1], [-1280, -560, 244, 46, 46, .8, 2, 1],
  // 塔前街廓：世貿展館、會議中心、市集
  [-96, 62, 34, 62, 96, 1, 1, 0], [-98, -78, 46, 54, 58, 1, 1, 0], [30, 112, 26, 120, 44, 1, 1, 0], [128, 96, 58, 40, 44, 1, 1, 0], [66, -104, 40, 92, 40, 1, 1, 0],
];

function buildings(X, Z, quality) {
  const r = rng(101), pos = [], dim = [], sty = [];
  const add = (x, z, y, h, w, d, taper, style, lit, crown, seed = r()) => { pos.push(x, z, y, h); dim.push(w, d, taper, 0); sty.push(seed, style, lit, crown); };

  for (const [x, z, h, w, d, t, s, c] of LM) {
    if (h > 90) { add(x, z, 0, 18, w * 1.5, d * 1.5, 1, 1, .55, 0); add(x, z, 18, h - 18, w, d, t, s, .42, c); }
    else { add(x, z, 0, h, w, d, 1, s, .5, 0); add(x + w * .15, z, h, 5, w * .5, d * .6, 1, 1, .3, 0); for (let i = 0; i < 6; i++) add(x + (r() - .5) * w * .8, z + (r() - .5) * d * .8, h, 2.5, 5, 6, 1, 0, 0, 0); continue; }
    if (t > .9) add(x, z, h, 9, w * .6, d * .6, 1, 1, .2, 0);
    else add(x, z, h, 16, w * t * .55, d * t * .55, .5, 2, .8, c);
  }
  const clash = (x, z, rad) => LM.some(l => Math.abs(l[0] - x) < l[3] * .8 + rad && Math.abs(l[1] - z) < l[4] * .8 + rad);
  const parks = [];
  for (let i = 0; i < X.length - 1; i++) for (let j = 0; j < Z.length - 1; j++) {
    const x0 = X[i].p + X[i].w / 2 + 3, x1 = X[i + 1].p - X[i + 1].w / 2 - 3, z0 = Z[j].p + Z[j].w / 2 + 3, z1 = Z[j + 1].p - Z[j + 1].w / 2 - 3;
    const W = x1 - x0, D = z1 - z0; if (W < 14 || D < 14) continue;
    const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, dist = Math.hypot(cx, cz);
    if (dist > R || (Math.abs(cx) < 170 && Math.abs(cz) < 170)) continue;
    if (r() < .045) { parks.push([x0, z0, W, D]); continue; }
    const xinyi = Math.exp(-((dist / 900) ** 2)), hub = Math.exp(-(((cx + 2600) / 900) ** 2 + ((cz + 700) / 900) ** 2));
    const near = dist < 1700, nx = Math.max(1, Math.round(W / (near ? 25 : dist < 3200 ? 34 : 50))), nz = Math.max(1, Math.round(D / (near ? 27 : dist < 3200 ? 36 : 54)));
    const cw = W / nx, cd = D / nz;
    for (let a = 0; a < nx; a++) for (let b = 0; b < nz; b++) {
      if (quality < 1 && !near && r() > .72) continue;
      const x = x0 + (a + .5) * cw, z = z0 + (b + .5) * cd, w = cw * (.76 + r() * .2), d = cd * (.76 + r() * .2);
      if (hillH(x, z) > 5 || clash(x, z, Math.max(w, d) / 2)) continue;
      const wet = Math.abs(riverD(x, z)) < RIVER_W + 45 + Math.max(w, d) / 2 || Math.hypot(x - WHEEL.x, z - WHEEL.z) < 120, put = wet ? (a, b, c, d, e, f, g, h, i, j, k = r()) => {} : add;
      const e = r(); let h = 13 + r() * 20;
      if (e < .10 + xinyi * .34 + hub * .3) h = 38 + r() * r() * (70 + 70 * xinyi + 80 * hub);
      if (z < 0 && Math.abs(riverD(x, z)) < 520) h = Math.min(h, 14 + (h % 9)); // 河岸限高，留出水面視野
      const s = h > 70 ? (r() < .5 ? 2 : 1) : h > 36 ? (r() < .55 ? 1 : 0) : (r() < .16 ? 1 : 0);
      const lit = s === 0 ? .16 + r() * .28 : .10 + r() * r() * .6;
      const pick = Math.abs(Math.sin(x * 12.99 + z * 78.23) * 437.58) % 1;
      put(x, z, 0, h, w, d, 1, s, lit, h > 95 && r() < .32 ? 1 + Math.floor(r() * 3) : h > 48 && pick < .27 ? 1 + Math.floor(pick * 11) : 0);
      if (near) { // 屋突、水塔、裙樓
        if (h > 36) put(x, z, h, 4 + r() * 5, w * .5, d * .45, 1, 0, .05, 0);
        else if (r() < .75) put(x + (r() - .5) * w * .5, z + (r() - .5) * d * .5, h, 2.6 + r() * 2.4, w * .3, d * .3, 1, 0, .12, 0);
      }
    }
  }
  const box = new THREE.BoxGeometry(1, 1, 1); box.translate(0, .5, 0);
  // 去掉底面
  const idx = Array.from(box.index.array).filter((_, k) => { const f = Math.floor(k / 6); return f !== 3; });
  const m = new THREE.ShaderMaterial({
    uniforms: G, fragmentShader: FACADE, vertexShader: LIB + `
attribute vec4 iP,iD,iS;varying vec3 vP,vN,vF;varying vec2 vU;flat varying vec4 vS;flat varying vec3 vD;
void main(){float t=mix(1.,iD.z,position.y);
  vec3 p=vec3(position.x*iD.x*t+iP.x,position.y*iP.w+iP.z,position.z*iD.y*t+iP.y);
  bool sx=abs(normal.x)>.5;vN=normal;vP=p;vS=iS;vF=fireLight(p,normal);vD=vec3((sx?iD.y:iD.x)*t,iP.w,t);
  vU=normal.y>.5?position.xz*iD.xy:vec2(sx?position.z*iD.y*t:position.x*iD.x*t,position.y*iP.w);
  gl_Position=projectionMatrix*viewMatrix*vec4(p,1);}` });
  // 依區塊分批：畫面外的整塊略過，近的先畫以遮擋後方
  const cells = new Map(), CELL = 1000;
  for (let i = 0; i < pos.length / 4; i++) { const k = Math.floor(pos[i * 4] / CELL) + ',' + Math.floor(pos[i * 4 + 1] / CELL); if (!cells.has(k)) cells.set(k, []); cells.get(k).push(i); }
  const mesh = new THREE.Group();
  for (const [k, list] of cells) {
    list.sort((a, b) => pos[b * 4 + 3] - pos[a * 4 + 3]);
    const g = new THREE.InstancedBufferGeometry(), take = src => new THREE.InstancedBufferAttribute(Float32Array.from(list.flatMap(i => src.slice(i * 4, i * 4 + 4))), 4);
    g.setIndex(idx); g.setAttribute('position', box.attributes.position); g.setAttribute('normal', box.attributes.normal);
    g.setAttribute('iP', take(pos)); g.setAttribute('iD', take(dim)); g.setAttribute('iS', take(sty)); g.instanceCount = list.length;
    const [cx, cz] = k.split(',').map(v => (+v + .5) * CELL); g.boundingSphere = new THREE.Sphere(new THREE.Vector3(cx, 100, cz), CELL * .72 + 130);
    mesh.add(new THREE.Mesh(g, m));
  }
  const beacons = [];
  for (let i = 0; i < pos.length / 4; i++) if (pos[i * 4 + 3] > 95 && sty[i * 4 + 2] > .06) beacons.push([pos[i * 4], pos[i * 4 + 2] + pos[i * 4 + 3] + 3, pos[i * 4 + 1]]);
  return { mesh, parks, beacons, count: pos.length / 4 };
}

function ground(X, Z, parks) {
  const N = 2048, cv = document.createElement('canvas'); cv.width = cv.height = N;
  const c = cv.getContext('2d'), s = N / (2 * R), m = v => (v + R) * s;
  c.fillStyle = '#0b0806'; c.fillRect(0, 0, N, N);
  c.globalCompositeOperation = 'lighter';
  for (const [L, vert] of [[X, 1], [Z, 0]]) for (const l of L) {
    const draw = (w, col) => { c.fillStyle = col; const p = m(l.p) - w * s / 2; vert ? c.fillRect(p, 0, w * s, N) : c.fillRect(0, p, N, w * s); };
    if (l.av) { draw(80, 'rgba(110,54,20,.20)'); draw(l.w, 'rgba(104,76,52,.52)'); }
    else { draw(l.w + 8, 'rgba(120,60,24,.22)'); draw(l.w, 'rgba(150,80,34,.32)'); }
  }
  c.globalCompositeOperation = 'source-over';
  for (const [x, z, w, d] of parks) { c.fillStyle = '#060907'; c.fillRect(m(x), m(z), w * s, d * s); }
  c.fillStyle = 'rgba(46,36,28,1)'; c.fillRect(m(-120), m(-120), 260 * s, 260 * s);
  const t = new THREE.CanvasTexture(cv); t.anisotropy = 16; t.flipY = false; t.colorSpace = THREE.NoColorSpace;
  const g = new THREE.CircleGeometry(26000, 96); g.rotateX(-Math.PI / 2);
  const mat = new THREE.ShaderMaterial({
    uniforms: { ...G, uMap: { value: t } },
    vertexShader: LIB + `varying vec3 vP;void main(){vP=position;gl_Position=projectionMatrix*viewMatrix*vec4(position,1);}`,
    fragmentShader: LIB + `uniform sampler2D uMap;varying vec3 vP;void main(){
  vec2 u=vP.xz/${(2 * R).toFixed(1)}+.5;vec3 t=texture2D(uMap,u).rgb;t*=t;
  float r=length(vP.xz);
  float cl=fbm(vP.xz*.0011),fine=vn(vP.xz*.021);
  vec3 far=vec3(1.,.55,.26)*.10*(.3+1.6*cl*fine)*smoothstep(.30,.62,cl);
  // 路燈光池、車道線與柏油顆粒
  float road=smoothstep(.10,.24,t.r);
  vec2 lp=abs(fract(vP.xz/34.)-.5);float pool=exp(-dot(lp,lp)*7.);
  float asph=.55+.75*vn(vP.xz*.35)*vn(vP.xz*2.1);
  t*=mix(1.,(.35+1.1*pool)*asph,road);
  vec3 c=mix(t*1.05,far,smoothstep(${(R * .93).toFixed(1)},${R.toFixed(1)},max(abs(vP.x),abs(vP.z))));
  // 塔前廣場與人潮
  float pz=smoothstep(136.,120.,max(abs(vP.x),abs(vP.z)));
  vec2 g=vP.xz/1.6;float crowd=step(.80,h21(floor(g)))*smoothstep(.45,.1,length(fract(g)-.5));
  c+=pz*crowd*vec3(.6,.66,.8)*.28*step(.55,h21(floor(g)+floor(uTime*3.+h21(floor(g))*9.)));
  c+=fireLight(vP,vec3(0,1,0))*(.035+.05*t.r);
  c+=mix(uShowA,uShowB,.5+.5*sin(r*.006))*cityWave(vP.xz)*(.05+.5*road*pool);
  // 河面：對岸燈火拉成倒影，並映出空中的煙火
  float rd=riverD(vP.xz),wm=smoothstep(${RIVER_W}.,${RIVER_W - 6}.,abs(rd))*(1.-smoothstep(.010,.016,texture2D(uMap,u).b*texture2D(uMap,u).b));
  float path=smoothstep(${RIVER_W + 22}.,${RIVER_W + 16}.,abs(rd))*smoothstep(${RIVER_W - 2}.,${RIVER_W + 4}.,abs(rd));
  c=mix(c,vec3(.10,.062,.036),path*.8);
  if(wm>.003){
    vec3 vv=vP-cameraPosition;float L=length(vv);vec2 dir=normalize(vv.xz);
    float e=4.;vec2 gr=normalize(vec2(riverD(vP.xz+vec2(e,0))-rd,riverD(vP.xz+vec2(0,e))-rd)+1e-5);
    float gd=dot(gr,dir),far2=clamp((gd>0.?${RIVER_W}.-rd:${RIVER_W}.+rd)/max(abs(gd),.12),0.,700.);
    float wob=vn(vP.xz*vec2(.10,.10)+uTime*.5)-.5,rip=vn(vP.xz*.55+vec2(uTime*1.3,-uTime*.9));
    vec2 bank=vP.xz+dir*far2+vec2(-gr.y,gr.x)*wob*16.;
    float s1=vn(bank*.085),s2=vn(bank*.031+40.);vec3 hue=mix(vec3(1.,.58,.26),mix(uShowA,uShowB,s2),.25+.6*uShow.z*smoothstep(.45,.7,s2));
    float fres=.25+.75*pow(1.-clamp(-vv.y/L,0.,1.),3.);
    vec3 w=vec3(.007,.010,.019)+vec3(.075,.040,.022)*fres;
    w+=hue*pow(s1,3.2)*5.0*exp(-far2/210.)*(.35+1.1*rip)*fres;
    vec3 rr=normalize(vec3(vv.x,-vv.y,vv.z));
    for(int i=0;i<6;i++){vec3 q=uSat[i]-vP;vec2 h=normalize(q.xz);float az=dot(vec2(-h.y,h.x),rr.xz/max(length(rr.xz),1e-3)),el=q.y/length(q)-rr.y;
      w+=uSatC[i]*exp(-az*az*90.-el*el*9.)*step(0.,dot(h,rr.xz))*(.25+1.2*rip)*.42;}
    vec2 th=normalize(-vP.xz);float ta=dot(vec2(-th.y,th.x),dir);w+=uGlow*exp(-ta*ta*220.)*step(0.,dot(th,dir))*(.2+rip)*.05;
    c=mix(c,w,wm);}
  gl_FragColor=vec4(haze(c,vP),1);}` });
  const mesh = new THREE.Mesh(g, mat); mesh.position.y = 0; mesh.frustumCulled = false; return mesh;
}

// 光點系統：路燈、車流、遠方燈海、航空障礙燈
function points(X, Z, beacons, quality) {
  const r = rng(7), p = [], v = [], c = [];
  const add = (x, y, z, vx, vz, span, col, k, size) => { p.push(x, y, z); v.push(vx, vz, span, size); c.push(col[0] * k, col[1] * k, col[2] * k, 0); };
  const amber = [1, .56, .22], white = [1, .88, .68], red = [1, .10, .04];
  const lim = 3600;
  for (const [L, vert] of [[X, 1], [Z, 0]]) for (const l of L) {
    if (Math.abs(l.p) > lim) continue;
    const step = l.av ? 34 : quality < 1 ? 90 : 52;
    for (let q = -lim; q < lim; q += step) for (const s of l.av ? [-1, 1] : [1]) {
      const o = l.p + s * l.w * .42, x = vert ? o : q, z = vert ? q : o;
      if (hillH(x, z) > 4 || Math.hypot(x, z) < 60 || (!l.av && Math.abs(riverD(x, z)) < RIVER_W + 8)) continue;
      add(x, 8.5, z, 0, 0, 0, r() < .85 ? amber : white, l.av ? 5 : 2.6, l.av ? .95 : .8);
    }
    // 車流：右側通行，去程白燈、回程紅燈由視角決定
    const n = l.av ? (quality < 1 ? 160 : 380) : (quality < 1 ? 8 : 24), span = lim * 2;
    for (let i = 0; i < n; i++) {
      const dir = r() < .5 ? 1 : -1, lane = (.10 + Math.floor(r() * 3) * .11) * l.w * (vert ? -dir : dir), sp = (l.av ? 13 : 7) * (.7 + r() * .6) * dir;
      const q = (r() - .5) * span, o = l.p + lane;
      if (hillH(vert ? o : q, vert ? q : o) > 4) continue;
      for (const [off, col, k] of [[2.2, white, 11], [-2.2, red, 9]])
        add(vert ? o : q + off * dir, 1.1, vert ? q + off * dir : o, vert ? 0 : sp, vert ? sp : 0, span, col, k, l.av ? .85 : .75), c[c.length - 1] = off > 0 ? 1 : 2;
    }
  }
  // 河岸步道燈：沿河心線等距前進，兩岸各一排
  for (const start of [[3400, -1080], [-1900, 2600]]) {
    let [x, z] = start; const sgn = start[1] < 0 ? -1 : 1;
    for (let i = 0; i < 260; i++) {
      const e = 3; let d = riverD(x, z), gx = riverD(x + e, z) - d, gz = riverD(x, z + e) - d; const l = Math.hypot(gx, gz) || 1; gx /= l; gz /= l; x -= gx * d; z -= gz * d;
      for (const s of [-1, 1]) { add(x + gx * s * (RIVER_W + 9), 7, z + gz * s * (RIVER_W + 9), 0, 0, 0, i % 3 ? amber : [.45, .8, 1], 5.5, 1); }
      x += -gz * 24 * sgn * -1; z += gx * 24 * sgn * -1; if (Math.min(-x / 1900, -z / 1080) > .8 && Math.abs(x / 1900 - z / 1080) < .02) break;
    }
  }
  const nf = quality < 1 ? 9000 : 24000;
  for (let i = 0; i < nf; i++) {
    const a = r() * 6.2832, d = 4600 + Math.pow(r(), 1.3) * 11000, t = r();
    const den = Math.sin(a * 5 + d * .0008) + Math.sin(a * 13 - d * .0013); if (den < -.5 && r() < .75 || Math.abs(riverD(Math.cos(a) * d, Math.sin(a) * d)) < RIVER_W) continue;
    add(Math.cos(a) * d, 4 + r() * r() * 60, Math.sin(a) * d, 0, 0, 0, t < .7 ? amber : t < .93 ? white : [.6, .8, 1], 5 + 9 * r() * r(), 2.6);
  }
  for (const b of beacons) { add(b[0], b[1], b[2], 0, 0, 0, red, 9, 1.6); c[c.length - 1] = 3; }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3));
  g.setAttribute('aV', new THREE.Float32BufferAttribute(v, 4)); g.setAttribute('aC', new THREE.Float32BufferAttribute(c, 4));
  const m = new THREE.ShaderMaterial({
    uniforms: G, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
    vertexShader: LIB + `attribute vec4 aV,aC;uniform vec2 uRes;varying vec3 vC;
void main(){vec3 p=position;
  if(aV.z>0.){float s=aV.z;p.xz+=aV.xy*uTime;p.xz=mix(p.xz,mod(p.xz+s*.5,s)-s*.5,abs(sign(aV.xy)));}
  vec4 mv=viewMatrix*vec4(p,1);gl_Position=projectionMatrix*mv;
  float px=aV.w*1.6*projectionMatrix[1][1]*uRes.y/max(-mv.z,1.);
  float s=clamp(px,1.5,uRes.y*.009+2.);gl_PointSize=s*1.9;
  vec3 c=aC.rgb;vec3 vd=normalize(p-cameraPosition);
  if(aC.w>.5&&aC.w<2.5){float f=dot(normalize(vec3(aV.x,0,aV.y)),-vd);c*=aC.w<1.5?smoothstep(-.1,.6,f)+.04:smoothstep(-.1,.5,-f)+.06;}
  if(aC.w>2.5)c*=.25+1.4*pow(.5+.5*sin(uTime*2.6+p.x),4.);
  if(aC.w>.5&&aV.w<.8&&abs(riverD(p.xz))<${RIVER_W + 6}.)c*=0.;
  c+=mix(uShowA,uShowB,.5+.5*sin(length(p.xz)*.006))*cityWave(p.xz)*7.;
  c*=min(1.,px*px/(s*s)+.02);
  float tw=.82+.18*sin(uTime*(2.+3.*h21(position.xz))+position.x);
  float d=length(p-cameraPosition);
  vC=c*tw*exp(-d*.00011);}`,
    fragmentShader: `varying vec3 vC;void main(){float r=length(gl_PointCoord-.5)*2.;float a=exp(-r*r*5.)-.0067;if(a<=0.)discard;gl_FragColor=vec4(vC*a,1);}` });
  const o = new THREE.Points(g, m); o.frustumCulled = false; return o;
}

function mountains() {
  // 盆地外圍山系（陽明山、林口台地、南港山）
  const pos = [], nrm = [], n = 360, rows = 7, ix = [];
  const ridge = a => { let s = 0; for (let k = 1; k < 9; k++) s += Math.sin(a * Math.round(k * 2.3) + k * k * 1.7) / k; return s; };
  for (let i = 0; i <= n; i++) {
    const a = i / n * Math.PI * 2, d = 15500 + Math.sin(a * 3 + 1) * 1500;
    const north = Math.exp(-((Math.atan2(Math.sin(a + Math.PI / 2), Math.cos(a + Math.PI / 2)) / .75) ** 2)); // -z 方向
    const H = 330 + 640 * north + ridge(a) * 95 + Math.sin(a * 61) * 16 + Math.sin(a * 113) * 9;
    for (let j = 0; j < rows; j++) { const t = j / (rows - 1); pos.push(Math.cos(a) * (d + t * 2600), Math.pow(t, 1.25) * Math.max(H, 90), Math.sin(a) * (d + t * 2600)); nrm.push(t); }
  }
  for (let i = 0; i < n; i++) for (let j = 0; j < rows - 1; j++) { const a = i * rows + j, b = a + rows; ix.push(a, a + 1, b, b, a + 1, b + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('aT', new THREE.Float32BufferAttribute(nrm, 1)); g.setIndex(ix);
  const m = new THREE.ShaderMaterial({ uniforms: G, side: THREE.DoubleSide,
    vertexShader: LIB + `attribute float aT;varying vec3 vP;varying float vT;void main(){vP=position;vT=aT;gl_Position=projectionMatrix*viewMatrix*vec4(position,1);}`,
    fragmentShader: LIB + `varying vec3 vP;varying float vT;void main(){vec3 c=mix(vec3(.050,.030,.022),vec3(.012,.014,.023),smoothstep(0.,.75,vT));
  c*=.85+.3*fbm(vP.xy*.004+vP.z*.003);c+=uGlow*.006*(1.-vT);gl_FragColor=vec4(c,1);}` });
  const o = new THREE.Mesh(g, m); o.frustumCulled = false; return o;
}

export function createCity(quality) {
  const r = rng(2027), X = lines(r), Z = lines(r), group = new THREE.Group();
  const b = buildings(X, Z, quality);
  group.add(mountains(), ground(X, Z, b.parks), b.mesh);
  const pts = points(X, Z, b.beacons, quality); pts.renderOrder = 2; group.add(pts);
  return { group, count: b.count };
}
