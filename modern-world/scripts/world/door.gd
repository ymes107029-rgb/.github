class_name Door
extends StaticBody3D
## 可開關的門：繞門軸旋轉。

var open := false
var w := 1.0
var h := 2.2
var glass := false
var pivot: Node3D
var _tween: Tween

func _init() -> void:
	collision_layer = 3
	collision_mask = 0

func setup(width: float, height: float, is_glass := false) -> void:
	w = width
	h = height
	glass = is_glass

func _ready() -> void:
	pivot = Node3D.new()
	pivot.position = Vector3(-w * 0.5, 0, 0)    # 門軸在左側
	add_child(pivot)
	var b := MeshKit.Builder.new(7)
	if glass:
		b.use(Mats.m("metal"))
		for x in [0.0, w - 0.06]:
			b.rbox(Vector3(0.06, h, 0.06), 0.015, 1, Color("#2c2f33"), Vector3(x + 0.03, h * 0.5, 0))
		b.rbox(Vector3(w, 0.08, 0.06), 0.015, 1, Color("#2c2f33"), Vector3(w * 0.5, h - 0.04, 0))
		b.rbox(Vector3(w, 0.12, 0.06), 0.015, 1, Color("#2c2f33"), Vector3(w * 0.5, 0.06, 0))
		b.use(Mats.m("glass"))
		b.box(Vector3(w - 0.1, h - 0.2, 0.02), Color.WHITE, Vector3(w * 0.5, h * 0.5, 0))
		b.use(Mats.m("metal"))
		b.rbox(Vector3(0.03, 0.5, 0.04), 0.01, 1, Color("#c8c8c8"), Vector3(w - 0.14, h * 0.5, 0.06))
	else:
		b.use(Mats.m("wood_dark"))
		b.rbox(Vector3(w, h, 0.07), 0.015, 1, Color.WHITE, Vector3(w * 0.5, h * 0.5, 0), )
		# 門板嵌板
		b.rbox(Vector3(w * 0.7, h * 0.36, 0.085), 0.015, 1, Color(0.85, 0.8, 0.75), Vector3(w * 0.5, h * 0.7, 0))
		b.rbox(Vector3(w * 0.7, h * 0.3, 0.085), 0.015, 1, Color(0.85, 0.8, 0.75), Vector3(w * 0.5, h * 0.28, 0))
		b.use(Mats.m("metal"))
		b.cylinder(0.02, 0.02, 0.14, 8, Color("#d9b24a"))   # 門把基座（軸向 Y，旋轉見下）
	var mi := MeshInstance3D.new()
	mi.mesh = b.build()
	pivot.add_child(mi)
	# 門把（球形把手，兩面）
	var hb := MeshKit.Builder.new(8)
	hb.use(Mats.m("metal"))
	for sz in [-1, 1]:
		hb.blob(Vector3(w - 0.12, h * 0.48, sz * 0.09), Vector3(0.035, 0.035, 0.035), 5, 8, 0.0, 1.0, Color("#d9b24a"))
	var hmi := MeshInstance3D.new()
	hmi.mesh = hb.build()
	pivot.add_child(hmi)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(w, h, 0.1)
	cs.shape = bx
	cs.position = Vector3(w * 0.5, h * 0.5, 0)
	pivot.add_child(cs)
	# 收集碰撞形狀至 pivot 下，需由 StaticBody 擁有 => 直接將 shape 掛在 self
	pivot.remove_child(cs)
	add_child(cs)
	_cs = cs

var _cs: CollisionShape3D

func get_prompt() -> String:
	return "關上門" if open else "開門"

func interact(_player: Node) -> void:
	open = not open
	AudioFX.play_at("door", global_position, 0.8)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(pivot, "rotation:y", deg_to_rad(-100.0) if open else 0.0, 0.45)
	# 碰撞形狀跟隨門板
	var target_pos := Vector3(w * 0.5, h * 0.5, 0)
	var rot := deg_to_rad(-100.0) if open else 0.0
	var hinge := Vector3(-w * 0.5, 0, 0)
	var p := hinge + Basis(Vector3.UP, rot) * target_pos
	_tween.tween_property(_cs, "position", p, 0.45)
	_tween.tween_property(_cs, "rotation:y", rot, 0.45)
