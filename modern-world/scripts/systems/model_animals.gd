class_name AnimalModels
extends RefCounted
## 動物模型：狗、貓、兔、鹿、鳥、魚（各自獨立造型與毛色變體）。

static var _meshes: Dictionary = {}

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

static func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

static func build(kind: String, variant := 0) -> AnimalRig:
	match kind:
		"dog": return _quad(_dog_spec(variant), "dog%d" % variant)
		"cat": return _quad(_cat_spec(variant), "cat%d" % variant)
		"rabbit": return _quad(_rabbit_spec(variant), "rabbit%d" % variant)
		"deer": return _quad(_deer_spec(variant), "deer%d" % variant)
		"bird": return _bird(variant)
		"fish": return _fish(variant)
	return AnimalRig.new()

# ---------- 規格 ----------
static func _dog_spec(v: int) -> Dictionary:
	var coats := [
		{"main": Color("#8a5a2f"), "belly": Color("#d9c3a0"), "ear": Color("#5e3a1c")},
		{"main": Color("#f0ece4"), "belly": Color("#ffffff"), "ear": Color("#b99a72")},
		{"main": Color("#2a2a2c"), "belly": Color("#5a5a5c"), "ear": Color("#1a1a1c")},
	]
	var c: Dictionary = coats[v % 3]
	return {"kind": "quad", "type": "dog", "bl": 0.34, "bw": 0.13, "bh": 0.16, "leg": 0.34, "leg_r": 0.04, "neck": 0.24, "head": 0.105, "snout": 0.1, "ear": "floppy", "tail": "long", "main": c["main"], "belly": c["belly"], "ear_col": c["ear"], "nose": Color("#151515"), "scale": 1.0}

static func _cat_spec(v: int) -> Dictionary:
	var coats := [
		{"main": Color("#d9822b"), "belly": Color("#f3d9b0")},
		{"main": Color("#6e6e72"), "belly": Color("#bcbcc0")},
		{"main": Color("#222224"), "belly": Color("#3a3a3c")},
		{"main": Color("#f2ede6"), "belly": Color("#ffffff")},
	]
	var c: Dictionary = coats[v % 4]
	return {"kind": "quad", "type": "cat", "bl": 0.24, "bw": 0.085, "bh": 0.1, "leg": 0.2, "leg_r": 0.026, "neck": 0.12, "head": 0.075, "snout": 0.035, "ear": "point", "tail": "cat", "main": c["main"], "belly": c["belly"], "ear_col": c["main"].darkened(0.1), "nose": Color("#d9908f"), "whiskers": true, "scale": 1.0}

static func _rabbit_spec(v: int) -> Dictionary:
	var coats := [{"main": Color("#a89683"), "belly": Color("#efe6d8")}, {"main": Color("#f4f1ec"), "belly": Color("#ffffff")}, {"main": Color("#6b5a4a"), "belly": Color("#c8b9a5")}]
	var c: Dictionary = coats[v % 3]
	return {"kind": "hop", "type": "rabbit", "bl": 0.2, "bw": 0.1, "bh": 0.115, "leg": 0.14, "leg_r": 0.03, "neck": 0.07, "head": 0.07, "snout": 0.04, "ear": "long", "tail": "cotton", "main": c["main"], "belly": c["belly"], "ear_col": c["main"].lightened(0.12), "nose": Color("#d9908f"), "scale": 1.0}

static func _deer_spec(v: int) -> Dictionary:
	return {"kind": "quad", "type": "deer", "bl": 0.52, "bw": 0.17, "bh": 0.22, "leg": 0.78, "leg_r": 0.032, "neck": 0.5, "head": 0.1, "snout": 0.14, "ear": "deer", "tail": "short", "main": Color("#9a6b3f"), "belly": Color("#eadcc4"), "ear_col": Color("#7a5230"), "nose": Color("#1a1512"), "antlers": v % 2 == 0, "scale": 1.0}

