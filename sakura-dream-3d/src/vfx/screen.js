// 全畫面後製特效：可用 vUv、uTime、uI（強度）、uColor、uRes、src(uv)；需設定 col。
export const SCREEN = {
  holo: `float scan = fract(uTime*0.22); float band = smoothstep(0.05,0.0,abs(vUv.y-scan)); col = src(vUv + vec2(band*0.012*uI,0.0));
    float l = dot(col, vec3(0.3,0.6,0.1)); float ln = 0.75 + 0.25*sin(vUv.y*uRes.y*1.4 - uTime*9.0);
    vec3 h = uColor*(l*1.7+0.025)*ln; float gridx = step(0.985, fract(vUv.x*uRes.x/38.0)); h += uColor*gridx*0.07;
    col = mix(col, h, clamp(uI*0.75,0.0,1.0)) + uColor*band*0.6*uI;`,
  glitch: `float step_ = floor(uTime*9.0); float row = floor(vUv.y*24.0); float r = fract(sin(row*91.3 + step_*47.1)*4375.5);
    float on = step(1.0-0.22*uI, r); vec2 uv = vUv + vec2(on*(r-0.89)*0.45, 0.0);
    col = vec3(src(uv+vec2(0.012*on,0.0)).r, src(uv).g, src(uv-vec2(0.012*on,0.0)).b);
    float block = step(0.985, fract(sin(dot(floor(vUv*vec2(10.0,22.0)), vec2(12.9,78.2)) + step_)*437.5)); col = mix(col, col.brg*1.8+0.06, block*min(uI,1.0));`,
  pixel: `vec2 cells = uRes / max(2.0, 7.0*uI + sin(uTime*1.5)*1.5); vec2 uv = (floor(vUv*cells)+0.5)/cells; col = src(uv);
    col = floor(col*9.0+0.5)/9.0; vec2 f = fract(vUv*cells); col *= 0.82 + 0.18*step(0.12, min(f.x,f.y));`,
  ink: `vec2 px = 1.5/uRes; vec2 w = vec2(sin(vUv.y*90.0+uTime), cos(vUv.x*70.0-uTime))*0.0022; vec2 uv = vUv+w;
    float l = dot(src(uv), vec3(0.3,0.6,0.1)); float gx = dot(src(uv+vec2(px.x,0.0))-src(uv-vec2(px.x,0.0)), vec3(0.33)); float gy = dot(src(uv+vec2(0.0,px.y))-src(uv-vec2(0.0,px.y)), vec3(0.33));
    float edge = smoothstep(0.02,0.22, length(vec2(gx,gy))); float wash = floor(sqrt(l)*4.0)/4.0;
    float paper = 0.92 + 0.08*fract(sin(dot(floor(vUv*uRes/2.0), vec2(12.9,78.2)))*437.5);
    vec3 inkc = uColor*paper*(1.0 - wash*0.82) - edge*0.5; col = mix(src(vUv), inkc, clamp(uI,0.0,1.0));`,
  chroma: `vec2 d = (vUv-0.5); float k = (0.022 + 0.008*sin(uTime*2.0))*uI*(0.4+dot(d,d)*3.0); col = vec3(src(vUv-d*k*2.0).r, src(vUv).g, src(vUv+d*k*2.0).b);`,
  kaleido: `vec2 p = (vUv-0.5)*vec2(uRes.x/uRes.y,1.0); float r = length(p); float an = atan(p.y,p.x) + uTime*0.15; float seg = 6.2832/8.0;
    an = abs(mod(an, seg) - seg*0.5); vec2 m = vec2(cos(an + 1.3), sin(an + 1.3))*r; vec2 uv = m*vec2(uRes.y/uRes.x,1.0)+0.5;
    col = mix(src(vUv), src(clamp(uv,0.0,1.0)), clamp(uI,0.0,1.0));`,
  heat: `float fade = smoothstep(0.85, 0.0, vUv.y); vec2 uv = vUv + vec2(sin(vUv.y*55.0 - uTime*7.0) + sin(vUv.y*23.0+vUv.x*31.0 - uTime*4.0), sin(vUv.x*40.0+uTime*5.0)*0.5)*0.016*uI*(0.45+fade);
    col = src(uv); col *= vec3(1.0+0.12*fade*uI, 1.0+0.03*fade*uI, 1.0);`,
  letterbox: `col = src(vUv); float bar = 0.11*min(uI,2.0)*clamp(uTime*1.5,0.0,1.0); float edge = min(vUv.y, 1.0-vUv.y); col *= smoothstep(bar-0.002, bar+0.002, edge);`,
  dof: `float blur = smoothstep(0.08, 0.45, abs(vUv.y - 0.55 - 0.02*sin(uTime*0.5)))*uI*7.0; vec3 sum = vec3(0.0);
    for (int i = 0; i < 24; i++) { float a = float(i)*2.39996; float rr = sqrt(float(i)/24.0); sum += src(vUv + vec2(cos(a),sin(a))*rr*blur/uRes); } col = sum/24.0;`,
  vignette: `vec2 d = (vUv-0.5)*vec2(1.0, 1.15); float v = smoothstep(0.75, 0.2, length(d)*(0.75+0.25*uI) + 0.012*sin(uTime*1.3)); col = src(vUv)*mix(1.0, v, clamp(uI,0.0,1.0));`,
  grain: `col = src(vUv); float n = fract(sin(dot(floor(vUv*uRes/1.5) + floor(uTime*24.0)*13.1, vec2(12.9898,78.233)))*43758.5453) - 0.5;
    col += n*0.13*uI; float scratch = step(0.9985, fract(sin(floor(vUv.x*400.0)*7.7 + floor(uTime*12.0)*3.3)*91.7)); col += scratch*0.14*uI; col *= 1.0 - 0.05*uI*sin(uTime*37.0);`,
  grade: `vec3 c0 = src(vUv); float l = dot(c0, vec3(0.3,0.6,0.1)); vec3 shadow = vec3(0.0,0.05,0.09); vec3 hi = uColor;
    vec3 g = mix(shadow*0.6 + c0*0.85, c0*hi*1.06, smoothstep(0.02,0.5,l)); col = mix(c0, g, clamp(uI,0.0,1.0)); col = mix(vec3(dot(col,vec3(0.333))), col, 1.12);`,
  anamorphic: `col = src(vUv); vec3 streak = vec3(0.0); for (int i = -16; i <= 16; i++) { vec3 s0 = src(vUv + vec2(float(i)*0.014, 0.0)); float b = max(0.0, dot(s0, vec3(0.333)) - 0.32); streak += b*(1.0 - abs(float(i))/17.0); }
    col += uColor*streak*0.16*uI*(0.9+0.1*sin(uTime*3.0));`,
};
