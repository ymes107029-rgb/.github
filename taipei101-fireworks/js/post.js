// HDR 後製：MSAA → 多層泛光 → 自動曝光 → 電影色調 → 暗角與底片顆粒
import * as THREE from 'three';
const VS = `varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0,1);}`;
export function createPost(renderer, samples = 4) {
  const o = { type: THREE.HalfFloatType, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter, depthBuffer: false, colorSpace: THREE.NoColorSpace };
  const main = new THREE.WebGLRenderTarget(4, 4, { ...o, depthBuffer: true, samples }), N = 7;
  const dn = Array.from({ length: N }, () => new THREE.WebGLRenderTarget(4, 4, o)), up = Array.from({ length: N }, () => new THREE.WebGLRenderTarget(4, 4, o));
  const quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)), cam = new THREE.Camera(), sc = new THREE.Scene(); quad.frustumCulled = false; sc.add(quad);
  const mk = (u, f) => new THREE.ShaderMaterial({ uniforms: u, vertexShader: VS, fragmentShader: f, depthTest: false, depthWrite: false });
  const T = () => ({ value: null }), V = () => ({ value: new THREE.Vector2() });
  const mD = mk({ t: T(), p: V(), first: { value: 0 } }, `uniform sampler2D t;uniform vec2 p;uniform float first;varying vec2 v;
vec3 s(vec2 o){vec3 c=min(texture2D(t,v+o*p).rgb,vec3(60.));if(first>.5){float l=dot(c,vec3(.3,.5,.2));c*=smoothstep(.25,1.6,l);c/=1.+.02*l;}return c;}
void main(){vec3 c=s(vec2(0))*.125;c+=(s(vec2(-1,-1))+s(vec2(1,-1))+s(vec2(-1,1))+s(vec2(1,1)))*.125;
c+=(s(vec2(-2,0))+s(vec2(2,0))+s(vec2(0,-2))+s(vec2(0,2)))*.0625+(s(vec2(-2,-2))+s(vec2(2,-2))+s(vec2(-2,2))+s(vec2(2,2)))*.03125;gl_FragColor=vec4(c,1);}`);
  const mU = mk({ t: T(), b: T(), p: V(), k: { value: 1 } }, `uniform sampler2D t,b;uniform vec2 p;uniform float k;varying vec2 v;
void main(){vec3 c=texture2D(t,v).rgb*4.;c+=2.*(texture2D(t,v+vec2(p.x,0)).rgb+texture2D(t,v-vec2(p.x,0)).rgb+texture2D(t,v+vec2(0,p.y)).rgb+texture2D(t,v-vec2(0,p.y)).rgb);
c+=texture2D(t,v+p).rgb+texture2D(t,v-p).rgb+texture2D(t,v+vec2(p.x,-p.y)).rgb+texture2D(t,v+vec2(-p.x,p.y)).rgb;gl_FragColor=vec4(texture2D(b,v).rgb+c/16.*k,1);}`);
  const mF = mk({ t: T(), b: T(), exp_: { value: 1 }, time: { value: 0 }, res: V(), fade: { value: 1 } }, `uniform sampler2D t,b;uniform float exp_,time,fade;uniform vec2 res;varying vec2 v;
vec3 tone(vec3 x){ // ACES 擬合（含色域壓縮，亮部自然趨白）
  const mat3 A=mat3(.59719,.07600,.02840,.35458,.90834,.13383,.04823,.01566,.83777),B=mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602);
  x=A*x;x=(x*(x+.0245786)-.000090537)/(x*(.983729*x+.4329510)+.238081);return clamp(B*x,0.,1.);}
float h(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
void main(){vec2 c=v-.5;float r2=dot(c,c);vec2 ca=c*r2*.0016;
  vec3 x=vec3(texture2D(t,v+ca).r,texture2D(t,v).g,texture2D(t,v-ca).b);
  // 輕度銳化：限制幅度，避免亮線出現黑邊
  vec2 px=1./res;vec3 av=(texture2D(t,v+vec2(px.x,0)).rgb+texture2D(t,v-vec2(px.x,0)).rgb+texture2D(t,v+vec2(0,px.y)).rgb+texture2D(t,v-vec2(0,px.y)).rgb)*.25;
  x+=clamp((x-av)*.55,-x*.28,x*.35);
  x+=texture2D(b,v).rgb*.050;x*=exp_*1.55;x*=1.-r2*.62;
  x=tone(x);
  x=mix(vec3(dot(x,vec3(.2126,.7152,.0722))),x,1.10);
  x=pow(x,vec3(1./2.2));
  x+=(h(gl_FragCoord.xy+fract(time*7.13)*517.)-.5)*(.014-.006*dot(x,vec3(.33)));
  gl_FragColor=vec4(x*fade,1);}`);
  const pass = (m, rt) => { quad.material = m; renderer.setRenderTarget(rt); renderer.render(sc, cam); };
  return {
    main,
    size(w, h) { main.setSize(w, h); for (let i = 0; i < N; i++) { const a = Math.max(2, w >> (i + 1)), b = Math.max(2, h >> (i + 1)); dn[i].setSize(a, b); up[i].setSize(a, b); } mF.uniforms.res.value.set(w, h); },
    render(scene, camera, exposure, time, fade = 1) {
      renderer.setRenderTarget(main); renderer.render(scene, camera);
      let src = main; for (let i = 0; i < N; i++) { mD.uniforms.t.value = src.texture; mD.uniforms.p.value.set(1 / src.width, 1 / src.height); mD.uniforms.first.value = i ? 0 : 1; pass(mD, dn[i]); src = dn[i]; }
      let cur = dn[N - 1]; for (let i = N - 2; i >= 0; i--) { mU.uniforms.t.value = cur.texture; mU.uniforms.b.value = dn[i].texture; mU.uniforms.p.value.set(1 / cur.width, 1 / cur.height); mU.uniforms.k.value = .92; pass(mU, up[i]); cur = up[i]; }
      mF.uniforms.t.value = main.texture; mF.uniforms.b.value = cur.texture; mF.uniforms.exp_.value = exposure; mF.uniforms.time.value = time; mF.uniforms.fade.value = fade; pass(mF, null);
    },
  };
}
