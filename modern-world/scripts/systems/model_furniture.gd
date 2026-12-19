class_name FurnitureModels
extends RefCounted
## 家具：木桌、沙發、床、衣櫃、椅子（多材質版本）與其他室內物件。

static var _cache: Dictionary = {}

const SOFA_COLORS := [Color("#e8dfcf"), Color("#8a8d90"), Color("#a9c1d6"), Color("#7a5538")]

static func get_mesh(kind: String, variant := 0) -> ArrayMesh:
	var key := "%s_%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	var b := MeshKit.Builder.new(hash(key))
	match kind:
		"table_wood": _table(b, variant)
		"sofa": _sofa(b, variant)
		"bed": _bed(b, variant)
		"wardrobe": _wardrobe(b, variant)
		"chair": _chair(b, variant)
		"bedside": _bedside(b)
		"bookshelf": _bookshelf(b)
		"floor_lamp": _floor_lamp(b)
		"chest": _chest(b)
		"counter": _counter(b)
		"shelf_shop": _shop_shelf(b)
		"tv_stand": _tv_stand(b)
		"rug": _rug(b, variant)
		"plant_pot": _plant_pot(b)
		"bench": _bench(b)
		"campfire": _campfire(b)
		"crate": _crate(b)
		"barrel": _barrel(b)
		_: b.use(Mats.m("plastic")); b.rbox(Vector3(0.5, 0.5, 0.5), 0.05, 2, Color.WHITE, Vector3(0, 0.25, 0))
	var mesh := b.build()
	_cache[key] = mesh
	return mesh

static func _leg(b: MeshKit.Builder, x: float, z: float, h: float, r: float, col: Color) -> void:
	b.pushv(Vector3(x, 0, z))
	b.cylinder(r, r * 0.72, h, 8, col)
	b.pop()

static func _table(b: MeshKit.Builder, v: int) -> void:
	var mat := Mats.m("wood_light" if v % 2 == 0 else "wood_dark")
	b.use(mat)
	var w := 1.6
	var d := 0.9
	var h := 0.75
	# 圓角桌面（可見厚度）
	b.rbox(Vector3(w, 0.06, d), 0.025, 2, Color.WHITE, Vector3(0, h - 0.03, 0))
	b.rbox(Vector3(w - 0.14, 0.07, d - 0.14), 0.02, 2, Color(0.9, 0.9, 0.9), Vector3(0, h - 0.09, 0))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_leg(b, sx * (w * 0.5 - 0.1), sz * (d * 0.5 - 0.1), h - 0.06, 0.035, Color(0.92, 0.9, 0.88))
	# 桌腳橫撐
	b.rbox(Vector3(w - 0.2, 0.04, 0.03), 0.012, 1, Color(0.85, 0.83, 0.8), Vector3(0, 0.22, d * 0.5 - 0.1))
	b.rbox(Vector3(w - 0.2, 0.04, 0.03), 0.012, 1, Color(0.85, 0.83, 0.8), Vector3(0, 0.22, -d * 0.5 + 0.1))

