class_name NatureModels
extends RefCounted
## 自然物件：6 種樹、10+ 種植物花卉、6 種石頭。全部程式化建模。

static var _cache: Dictionary = {}

static func get_mesh(kind: String, variant := 0) -> ArrayMesh:
	var key := "%s_%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	var b := MeshKit.Builder.new(hash(key))
	match kind:
		"tree_forest": _tree_forest(b)
		"tree_round": _tree_round(b)
		"tree_pine": _tree_pine(b)
		"tree_maple": _tree_maple(b)
		"tree_palm": _tree_palm(b)
		"tree_dead": _tree_dead(b)
		"rose": _rose(b)
		"flower_pink": _flower_pink(b)
		"sunflower": _sunflower(b)
		"daisy": _daisy(b)
		"lavender": _lavender(b)
		"wildflower": _wildflower(b)
		"fern": _fern(b)
		"bush": _bush(b)
		"mushroom": _mushroom(b)
		"lily": _lily(b)
		"reed": _reed(b)
		"grass_tuft": _grass_tuft(b)
		"rock_pebble": _rock(b, 0.35, 0.22, 0.35, 0.18, Color("#8b8a86"), Color("#a9a69f"))
		"rock_boulder": _rock(b, 1.6, 1.2, 1.5, 0.28, Color("#6f6d69"), Color("#98948c"))
		"rock_mountain": _rock_mountain(b)
		"rock_cracked": _rock_cracked(b)
		"rock_river": _rock_river(b)
		"rock_moss": _rock_moss(b)
		_: _rock(b, 1, 1, 1, 0.2, Color.GRAY, Color.WHITE)
	var mesh := b.build()
	_cache[key] = mesh
	return mesh

# ---------------- 通用輔助 ----------------
static func _col(hex: String, rng: RandomNumberGenerator, jit := 0.06) -> Color:
	var c := Color(hex)
	return Color(clampf(c.r + rng.randf_range(-jit, jit), 0, 1), clampf(c.g + rng.randf_range(-jit, jit), 0, 1), clampf(c.b + rng.randf_range(-jit, jit), 0, 1))

static func _look(pos: Vector3, dir: Vector3, roll := 0.0) -> Transform3D:
	var d := dir.normalized()
	var up := Vector3.UP if absf(d.dot(Vector3.UP)) < 0.97 else Vector3.RIGHT
	var basis := Basis.looking_at(-d, up)
	basis = basis * Basis(Vector3(0, 0, 1), roll)
	return Transform3D(basis, pos)

