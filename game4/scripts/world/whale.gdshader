shader_type spatial;
render_mode cull_disabled;
// 天鯨：沿身體軸向擺動；頂點色 alpha < 1 的地方發光（身上的星點）。

uniform float body_len = 130.0;
uniform float amp = 5.0;
uniform float swim_speed = 1.1;
uniform vec3 glow_col : source_color = vec3(0.6, 0.95, 1.0);
uniform float glow_power = 2.5;

varying float v_glow;

void vertex() {
	float t = clamp((VERTEX.z + body_len * 0.35) / body_len, 0.0, 1.0);
	float w = TIME * swim_speed;
	VERTEX.y += sin(w - t * 3.2) * amp * t * t;
	VERTEX.y += sin(w * 0.5) * 1.5;
	v_glow = 1.0 - COLOR.a;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.7;
	EMISSION = glow_col * v_glow * glow_power * (0.75 + 0.25 * sin(TIME * 2.0 + UV.x));
}
