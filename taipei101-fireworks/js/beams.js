// 塔身四周屋頂的探照燈：光柱方向由時間決定，隨倒數聚攏、歸零時展開
import * as THREE from 'three';
import { G, LIB, MIDNIGHT as M } from './shared.js';
const N = 12;
export function createBeams() {
  const g = new THREE.InstancedBufferGeometry(), q = new THREE.PlaneGeometry(2, 1, 1, 24); q.translate(0, .5, 0);
  g.setIndex(q.index); g.setAttribute('position', q.attributes.position); g.setAttribute('iA', new THREE.InstancedBufferAttribute(Float32Array.from({ length: N }, (_, i) => i), 1)); g.instanceCount = N;
  const u = { ...G, uAmt: { value: 0 }, uTilt: { value: .3 }, uCol: { value: new THREE.Vector3(1, .9, .75) } };
  const m = new THREE.ShaderMaterial({ uniforms: u, transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending,
    vertexShader: LIB + `attribute float iA;uniform float uTilt;varying vec2 vQ;varying float vF;
void main(){float a=(iA+.5)/${N}.*6.2832,s=mod(iA,2.)*2.-1.;
  vec3 b=vec3(sin(a)*265.,42.,cos(a)*265.);
  float az=a+s*.55*sin(uTime*.55+iA*.7),ti=uTilt+.16*sin(uTime*.8+iA*1.9);
  vec3 d=normalize(vec3(sin(az)*sin(ti),cos(ti),cos(az)*sin(ti)));
  float y=position.y*position.y;vec3 p=b+d*y*1150.;
  vec3 sd=normalize(cross(d,cameraPosition-p));
  p+=sd*position.x*(1.6+y*34.);vQ=vec2(position.x,y);
  vF=smoothstep(180.,420.,length(cameraPosition-b))*smoothstep(.0,.35,length(cross(d,normalize(cameraPosition-p))));
  gl_Position=projectionMatrix*viewMatrix*vec4(p,1);}`,
    fragmentShader: LIB + `uniform float uAmt;uniform vec3 uCol;varying vec2 vQ;varying float vF;
void main(){float r=abs(vQ.x),e=exp(-r*r*5.)-.0067;
  float n=.75+.5*vn(vec2(vQ.y*16.-uTime*.25,vQ.x*1.3));
  gl_FragColor=vec4(uCol*max(e,0.)*n*exp(-vQ.y*3.4)*(1.-vQ.y)*vF*uAmt,1);}` });
  const o = new THREE.Mesh(g, m); o.frustumCulled = false; o.renderOrder = 5.5;
  const ss = (a, b, t) => { const x = Math.min(Math.max((t - a) / (b - a), 0), 1); return x * x * (3 - 2 * x); };
  return { mesh: o, update(t) {
    const beat = t < M ? .75 + .45 * Math.exp(-(t % 1) * 4) : 1;
    u.uAmt.value = .062 * beat * (ss(2, 4, t) * (1 - .55 * ss(M + 1, M + 5, t)) * (1 - .75 * ss(24, 26, t)) + .55 * ss(34, 36, t) * (1 - ss(45, 49, t)));
    u.uTilt.value = .50 - .42 * ss(4, 11.6, t) + .55 * ss(M, M + .9, t);
    const c = ss(24, 27, t) - ss(33, 35, t); u.uCol.value.set(1 - .35 * c, .86 - .25 * c, .68 + .32 * c);
    o.visible = u.uAmt.value > .001;
  } };
}