static func _curve(start: Vector3, dir: Vector3, length: float, n: int, bend: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in n:
		var t := float(i) / (n - 1)
		pts.append(start + dir.normalized() * length * t + bend * t * t)
	return pts

static func _radii(n: int, r0: float, r1: float, flare := 0.0) -> PackedFloat32Array:
	var rs := PackedFloat32Array()
	for i in n:
		var t := float(i) / (n - 1)
		var r := lerpf(r0, r1, pow(t, 0.85))
		if flare > 0.0:
			r += flare * pow(1.0 - t, 6.0)
		rs.append(r)
	return rs

static func _branch(b: MeshKit.Builder, start: Vector3, dir: Vector3, length: float, r0: float, r1: float, bend: Vector3, col: Color, n := 5, segs := 6) -> Vector3:
	var path := _curve(start, dir, length, n, bend)
	b.tube(path, _radii(n, r0, r1), segs, col, col.darkened(0.12), true, 0.08)
	return path[n - 1]

static func _leaf_cards(b: MeshKit.Builder, center: Vector3, rad: Vector3, n: int, size: float, cols: Array, maple := false) -> void:
	for k in n:
		var d := Vector3(b.rng.randf_range(-1, 1), b.rng.randf_range(-0.4, 1), b.rng.randf_range(-1, 1)).normalized()
		var pos := center + d * rad * 0.92
		var c: Color = cols[b.rng.randi() % cols.size()]
		b.push(_look(pos, d + Vector3(0, 0.25, 0), b.rng.randf() * TAU))
		if maple:
			_maple_leaf(b, size * b.rng.randf_range(0.7, 1.2), c)
		else:
			b.leaf(size * b.rng.randf_range(0.8, 1.3), size * 0.55, 0.25, c, c.lightened(0.1), 0.3, 3)
		b.pop()

static func _maple_leaf(b: MeshKit.Builder, s: float, c: Color) -> void:
	# 五裂片楓葉（平面，朝 +Z 延伸）
	var lobes := [Vector2(0, 1.0), Vector2(-0.85, 0.55), Vector2(0.85, 0.55), Vector2(-0.55, 0.05), Vector2(0.55, 0.05)]
	var center := Vector3(0, 0, 0.35 * s)
	for lb in lobes:
		var tip := Vector3(lb.x * s * 0.55, 0.0, (0.35 + lb.y * 0.65) * s)
		var perp := Vector3(-(tip - center).z, 0, (tip - center).x).normalized() * s * 0.12
		b.tri(center + perp, center - perp, tip, c)
		b.tri(center - perp, center + perp, tip, c)

static func _foliage(b: MeshKit.Builder, center: Vector3, radius: float, cols: Array, n_blob := 4, cards := 8, card_size := 0.9, maple := false, squash := 0.8) -> void:
	b.use(Mats.m("foliage"))
	for k in n_blob:
		var off := Vector3(b.rng.randf_range(-1, 1), b.rng.randf_range(-0.5, 0.7), b.rng.randf_range(-1, 1)) * radius * 0.45
		var rr := radius * b.rng.randf_range(0.62, 0.92)
		var c1: Color = cols[b.rng.randi() % cols.size()]
		var c2: Color = cols[b.rng.randi() % cols.size()]
		b.blob(center + off, Vector3(rr, rr * squash, rr), 10, 16, 0.32, 2.4, c1.darkened(0.12), c2.lightened(0.1))
	if cards > 0:
		_leaf_cards(b, center, Vector3(radius, radius * squash, radius) * 1.0, cards, card_size, cols, maple)

# ---------------- 樹木 ----------------
static func _tree_forest(b: MeshKit.Builder) -> void:
	var bark := Mats.m("bark")
	var greens := [Color("#2b5a2a"), Color("#35703a"), Color("#244d2c"), Color("#3f7d3d")]
	b.use(bark)
	var h := 15.0
	var path := PackedVector3Array()
	for i in 10:
		var t := float(i) / 9.0
		path.append(Vector3(sin(t * 3.1) * 0.5 * t, t * h, cos(t * 2.3) * 0.4 * t))
	var rs := _radii(10, 0.62, 0.13, 0.5)
	b.tube(path, rs, 10, Color("#ffffff"), Color("#c9b8a8"), true, 0.1)
	# 樹根
	for k in 5:
		var a := TAU * k / 5.0 + b.rng.randf() * 0.5
		var d := Vector3(cos(a), -0.35, sin(a))
		_branch(b, Vector3(0, 0.6, 0), d, 1.5, 0.28, 0.06, Vector3(0, -0.5, 0), Color("#d8c4b0"), 4, 6)
	var tips: Array[Vector3] = []
	for k in 11:
		var t := b.rng.randf_range(0.3, 0.92)
		var sp := path[int(t * 9)]
		var a := b.rng.randf() * TAU
		var dir := Vector3(cos(a), 0.55 - t * 0.2, sin(a))
		var len := lerpf(6.0, 2.6, t) * b.rng.randf_range(0.85, 1.2)
		var tip := _branch(b, sp, dir, len, 0.2 * (1.0 - t * 0.5), 0.045, Vector3(0, -0.5, 0), Color("#e6d4c0"), 5, 6)
		tips.append(tip)
	tips.append(path[9] + Vector3(0, 0.6, 0))
	for tp in tips:
		var r := 3.0 if tp.y < h - 1 else 3.6
		_foliage(b, tp + Vector3(0, 0.8, 0), r * b.rng.randf_range(0.85, 1.1), greens, 4, 14, 0.95, false, 0.74)
	_foliage(b, Vector3(0, h * 0.62, 0), 3.2, greens, 5, 10, 0.9, false, 1.0)

static func _tree_round(b: MeshKit.Builder) -> void:
	b.use(Mats.m("bark_grey"))
	var path := _curve(Vector3.ZERO, Vector3(0.05, 1, 0.0), 4.2, 7, Vector3(0.3, 0, 0.2))
	b.tube(path, _radii(7, 0.36, 0.16, 0.3), 10, Color("#ffffff"), Color("#d6cec2"), true, 0.1)
	var tips: Array[Vector3] = []
	for k in 5:
		var a := TAU * k / 5.0 + b.rng.randf() * 0.6
		var tip := _branch(b, path[4], Vector3(cos(a), 0.9, sin(a)), 2.3, 0.15, 0.05, Vector3(0, -0.3, 0), Color("#eee6da"), 4, 6)
		tips.append(tip)
	var cols := [Color("#6b8e23"), Color("#7fa633"), Color("#8cb840"), Color("#5a7d1f")]
	_foliage(b, path[6] + Vector3(0, 2.0, 0), 3.0, cols, 6, 16, 0.8, false, 0.85)
	for tp in tips:
		_foliage(b, tp + Vector3(0, 0.8, 0), 1.9, cols, 3, 7, 0.7, false, 0.85)

static func _tree_pine(b: MeshKit.Builder) -> void:
	b.use(Mats.m("bark"))
	var h := 14.0
	b.tube(PackedVector3Array([Vector3(0, -0.2, 0), Vector3(0.05, h * 0.3, 0), Vector3(0.0, h * 0.65, 0.05), Vector3(0, h, 0)]), PackedFloat32Array([0.5, 0.32, 0.18, 0.04]), 9, Color("#f2e6d8"), Color("#cdbba6"), true, 0.06)
	b.use(Mats.m("foliage"))
	var layers := 9
	for i in layers:
		var t := float(i) / (layers - 1)
		var y := 2.0 + t * (h - 2.5)
		var r := lerpf(3.2, 0.5, pow(t, 0.9))
		var cd := Color("#1f4a2e").lerp(Color("#2f6a3c"), t)
		var prof: Array = [Vector2(0.0, 0.5), Vector2(r * 0.45, 0.2), Vector2(r, -0.7), Vector2(r * 0.9, -0.95), Vector2(r * 0.55, -0.55), Vector2(0.0, -0.35)]
		b.pushv(Vector3(0, y, 0), Vector3(0, b.rng.randf() * 360, 0), Vector3.ONE * (1.0 + 0.1 * sin(i * 2.3)))
		b.lathe(prof, 14, cd.lightened(0.05), cd.darkened(0.2), 0.22, 2.2)
		b.pop()
		# 針葉簇細節
		for k in 10:
			var a := b.rng.randf() * TAU
			var rr := r * b.rng.randf_range(0.7, 1.0)
			b.push(_look(Vector3(cos(a) * rr, y - 0.7, sin(a) * rr), Vector3(cos(a), -0.4, sin(a)), 0.0))
			b.leaf(0.9, 0.35, 0.2, cd.lightened(0.08), cd.darkened(0.1), 0.2, 3)
			b.pop()

static func _tree_maple(b: MeshKit.Builder) -> void:
	b.use(Mats.m("bark_grey"))
	var path := _curve(Vector3.ZERO, Vector3(0, 1, 0), 3.8, 7, Vector3(-0.4, 0, 0.3))
	b.tube(path, _radii(7, 0.4, 0.17, 0.35), 10, Color("#ffffff"), Color("#d8cfc4"), true, 0.1)
	var tips: Array[Vector3] = []
	for k in 6:
		var a := TAU * k / 6.0 + b.rng.randf() * 0.5
		tips.append(_branch(b, path[4 + (k % 3)], Vector3(cos(a), 0.8, sin(a)), 2.6, 0.17, 0.05, Vector3(0, -0.4, 0), Color("#f0e6da"), 4, 6))
	var cols := [Color("#c0392b"), Color("#e2761b"), Color("#e8a317"), Color("#9e2a1a"), Color("#d4561a")]
	_foliage(b, path[6] + Vector3(0, 2.1, 0), 3.1, cols, 6, 22, 0.75, true, 0.8)
	for tp in tips:
		_foliage(b, tp + Vector3(0, 0.8, 0), 1.9, cols, 3, 12, 0.7, true, 0.8)

static func _tree_palm(b: MeshKit.Builder) -> void:
	b.use(Mats.m("bark"))
	var n := 16
	var path := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in n:
		var t := float(i) / (n - 1)
		path.append(Vector3(sin(t * 1.6) * 1.3, t * 8.5, 0.0) * 1.0)
		rs.append(0.3 - 0.07 * t + 0.045 * (1.0 if i % 2 == 0 else -0.2))
	b.tube(path, rs, 9, Color("#ffffff"), Color("#dcc8b0"), true, 0.04)
	var top := path[n - 1]
	b.use(Mats.m("plant"))
	for k in 11:
		var a := TAU * k / 11.0 + b.rng.randf() * 0.3
		var dir := Vector3(cos(a), 0.5 + b.rng.randf() * 0.3, sin(a)).normalized()
		var length := b.rng.randf_range(4.8, 6.2)
		var droop := Vector3(0, -length * 0.65, 0)
		var fp := _curve(top, dir, length, 8, droop)
		var gcol := Color("#2f7a2f").lerp(Color("#5aa83a"), b.rng.randf())
		b.tube(fp, _radii(8, 0.07, 0.015), 4, gcol.darkened(0.15), gcol, true)
		for j in range(1, 8):
			var tj := float(j) / 8.0
			var side := (fp[j] - fp[j - 1]).cross(Vector3.UP).normalized()
			var fwd := (fp[j] - fp[j - 1]).normalized()
			for sgn in [-1.0, 1.0]:
				b.push(_look(fp[j], (side * sgn + fwd * 0.55 + Vector3(0, -0.5, 0)), 0.0))
				b.leaf(1.9 * (1.0 - tj * 0.55) + 0.4, 0.26, 0.3, gcol.darkened(0.05), gcol.lightened(0.15), 0.4, 3)
				b.pop()
	b.use(Mats.m("bark"))
	for k in 4:
		var a := TAU * k / 4.0
		b.blob(top + Vector3(cos(a) * 0.2, -0.1, sin(a) * 0.2), Vector3(0.14, 0.18, 0.14), 4, 6, 0.1, 1.0, Color("#6b4a2a"))

static func _tree_dead(b: MeshKit.Builder) -> void:
	b.use(Mats.m("bark_grey"))
	var n := 9
	var path := PackedVector3Array()
	for i in n:
		var t := float(i) / (n - 1)
		path.append(Vector3(sin(t * 5.0) * 0.35, t * 6.5, cos(t * 4.0) * 0.3))
	b.tube(path, _radii(n, 0.5, 0.12, 0.35), 8, Color("#ffffff"), Color("#d4cabe"), false, 0.18)
	b.use(Mats.m("bark_grey"))
	# 斷口
	b.pushv(path[n - 1], Vector3(12, 0, 8))
	b.lathe([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.06, 0.18), Vector2(0.0, 0.3)], 6, Color("#e4dccf"))
	b.pop()
	for k in 7:
		var t := b.rng.randf_range(0.3, 0.95)
		var sp := path[int(t * (n - 1))]
		var a := b.rng.randf() * TAU
		var dir := Vector3(cos(a), b.rng.randf_range(0.2, 0.9), sin(a))
		var len := b.rng.randf_range(1.2, 3.0) * (1.2 - t * 0.5)
		var tip := _branch(b, sp, dir, len, 0.13, 0.03, Vector3(b.rng.randf_range(-0.5, 0.5), -0.3, b.rng.randf_range(-0.5, 0.5)), Color("#f0e8dc"), 5, 5)
		if b.rng.randf() < 0.7:
			for j in 2:
				var a2 := b.rng.randf() * TAU
				_branch(b, sp.lerp(tip, 0.6), Vector3(cos(a2), 0.5, sin(a2)), len * 0.4, 0.05, 0.015, Vector3(0, -0.1, 0), Color("#e8e0d4"), 3, 4)
	# 根與蘑菇
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		_branch(b, Vector3(0, 0.5, 0), Vector3(cos(a), -0.3, sin(a)), 1.2, 0.22, 0.04, Vector3(0, -0.4, 0), Color("#ddd4c8"), 4, 5)

