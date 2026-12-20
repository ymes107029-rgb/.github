shader_type canvas_item;
// 精英怪／首領的發光描邊，帶呼吸閃爍。
uniform vec4 outline_color : source_color = vec4(1.0, 0.8, 0.2, 1.0);
uniform float pulse_speed = 6.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float a = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
	a += texture(TEXTURE, UV - vec2(px.x, 0.0)).a;
	a += texture(TEXTURE, UV + vec2(0.0, px.y)).a;
	a += texture(TEXTURE, UV - vec2(0.0, px.y)).a;
	if (c.a < 0.1 && a > 0.0) {
		float p = 0.7 + 0.3 * sin(TIME * pulse_speed);
		COLOR = vec4(outline_color.rgb * (1.0 + p * 0.6), outline_color.a * p);
	} else {
		COLOR = c * COLOR;
	}
}
