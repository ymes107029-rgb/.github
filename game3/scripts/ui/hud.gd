class_name HUD
extends CanvasLayer
## 遊戲中介面。

var level_name: Label
var objective: Label
var stats: Label
var prompt: Label
var tip_panel: PanelContainer
var tip_label: Label
var toast: Label
var eye: EyeMeter
var eye_label: Label
var pebbles: Label
var dash_bar: ProgressBar
var form_label: Label
var lives_label: Label
var vignette: ColorRect
var crosshair: Label
var compass: Compass
var _tip_t := 0.0
var _toast_t := 0.0
var _alert_level := 0.0
var _tint := Color(1.0, 0.1, 0.05, 0.0)
var _flash := Color(1, 1, 1, 0)
var _aberr := 0.0
var _time := 0.0
var _tip_base_y := 110.0

class Compass extends Control:
	var angle := 0.0
	var label := ""
	var dist := 0.0
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 34)
		var dir := Vector2(sin(angle), -cos(angle))
		var side := Vector2(-dir.y, dir.x)
		var tip := c + dir * 24.0
		var pts := PackedVector2Array([tip, c - dir * 12.0 + side * 14.0, c - dir * 4.0, c - dir * 12.0 - side * 14.0])
		draw_circle(c, 30, Color(0, 0, 0, 0.45))
		draw_arc(c, 30, 0, TAU, 40, Color(1.0, 0.75, 0.35, 0.7), 2.0, true)
		draw_colored_polygon(pts, Color(1.0, 0.8, 0.4))
		var f := get_theme_default_font()
		var t := "%s %dm" % [label, int(dist)]
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string_outline(f, Vector2(c.x - w * 0.5, 92), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0, 0, 0, 0.85))
		draw_string(f, Vector2(c.x - w * 0.5, 92), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.9, 0.7))

class EyeMeter extends Control:
	var value := 0.0
	var shown := 0.0
	func _process(delta: float) -> void:
		shown = lerpf(shown, value, 1.0 - exp(-8.0 * delta))
		queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		var w := size.x * 0.48
		var open := 0.15 + shown * 0.85
		var pts := PackedVector2Array()
		for i in 33:
			var t := float(i) / 32.0
			var x := lerpf(-w, w, t)
			pts.append(c + Vector2(x, -sin(t * PI) * w * 0.55 * open))
		for i in range(32, -1, -1):
			var t := float(i) / 32.0
			var x := lerpf(-w, w, t)
			pts.append(c + Vector2(x, sin(t * PI) * w * 0.55 * open))
		var col := Color(0.25, 0.2, 0.35).lerp(Color(1.0, 0.75, 0.3), clampf(shown, 0, 1))
		if shown > 0.55:
			var glow_a := (shown - 0.55) * 0.9 * (0.75 + sin(Time.get_ticks_msec() * 0.012) * 0.25)
			for k in 3:
				draw_circle(c, w * (0.55 + k * 0.18), Color(1.0, 0.6, 0.2, glow_a * (0.25 - k * 0.07)))
		draw_colored_polygon(pts, Color(col, 0.35))
		draw_polyline(pts, col, 3.0, true)
		draw_circle(c, w * 0.28 * maxf(open, 0.3), col)
		draw_circle(c, w * 0.12, Color(0.02, 0.02, 0.03))

