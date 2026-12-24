import * as THREE from 'three';

// 枝條尚未長到的部分丟棄；剛長出的部分較細
const GROW_VERTEX = `
  attribute vec3 aCenter; attribute float aT;
  uniform float uGrow; uniform float uTime; uniform float uWind;
  varying float vAge; varying float vY;
  vec3 sway(vec3 p) {
    float h = max(p.y - 0.8, 0.0);
    p.x += sin(uTime * 1.3 + p.y * 0.8 + p.z) * h * h * 0.0022 * (0.3 + uWind * 2.0);
    return p;
  }
  vec3 grown() {
    vAge = uGrow - aT;
    vec3 p = mix(aCenter, position, clamp(0.25 + vAge * 4.0, 0.0, 1.0));
    vY = p.y;
    return sway(p);
  }`;

export function woodMaterial(uniforms) {
  return new THREE.ShaderMaterial({
    uniforms,
    vertexShader: `${GROW_VERTEX}
      varying vec3 vN;
      void main() {
        vN = normalize(mat3(modelMatrix) * normal);
        gl_Position = projectionMatrix * modelViewMatrix * vec4(grown(), 1.0);
      }`,
    fragmentShader: `
      uniform float uWood; uniform vec3 uBark; uniform vec3 uRim;
      varying float vAge; varying float vY; varying vec3 vN;
      void main() {
        if (vAge < 0.0 || vY > uWood) discard;
        float light = 0.3 + 0.7 * max(dot(vN, normalize(vec3(0.5, 0.7, 0.6))), 0.0);
        vec3 c = uBark * light + uRim * pow(max(dot(vN, normalize(vec3(-0.7, 0.3, -0.4))), 0.0), 2.0) * 0.12;
        c += vec3(0.2, 1.0, 0.45) * smoothstep(0.45, 0.0, uWood - vY) * step(uWood, 8.0);
        gl_FragColor = vec4(c, 1.0);
      }`,
  });
}

export function wireMaterial(uniforms) {
  return new THREE.ShaderMaterial({
    uniforms,
    transparent: true,
    depthWrite: false,
    blending: THREE.AdditiveBlending,
    vertexShader: `${GROW_VERTEX}
      void main() { gl_Position = projectionMatrix * modelViewMatrix * vec4(grown(), 1.0); }`,
    fragmentShader: `
      uniform float uWood; uniform vec3 uWire;
      varying float vAge; varying float vY;
      void main() {
        if (vAge < 0.0 || vY < uWood) discard;
        float tip = smoothstep(0.07, 0.0, vAge);
        gl_FragColor = vec4(uWire + tip * vec3(0.5, 0.3, 0.4), 0.3 + tip * 0.45);
      }`,
  });
}

