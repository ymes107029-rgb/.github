// 粒子特效：每個特效有自己的運動公式（move）、形狀（shape）與混色方式。
// move 可用：s = 四個隨機值(vec4)、anchor = 植物上的點、t = 時間、u = uAge
// 需設定：p 位置、size 大小、a 透明度；可改 c 顏色、ang 旋轉、sq 拉伸；flatQuad 使粒子平貼地面。
// 形狀一律用 fill(值, 上限) 做抗鋸齒邊緣；halo(強度) 補一圈柔光。
export const SHAPE_HELPERS = `
  float fill(float v, float lim) { float w = fwidth(v)*0.9 + 0.012; return 1.0 - smoothstep(lim - w, lim + w, v); }
  float halo(vec2 p, float k) { return exp(-dot(p,p)*4.5)*k; }`;

export const SHAPES = {
  glow: 'm = exp(-dot(q,q)*5.0)*0.75 + exp(-dot(q,q)*40.0)*0.6;',
  dot: 'm = fill(length(q), 0.55) + halo(q, 0.45);',
  star4: 'm = exp(-abs(q.x*q.y)*38.0) * smoothstep(1.0, 0.05, length(q)) + exp(-dot(q,q)*24.0)*0.7;',
  star5: 'float an = atan(q.y,q.x); float r = length(q); m = fill(r, 0.34 + 0.4*pow(abs(cos(an*2.5)), 3.0))*(0.75+0.25*(1.0-r)) + halo(q, 0.35);',
  petal: 'float notch = 0.3*smoothstep(0.45,0.95,q.y)*smoothstep(0.3,0.0,abs(q.x)); m = fill(length(q*vec2(1.6,1.0)) + notch, 0.95) * (0.72 + 0.28*smoothstep(-0.9,0.7,q.y)) * (1.0 - 0.18*smoothstep(0.05,0.0,abs(q.x))*step(q.y,0.2));',
  leaf: 'float w = 0.55*(1.0-q.y*q.y); m = fill(abs(q.x) - w, 0.0) * (0.7 + 0.3*smoothstep(0.02,0.09,abs(q.x))) * (0.85 + 0.15*step(0.0,q.x));',
  maple: 'float an = atan(q.x,q.y); float r = length(q); m = fill(r, 0.36 + 0.58*pow(abs(cos(an*2.5)), 5.0) + 0.06*cos(an*17.0)) * (0.7 + 0.3*(1.0-r) + 0.2*smoothstep(0.03,0.0,abs(sin(an*2.5))*r));',
  flake: 'float an = atan(q.y,q.x); float r = length(q); float arm = abs(sin(an*3.0))*r; m = fill(r,0.95)*max(fill(arm,0.075), fill(abs(r-0.55),0.06)*fill(arm,0.3)) + halo(q, 0.3);',
  drop: 'float d = length(vec2(q.x*(1.6+max(q.y,0.0)*2.5), q.y)); m = fill(d, 0.9)*(0.55+0.45*smoothstep(0.3,0.9,d)) + exp(-dot(q-vec2(-0.15,-0.35), q-vec2(-0.15,-0.35))*40.0)*0.6;',
  streak: 'm = (exp(-q.x*q.x*45.0) + exp(-q.x*q.x*9.0)*0.3) * smoothstep(1.0, -0.2, q.y) * smoothstep(-1.0, -0.6, q.y);',
  dash: 'm = (exp(-q.y*q.y*90.0) + exp(-q.y*q.y*14.0)*0.25) * smoothstep(1.0, 0.0, abs(q.x));',
  ring: 'm = smoothstep(0.14, 0.0, abs(length(q)-0.8));',
  bubble: 'float r = length(q); m = fill(r,0.9)*(smoothstep(0.55,0.9,r)*0.75 + 0.06) + exp(-dot(q-vec2(-0.35,0.4), q-vec2(-0.35,0.4))*40.0) + exp(-dot(q-vec2(0.3,-0.4), q-vec2(0.3,-0.4))*70.0)*0.5;',
  heart: 'vec2 h = q*1.25; h.y -= 0.15; float x = h.x*h.x; float y = h.y - sqrt(abs(h.x))*0.55; m = fill(x + y*y*1.4, 0.72)*(0.8+0.2*q.y) + exp(-dot(q-vec2(-0.3,0.3), q-vec2(-0.3,0.3))*26.0)*0.35;',
  // 蝴蝶：上大下小的翅膀、翅脈、邊緣亮點、細長身體與觸角
  wing: 'float f = 0.3 + 0.7*abs(sin(t*9.0 + s.w*30.0)); vec2 w = vec2(abs(q.x)/f, q.y); vec2 a1 = w - vec2(0.06,0.05); float an1 = atan(a1.y,a1.x); float r1 = length(a1); float up = fill(r1, 0.98*pow(max(0.0, sin(clamp(an1*1.9, 0.0, 3.14159))), 0.45)); vec2 a2 = w - vec2(0.06,-0.02); float an2 = atan(a2.y,a2.x); float r2 = length(a2); float low = fill(r2, 0.72*pow(max(0.0, sin(clamp(-an2*2.0, 0.0, 3.14159))), 0.5)); float wings = max(up, low*0.85); float vein = smoothstep(0.82, 1.0, cos((q.y > 0.0 ? an1 : an2)*13.0))*0.3; float spot = fill(length(w - vec2(0.68,0.5)), 0.07) + fill(length(w - vec2(0.44,-0.42)), 0.05); m = wings*(0.35 + 0.65*smoothstep(0.1,0.85,length(w)) - vein) + spot*0.8 + fill(abs(q.x),0.035)*fill(abs(q.y+0.05),0.45) + fill(abs(abs(q.x)-(q.y-0.4)*0.45),0.012)*step(0.4,q.y)*step(q.y,0.85);',
  seed: 'float an = atan(q.y-0.25,q.x); float r = length(q-vec2(0.0,0.25)); m = fill(r,0.7)*fill(abs(sin(an*9.0)),0.14) + fill(abs(q.x),0.03)*step(q.y,0.25)*step(-0.9,q.y) + fill(length(q+vec2(0.0,0.85)),0.1);',
  diamond: 'm = fill(abs(q.x)*1.8 + abs(q.y), 1.0) * (0.55 + 0.45*step(0.0, q.x*q.y)) + halo(q, 0.35);',
  rune: 'vec2 g = floor((q*0.5+0.5)*vec2(3.0,5.0)); float on = step(0.45, fract(sin(dot(g, vec2(12.9,78.2)) + floor(s.w*40.0))*437.5)); vec2 cell = abs(fract((q*0.5+0.5)*vec2(3.0,5.0))-0.5); m = max(on*fill(max(cell.x,cell.y),0.4)*step(abs(q.x),0.62)*step(abs(q.y),0.85), fill(abs(length(q)-0.95),0.035)) + halo(q, 0.2);',
  blade: 'm = fill(abs(q.x - 0.25*q.y*q.y*sign(s.w-0.5)), max(0.0, 0.22*(0.5-q.y*0.5))) * (0.55+0.45*smoothstep(-1.0,1.0,q.y));',
  shard: 'float an = atan(q.y,q.x); m = fill(length(q), 0.25 + 0.68*pow(abs(cos(an*3.0 + s.w*9.0)), 18.0)) + halo(q, 0.6);',
  puff: 'm = smoothstep(1.0, 0.0, length(q)); m *= m * (0.6 + 0.4*sin(q.x*5.0+s.w*20.0)*sin(q.y*4.0+t*0.4));',
};

