class_name BuildingModels
extends RefCounted
## 建築模型：現代住宅、鄉村住宅、商店、餐廳、廢棄工廠、摩天大樓、街道設施。
## build(kind, variant) -> {mesh: ArrayMesh, colliders: [[Transform3D, Vector3]], doors: [{pos, rot, w, h}],
##   furniture: [{kind, variant, pos, rot}], labels: [{text, pos, rot, size, color}], lights: [Vector3], size: Vector3}

static var _cache: Dictionary = {}

class Ctx extends RefCounted:
	var b: MeshKit.Builder
	var colliders: Array = []
	var doors: Array = []
	var furniture: Array = []
	var labels: Array = []
	var lights: Array = []

	func collide(center: Vector3, size: Vector3) -> void:
		colliders.append([b.xf * Transform3D(Basis.IDENTITY, center), size])

static func build(kind: String, variant := 0) -> Dictionary:
	var key := "%s_%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	var c := Ctx.new()
	c.b = MeshKit.Builder.new(hash(key))
	var size := Vector3.ONE
	match kind:
		"modern_house": size = _modern_house(c, variant)
		"country_house": size = _country_house(c, variant)
		"shop": size = _shop(c, variant)
		"restaurant": size = _restaurant(c, variant)
		"factory": size = _factory(c, variant)
		"tower": size = _tower(c, variant)
		"street_lamp": size = _street_lamp(c)
		"fence": size = _fence(c, variant)
		"bin": size = _bin(c)
		"signpost": size = _signpost(c)
		"barn": size = _barn(c)
		"windmill": size = _windmill(c)
		"lighthouse": size = _lighthouse(c)
		"cabin": size = _cabin(c)
		"dock": size = _dock(c)
		"ruin_wall": size = _ruin(c)
	var res := {"mesh": c.b.build(), "colliders": c.colliders, "doors": c.doors, "furniture": c.furniture, "labels": c.labels, "lights": c.lights, "size": size}
	_cache[key] = res
	return res

# ---------------- 通用零件 ----------------
## 沿 X 方向、從 x=0 起長度 len 的牆，含開口。openings: Array of Vector4(x0, x1, y0, y1)
static func _wall(c: Ctx, mat: Material, col: Color, len: float, h: float, t: float, openings: Array, uvs := Vector2(1, 1)) -> void:
	var b := c.b
	b.use(mat)
	var ops := openings.duplicate()
	ops.sort_custom(func(a, d): return a.x < d.x)
	var x := 0.0
	for o in ops:
		var ov: Vector4 = o
		if ov.x > x + 0.001:
			b.box(Vector3(ov.x - x, h, t), col, Vector3((x + ov.x) * 0.5, h * 0.5, 0), uvs)
			c.collide(Vector3((x + ov.x) * 0.5, h * 0.5, 0), Vector3(ov.x - x, h, t))
		var w := ov.y - ov.x
		if ov.z > 0.001:
			b.box(Vector3(w, ov.z, t), col, Vector3((ov.x + ov.y) * 0.5, ov.z * 0.5, 0), uvs)
			c.collide(Vector3((ov.x + ov.y) * 0.5, ov.z * 0.5, 0), Vector3(w, ov.z, t))
		if ov.w < h - 0.001:
			b.box(Vector3(w, h - ov.w, t), col, Vector3((ov.x + ov.y) * 0.5, (ov.w + h) * 0.5, 0), uvs)
			c.collide(Vector3((ov.x + ov.y) * 0.5, (ov.w + h) * 0.5, 0), Vector3(w, h - ov.w, t))
		x = ov.y
	if len > x + 0.001:
		b.box(Vector3(len - x, h, t), col, Vector3((x + len) * 0.5, h * 0.5, 0), uvs)
		c.collide(Vector3((x + len) * 0.5, h * 0.5, 0), Vector3(len - x, h, t))

## 窗框 + 玻璃。位置為牆局部座標（x0..x1, y0..y1, z=0 牆中心）。
static func _window(c: Ctx, x0: float, x1: float, y0: float, y1: float, t: float, frame_col := Color("#f4f2ee"), mullion := true, glass := "glass", sill := true) -> void:
	var b := c.b
	var w := x1 - x0
	var h := y1 - y0
	var fw := 0.05
	b.use(Mats.m("plastic"))
	var cx := (x0 + x1) * 0.5
	var cy := (y0 + y1) * 0.5
	b.rbox(Vector3(w + 0.04, fw, t + 0.06), 0.012, 1, frame_col, Vector3(cx, y1 + fw * 0.5 - 0.02, 0))
	b.rbox(Vector3(w + 0.04, fw, t + 0.06), 0.012, 1, frame_col, Vector3(cx, y0 - fw * 0.5 + 0.02, 0))
	b.rbox(Vector3(fw, h, t + 0.06), 0.012, 1, frame_col, Vector3(x0 - fw * 0.5 + 0.02, cy, 0))
	b.rbox(Vector3(fw, h, t + 0.06), 0.012, 1, frame_col, Vector3(x1 + fw * 0.5 - 0.02, cy, 0))
	if mullion and w > 1.0:
		var n := int(w / 1.1)
		for k in range(1, n + 1):
			var xx := x0 + w * k / (n + 1)
			b.rbox(Vector3(0.035, h, 0.05), 0.01, 1, frame_col, Vector3(xx, cy, 0))
	if h > 1.2:
		b.rbox(Vector3(w, 0.035, 0.05), 0.01, 1, frame_col, Vector3(cx, cy + h * 0.15, 0))
	if sill:
		b.use(Mats.m("stone"))
		b.rbox(Vector3(w + 0.2, 0.05, t + 0.16), 0.015, 1, Color(0.95, 0.95, 0.93), Vector3(cx, y0 - 0.04, 0.05))
	b.use(Mats.m(glass))
	b.box(Vector3(w, h, 0.03), Color.WHITE, Vector3(cx, cy, 0))

static func _door_frame(c: Ctx, x0: float, x1: float, h: float, t: float, col := Color("#4a3322")) -> void:
	var b := c.b
	b.use(Mats.m("wood_dark"))
	b.rbox(Vector3(0.07, h + 0.07, t + 0.06), 0.015, 1, col, Vector3(x0 - 0.02, (h + 0.07) * 0.5, 0))
	b.rbox(Vector3(0.07, h + 0.07, t + 0.06), 0.015, 1, col, Vector3(x1 + 0.02, (h + 0.07) * 0.5, 0))
	b.rbox(Vector3(x1 - x0 + 0.14, 0.07, t + 0.06), 0.015, 1, col, Vector3((x0 + x1) * 0.5, h + 0.03, 0))

## 登記門（互動式門板）：位於當前座標系中心位置
static func _door(c: Ctx, cx: float, w: float, h: float, hinge_left := true, glass_door := false) -> void:
	var pos := c.b.xf * Vector3(cx, 0, 0)
	var rot := c.b.xf.basis.get_euler().y
	c.doors.append({"pos": pos, "rot": rot, "w": w, "h": h, "glass": glass_door})

static func _slab_roof_flat(c: Ctx, w: float, d: float, y: float, over := 0.5) -> void:
	var b := c.b
	b.use(Mats.m("concrete"))
	b.box(Vector3(w + over * 2, 0.22, d + over * 2), Color("#d6d4cf"), Vector3(0, y + 0.11, 0))
	c.collide(Vector3(0, y + 0.11, 0), Vector3(w + over * 2, 0.22, d + over * 2))
	b.use(Mats.m("roof_flat"))
	b.box(Vector3(w + over * 2 - 0.2, 0.05, d + over * 2 - 0.2), Color("#4a4d52"), Vector3(0, y + 0.245, 0))
	# 女兒牆
	b.use(Mats.m("concrete"))
	for sz in [-1, 1]:
		b.box(Vector3(w + over * 2, 0.35, 0.12), Color("#e0ded8"), Vector3(0, y + 0.37, sz * (d * 0.5 + over - 0.06)))
	for sx in [-1, 1]:
		b.box(Vector3(0.12, 0.35, d + over * 2 - 0.24), Color("#e0ded8"), Vector3(sx * (w * 0.5 + over - 0.06), y + 0.37, 0))

static func _floor(c: Ctx, w: float, d: float, y: float, mat := "wood_light", col := Color.WHITE) -> void:
	c.b.use(Mats.m(mat))
	c.b.box(Vector3(w, 0.15, d), col, Vector3(0, y - 0.075, 0), Vector2(w / 2.5, d / 2.5))
	c.collide(Vector3(0, y - 0.075, 0), Vector3(w, 0.15, d))

static func _pipe(c: Ctx, p0: Vector3, p1: Vector3, r := 0.05, col := Color("#7a7d80")) -> void:
	c.b.use(Mats.m("metal_dull"))
	c.b.tube(PackedVector3Array([p0, p1]), PackedFloat32Array([r, r]), 8, col, col, true)

static func _lamp_wall(c: Ctx, p: Vector3, dir_out: Vector3) -> void:
	var b := c.b
	b.use(Mats.m("metal"))
	b.rbox(Vector3(0.1, 0.18, 0.05), 0.02, 1, Color("#2a2c30"), p)
	b.use(Mats.m("lamp"))
	b.blob(p + dir_out * 0.1, Vector3(0.07, 0.09, 0.07), 5, 8, 0.0, 1.0, Color.WHITE)
	c.lights.append(c.b.xf * (p + dir_out * 0.2))

