class_name VehicleModels
extends RefCounted
## 車輛模型：家用轎車、SUV、越野車、腳踏車、船。
## build(kind, variant) 回傳 {body: Node3D, wheels: [{pos, radius, front, node}], size: Vector3, seat: Vector3}

static var _meshes: Dictionary = {}

const SEDAN_COLORS := [Color("#f2f2f0"), Color("#a9adb3"), Color("#1f2f55")]
const SUV_COLORS := [Color("#1a1b1d"), Color("#2c4a38"), Color("#6c6f73")]
const OFFROAD_COLORS := [Color("#5a6140"), Color("#c2a878"), Color("#40444a")]

static func _mi(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi

static func _part(key: String, fn: Callable) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var b := MeshKit.Builder.new(hash(key))
	fn.call(b)
	var m := b.build()
	_meshes[key] = m
	return m

static func build(kind: String, variant := 0) -> Dictionary:
	match kind:
		"sedan": return _car("sedan", variant)
		"suv": return _car("suv", variant)
		"offroad": return _car("offroad", variant)
		"bicycle": return _bicycle(variant)
		"boat": return _boat(variant)
	return {}

static func _wheel_mesh(key: String, r: float, w: float, tread: bool, rim_col: Color) -> ArrayMesh:
	return _part(key, func(b: MeshKit.Builder):
		b.pushv(Vector3.ZERO, Vector3(0, 0, 90))
		b.use(Mats.m("rubber"))
		var prof: Array = [Vector2(r * 0.62, -w * 0.5), Vector2(r * 0.9, -w * 0.5), Vector2(r * 0.99, -w * 0.4), Vector2(r, -w * 0.3)]
		if tread:
			for k in 6:
				prof.append(Vector2(r, -w * 0.3 + w * 0.6 * k / 5.0))
				prof.append(Vector2(r * 1.045, -w * 0.3 + w * 0.6 * (k + 0.5) / 5.0))
		prof.append_array([Vector2(r, w * 0.3), Vector2(r * 0.99, w * 0.4), Vector2(r * 0.9, w * 0.5), Vector2(r * 0.62, w * 0.5)])
		b.lathe(prof, 20, Color(0.9, 0.9, 0.9))
		b.use(Mats.m("metal"))
		b.lathe([Vector2(r * 0.15, w * 0.46), Vector2(r * 0.62, w * 0.5), Vector2(r * 0.64, w * 0.42), Vector2(r * 0.6, -w * 0.4), Vector2(r * 0.18, -w * 0.38)], 20, rim_col)
		b.pop()
		# 輪輻
		b.use(Mats.m("metal"))
		for k in 5:
			var a := TAU * k / 5.0
			b.pushv(Vector3(w * 0.45, 0, 0), Vector3(rad_to_deg(a), 0, 0))
			b.rbox(Vector3(w * 0.06, r * 0.55, r * 0.11), 0.01, 1, rim_col.darkened(0.05), Vector3(0, r * 0.34, 0))
			b.pop()
		b.rbox(Vector3(w * 0.12, r * 0.2, r * 0.2), 0.02, 2, Color("#9a9a9a"), Vector3(w * 0.47, 0, 0))
	)

static func _car(type: String, v: int) -> Dictionary:
	var body := Node3D.new()
	var col: Color
	var L: float
	var W: float
	var wr: float
	var ww: float
	var clearance: float
	var cabin_h: float
	match type:
		"sedan":
			col = SEDAN_COLORS[v % 3]; L = 4.6; W = 1.82; wr = 0.34; ww = 0.22; clearance = 0.16; cabin_h = 0.58
		"suv":
			col = SUV_COLORS[v % 3]; L = 4.8; W = 1.95; wr = 0.4; ww = 0.27; clearance = 0.24; cabin_h = 0.72
		_:
			col = OFFROAD_COLORS[v % 3]; L = 4.3; W = 1.9; wr = 0.46; ww = 0.32; clearance = 0.34; cabin_h = 0.7
	var key := "car_%s_%d" % [type, v]
	var base_y := clearance + wr * 0.55
	body.add_child(_mi(_part(key, func(b: MeshKit.Builder):
		var half := L * 0.5
		b.use(Mats.m("paint"))
		var lower_h := 0.62 if type != "offroad" else 0.78
		# 下車身（圓角）
		b.rbox(Vector3(W, lower_h, L), 0.22, 4, col, Vector3(0, base_y + lower_h * 0.5, 0))
		# 引擎蓋與行李箱的微傾面
		var hood_len := L * (0.3 if type != "offroad" else 0.26)
		b.pushv(Vector3(0, base_y + lower_h - 0.02, half - hood_len * 0.5 - 0.1), Vector3(-4, 0, 0))
		b.rbox(Vector3(W - 0.06, 0.12, hood_len), 0.05, 2, col.lightened(0.04))
		b.pop()
		var trunk_len := L * (0.2 if type == "sedan" else 0.12)
		b.pushv(Vector3(0, base_y + lower_h - 0.03, -half + trunk_len * 0.5 + 0.1), Vector3(3, 0, 0))
		b.rbox(Vector3(W - 0.06, 0.1, trunk_len), 0.04, 2, col)
		b.pop()
		# 車廂
		var cab_len := L * (0.46 if type == "sedan" else 0.6)
		var cab_z := -L * (0.03 if type == "sedan" else 0.1)
		var cab_y := base_y + lower_h + cabin_h * 0.5 - 0.06
		b.use(Mats.m("glass_dark"))
		b.rbox(Vector3(W - 0.18, cabin_h, cab_len), 0.2, 3, Color.WHITE, Vector3(0, cab_y, cab_z))
		b.use(Mats.m("paint"))
		# 車頂
		b.rbox(Vector3(W - 0.2, 0.07, cab_len - 0.2), 0.03, 2, col, Vector3(0, cab_y + cabin_h * 0.5 + 0.02, cab_z - 0.02))
		# A/B/C 柱
		for sx in [-1, 1]:
			b.pushv(Vector3(sx * (W * 0.5 - 0.1), cab_y, cab_z + cab_len * 0.5 - 0.05), Vector3(30, 0, 0))
			b.rbox(Vector3(0.06, cabin_h + 0.05, 0.07), 0.02, 1, col)
			b.pop()
			b.rbox(Vector3(0.06, cabin_h, 0.08), 0.02, 1, col, Vector3(sx * (W * 0.5 - 0.09), cab_y, cab_z - cab_len * 0.12))
			b.pushv(Vector3(sx * (W * 0.5 - 0.1), cab_y, cab_z - cab_len * 0.5 + 0.05), Vector3(-30 if type == "sedan" else -8, 0, 0))
			b.rbox(Vector3(0.07, cabin_h + 0.05, 0.1), 0.02, 1, col)
			b.pop()
		# 車門縫線與把手
		b.use(Mats.m("rubber"))
		for sx in [-1, 1]:
			for zz in [cab_z + cab_len * 0.38, cab_z - cab_len * 0.12, cab_z - cab_len * 0.5]:
				b.rbox(Vector3(0.012, lower_h * 0.85, 0.014), 0.004, 1, Color(0.7, 0.7, 0.7), Vector3(sx * (W * 0.5 + 0.002), base_y + lower_h * 0.52, zz))
		b.use(Mats.m("metal"))
		for sx in [-1, 1]:
			for zz in [cab_z + cab_len * 0.18, cab_z - cab_len * 0.32]:
				b.rbox(Vector3(0.02, 0.025, 0.13), 0.01, 1, Color("#cfcfcf"), Vector3(sx * (W * 0.5 + 0.01), base_y + lower_h * 0.78, zz))
			# 後照鏡
			b.pushv(Vector3(sx * (W * 0.5 + 0.1), base_y + lower_h + 0.12, cab_z + cab_len * 0.5 - 0.1), Vector3(0, sx * 10, 0))
			b.use(Mats.m("paint"))
			b.rbox(Vector3(0.12, 0.1, 0.07), 0.03, 2, col)
			b.pop()
			b.use(Mats.m("metal"))
		# 保險桿（深色塑膠）與格柵
		b.use(Mats.m("plastic"))
		b.rbox(Vector3(W - 0.02, 0.22, 0.2), 0.08, 3, Color("#2a2c2f"), Vector3(0, base_y + 0.14, half - 0.05))
		b.rbox(Vector3(W - 0.02, 0.22, 0.2), 0.08, 3, Color("#2a2c2f"), Vector3(0, base_y + 0.14, -half + 0.05))
		b.rbox(Vector3(W * 0.5, 0.14, 0.04), 0.03, 2, Color("#16181a"), Vector3(0, base_y + lower_h * 0.62, half + 0.0))
		b.use(Mats.m("metal"))
		for k in 4:
			b.rbox(Vector3(W * 0.46, 0.012, 0.02), 0.005, 1, Color("#8a8d91"), Vector3(0, base_y + lower_h * 0.62 - 0.045 + k * 0.03, half + 0.03))
		# 車燈
		b.use(Mats.m("headlight"))
		for sx in [-1, 1]:
			b.blob(Vector3(sx * (W * 0.5 - 0.3), base_y + lower_h * 0.6, half - 0.02), Vector3(0.17, 0.065, 0.06), 6, 10, 0.03, 2.0, Color("#fff8e0"))
		b.use(Mats.m("taillight"))
		for sx in [-1, 1]:
			b.blob(Vector3(sx * (W * 0.5 - 0.25), base_y + lower_h * 0.62, -half + 0.02), Vector3(0.17, 0.06, 0.05), 6, 10, 0.03, 2.0, Color.WHITE)
		# 車牌
		b.use(Mats.m("sign"))
		b.rbox(Vector3(0.44, 0.14, 0.015), 0.005, 1, Color("#f5f3ea"), Vector3(0, base_y + 0.15, -half - 0.03))
		b.rbox(Vector3(0.44, 0.14, 0.015), 0.005, 1, Color("#f5f3ea"), Vector3(0, base_y + 0.16, half + 0.07))
		b.rbox(Vector3(0.4, 0.04, 0.017), 0.003, 1, Color("#1a3a8a"), Vector3(0, base_y + 0.185, -half - 0.032))
		# 車頂行李架 / 保護桿
		b.use(Mats.m("metal_dull"))
		if type != "sedan":
			var top := cab_y + cabin_h * 0.5 + 0.08
			for sx in [-1, 1]:
				b.rbox(Vector3(0.04, 0.05, cab_len - 0.3), 0.015, 1, Color("#303236"), Vector3(sx * (W * 0.5 - 0.3), top, cab_z))
			for k in 4:
				b.rbox(Vector3(W - 0.6, 0.03, 0.04), 0.012, 1, Color("#303236"), Vector3(0, top + 0.02, cab_z - cab_len * 0.4 + k * cab_len * 0.27))
		if type == "offroad":
			# 前保護桿（管）
			var bar := PackedVector3Array([Vector3(-0.8, base_y + 0.2, half + 0.12), Vector3(-0.8, base_y + 0.62, half + 0.16), Vector3(0.8, base_y + 0.62, half + 0.16), Vector3(0.8, base_y + 0.2, half + 0.12)])
			b.tube(bar, PackedFloat32Array([0.035, 0.035, 0.035, 0.035]), 8, Color("#26282b"), Color("#26282b"), true)
			b.rbox(Vector3(1.4, 0.06, 0.1), 0.02, 1, Color("#26282b"), Vector3(0, base_y + 0.3, half + 0.14))
			# 備胎、油桶、通氣管
			b.use(Mats.m("rubber"))
			b.pushv(Vector3(0, base_y + lower_h * 0.8, -half - 0.2), Vector3(90, 0, 0))
			b.cylinder(wr * 0.9, wr * 0.9, 0.3, 16, Color.WHITE)
			b.pop()
			b.use(Mats.m("paint"))
			b.rbox(Vector3(0.35, 0.45, 0.16), 0.03, 1, Color("#8a2f28"), Vector3(W * 0.5 - 0.35, cab_y + cabin_h * 0.5 + 0.3, cab_z - 0.4))
			b.use(Mats.m("metal"))
			b.pushv(Vector3(W * 0.5 - 0.04, base_y + lower_h + 0.1, cab_z + cab_len * 0.5 - 0.15))
			b.cylinder(0.04, 0.04, cabin_h + 0.35, 8, Color("#222"))
			b.pop()
		# 輪拱（黑色深度）
		b.use(Mats.m("rubber"))
		var axle_f := half - L * 0.2
		var axle_r := -half + L * 0.2
		for sx in [-1, 1]:
			for az in [axle_f, axle_r]:
				b.pushv(Vector3(sx * (W * 0.5 - ww * 0.5 - 0.03), base_y - wr * 0.55 + wr, az), Vector3(0, 0, 90))
				b.cylinder(wr * 1.13, wr * 1.13, 0.3, 14, Color(0.8, 0.8, 0.8))
				b.pop()
		# 底盤
		b.rbox(Vector3(W - 0.3, 0.12, L - 0.5), 0.03, 1, Color("#1a1b1c"), Vector3(0, base_y + 0.03, 0))
	)))
	var wheels: Array = []
	var half2 := L * 0.5
	var axles := [half2 - L * 0.2, -half2 + L * 0.2]
	var wmesh := _wheel_mesh("wheel_%s_%d" % [type, v], wr, ww, type == "offroad", Color("#c8ccd0") if type != "offroad" else Color("#2a2c2e"))
	for ai in 2:
		for sx in [-1, 1]:
			var wn := Node3D.new()
			var mi := _mi(wmesh)
			if sx > 0:
				mi.rotation.y = PI
			wn.add_child(mi)
			wheels.append({"pos": Vector3(sx * (W * 0.5 - ww * 0.5 - 0.03), wr, axles[ai]), "radius": wr, "front": ai == 0, "node": wn})
	return {"body": body, "wheels": wheels, "size": Vector3(W, base_y + 0.62 + cabin_h, L), "seat": Vector3(-0.4, base_y + 0.55, -L * 0.05), "type": type, "radius": wr, "ww": ww}

static func _bicycle(v: int) -> Dictionary:
	var body := Node3D.new()
	var col: Color = [Color("#c0392b"), Color("#2e6da4"), Color("#e8e8e8")][v % 3]
	body.add_child(_mi(_part("bike_frame%d" % v, func(b: MeshKit.Builder):
		b.use(Mats.m("paint"))
		var rw := Vector3(0, 0.34, -0.48)
		var bb := Vector3(0, 0.3, -0.05)
		var seat := Vector3(0, 0.92, -0.2)
		var head_b := Vector3(0, 0.78, 0.34)
		var head_t := Vector3(0, 0.98, 0.3)
		var fw := Vector3(0, 0.34, 0.52)
		var r := PackedFloat32Array([0.016, 0.016])
		b.tube(PackedVector3Array([bb, seat]), r, 8, col, col, true)
		b.tube(PackedVector3Array([bb, head_b]), PackedFloat32Array([0.022, 0.022]), 8, col, col, true)
		b.tube(PackedVector3Array([seat + Vector3(0, -0.03, 0), head_t + Vector3(0, -0.05, 0)]), PackedFloat32Array([0.018, 0.02]), 8, col, col, true)
		for sx in [-1, 1]:
			b.tube(PackedVector3Array([bb, Vector3(sx * 0.055, 0.32, -0.28), rw + Vector3(sx * 0.055, 0, 0)]), PackedFloat32Array([0.013, 0.011, 0.01]), 6, col, col, true)
			b.tube(PackedVector3Array([seat + Vector3(0, -0.1, 0), Vector3(sx * 0.05, 0.6, -0.34), rw + Vector3(sx * 0.055, 0, 0)]), PackedFloat32Array([0.011, 0.01, 0.01]), 6, col, col, true)
			b.tube(PackedVector3Array([head_b, Vector3(sx * 0.05, 0.56, 0.44), fw + Vector3(sx * 0.055, 0, 0)]), PackedFloat32Array([0.016, 0.014, 0.012]), 6, Color("#2a2a2a"), Color("#2a2a2a"), true)
		b.use(Mats.m("metal"))
		b.tube(PackedVector3Array([seat, seat + Vector3(0, 0.12, 0)]), PackedFloat32Array([0.013, 0.013]), 6, Color("#bdbdbd"))
		b.tube(PackedVector3Array([head_t, head_t + Vector3(0, 0.12, -0.02)]), PackedFloat32Array([0.014, 0.014]), 6, Color("#bdbdbd"))
		b.tube(PackedVector3Array([head_t + Vector3(-0.28, 0.12, -0.06), head_t + Vector3(-0.1, 0.13, -0.02), head_t + Vector3(0.1, 0.13, -0.02), head_t + Vector3(0.28, 0.12, -0.06)]), PackedFloat32Array([0.011, 0.011, 0.011, 0.011]), 6, Color("#bdbdbd"))
		# 踏板與曲柄
		b.use(Mats.m("plastic"))
		b.rbox(Vector3(0.12, 0.025, 0.09), 0.01, 1, Color("#1a1a1a"), Vector3(0.17, 0.2, -0.05))
		b.rbox(Vector3(0.12, 0.025, 0.09), 0.01, 1, Color("#1a1a1a"), Vector3(-0.17, 0.4, -0.05))
		b.use(Mats.m("metal"))
		b.cylinder(0.075, 0.075, 0.01, 16, Color("#8a8a8a"))
		# 座墊與握把
		b.use(Mats.m("rubber"))
		b.pushv(seat + Vector3(0, 0.14, 0))
		b.rbox(Vector3(0.14, 0.05, 0.26), 0.022, 2, Color.WHITE)
		b.pop()
		for sx in [-1, 1]:
			b.pushv(head_t + Vector3(sx * 0.28, 0.12, -0.06), Vector3(0, 0, 90))
			b.cylinder(0.017, 0.017, 0.1, 8, Color.WHITE)
			b.pop()
		# 車燈與泥板
		b.use(Mats.m("headlight"))
		b.blob(head_t + Vector3(0, 0.02, 0.06), Vector3(0.04, 0.035, 0.03), 4, 8, 0.02, 2.0, Color.WHITE)
		b.use(Mats.m("taillight"))
		b.blob(seat + Vector3(0, -0.2, -0.28), Vector3(0.025, 0.02, 0.012), 4, 6, 0.02, 2.0, Color.WHITE)
	)))
	var wmesh := _part("bike_wheel", func(b: MeshKit.Builder):
		b.pushv(Vector3.ZERO, Vector3(0, 0, 90))
		b.use(Mats.m("rubber"))
		b.lathe([Vector2(0.33, -0.022), Vector2(0.355, -0.018), Vector2(0.362, 0.0), Vector2(0.355, 0.018), Vector2(0.33, 0.022), Vector2(0.325, 0.0)], 24, Color.WHITE)
		b.use(Mats.m("metal"))
		b.cylinder(0.035, 0.035, 0.1, 10, Color("#aaa"))
		b.pop()
		b.use(Mats.m("metal"))
		for k in 16:
			var a := TAU * k / 16.0
			b.tube(PackedVector3Array([Vector3(0.0, cos(a) * 0.03, sin(a) * 0.03), Vector3(0.0, cos(a) * 0.325, sin(a) * 0.325)]), PackedFloat32Array([0.0025, 0.0025]), 3, Color("#cfcfcf"))
	)
	var wheels: Array = []
	for z in [0.52, -0.48]:
		var wn := Node3D.new()
		wn.add_child(_mi(wmesh))
		wheels.append({"pos": Vector3(0, 0.34, z), "radius": 0.34, "front": z > 0, "node": wn})
	return {"body": body, "wheels": wheels, "size": Vector3(0.6, 1.1, 1.8), "seat": Vector3(0, 0.55, -0.15), "type": "bicycle", "radius": 0.34}

static func _boat(v: int) -> Dictionary:
	var body := Node3D.new()
	var hull_col: Color = [Color("#f0f0ec"), Color("#2d5d8a"), Color("#c8402e")][v % 3]
	body.add_child(_mi(_part("boat%d" % v, func(b: MeshKit.Builder):
		b.use(Mats.m("paint"))
		var L := 5.0
		var stations := 14
		var cols_n := 10
		var outer := PackedVector3Array()
		var colsA := PackedColorArray()
		for i in stations:
			var t := float(i) / (stations - 1)   # 0 船尾 → 1 船首
			var z := -L * 0.5 + t * L
			var beam := 0.95 * (1.0 - pow(maxf(0.0, t - 0.55) / 0.45, 2.2)) if t > 0.55 else 0.95
			var depth := 0.55 - 0.15 * t
			var sheer := 0.7 + 0.35 * pow(t, 2.5)
			for c in cols_n + 1:
				var u := float(c) / cols_n * 2.0 - 1.0   # -1..1
				var ang := u * PI * 0.5
				var x := sin(ang) * beam * (0.6 + 0.4 * pow(1.0 - t, 0.3) if t < 0.95 else 0.05)
				var y := sheer - (cos(ang) * (sheer - (0.18 - depth * 0.0)))
				outer.append(Vector3(x, y - 0.0, z))
				colsA.append(hull_col if y > 0.35 else Color("#a52a2a").lerp(hull_col, 0.0) if false else hull_col.darkened(0.0))
		# 船殼外層（翻轉以朝外）
		b.grid(outer, colsA, stations, cols_n, Vector2(2, 3), false)
		# 內層（略縮，顏色較淺）
		var inner := PackedVector3Array()
		var colsB := PackedColorArray()
		for k in outer.size():
			var p := outer[k]
			inner.append(Vector3(p.x * 0.93, p.y + 0.03 - 0.0, p.z) if absf(p.x) > 0.0 else p)
			colsB.append(Color("#e3dccd"))
		b.use(Mats.m("plastic"))
		b.grid(inner, colsB, stations, cols_n, Vector2(2, 3), true)
		b.use(Mats.m("wood_light"))
		b.rbox(Vector3(1.5, 0.05, 3.6), 0.015, 1, Color.WHITE, Vector3(0, 0.3, -0.2))
		# 座椅
		b.use(Mats.m("fabric"))
		b.rbox(Vector3(1.3, 0.14, 0.5), 0.05, 2, Color("#e8e2d2"), Vector3(0, 0.55, -1.7))
		b.rbox(Vector3(1.3, 0.4, 0.12), 0.05, 2, Color("#e8e2d2"), Vector3(0, 0.78, -1.95))
		for sx in [-1, 1]:
			b.rbox(Vector3(0.5, 0.14, 0.55), 0.05, 2, Color("#e8e2d2"), Vector3(sx * 0.35, 0.55, -0.4))
		# 控制台與擋風玻璃
		b.use(Mats.m("plastic"))
		b.rbox(Vector3(1.2, 0.5, 0.6), 0.1, 3, Color("#f4f4f0"), Vector3(0, 0.75, 0.35))
		b.use(Mats.m("metal"))
		b.rbox(Vector3(0.05, 0.4, 0.05), 0.01, 1, Color("#bbb"), Vector3(-0.58, 1.2, 0.65))
		b.rbox(Vector3(0.05, 0.4, 0.05), 0.01, 1, Color("#bbb"), Vector3(0.58, 1.2, 0.65))
		b.pushv(Vector3(0, 1.2, 0.62), Vector3(-25, 0, 0))
		b.use(Mats.m("glass"))
		b.rbox(Vector3(1.2, 0.5, 0.025), 0.01, 1, Color.WHITE)
		b.pop()
		b.use(Mats.m("rubber"))
		b.pushv(Vector3(0.0, 1.02, 0.35), Vector3(60, 0, 0))
		b.cylinder(0.17, 0.17, 0.03, 16, Color.WHITE, true)
		b.pop()
		# 船外機
		b.use(Mats.m("paint"))
		b.rbox(Vector3(0.3, 0.55, 0.4), 0.1, 3, Color("#2a2c30"), Vector3(0, 0.55, -L * 0.5 - 0.1))
		b.use(Mats.m("metal"))
		b.rbox(Vector3(0.1, 0.5, 0.14), 0.03, 2, Color("#9a9ea4"), Vector3(0, 0.05, -L * 0.5 - 0.1))
		b.rbox(Vector3(0.05, 0.15, 0.3), 0.02, 2, Color("#8a8e94"), Vector3(0, -0.2, -L * 0.5 - 0.1))
		# 船首燈與欄杆
		b.use(Mats.m("headlight"))
		b.blob(Vector3(0, 1.05, L * 0.5 - 0.5), Vector3(0.06, 0.06, 0.06), 4, 8, 0.0, 1.0, Color.WHITE)
	)))
	return {"body": body, "wheels": [], "size": Vector3(1.9, 1.2, 5.2), "seat": Vector3(0, 0.75, 0.0), "type": "boat", "radius": 0.0}