# ---------------- 花與植物 ----------------
static func _stem(b: MeshKit.Builder, h: float, r: float, bend: Vector3, col := Color("#3c7a35")) -> PackedVector3Array:
	b.use(Mats.m("plant"))
	var p := _curve(Vector3.ZERO, Vector3.UP, h, 6, bend)
	b.tube(p, _radii(6, r, r * 0.7), 5, col.darkened(0.1), col, true)
	return p

static func _simple_leaf(b: MeshKit.Builder, pos: Vector3, dir: Vector3, size: float, col: Color) -> void:
	b.use(Mats.m("plant"))
	b.push(_look(pos, dir, 0.0))
	b.leaf(size, size * 0.5, 0.35, col.darkened(0.08), col.lightened(0.08), 0.35, 4)
	b.pop()

static func _petal_ring(b: MeshKit.Builder, center: Vector3, n: int, length: float, width: float, tilt: float, cup: float, col: Color, col2: Color, phase := 0.0, elev := 0.0) -> void:
	b.use(Mats.m("petal"))
	for k in n:
		var a := TAU * k / n + phase
		b.pushv(center, Vector3(0, rad_to_deg(a), 0))
		b.push(Transform3D(Basis.from_euler(Vector3(deg_to_rad(90.0 - elev) * 1.0 - 0.0, 0, 0)) * Basis.from_euler(Vector3(-deg_to_rad(rad_to_deg(tilt) * 0.0), 0, 0)), Vector3.ZERO))
		b.petal(length, width, cup, col, col2, tilt, 4)
		b.pop()
		b.pop()