# ---------------- 現代住宅 ----------------
static func _modern_house(c: Ctx, v: int) -> Vector3:
	var b := c.b
	var W := 10.0
	var D := 8.0
	var H1 := 3.0
	var t := 0.25
	var plaster := Color("#f4f2ec") if v % 2 == 0 else Color("#cfd3d6")
	# 基座與地板
	b.use(Mats.m("concrete"))
	b.box(Vector3(W + 0.6, 0.3, D + 0.6), Color("#bdbbb6"), Vector3(0, 0.15, 0))
	c.collide(Vector3(0, 0.15, 0), Vector3(W + 0.6, 0.3, D + 0.6))
	_floor(c, W - 0.2, D - 0.2, 0.31)
	# 1F 牆（前 +z, 後 -z, 左 -x, 右 +x）
	var base_y := 0.3
	var front_w := [Vector4(1.2, 2.3, 0.0, 2.2), Vector4(4.2, 9.2, 0.35, 2.75)]
	b.pushv(Vector3(-W * 0.5, base_y, D * 0.5 - t * 0.5))
	_wall(c, Mats.m("plaster"), plaster, W, H1, t, front_w)
	_door_frame(c, 1.2, 2.3, 2.2, t)
	_door(c, 1.75, 1.1, 2.2)
	_window(c, 4.2, 9.2, 0.35, 2.75, t, Color("#2c2f33"), true, "glass", false)
	b.pop()
	b.pushv(Vector3(W * 0.5, base_y, -D * 0.5 + t * 0.5), Vector3(0, 180, 0))
	_wall(c, Mats.m("plaster"), plaster, W, H1, t, [Vector4(2.0, 6.0, 0.9, 2.5)])
	_window(c, 2.0, 6.0, 0.9, 2.5, t, Color("#2c2f33"))
	b.pop()
	b.pushv(Vector3(-W * 0.5 + t * 0.5, base_y, -D * 0.5), Vector3(0, -90, 0))
	_wall(c, Mats.m("wood_light"), Color(0.95, 0.9, 0.85), D, H1, t, [Vector4(2.5, 4.7, 0.9, 2.3)], Vector2(2, 1))
	_window(c, 2.5, 4.7, 0.9, 2.3, t, Color("#f4f2ee"))
	b.pop()
	b.pushv(Vector3(W * 0.5 - t * 0.5, base_y, D * 0.5), Vector3(0, 90, 0))
	_wall(c, Mats.m("plaster"), plaster, D, H1, t, [Vector4(2.0, 5.0, 0.9, 2.3)])
	_window(c, 2.0, 5.0, 0.9, 2.3, t, Color("#f4f2ee"))
	b.pop()
	# 樓板（留樓梯洞：x 方向 -4.7..-3.5, z 方向 -3..1）
	var fy := base_y + H1
	b.use(Mats.m("concrete"))
	var slab_c := Color("#cfcdc8")
	b.box(Vector3(W, 0.2, D - 4.2), slab_c, Vector3(0, fy + 0.1, -D * 0.5 + (D - 4.2) * 0.5 + 0.0))   # 後段
	b.box(Vector3(W - 1.6, 0.2, 4.2), slab_c, Vector3(0.8, fy + 0.1, D * 0.5 - 2.1))
	c.collide(Vector3(0, fy + 0.1, -D * 0.5 + (D - 4.2) * 0.5), Vector3(W, 0.2, D - 4.2))
	c.collide(Vector3(0.8, fy + 0.1, D * 0.5 - 2.1), Vector3(W - 1.6, 0.2, 4.2))
	# 樓梯（左側貼牆，沿 +z 往 -z 上升）
	var sx := -W * 0.5 + 0.9
	var steps := 16
	var rise := (H1 + 0.2) / steps
	b.use(Mats.m("wood_light"))
	for k in steps:
		var z := D * 0.5 - 0.5 - k * 0.24
		b.rbox(Vector3(1.1, 0.06, 0.26), 0.02, 1, Color.WHITE, Vector3(sx, base_y + (k + 1) * rise - 0.03, z))
		b.rbox(Vector3(1.1, rise, 0.03), 0.005, 1, Color(0.8, 0.78, 0.74), Vector3(sx, base_y + (k + 0.5) * rise, z + 0.12))
	# 樓梯碰撞（斜坡）
	var ang := atan2(rise, 0.24)
	var ramp_len := sqrt(pow(0.24 * steps, 2) + pow(rise * steps, 2))
	b.use(Mats.m("metal"))
	var rail_a := Vector3(sx + 0.55, base_y + 0.95, D * 0.5 - 0.5)
	var rail_b := Vector3(sx + 0.55, base_y + 0.95 + rise * steps, D * 0.5 - 0.5 - 0.24 * steps)
	b.tube(PackedVector3Array([rail_a, rail_b]), PackedFloat32Array([0.025, 0.025]), 6, Color("#2c2f33"))
	c.colliders.append([b.xf * Transform3D(Basis(Vector3.RIGHT, -ang), Vector3(sx, base_y + rise * steps * 0.5, D * 0.5 - 0.5 - 0.24 * steps * 0.5)), Vector3(1.1, 0.1, ramp_len)])
	# 2F（較小的盒體，向後退，留前方露台）
	var W2 := 7.0
	var D2 := 5.2
	var z2 := -D * 0.5 + D2 * 0.5 + 0.1
	var x2 := -W * 0.5 + W2 * 0.5 + 0.1
	var H2 := 2.9
	var y2 := fy + 0.2
	b.pushv(Vector3(x2 - W2 * 0.5, y2, z2 + D2 * 0.5 - t * 0.5))
	_wall(c, Mats.m("wood_light"), Color(0.95, 0.9, 0.85), W2, H2, t, [Vector4(0.6, 6.4, 0.0, 2.6)], Vector2(2, 1))
	_window(c, 0.6, 6.4, 0.0, 2.6, t, Color("#2c2f33"), true, "glass", false)
	b.pop()
	b.pushv(Vector3(x2 + W2 * 0.5, y2, z2 - D2 * 0.5 + t * 0.5), Vector3(0, 180, 0))
	_wall(c, Mats.m("plaster"), plaster, W2, H2, t, [Vector4(2.0, 5.0, 0.9, 2.2)])
	_window(c, 2.0, 5.0, 0.9, 2.2, t)
	b.pop()
	b.pushv(Vector3(x2 - W2 * 0.5 + t * 0.5, y2, z2 - D2 * 0.5), Vector3(0, -90, 0))
	_wall(c, Mats.m("plaster"), plaster, D2, H2, t, [Vector4(1.5, 3.7, 0.9, 2.2)])
	_window(c, 1.5, 3.7, 0.9, 2.2, t)
	b.pop()
	b.pushv(Vector3(x2 + W2 * 0.5 - t * 0.5, y2, z2 + D2 * 0.5), Vector3(0, 90, 0))
	_wall(c, Mats.m("plaster"), plaster, D2, H2, t, [Vector4(1.5, 3.7, 0.9, 2.2)])
	_window(c, 1.5, 3.7, 0.9, 2.2, t)
	b.pop()
	# 2F 地板與屋頂
	b.use(Mats.m("wood_light"))
	b.box(Vector3(W2 - 0.4, 0.04, D2 - 0.4), Color.WHITE, Vector3(x2, y2 + 0.02, z2), Vector2(3, 2))
	b.pushv(Vector3(x2, y2 + H2, z2))
	_slab_roof_flat(c, W2, D2, 0.0, 0.45)
	b.pop()
	# 露台護欄（玻璃 + 鋼柱）
	var terr_y := fy + 0.2
	b.use(Mats.m("roof_flat"))
	b.box(Vector3(W, 0.05, D * 0.5 - 1.3), Color("#7d7f83"), Vector3(0, terr_y + 0.02, D * 0.5 - (D * 0.5 - 1.3) * 0.5), Vector2(3, 2))
	b.use(Mats.m("metal"))
	for k in 6:
		var xx := -W * 0.5 + 0.1 + k * (W - 0.2) / 5.0
		b.rbox(Vector3(0.05, 1.05, 0.05), 0.012, 1, Color("#2c2f33"), Vector3(xx, terr_y + 0.55, D * 0.5 - 0.1))
	b.use(Mats.m("glass"))
	b.box(Vector3(W - 0.3, 0.95, 0.025), Color.WHITE, Vector3(0, terr_y + 0.55, D * 0.5 - 0.1))
	b.use(Mats.m("metal"))
	b.rbox(Vector3(W - 0.1, 0.05, 0.07), 0.015, 1, Color("#2c2f33"), Vector3(0, terr_y + 1.05, D * 0.5 - 0.1))
	c.collide(Vector3(0, terr_y + 0.5, D * 0.5 - 0.1), Vector3(W, 1.0, 0.1))
	# 屋簷/雨遮（入口）
	b.use(Mats.m("concrete"))
	b.box(Vector3(2.6, 0.12, 1.4), Color("#cfcdc8"), Vector3(-W * 0.5 + 1.75, base_y + 2.55, D * 0.5 + 0.55))
	c.collide(Vector3(-W * 0.5 + 1.75, base_y + 2.55, D * 0.5 + 0.55), Vector3(2.6, 0.12, 1.4))
	# 前階
	b.use(Mats.m("stone"))
	b.rbox(Vector3(2.6, 0.14, 1.0), 0.03, 1, Color.WHITE, Vector3(-W * 0.5 + 1.75, 0.07, D * 0.5 + 0.85))
	# 排水管、壁燈、門把
	_pipe(c, Vector3(W * 0.5 - 0.05, fy + 3.0, D * 0.5 - 0.1), Vector3(W * 0.5 - 0.05, 0.3, D * 0.5 - 0.1))
	_lamp_wall(c, Vector3(-W * 0.5 + 0.5, base_y + 2.0, D * 0.5 + 0.05), Vector3(0, 0, 1))
	_lamp_wall(c, Vector3(-W * 0.5 + 3.0, base_y + 2.0, D * 0.5 + 0.05), Vector3(0, 0, 1))
	# 內部家具
	c.furniture.append({"kind": "sofa", "variant": v, "pos": Vector3(2.2, 0.31, -1.0), "rot": 180.0})
	c.furniture.append({"kind": "tv_stand", "variant": 0, "pos": Vector3(2.2, 0.31, -3.4), "rot": 0.0})
	c.furniture.append({"kind": "rug", "variant": v, "pos": Vector3(2.2, 0.32, -2.0), "rot": 0.0})
	c.furniture.append({"kind": "table_wood", "variant": 0, "pos": Vector3(2.4, 0.31, 1.3), "rot": 0.0})
	for k in 4:
		c.furniture.append({"kind": "chair", "variant": k % 3, "pos": Vector3(2.4 + (k % 2) * 1.0 - 0.5, 0.31, 1.3 + (-1 if k < 2 else 1) * 0.7), "rot": 0.0 if k < 2 else 180.0})
	c.furniture.append({"kind": "bed", "variant": v, "pos": Vector3(x2 + 1.6, y2 + 0.04, z2 - 1.3), "rot": 0.0})
	c.furniture.append({"kind": "bedside", "variant": 0, "pos": Vector3(x2 + 0.5, y2 + 0.04, z2 - 2.2), "rot": 0.0})
	c.furniture.append({"kind": "wardrobe", "variant": 1, "pos": Vector3(x2 + 2.7, y2 + 0.04, z2 + 1.6), "rot": 180.0})
	c.furniture.append({"kind": "plant_pot", "variant": 0, "pos": Vector3(4.3, 0.31, 3.2), "rot": 0.0})
	c.furniture.append({"kind": "floor_lamp", "variant": 0, "pos": Vector3(0.3, 0.31, -2.8), "rot": 0.0})
	return Vector3(W + 1.0, 7.0, D + 1.0)