# ---------- 四足動物 ----------
static func _quad(sp: Dictionary, key: String) -> AnimalRig:
	var rig := AnimalRig.new()
	rig.kind = sp["kind"]
	var bl: float = sp["bl"]
	var bw: float = sp["bw"]
	var bh: float = sp["bh"]
	var leg: float = sp["leg"]
	var lr: float = sp["leg_r"]
	var neck: float = sp["neck"]
	var hs: float = sp["head"]
	var main: Color = sp["main"]
	var belly: Color = sp["belly"]
	var H := leg + bh * 0.55
	rig.leg_len = leg
	var body := Node3D.new()
	rig.add_child(body)
	rig.body_node = body
	var typ: String = sp["type"]
	# 軀幹與頸
	body.add_child(_mi(_part(key + "body", func(b: MeshKit.Builder):
		b.use(Mats.m("fur"))
		b.blob(Vector3(0, H, 0), Vector3(bw, bh, bl), 9, 14, 0.04, 2.0, main, belly)
		b.blob(Vector3(0, H + bh * 0.05, bl * 0.45), Vector3(bw * 1.04, bh * 1.08, bl * 0.5), 8, 12, 0.04, 2.0, main, main.lightened(0.05))
		b.blob(Vector3(0, H - 0.01, -bl * 0.55), Vector3(bw * 1.08, bh * 1.05, bl * 0.5), 8, 12, 0.05, 2.0, main.darkened(0.04), main)
		b.blob(Vector3(0, H - bh * 0.55, bl * 0.1), Vector3(bw * 0.75, bh * 0.45, bl * 0.75), 6, 10, 0.03, 2.0, belly, belly)
		var neck_dir := Vector3(0, 0.75 if typ == "deer" else 0.5, 1.0)
		var base := Vector3(0, H + bh * 0.4, bl * 0.65)
		var up := neck_dir.normalized() * neck
		var path := PackedVector3Array([base, base + up * 0.4, base + up * 0.75, base + up])
		b.tube(path, PackedFloat32Array([bw * 0.95, bw * 0.78, bw * 0.62, bw * 0.55]), 10, main, main.lightened(0.04), false, 0.02)
		if typ == "rabbit":
			b.blob(Vector3(0, H + 0.03, -bl * 0.6), Vector3(bw * 1.25, bh * 1.2, bl * 0.55), 8, 12, 0.03, 2.0, main, main)
	)))
	var ndir := Vector3(0, 0.75 if typ == "deer" else 0.5, 1.0).normalized()
	var neck_top := Vector3(0, H + bh * 0.4, bl * 0.65) + ndir * neck
	# 頭
	var head := _pivot(body, neck_top)
	rig.head = head
	head.add_child(_mi(_part(key + "head", func(b: MeshKit.Builder):
		b.use(Mats.m("fur"))
		var sn: float = sp["snout"]
		b.blob(Vector3(0, 0.0, 0.02), Vector3(hs * 0.85, hs * 0.85, hs), 8, 12, 0.03, 2.0, main, main.lightened(0.05))
		b.blob(Vector3(0, -hs * 0.2, hs * 0.9 + sn * 0.4), Vector3(hs * 0.5, hs * 0.42, sn), 7, 10, 0.02, 2.0, belly if typ == "dog" else main.lightened(0.08), main)
		b.use(Mats.m("eye"))
		b.blob(Vector3(0, -hs * 0.12, hs * 0.9 + sn * 1.25), Vector3(hs * 0.2, hs * 0.16, hs * 0.14), 5, 8, 0.0, 1.0, sp["nose"])
		for sx in [-1, 1]:
			b.blob(Vector3(sx * hs * 0.5, hs * 0.2, hs * 0.65), Vector3(hs * 0.14, hs * 0.16, hs * 0.1), 5, 8, 0.0, 1.0, Color("#0c0907"))
		if sp.get("whiskers", false):
			b.use(Mats.m("plastic"))
			for sx in [-1, 1]:
				for k in 3:
					var y := -hs * 0.18 - k * 0.012
					b.tube(PackedVector3Array([Vector3(sx * hs * 0.3, y, hs * 1.0 + 0.0), Vector3(sx * hs * 1.1, y + 0.01 - k * 0.012, hs * 1.1)]), PackedFloat32Array([0.0015, 0.0006]), 3, Color("#f4f4f4"))
		if sp.get("antlers", false):
			b.use(Mats.m("wood_light"))
			for sx in [-1, 1]:
				var p0 := Vector3(sx * hs * 0.45, hs * 0.7, -hs * 0.1)
				var main_path := PackedVector3Array([p0, p0 + Vector3(sx * 0.06, 0.15, -0.04), p0 + Vector3(sx * 0.1, 0.3, 0.0), p0 + Vector3(sx * 0.07, 0.45, 0.07)])
				b.tube(main_path, PackedFloat32Array([0.016, 0.013, 0.01, 0.005]), 6, Color("#d8c4a0"), Color("#b39c78"), true, 0.1)
				for k in 3:
					var bp: Vector3 = main_path[k + 0]
					var tp := bp + Vector3(sx * 0.08, 0.14, 0.12 * (1 - k % 2 * 2))
					b.tube(PackedVector3Array([bp, bp.lerp(tp, 0.5) + Vector3(0, 0.03, 0), tp]), PackedFloat32Array([0.009, 0.007, 0.003]), 5, Color("#d8c4a0"), Color("#b39c78"), true)
	)))
	# 耳
	var ear_type: String = sp["ear"]
	for sx in [-1, 1]:
		var e := _pivot(head, Vector3(sx * hs * 0.55, hs * 0.55, -hs * 0.15))
		e.add_child(_mi(_part(key + "ear%d" % sx, func(b: MeshKit.Builder):
			b.use(Mats.m("fur"))
			var ec: Color = sp["ear_col"]
			match ear_type:
				"floppy":
					b.pushv(Vector3.ZERO, Vector3(0, 0, sx * 70.0))
					b.blob(Vector3(0, -0.06, 0), Vector3(0.04, 0.085, 0.022), 6, 8, 0.05, 2.0, ec, ec.lightened(0.1))
					b.pop()
				"point":
					b.pushv(Vector3.ZERO, Vector3(0, 0, -sx * 10.0))
					b.cone(0.045, 0.1, 8, ec, ec.lightened(0.2))
					b.pop()
				"long":
					b.pushv(Vector3.ZERO, Vector3(-8, 0, -sx * 12.0))
					b.blob(Vector3(0, 0.13, 0), Vector3(0.028, 0.14, 0.012), 7, 8, 0.03, 2.0, ec, Color("#e8b4b0"))
					b.pop()
				"deer":
					b.pushv(Vector3.ZERO, Vector3(0, 0, sx * 50.0))
					b.blob(Vector3(0, 0.07, 0), Vector3(0.03, 0.085, 0.015), 6, 8, 0.03, 2.0, ec, Color("#e3c8a8"))
					b.pop()
		)))
		rig.ears.append(e)
	# 腿
	var offs := [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]
	var main_c: Color = main
	for i in 4:
		var o: Vector2 = offs[i]
		var lg := _pivot(body, Vector3(o.x * bw * 0.7, H - bh * 0.3, o.y * bl * 0.55))
		var is_back := i >= 2
		lg.add_child(_mi(_part(key + "leg%d" % (1 if is_back else 0), func(b: MeshKit.Builder):
			b.use(Mats.m("fur"))
			var drop := H - bh * 0.3
			var thick := lr * (1.5 if is_back else 1.2)
			if typ == "rabbit" and is_back:
				thick *= 1.6
			var path := PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -drop * 0.5, 0.02 if is_back else -0.01), Vector3(0, -drop * 0.8, -0.015 if is_back else 0.0), Vector3(0, -drop + 0.01, 0.0)])
			b.tube(path, PackedFloat32Array([thick * 1.35, thick, thick * 0.75, thick * 0.65]), 8, main_c, belly.lerp(main_c, 0.4), true, 0.03)
			b.blob(Vector3(0, -drop + 0.012, lr * 0.9), Vector3(lr * 1.15, 0.022, lr * 2.0), 5, 8, 0.05, 2.0, belly.lerp(main_c, 0.3), belly)
		)))
		rig.legs.append(lg)
	# 尾巴
	var tt: String = sp["tail"]
	var tail := _pivot(body, Vector3(0, H + bh * 0.25, -bl * 1.0))
	rig.tail = tail
	tail.add_child(_mi(_part(key + "tail", func(b: MeshKit.Builder):
		b.use(Mats.m("fur"))
		match tt:
			"long":
				b.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.08, -0.1), Vector3(0, 0.2, -0.14), Vector3(0, 0.3, -0.1)]), PackedFloat32Array([0.03, 0.025, 0.022, 0.012]), 8, main, belly, true, 0.05)
			"cat":
				b.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.0, -0.15), Vector3(0, 0.08, -0.3), Vector3(0, 0.25, -0.35), Vector3(0, 0.36, -0.28)]), PackedFloat32Array([0.025, 0.022, 0.02, 0.018, 0.014]), 8, main, main.darkened(0.15), true, 0.02)
			"cotton":
				b.blob(Vector3(0, 0.02, -0.03), Vector3(0.045, 0.045, 0.05), 6, 10, 0.1, 2.0, Color("#fbf8f2"), Color("#f0ece6"))
			"short":
				b.pushv(Vector3.ZERO, Vector3(-30, 0, 0)); b.blob(Vector3(0, 0.0, -0.06), Vector3(0.035, 0.05, 0.1), 5, 8, 0.05, 2.0, main, Color("#f4f0e8")); b.pop()
	)))
	rig.base_y = 0.0
	return rig

