shader_type spatial;
// 牆面「透視洞」：擋在鏡頭與玩家之間的牆，在玩家周圍挖出一個圓洞。
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 player_pos = vec3(0.0, -1000.0, 0.0);
uniform float cut_radius = 0.22;
uniform bool cut_enabled = true;

void fragment() {
	if (cut_enabled) {
		vec4 pv = VIEW_MATRIX * vec4(player_pos + vec3(0.0, 0.9, 0.0), 1.0);
		vec4 pc = PROJECTION_MATRIX * pv;
		vec4 fc = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
		vec2 pn = pc.xy / pc.w;
		vec2 fn = fc.xy / fc.w;
		vec2 d = (fn - pn) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0) * 0.5;
		float frag_depth = -VERTEX.z;
		float player_depth = -pv.z;
		if (frag_depth < player_depth - 0.6) {
			float n = fract(sin(dot(floor(FRAGCOORD.xy * 0.5), vec2(12.9898, 78.233))) * 43758.5453);
			if (length(d) < cut_radius - 0.03 + n * 0.03) {
				discard;
			}
		}
	}
	ALBEDO = texture(albedo_tex, UV).rgb * tint.rgb;
	ROUGHNESS = 0.95;
}
