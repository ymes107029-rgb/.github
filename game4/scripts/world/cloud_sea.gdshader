shader_type spatial;
render_mode cull_disabled, specular_disabled;
// 雲海：世界座標的流動雜訊；從下方看是陰沉的雲底；雲渦打開時中央挖空。

uniform vec3 top_col : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shade_col : source_color = vec3(0.7, 0.78, 0.94);
uniform vec3 storm_col : source_color = vec3(0.35, 0.36, 0.45);
uniform vec3 under_col : source_color = vec3(0.32, 0.38, 0.52);
uniform float storm = 0.0;
uniform vec2 vortex_pos = vec2(0.0);
uniform float vortex_r = 55.0;
uniform float vortex_open = 0.0;

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * 0.0035 + vec2(TIME * 0.006, TIME * 0.002);
	vec2 dv = wpos.xz - vortex_pos;
	float d = length(dv);
	if (vortex_open > 0.0) {
		float sw = vortex_open * 6.0 * exp(-d / (vortex_r * 2.0));
		float ang = atan(dv.y, dv.x) + sw + TIME * 0.5 * vortex_open;
		p = vec2(cos(ang), sin(ang)) * d * 0.0035 + vec2(TIME * 0.006, 0.0);
	}
	float n = fbm(p);
	float n2 = fbm(p * 3.7 + vec2(5.2, -TIME * 0.01));
	float v = smoothstep(0.32, 0.78, n * 0.72 + n2 * 0.28);
	vec3 c = mix(shade_col, top_col, v);
	c = mix(c, storm_col * (0.8 + 0.4 * v), storm);
	if (vortex_open > 0.0) {
		float ring = smoothstep(vortex_r * 1.6, vortex_r * 0.4, d) * vortex_open;
		c = mix(c, vec3(0.35, 0.45, 0.75), ring * 0.7);
		if (d < vortex_r * 0.55 * vortex_open) {
			discard;
		}
	}
	if (FRONT_FACING) {
		ALBEDO = c;
		ROUGHNESS = 1.0;
		EMISSION = c * 0.25;
	} else {
		ALBEDO = under_col * (0.7 + 0.3 * v);
		EMISSION = under_col * 0.3;
	}
}