# ---------------- 鄉村住宅 ----------------
static func _gable_roof(c: Ctx, w: float, d: float, y: float, rise: float, over: float, mat: String, col: Color) -> void:
	var b := c.b
	var hw := d * 0.5 + over
	var drop := over * rise / (d * 0.5)
	var total := rise + drop
	var a := atan2(total, hw)
	var L := sqrt(hw * hw + total * total)
	b.use(Mats.m(mat))
	for sz in [-1, 1]:
		b.push(Transform3D(Basis(Vector3.RIGHT, sz * a), Vector3(0, y + (rise - drop) * 0.5, sz * hw * 0.5)))
		b.box(Vector3(w + over * 2, 0.14, L + 0.05), col, Vector3.ZERO, Vector2(w / 2.0, L / 2.0))
		b.pop()
	b.use(Mats.m("plaster"))
	for sx in [-1, 1]:
		b.tri(Vector3(sx * w * 0.5, y, -d * 0.5), Vector3(sx * w * 0.5, y, d * 0.5), Vector3(sx * w * 0.5, y + rise, 0), Color("#e6d9bb"))
		b.tri(Vector3(sx * w * 0.5, y, d * 0.5), Vector3(sx * w * 0.5, y, -d * 0.5), Vector3(sx * w * 0.5, y + rise, 0), Color("#e6d9bb"))
	b.use(Mats.m("roof_tile"))
	b.rbox(Vector3(w + over * 2 + 0.1, 0.14, 0.4), 0.05, 1, Color("#7a3e2b"), Vector3(0, y + rise + 0.0, 0))

static func _country_house(c: Ctx, v: int) -> Vector3:
	var b := c.b
	var W := 9.0
	var D := 7.0
	var H := 2.9
	var t := 0.28
	var wall := Color("#ecdcb0") if v % 2 == 0 else Color("#e6d2b8")
	b.use(Mats.m("stone"))
	b.box(Vector3(W + 0.4, 0.5, D + 0.4), Color("#a8a39a"), Vector3(0, 0.25, 0))
	c.collide(Vector3(0, 0.25, 0), Vector3(W + 0.4, 0.5, D + 0.4))
	_floor(c, W - 0.3, D - 0.3, 0.51)
	var by := 0.5
	b.pushv(Vector3(-W * 0.5, by, D * 0.5 - t * 0.5))
	_wall(c, Mats.m("plaster"), wall, W, H, t, [Vector4(1.0, 2.1, 0.0, 2.2), Vector4(3.2, 4.8, 0.9, 2.3), Vector4(6.0, 7.6, 0.9, 2.3)])
	_door_frame(c, 1.0, 2.1, 2.2, t, Color("#5a3a22"))
	_door(c, 1.55, 1.1, 2.2)
	for xr in [Vector2(3.2, 4.8), Vector2(6.0, 7.6)]:
		_window(c, xr.x, xr.y, 0.9, 2.3, t, Color("#6a4a30"))
		# 百葉窗
		b.use(Mats.m("wood_light"))
		for sx in [-1, 1]:
			var sxp: float = xr.x - 0.35 if sx < 0 else xr.y + 0.35
			b.rbox(Vector3(0.6, 1.4, 0.04), 0.01, 1, Color("#7a9a6a"), Vector3(sxp, 1.6, 0.18))
		# 花箱
		b.rbox(Vector3(1.8, 0.2, 0.28), 0.03, 1, Color("#7a5230"), Vector3((xr.x + xr.y) * 0.5, 0.75, 0.25))
		b.use(Mats.m("plant"))
		for k in 6:
			b.blob(Vector3(xr.x + 0.1 + k * 0.28, 0.9, 0.25), Vector3(0.1, 0.1, 0.1), 3, 6, 0.3, 2.0, Color("#3d7a35") if k % 2 == 0 else Color("#e0507a"))
	b.pop()
	b.pushv(Vector3(W * 0.5, by, -D * 0.5 + t * 0.5), Vector3(0, 180, 0))
	_wall(c, Mats.m("plaster"), wall, W, H, t, [Vector4(3.5, 5.5, 0.9, 2.3)])
	_window(c, 3.5, 5.5, 0.9, 2.3, t, Color("#6a4a30"))
	b.pop()
	for side in [-1, 1]:
		b.pushv(Vector3(side * (W * 0.5 - t * 0.5), by, 0) + Vector3(0, 0, -D * 0.5 if side < 0 else D * 0.5), Vector3(0, -90 if side < 0 else 90, 0))
		_wall(c, Mats.m("plaster"), wall, D, H, t, [Vector4(2.5, 4.5, 0.9, 2.3)])
		_window(c, 2.5, 4.5, 0.9, 2.3, t, Color("#6a4a30"))
		b.pop()
	# 閣樓底板（天花板）
	b.use(Mats.m("wood_dark"))
	b.box(Vector3(W, 0.16, D), Color("#c9b79a"), Vector3(0, by + H + 0.08, 0), Vector2(3, 3))
	c.collide(Vector3(0, by + H + 0.08, 0), Vector3(W, 0.16, D))
	# 屋頂（人字）
	b.pushv(Vector3(0, by + H + 0.16, 0))
	_gable_roof(c, W, D, 0.0, 2.6, 0.7, "roof_tile", Color("#ffffff"))
	b.pop()
	# 煙囪（石）
	b.use(Mats.m("stone"))
	b.pushv(Vector3(2.5, by + H + 0.1, -1.4))
	b.box(Vector3(0.8, 4.2, 0.8), Color("#a8a39a"), Vector3(0, 1.8, 0))
	b.rbox(Vector3(1.0, 0.18, 1.0), 0.04, 1, Color("#8a857c"), Vector3(0, 3.95, 0))
	b.pop()
	# 門廊
	b.use(Mats.m("wood_light"))
	b.rbox(Vector3(2.8, 0.14, 1.8), 0.03, 1, Color.WHITE, Vector3(-W * 0.5 + 1.55, 0.43, D * 0.5 + 0.9))
	c.collide(Vector3(-W * 0.5 + 1.55, 0.43, D * 0.5 + 0.9), Vector3(2.8, 0.14, 1.8))
	for sx in [-1, 1]:
		b.rbox(Vector3(0.16, 2.3, 0.16), 0.04, 1, Color("#f2ece0"), Vector3(-W * 0.5 + 1.55 + sx * 1.25, 1.65, D * 0.5 + 1.65))
	b.pushv(Vector3(-W * 0.5 + 1.55, by + 2.7, D * 0.5 + 0.95), Vector3(0, 0, 0))
	b.use(Mats.m("roof_tile"))
	b.push(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(14)), Vector3.ZERO))
	b.box(Vector3(3.2, 0.1, 2.2), Color("#ffffff"), Vector3.ZERO, Vector2(2, 1))
	b.pop()
	b.pop()
	_lamp_wall(c, Vector3(-W * 0.5 + 2.6, by + 2.0, D * 0.5 + 0.03), Vector3(0, 0, 1))
	_pipe(c, Vector3(W * 0.5 - 0.05, by + H + 0.2, D * 0.5 + 0.2), Vector3(W * 0.5 - 0.05, 0.5, D * 0.5 + 0.2), 0.04, Color("#5c5f63"))
	c.furniture.append({"kind": "bed", "variant": 1, "pos": Vector3(3.0, 0.5, -2.2), "rot": 0.0})
	c.furniture.append({"kind": "bedside", "variant": 0, "pos": Vector3(1.7, 0.5, -3.0), "rot": 0.0})
	c.furniture.append({"kind": "sofa", "variant": 3, "pos": Vector3(-2.5, 0.5, -2.8), "rot": 0.0})
	c.furniture.append({"kind": "table_wood", "variant": 1, "pos": Vector3(-2.0, 0.5, 0.0), "rot": 0.0})
	c.furniture.append({"kind": "chair", "variant": 0, "pos": Vector3(-2.0, 0.5, 0.9), "rot": 180.0})
	c.furniture.append({"kind": "chair", "variant": 0, "pos": Vector3(-2.0, 0.5, -0.9), "rot": 0.0})
	c.furniture.append({"kind": "wardrobe", "variant": 0, "pos": Vector3(3.6, 0.5, 0.8), "rot": -90.0})
	c.furniture.append({"kind": "bookshelf", "variant": 0, "pos": Vector3(0.0, 0.5, -3.2), "rot": 0.0})
	c.furniture.append({"kind": "chest", "variant": 0, "pos": Vector3(0.5, 0.5, 2.8), "rot": 180.0})
	c.furniture.append({"kind": "rug", "variant": 2, "pos": Vector3(-2.0, 0.52, -0.1), "rot": 0.0})
	return Vector3(W + 3.0, 6.5, D + 3.0)

