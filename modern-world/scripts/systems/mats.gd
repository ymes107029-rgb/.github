class_name Mats
extends RefCounted
## 材質工廠：以雜訊程式化生成貼圖與材質，共用快取。

static var _cache: Dictionary = {}
static var _tex_cache: Dictionary = {}

static func m(name: String) -> StandardMaterial3D:
	if _cache.has(name):
		return _cache[name]
	var mat := _create(name)
	_cache[name] = mat
	return mat

# ---------------- 貼圖生成 ----------------
static func _noise(seed_v: int, freq: float, kind := FastNoiseLite.TYPE_SIMPLEX_SMOOTH, octaves := 4) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.noise_type = kind
	n.frequency = freq
	n.fractal_octaves = octaves
	return n

## 以雜訊 + 漸層產生可無縫拼接的貼圖。
static func _mottle(key: String, size: int, seed_v: int, freq1: float, freq2: float, mix: float, grad: Gradient, kind := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var a := _noise(seed_v, freq1, kind).get_seamless_image(size, size, false, false, 0.1, true)
	var b := _noise(seed_v + 7, freq2, kind).get_seamless_image(size, size, false, false, 0.1, true)
	var out := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var t := lerpf(a.get_pixel(x, y).r, b.get_pixel(x, y).r, mix)
			out.set_pixel(x, y, grad.sample(t))
	out.generate_mipmaps()
	var tex := ImageTexture.create_from_image(out)
	_tex_cache[key] = tex
	return tex

static func _grad(cols: Array) -> Gradient:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cs := PackedColorArray()
	var n := cols.size()
	for i in n:
		offs.append(float(i) / (n - 1))
		cs.append(cols[i])
	g.offsets = offs
	g.colors = cs
	return g

static func tex_wood(light: bool) -> ImageTexture:
	var key := "wood_l" if light else "wood_d"
	if _tex_cache.has(key):
		return _tex_cache[key]
	var size := 256
	var warp := _noise(11 if light else 12, 0.012, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3).get_seamless_image(size, size, false, false, 0.1, true)
	var fine := _noise(13, 0.18, FastNoiseLite.TYPE_PERLIN, 2).get_seamless_image(size, size, false, false, 0.1, true)
	var g: Gradient
	if light:
		g = _grad([Color("#d9b27a"), Color("#c99a5c"), Color("#b4813f")])
	else:
		g = _grad([Color("#6a432a"), Color("#4f2f1b"), Color("#3a2112")])
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var w := warp.get_pixel(x, y).r
			var f := fine.get_pixel(x, y).r
			var rings := 0.5 + 0.5 * sin((float(x) / size * 14.0 + w * 3.2) * TAU)
			var t := clampf(rings * 0.55 + f * 0.35 + w * 0.1, 0.0, 1.0)
			img.set_pixel(x, y, g.sample(t))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func tex_bark(grey: bool) -> ImageTexture:
	var key := "bark_g" if grey else "bark_b"
	if _tex_cache.has(key):
		return _tex_cache[key]
	var size := 256
	var n := _noise(21, 1.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var g: Gradient
	if grey:
		g = _grad([Color("#5e564d"), Color("#847a6c"), Color("#a89d8c")])
	else:
		g = _grad([Color("#6d4a30"), Color("#9a7250"), Color("#c29a70")])
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var a := TAU * float(x) / size
			var cx := cos(a) * 1.6
			var cz := sin(a) * 1.6
			var v := n.get_noise_3d(cx * 2.0, y * 0.012, cz * 2.0)
			var v2 := n.get_noise_3d(cx * 6.0 + 9.0, y * 0.05, cz * 6.0)
			var ridge := 1.0 - absf(v)
			var t := clampf(0.5 + v * 0.5 + v2 * 0.18 + (ridge - 0.5) * 0.4, 0.0, 1.0)
			img.set_pixel(x, y, g.sample(t))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func tex_fabric() -> ImageTexture:
	if _tex_cache.has("fabric"):
		return _tex_cache["fabric"]
	var size := 128
	var n := _noise(31, 0.05).get_seamless_image(size, size, false, false, 0.1, true)
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var weave := 0.5 + 0.25 * sin(float(x) * TAU / 4.0) * sin(float(y) * TAU / 4.0)
			var t := clampf(0.82 + (weave - 0.5) * 0.3 + (n.get_pixel(x, y).r - 0.5) * 0.2, 0.0, 1.0)
			img.set_pixel(x, y, Color(t, t, t))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["fabric"] = tex
	return tex

static func tex_bricks() -> ImageTexture:
	if _tex_cache.has("bricks"):
		return _tex_cache["bricks"]
	var size := 256
	var n := _noise(41, 0.09).get_seamless_image(size, size, false, false, 0.1, true)
	var rows := 8
	var cols := 4
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var bh := float(size) / rows
	var bw := float(size) / cols
	for y in size:
		for x in size:
			var row := int(y / bh)
			var xo := float(x) + (bw * 0.5 if row % 2 == 1 else 0.0)
			var fx := fmod(xo, bw)
			var fy := fmod(float(y), bh)
			var mortar := fx < 3.0 or fy < 3.0
			var v := n.get_pixel(x, y).r
			var col: Color
			if mortar:
				col = Color("#b9b2a6").darkened(0.15 * v)
			else:
				var id := hash(Vector2i(int(xo / bw), row)) % 100 / 100.0
				col = Color("#9c4a36").lerp(Color("#c06a4a"), id).darkened((1.0 - v) * 0.25)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["bricks"] = tex
	return tex

static func tex_tiles() -> ImageTexture:
	if _tex_cache.has("roof_tiles"):
		return _tex_cache["roof_tiles"]
	var size := 256
	var n := _noise(51, 0.08).get_seamless_image(size, size, false, false, 0.1, true)
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rh := size / 8.0
	var cw := size / 8.0
	for y in size:
		for x in size:
			var row := int(y / rh)
			var xo := float(x) + (cw * 0.5 if row % 2 == 1 else 0.0)
			var fx := fmod(xo, cw) / cw
			var fy := fmod(float(y), rh) / rh
			var shade := 0.75 + 0.25 * fy - 0.3 * pow(1.0 - fx * 2.0 if fx < 0.5 else fx * 2.0 - 1.0, 6.0)
			var v := n.get_pixel(x, y).r
			var col := Color("#8a4a35").lerp(Color("#a8604a"), v).darkened(1.0 - clampf(shade, 0.3, 1.0))
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["roof_tiles"] = tex
	return tex

static func tex_asphalt() -> ImageTexture:
	if _tex_cache.has("asphalt"):
		return _tex_cache["asphalt"]
	var size := 256
	var fine := _noise(61, 0.7, FastNoiseLite.TYPE_CELLULAR, 1).get_seamless_image(size, size, false, false, 0.1, true)
	var coarse := _noise(62, 0.03).get_seamless_image(size, size, false, false, 0.1, true)
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var t := fine.get_pixel(x, y).r * 0.55 + coarse.get_pixel(x, y).r * 0.45
			var v := 0.17 + t * 0.14
			img.set_pixel(x, y, Color(v, v, v * 1.03))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["asphalt"] = tex
	return tex


## 大樓玻璃帷幕貼圖：4x4 窗格，部分亮燈（發光貼圖）
static func tex_tower(emissive: bool) -> ImageTexture:
	var key := "tower_e" if emissive else "tower_a"
	if _tex_cache.has(key):
		return _tex_cache[key]
	var size := 256
	var cell := size / 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lit := []
	for i in 16:
		lit.append(rng.randf() < 0.42)
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var cx := x % cell
			var cy := y % cell
			var idx := (y / cell) * 4 + (x / cell)
			var in_win := cx > 6 and cx < cell - 6 and cy > 8 and cy < cell - 8
			var col: Color
			if emissive:
				col = Color(1.0, 0.86, 0.55) if (in_win and lit[idx]) else Color.BLACK
			else:
				if in_win:
					var g := 0.45 + 0.2 * float(cy) / cell
					col = Color(g * 0.8, g * 0.95, g * 1.1)
				else:
					col = Color(0.72, 0.74, 0.76)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

# ---------------- 材質 ----------------
static func _std(col: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = col
	s.roughness = rough
	s.metallic = metal
	return s

static func _create(name: String) -> StandardMaterial3D:
	var s: StandardMaterial3D
	match name:
		"wood_light":
			s = _std(Color.WHITE, 0.62)
			s.albedo_texture = tex_wood(true)
			s.vertex_color_use_as_albedo = true
			s.uv1_scale = Vector3(1, 1, 1)
		"wood_dark":
			s = _std(Color.WHITE, 0.55)
			s.albedo_texture = tex_wood(false)
			s.vertex_color_use_as_albedo = true
		"bark":
			s = _std(Color.WHITE, 0.95)
			s.albedo_texture = tex_bark(false)
			s.vertex_color_use_as_albedo = true
			s.uv1_scale = Vector3(1, 2, 1)
		"bark_grey":
			s = _std(Color.WHITE, 0.95)
			s.albedo_texture = tex_bark(true)
			s.vertex_color_use_as_albedo = true
			s.uv1_scale = Vector3(1, 2, 1)
		"foliage":
			s = _std(Color.WHITE, 0.78)
			s.vertex_color_use_as_albedo = true
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			s.albedo_texture = _mottle("foliage_t", 128, 71, 0.06, 0.2, 0.5, _grad([Color(0.72, 0.72, 0.72), Color(0.9, 0.9, 0.9), Color(1, 1, 1)]))
			s.uv1_scale = Vector3(2, 2, 1)
		"petal":
			s = _std(Color.WHITE, 0.55)
			s.vertex_color_use_as_albedo = true
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			s.rim_enabled = true
			s.rim = 0.25
			s.rim_tint = 0.5
		"plant":
			s = _std(Color.WHITE, 0.7)
			s.vertex_color_use_as_albedo = true
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
		"rock":
			s = _std(Color.WHITE, 0.92)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = _mottle("rock_t", 256, 81, 0.04, 0.35, 0.45, _grad([Color(0.5, 0.5, 0.5), Color(0.72, 0.72, 0.72), Color(0.92, 0.92, 0.92)]), FastNoiseLite.TYPE_PERLIN)
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(0.6, 0.6, 0.6)
		"stone":
			s = _std(Color.WHITE, 0.85)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = _mottle("stone_t", 256, 82, 0.03, 0.25, 0.4, _grad([Color(0.58, 0.57, 0.55), Color(0.76, 0.74, 0.72), Color(0.88, 0.87, 0.85)]), FastNoiseLite.TYPE_CELLULAR)
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(0.4, 0.4, 0.4)
		"concrete":
			s = _std(Color.WHITE, 0.95)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = _mottle("concrete_t", 256, 91, 0.02, 0.4, 0.35, _grad([Color(0.62, 0.62, 0.6), Color(0.74, 0.74, 0.72), Color(0.84, 0.84, 0.82)]))
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(0.3, 0.3, 0.3)
		"asphalt":
			s = _std(Color.WHITE, 0.9)
			s.albedo_texture = tex_asphalt()
			s.vertex_color_use_as_albedo = true
			s.uv1_scale = Vector3(1, 1, 1)
		"road_paint":
			s = _std(Color(0.93, 0.92, 0.85), 0.75)
		"dirt":
			s = _std(Color.WHITE, 1.0)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = _mottle("dirt_t", 256, 101, 0.04, 0.3, 0.5, _grad([Color(0.5, 0.38, 0.27), Color(0.62, 0.48, 0.34), Color(0.72, 0.58, 0.42)]))
		"sand":
			s = _std(Color.WHITE, 1.0)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = _mottle("sand_t", 256, 102, 0.05, 0.5, 0.4, _grad([Color(0.82, 0.74, 0.55), Color(0.9, 0.82, 0.63), Color(0.95, 0.88, 0.7)]))
		"snow":
			s = _std(Color(0.95, 0.97, 1.0), 0.7)
		"terrain":
			s = _std(Color.WHITE, 1.0)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = _mottle("terrain_t", 256, 111, 0.025, 0.28, 0.5, _grad([Color(0.78, 0.78, 0.78), Color(0.92, 0.92, 0.92), Color(1.0, 1.0, 1.0)]))
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(0.18, 0.18, 0.18)
		"plaster":
			s = _std(Color.WHITE, 0.95)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = _mottle("plaster_t", 256, 121, 0.02, 0.45, 0.3, _grad([Color(0.86, 0.86, 0.86), Color(0.95, 0.95, 0.95), Color(1, 1, 1)]))
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(0.35, 0.35, 0.35)
		"brick":
			s = _std(Color.WHITE, 0.9)
			s.albedo_texture = tex_bricks()
			s.vertex_color_use_as_albedo = true
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(0.45, 0.45, 0.45)
		"roof_tile":
			s = _std(Color.WHITE, 0.85)
			s.albedo_texture = tex_tiles()
			s.vertex_color_use_as_albedo = true
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(0.5, 0.5, 0.5)
		"roof_flat":
			s = _std(Color(0.34, 0.35, 0.37), 0.9)
			s.vertex_color_use_as_albedo = true
		"metal":
			s = _std(Color.WHITE, 0.35, 0.9)
			s.vertex_color_use_as_albedo = true
		"metal_dull":
			s = _std(Color.WHITE, 0.55, 0.75)
			s.vertex_color_use_as_albedo = true
		"rust":
			s = _std(Color.WHITE, 0.85, 0.5)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = _mottle("rust_t", 256, 131, 0.03, 0.3, 0.5, _grad([Color(0.45, 0.22, 0.12), Color(0.62, 0.33, 0.18), Color(0.4, 0.38, 0.36)]))
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(0.4, 0.4, 0.4)
		"glass":
			s = _std(Color(0.7, 0.85, 0.95, 0.28), 0.04, 0.0)
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
			s.metallic_specular = 1.0
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
		"glass_dark":
			s = _std(Color(0.08, 0.12, 0.16, 0.7), 0.05, 0.2)
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
		"plastic":
			s = _std(Color.WHITE, 0.4)
			s.vertex_color_use_as_albedo = true
		"paint":
			s = _std(Color.WHITE, 0.28, 0.35)
			s.vertex_color_use_as_albedo = true
			s.clearcoat_enabled = true
			s.clearcoat = 0.6
			s.clearcoat_roughness = 0.12
		"rubber":
			s = _std(Color(0.06, 0.06, 0.065), 0.92)
		"fabric":
			s = _std(Color.WHITE, 0.97)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = tex_fabric()
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(2, 2, 2)
		"fur":
			s = _std(Color.WHITE, 0.95)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = _mottle("fur_t", 128, 141, 0.08, 0.5, 0.5, _grad([Color(0.8, 0.8, 0.8), Color(0.94, 0.94, 0.94), Color(1, 1, 1)]))
			s.uv1_triplanar = true
			s.uv1_scale = Vector3(1.2, 1.2, 1.2)
		"feather":
			s = _std(Color.WHITE, 0.8)
			s.vertex_color_use_as_albedo = true
		"skin":
			s = _std(Color.WHITE, 0.7)
			s.vertex_color_use_as_albedo = true
		"eye":
			s = _std(Color(0.02, 0.02, 0.03), 0.1)
			s.metallic_specular = 1.0
		"lamp":
			s = _std(Color(1.0, 0.92, 0.7), 0.4)
			s.emission_enabled = true
			s.emission = Color(1.0, 0.85, 0.55)
			s.emission_energy_multiplier = 1.6
		"headlight":
			s = _std(Color(1, 1, 0.9), 0.2)
			s.emission_enabled = true
			s.emission = Color(1, 0.95, 0.8)
			s.emission_energy_multiplier = 1.2
		"taillight":
			s = _std(Color(0.8, 0.05, 0.05), 0.2)
			s.emission_enabled = true
			s.emission = Color(1, 0.1, 0.05)
			s.emission_energy_multiplier = 0.9
		"window_lit":
			s = _std(Color(1.0, 0.9, 0.6), 0.3)
			s.emission_enabled = true
			s.emission = Color(1.0, 0.82, 0.5)
			s.emission_energy_multiplier = 0.0
		"sign":
			s = _std(Color.WHITE, 0.5)
			s.vertex_color_use_as_albedo = true
		"water_plant":
			s = _std(Color.WHITE, 0.4)
			s.vertex_color_use_as_albedo = true
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
		"mushroom_cap":
			s = _std(Color.WHITE, 0.55)
			s.vertex_color_use_as_albedo = true
		"tower":
			s = _std(Color.WHITE, 0.25, 0.4)
			s.vertex_color_use_as_albedo = true
			s.albedo_texture = tex_tower(false)
			s.emission_enabled = true
			s.emission_texture = tex_tower(true)
			s.emission_energy_multiplier = 0.0
		"ui_icon":
			s = _std(Color.WHITE, 0.6)
			s.vertex_color_use_as_albedo = true
		_:
			s = _std(Color.WHITE, 0.8)
			s.vertex_color_use_as_albedo = true
	return s

# ---------------- 水面 ----------------
static var _water: ShaderMaterial
static func water() -> ShaderMaterial:
	if _water == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
uniform vec3 deep_color : source_color = vec3(0.04, 0.22, 0.35);
uniform vec3 shallow_color : source_color = vec3(0.18, 0.55, 0.6);
uniform float wave_speed = 0.6;
uniform float alpha_base = 0.82;
uniform float tint_amt = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 wpos;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), u.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), u.x), u.y);
}
float height(vec2 p, float t){
	return vnoise(p * 0.35 + vec2(t * 0.6, t * 0.3)) * 0.6 + vnoise(p * 1.1 - vec2(t * 0.9, -t * 0.5)) * 0.3 + vnoise(p * 3.0 + vec2(t * 1.4, t)) * 0.1;
}
void vertex(){
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	VERTEX.y += (height(wpos.xz, t) - 0.5) * 0.35;
}
void fragment(){
	float t = TIME * wave_speed;
	vec2 p = wpos.xz;
	float e = 0.15;
	float h0 = height(p, t);
	float hx = height(p + vec2(e, 0.0), t);
	float hz = height(p + vec2(0.0, e), t);
	vec3 n = normalize(vec3((h0 - hx) * 1.4, e, (h0 - hz) * 1.4));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec3 col = mix(deep_color, shallow_color, h0 * 0.7 + fres * 0.3);
	float foam = smoothstep(0.78, 0.95, vnoise(p * 2.0 + t * 2.0) * h0 * 1.8);
	col = mix(col, vec3(0.9, 0.95, 1.0), foam * 0.35);
	ALBEDO = col;
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	ALPHA = clamp(alpha_base + fres * 0.15, 0.0, 1.0);
}
"""
		_water = ShaderMaterial.new()
		_water.shader = sh
	return _water