static func _sofa(b: MeshKit.Builder, v: int) -> void:
	var col: Color = SOFA_COLORS[v % SOFA_COLORS.size()]
	b.use(Mats.m("fabric"))
	var w := 2.1
	var d := 0.95
	# 底座
	b.rbox(Vector3(w, 0.22, d), 0.07, 2, col.darkened(0.12), Vector3(0, 0.26, 0))
	# 兩個座墊（自然厚度）
	for k in 2:
		var x := (k - 0.5) * (w - 0.5) * 0.5
		b.rbox(Vector3((w - 0.5) * 0.5 - 0.02, 0.16, d - 0.28), 0.07, 3, col, Vector3(x, 0.45, 0.1))
	# 靠背（分離）
	for k in 2:
		var x2 := (k - 0.5) * (w - 0.5) * 0.5
		b.pushv(Vector3(x2, 0.7, -d * 0.5 + 0.17), Vector3(-12, 0, 0))
		b.rbox(Vector3((w - 0.5) * 0.5 - 0.02, 0.5, 0.2), 0.09, 3, col.lightened(0.04))
		b.pop()
	b.rbox(Vector3(w, 0.62, 0.2), 0.08, 2, col.darkened(0.1), Vector3(0, 0.56, -d * 0.5 + 0.08))
	# 弧形扶手
	for sx in [-1, 1]:
		b.rbox(Vector3(0.26, 0.38, d), 0.12, 3, col.darkened(0.05), Vector3(sx * (w * 0.5 - 0.13), 0.5, 0))
		b.pushv(Vector3(sx * (w * 0.5 - 0.13), 0.7, -d * 0.5), Vector3(90, 0, 0))
		b.cylinder(0.13, 0.13, d - 0.0, 10, col.darkened(0.05), true)
		b.pop()
	# 抱枕
	var pc: Color = [Color("#d98b6a"), Color("#5f7f94")][v % 2]
	b.pushv(Vector3(-w * 0.28, 0.65, 0.05), Vector3(-20, 15, 10))
	b.rbox(Vector3(0.42, 0.4, 0.14), 0.06, 3, pc)
	b.pop()
	# 腳
	b.use(Mats.m("wood_dark"))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_leg(b, sx * (w * 0.5 - 0.1), sz * (d * 0.5 - 0.1), 0.13, 0.03, Color.WHITE)

static func _bed(b: MeshKit.Builder, v: int) -> void:
	var w := 1.6
	var l := 2.1
	b.use(Mats.m("wood_dark"))
	# 床架
	b.rbox(Vector3(w + 0.1, 0.2, l + 0.1), 0.03, 2, Color.WHITE, Vector3(0, 0.22, 0))
	b.rbox(Vector3(w + 0.1, 0.95, 0.09), 0.03, 2, Color.WHITE, Vector3(0, 0.55, -l * 0.5 - 0.04))
	b.rbox(Vector3(w + 0.1, 0.5, 0.08), 0.03, 2, Color.WHITE, Vector3(0, 0.35, l * 0.5 + 0.04))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_leg(b, sx * (w * 0.5), sz * (l * 0.5), 0.12, 0.04, Color.WHITE)
	b.use(Mats.m("fabric"))
	b.rbox(Vector3(w, 0.22, l), 0.06, 3, Color("#f1ede4"), Vector3(0, 0.43, 0))
	# 棉被（較厚、下垂）
	var qc: Color = [Color("#7aa3c4"), Color("#c98d8d"), Color("#8fae8b")][v % 3]
	b.rbox(Vector3(w + 0.04, 0.12, l * 0.62), 0.05, 3, qc, Vector3(0, 0.58, l * 0.19))
	for sx in [-1, 1]:
		b.rbox(Vector3(0.06, 0.28, l * 0.6), 0.03, 2, qc.darkened(0.06), Vector3(sx * (w * 0.5 + 0.02), 0.5, l * 0.19))
	b.rbox(Vector3(w + 0.02, 0.03, 0.34), 0.012, 1, qc.lightened(0.25), Vector3(0, 0.645, -l * 0.12))
	# 枕頭
	for k in 2:
		b.pushv(Vector3((k - 0.5) * 0.7, 0.64, -l * 0.5 + 0.3), Vector3(-8, 0, 0))
		b.rbox(Vector3(0.58, 0.14, 0.38), 0.065, 3, Color("#fbf8f2"))
		b.pop()