static func _rose(b: MeshKit.Builder) -> void:
	var p := _stem(b, 0.7, 0.018, Vector3(0.06, 0, 0.04))
	for k in 5:
		_simple_leaf(b, p[1 + k % 3] , Vector3(cos(k * 2.4), 0.4, sin(k * 2.4)), 0.16, Color("#2e6b2c"))
	var top := p[5]
	b.use(Mats.m("plant"))
	for k in 6:
		b.push(_look(p[k % 5], Vector3(cos(k * 1.9), -0.3, sin(k * 1.9))))
		b.cone(0.012, 0.035, 4, Color("#5a3a2a"))
		b.pop()
	# 花苞與層層花瓣
	var red := Color("#c0152b")
	var dark := Color("#7d0a1a")
	b.use(Mats.m("petal"))
	b.blob(top + Vector3(0, 0.02, 0), Vector3(0.03, 0.04, 0.03), 4, 6, 0.1, 1, dark)
	var phase := 0.0
	for ring in 4:
		var n := 4 + ring * 2
		var elev := 55.0 - ring * 13.0
		_petal_ring(b, top + Vector3(0, 0.0 + ring * 0.005, 0), n, 0.06 + ring * 0.014, 0.055 + ring * 0.01, 0.55 - ring * 0.1, 0.5, red.lerp(dark, 0.4 - ring * 0.1), red.lightened(0.05 * ring), phase, elev)
		phase += 0.5
	b.use(Mats.m("plant"))
	for k in 5:
		var a := TAU * k / 5.0
		b.push(_look(top + Vector3(0, -0.01, 0), Vector3(cos(a), -0.3, sin(a))))
		b.leaf(0.07, 0.02, 0.3, Color("#2e6b2c"), Color("#3f8a3a"), 0.2, 3)
		b.pop()