/** shape: 0 = 五瓣花、1 = 尖葉（楓）、2 = 長葉（竹、柳）、3 = 松針、4 = 扇葉（銀杏） */
export function blossomMaterial(uniforms) {
  return new THREE.ShaderMaterial({
    uniforms,
    vertexShader: `
      attribute float aBirth; attribute float aTone; attribute float aSize;
      uniform float uBloom; uniform float uTime; uniform float uWind; uniform float uScale; uniform float uPoint;
      uniform vec3 uColorA; uniform vec3 uColorB; uniform vec3 uColorC; uniform vec3 uRim;
      uniform float uTop; uniform float uRadius; uniform float uBeat;
      varying vec3 vColor; varying float vSpin;
      void main() {
        float open = clamp((uBloom - aBirth * 0.85) / 0.15, 0.0, 1.0);
        vec3 p = position;
        float h = max(p.y - 0.8, 0.0);
        p.x += sin(uTime * 1.3 + p.y * 0.8 + p.z) * h * h * 0.0022 * (0.3 + uWind * 2.0);
        p.y += sin(uTime * 2.2 + aTone * 40.0) * 0.012 * (0.3 + uWind);
        vec4 mv = modelViewMatrix * vec4(p, 1.0);
        gl_Position = projectionMatrix * mv;
        gl_PointSize = open * aSize * uPoint * (1.0 + uBeat * 0.14) * uScale / -mv.z;
        // 點大小最小為 1 像素，未綻放的花必須移到畫面外
        if (open <= 0.0) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
        vColor = aTone < 0.6 ? mix(uColorA, uColorB, aTone / 0.6) : mix(uColorB, uColorC, (aTone - 0.6) / 0.4);
        // 立體光影：以樹冠外形估算法線，受光面偏暖亮、背光面偏冷暗，加一圈逆光
        vec3 n = normalize((position - vec3(0.0, uTop * 0.68, 0.0)) / vec3(uRadius, uTop * 0.36, uRadius));
        n = normalize(n + 0.45 * vec3(sin(position.x * 2.6 + position.y), sin(position.y * 3.1 + position.z), sin(position.z * 2.6 + position.x)));
        vec3 nv = normalize((viewMatrix * vec4(n, 0.0)).xyz);
        float lit = smoothstep(-0.55, 0.85, dot(nv, normalize(vec3(-0.45, 0.8, 0.4))));
        vColor *= mix(vec3(0.46, 0.4, 0.62), vec3(1.04, 1.0, 0.98), lit);
        vColor += (uRim * 0.35 + 0.06) * pow(1.0 - abs(nv.z), 2.5) * max(n.y, 0.0);
        vColor *= 1.0 + uBeat * 0.28;
        vSpin = aTone * 31.0;
      }`,
    fragmentShader: `
      uniform int uShape; uniform float uGlow;
      varying vec3 vColor; varying float vSpin;
      void main() {
        vec2 p = gl_PointCoord * 2.0 - 1.0;
        float a = atan(p.y, p.x) + vSpin;
        float r = length(p);
        float edge = 0.62 + 0.38 * abs(cos(a * 2.5));
        if (uShape == 1) edge = 0.35 + 0.65 * pow(abs(cos(a * 2.5)), 2.0);
        if (uShape == 2) { vec2 q = mat2(cos(vSpin), -sin(vSpin), sin(vSpin), cos(vSpin)) * p; r = length(q * vec2(1.0, 3.6)); edge = 1.0; }
        if (uShape == 3) edge = 0.12 + 0.88 * step(0.82, abs(cos(a * 5.0)));
        if (uShape == 4) { float f = atan(p.x, -p.y + 0.0001); edge = (abs(atan(p.x, 0.75 - p.y)) < 1.0 && length(p - vec2(0.0, 0.75)) < 1.55) ? 2.0 : -1.0; }
        if (r > edge) discard;
        // 亮色花瓣額外加亮，讓花簇中心發光
        float core = smoothstep(0.7, 1.0, dot(vColor, vec3(0.333)));
        gl_FragColor = vec4(vColor * (uGlow + 0.25 * (1.0 - r) + core * 0.18), 1.0);
      }`,
  });
}

/** 飄落的花瓣，位置完全在著色器中計算。 */
export function petalMaterial(uniforms) {
  return new THREE.ShaderMaterial({
    uniforms,
    transparent: true,
    depthWrite: false,
    vertexShader: `
      attribute float aSeed;
      uniform float uFall; uniform float uTime; uniform float uDrift; uniform float uScale;
      varying float vSpin; varying float vAlpha; varying float vBright;
      void main() {
        vec3 p = position;
        float k = fract(aSeed + uTime * (0.055 + fract(aSeed * 7.0) * 0.05));
        float top = position.y;
        p.y = top * (1.0 - k);
        p.x += sin(uTime * 1.4 + aSeed * 50.0) * 0.3 + uDrift * k * 3.0;
        p.z += cos(uTime * 1.1 + aSeed * 80.0) * 0.3;
        vec4 mv = modelViewMatrix * vec4(p, 1.0);
        gl_Position = projectionMatrix * mv;
        vBright = step(0.82, fract(aSeed * 17.0));
        gl_PointSize = (0.055 + fract(aSeed * 13.0) * 0.045) * (1.0 - 0.45 * vBright) * uScale / -mv.z;
        vSpin = uTime * 2.0 + aSeed * 60.0;
        vAlpha = step(fract(aSeed * 3.0), uFall) * smoothstep(0.0, 0.08, k);
      }`,
    fragmentShader: `
      uniform vec3 uColorB; uniform vec3 uColorC; varying float vSpin; varying float vAlpha; varying float vBright;
      void main() {
        vec2 p = gl_PointCoord * 2.0 - 1.0;
        p = mat2(cos(vSpin), -sin(vSpin), sin(vSpin), cos(vSpin)) * p;
        if (length(p * vec2(1.0, 1.9)) > 1.0 || vAlpha <= 0.0) discard;
        // 一般花瓣偏暗，少數是會發光的亮點
        vec3 c = mix(mix(uColorB, uColorC, 0.6) * 0.66, mix(uColorC, vec3(1.0), 0.4) * 1.05, vBright);
        gl_FragColor = vec4(c, vAlpha * (0.8 + 0.2 * vBright));
      }`,
  });
}