static func _wardrobe(b: MeshKit.Builder, v: int) -> void:
	var white := v % 2 == 1
	var w := 1.4
	var h := 2.0
	var d := 0.6
	b.use(Mats.m("paint") if white else Mats.m("wood_light"))
	var base := Color("#f2f0ea") if white else Color.WHITE
	b.rbox(Vector3(w, h, d - 0.03), 0.015, 1, base.darkened(0.05), Vector3(0, h * 0.5 + 0.08, -0.015))
	# 門板（微縮進）與頂線
	for k in 2:
		var x := (k - 0.5) * (w * 0.5 - 0.005)
		b.rbox(Vector3(w * 0.5 - 0.02, h - 0.1, 0.03), 0.01, 1, base, Vector3(x, h * 0.5 + 0.08, d * 0.5 - 0.015))
		b.rbox(Vector3(w * 0.5 - 0.2, h - 0.34, 0.012), 0.006, 1, base.darkened(0.07), Vector3(x, h * 0.5 + 0.08, d * 0.5 + 0.003))
	b.rbox(Vector3(w + 0.06, 0.06, d + 0.05), 0.02, 1, base, Vector3(0, h + 0.1, 0))
	b.rbox(Vector3(w + 0.02, 0.08, d), 0.02, 1, base.darkened(0.1), Vector3(0, 0.04, 0))
	b.use(Mats.m("metal"))
	for k in 2:
		var x2 := (k - 0.5) * 0.12
		b.pushv(Vector3(x2, 1.05, d * 0.5 + 0.035))
		b.cylinder(0.011, 0.011, 0.22, 8, Color("#c9c9c9"))
		b.pop()

static func _chair(b: MeshKit.Builder, v: int) -> void:
	var kind := v % 3   # 0 木 / 1 布面 / 2 金屬塑膠
	var wood := Mats.m("wood_light" if kind != 1 else "wood_dark")
	b.use(wood if kind != 2 else Mats.m("metal"))
	var sw := 0.46
	var sh := 0.46
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.pushv(Vector3(sx * (sw * 0.5 - 0.035), 0, sz * (sw * 0.5 - 0.035)))
			if sz > 0:
				b.cylinder(0.022, 0.018, sh, 8, Color(0.9, 0.9, 0.9))
			else:
				b.cylinder(0.022, 0.018, sh + 0.45, 8, Color(0.9, 0.9, 0.9))
			b.pop()
	# 靠背（弧形橫條）
	for k in 3:
		b.rbox(Vector3(sw - 0.03, 0.07, 0.025), 0.012, 1, Color.WHITE, Vector3(0, sh + 0.14 + k * 0.1, -sw * 0.5 + 0.035))
	b.rbox(Vector3(sw - 0.06, 0.02, 0.02), 0.008, 1, Color(0.85, 0.85, 0.85), Vector3(0, 0.2, sw * 0.5 - 0.035))
	# 座面
	var seat_mat := Mats.m("fabric") if kind == 1 else (Mats.m("plastic") if kind == 2 else wood)
	b.use(seat_mat)
	var sc := Color("#c9b48a") if kind == 1 else (Color("#e9e4da") if kind == 2 else Color.WHITE)
	b.rbox(Vector3(sw, 0.05 if kind != 1 else 0.07, sw), 0.022, 3, sc, Vector3(0, sh + 0.0, 0))

static func _bedside(b: MeshKit.Builder) -> void:
	b.use(Mats.m("wood_light"))
	b.rbox(Vector3(0.45, 0.5, 0.4), 0.03, 2, Color.WHITE, Vector3(0, 0.35, 0))
	b.rbox(Vector3(0.4, 0.17, 0.02), 0.01, 1, Color(0.9, 0.88, 0.85), Vector3(0, 0.46, 0.205))
	b.rbox(Vector3(0.4, 0.17, 0.02), 0.01, 1, Color(0.9, 0.88, 0.85), Vector3(0, 0.27, 0.205))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_leg(b, sx * 0.19, sz * 0.16, 0.1, 0.02, Color(0.8, 0.78, 0.74))
	b.use(Mats.m("metal"))
	for y in [0.46, 0.27]:
		b.pushv(Vector3(0, y, 0.22), Vector3(0, 0, 90))
		b.cylinder(0.01, 0.01, 0.08, 8, Color("#d4d4d4"))
		b.pop()
	# 檯燈
	b.use(Mats.m("plastic"))
	b.cylinder(0.07, 0.05, 0.03, 10, Color("#e8e0d0"))
	b.pushv(Vector3(0, 0.6, 0))
	b.cylinder(0.012, 0.012, 0.2, 6, Color("#c8c0b0"))
	b.pop()
	b.use(Mats.m("lamp"))
	b.pushv(Vector3(0, 0.78, 0))
	b.lathe([Vector2(0.06, 0.0), Vector2(0.11, 0.1), Vector2(0.095, 0.12), Vector2(0.055, 0.02)], 12, Color.WHITE)
	b.pop()