# ---------------- 商店 ----------------
static func _shop(c: Ctx, v: int) -> Vector3:
	var b := c.b
	var W := 12.0
	var D := 9.0
	var H := 3.6
	var t := 0.3
	var wc: Color = [Color("#e9efe6"), Color("#f2e6d0"), Color("#dde6ee")][v % 3]
	b.use(Mats.m("concrete"))
	b.box(Vector3(W + 0.4, 0.3, D + 0.4), Color("#b8b6b0"), Vector3(0, 0.15, 0))
	c.collide(Vector3(0, 0.15, 0), Vector3(W + 0.4, 0.3, D + 0.4))
	_floor(c, W - 0.3, D - 0.3, 0.31, "stone", Color("#e6e1d6"))
	var by := 0.3
	b.pushv(Vector3(-W * 0.5, by, D * 0.5 - t * 0.5))
	_wall(c, Mats.m("plaster"), wc, W, H, t, [Vector4(0.8, 4.4, 0.4, 3.0), Vector4(4.9, 6.9, 0.0, 2.7), Vector4(7.4, 11.2, 0.4, 3.0)])
	_window(c, 0.8, 4.4, 0.4, 3.0, t, Color("#303236"), true, "glass", false)
	_window(c, 7.4, 11.2, 0.4, 3.0, t, Color("#303236"), true, "glass", false)
	_door_frame(c, 4.9, 6.9, 2.7, t, Color("#303236"))
	_door(c, 5.9, 2.0, 2.7, true, true)
	b.pop()
	b.pushv(Vector3(W * 0.5, by, -D * 0.5 + t * 0.5), Vector3(0, 180, 0))
	_wall(c, Mats.m("plaster"), wc, W, H, t, [Vector4(5.0, 7.0, 0.0, 2.3)])
	b.pop()
	for side in [-1, 1]:
		b.pushv(Vector3(side * (W * 0.5 - t * 0.5), by, -D * 0.5 if side < 0 else D * 0.5), Vector3(0, -90 if side < 0 else 90, 0))
		_wall(c, Mats.m("plaster"), wc, D, H, t, [Vector4(3.0, 5.0, 1.0, 2.6)])
		_window(c, 3.0, 5.0, 1.0, 2.6, t, Color("#303236"))
		b.pop()
	_slab_roof_flat(c, W, D, by + H, 0.4)
	# 招牌板與文字
	b.use(Mats.m("sign"))
	b.rbox(Vector3(7.0, 1.0, 0.18), 0.05, 2, Color("#2f4f6f") if v % 2 == 0 else Color("#7a2f2f"), Vector3(0, by + H - 0.1, D * 0.5 + 0.2))
	c.labels.append({"text": ["商店", "雜貨店", "麵包店"][v % 3], "pos": Vector3(0, by + H - 0.1, D * 0.5 + 0.31), "rot": 0.0, "size": 0.7, "color": Color("#fff4d0")})
	# 條紋遮陽篷
	for k in 12:
		var cc := Color("#d9433a") if k % 2 == 0 else Color("#f6f1e4")
		b.push(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-22)), Vector3(-W * 0.5 + 0.5 + k * (W - 1.0) / 11.0, by + 3.0, D * 0.5 + 0.8)))
		b.box(Vector3((W - 1.0) / 11.0 + 0.01, 0.05, 1.7), cc, Vector3.ZERO)
		b.pop()
	b.use(Mats.m("metal"))
	for sx in [-1, 1]:
		b.rbox(Vector3(0.05, 0.05, 1.7), 0.01, 1, Color("#2c2f33"), Vector3(sx * (W * 0.5 - 0.5), by + 2.9, D * 0.5 + 0.8))
	# 商品展示（窗邊）
	b.use(Mats.m("sign"))
	for k in 5:
		b.rbox(Vector3(0.5, 0.3, 0.4), 0.05, 2, [Color("#e85d4a"), Color("#f0b429"), Color("#58b368"), Color("#4a90d9"), Color("#c96fd0")][k], Vector3(-W * 0.5 + 1.4 + k * 0.6, 0.9, D * 0.5 - 1.2))
	_lamp_wall(c, Vector3(-W * 0.5 + 0.5, by + 3.2, D * 0.5 + 0.05), Vector3(0, 0, 1))
	_lamp_wall(c, Vector3(W * 0.5 - 0.5, by + 3.2, D * 0.5 + 0.05), Vector3(0, 0, 1))
	c.furniture.append({"kind": "counter", "variant": 0, "pos": Vector3(3.0, 0.31, 1.0), "rot": 0.0})
	for k in 3:
		c.furniture.append({"kind": "shelf_shop", "variant": 0, "pos": Vector3(-3.5 + k * 2.2, 0.31, -2.0), "rot": 0.0})
	for k in 2:
		c.furniture.append({"kind": "shelf_shop", "variant": 0, "pos": Vector3(-3.5 + k * 2.4, 0.31, 1.0), "rot": 180.0})
	c.furniture.append({"kind": "crate", "variant": 0, "pos": Vector3(4.8, 0.31, -3.5), "rot": 20.0})
	c.furniture.append({"kind": "crate", "variant": 0, "pos": Vector3(5.5, 0.31, -3.4), "rot": -5.0})
	return Vector3(W + 2.0, 6.0, D + 3.0)