func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
// 後製：色差、暗角、底片顆粒、警戒色調、閃光
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0, 0.1, 0.05, 0.0);
uniform vec4 flash_col : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float aberration = 0.0;
uniform float base_vignette = 0.45;
uniform float grain = 0.035;
uniform float t = 0.0;
uniform bool post_on = true;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - vec2(0.5);
	vec3 col;
	if (post_on) {
		vec2 off = d * (0.002 + aberration * 0.018) * length(d) * 2.0;
		col.r = texture(screen_tex, uv + off).r;
		col.g = texture(screen_tex, uv).g;
		col.b = texture(screen_tex, uv - off).b;
	} else {
		col = texture(screen_tex, uv).rgb;
	}
	float v = smoothstep(0.28, 0.85, length(d * vec2(1.25, 1.0)));
	if (post_on) {
		col *= 1.0 - v * base_vignette;
		float n = fract(sin(dot(floor(FRAGCOORD.xy * 0.5) + vec2(t * 61.0, t * 37.0), vec2(12.9898, 78.233))) * 43758.5453);
		col += (n - 0.5) * grain;
	}
	col = mix(col, tint.rgb, tint.a * v);
	col = mix(col, flash_col.rgb, flash_col.a);
	COLOR = vec4(col, 1.0);
}"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	vignette.material = sm
	root.add_child(vignette)
	# 左上：關卡名、目標
	var tl := VBoxContainer.new()
	tl.position = Vector2(28, 20)
	root.add_child(tl)
	level_name = UIKit.label("", 30, Color(1.0, 0.8, 0.5))
	level_name.add_theme_constant_override("outline_size", 6)
	level_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	tl.add_child(level_name)
	objective = UIKit.label("", 22)
	objective.add_theme_constant_override("outline_size", 5)
	objective.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	tl.add_child(objective)
	lives_label = UIKit.label("", 26, Color(0.85, 0.6, 1.0))
	lives_label.add_theme_constant_override("outline_size", 5)
	lives_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	tl.add_child(lives_label)
	# 右上：統計
	stats = UIKit.label("", 22, Color(0.95, 0.9, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	stats.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stats.position = Vector2(-430, 20)
	stats.size = Vector2(400, 120)
	stats.add_theme_constant_override("outline_size", 5)
	stats.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	root.add_child(stats)
	# 左下：曝光眼
	var bl := VBoxContainer.new()
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.position = Vector2(28, -170)
	root.add_child(bl)
	eye = EyeMeter.new()
	eye.custom_minimum_size = Vector2(150, 90)
	bl.add_child(eye)
	eye_label = UIKit.label("", 22, Color(0.9, 0.85, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	eye_label.custom_minimum_size = Vector2(150, 0)
	eye_label.add_theme_constant_override("outline_size", 5)
	eye_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	bl.add_child(eye_label)
	# 右下：石子、影遁、形態
	var br := VBoxContainer.new()
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.position = Vector2(-300, -160)
	br.custom_minimum_size = Vector2(270, 0)
	root.add_child(br)
	pebbles = UIKit.label("", 24, Color(0.95, 0.9, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	br.add_child(pebbles)
	var dh := HBoxContainer.new()
	dh.alignment = BoxContainer.ALIGNMENT_END
	dh.add_child(UIKit.label("影遁 ", 22, Color(0.85, 0.7, 1.0)))
	dash_bar = ProgressBar.new()
	dash_bar.custom_minimum_size = Vector2(150, 18)
	dash_bar.show_percentage = false
	dash_bar.max_value = 1.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.6, 0.35, 0.9)
	fill.set_corner_radius_all(4)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.08, 0.14, 0.8)
	bg.set_corner_radius_all(4)
	dash_bar.add_theme_stylebox_override("fill", fill)
	dash_bar.add_theme_stylebox_override("background", bg)
	dash_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dh.add_child(dash_bar)
	br.add_child(dh)
	form_label = UIKit.label("", 22, Color(1.0, 0.75, 0.4), HORIZONTAL_ALIGNMENT_RIGHT)
	br.add_child(form_label)
	for l in [pebbles, form_label]:
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	# 中下：互動提示
	prompt = UIKit.label("", 28, Color(1.0, 0.95, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position = Vector2(-400, -150)
	prompt.size = Vector2(800, 40)
	prompt.add_theme_constant_override("outline_size", 8)
	prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	root.add_child(prompt)
	# 指引羅盤
	compass = Compass.new()
	compass.set_anchors_preset(Control.PRESET_CENTER_TOP)
	compass.position = Vector2(-150, 10)
	compass.size = Vector2(300, 110)
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(compass)
	# 準心
	crosshair = UIKit.label("＋", 30, Color(1, 0.9, 0.6, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-20, -22)
	crosshair.size = Vector2(40, 40)
	crosshair.visible = false
	root.add_child(crosshair)
	# 上方：教學提示
	tip_panel = PanelContainer.new()
	tip_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tip_panel.position = Vector2(-420, 110)
	tip_panel.custom_minimum_size = Vector2(840, 0)
	tip_panel.modulate.a = 0.0
	tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tip_panel)
	tip_label = UIKit.label("", 24)
	tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_label.custom_minimum_size = Vector2(780, 0)
	tip_panel.add_child(tip_label)
	toast = UIKit.label("", 28, Color(1.0, 0.85, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	toast.set_anchors_preset(Control.PRESET_CENTER)
	toast.position = Vector2(-500, 80)
	toast.size = Vector2(1000, 40)
	toast.add_theme_constant_override("outline_size", 8)
	toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	toast.modulate.a = 0.0
	root.add_child(toast)

func flash(c: Color) -> void:
	_flash = c

func pulse_aberration(a: float) -> void:
	_aberr = maxf(_aberr, a)

func show_tip(text: String) -> void:
	if text == "":
		return
	tip_label.text = "【提示】" + text
	_tip_t = 9.0
	tip_panel.position.y = _tip_base_y - 40.0
	var tw := tip_panel.create_tween()
	tw.tween_property(tip_panel, "position:y", _tip_base_y, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.sfx("ui_hover", -6.0)

func show_toast(text: String, dur := 2.5) -> void:
	toast.text = text
	_toast_t = dur
	toast.pivot_offset = toast.size * 0.5
	toast.scale = Vector2(1.25, 1.25)
	var tw := toast.create_tween()
	tw.tween_property(toast, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func set_compass(cam_yaw: float, from: Vector3, to: Vector3, text: String) -> void:
	var d := to - from
	var world_ang := atan2(-d.x, -d.z)
	compass.angle = -(world_ang - cam_yaw)
	compass.dist = Vector2(d.x, d.z).length()
	compass.label = text
	compass.visible = text != ""

func set_alert(v: float) -> void:
	_alert_level = v

func update_player(p: Player, light: float) -> void:
	eye.value = 0.0 if p.is_invisible() else clampf(light, 0.0, 1.0)
	if p.hidden_in_basket:
		eye_label.text = "藏身中"
	elif p.dashing:
		eye_label.text = "影遁"
	elif light < 0.2:
		eye_label.text = "隱匿"
	elif light < 0.55:
		eye_label.text = "朦朧"
	else:
		eye_label.text = "顯眼！"
	pebbles.text = "石子 %s" % ("●".repeat(p.pebbles) if p.pebbles > 0 else "（用完了）")
	dash_bar.value = 1.0 - p.dash_cd / maxf(0.01, p.dash_cd_max)
	var forms := []
	if p.flat: forms.append("紙身")
	if p.crouching: forms.append("蹲伏")
	if p.sprinting: forms.append("奔跑")
	form_label.text = "・".join(forms)
	crosshair.visible = p.aiming
	if p.current_interact and p.current_interact.has_method("interact_text"):
		prompt.text = p.current_interact.interact_text()
	else:
		prompt.text = ""

func _process(delta: float) -> void:
	if _tip_t > 0.0:
		_tip_t -= delta
		tip_panel.modulate.a = lerpf(tip_panel.modulate.a, 1.0 if _tip_t > 0.5 else 0.0, 1.0 - exp(-8.0 * delta))
	else:
		tip_panel.modulate.a = lerpf(tip_panel.modulate.a, 0.0, 1.0 - exp(-8.0 * delta))
	if _toast_t > 0.0:
		_toast_t -= delta
		toast.modulate.a = lerpf(toast.modulate.a, 1.0, 1.0 - exp(-10.0 * delta))
	else:
		toast.modulate.a = lerpf(toast.modulate.a, 0.0, 1.0 - exp(-5.0 * delta))
	var tint := Color(1.0, 0.1, 0.05, 0.0)
	if _alert_level >= 1.0:
		tint = Color(1.0, 0.08, 0.04, 0.55 + sin(Time.get_ticks_msec() * 0.008) * 0.12)
	elif _alert_level > 0.05:
		tint = Color(1.0, 0.7, 0.1, _alert_level * 0.45)
	_tint = _tint.lerp(tint, 1.0 - exp(-6.0 * delta))
	_time += delta
	_flash.a = maxf(0.0, _flash.a - delta * 1.6)
	_aberr = maxf(0.0, _aberr - delta * 1.8)
	var aberr := _aberr + (0.35 if _alert_level >= 1.0 else 0.0)
	var sm := vignette.material as ShaderMaterial
	sm.set_shader_parameter("tint", _tint)
	sm.set_shader_parameter("flash_col", _flash)
	sm.set_shader_parameter("aberration", aberr)
	sm.set_shader_parameter("t", fmod(_time, 100.0))
	sm.set_shader_parameter("post_on", Game.settings.get("post", true))
