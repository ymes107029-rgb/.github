class_name FX
extends RefCounted
## 一次性特效工具：粒子爆發、煙霧、衝擊波、飄字、閃光。全部程式產生，播完自動釋放。

static var _mats := {}

static func _mat(color: Color, additive := true, billboard := true) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), additive, billboard]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = soft_dot()
	m.disable_fog = true
	_mats[key] = m
	return m

static var _dot: Texture2D
## 柔邊圓點貼圖
static func soft_dot() -> Texture2D:
	if _dot:
		return _dot
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.8))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_dot = t
	return t

static func _fade_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(0.15, 1.0))
	c.add_point(Vector2(1, 0))
	return c

static func _ramp(c: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(c.r, c.g, c.b, 1.0))
	g.set_color(1, Color(c.r, c.g, c.b, 0.0))
	return g

static func _alive(parent: Node) -> bool:
	return parent != null and is_instance_valid(parent) and parent.is_inside_tree()

## 通用粒子爆發
static func burst(parent: Node, pos: Vector3, color: Color, amount := 24, speed := 3.0, size := 0.18,
		life := 0.8, gravity := -2.0, additive := true, spread := 180.0, dir := Vector3.UP) -> CPUParticles3D:
	if not _alive(parent):
		return null
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.scale_amount_curve = _fade_curve()
	p.color_ramp = _ramp(color)
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _mat(Color.WHITE, additive)
	p.mesh = q
	p.local_coords = false
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p

## 煙霧（非加法，緩慢上升擴散）
static func smoke(parent: Node, pos: Vector3, color := Color(0.25, 0.24, 0.28), amount := 18, life := 1.8, size := 0.7) -> void:
	var p := burst(parent, pos, color, amount, 0.8, size, life, 0.9, false, 50.0)
	if p:
		p.explosiveness = 0.6
		var c := Curve.new()
		c.add_point(Vector2(0, 0.3))
		c.add_point(Vector2(0.4, 1.0))
		c.add_point(Vector2(1, 1.6))
		c.max_value = 2.0
		p.scale_amount_curve = c
		var g := Gradient.new()
		g.set_color(0, Color(color.r, color.g, color.b, 0.55))
		g.set_color(1, Color(color.r, color.g, color.b, 0.0))
		p.color_ramp = g

## 地面衝擊波圓環
static func shockwave(parent: Node, pos: Vector3, color: Color, radius := 5.0, time := 0.6, width := 0.1) -> void:
	if not _alive(parent):
		return
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.0 - width
	t.outer_radius = 1.0
	t.rings = 48
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	m.disable_fog = true
	t.material = m
	mi.mesh = t
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + Vector3(0, 0.08, 0)
	mi.scale = Vector3(0.2, 0.05, 0.2)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(radius, 0.05, radius), time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)

## 瞬間光爆（短暫的點光源）
static func flash(parent: Node, pos: Vector3, color: Color, energy := 4.0, rng := 6.0, time := 0.35) -> void:
	if not _alive(parent):
		return
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, time).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)

## 飄浮文字（例如 +10）
static func float_text(parent: Node, pos: Vector3, text: String, color: Color, size := 64) -> void:
	if not _alive(parent):
		return
	var l := Label3D.new()
	l.text = text
	l.font = Game.font
	l.font_size = size
	l.outline_size = 12
	l.modulate = color
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.006
	parent.add_child(l)
	l.global_position = pos
	l.scale = Vector3.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", l.position.y + 1.2, 1.0).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)

## 墨點飛濺（非加法、黑紫色）
static func ink(parent: Node, pos: Vector3, amount := 16, speed := 3.0) -> void:
	var p := burst(parent, pos, Color(0.08, 0.02, 0.12), amount, speed, 0.22, 0.7, -6.0, false)
	if p:
		var g := Gradient.new()
		g.set_color(0, Color(0.1, 0.03, 0.16, 0.95))
		g.set_color(1, Color(0.05, 0.0, 0.08, 0.0))
		p.color_ramp = g

## 持續飄浮的光塵（掛在節點上，跟著移動，粒子留在世界座標）
static func ambient_motes(parent: Node3D, color: Color, amount := 60, extent := Vector3(14, 3, 14), size := 0.07) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extent
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.25
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.3, 1))
	c.add_point(Vector2(0.7, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.color = color
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _mat(Color.WHITE, true)
	p.mesh = q
	p.local_coords = false
	parent.add_child(p)
	return p