# ---------- 鳥 ----------
static func _bird(v: int) -> AnimalRig:
	var rig := AnimalRig.new()
	rig.kind = "bird"
	var cols := [
		{"body": Color("#4a6fa5"), "belly": Color("#e8d8a8"), "wing": Color("#2f4a78"), "beak": Color("#f2a31c")},
		{"body": Color("#b84a3a"), "belly": Color("#d9a38e"), "wing": Color("#6a3a30"), "beak": Color("#d98a1c")},
		{"body": Color("#7a7a72"), "belly": Color("#d8d8d0"), "wing": Color("#4a4a46"), "beak": Color("#3a3a3a")},
	]
	var c: Dictionary = cols[v % 3]
	var key := "bird%d" % v
	var body := Node3D.new()
	rig.add_child(body)
	rig.body_node = body
	body.add_child(_mi(_part(key + "body", func(b: MeshKit.Builder):
		b.use(Mats.m("feather"))
		b.pushv(Vector3(0, 0.17, 0), Vector3(-12, 0, 0))
		b.blob(Vector3.ZERO, Vector3(0.065, 0.065, 0.1), 8, 12, 0.03, 2.0, c["body"], c["belly"])
		b.blob(Vector3(0, -0.015, 0.02), Vector3(0.06, 0.05, 0.08), 6, 10, 0.03, 2.0, c["belly"], c["belly"])
		b.pop()
	)))
	var head := _pivot(body, Vector3(0, 0.23, 0.08))
	rig.head = head
	head.add_child(_mi(_part(key + "head", func(b: MeshKit.Builder):
		b.use(Mats.m("feather"))
		b.blob(Vector3(0, 0.01, 0.01), Vector3(0.042, 0.042, 0.045), 7, 10, 0.02, 2.0, c["body"].lightened(0.05), c["body"])
		b.use(Mats.m("plastic"))
		b.pushv(Vector3(0, -0.005, 0.045), Vector3(90, 0, 0))
		b.cone(0.016, 0.045, 6, c["beak"])
		b.pop()
		b.use(Mats.m("eye"))
		for sx in [-1, 1]:
			b.blob(Vector3(sx * 0.032, 0.02, 0.025), Vector3(0.007, 0.007, 0.007), 4, 6, 0.0, 1.0, Color("#0a0a0a"))
	)))
	for sx in [-1, 1]:
		var w := _pivot(body, Vector3(sx * 0.05, 0.19, 0.0))
		w.add_child(_mi(_part(key + "wing%d" % sx, func(b: MeshKit.Builder):
			b.use(Mats.m("feather"))
			# 疊層羽毛
			for r in 3:
				for k in 5:
					var t := k / 4.0
					b.push(Transform3D(Basis.from_euler(Vector3(deg_to_rad(95), deg_to_rad(sx * (80 - r * 6)), deg_to_rad(sx * (10 + t * 8)))), Vector3(sx * (0.01 + t * 0.12), -r * 0.012, 0.03 - t * 0.14 - r * 0.02)))
					b.leaf(0.12 + r * 0.02, 0.045, 0.1, c["wing"].lightened(0.06 * r), c["wing"].darkened(0.1), 0.15, 3)
					b.pop()
			b.blob(Vector3(sx * 0.05, 0.0, -0.02), Vector3(0.07, 0.015, 0.09), 5, 8, 0.05, 2.0, c["wing"], c["wing"].lightened(0.1))
		)))
		rig.wings.append(w)
	var tail := _pivot(body, Vector3(0, 0.15, -0.1))
	rig.tail = tail
	tail.add_child(_mi(_part(key + "tail", func(b: MeshKit.Builder):
		b.use(Mats.m("feather"))
		for k in 5:
			var a := (k - 2) * 0.16
			b.push(NatureModels._look(Vector3.ZERO, Vector3(sin(a), -0.08, -cos(a))))
			b.leaf(0.14, 0.04, 0.05, c["wing"], c["wing"].darkened(0.15), 0.1, 3)
			b.pop()
	)))
	for sx in [-1, 1]:
		var lg := _pivot(body, Vector3(sx * 0.03, 0.12, 0.0))
		lg.add_child(_mi(_part(key + "leg", func(b: MeshKit.Builder):
			b.use(Mats.m("plastic"))
			b.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.06, 0.0), Vector3(0, -0.12, 0.0)]), PackedFloat32Array([0.007, 0.005, 0.004]), 5, Color("#b8864a"), Color("#8a6030"), true)
			for k in 3:
				b.tube(PackedVector3Array([Vector3(0, -0.12, 0), Vector3((k - 1) * 0.012, -0.123, 0.025)]), PackedFloat32Array([0.003, 0.002]), 4, Color("#8a6030"))
		)))
		rig.legs.append(lg)
	rig.base_y = 0.0
	return rig