static func _bookshelf(b: MeshKit.Builder) -> void:
	b.use(Mats.m("wood_dark"))
	var w := 1.0
	var h := 1.9
	var d := 0.32
	b.rbox(Vector3(0.04, h, d), 0.008, 1, Color.WHITE, Vector3(-w * 0.5, h * 0.5, 0))
	b.rbox(Vector3(0.04, h, d), 0.008, 1, Color.WHITE, Vector3(w * 0.5, h * 0.5, 0))
	b.rbox(Vector3(w, h, 0.02), 0.004, 1, Color(0.85, 0.85, 0.85), Vector3(0, h * 0.5, -d * 0.5))
	for k in 6:
		b.rbox(Vector3(w, 0.035, d), 0.008, 1, Color.WHITE, Vector3(0, 0.05 + k * 0.36, 0))
	b.use(Mats.m("sign"))
	var cols := [Color("#8a3a2a"), Color("#2e5a7a"), Color("#d7b24a"), Color("#3a6a4a"), Color("#6a4a7a"), Color("#c0c0b8")]
	for k in 5:
		var x := -w * 0.5 + 0.08
		var i := 0
		while x < w * 0.5 - 0.1:
			var bw := b.rng.randf_range(0.03, 0.06)
			var bh := b.rng.randf_range(0.2, 0.3)
			var tilt := 0.0
			if b.rng.randf() < 0.08:
				tilt = b.rng.randf_range(-14, -8)
			b.pushv(Vector3(x + bw * 0.5, 0.07 + k * 0.36, 0), Vector3(0, 0, tilt))
			b.rbox(Vector3(bw, bh, d - 0.1), 0.004, 1, cols[(i + k) % cols.size()].lightened(b.rng.randf_range(-0.1, 0.1)), Vector3(0, bh * 0.5, 0))
			b.pop()
			x += bw + 0.004
			i += 1

static func _floor_lamp(b: MeshKit.Builder) -> void:
	b.use(Mats.m("metal"))
	b.cylinder(0.14, 0.12, 0.03, 12, Color("#3a3a3a"))
	b.cylinder(0.014, 0.014, 1.5, 8, Color("#3a3a3a"))
	b.use(Mats.m("lamp"))
	b.pushv(Vector3(0, 1.4, 0))
	b.lathe([Vector2(0.1, 0.0), Vector2(0.17, 0.22), Vector2(0.15, 0.25), Vector2(0.09, 0.03)], 14, Color.WHITE)
	b.pop()

static func _chest(b: MeshKit.Builder) -> void:
	b.use(Mats.m("wood_dark"))
	b.rbox(Vector3(0.9, 0.5, 0.55), 0.03, 2, Color.WHITE, Vector3(0, 0.25, 0))
	# 弧形蓋
	b.pushv(Vector3(0, 0.5, 0), Vector3(0, 0, 90))
	b.cylinder(0.275, 0.275, 0.9, 12, Color(0.95, 0.9, 0.85), false)
	b.pop()
	b.use(Mats.m("metal"))
	for sx in [-1, 1]:
		b.rbox(Vector3(0.06, 0.78, 0.58), 0.01, 1, Color("#8a8a8a"), Vector3(sx * 0.28, 0.4, 0))
	b.rbox(Vector3(0.08, 0.1, 0.03), 0.01, 1, Color("#c8a040"), Vector3(0, 0.5, 0.29))

