// 共用：亂數、時間軸常數、全域 uniform、GLSL 函式庫
import * as THREE from 'three';

export const MIDNIGHT = 12;      // 倒數歸零的秒數
export const DURATION = 50;      // 整場秀長度
export const LEVELS = 10;        // 8 層斗 + 塔冠 + 塔尖

// 台北 101 尺寸（公尺）
export const BASE_TOP = 113;     // 基座頂（約 26 樓）
export const MOD_H = 34.6;       // 每一「斗」八層樓
export const MOD_W0 = 22.6;      // 斗底半寬
export const MOD_W1 = 26.4;      // 斗頂半寬
export const ledgeY = i => i < 8 ? BASE_TOP + (i + 1) * MOD_H + 1.2 : i === 8 ? 441 : 507;
export const ledgeR = i => i < 8 ? MOD_W1 + 0.6 : i === 8 ? 9 : 0.5;

// 河道：自東向西流經塔的北側，再轉向南。回傳到河心線的帶號距離（與 GLSL 的 riverD 相同）
export const RIVER_W = 170;
export function riverD(x, z) {
  const a = Math.max(-(x + 90 * Math.sin(z * .0021)) / 1900, 0), b = Math.max(-(z + 95 * Math.sin(x * .0019 + .8)) / 1080, 0);
  const f = Math.pow(a ** 4 + b ** 4, .25); if (f < .05) return -1000;
  return (f - 1) / Math.hypot((a / f) ** 3 / 1900, (b / f) ** 3 / 1080);
}
export const WHEEL = { x: 230, y: 92, z: -1290, r: 76 };

export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// 所有材質共用同一份 uniform 物件，改一次全部生效
export const G = {
  uTime: { value: 0 },
  uFire: { value: Array.from({ length: LEVELS }, () => new THREE.Vector3()) },
  uFireY: { value: Array.from({ length: LEVELS }, (_, i) => ledgeY(i)) },
  uSat: { value: Array.from({ length: 6 }, () => new THREE.Vector3(0, -9999, 0)) }, // 城市上空煙火的光源
  uSatC: { value: Array.from({ length: 6 }, () => new THREE.Vector3()) },
  uShow: { value: new THREE.Vector4(0, 0, 0, 0) }, // 城市燈光秀：光波半徑、光波強度、外牆燈光量、拍點
  uShowA: { value: new THREE.Vector3(1, .7, .4) }, uShowB: { value: new THREE.Vector3(.4, .6, 1) },
  uGlow: { value: new THREE.Vector3() },
  uRes: { value: new THREE.Vector2(1, 1) },
};

export const LIB = /* glsl */`
#define LV ${LEVELS}
uniform float uTime;
uniform vec3 uFire[LV];
uniform float uFireY[LV];
uniform vec3 uGlow;
uniform vec3 uSat[6],uSatC[6];
uniform vec4 uShow;uniform vec3 uShowA,uShowB;
float riverD(vec2 p){float a=max(-(p.x+90.*sin(p.y*.0021))/1900.,0.),b=max(-(p.y+95.*sin(p.x*.0019+.8))/1080.,0.);
  a*=1.;float f=pow(a*a*a*a+b*b*b*b,.25);if(f<.05)return -1000.;
  float u=a/f,v=b/f;return (f-1.)/length(vec2(u*u*u/1900.,v*v*v/1080.));}
// 由塔向外擴散的光波：前緣銳利、後方拖出餘光
float cityWave(vec2 p){float d=uShow.x-length(p);return uShow.y*(d<0.?exp(d*.022):exp(-d*.0034));}
float h11(float p){p=fract(p*.1031);p*=p+33.33;p*=p+p;return fract(p);}
float h21(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
vec2 h22(vec2 p){vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));q+=dot(q,q.yzx+33.33);return fract((q.xx+q.yz)*q.zy);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
  return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*vn(p);p=mat2(1.6,1.2,-1.2,1.6)*p+7.1;a*=.5;}return s;}
// 解析式濾波的脈衝列：遠看自動平均，不會產生摩爾紋
float pulse(float x,float duty,float w){
  w=max(w,1e-4);float a=x+w*.5,b=x-w*.5;
  return ((floor(a)*duty+min(fract(a),duty))-(floor(b)*duty+min(fract(b),duty)))/w;}
// 煙火對一般物體的照明
vec3 fireLight(vec3 p,vec3 n){
  vec3 s=vec3(0);
  for(int i=0;i<LV;i++){vec3 d=vec3(0,uFireY[i]+12.,0)-p;float q=dot(d,d);
    s+=uFire[i]*(.22+.78*max(dot(n,d)/sqrt(q),0.))*9000./(q+12000.);}
  for(int i=0;i<6;i++){vec3 d=uSat[i]-p;float q=dot(d,d);s+=uSatC[i]*(.18+.82*max(dot(n,d)/sqrt(q+1.),0.))*9000./(q+9000.);}
  return s;}
vec3 haze(vec3 c,vec3 p){
  vec3 v=p-cameraPosition;float d=length(v);
  float k=exp(-max(min(p.y,cameraPosition.y),0.)/520.);
  float f=1.-exp(-d*.000125*(.35+.65*k));
  vec3 tint=mix(vec3(.030,.030,.045),vec3(.120,.062,.034),exp(-max(p.y,0.)/420.));
  tint+=uGlow*.018*exp(-length(p.xz)/1500.);
  return mix(c,tint,f);}
`;
export const VLIB = LIB;
