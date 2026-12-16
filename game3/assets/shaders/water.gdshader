shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
// 河水：流動的月光波紋
uniform vec4 deep : source_color = vec4(0.05, 0.11, 0.24, 0.8);
uniform vec4 shine : source_color = vec4(0.65, 0.78, 1.0, 1.0);
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float w = sin(wpos.x * 1.7 + TIME * 1.4) * 0.5 + sin(wpos.z * 2.3 - TIME * 1.1) * 0.5
		+ sin((wpos.x + wpos.z) * 3.7 + TIME * 2.2) * 0.35 + sin((wpos.x - wpos.z) * 5.1 - TIME * 2.7) * 0.2;
	float g = pow(clamp(w * 0.6 + 0.4, 0.0, 1.0), 8.0);
	vec3 n = normalize(vec3(cos(wpos.x * 1.7 + TIME * 1.4) * 0.15, 1.0, cos(wpos.z * 2.3 - TIME * 1.1) * 0.15));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = deep.rgb + shine.rgb * g * 0.25;
	EMISSION = shine.rgb * g * 0.35 + vec3(0.01, 0.03, 0.06);
	ALPHA = deep.a;
	ROUGHNESS = 0.08;
	METALLIC = 0.2;
	SPECULAR = 0.9;
}
