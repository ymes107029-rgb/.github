// 天空、雲層與象山樹冠
import * as THREE from 'three';
import { G, LIB, rng } from './shared.js';
import { hillH } from './city.js';

export function createSky() {
  const g = new THREE.SphereGeometry(28000, 48, 32);
  const m = new THREE.ShaderMaterial({ uniforms: G, side: THREE.BackSide, depthWrite: false,
    vertexShader: LIB + `varying vec3 vD;void main(){vD=position;vec4 p=projectionMatrix*viewMatrix*vec4(position+cameraPosition,1);gl_Position=p;gl_Position.z=p.w*.999999;}`,
    fragmentShader: LIB + `varying vec3 vD;void main(){
  vec3 d=normalize(vD);float y=max(d.y,0.);
  vec3 c=mix(vec3(.0105,.0165,.036),vec3(.0030,.0058,.0165),smoothstep(0.,.6,y));
  c+=vec3(.200,.090,.026)*exp(-y*19.)+vec3(.036,.022,.014)*exp(-y*6.);
  // 薄雲：底部受城市與煙火照亮
  vec2 u=d.xz/(y+.16);
  float n=fbm(u*1.15+vec2(uTime*.006,1.7)),n2=fbm(u*2.6+n*1.7+vec2(-uTime*.004,8.));
  float cl=smoothstep(.40,.86,n*.62+n2*.45)*smoothstep(.015,.14,y);
  vec3 toT=normalize(vec3(0,420,0)-cameraPosition);float near=pow(max(dot(d,toT),0.),7.);
  vec3 lit=mix(vec3(.062,.036,.026),vec3(.018,.022,.036),smoothstep(.05,.5,y))+uGlow*.012*(.12+near);
  c=mix(c,lit*(.55+.9*n2),cl*.72);
  c+=uGlow*.0065*near;
  vec2 s=vec2(atan(d.z,d.x)*190.,d.y*230.);vec2 id=floor(s);float h=h21(id);
  c+=vec3(.7,.8,1.)*step(.9935,h)*smoothstep(.32,.0,length(fract(s)-.5))*(1.-cl)*smoothstep(.10,.45,y)*.32*(.6+.4*sin(uTime*2.+h*900.));
  gl_FragColor=vec4(c,1);}` });
  const o = new THREE.Mesh(g, m); o.frustumCulled = false; o.renderOrder = 5; return o;
}

function leafTexture() {
  // 以貝茲曲線畫出一簇葉片；RGB 存亮度與厚度變化，A 為外形
  const S = 512, cv = document.createElement('canvas'); cv.width = cv.height = S * 2; const c = cv.getContext('2d'), r = rng(33);
  for (let q = 0; q < 4; q++) {
    c.save(); c.translate((q % 2) * S + S / 2, (q >> 1) * S + S / 2); c.beginPath(); c.rect(-S / 2, -S / 2, S, S); c.clip();
    for (let k = 0; k < 9; k++) {
      const a0 = k / 9 * 6.283 + r() * .5, len = S * (.24 + r() * .13);
      c.strokeStyle = 'rgb(70,60,60)'; c.lineWidth = 2.5; c.beginPath(); c.moveTo(0, 0); c.lineTo(Math.cos(a0) * len, Math.sin(a0) * len); c.stroke();
      for (let i = 2; i < 13; i++) {
        const t = i / 12, side = i % 2 ? 1 : -1, x = Math.cos(a0) * len * t, y = Math.sin(a0) * len * t, L = S * (.075 + r() * .045), W = L * (.17 + r() * .10), an = a0 + side * (.55 + r() * .6);
        c.save(); c.translate(x, y); c.rotate(an); const v = 105 + r() * 150 | 0, g = c.createLinearGradient(0, -W, 0, W);
        g.addColorStop(0, `rgb(${v},${v},${v})`); g.addColorStop(.49, `rgb(${v * .8 | 0},${v * .8 | 0},${v})`); g.addColorStop(.53, `rgb(${v * .55 | 0},${v * .55 | 0},${v})`); g.addColorStop(1, `rgb(${v * .7 | 0},${v * .7 | 0},${v})`);
        c.fillStyle = g; c.beginPath(); c.moveTo(0, 0); c.bezierCurveTo(L * .3, -W, L * .7, -W, L, 0); c.bezierCurveTo(L * .7, W, L * .3, W, 0, 0); c.fill(); c.restore();
      }
    }
    c.restore();
  }
  const t = new THREE.CanvasTexture(cv); t.colorSpace = THREE.NoColorSpace; t.anisotropy = 4; return t;
}