static func _counter(b: MeshKit.Builder) -> void:
	b.use(Mats.m("wood_dark"))
	b.rbox(Vector3(2.4, 1.0, 0.7), 0.02, 1, Color.WHITE, Vector3(0, 0.5, 0))
	b.use(Mats.m("stone"))
	b.rbox(Vector3(2.5, 0.05, 0.8), 0.015, 2, Color("#e8e4dc"), Vector3(0, 1.025, 0))
	b.use(Mats.m("metal"))
	b.rbox(Vector3(0.4, 0.28, 0.35), 0.03, 2, Color("#444"), Vector3(0.7, 1.19, 0))

static func _shop_shelf(b: MeshKit.Builder) -> void:
	b.use(Mats.m("metal_dull"))
	var w := 1.6
	var h := 1.8
	var d := 0.45
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.rbox(Vector3(0.04, h, 0.04), 0.008, 1, Color("#d9d9d9"), Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5))
	for k in 5:
		b.rbox(Vector3(w, 0.03, d), 0.008, 1, Color("#e6e6e6"), Vector3(0, 0.1 + k * 0.4, 0))
	b.use(Mats.m("sign"))
	var cols := [Color("#d9534f"), Color("#f0ad4e"), Color("#5cb85c"), Color("#5bc0de"), Color("#e8e0c8"), Color("#8a63d2")]
	for k in 4:
		var x := -w * 0.5 + 0.08
		while x < w * 0.5 - 0.1:
			var bw := b.rng.randf_range(0.1, 0.2)
			var bh := b.rng.randf_range(0.14, 0.3)
			b.rbox(Vector3(bw, bh, b.rng.randf_range(0.15, 0.3)), 0.015, 1, cols[b.rng.randi() % cols.size()], Vector3(x + bw * 0.5, 0.12 + k * 0.4 + bh * 0.5, 0))
			x += bw + 0.03

static func _tv_stand(b: MeshKit.Builder) -> void:
	b.use(Mats.m("wood_dark"))
	b.rbox(Vector3(1.6, 0.45, 0.45), 0.03, 2, Color.WHITE, Vector3(0, 0.25, 0))
	b.use(Mats.m("plastic"))
	b.rbox(Vector3(1.25, 0.72, 0.05), 0.012, 1, Color("#15171a"), Vector3(0, 0.96, 0))
	b.rbox(Vector3(0.3, 0.03, 0.2), 0.01, 1, Color("#202226"), Vector3(0, 0.5, 0))

static func _rug(b: MeshKit.Builder, v: int) -> void:
	b.use(Mats.m("fabric"))
	var c: Color = [Color("#8a4a3a"), Color("#4a6a7a"), Color("#a89a7a")][v % 3]
	b.rbox(Vector3(2.4, 0.02, 1.7), 0.009, 1, c, Vector3(0, 0.01, 0))
	b.rbox(Vector3(2.1, 0.025, 1.4), 0.009, 1, c.lightened(0.2), Vector3(0, 0.012, 0))
	b.rbox(Vector3(1.6, 0.03, 0.9), 0.009, 1, c.darkened(0.1), Vector3(0, 0.014, 0))

static func _plant_pot(b: MeshKit.Builder) -> void:
	b.use(Mats.m("stone"))
	b.lathe([Vector2(0, 0), Vector2(0.14, 0), Vector2(0.2, 0.3), Vector2(0.22, 0.34), Vector2(0.19, 0.34), Vector2(0.0, 0.3)], 14, Color("#b8795a"))
	b.use(Mats.m("dirt"))
	b.pushv(Vector3(0, 0.3, 0)); b.cylinder(0.19, 0.19, 0.02, 12, Color("#3a2a1c")); b.pop()
	b.use(Mats.m("plant"))
	for k in 9:
		var a := TAU * k / 9.0
		b.push(NatureModels._look(Vector3(0, 0.32, 0), Vector3(cos(a) * 0.7, 1.3, sin(a) * 0.7)))
		b.leaf(0.5, 0.16, 0.5, Color("#2e7a35"), Color("#4a9a45"), 0.4, 4)
		b.pop()