static func _flower_pink(b: MeshKit.Builder) -> void:
	var p := _stem(b, 0.55, 0.012, Vector3(0.05, 0, 0))
	var top := p[5]
	for k in 4:
		_simple_leaf(b, p[1 + k], Vector3(cos(k * 2.0), 0.6, sin(k * 2.0)), 0.1, Color("#3f8a3a"))
	_petal_ring(b, top, 8, 0.09, 0.06, 0.15, 0.3, Color("#f08cb3"), Color("#ffc4dc"), 0.0, 60.0)
	_petal_ring(b, top + Vector3(0, 0.005, 0), 8, 0.08, 0.055, 0.2, 0.3, Color("#e86aa0"), Color("#ffb0d0"), 0.4, 70.0)
	b.use(Mats.m("petal"))
	b.blob(top + Vector3(0, 0.012, 0), Vector3(0.02, 0.012, 0.02), 4, 8, 0.15, 3, Color("#f2c230"))

static func _sunflower(b: MeshKit.Builder) -> void:
	var p := _stem(b, 1.5, 0.03, Vector3(0.18, 0, 0.0), Color("#4a8a2e"))
	var top := p[5]
	for k in 6:
		_simple_leaf(b, p[1 + k % 4], Vector3(cos(k * 1.7), 0.35, sin(k * 1.7)), 0.34, Color("#3f7d2a"))
	b.push(Transform3D(Basis.from_euler(Vector3(deg_to_rad(-35), 0, 0)), top))
	# 圓盤花心
	b.use(Mats.m("wood_dark"))
	b.lathe([Vector2(0, 0.0), Vector2(0.13, 0.0), Vector2(0.14, 0.03), Vector2(0.1, 0.055), Vector2(0.0, 0.07)], 14, Color("#3d2412"), Color("#5a3a1c"), 0.04, 6.0)
	# 內外花瓣
	for ring in 2:
		var n := 22 if ring == 0 else 20
		for k in n:
			var a := TAU * (k + ring * 0.5) / n
			b.pushv(Vector3(0, 0.01 + ring * 0.008, 0), Vector3(0, rad_to_deg(a), 0))
			b.use(Mats.m("petal"))
			b.push(Transform3D(Basis.from_euler(Vector3(deg_to_rad(86 - ring * 6), 0, 0)), Vector3(0, 0, 0.09)))
			b.petal(0.17, 0.05, 0.3, Color("#e9a615") if ring == 0 else Color("#f5c01c"), Color("#fbd84a"), 0.1, 4)
			b.pop()
			b.pop()
	b.use(Mats.m("plant"))
	for k in 12:
		var a := TAU * k / 12.0
		b.push(_look(Vector3(0, -0.005, 0), Vector3(cos(a), -0.2, sin(a))))
		b.leaf(0.09, 0.04, 0.3, Color("#3d7a28"), Color("#4a8a30"), 0.2, 3)
		b.pop()
	b.pop()

static func _daisy(b: MeshKit.Builder) -> void:
	var p := _stem(b, 0.4, 0.008, Vector3(0.03, 0, 0.02))
	var top := p[5]
	_simple_leaf(b, p[1], Vector3(1, 0.5, 0.2), 0.08, Color("#4a8a35"))
	_simple_leaf(b, p[2], Vector3(-1, 0.5, 0.1), 0.08, Color("#4a8a35"))
	_petal_ring(b, top, 14, 0.075, 0.022, 0.1, 0.1, Color("#f5f5f0"), Color("#ffffff"), 0.0, 82.0)
	_petal_ring(b, top + Vector3(0, 0.004, 0), 13, 0.07, 0.022, 0.12, 0.1, Color("#eeeee8"), Color("#ffffff"), 0.25, 86.0)
	b.use(Mats.m("petal"))
	b.blob(top + Vector3(0, 0.008, 0), Vector3(0.02, 0.014, 0.02), 4, 8, 0.15, 3, Color("#f2b61e"))

