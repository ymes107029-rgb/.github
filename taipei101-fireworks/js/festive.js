// 城市裡的節慶點綴：河岸摩天輪與歸零後升空的天燈
import * as THREE from 'three';
import { G, LIB, MIDNIGHT as M, WHEEL, rng } from './shared.js';

function wheel() {
  const p = [], a = [], R = WHEEL.r, add = (rad, ang, kind, k) => { p.push(rad, ang, 0); a.push(kind, k); };
  for (let i = 0; i < 220; i++) { add(R, i / 220 * 6.2832, 0, 1); add(R * .90, i / 220 * 6.2832, 0, .6); }
  for (let i = 0; i < 24; i++) for (let j = 2; j < 22; j++) add(R * j / 24, i / 24 * 6.2832, 1, .8);
  for (let i = 0; i < 36; i++) add(R * 1.06, i / 36 * 6.2832, 2, 3.2);
  for (const s of [-1, 1]) for (let j = 0; j < 26; j++) { p.push(s * (1 - j / 26) * R * .55, -j / 26, 0); a.push(3, .7); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('aA', new THREE.Float32BufferAttribute(a, 2));
  const m = new THREE.ShaderMaterial({ uniforms: G, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
    vertexShader: LIB + `attribute vec2 aA;uniform vec2 uRes;varying vec3 vC;
void main(){float an=position.y+uTime*.05;vec3 o=vec3(${WHEEL.x}.,${WHEEL.y}.,${WHEEL.z}.);
  vec3 p=o+vec3(cos(an),sin(an),0)*position.x;
  if(aA.x>2.5)p=vec3(o.x+position.x,o.y*(1.+position.y),o.z);
  float w=position.y*3.-uTime*2.4+position.x*.05;
  vec3 c=.5+.5*cos(w+vec3(0,2.1,4.2));c=mix(c,mix(uShowA,uShowB,.5+.5*sin(w)),.55);
  if(aA.x>.5&&aA.x<1.5)c*=.35+1.3*pow(.5+.5*sin(position.x*.16-uTime*6.28),3.);
  if(aA.x>1.5)c=vec3(1.,.86,.62);
  vec4 mv=viewMatrix*vec4(p,1);gl_Position=projectionMatrix*mv;
  float px=1.5*projectionMatrix[1][1]*uRes.y/max(-mv.z,1.),s=clamp(px,1.6,uRes.y*.012);gl_PointSize=s*2.;
  vC=c*aA.y*3.4*min(1.,px*px/(s*s)+.15)*exp(mv.z*.00011);}`,
    fragmentShader: `varying vec3 vC;void main(){float r=length(gl_PointCoord-.5)*2.;float a=exp(-r*r*5.)-.0067;if(a<=0.)discard;gl_FragColor=vec4(vC*a,1);}` });
  const o = new THREE.Points(g, m); o.frustumCulled = false; o.renderOrder = 2; return o;
}

function lanterns() {
  const N = 520, r = rng(615), A = [], B = [], q = new THREE.PlaneGeometry(2, 2), g = new THREE.InstancedBufferGeometry();
  for (let i = 0; i < N; i++) { const a = r() * 6.2832, d = 170 + Math.pow(r(), .8) * 1250; A.push(Math.cos(a) * d, 14 + r() * 24, Math.sin(a) * d, M + 1 + Math.pow(r(), .8) * 34); B.push(7 + r() * 7, 2.3 + r() * 1.1, r() * 6.28, r()); }
  g.setIndex(q.index); g.setAttribute('position', q.attributes.position); g.setAttribute('iA', new THREE.InstancedBufferAttribute(new Float32Array(A), 4)); g.setAttribute('iB', new THREE.InstancedBufferAttribute(new Float32Array(B), 4)); g.instanceCount = N;
  const m = new THREE.ShaderMaterial({ uniforms: G, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
    vertexShader: LIB + `attribute vec4 iA,iB;uniform vec2 uRes;varying vec2 vQ;varying vec3 vC;
void main(){float t=uTime-iA.w;vQ=position.xy;vC=vec3(0);if(t<0.){gl_Position=vec4(2,2,2,1);return;}
  vec3 p=iA.xyz+vec3(2.2*t+sin(t*.5+iB.z)*7.,iB.x*(t-1.6*(1.-exp(-t/1.6))),-1.*t+cos(t*.4+iB.z)*7.);
  vec4 mv=viewMatrix*vec4(p,1);float d=-mv.z,px=iB.y*projectionMatrix[1][1]*uRes.y*.5/max(d,1.),s=max(px,1.3);
  mv.xy+=position.xy*iB.y*3.*s/px;gl_Position=projectionMatrix*mv;
  float f=.85+.15*sin(uTime*9.+iB.z*7.);
  vC=mix(vec3(1.,.42,.12),vec3(1.,.60,.24),iB.w)*f*min(1.,px/s+.1)*smoothstep(90.,220.,d)*smoothstep(0.,1.5,t)*exp(-d*.0002);}`,
    fragmentShader: `varying vec2 vQ;varying vec3 vC;void main(){vec2 q=vQ*3.;
  float w=mix(.60,.92,smoothstep(-1.1,.7,q.y)),b=(1.-smoothstep(w-.12,w+.08,abs(q.x)))*(1.-smoothstep(1.,1.2,abs(q.y)));
  float in_=b*(.55+1.5*exp(-(q.y+1.)*1.5));float r=length(vQ);
  gl_FragColor=vec4(vC*(in_*2.3+max(exp(-r*r*7.)-.001,0.)*.30*smoothstep(1.,.7,r)),1);}` });
  const o = new THREE.Mesh(g, m); o.frustumCulled = false; o.renderOrder = 5.6; return o;
}
export function createFestive() { const g = new THREE.Group(); g.add(wheel(), lanterns()); return g; }