static func _bench(b: MeshKit.Builder) -> void:
	b.use(Mats.m("wood_light"))
	for k in 4:
		b.rbox(Vector3(1.6, 0.04, 0.09), 0.012, 1, Color.WHITE.darkened(0.04 * (k % 2)), Vector3(0, 0.46, -0.2 + k * 0.13))
	for k in 3:
		b.pushv(Vector3(0, 0.66 + k * 0.12, -0.27), Vector3(-12, 0, 0))
		b.rbox(Vector3(1.6, 0.08, 0.035), 0.012, 1, Color.WHITE)
		b.pop()
	b.use(Mats.m("metal"))
	for sx in [-1, 1]:
		b.rbox(Vector3(0.05, 0.46, 0.55), 0.015, 1, Color("#2c2f33"), Vector3(sx * 0.7, 0.23, 0))
		b.pushv(Vector3(sx * 0.7, 0.45, -0.25), Vector3(-12, 0, 0))
		b.rbox(Vector3(0.05, 0.5, 0.05), 0.015, 1, Color("#2c2f33"), Vector3(0, 0.25, 0))
		b.pop()

static func _campfire(b: MeshKit.Builder) -> void:
	b.use(Mats.m("rock"))
	for k in 9:
		var a := TAU * k / 9.0
		b.blob(Vector3(cos(a) * 0.55, 0.1, sin(a) * 0.55), Vector3(0.17, 0.13, 0.15), 4, 7, 0.2, 2, Color("#6a6764"), Color("#8c8883"), 0.3)
	b.use(Mats.m("wood_dark"))
	for k in 5:
		var a2 := TAU * k / 5.0 + 0.3
		b.push(NatureModels._look(Vector3(cos(a2) * 0.25, 0.1, sin(a2) * 0.25), Vector3(-cos(a2), 0.9, -sin(a2))))
		b.cylinder(0.05, 0.04, 0.6, 7, Color("#6a4a30"))
		b.pop()
	b.use(Mats.m("lamp"))
	b.blob(Vector3(0, 0.25, 0), Vector3(0.16, 0.3, 0.16), 5, 7, 0.3, 2.0, Color("#ff7a18"), Color("#ffd24a"))

static func _crate(b: MeshKit.Builder) -> void:
	b.use(Mats.m("wood_light"))
	b.rbox(Vector3(0.8, 0.8, 0.8), 0.02, 1, Color(0.85, 0.82, 0.78), Vector3(0, 0.4, 0))
	for sy in [-1, 1]:
		for sz in [-1, 1]:
			b.rbox(Vector3(0.84, 0.07, 0.07), 0.015, 1, Color.WHITE, Vector3(0, 0.4 + sy * 0.32, sz * 0.38))
			b.rbox(Vector3(0.07, 0.07, 0.84), 0.015, 1, Color.WHITE, Vector3(sz * 0.38, 0.4 + sy * 0.32, 0))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			b.rbox(Vector3(0.07, 0.84, 0.07), 0.015, 1, Color.WHITE, Vector3(sx * 0.38, 0.4, sz * 0.38))

static func _barrel(b: MeshKit.Builder) -> void:
	b.use(Mats.m("wood_dark"))
	b.lathe([Vector2(0, 0), Vector2(0.26, 0), Vector2(0.31, 0.2), Vector2(0.34, 0.45), Vector2(0.31, 0.7), Vector2(0.26, 0.9), Vector2(0.0, 0.9)], 14, Color.WHITE)
	b.use(Mats.m("metal"))
	for y in [0.12, 0.45, 0.78]:
		var r := 0.265 + 0.07 * (1.0 - absf(y - 0.45) / 0.45) + 0.012
		b.pushv(Vector3(0, y - 0.015, 0))
		b.lathe([Vector2(r - 0.01, 0), Vector2(r, 0), Vector2(r, 0.03), Vector2(r - 0.01, 0.03)], 14, Color("#4a4a4a"))
		b.pop()
