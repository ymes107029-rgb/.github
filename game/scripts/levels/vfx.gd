class_name Vfx
extends RefCounted
## 畫面特效：程式產生的粒子貼圖、全螢幕後製（暗角、受傷紅暈、閃白、紙紋）、
## 環境飄落物（竹葉、水霧、雪、書頁、金塵）、林間光束。

static var _cache := {}

# ---------- 程式產生的貼圖 ----------
## 中心實、邊緣柔的圓點，用於雪、霧、光塵。
static func soft_dot(r: int = 16) -> Texture2D:
	var key := "dot%d" % r
	if _cache.has(key):
		return _cache[key]
	var n := r * 2
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length() / r
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a * (3.0 - 2.0 * a)))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

## 細長的竹葉（尖頭尖尾）。
static func leaf() -> Texture2D:
	if _cache.has("leaf"):
		return _cache["leaf"]
	var w := 28
	var h := 8
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w
			var half := sin(u * PI) * pow(1.0 - u, 0.35) * (h * 0.5)
			var dy := absf(y + 0.5 - h * 0.5)
			var a := clampf(half - dy + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	var tex := ImageTexture.create_from_image(img)
	_cache["leaf"] = tex
	return tex

## 小紙片（不規則四邊形）。
static func scrap() -> Texture2D:
	if _cache.has("scrap"):
		return _cache["scrap"]
	var img := Image.create(14, 10, false, Image.FORMAT_RGBA8)
	var poly := PackedVector2Array([Vector2(1, 2), Vector2(12, 0), Vector2(13, 8), Vector2(2, 10)])
	for y in 10:
		for x in 14:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
				img.set_pixel(x, y, Color(1, 1, 1, 1))
	var tex := ImageTexture.create_from_image(img)
	_cache["scrap"] = tex
	return tex

static func fade_ramp(peak := 1.0) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, peak), Color(1, 1, 1, peak), Color(1, 1, 1, 0)])
	return g


# ---------- 全螢幕後製 ----------
const SCREEN_SHADER := """
shader_type canvas_item;
uniform float vignette = 0.32;
uniform float hurt = 0.0;
uniform float flash = 0.0;
uniform float danger = 0.0;
uniform vec4 flash_col : source_color = vec4(1.0);
uniform float time = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV - 0.5;
	float d = length(uv * vec2(1.3, 1.0));
	// 宣紙般的墨色暗角
	float v = smoothstep(0.38, 0.9, d) * vignette;
	// 受傷：四周滲出朱砂
	float wob = 0.04 * sin(atan(uv.y, uv.x) * 7.0 + time * 3.0);
	float h = smoothstep(0.40 + wob, 0.85, d) * hurt;
	// 生命垂危：隨心跳脈動的紅暈
	float beat = pow(abs(sin(time * 3.2)), 6.0);
	float dg = smoothstep(0.42, 0.85, d) * danger * (0.35 + 0.45 * beat);
	float red = clamp(h + dg, 0.0, 1.0);
	vec3 col = mix(vec3(0.07, 0.06, 0.08), vec3(0.62, 0.07, 0.05), clamp(red * 2.2, 0.0, 1.0));
	float a = max(v, red * 0.5);
	// 紙紋顆粒
	float grain = (hash(floor(FRAGCOORD.xy * 0.5) + floor(time * 12.0)) - 0.5) * 0.035;
	a = clamp(a + grain, 0.0, 1.0);
	col = mix(col, flash_col.rgb, flash);
	COLOR = vec4(col, max(a, flash * flash_col.a));
}
"""

class ScreenFx extends CanvasLayer:
	var rect: ColorRect
	var mat: ShaderMaterial
	var hurt := 0.0
	var flash := 0.0
	var danger := 0.0
	var t := 0.0
	var shafts: LightShafts

	func _init(theme_name := "") -> void:
		layer = 5
		if theme_name in ["bamboo", "stream", "desk"]:
			shafts = LightShafts.new()
			shafts.warm = theme_name == "desk"
			add_child(shafts)
		rect = ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = Vfx.SCREEN_SHADER
		mat = ShaderMaterial.new()
		mat.shader = sh
		rect.material = mat
		add_child(rect)

	func hit_flash(col := Color(1, 1, 1), strength := 0.55) -> void:
		mat.set_shader_parameter("flash_col", col)
		flash = maxf(flash, strength)

	func hurt_pulse() -> void:
		hurt = 1.0

	func _process(delta: float) -> void:
		t += delta
		hurt = move_toward(hurt, 0.0, delta * 1.6)
		flash = move_toward(flash, 0.0, delta * 4.0)
		mat.set_shader_parameter("hurt", hurt)
		mat.set_shader_parameter("flash", flash)
		mat.set_shader_parameter("danger", danger)
		mat.set_shader_parameter("time", t)


