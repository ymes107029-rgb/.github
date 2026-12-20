shader_type canvas_item;
// 全畫面後製：色調、暗角、受傷紅邊、低血量脈動、色差、冰凍霜邊。
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float vignette = 0.35;
uniform float hurt = 0.0;
uniform float low_hp = 0.0;
uniform float aberration = 0.0;
uniform float frost = 0.0;
uniform float saturation = 1.0;
uniform float contrast = 1.06;
uniform float flash = 0.0;
uniform float rage = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	vec3 col;
	if (aberration > 0.001) {
		vec2 off = d * aberration * 0.02;
		col.r = texture(screen_tex, uv + off).r;
		col.g = texture(screen_tex, uv).g;
		col.b = texture(screen_tex, uv - off).b;
	} else {
		col = texture(screen_tex, uv).rgb;
	}
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	col *= tint.rgb;
	float r = length(d * vec2(1.6, 1.0));
	float v = smoothstep(0.45, 1.15, r);
	col *= 1.0 - v * vignette;
	float pulse = 0.5 + 0.5 * sin(TIME * 6.0);
	float edge = smoothstep(0.35, 1.0, r);
	col = mix(col, vec3(0.85, 0.05, 0.08), edge * (hurt * 0.6 + low_hp * pulse * 0.35));
	col = mix(col, vec3(0.75, 0.92, 1.0), edge * frost * 0.7);
	col = mix(col, vec3(1.0, 0.22, 0.08), edge * rage * 0.45);
	col = mix(col, col * vec3(1.08, 0.97, 0.95), rage * 0.4);
	col = mix(col, flash_color.rgb, flash);
	COLOR = vec4(col, 1.0);
}