const DX = .64, DZ = .768;
export function createHill(quality) {
  const grp = new THREE.Group();
  // 山體
  const n = 110, pos = [], ix = [];
  for (let i = 0; i <= n; i++) for (let j = 0; j <= n; j++) {
    const a = 420 + i / n * 1500, b = -1300 + j / n * 2600, x = a * DX - b * DZ, z = a * DZ + b * DX;
    pos.push(x, hillH(x, z) - 1, z);
  }
  for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) { const a = i * (n + 1) + j; ix.push(a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(ix); g.computeVertexNormals();
  grp.add(new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: G, side: THREE.DoubleSide,
    vertexShader: LIB + `varying vec3 vP,vN;void main(){vP=position;vN=normal;gl_Position=projectionMatrix*viewMatrix*vec4(position,1);}`,
    fragmentShader: LIB + `varying vec3 vP,vN;void main(){if(vP.y<1.5)discard;vec3 c=vec3(.0035,.005,.005)*(.5+fbm(vP.xz*.12));c+=fireLight(vP,normalize(vN))*.006;gl_FragColor=vec4(haze(c,vP),1);}` })));

  // 樹冠：每棵樹由數十片葉簇構成，法線取自樹冠球面
  const r = rng(5), P = [], N = [], S = [];
  const tree = (x, z, h, rad, cards, sz) => {
    const y = hillH(x, z); if (y < 6) return;
    // 讓出鏡頭軌道，避免枝葉貼臉
    const a = x * DX + z * DZ, b = -x * DZ + z * DX; if (a > 1016 && a < 1110 && Math.abs(b - 4) < 34) return; const tone = r();
    const lobes = Array.from({ length: 5 }, () => [(r() - .5) * rad * 1.2, (r() - .35) * rad * .8, (r() - .5) * rad * 1.2, rad * (.45 + r() * .3)]);
    for (let i = 0; i < cards; i++) {
      const L = lobes[i % 5], u = r() * 2 - 1, a = r() * 6.283, q = Math.sqrt(1 - u * u), nx = q * Math.cos(a), ny = u * .8 + .2, nz = q * Math.sin(a), k = L[3] * (.72 + r() * .34);
      P.push(x + L[0] + nx * k, y + h + L[1] + ny * k * .85, z + L[2] + nz * k, sz * (.7 + r() * .6)); N.push(nx, ny, nz, r()); S.push(r() * 6.283, tone, Math.floor(r() * 4), 0);
    }
  };
  const d = quality < 1 ? .5 : 1;
  for (let i = 0; i < 620; i++) { // 鏡頭附近：高密度
    const a = 940 + r() * 190, b = (r() - .5) * 190; tree(a * DX - b * DZ, a * DZ + b * DX, 7 + r() * 5.5, 4.2 + r() * 2.6, Math.round((a > 985 ? 74 : 48) * d), a > 985 ? 2.3 : 3.2);
  }
  const split = P.length / 4;
  for (let i = 0; i < 7000; i++) { // 遠側山坡
    const a = 640 + r() * 1350, b = (r() - .5) * 2700; if (a > 935 && a < 1135 && Math.abs(b) < 100) continue;
    tree(a * DX - b * DZ, a * DZ + b * DX, 6 + r() * 5, 8 + r() * 4, Math.round(9 * d), 11);
  }
  // 近景與遠景分成兩個批次，鏡頭離開山頭後就不再繪製近景
  const quad = new THREE.PlaneGeometry(2, 2), geo = (a, b) => { const ig = new THREE.InstancedBufferGeometry(); ig.setIndex(quad.index); ig.setAttribute('position', quad.attributes.position);
  ig.setAttribute('iP', new THREE.InstancedBufferAttribute(new Float32Array(P.slice(a * 4, b * 4)), 4)); ig.setAttribute('iN', new THREE.InstancedBufferAttribute(new Float32Array(N.slice(a * 4, b * 4)), 4)); ig.setAttribute('iS', new THREE.InstancedBufferAttribute(new Float32Array(S.slice(a * 4, b * 4)), 4));
  ig.instanceCount = b - a; return ig; };
  const mat = new THREE.ShaderMaterial({
    uniforms: { ...G, uLeaf: { value: leafTexture() } }, side: THREE.DoubleSide,
    vertexShader: LIB + `attribute vec4 iP,iN,iS;varying vec2 vU;varying vec3 vP,vN,vF;varying vec2 vR;
void main(){vec3 n=normalize(iN.xyz);
  vec3 cam=normalize(cameraPosition-iP.xyz);vec3 f=normalize(mix(n,cam,.55));
  vec3 t=normalize(cross(vec3(.02,1,.03),f)),b=cross(f,t);
  float sw=sin(uTime*1.3+iP.x*.11+iP.z*.07)*.045+sin(uTime*3.1+iP.y+iS.x)*.02;
  float a=iS.x+sw,c=cos(a),s=sin(a);vec2 q=vec2(position.x*c-position.y*s,position.x*s+position.y*c)*iP.w;
  vP=iP.xyz+t*q.x+b*q.y+vec3(sw*3.,0,sw*2.);vN=n;vR=vec2(iN.w,iS.y);
  vec2 cell=vec2(mod(iS.z,2.),floor(iS.z/2.));vU=(position.xy*.5+.5+cell)*.5;vF=fireLight(vP,n);
  gl_Position=projectionMatrix*viewMatrix*vec4(vP,1);}`,
    fragmentShader: LIB + `uniform sampler2D uLeaf;varying vec2 vU;varying vec3 vP,vN,vF;varying vec2 vR;
void main(){vec4 t=texture2D(uLeaf,vU);if(t.a<.42)discard;
  vec3 n=normalize(vN),toC=normalize(vec3(-.64,.10,-.768));
  float lum=t.r*t.r;
  vec3 leaf=mix(vec3(.026,.056,.030),vec3(.052,.066,.032),vR.y)*(.5+lum);
  vec3 v=normalize(vP-cameraPosition);
  float wrap=max(dot(n,toC)*.6+.4,0.);
  float back=pow(max(dot(v,toC),0.),3.);            // 逆光穿透葉片
  float rim=pow(1.-abs(dot(n,v)),2.);
  float top=smoothstep(-.3,.9,n.y);
  vec3 c=leaf*vec3(.22,.34,.52)*(.12+.42*top);      // 夜空藍光
  c+=leaf*vec3(1.,.50,.20)*(wrap*1.5+back*rim*4.5*(.4+t.b))*.75*(.25+.75*top);
  c*=.35+.65*vR.x;
  c+=leaf*vF*1.5*(.4+back);
  gl_FragColor=vec4(haze(c,vP),1);}` });
  const leaves = new THREE.Mesh(geo(0, split), mat), slope = new THREE.Mesh(geo(split, P.length / 4), mat);
  for (const m of [leaves, slope]) { m.frustumCulled = false; grp.add(m); }
  return { group: grp, leaves, slope };
}
