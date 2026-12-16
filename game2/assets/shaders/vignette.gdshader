shader_type canvas_item;
// 暗角＋受傷紅光＋低電量藍光脈動
uniform float dark = 0.6;
uniform float hurt = 0.0;
uniform float lowbat = 0.0;
uniform float aspect = 1.78;

void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= aspect / 1.2;
	float d = length(uv);
	float v = smoothstep(0.32, 0.92, d);
	vec3 col = vec3(0.0, 0.01, 0.02);
	col = mix(col, vec3(0.75, 0.04, 0.06), clamp(hurt, 0.0, 1.0));
	col = mix(col, vec3(0.0, 0.3, 0.45), clamp(lowbat * (1.0 - hurt), 0.0, 1.0));
	float a = v * dark + v * hurt * 0.9 + v * lowbat * 0.35;
	COLOR = vec4(col, clamp(a, 0.0, 0.95));
}