static func _lavender(b: MeshKit.Builder) -> void:
	b.use(Mats.m("plant"))
	for s in 5:
		var a := TAU * s / 5.0 + 0.3
		var base := Vector3(cos(a) * 0.04, 0, sin(a) * 0.04)
		var dir := Vector3(cos(a) * 0.25, 1, sin(a) * 0.25)
		var path := _curve(base, dir, 0.55 + b.rng.randf() * 0.15, 5, Vector3(cos(a) * 0.06, 0, sin(a) * 0.06))
		b.tube(path, _radii(5, 0.008, 0.005), 4, Color("#6c8a55"), Color("#7a9a60"), true)
		for j in 9:
			var t := 0.52 + j * 0.055
			var idx := mini(int(t * 4.0), 4)
			var pos: Vector3 = path[idx].lerp(path[mini(idx + 1, 4)], fposmod(t * 4.0, 1.0))
			var sz := 0.016 - j * 0.0009
			b.use(Mats.m("petal"))
			for k in 2:
				var aa := j * 1.9 + k * PI
				b.blob(pos + Vector3(cos(aa) * 0.008, 0, sin(aa) * 0.008), Vector3(sz, sz * 1.3, sz), 3, 5, 0.1, 2, Color("#7e57c2").lerp(Color("#a98ad6"), j / 9.0))
	b.use(Mats.m("plant"))
	for k in 8:
		var a := TAU * k / 8.0
		b.push(_look(Vector3(0, 0.02, 0), Vector3(cos(a), 1.4, sin(a))))
		b.leaf(0.28, 0.025, 0.35, Color("#6f8c5a"), Color("#8aa874"), 0.1, 3)
		b.pop()

static func _wildflower(b: MeshKit.Builder) -> void:
	var cols := [[Color("#f4f0e0"), Color("#f2c230")], [Color("#8a6fd6"), Color("#f2e56a")], [Color("#f6d44a"), Color("#c47a1a")], [Color("#7fb2e8"), Color("#ffffff")]]
	for s in 4:
		var a := TAU * s / 4.0
		b.pushv(Vector3(cos(a) * 0.07, 0, sin(a) * 0.07), Vector3(b.rng.randf_range(-12, 12), b.rng.randf() * 360, b.rng.randf_range(-12, 12)), Vector3.ONE * b.rng.randf_range(0.7, 1.0))
		var p := _stem(b, 0.28 + b.rng.randf() * 0.1, 0.006, Vector3(0.03, 0, 0))
		var c: Array = cols[s % cols.size()]
		_petal_ring(b, p[5], 5, 0.04, 0.03, 0.2, 0.2, c[0], c[0].lightened(0.2), 0.0, 55.0)
		b.use(Mats.m("petal"))
		b.blob(p[5] + Vector3(0, 0.006, 0), Vector3(0.01, 0.007, 0.01), 3, 6, 0.1, 2, c[1])
		_simple_leaf(b, p[2], Vector3(1, 0.5, 0), 0.05, Color("#4a8a35"))
		b.pop()

static func _fern(b: MeshKit.Builder) -> void:
	b.use(Mats.m("plant"))
	for k in 10:
		var a := TAU * k / 10.0 + b.rng.randf() * 0.3
		var dir := Vector3(cos(a), 0.9 + b.rng.randf() * 0.5, sin(a))
		var length := b.rng.randf_range(0.65, 0.95)
		var fp := _curve(Vector3.ZERO, dir, length, 7, Vector3(cos(a), -1.3, sin(a)) * length * 0.55)
		var gc := Color("#2e7a35").lerp(Color("#58a83f"), b.rng.randf())
		b.tube(fp, _radii(7, 0.012, 0.004), 4, gc.darkened(0.1), gc, true)
		for j in range(1, 7):
			var tj := float(j) / 6.0
			var fwd := (fp[j] - fp[j - 1]).normalized()
			var side := fwd.cross(Vector3.UP).normalized()
			for sgn in [-1.0, 1.0]:
				b.push(_look(fp[j], side * sgn + fwd * 0.4 + Vector3(0, -0.15, 0)))
				b.leaf(0.2 * (1.0 - tj * 0.7) + 0.03, 0.05, 0.2, gc.darkened(0.05), gc.lightened(0.12), 0.3, 3)
				b.pop()

static func _bush(b: MeshKit.Builder) -> void:
	var cols := [Color("#3d7a35"), Color("#4a8a3a"), Color("#2f6a2e"), Color("#58963f")]
	b.use(Mats.m("bark"))
	for k in 5:
		var a := TAU * k / 5.0
		_branch(b, Vector3.ZERO, Vector3(cos(a) * 0.5, 1, sin(a) * 0.5), 0.6, 0.03, 0.012, Vector3.ZERO, Color("#d8c4b0"), 3, 4)
	_foliage(b, Vector3(0, 0.55, 0), 0.75, cols, 5, 14, 0.28, false, 0.72)
	b.use(Mats.m("petal"))
	for k in 6:
		var d := Vector3(b.rng.randf_range(-1, 1), b.rng.randf_range(0, 1), b.rng.randf_range(-1, 1)).normalized()
		b.blob(Vector3(0, 0.55, 0) + d * 0.7, Vector3(0.035, 0.035, 0.035), 3, 6, 0.05, 1, Color("#c0392b"))

