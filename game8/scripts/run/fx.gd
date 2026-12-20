class_name Fx
extends RefCounted
## 特效工具：序列幀特效、發光、傷害數字、粒子爆發、殘影。

static var _glow_tex: Texture2D
static var _ring_tex: Texture2D
static var _soft_tex: Texture2D
static var _tex_cache := {}
static var add_mat: CanvasItemMaterial
static var _budget_frame := -1
static var _budget := {}


## 每幀特效預算：同一幀同類特效超過上限就略過（大量擊殺時保持流暢）。
static func allow(key: String, max_n: int) -> bool:
	var f := Engine.get_physics_frames()
	if f != _budget_frame:
		_budget_frame = f
		_budget.clear()
	var n: int = _budget.get(key, 0)
	if n >= max_n:
		return false
	_budget[key] = n + 1
	return true


static func tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(DB.NA + path)
	return _tex_cache[path]


static func additive() -> CanvasItemMaterial:
	if add_mat == null:
		add_mat = CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return add_mat


## 柔和放射狀光暈（用加法混合當作便宜的燈光）。
static func glow_tex() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.45))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_glow_tex = t
	return _glow_tex


static func soft_tex() -> Texture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_soft_tex = t
	return _soft_tex


static func ring_tex() -> Texture2D:
	if _ring_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.72, 0.86, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.08), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_ring_tex = t
	return _ring_tex


## 播放一次的序列幀特效。frames 為橫向幀數。
static func anim(parent: Node, path: String, pos: Vector2, frames: int, fps: float = 14.0,
		scale: float = 1.0, rot: float = 0.0, add: bool = false, modulate: Color = Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(path)
	s.hframes = frames
	s.position = pos
	s.rotation = rot
	s.scale = Vector2(scale, scale)
	s.modulate = modulate
	if add:
		s.material = additive()
	parent.add_child(s)
	var tw := s.create_tween()
	tw.tween_method(func(v: float) -> void: s.frame = mini(int(v), frames - 1), 0.0, float(frames) - 0.01, frames / fps)
	tw.tween_callback(s.queue_free)
	return s


static func glow(parent: Node, pos: Vector2, color: Color, size: float, life: float, grow: float = 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = glow_tex()
	s.material = additive()
	s.modulate = color
	s.position = pos
	var sc := size / 64.0
	s.scale = Vector2(sc, sc)
	parent.add_child(s)
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "modulate:a", 0.0, life)
	tw.tween_property(s, "scale", Vector2(sc * grow, sc * grow), life)
	tw.chain().tween_callback(s.queue_free)
	return s


static func ring(parent: Node, pos: Vector2, color: Color, from_r: float, to_r: float, life: float) -> void:
	var s := Sprite2D.new()
	s.texture = ring_tex()
	s.material = additive()
	s.modulate = color
	s.position = pos
	s.scale = Vector2.ONE * (from_r * 2.0 / 128.0)
	parent.add_child(s)
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "scale", Vector2.ONE * (to_r * 2.0 / 128.0), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(s, "modulate:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(s.queue_free)


## 一次性粒子爆發（碎片、火花）。
static func burst(parent: Node, pos: Vector2, color: Color, amount: int = 10, speed: float = 70.0,
		life: float = 0.45, size: float = 2.0, tex_path: String = "", frames: int = 1, gravity: float = 0.0) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 1.0
	p.spread = 180.0
	p.direction = Vector2(0, -1)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.8
	p.damping_max = speed * 1.6
	p.gravity = Vector2(0, gravity)
	p.color = color
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	if tex_path != "":
		p.texture = tex(tex_path)
		if frames > 1:
			var m := CanvasItemMaterial.new()
			m.particles_animation = true
			m.particles_anim_h_frames = frames
			m.particles_anim_v_frames = 1
			p.material = m
			p.anim_offset_max = 1.0
		p.scale_amount_min = size * 0.6
		p.scale_amount_max = size
		p.angle_min = -180
		p.angle_max = 180
	else:
		p.scale_amount_min = size * 0.6
		p.scale_amount_max = size
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


static var _dn_times: Array = []


static func damage_number(parent: Node, pos: Vector2, amount: float, crit: bool, color: Color = Color.WHITE) -> void:
	if not G.settings["damage_numbers"]:
		return
	# 同時最多 36 個傷害數字，避免畫面被數字淹沒
	var now := Time.get_ticks_msec()
	_dn_times = _dn_times.filter(func(t: int) -> bool: return now - t < 850)
	if _dn_times.size() >= (36 if crit else 26):
		return
	_dn_times.append(now)
	var l := Label.new()
	l.text = str(int(round(amount)))
	l.add_theme_font_override("font", G.font)
	l.add_theme_font_size_override("font_size", 11)
	var big := amount >= 100.0
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.2) if crit else (Color(1.0, 0.6, 0.3) if big else color))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.05))
	l.add_theme_constant_override("outline_size", 3 if not crit else 4)
	l.position = pos + Vector2(randf_range(-6, 6) - 10, -18)
	l.z_index = 50
	l.size = Vector2(20, 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.pivot_offset = Vector2(10, 6)
	l.scale = Vector2(0.6, 0.6) if crit else Vector2(0.5, 0.5)
	parent.add_child(l)
	var tw := l.create_tween()
	var pk := 1.7 if crit else (1.35 if big else 1.0)
	if crit and big:
		pk = 2.2
	tw.tween_property(l, "scale", Vector2(pk, pk), 0.08)
	tw.tween_property(l, "scale", Vector2(pk * 0.76, pk * 0.85) if crit else Vector2(pk * 0.85, pk * 0.85), 0.1)
	tw.parallel().tween_property(l, "position:y", l.position.y - 14, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


static func float_text(parent: Node, pos: Vector2, text: String, color: Color, size: int = 11) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", G.font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.08))
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = 60
	parent.add_child(l)
	l.position = pos - Vector2(l.get_minimum_size().x * 0.5, 20)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 18, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.5)
	tw.tween_callback(l.queue_free)


## 殘影（衝刺用）。
static func afterimage(parent: Node, src: Sprite2D, color: Color) -> void:
	var s := Sprite2D.new()
	s.texture = src.texture
	s.hframes = src.hframes
	s.vframes = src.vframes
	s.frame = src.frame
	s.global_position = src.global_position
	s.offset = src.offset
	s.scale = src.global_scale
	s.flip_h = src.flip_h
	s.material = additive()
	s.modulate = color
	s.z_index = 2
	parent.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 0.3)
	tw.tween_callback(s.queue_free)