# ---------- 魚 ----------
static func _fish(v: int) -> AnimalRig:
	var rig := AnimalRig.new()
	rig.kind = "fish"
	var pal := [
		{"back": Color("#3a6a8a"), "belly": Color("#e6eef2"), "fin": Color("#d9822b")},
		{"back": Color("#d9622b"), "belly": Color("#f6d9a0"), "fin": Color("#f0a030")},
		{"back": Color("#4a7a5a"), "belly": Color("#d8e0c8"), "fin": Color("#8a5a2a")},
	]
	var c: Dictionary = pal[v % 3]
	var key := "fish%d" % v
	var body := Node3D.new()
	rig.add_child(body)
	rig.body_node = body
	body.add_child(_mi(_part(key + "body", func(b: MeshKit.Builder):
		b.use(Mats.m("feather"))
		# 沿 +Z 的魚身：以旋轉體由尾到頭
		b.pushv(Vector3.ZERO, Vector3(90, 0, 0))
		var prof: Array = []
		var n := 12
		for i in n + 1:
			var t := float(i) / n
			var r := 0.09 * sin(PI * pow(t, 0.75) * 0.97 + 0.12)
			prof.append(Vector2(maxf(r, 0.004), -0.25 + t * 0.5))
		b.lathe(prof, 12, c["back"], c["belly"], 0.03, 3.0)
		b.pop()
		# 魚鱗：細小扁平團塊
		for i in 26:
			var t2 := b.rng.randf_range(0.2, 0.85)
			var a := b.rng.randf() * TAU
			var rr := 0.09 * sin(PI * pow(t2, 0.75) * 0.97 + 0.12) * 0.96
			b.blob(Vector3(cos(a) * rr, sin(a) * rr * 1.0, -0.25 + t2 * 0.5), Vector3(0.012, 0.012, 0.012), 3, 5, 0.1, 1.0, c["back"].lerp(c["belly"], 0.5 + 0.5 * sin(a)).lightened(0.1))
		b.use(Mats.m("eye"))
		for sx in [-1, 1]:
			b.blob(Vector3(sx * 0.05, 0.02, 0.2), Vector3(0.014, 0.014, 0.014), 4, 6, 0.0, 1.0, Color("#0a0a0a"))
		b.use(Mats.m("plant"))
		# 背鰭
		b.push(Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(0), deg_to_rad(90))), Vector3(0, 0.085, -0.1)))
		b.petal(0.13, 0.12, 0.0, c["fin"], c["fin"].lightened(0.15), 0.0, 3)
		b.pop()
	)))
	var tail := _pivot(body, Vector3(0, 0, -0.25))
	rig.tail = tail
	tail.add_child(_mi(_part(key + "tail", func(b: MeshKit.Builder):
		b.use(Mats.m("plant"))
		for sy in [-1, 1]:
			b.push(Transform3D(Basis.from_euler(Vector3(deg_to_rad(90), deg_to_rad(0), deg_to_rad(sy * 35 + 90))), Vector3.ZERO))
			b.petal(0.14, 0.09, 0.0, c["fin"], c["fin"].lightened(0.2), 0.0, 3)
			b.pop()
	)))
	for sx in [-1, 1]:
		var f := _pivot(body, Vector3(sx * 0.07, -0.02, 0.1))
		f.add_child(_mi(_part(key + "pfin%d" % sx, func(b: MeshKit.Builder):
			b.use(Mats.m("plant"))
			b.push(Transform3D(Basis.from_euler(Vector3(deg_to_rad(90), deg_to_rad(sx * 70), 0)), Vector3.ZERO))
			b.petal(0.07, 0.045, 0.0, c["fin"], c["fin"].lightened(0.2), 0.0, 3)
			b.pop()
		)))
		rig.wings.append(f)
	return rig