static func _mushroom(b: MeshKit.Builder) -> void:
	for k in 3:
		var s: float = [1.0, 0.65, 0.45][k]
		var off := Vector3(cos(k * 2.3) * 0.12, 0, sin(k * 2.3) * 0.12) * (1 if k > 0 else 0)
		b.pushv(off, Vector3(b.rng.randf_range(-10, 10), 0, b.rng.randf_range(-10, 10)), Vector3.ONE * s)
		b.use(Mats.m("skin"))
		b.lathe([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.045, 0.03), Vector2(0.032, 0.12), Vector2(0.03, 0.2)], 8, Color("#efe6d2"), Color("#d8ccb2"), 0.1)
		b.use(Mats.m("mushroom_cap"))
		var cap := Color("#c0392b") if k != 1 else Color("#b8763a")
		b.lathe([Vector2(0.0, 0.215), Vector2(0.045, 0.2), Vector2(0.1, 0.205), Vector2(0.14, 0.235), Vector2(0.13, 0.285), Vector2(0.09, 0.325), Vector2(0.0, 0.345)], 14, cap.darkened(0.25), cap, 0.04, 3.0)
		b.use(Mats.m("skin"))
		if k != 1:
			for j in 9:
				var a := b.rng.randf() * TAU
				var rr := b.rng.randf() * 0.09
				var y := 0.34 - (rr / 0.09) * (rr / 0.09) * 0.1
				b.blob(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.013, 0.007, 0.013), 3, 6, 0.1, 1, Color("#f7f2e6"))
		b.pop()

static func _lily(b: MeshKit.Builder) -> void:
	b.use(Mats.m("water_plant"))
	for k in 3:
		var a := TAU * k / 3.0
		b.pushv(Vector3(cos(a) * 0.55, 0.02, sin(a) * 0.55), Vector3(0, b.rng.randf() * 360, 0), Vector3.ONE * (0.8 + k * 0.15))
		# 帶缺口的圓盤
		var pts := PackedVector3Array()
		var cols := PackedColorArray()
		var segs := 18
		for r in 3:
			for c in segs + 1:
				var aa := TAU * 0.04 + (TAU * 0.92) * c / segs
				var rad := 0.4 * r / 2.0
				pts.append(Vector3(cos(aa) * rad, 0.03 * sin(r * 1.2) + (0.02 if r == 2 else 0.0), sin(aa) * rad))
				cols.append(Color("#2f7a3a").lerp(Color("#58a84a"), r / 2.0))
		b.grid(pts, cols, 3, segs, Vector2.ONE, true)
		b.grid(pts.duplicate(), cols, 3, segs, Vector2.ONE, false)
		b.pop()
	# 蓮花
	_petal_ring(b, Vector3(0.0, 0.05, 0.0), 8, 0.2, 0.1, 0.15, 0.5, Color("#f4a6c6"), Color("#ffe3ee"), 0.0, 50.0)
	_petal_ring(b, Vector3(0.0, 0.07, 0.0), 6, 0.17, 0.09, 0.2, 0.5, Color("#f8bdd6"), Color("#fff2f7"), 0.4, 70.0)
	b.use(Mats.m("petal"))
	b.blob(Vector3(0, 0.1, 0), Vector3(0.03, 0.02, 0.03), 3, 6, 0.1, 1, Color("#f2c230"))

static func _reed(b: MeshKit.Builder) -> void:
	b.use(Mats.m("water_plant"))
	for k in 9:
		var a := TAU * k / 9.0
		var base := Vector3(cos(a), 0, sin(a)) * b.rng.randf_range(0.0, 0.18)
		var h := b.rng.randf_range(0.9, 1.5)
		var path := _curve(base, Vector3(cos(a) * 0.12, 1, sin(a) * 0.12), h, 5, Vector3(cos(a) * 0.15, 0, sin(a) * 0.15))
		b.tube(path, _radii(5, 0.012, 0.006), 4, Color("#5a8a3a"), Color("#8aa84a"), true)
		if k % 3 == 0:
			b.use(Mats.m("wood_dark"))
			b.pushv(path[3], Vector3.ZERO)
			b.lathe([Vector2(0, 0), Vector2(0.025, 0.02), Vector2(0.03, 0.12), Vector2(0.02, 0.22), Vector2(0, 0.24)], 6, Color("#5c3a22"))
			b.pop()
			b.use(Mats.m("water_plant"))