# ---------------- 餐廳 ----------------
static func _restaurant(c: Ctx, v: int) -> Vector3:
	var b := c.b
	var W := 14.0
	var D := 10.0
	var H := 3.8
	var t := 0.3
	b.use(Mats.m("concrete"))
	b.box(Vector3(W + 0.4, 0.3, D + 0.4), Color("#b8b6b0"), Vector3(0, 0.15, 0))
	c.collide(Vector3(0, 0.15, 0), Vector3(W + 0.4, 0.3, D + 0.4))
	_floor(c, W - 0.3, D - 0.3, 0.31, "wood_dark", Color(0.95, 0.9, 0.85))
	var by := 0.3
	b.pushv(Vector3(-W * 0.5, by, D * 0.5 - t * 0.5))
	_wall(c, Mats.m("brick"), Color.WHITE, W, H, t, [Vector4(1.0, 5.4, 0.0, 3.0), Vector4(6.2, 8.2, 0.0, 2.7), Vector4(9.0, 13.0, 0.5, 3.0)], Vector2(1, 1))
	_window(c, 1.0, 5.4, 0.0, 3.0, t, Color("#2a2a2a"), true, "glass", false)
	_window(c, 9.0, 13.0, 0.5, 3.0, t, Color("#2a2a2a"), true, "glass", false)
	_door_frame(c, 6.2, 8.2, 2.7, t, Color("#2a2a2a"))
	_door(c, 7.2, 2.0, 2.7, true, true)
	b.pop()
	b.pushv(Vector3(W * 0.5, by, -D * 0.5 + t * 0.5), Vector3(0, 180, 0))
	_wall(c, Mats.m("brick"), Color.WHITE, W, H, t, [Vector4(5.5, 7.5, 0.0, 2.3)])
	b.pop()
	for side in [-1, 1]:
		b.pushv(Vector3(side * (W * 0.5 - t * 0.5), by, -D * 0.5 if side < 0 else D * 0.5), Vector3(0, -90 if side < 0 else 90, 0))
		_wall(c, Mats.m("brick"), Color.WHITE, D, H, t, [Vector4(2.5, 6.5, 0.6, 2.8)])
		_window(c, 2.5, 6.5, 0.6, 2.8, t, Color("#2a2a2a"))
		b.pop()
	_slab_roof_flat(c, W, D, by + H, 0.5)
	b.use(Mats.m("sign"))
	b.rbox(Vector3(6.0, 1.1, 0.2), 0.06, 2, Color("#1f2a26"), Vector3(0, by + H + 0.9, D * 0.5 - 0.2))
	c.labels.append({"text": "星月餐廳", "pos": Vector3(0, by + H + 0.9, D * 0.5 - 0.08), "rot": 0.0, "size": 0.75, "color": Color("#ffd98a")})
	# 戶外座位與傘
	for k in 4:
		var px := -4.5 + k * 3.0
		var pz := D * 0.5 + 2.6
		b.use(Mats.m("metal"))
		b.cylinder(0.02, 0.02, 2.3, 6, Color("#555"), false)
		b.pushv(Vector3(px, 0.3, pz))
		b.cylinder(0.025, 0.025, 2.3, 6, Color("#4a4a4a"))
		b.use(Mats.m("fabric"))
		b.pushv(Vector3(0, 2.1, 0))
		b.lathe([Vector2(0, 0.35), Vector2(0.6, 0.18), Vector2(1.25, 0.0), Vector2(1.3, -0.08), Vector2(0.0, 0.2)], 12, Color("#e8c07a") if k % 2 == 0 else Color("#b84a3a"))
		b.pop()
		b.pop()
		c.furniture.append({"kind": "table_wood", "variant": 0, "pos": Vector3(px, 0.3, pz), "rot": 0.0, "scale": 0.55})
		for q in 2:
			c.furniture.append({"kind": "chair", "variant": 0, "pos": Vector3(px - 0.55 + q * 1.1, 0.3, pz + 0.05), "rot": 90.0 if q == 0 else -90.0})
	b.use(Mats.m("wood_light"))
	b.box(Vector3(W + 1.0, 0.1, 4.6), Color("#d9b27a"), Vector3(0, 0.25, D * 0.5 + 2.4), Vector2(6, 2))
	c.collide(Vector3(0, 0.25, D * 0.5 + 2.4), Vector3(W + 1.0, 0.1, 4.6))
	# 串燈
	for k in 3:
		var x0 := -6.0 + k * 4.0
		b.use(Mats.m("rubber"))
		var path := PackedVector3Array()
		for q in 9:
			var tq := q / 8.0
			path.append(Vector3(x0 + tq * 4.0, by + 3.4 - sin(tq * PI) * 0.35, D * 0.5 + 3.8))
		b.tube(path, PackedFloat32Array([0.01, 0.01]), 4, Color("#1a1a1a"))
		b.use(Mats.m("lamp"))
		for q in range(1, 8):
			b.blob(path[q] + Vector3(0, -0.07, 0), Vector3(0.05, 0.06, 0.05), 3, 6, 0.0, 1.0, Color.WHITE)
		c.lights.append(c.b.xf * path[4])
	for k in 5:
		c.furniture.append({"kind": "table_wood", "variant": 1, "pos": Vector3(-5.0 + k * 2.5, 0.31, 0.5 + (k % 2) * 2.0 - 1.0), "rot": 0.0, "scale": 0.75})
	c.furniture.append({"kind": "counter", "variant": 0, "pos": Vector3(4.0, 0.31, -3.5), "rot": 0.0})
	c.furniture.append({"kind": "plant_pot", "variant": 0, "pos": Vector3(-6.2, 0.31, 3.8), "rot": 0.0})
	return Vector3(W + 2.0, 7.0, D + 6.0)

# ---------------- 廢棄工廠 ----------------
static func _factory(c: Ctx, v: int) -> Vector3:
	var b := c.b
	var W := 24.0
	var D := 16.0
	var H := 8.0
	var t := 0.4
	b.use(Mats.m("concrete"))
	b.box(Vector3(W + 0.6, 0.4, D + 0.6), Color("#8a8a86"), Vector3(0, 0.2, 0))
	c.collide(Vector3(0, 0.2, 0), Vector3(W + 0.6, 0.4, D + 0.6))
	_floor(c, W - 0.4, D - 0.4, 0.41, "concrete", Color("#9a9a96"))
	var by := 0.4
	# 前牆：大型捲門口 + 破窗
	b.pushv(Vector3(-W * 0.5, by, D * 0.5 - t * 0.5))
	var front_ops := [Vector4(9.0, 15.0, 0.0, 5.2), Vector4(1.5, 3.5, 4.5, 6.5), Vector4(4.5, 6.5, 4.5, 6.5), Vector4(17.5, 19.5, 4.5, 6.5), Vector4(20.5, 22.5, 4.5, 6.5)]
	_wall(c, Mats.m("concrete"), Color("#b4b2ac"), W, H, t, front_ops, Vector2(4, 2))
	# 破窗：部分有框、部分缺玻璃
	b.use(Mats.m("metal_dull"))
	for k in front_ops.size() - 1:
		var o: Vector4 = front_ops[k + 1]
		b.rbox(Vector3(o.y - o.x, 0.07, 0.1), 0.01, 1, Color("#4a3a30"), Vector3((o.x + o.y) * 0.5, o.z, 0))
		b.rbox(Vector3(0.07, o.w - o.z, 0.1), 0.01, 1, Color("#4a3a30"), Vector3(o.x, (o.z + o.w) * 0.5, 0))
		b.rbox(Vector3(0.07, o.w - o.z, 0.1), 0.01, 1, Color("#4a3a30"), Vector3(o.y, (o.z + o.w) * 0.5, 0))
		b.rbox(Vector3(o.y - o.x, 0.06, 0.08), 0.01, 1, Color("#4a3a30"), Vector3((o.x + o.y) * 0.5, (o.z + o.w) * 0.5, 0))
		if k % 2 == 0:
			b.use(Mats.m("glass"))
			b.push(Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(0)), Vector3.ZERO))
			b.tri(Vector3(o.x + 0.05, o.z + 0.05, 0), Vector3(o.x + (o.y - o.x) * 0.6, o.z + 0.05, 0), Vector3(o.x + 0.05, o.w - 0.1, 0), Color.WHITE)
			b.tri(Vector3(o.x + (o.y - o.x) * 0.6, o.z + 0.05, 0), Vector3(o.x + 0.05, o.z + 0.05, 0), Vector3(o.x + 0.05, o.w - 0.1, 0), Color.WHITE)
			b.pop()
			b.use(Mats.m("metal_dull"))
	b.pop()
	_door(c, 0, 0, 0)
	c.doors.pop_back()
	# 捲門殘骸（半開）
	b.use(Mats.m("rust"))
	b.box(Vector3(6.0, 1.2, 0.1), Color("#c8a080"), Vector3(0, by + 5.6, D * 0.5 - 0.1), Vector2(3, 1))
	b.pushv(Vector3(-3.0, by + 1.0, D * 0.5 - 0.2), Vector3(-4, 0, 14))
	b.box(Vector3(2.0, 2.0, 0.06), Color("#a07a60"), Vector3.ZERO, Vector2(2, 2))
	b.pop()
	b.pushv(Vector3(W * 0.5, by, -D * 0.5 + t * 0.5), Vector3(0, 180, 0))
	_wall(c, Mats.m("concrete"), Color("#aaa8a2"), W, H, t, [Vector4(10.0, 12.0, 0.0, 3.0), Vector4(2.0, 5.0, 4.5, 6.5), Vector4(18.0, 21.0, 4.5, 6.5)], Vector2(4, 2))
	b.pop()
	for side in [-1, 1]:
		b.pushv(Vector3(side * (W * 0.5 - t * 0.5), by, -D * 0.5 if side < 0 else D * 0.5), Vector3(0, -90 if side < 0 else 90, 0))
		_wall(c, Mats.m("rust"), Color.WHITE, D, H, t, [Vector4(3.0, 5.0, 4.5, 6.5), Vector4(9.0, 11.0, 4.5, 6.5)], Vector2(3, 2))
		b.pop()
	# 鋸齒屋頂
	b.use(Mats.m("rust"))
	for k in 3:
		var x0 := -W * 0.5 + k * W / 3.0
		var wd := W / 3.0
		b.quad(Vector3(x0, by + H, D * 0.5 + 0.3), Vector3(x0 + wd, by + H + 2.5, D * 0.5 + 0.3), Vector3(x0 + wd, by + H + 2.5, -D * 0.5 - 0.3), Vector3(x0, by + H, -D * 0.5 - 0.3), Color.WHITE, Vector2(4, 4))
		b.quad(Vector3(x0, by + H, -D * 0.5 - 0.3), Vector3(x0 + wd, by + H + 2.5, -D * 0.5 - 0.3), Vector3(x0 + wd, by + H + 2.5, D * 0.5 + 0.3), Vector3(x0, by + H, D * 0.5 + 0.3), Color.WHITE, Vector2(4, 4))
		b.quad(Vector3(x0 + wd, by + H, D * 0.5 + 0.3), Vector3(x0 + wd, by + H + 2.5, D * 0.5 + 0.3), Vector3(x0 + wd, by + H + 2.5, -D * 0.5 - 0.3), Vector3(x0 + wd, by + H, -D * 0.5 - 0.3), Color("#8a7060"))
		b.quad(Vector3(x0 + wd, by + H, -D * 0.5 - 0.3), Vector3(x0 + wd, by + H + 2.5, -D * 0.5 - 0.3), Vector3(x0 + wd, by + H + 2.5, D * 0.5 + 0.3), Vector3(x0 + wd, by + H, D * 0.5 + 0.3), Color("#8a7060"))
	# 屋頂天花（供阻擋雨）
	b.use(Mats.m("rust"))
	b.box(Vector3(W, 0.2, D), Color("#8a7060"), Vector3(0, by + H + 0.1, 0), Vector2(4, 4))
	c.collide(Vector3(0, by + H + 0.1, 0), Vector3(W, 0.2, D))
	# 外部管線
	for k in 4:
		var px := -W * 0.5 + 2.0 + k * 1.1
		_pipe(c, Vector3(px, by + 0.3, D * 0.5 + 0.35), Vector3(px, by + H - 0.5, D * 0.5 + 0.35), 0.11, Color("#8a5a3a"))
		_pipe(c, Vector3(px, by + H - 0.5, D * 0.5 + 0.35), Vector3(px + 1.6, by + H - 0.5, D * 0.5 + 0.35), 0.11, Color("#8a5a3a"))
	_pipe(c, Vector3(W * 0.5 + 0.4, by + 0.3, 0), Vector3(W * 0.5 + 0.4, by + H, 0), 0.2, Color("#6a6e72"))
	# 煙囪
	b.use(Mats.m("brick"))
	b.pushv(Vector3(W * 0.5 + 3.5, 0, -2.0))
	b.lathe([Vector2(1.5, 0), Vector2(1.45, 10), Vector2(1.1, 24), Vector2(1.0, 30), Vector2(1.2, 30.3), Vector2(0.9, 30.3)], 14, Color("#b08a70"), Color("#7a5a48"), 0.03)
	c.collide(Vector3(0, 15, 0), Vector3(2.8, 30, 2.8))
	b.use(Mats.m("rust"))
	for y in [6.0, 14.0, 22.0]:
		b.pushv(Vector3(0, y, 0)); b.lathe([Vector2(1.56 - y * 0.02, 0), Vector2(1.6 - y * 0.02, 0.15), Vector2(1.56 - y * 0.02, 0.3)], 14, Color.WHITE); b.pop()
	b.pop()
	# 儲罐
	b.use(Mats.m("rust"))
	for k in 2:
		b.pushv(Vector3(-W * 0.5 - 4.0, 0, -3.0 + k * 5.5))
		b.lathe([Vector2(0, 0), Vector2(2.2, 0), Vector2(2.2, 5.5), Vector2(1.6, 6.3), Vector2(0.0, 6.6)], 16, Color.WHITE)
		c.collide(Vector3(0, 3.0, 0), Vector3(4.4, 6, 4.4))
		b.pop()
		_pipe(c, Vector3(-W * 0.5 - 4.0, 5.0, -3.0 + k * 5.5), Vector3(-W * 0.5, 5.0, -3.0 + k * 5.5), 0.15, Color("#7a4a30"))
	# 殘骸與雜物
	b.use(Mats.m("rust"))
	for k in 6:
		b.pushv(Vector3(b.rng.randf_range(-8.0, 8.0), 0.45, b.rng.randf_range(-5.0, 5.0)), Vector3(b.rng.randf_range(-12, 12), b.rng.randf() * 360, b.rng.randf_range(-12, 12)))
		b.rbox(Vector3(b.rng.randf_range(0.6, 2.0), 0.15, b.rng.randf_range(0.6, 2.0)), 0.04, 1, Color(0.9, 0.8, 0.75))
		b.pop()
	b.use(Mats.m("concrete"))
	for k in 5:
		b.blob(Vector3(b.rng.randf_range(-9.0, 9.0), 0.5, b.rng.randf_range(-6.0, 6.0)), Vector3(b.rng.randf_range(0.4, 0.9), 0.25, b.rng.randf_range(0.4, 0.9)), 4, 7, 0.5, 2.0, Color("#8a8a86"), Color("#aaa8a2"), 0.3)
	# 內部：桶、箱、工作台
	for k in 6:
		c.furniture.append({"kind": "barrel" if k % 2 == 0 else "crate", "variant": 0, "pos": Vector3(-9.0 + k * 1.1, 0.41, -6.5), "rot": k * 30.0})
	c.furniture.append({"kind": "chest", "variant": 0, "pos": Vector3(8.0, 0.41, -6.0), "rot": 0.0})
	return Vector3(W + 10.0, 31.0, D + 2.0)