const H = 'float ang0 = s.x*6.2832;';
const P = (count, shape, move, opts = {}) => ({ count, shape, move, ...opts });

export const PARTICLES = {
  stardust: P(900, 'star4', `${H} p = vec3(cos(ang0)*(1.0+s.y*uRadius*1.4), s.z*(uTop+2.0), sin(ang0)*(1.0+s.y*uRadius*1.4));
    p.y += sin(t*0.3+s.w*9.0)*0.2; size = 0.05+s.w*0.09; a = pow(0.5+0.5*sin(t*2.0+s.w*40.0), 3.0);`),
  spores: P(420, 'glow', `p = vec3((s.x-0.5)*uRadius*3.0, fract(s.y + t*0.03)*(uTop+1.0), (s.z-0.5)*uRadius*3.0);
    p.x += sin(t*0.7+s.w*20.0)*0.5; p.z += cos(t*0.5+s.x*17.0)*0.5; size = 0.07+s.w*0.07; a = 0.5+0.5*sin(t*3.0*s.w+s.x*9.0);`),
  pixies: P(360, 'glow', `float k = floor(s.x*12.0); float lag = fract(s.y)*0.55; float tt = t*0.8 - lag + k*3.7;
    p = vec3(sin(tt*(0.7+k*0.05))*uRadius, uTop*0.55 + sin(tt*1.3+k)*uTop*0.35, cos(tt*(0.9-k*0.03))*uRadius);
    size = 0.22*(1.0-lag*1.6)*(0.6+s.z*0.4); a = 1.0 - lag*1.7;`),
  ascend: P(500, 'streak', `float k = fract(s.y + t*(0.12+s.w*0.15)); float r = 0.3 + s.z*1.6; p = vec3(cos(ang0)*r*(1.0-k*0.4), k*(uTop+2.5), sin(ang0)*r*(1.0-k*0.4));
    size = 0.22; sq = vec2(0.35, 1.8); a = sin(k*3.14159);`.replace('cos(ang0)', 'cos(s.x*6.2832)').replace('sin(ang0)', 'sin(s.x*6.2832)')),
  vortex: P(1200, 'dot', `float k = fract(s.y + t*0.07); float an = s.x*0.5 + floor(s.z*4.0)*1.5708 + k*11.0 - t*1.2; float r = 0.4 + k*uRadius*1.15;
    p = vec3(cos(an)*r, k*(uTop+0.8) + (s.w-0.5)*0.3, sin(an)*r); size = 0.035+s.w*0.035; a = sin(k*3.14159);`),
  rainbow: P(800, 'diamond', `float an = s.x*6.2832 + t*0.25*(0.5+s.y); float r = 1.0+s.y*uRadius*1.2;
    p = vec3(cos(an)*r, 0.4+s.z*uTop + sin(t+s.w*30.0)*0.25, sin(an)*r); size = 0.08+s.w*0.06; ang = t*2.0+s.w*9.0; a = 0.9;
    c = 0.55 + 0.45*cos(6.2832*(s.y + t*0.08 + vec3(0.0,0.33,0.67)));`),
  sparks: P(600, 'dash', `float wave = floor(s.x*3.0); float k = fract(u*0.55 + wave/3.0 + s.w*0.08); vec3 d = normalize(vec3(sin(s.y*40.0), s.z*2.0-0.4, cos(s.y*40.0)));
    vec3 o = vec3(sin(wave*2.4)*uRadius*0.6, uTop*(0.55+wave*0.15), cos(wave*2.4)*uRadius*0.6); float v = 2.4+s.w*2.0;
    p = o + d*v*k*(1.6-k*0.6) - vec3(0.0, k*k*2.6, 0.0); size = 0.2; vec3 vel = d*v*(1.6-k*1.2) - vec3(0.0,k*5.2,0.0);
    ang = atan((viewMatrix*vec4(vel,0.0)).y, (viewMatrix*vec4(vel,0.0)).x); sq = vec2(1.6, 0.6); a = 1.0-k;`),
  orbits: P(480, 'glow', `float ring = floor(s.x*4.0); float an = s.y*0.9 + ring*1.57 + t*(0.5+ring*0.18); float tilt = 0.35+ring*0.4; float r = uRadius*(0.8+ring*0.13);
    vec3 o = vec3(cos(an)*r, 0.0, sin(an)*r); p = vec3(o.x, o.z*sin(tilt), o.z*cos(tilt)); float cs = cos(ring*1.3), sn = sin(ring*1.3); p.xz = mat2(cs,-sn,sn,cs)*p.xz; p.y += uTop*0.62;
    float head = s.y; size = 0.05 + head*head*0.2; a = head;`),

  petalRain: P(1400, 'petal', `float k = fract(s.y + t*(0.09+s.w*0.07)); p = vec3((s.x-0.5)*uRadius*4.0 + sin(t*1.5+s.w*40.0)*0.35 + k*1.2, (1.0-k)*(uTop+3.0), (s.z-0.5)*uRadius*4.0);
    size = 0.055+s.w*0.035; ang = t*2.5*(s.w-0.3)+s.x*9.0; sq = vec2(max(0.2, abs(sin(t*3.0+s.z*30.0))), 1.0); a = smoothstep(0.0,0.08,k);`, { normal: true }),
  petalTornado: P(1600, 'petal', `float k = fract(s.y + t*0.11); float an = s.x*6.2832 + t*(3.2 - k*1.8); float r = 0.25 + k*k*3.2 + s.z*0.45;
    p = vec3(cos(an)*r + sin(t*0.7)*k, k*(uTop+1.5), sin(an)*r); size = 0.06+s.w*0.07; ang = an*2.0; a = smoothstep(0.0,0.05,k)*smoothstep(1.0,0.8,k);`, { normal: true }),
  goldLeaves: P(500, 'leaf', `float k = fract(s.y + t*(0.05+s.w*0.04)); float sw = sin(t*1.1 + s.w*25.0 + k*9.0);
    p = vec3((s.x-0.5)*uRadius*3.2 + sw*0.9, (1.0-k)*(uTop+2.0), (s.z-0.5)*uRadius*3.2 + cos(t*0.8+s.x*30.0)*0.5);
    size = 0.085+s.w*0.055; ang = sw*1.2; sq = vec2(0.35+0.65*abs(cos(t*2.0+s.z*9.0)), 1.0); a = 1.0; c = mix(uColor, vec3(1.0,0.95,0.7), pow(abs(sin(t*2.0+s.w*50.0)), 12.0)) * 0.8;`, { normal: true }),
  mapleDance: P(360, 'maple', `float an = s.x*6.2832 + t*(0.35+s.w*0.4); float r = uRadius*(0.45+s.y*0.9); float h = 0.3 + s.z*uTop;
    p = vec3(cos(an)*r, h + sin(an*3.0+s.w*9.0)*0.7, sin(an)*r); size = 0.14+s.w*0.1; ang = an*1.5 + t; sq = vec2(0.45+0.55*abs(sin(t*1.7+s.w*20.0)), 1.0); a = 1.0;
    c = uColor*(0.6+s.w*0.7);`, { normal: true }),
  petalCarpet: P(2200, 'petal', `float r = sqrt(s.y)*uRadius*1.5; float an = s.x*6.2832; float grow = clamp(u*0.25 - r*0.12, 0.0, 1.0);
    p = vec3(cos(an)*r, 0.03 + s.w*0.04, sin(an)*r); size = 0.11*grow; ang = s.z*6.2832; a = grow; c = uColor*(0.55+s.w*0.5); flatQuad = true;`, { normal: true }),
  petalRibbon: P(1300, 'petal', `float k = fract(s.y*0.999 + t*0.05); float an = k*12.566 + t*0.3; float wide = (s.x-0.5)*0.7;
    p = vec3(cos(an)*(uRadius*0.85+wide*0.4), 0.6 + k*uTop*0.95 + sin(an*2.0+t)*0.35 + wide, sin(an)*(uRadius*0.85+wide*0.4));
    size = 0.05+s.w*0.04; ang = an + s.z*2.0; a = sin(k*3.14159);`),
  dandelion: P(150, 'seed', `float k = fract(s.y + t*0.025); p = vec3(mod(s.x*14.0 + t*(0.5+s.w*0.4), 14.0)-7.0, 0.5 + s.z*uTop + sin(t*0.6+s.w*20.0)*0.6 + k, sin(s.x*40.0)*uRadius*1.4);
    size = 0.2+s.w*0.1; ang = sin(t+s.w*30.0)*0.35; a = smoothstep(0.0,0.1,k)*smoothstep(1.0,0.9,k);`, { normal: true }),

  violetOrbs: P(160, 'glow', `float an = s.x*6.2832 + t*0.12*(s.w-0.5)*4.0; float r = uRadius*(0.35+s.y*1.0); float breathe = 0.6+0.4*sin(t*1.6+s.w*20.0);
    p = vec3(cos(an)*r, 0.5+s.z*uTop + sin(t*0.9+s.w*9.0)*0.4, sin(an)*r); size = (0.14+s.w*0.3)*breathe; a = 0.85*breathe;`),
  butterflies: P(40, 'wing', `float tt = t*0.45 + s.w*30.0; float r = uRadius*(0.5+s.y*0.8);
    p = vec3(sin(tt*(0.8+s.x))*r, 0.8 + s.z*uTop + sin(tt*3.1)*0.5, cos(tt*(1.1-s.x*0.4))*r); size = 0.2+s.y*0.09; ang = sin(tt*2.0)*0.5; a = 0.85;`),
  runes: P(28, 'rune', `float i = floor(s.x*28.0); float an = i/28.0*6.2832 + t*0.3; float r = uRadius*1.05;
    p = vec3(cos(an)*r, uTop*0.42 + sin(an*3.0+t)*0.25, sin(an)*r); size = 0.24; a = 0.55+0.45*sin(t*2.5 + i);`, { even: true }),

  snow: P(1300, 'flake', `float k = fract(s.y + t*(0.04+s.w*0.03)); p = vec3((s.x-0.5)*16.0 + sin(t*0.8+s.w*30.0)*0.3, (1.0-k)*(uTop+3.0), (s.z-0.5)*16.0);
    size = 0.035+s.w*s.w*0.11; ang = t*(s.w-0.5)*1.5; a = 0.95;`),
  blizzard: P(2600, 'dash', `float k = fract(s.y + t*(0.35+s.w*0.3)); p = vec3((k-0.5)*20.0, mod(s.x*(uTop+3.0) - k*2.5, uTop+3.0) + sin(t*3.0+s.w*20.0)*0.2, (s.z-0.5)*14.0);
    size = 0.09+s.w*0.08; ang = -0.18; sq = vec2(2.2, 0.55); a = 0.75*sin(k*3.14159);`),
  rain: P(1800, 'drop', `float k = fract(s.y + t*(0.8+s.w*0.3)); p = vec3((s.x-0.5)*16.0 + k*0.8, (1.0-k)*(uTop+3.5), (s.z-0.5)*16.0);
    size = 0.09; sq = vec2(0.22, 2.4); ang = 0.1; a = 0.6;`, { normal: true }),
  windLines: P(70, 'dash', `float k = fract(s.y + t*(0.12+s.w*0.14)); p = vec3((k-0.5)*18.0, 0.4+s.x*(uTop+1.0) + sin(k*9.0+s.w*20.0)*0.45, (s.z-0.5)*uRadius*3.0);
    size = 0.8+s.w*0.7; sq = vec2(1.6, 0.45); ang = cos(k*9.0+s.w*20.0)*0.28; a = sin(k*3.14159)*0.65;`),

  drips: P(700, 'drop', `float g = floor(s.x*90.0); float k = fract(t*0.45 + fract(g*0.618)); vec3 o = anchor; float fall = k*k*(o.y+0.2)*2.2;
    if (s.y < 0.3) { p = vec3(o.x, o.y - fall, o.z); size = 0.09; sq = vec2(0.5,1.5); a = step(fall, o.y); }
    else { float hit = sqrt((o.y)/((o.y+0.2)*2.2)); float e = clamp((k-hit)/0.22, 0.0, 1.0); float an = s.z*6.2832;
      p = vec3(o.x + cos(an)*e*0.45, 0.05 + sin(e*3.14159)*0.3*s.w, o.z + sin(an)*e*0.45); size = 0.04; a = step(hit,k)*(1.0-e); }`, { perAnchor: 90 }),
  bubbles: P(220, 'bubble', `float k = fract(s.y + t*(0.04+s.w*0.05)); float r = s.z*uRadius*1.3; float an = s.x*6.2832;
    p = vec3(cos(an)*r + sin(t*1.4+s.w*30.0)*0.3, k*(uTop+2.0), sin(an)*r); size = (0.06+s.w*s.w*0.22)*(0.6+k*0.6); sq = vec2(1.0+0.08*sin(t*6.0+s.w*9.0), 1.0); a = smoothstep(1.0,0.92,k);`),
  fountain: P(2000, 'dot', `float k = fract(s.y + t*0.55); float jet = floor(s.x*6.0); float an = jet/6.0*6.2832 + (s.z-0.5)*0.22; float v = 1.7 + (s.w-0.5)*0.25;
    p = vec3(cos(an)*(1.3+v*k*1.1), 4.0*v*k*(1.0-k)*1.4 + 0.05, sin(an)*(1.3+v*k*1.1)); size = 0.035+s.w*0.03; a = 0.85;`),
  stream: P(2400, 'glow', `float k = fract(s.x + t*0.07); float an = k*6.2832; float lane = (s.y-0.5); float r = 2.3 + sin(an*3.0)*0.45 + lane*0.55;
    p = vec3(cos(an)*r, 0.22 + sin(an*5.0 - t*3.0)*0.09 + s.z*0.12, sin(an)*r); size = 0.1+s.w*0.05; a = 0.5 + 0.5*pow(abs(sin(an*14.0 - t*5.0 + s.y*6.0)), 4.0);
    c = mix(uColor, vec3(1.0), pow(s.w, 8.0));`),
  dew: P(260, 'bubble', `p = anchor + vec3((s.x-0.5)*0.35, -0.12 - s.y*0.1, (s.z-0.5)*0.35); float tw = pow(max(0.0, sin(t*1.5 + s.w*60.0)), 24.0);
    size = 0.06 + tw*0.22; a = 0.75 + tw; c = mix(uColor, vec3(1.0), tw);`),

  buds: P(320, 'shard', `p = anchor; float k = fract(t*0.35 + s.w*7.0); float pop = sin(clamp(k*3.0,0.0,1.0)*3.14159); size = 0.04 + pop*0.22; ang = k*4.0; a = pop;`),
  sap: P(1400, 'glow', `float k = fract(s.y*0.3 + t*0.22); float d = abs(at - k*1.15); p = anchor + vec3((s.x-0.5)*0.05, 0.0, (s.z-0.5)*0.05);
    float near_ = 1.0 - smoothstep(0.0, 0.14, d); size = 0.42*near_*(1.0 - at*0.5); a = near_;`, { path: true }),

  meteors: P(46, 'streak', `float k = fract(u*(0.22+s.w*0.18) + s.y); float fly = clamp(k*2.2, 0.0, 1.0);
    p = vec3((s.x-0.35)*26.0 - fly*7.0, uTop+6.0 + s.z*3.0 - fly*7.5, -7.0 - fract(s.w*7.0)*6.0); size = 1.0+s.w*0.8; ang = -0.82; sq = vec2(0.16, 1.5); a = sin(fly*3.14159);`),
  galaxy: P(3200, 'dot', `float arm = floor(s.x*3.0); float r = pow(s.y, 0.6)*7.5; float an = arm*2.094 + r*0.75 - t*0.12 + (s.z-0.5)*0.9*(1.0-s.y*0.5);
    vec3 o = vec3(cos(an)*r, (s.w-0.5)*0.35*(1.0-s.y), sin(an)*r); p = vec3(o.x, uTop+3.2 + o.z*0.38 + o.y, -9.0 + o.z*0.9);
    size = 0.045+s.w*0.06*(1.0-s.y); a = 0.95 - s.y*0.5; c = mix(vec3(1.0,0.92,0.8), uColor, smoothstep(0.0,0.45,s.y));`),
  nebula: P(150, 'puff', `p = vec3((s.x-0.5)*22.0 + sin(t*0.05+s.w*9.0), uTop*0.6 + (s.y-0.3)*7.0 + sin(s.x*9.0)*1.4, -11.0 - s.z*4.0); size = 1.6+s.w*2.2; ang = t*0.03*(s.w-0.5)*4.0;
    a = 0.17; c = mix(uColor, uColor.zxy, smoothstep(0.35,0.7,s.x));`),
  blackhole: P(2600, 'dash', `float k = fract(s.y - t*(0.05+0.03*s.w)); float r = 0.75 + pow(k,1.6)*3.6; float an = s.x*6.2832 + t*3.2/(r*r*0.6+0.5);
    vec3 o = vec3(cos(an)*r, (s.z-0.5)*0.08, sin(an)*r); p = vec3(o.x, uTop+2.3 + o.z*0.28 + o.x*0.12, -5.0 + o.z*0.7);
    size = 0.1; sq = vec2(2.0, 0.45); ang = an + 1.5708; a = smoothstep(0.0,0.1,k)*smoothstep(1.0,0.6,k); c = mix(vec3(1.0,0.95,0.85), uColor, smoothstep(0.0,0.4,k)); if (length(vec2(o.x,o.z)) < 0.74) a = 0.0;`),
  fireworks: P(1500, 'star4', `float b = floor(s.x*5.0); float cyc = u*0.45 + b*0.2; float k = fract(cyc); float n = floor(cyc) + b*7.3;
    vec3 o = vec3((fract(sin(n*12.9)*437.0)-0.5)*14.0, uTop+1.0+fract(sin(n*78.2)*437.0)*3.5, -6.0);
    float th = s.y*6.2832, ph = acos(2.0*s.z-1.0); vec3 d = vec3(sin(ph)*cos(th), cos(ph), sin(ph)*sin(th));
    float e = clamp((k-0.18)/0.82, 0.0, 1.0); float spread = (1.0 - pow(1.0-e, 3.0))*2.6*(0.85+s.w*0.3);
    if (k < 0.18) { p = vec3(o.x, o.y*(k/0.18) - s.w*0.6, o.z); size = 0.09*step(s.w,0.04); a = 1.0; }
    else { p = o + d*spread - vec3(0.0, e*e*1.3, 0.0); size = 0.16*(1.0-e*0.6); a = (1.0-e)*(0.7+0.3*sin(t*30.0+s.w*90.0)); }
    c = 0.55 + 0.45*cos(6.2832*(fract(n*0.37) + vec3(0.0,0.33,0.67)));`),

  glowGrass: P(1800, 'blade', `float r = 0.9 + sqrt(s.y)*4.6; float an = s.x*6.2832; float h = 0.14+s.w*0.22; float wave = sin(t*1.8 - r*1.6 + an*2.0);
    p = vec3(cos(an)*r, h*0.5, sin(an)*r); size = h*0.6; sq = vec2(0.45, 1.0); ang = wave*0.22; a = 0.9; c = uColor*(0.35 + 0.65*max(0.0, sin(r*2.0 - t*2.2)));`),
  lanterns: P(46, 'dot', `float k = fract(s.y + t*0.022); float an = s.x*6.2832; float r = 2.0+s.z*7.0; p = vec3(cos(an)*r + sin(t*0.4+s.w*9.0)*0.5, k*(uTop+6.0), sin(an)*r - 2.0);
    size = 0.2+s.w*0.1; sq = vec2(0.8, 1.15); a = smoothstep(0.0,0.05,k)*smoothstep(1.0,0.85,k); float fl = 0.85+0.15*sin(t*7.0+s.w*50.0); vec2 g0 = q0 - vec2(0.0,-0.45); c = mix(uColor*0.55, vec3(1.0,0.82,0.45), exp(-dot(g0,g0)*2.2)*fl) * (1.0 - 0.22*smoothstep(0.75,1.0,abs(sin(q0.x*11.0)))) * 1.35;`, { boxy: true }),

  flowerBurst: P(520, 'star5', `float k = clamp(u*0.55, 0.0, 1.0); float th = s.x*6.2832, ph = acos(2.0*s.y-1.0); vec3 d = vec3(sin(ph)*cos(th), cos(ph), sin(ph)*sin(th));
    p = uHit + d*(1.0-pow(1.0-k,3.0))*(0.6+s.z*1.6) - vec3(0.0, k*k*0.9, 0.0); size = (0.06+s.w*0.09)*(1.0-k*0.5); ang = u*4.0*(s.w-0.5); a = (1.0-k)*step(0.001,u); c = mix(uColor, vec3(1.0), s.w*0.6);`),
  dragTrail: P(320, 'glow', `float i = floor(s.x*64.0); vec3 o = uTrail[int(i)]; float age = i/64.0;
    p = o + (s.yzw-0.5)*(0.06+age*0.5); p.y += age*0.25; size = 0.15*(1.0-age)*(0.5+s.w); a = (1.0-age)*uTrailOn*0.55; c = mix(vec3(1.0), uColor, smoothstep(0.0,0.3,age));`, { even: true }),
  starTouch: P(90, 'star4', `float k = clamp(u*0.9 - s.w*0.15, 0.0, 1.0); float an = s.x*6.2832; float r = sqrt(s.y)*1.1*sqrt(k);
    vec3 right = vec3(viewMatrix[0][0], viewMatrix[1][0], viewMatrix[2][0]); vec3 up = vec3(viewMatrix[0][1], viewMatrix[1][1], viewMatrix[2][1]);
    p = uHit + right*cos(an)*r + up*sin(an)*r; size = (0.08+s.z*0.2)*sin(k*3.14159); ang = k*2.0; a = step(0.001,u)*(1.0-k*k)*0.7;`),
  hearts: P(36, 'heart', `float k = clamp(u*0.3 - s.w*0.25, 0.0, 1.0); p = uHit + vec3((s.x-0.5)*4.6 + sin(u*3.0+s.w*20.0)*0.18, k*(2.6+s.y*1.6) - 0.6, (s.z-0.5)*3.0 + 0.8);
    size = (0.25+s.y*0.17)*smoothstep(0.0,0.1,k); ang = sin(u*2.0+s.w*9.0)*0.3; a = step(0.001,k)*smoothstep(1.0,0.7,k); c = mix(uColor, vec3(1.0,0.45,0.6), s.z*0.6);`, { normal: true }),
};