class LightShafts extends Control:
	## 從右上斜照下來、緩慢搖曳的柔和光束。
	var t := 0.0
	var warm := false
	var beams: Array = []

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 5:
			beams.append({"x": randf_range(0.05, 1.05), "w": randf_range(40, 120), "ph": randf() * TAU, "sp": randf_range(0.15, 0.35)})

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var s := size
		var base := Color(1.0, 0.93, 0.75) if warm else Color(1.0, 0.98, 0.9)
		for b in beams:
			var a := 0.045 + 0.03 * sin(t * float(b["sp"]) + float(b["ph"]))
			var x: float = float(b["x"]) * s.x + sin(t * 0.2 + float(b["ph"])) * 30.0
			var w: float = b["w"]
			var slant := s.y * 0.45
			var top_c := Color(base, a)
			var bot_c := Color(base, 0.0)
			draw_polygon(PackedVector2Array([Vector2(x, -10), Vector2(x + w, -10), Vector2(x + w - slant, s.y), Vector2(x - slant - w * 0.6, s.y)]),
				PackedColorArray([top_c, top_c, bot_c, bot_c]))


# ---------- 環境飄落物（跟著鏡頭走） ----------
class Ambient extends Node2D:
	func setup(theme_name: String) -> void:
		z_index = 12
		match theme_name:
			"bamboo":
				_add(_leaves(Color(0.32, 0.45, 0.3, 0.85), 26))
				_add(_motes(Color(1.0, 0.96, 0.75, 0.55), 30, -1))
			"stream":
				_add(_mist(Color(0.9, 0.95, 1.0, 0.16)))
				_add(_leaves(Color(0.35, 0.42, 0.38, 0.7), 12))
			"snow":
				_add(_snow(Color(1, 1, 1, 0.9), 110, 1.0))
				_add(_snow(Color(1, 1, 1, 0.45), 60, 0.55))
			"nest":
				_add(_motes(Color(0.85, 0.3, 0.15, 0.6), 45, -1))
				_add(_scraps(Color(0.86, 0.78, 0.62, 0.8)))
			"desk":
				_add(_motes(Color(1.0, 0.85, 0.45, 0.6), 55, -1))

	func _add(p: CPUParticles2D) -> void:
		add_child(p)

	func _base(amount: int, life: float) -> CPUParticles2D:
		var p := CPUParticles2D.new()
		p.amount = amount
		p.lifetime = life
		p.preprocess = life
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.local_coords = false
		p.color_ramp = Vfx.fade_ramp()
		return p

	func _leaves(col: Color, amount: int) -> CPUParticles2D:
		var p := _base(amount, 9.0)
		p.texture = Vfx.leaf()
		p.position = Vector2(0, -420)
		p.emission_rect_extents = Vector2(900, 10)
		p.direction = Vector2(-0.6, 1)
		p.spread = 25
		p.gravity = Vector2(-10, 35)
		p.initial_velocity_min = 30
		p.initial_velocity_max = 70
		p.angle_min = -180
		p.angle_max = 180
		p.angular_velocity_min = -90
		p.angular_velocity_max = 90
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.2
		p.color = col
		return p

	func _motes(col: Color, amount: int, dir_y: float) -> CPUParticles2D:
		var p := _base(amount, 7.0)
		p.texture = Vfx.soft_dot(8)
		p.emission_rect_extents = Vector2(900, 420)
		p.direction = Vector2(0.2, dir_y)
		p.spread = 40
		p.gravity = Vector2(0, -4)
		p.initial_velocity_min = 4
		p.initial_velocity_max = 16
		p.scale_amount_min = 0.25
		p.scale_amount_max = 0.7
		p.color = col
		return p

	func _snow(col: Color, amount: int, size: float) -> CPUParticles2D:
		var p := _base(amount, 8.0)
		p.texture = Vfx.soft_dot(8)
		p.position = Vector2(0, -420)
		p.emission_rect_extents = Vector2(950, 10)
		p.direction = Vector2(-0.35, 1)
		p.spread = 18
		p.gravity = Vector2(-8, 18)
		p.initial_velocity_min = 40 * size + 20
		p.initial_velocity_max = 90 * size + 20
		p.scale_amount_min = 0.25 * size
		p.scale_amount_max = 0.6 * size
		p.color = col
		return p

	func _mist(col: Color) -> CPUParticles2D:
		var p := _base(14, 12.0)
		p.texture = Vfx.soft_dot(32)
		p.position = Vector2(0, 260)
		p.emission_rect_extents = Vector2(900, 80)
		p.direction = Vector2(1, -0.1)
		p.spread = 10
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = 8
		p.initial_velocity_max = 20
		p.scale_amount_min = 4.0
		p.scale_amount_max = 8.0
		p.color = col
		return p

	func _scraps(col: Color) -> CPUParticles2D:
		var p := _base(16, 9.0)
		p.texture = Vfx.scrap()
		p.position = Vector2(0, -420)
		p.emission_rect_extents = Vector2(900, 10)
		p.direction = Vector2(0.3, 1)
		p.spread = 30
		p.gravity = Vector2(0, 30)
		p.initial_velocity_min = 20
		p.initial_velocity_max = 50
		p.angle_min = -180
		p.angle_max = 180
		p.angular_velocity_min = -120
		p.angular_velocity_max = 120
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.0
		p.color = col
		return p
