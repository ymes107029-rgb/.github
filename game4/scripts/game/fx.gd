class_name Fx
extends RefCounted
## 3D 一次性特效：粒子爆發、擴散光環、閃光。全部自動釋放。

static var _soft_tex: Texture2D
static var _mats := {}

static func soft_texture() -> Texture2D:
	if _soft_tex == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_soft_tex = ImageTexture.create_from_image(img)
	return _soft_tex

static func _particle_mat(additive: bool) -> StandardMaterial3D:
	var key := "add" if additive else "mix"
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = soft_texture()
	m.disable_receive_shadows = true
	_mats[key] = m
	return m

static func _fade_ramp(col: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, col)
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	return g

## 球狀粒子爆發
static func burst(parent: Node, pos: Vector3, col: Color, amount: int = 40, speed: float = 18.0, size: float = 1.2, life: float = 1.0, additive: bool = true, gravity: Vector3 = Vector3.ZERO) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.6
	p.damping_max = speed * 1.2
	p.gravity = gravity
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = curve
	p.color_ramp = _fade_ramp(col)
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	qm.material = _particle_mat(additive)
	p.mesh = qm
	p.position = pos
	p.emitting = true
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	return p

## 擴散的發光圓環（朝向 normal）
static func shock_ring(parent: Node, pos: Vector3, normal: Vector3, col: Color, from_r: float = 4.0, to_r: float = 22.0, dur: float = 0.6) -> void:
	var n := Node3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 4
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation = Vector3(PI * 0.5, 0, 0)
	n.add_child(mi)
	parent.add_child(n)
	n.global_position = pos
	if normal.length() > 0.01:
		n.look_at(pos + normal, Vector3.UP if absf(normal.normalized().y) < 0.95 else Vector3.RIGHT)
	n.scale = Vector3.ONE * from_r
	var tw := n.create_tween().set_parallel(true)
	tw.tween_property(n, "scale", Vector3.ONE * to_r, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(n.queue_free)

## 短暫的點光源閃光
static func flash_light(parent: Node, pos: Vector3, col: Color, energy: float = 4.0, rng: float = 40.0, dur: float = 0.4) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur)
	tw.tween_callback(l.queue_free)

## 墜毀／碰撞時飛散的紙屑（有重力、會翻轉的小三角形）
static func paper_debris(parent: Node, pos: Vector3, vel: Vector3, col: Color, amount: int = 24) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = 2.2
	p.direction = (vel.normalized() + Vector3.UP * 0.5).normalized() if vel.length() > 0.1 else Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 18.0
	p.gravity = Vector3(0, -9.0, 0)
	p.damping_min = 2.0
	p.damping_max = 5.0
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.6
	p.color_ramp = _fade_ramp(col)
	var pm := PrismMesh.new()
	pm.size = Vector3(1.2, 1.0, 0.05)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.material = m
	p.mesh = pm
	p.position = pos
	p.emitting = true
	parent.add_child(p)
	p.finished.connect(p.queue_free)