static func _grass_tuft(b: MeshKit.Builder) -> void:
	b.use(Mats.m("plant"))
	for k in 14:
		var a := b.rng.randf() * TAU
		var dist := b.rng.randf() * 0.12
		var h := b.rng.randf_range(0.25, 0.55)
		var c := Color("#4a8a35").lerp(Color("#7fb04a"), b.rng.randf())
		b.push(_look(Vector3(cos(a) * dist, 0, sin(a) * dist), Vector3(cos(a) * 0.35, 1, sin(a) * 0.35)))
		b.leaf(h, 0.035, 0.45, c.darkened(0.2), c.lightened(0.1), 0.0, 3)
		b.pop()

# ---------------- 石頭 ----------------
static func _rock(b: MeshKit.Builder, sx: float, sy: float, sz: float, amp: float, c1: Color, c2: Color) -> void:
	b.use(Mats.m("rock"))
	b.blob(Vector3(0, sy * 0.45, 0), Vector3(sx, sy, sz), 9, 14, amp, 1.4, c1, c2, 0.35)
	b.blob(Vector3(sx * 0.35, sy * 0.25, -sz * 0.2), Vector3(sx * 0.45, sy * 0.5, sz * 0.45), 6, 9, amp * 1.4, 2.0, c1.lightened(0.05), c2, 0.3)

static func _rock_mountain(b: MeshKit.Builder) -> void:
	b.use(Mats.m("rock"))
	var base := Color("#6d6a66")
	# 疊層的不規則稜角岩
	for k in 4:
		var off := Vector3(b.rng.randf_range(-1.2, 1.2), 0, b.rng.randf_range(-1.2, 1.2))
		var s := Vector3(b.rng.randf_range(1.3, 2.3), b.rng.randf_range(1.8, 3.8), b.rng.randf_range(1.2, 2.2))
		b.blob(off + Vector3(0, s.y * 0.4, 0), s, 5, 7, 0.45, 1.8, base.darkened(b.rng.randf() * 0.15), base.lightened(0.25), 0.3)
	b.blob(Vector3(0, 3.8, 0), Vector3(1.0, 1.2, 0.9), 4, 6, 0.4, 2.0, Color("#8f8b84"), Color("#b4afa6"))

static func _rock_cracked(b: MeshKit.Builder) -> void:
	b.use(Mats.m("rock"))
	var c1 := Color("#74706a")
	var c2 := Color("#9a958c")
	for side in [-1.0, 1.0]:
		b.pushv(Vector3(side * 0.16, 0, 0), Vector3(0, 0, side * 2.0))
		b.blob(Vector3(side * 0.7, 0.8, 0), Vector3(0.85, 1.0, 1.2), 8, 12, 0.22, 1.7, c1, c2, 0.3)
		b.pop()
	b.blob(Vector3(0, 0.7, 0), Vector3(0.12, 0.9, 1.0), 5, 8, 0.2, 2.0, Color("#1c1a18"), Color("#2a2724"), 0.3)

static func _rock_river(b: MeshKit.Builder) -> void:
	b.use(Mats.m("rock"))
	var cols := [Color("#8e8c86"), Color("#a09580"), Color("#6f7578"), Color("#9c9a95"), Color("#7b7064"), Color("#b0aca2")]
	for k in 8:
		var a := b.rng.randf() * TAU
		var d := b.rng.randf_range(0.0, 0.55)
		var s := b.rng.randf_range(0.1, 0.22)
		b.blob(Vector3(cos(a) * d, s * 0.35, sin(a) * d), Vector3(s * 1.2, s * 0.6, s), 5, 8, 0.1, 1.5, cols[k % cols.size()].darkened(0.1), cols[k % cols.size()].lightened(0.1), 0.35)

static func _rock_moss(b: MeshKit.Builder) -> void:
	_rock(b, 1.3, 1.0, 1.2, 0.25, Color("#6a6a62"), Color("#8c8c82"))
	b.use(Mats.m("plant"))
	for k in 5:
		var a := b.rng.randf() * TAU
		var d := b.rng.randf_range(0.0, 0.6)
		b.blob(Vector3(cos(a) * d, 0.75 + 0.2 * (1.0 - d), sin(a) * d), Vector3(0.5, 0.22, 0.45), 5, 8, 0.3, 2.0, Color("#3f6a2a"), Color("#6a9a3a"))
	b.blob(Vector3(0.0, 0.2, 0.0), Vector3(1.38, 0.3, 1.28), 4, 12, 0.3, 2.5, Color("#35602a"), Color("#4a7a30"), 0.3)

## 碰撞半徑（用於樹幹等）
static func trunk_radius(kind: String) -> float:
	match kind:
		"tree_forest": return 0.6
		"tree_round": return 0.38
		"tree_pine": return 0.45
		"tree_maple": return 0.42
		"tree_palm": return 0.3
		"tree_dead": return 0.45
		"rock_boulder": return 1.3
		"rock_mountain": return 1.6
		"rock_cracked": return 1.3
		"rock_moss": return 1.1
	return 0.0