# ---------------- 摩天大樓 ----------------
static func _tower(c: Ctx, v: int) -> Vector3:
	var b := c.b
	var floors: int = [14, 22, 32, 18][v % 4]
	var W: float = [16.0, 20.0, 22.0, 18.0][v % 4]
	var D: float = [16.0, 18.0, 20.0, 18.0][v % 4]
	var fh := 3.6
	var H: float = floors * fh
	var tints := [Color("#9fbcd0"), Color("#b8c4cc"), Color("#7e9db3"), Color("#a8b8a8")]
	var tint: Color = tints[v % 4]
	b.use(Mats.m("concrete"))
	b.box(Vector3(W + 2.0, 1.0, D + 2.0), Color("#b8b6b0"), Vector3(0, 0.5, 0))
	b.use(Mats.m("tower"))
	var uvx := Vector2(W / 12.8, H / 14.4)
	var uvz := Vector2(D / 12.8, H / 14.4)
	b.quad(Vector3(-W * 0.5, 1, D * 0.5), Vector3(W * 0.5, 1, D * 0.5), Vector3(W * 0.5, H, D * 0.5), Vector3(-W * 0.5, H, D * 0.5), tint, uvx)
	b.quad(Vector3(W * 0.5, 1, -D * 0.5), Vector3(-W * 0.5, 1, -D * 0.5), Vector3(-W * 0.5, H, -D * 0.5), Vector3(W * 0.5, H, -D * 0.5), tint, uvx)
	b.quad(Vector3(W * 0.5, 1, D * 0.5), Vector3(W * 0.5, 1, -D * 0.5), Vector3(W * 0.5, H, -D * 0.5), Vector3(W * 0.5, H, D * 0.5), tint.darkened(0.08), uvz)
	b.quad(Vector3(-W * 0.5, 1, -D * 0.5), Vector3(-W * 0.5, 1, D * 0.5), Vector3(-W * 0.5, H, D * 0.5), Vector3(-W * 0.5, H, -D * 0.5), tint.darkened(0.08), uvz)
	c.collide(Vector3(0, H * 0.5, 0), Vector3(W, H, D))
	b.use(Mats.m("concrete"))
	b.box(Vector3(W + 0.6, 1.2, D + 0.6), Color("#d0cec8"), Vector3(0, H + 0.6, 0))
	b.use(Mats.m("metal"))
	b.rbox(Vector3(4.0, 3.0, 4.0), 0.2, 2, Color("#9a9ea4"), Vector3(-W * 0.2, H + 2.7, D * 0.1))
	b.cylinder(0.15, 0.1, 9.0, 8, Color("#c8c8c8"), true)
	b.pushv(Vector3(W * 0.25, H + 1.2, -D * 0.2)); b.cylinder(0.15, 0.08, 7.0, 8, Color("#c8c8c8")); b.pop()
	b.use(Mats.m("taillight"))
	b.pushv(Vector3(0, H + 9.0, 0)); b.blob(Vector3.ZERO, Vector3(0.25, 0.25, 0.25), 4, 8, 0.0, 1.0, Color.WHITE); b.pop()
	# 大廳玻璃入口與雨遮
	b.use(Mats.m("glass"))
	b.box(Vector3(6.0, 3.6, 0.1), Color.WHITE, Vector3(0, 2.8, D * 0.5 + 0.05))
	b.use(Mats.m("concrete"))
	b.box(Vector3(8.0, 0.3, 3.0), Color("#c0beb8"), Vector3(0, 5.0, D * 0.5 + 1.5))
	for sx in [-1, 1]:
		b.rbox(Vector3(0.3, 4.0, 0.3), 0.06, 1, Color("#cfcdc8"), Vector3(sx * 3.7, 3.0, D * 0.5 + 2.7))
	return Vector3(W + 2, H + 10, D + 2)

# ---------------- 街道設施 ----------------
static func _street_lamp(c: Ctx) -> Vector3:
	var b := c.b
	b.use(Mats.m("metal"))
	b.lathe([Vector2(0.22, 0), Vector2(0.22, 0.3), Vector2(0.12, 0.45), Vector2(0.08, 0.6), Vector2(0.06, 6.5)], 10, Color("#2f3338"))
	b.tube(PackedVector3Array([Vector3(0, 6.4, 0), Vector3(0, 6.9, 0.0), Vector3(0.0, 7.1, 0.6), Vector3(0, 7.0, 1.3)]), PackedFloat32Array([0.06, 0.05, 0.045, 0.04]), 8, Color("#2f3338"))
	b.pushv(Vector3(0, 6.95, 1.5))
	b.rbox(Vector3(0.35, 0.1, 0.7), 0.04, 2, Color("#2f3338"), Vector3(0, 0.08, 0))
	b.use(Mats.m("lamp"))
	b.rbox(Vector3(0.28, 0.05, 0.55), 0.02, 1, Color.WHITE, Vector3(0, 0.0, 0))
	b.pop()
	c.collide(Vector3(0, 3.0, 0), Vector3(0.3, 6.0, 0.3))
	c.lights.append(Vector3(0, 6.8, 1.5))
	return Vector3(1, 7.2, 2)

static func _fence(c: Ctx, v: int) -> Vector3:
	var b := c.b
	b.use(Mats.m("wood_light") if v % 2 == 0 else Mats.m("metal_dull"))
	var n := 8
	for k in n:
		var x := -2.0 + (k + 0.5) * 0.5
		if v % 2 == 0:
			b.rbox(Vector3(0.09, 0.95, 0.025), 0.01, 1, Color(0.95, 0.92, 0.9), Vector3(x, 0.5, 0))
			b.tri(Vector3(x - 0.045, 0.975, 0.0125), Vector3(x + 0.045, 0.975, 0.0125), Vector3(x, 1.05, 0.0125), Color.WHITE)
		else:
			b.rbox(Vector3(0.025, 1.1, 0.025), 0.008, 1, Color("#3a3d42"), Vector3(x, 0.55, 0))
	for y in [0.3, 0.8]:
		b.rbox(Vector3(4.0, 0.05, 0.05), 0.01, 1, Color("#d8d0c4") if v % 2 == 0 else Color("#3a3d42"), Vector3(0, y, -0.03))
	for sx in [-1, 1]:
		b.rbox(Vector3(0.1, 1.15, 0.1), 0.02, 1, Color("#cfc6b6") if v % 2 == 0 else Color("#2a2d31"), Vector3(sx * 2.0, 0.58, 0))
	c.collide(Vector3(0, 0.55, 0), Vector3(4.0, 1.1, 0.1))
	return Vector3(4, 1.2, 0.2)

static func _bin(c: Ctx) -> Vector3:
	var b := c.b
	b.use(Mats.m("metal_dull"))
	b.lathe([Vector2(0.0, 0), Vector2(0.24, 0), Vector2(0.28, 0.85), Vector2(0.3, 0.9), Vector2(0.0, 0.9)], 12, Color("#3a5a48"))
	b.use(Mats.m("plastic"))
	b.pushv(Vector3(0, 0.9, 0)); b.lathe([Vector2(0.31, 0), Vector2(0.28, 0.06), Vector2(0.0, 0.1)], 12, Color("#2a2c2e")); b.pop()
	c.collide(Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.6))
	return Vector3(0.6, 1, 0.6)

static func _signpost(c: Ctx) -> Vector3:
	var b := c.b
	b.use(Mats.m("wood_light"))
	b.rbox(Vector3(0.12, 2.0, 0.12), 0.03, 1, Color.WHITE, Vector3(0, 1.0, 0))
	for k in 2:
		b.pushv(Vector3(0.0, 1.7 - k * 0.4, 0.08), Vector3(0, 0, 0))
		b.rbox(Vector3(1.1, 0.3, 0.05), 0.02, 1, Color(0.9, 0.85, 0.8), Vector3(0.45 * (1 - k * 2), 0, 0))
		b.pop()
	c.collide(Vector3(0, 1.0, 0), Vector3(0.2, 2.0, 0.2))
	return Vector3(1, 2, 1)

static func _barn(c: Ctx) -> Vector3:
	var b := c.b
	var W := 10.0
	var D := 14.0
	var H := 4.5
	var t := 0.25
	b.use(Mats.m("stone"))
	b.box(Vector3(W + 0.3, 0.4, D + 0.3), Color("#8a857c"), Vector3(0, 0.2, 0))
	c.collide(Vector3(0, 0.2, 0), Vector3(W + 0.3, 0.4, D + 0.3))
	_floor(c, W - 0.2, D - 0.2, 0.41, "dirt", Color("#8a7a60"))
	var red := Color("#9a3a2c")
	b.pushv(Vector3(-W * 0.5, 0.4, D * 0.5 - t * 0.5))
	_wall(c, Mats.m("wood_dark"), red, W, H, t, [Vector4(3.0, 7.0, 0.0, 3.6)], Vector2(2, 1))
	b.use(Mats.m("wood_light"))
	for sx in [-1, 1]:
		b.pushv(Vector3(5.0 + sx * 1.0, 1.8, 0.12), Vector3(0, 0, 0))
		b.rbox(Vector3(1.9, 3.5, 0.08), 0.02, 1, Color("#e8d8c0"))
		b.rbox(Vector3(0.12, 3.5, 0.1), 0.02, 1, Color("#e8d8c0"), Vector3(0, 0, 0.02))
		b.pop()
	b.use(Mats.m("wood_light"))
	b.pushv(Vector3(5.0, 1.8, 0.14), Vector3(0, 0, 45)); b.rbox(Vector3(0.1, 4.0, 0.05), 0.01, 1, Color("#f0e8d8")); b.pop()
	b.pushv(Vector3(5.0, 1.8, 0.14), Vector3(0, 0, -45)); b.rbox(Vector3(0.1, 4.0, 0.05), 0.01, 1, Color("#f0e8d8")); b.pop()
	b.pop()
	_door(c, 0, 0, 0)
	c.doors.pop_back()
	b.pushv(Vector3(W * 0.5, 0.4, -D * 0.5 + t * 0.5), Vector3(0, 180, 0))
	_wall(c, Mats.m("wood_dark"), red, W, H, t, [], Vector2(2, 1))
	b.pop()
	for side in [-1, 1]:
		b.pushv(Vector3(side * (W * 0.5 - t * 0.5), 0.4, -D * 0.5 if side < 0 else D * 0.5), Vector3(0, -90 if side < 0 else 90, 0))
		_wall(c, Mats.m("wood_dark"), red, D, H, t, [Vector4(4.0, 5.2, 2.0, 3.0), Vector4(8.8, 10.0, 2.0, 3.0)], Vector2(3, 1))
		_window(c, 4.0, 5.2, 2.0, 3.0, t, Color("#f0e8d8"))
		_window(c, 8.8, 10.0, 2.0, 3.0, t, Color("#f0e8d8"))
		b.pop()
	# 圓弧屋頂（穀倉）
	b.use(Mats.m("metal_dull"))
	b.pushv(Vector3(0, 0.4 + H, 0), Vector3(90, 0, 0))
	var prof: Array = []
	for k in 9:
		var a := PI * k / 8.0
		prof.append(Vector2(cos(a) * (W * 0.5 + 0.4), 0))
	b.pop()
	_gable_roof(c, D, W, 0.0, 0.0, 0.0, "metal", Color.WHITE) if false else null
	b.pushv(Vector3(0, 0.4 + H, 0), Vector3(0, 90, 0))
	_gable_roof(c, D, W, 0.0, 2.8, 0.5, "metal_dull", Color("#7a8088"))
	b.pop()
	# 筒倉
	b.use(Mats.m("metal"))
	b.pushv(Vector3(W * 0.5 + 2.2, 0, 3.0))
	b.lathe([Vector2(0, 0), Vector2(1.8, 0), Vector2(1.8, 9.0), Vector2(1.2, 10.0), Vector2(0.0, 11.0)], 16, Color("#c8ccd0"))
	c.collide(Vector3(0, 5, 0), Vector3(3.6, 10, 3.6))
	b.pop()
	c.furniture.append({"kind": "crate", "variant": 0, "pos": Vector3(-3.0, 0.41, -4.0), "rot": 10.0})
	c.furniture.append({"kind": "barrel", "variant": 0, "pos": Vector3(-3.8, 0.41, -3.2), "rot": 0.0})
	c.furniture.append({"kind": "crate", "variant": 0, "pos": Vector3(3.5, 0.41, -4.5), "rot": 0.0})
	return Vector3(W + 6, 12, D + 2)

static func _windmill(c: Ctx) -> Vector3:
	var b := c.b
	b.use(Mats.m("stone"))
	b.lathe([Vector2(0, 0), Vector2(2.6, 0), Vector2(2.4, 1.0), Vector2(1.7, 7.5), Vector2(1.9, 7.8), Vector2(0, 8.0)], 14, Color("#ddd2bc"), Color("#cfc2a8"), 0.01)
	c.collide(Vector3(0, 4, 0), Vector3(4.4, 8, 4.4))
	b.use(Mats.m("roof_tile"))
	b.pushv(Vector3(0, 7.7, 0))
	b.lathe([Vector2(2.3, 0), Vector2(2.1, 0.3), Vector2(1.0, 1.7), Vector2(0.0, 2.6)], 14, Color.WHITE)
	b.pop()
	b.use(Mats.m("wood_dark"))
	b.rbox(Vector3(1.0, 2.0, 0.1), 0.05, 1, Color.WHITE, Vector3(0, 1.0, 2.4))
	b.use(Mats.m("wood_light"))
	b.pushv(Vector3(0, 7.2, 2.2), Vector3(0, 0, 0))
	b.cylinder(0.22, 0.2, 1.2, 8, Color("#8a6a48"))
	b.pop()
	# 風車葉
	for k in 4:
		b.pushv(Vector3(0, 7.2, 2.7), Vector3(0, 0, k * 90 + 20))
		b.rbox(Vector3(0.16, 7.2, 0.1), 0.03, 1, Color("#c9a97a"), Vector3(0, 3.7, 0))
		b.rbox(Vector3(1.3, 3.6, 0.04), 0.01, 1, Color("#efe6d2"), Vector3(0.7, 4.4, 0.0))
		b.pop()
	b.use(Mats.m("glass"))
	b.box(Vector3(0.5, 0.7, 0.05), Color.WHITE, Vector3(0, 4.5, 2.05))
	return Vector3(6, 11, 6)

static func _lighthouse(c: Ctx) -> Vector3:
	var b := c.b
	b.use(Mats.m("plaster"))
	var prof: Array = [Vector2(0, 0), Vector2(4.0, 0), Vector2(3.9, 1.0)]
	for k in 5:
		prof.append(Vector2(3.4 - k * 0.2 - 0.0, 2.0 + k * 4.0))
	b.lathe(prof, 18, Color("#f2f0ea"), Color("#e8e4dc"), 0.01)
	b.use(Mats.m("paint"))
	for k in 3:
		var y0 := 5.0 + k * 8.0
		b.pushv(Vector3(0, y0, 0))
		b.lathe([Vector2(3.3 - (y0 - 2.0) / 4.0 * 0.2 + 0.02, 0), Vector2(3.3 - (y0 - 2.0) / 4.0 * 0.2 + 0.02, 3.2)], 18, Color("#c0392b"))
		b.pop()
	c.collide(Vector3(0, 11, 0), Vector3(7, 22, 7))
	b.use(Mats.m("concrete"))
	b.pushv(Vector3(0, 22.0, 0))
	b.cylinder(3.8, 3.8, 0.4, 18, Color("#6a6e72"))
	b.pop()
	b.use(Mats.m("glass"))
	b.pushv(Vector3(0, 22.4, 0)); b.cylinder(2.0, 1.9, 2.8, 14, Color.WHITE, false); b.pop()
	b.use(Mats.m("lamp"))
	b.blob(Vector3(0, 23.6, 0), Vector3(0.8, 0.8, 0.8), 6, 10, 0.0, 1.0, Color.WHITE)
	b.use(Mats.m("roof_flat"))
	b.pushv(Vector3(0, 25.2, 0)); b.lathe([Vector2(2.4, 0), Vector2(1.6, 0.8), Vector2(0, 1.8)], 14, Color("#c0392b")); b.pop()
	c.lights.append(Vector3(0, 23.6, 0))
	return Vector3(8, 28, 8)

static func _cabin(c: Ctx) -> Vector3:
	var b := c.b
	var W := 6.0
	var D := 5.0
	var H := 2.6
	var t := 0.3
	b.use(Mats.m("stone"))
	b.box(Vector3(W + 0.3, 0.4, D + 0.3), Color("#7a756c"), Vector3(0, 0.2, 0))
	c.collide(Vector3(0, 0.2, 0), Vector3(W + 0.3, 0.4, D + 0.3))
	_floor(c, W - 0.2, D - 0.2, 0.41)
	var wood := Color("#c89a60")
	b.pushv(Vector3(-W * 0.5, 0.4, D * 0.5 - t * 0.5))
	_wall(c, Mats.m("wood_dark"), wood, W, H, t, [Vector4(0.8, 1.9, 0.0, 2.1), Vector4(3.4, 5.2, 0.9, 2.1)], Vector2(2, 1))
	_door_frame(c, 0.8, 1.9, 2.1, t)
	_door(c, 1.35, 1.0, 2.1)
	_window(c, 3.4, 5.2, 0.9, 2.1, t, Color("#e8dcc4"))
	b.pop()
	b.pushv(Vector3(W * 0.5, 0.4, -D * 0.5 + t * 0.5), Vector3(0, 180, 0))
	_wall(c, Mats.m("wood_dark"), wood, W, H, t, [Vector4(2.0, 4.0, 0.9, 2.1)], Vector2(2, 1))
	_window(c, 2.0, 4.0, 0.9, 2.1, t, Color("#e8dcc4"))
	b.pop()
	for side in [-1, 1]:
		b.pushv(Vector3(side * (W * 0.5 - t * 0.5), 0.4, -D * 0.5 if side < 0 else D * 0.5), Vector3(0, -90 if side < 0 else 90, 0))
		_wall(c, Mats.m("wood_dark"), wood, D, H, t, [], Vector2(2, 1))
		b.pop()
	b.use(Mats.m("wood_dark"))
	b.box(Vector3(W, 0.16, D), Color("#a88050"), Vector3(0, 0.4 + H + 0.08, 0), Vector2(2, 2))
	c.collide(Vector3(0, 0.4 + H + 0.08, 0), Vector3(W, 0.16, D))
	b.pushv(Vector3(0, 0.4 + H + 0.16, 0))
	_gable_roof(c, W, D, 0.0, 1.8, 0.6, "wood_dark", Color("#6a4a30"))
	b.pop()
	b.use(Mats.m("stone"))
	b.box(Vector3(0.7, 3.8, 0.7), Color("#8a857c"), Vector3(-1.8, 2.4, -1.4))
	# 劈柴
	b.use(Mats.m("wood_dark"))
	for k in 6:
		b.pushv(Vector3(W * 0.5 + 0.4, 0.15 + (k / 3) * 0.2, -1.0 + (k % 3) * 0.25), Vector3(0, 0, 90))
		b.cylinder(0.1, 0.1, 0.8, 8, Color("#b89870"))
		b.pop()
	_lamp_wall(c, Vector3(-W * 0.5 + 2.6, 2.2, D * 0.5 + 0.05), Vector3(0, 0, 1))
	c.furniture.append({"kind": "bed", "variant": 2, "pos": Vector3(2.0, 0.4, -1.4), "rot": 0.0})
	c.furniture.append({"kind": "table_wood", "variant": 1, "pos": Vector3(-1.5, 0.4, 0.5), "rot": 0.0, "scale": 0.8})
	c.furniture.append({"kind": "chair", "variant": 0, "pos": Vector3(-1.5, 0.4, 1.3), "rot": 180.0})
	c.furniture.append({"kind": "chest", "variant": 0, "pos": Vector3(0.0, 0.4, -1.9), "rot": 0.0})
	return Vector3(W + 1.5, 6, D + 1.5)

static func _dock(c: Ctx) -> Vector3:
	var b := c.b
	b.use(Mats.m("wood_dark"))
	var L := 16.0
	for k in 32:
		b.rbox(Vector3(2.2, 0.08, 0.46), 0.02, 1, Color(0.85 + 0.1 * (k % 3) / 2.0, 0.82, 0.78), Vector3(0, 0.55, k * 0.5))
	c.collide(Vector3(0, 0.5, L * 0.5), Vector3(2.2, 0.15, L))
	for k in 9:
		for sx in [-1, 1]:
			b.cylinder(0.12, 0.1, 2.0, 8, Color("#8a6a4a")) if false else null
			b.pushv(Vector3(sx * 1.05, -1.2, k * 2.0))
			b.cylinder(0.12, 0.1, 2.0, 8, Color("#8a6a4a"))
			b.pop()
	b.use(Mats.m("rubber"))
	for k in 5:
		b.pushv(Vector3(1.15, 0.4, 1.0 + k * 3.0)); b.cylinder(0.12, 0.12, 0.2, 8, Color.WHITE); b.pop()
	b.use(Mats.m("lamp"))
	b.pushv(Vector3(-1.05, 1.9, L)); b.blob(Vector3.ZERO, Vector3(0.1, 0.12, 0.1), 4, 6, 0.0, 1.0, Color.WHITE); b.pop()
	b.use(Mats.m("wood_dark"))
	b.rbox(Vector3(0.14, 1.9, 0.14), 0.03, 1, Color("#6a4a30"), Vector3(-1.05, 1.0, L))
	c.lights.append(Vector3(-1.05, 1.9, L))
	return Vector3(2.4, 2, L)

static func _ruin(c: Ctx) -> Vector3:
	var b := c.b
	b.use(Mats.m("concrete"))
	for k in 5:
		var h := b.rng.randf_range(1.0, 3.2)
		b.pushv(Vector3(k * 1.5 - 3.0, 0, b.rng.randf_range(-0.2, 0.2)), Vector3(0, b.rng.randf_range(-6, 6), 0))
		b.box(Vector3(1.45, h, 0.4), Color(0.78 + b.rng.randf() * 0.15, 0.78, 0.76), Vector3(0, h * 0.5, 0), Vector2(1, h / 2.0))
		b.pop()
	c.collide(Vector3(0, 1.4, 0), Vector3(7.5, 2.8, 0.5))
	return Vector3(8, 3, 1)
