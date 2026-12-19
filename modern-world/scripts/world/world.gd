class_name World
extends Node3D
## 世界建構器：地形區塊、水面、道路、建築、植被、城市物件。

signal progress(fraction: float, text: String)
signal built

var wd: WorldData
var terrain: TerrainBuilder
var scatter: Scatter
var chunks_root: Node3D
var veg_root: Node3D
var building_root: Node3D
var prop_root: Node3D
var interactables_root: Node3D
var night_lights: Array[Light3D] = []
var window_mats: Array = []

const CHUNKS := 10

func build_all(seed_v := 20250101) -> void:
	wd = WorldData.new(seed_v)
	progress.emit(0.02, "生成高度圖與道路網…")
	await get_tree().process_frame
	wd.generate()
	Game.world_data = wd
	Game.world = self
	Game.settings_applied.connect(apply_quality)
	terrain = TerrainBuilder.new(wd)
	scatter = Scatter.new(wd)
	chunks_root = Node3D.new(); chunks_root.name = "Terrain"; add_child(chunks_root)
	veg_root = Node3D.new(); veg_root.name = "Vegetation"; add_child(veg_root)
	building_root = Node3D.new(); building_root.name = "Buildings"; add_child(building_root)
	prop_root = Node3D.new(); prop_root.name = "Props"; add_child(prop_root)
	interactables_root = Node3D.new(); interactables_root.name = "Interactables"; add_child(interactables_root)
	# 水
	add_child(terrain.build_water())
	add_child(terrain.build_lake())
	# 道路與街區
	progress.emit(0.06, "鋪設道路…")
	await get_tree().process_frame
	var rm := MeshInstance3D.new()
	rm.mesh = terrain.build_roads()
	rm.name = "Roads"
	rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rm)
	var cb := MeshInstance3D.new()
	cb.mesh = terrain.build_city_blocks()
	cb.name = "CityBlocks"
	add_child(cb)
	# 地形區塊 + 植被
	var total := CHUNKS * CHUNKS
	var done := 0
	for cz in CHUNKS:
		for cx in CHUNKS:
			_build_terrain_chunk(cx, cz)
			_build_vegetation_chunk(cx, cz)
			done += 1
			if done % 4 == 0:
				progress.emit(0.1 + 0.5 * done / total, "生成地形與植被… %d/%d" % [done, total])
				await get_tree().process_frame
	# 湖泊植物
	_add_multimesh_set(scatter.lake_plants(), veg_root, "lake")
	# 建築
	progress.emit(0.62, "建造建築…")
	await get_tree().process_frame
	var bi := 0
	for b in wd.buildings:
		_spawn_building(b)
		bi += 1
		if bi % 12 == 0:
			progress.emit(0.62 + 0.25 * bi / wd.buildings.size(), "建造建築… %d/%d" % [bi, wd.buildings.size()])
			await get_tree().process_frame
	# 城市綠化與公園
	progress.emit(0.9, "布置城市與公園…")
	await get_tree().process_frame
	_build_city_greenery()
	_build_park()
	_build_discovery_markers()
	_build_world_edge_walls()
	progress.emit(0.95, "完成世界建構")
	built.emit()

# ---------------- 地形 ----------------
func apply_quality() -> void:
	var k: float = Game.settings.get("view_distance", 1.0)
	for holder in veg_root.get_children():
		for c in holder.get_children():
			if c is MultiMeshInstance3D and c.has_meta("base_vis"):
				c.visibility_range_end = float(c.get_meta("base_vis")) * k
	for r in building_root.get_children():
		for c in r.get_children():
			if c is MeshInstance3D:
				c.visibility_range_end = 700.0 * k if c.visibility_range_end > 400.0 else 380.0 * k
				break

func _build_terrain_chunk(cx: int, cz: int) -> void:
	var d := terrain.build_chunk(cx, cz)
	var body := StaticBody3D.new()
	body.name = "Chunk_%d_%d" % [cx, cz]
	body.position = d["center"]
	body.collision_layer = 1
	var mi := MeshInstance3D.new()
	mi.mesh = d["mesh"]
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = d["shape"]
	cs.scale = Vector3(WorldData.CELL, 1.0, WorldData.CELL)
	body.add_child(cs)
	chunks_root.add_child(body)

# ---------------- 植被 ----------------
func _build_vegetation_chunk(cx: int, cz: int) -> void:
	var res := scatter.generate_chunk(cx, cz)
	var holder := Node3D.new()
	holder.name = "Veg_%d_%d" % [cx, cz]
	veg_root.add_child(holder)
	_add_multimesh_set(res["inst"], holder, "")
	var cols: Array = res["colliders"]
	if cols.size() > 0:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		holder.add_child(body)
		for c in cols:
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = c[1]
			sh.height = c[2]
			cs.shape = sh
			cs.position = (c[0] as Vector3) + Vector3(0, c[2] * 0.5 - 0.2, 0)
			cs.set_meta("kind", c[3])
			body.add_child(cs)

func _add_multimesh_set(inst: Dictionary, parent: Node3D, _tag: String) -> void:
	for kind in inst:
		var xfs: Array = inst[kind]
		if xfs.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = NatureModels.get_mesh(kind)
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.name = kind
		var vis: float = Scatter.VIS.get(kind, 150.0)
		mmi.set_meta("base_vis", vis)
		mmi.visibility_range_end = vis * float(Game.settings.get("view_distance", 1.0))
		mmi.visibility_range_end_margin = vis * 0.1
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if kind in Scatter.SHADOW_OFF:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)

# ---------------- 建築 ----------------
func _spawn_building(b: Dictionary) -> Node3D:
	var data := BuildingModels.build(b["kind"], b["variant"])
	var root := Node3D.new()
	root.name = "%s_%d" % [b["kind"], b["variant"]]
	var pos: Vector3 = b["pos"]
	var in_city := maxf(absf(pos.x), absf(pos.z)) < 240.0
	if in_city:
		pos.y = WorldData.CITY_H + 0.1
	else:
		# 取建築範圍內最低高度，避免懸空；地基向下延伸
		pos.y = pos.y - 0.2
	root.position = pos
	root.rotation_degrees.y = b["rot"]
	building_root.add_child(root)
	var mi := MeshInstance3D.new()
	mi.mesh = data["mesh"]
	mi.visibility_range_end = 700.0 if b["kind"] in ["tower", "lighthouse", "factory"] else 380.0
	root.add_child(mi)
	# 碰撞
	var body := StaticBody3D.new()
	body.collision_layer = 1
	root.add_child(body)
	for c in data["colliders"]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = c[1]
		cs.shape = sh
		cs.transform = c[0]
		body.add_child(cs)
	# 地基填土：把低處地面墊平（以延伸柱）
	if not in_city and b["kind"] in ["country_house", "shop", "restaurant", "factory", "barn", "cabin", "modern_house"]:
		var sz: Vector3 = data["size"]
		var fill := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(sz.x * 0.9, 3.0, sz.z * 0.9)
		fill.mesh = bm
		fill.material_override = Mats.m("stone")
		fill.position = Vector3(0, -1.4, 0)
		root.add_child(fill)
	# 門
	for d in data["doors"]:
		if d["w"] <= 0.0:
			continue
		var door := Door.new()
		door.setup(d["w"], d["h"], d.get("glass", false))
		door.position = _door_local(d, root)
		door.rotation.y = d["rot"]
		root.add_child(door)
	# 家具
	for f in data["furniture"]:
		_spawn_furniture(root, f)
	# 招牌文字
	for lb in data["labels"]:
		var l := Label3D.new()
		l.text = lb["text"]
		l.position = lb["pos"]
		l.rotation.y = lb["rot"]
		l.pixel_size = 0.0075 * lb["size"]
		l.font_size = 96
		l.modulate = lb["color"]
		l.outline_size = 8
		l.outline_modulate = Color(0, 0, 0, 0.6)
		l.shaded = false
		l.double_sided = false
		root.add_child(l)
	# 夜間燈光
	var lcount := 0
	for lp in data["lights"]:
		if lcount >= 3:
			break
		var ol := OmniLight3D.new()
		ol.position = lp
		ol.omni_range = 11.0 if b["kind"] != "street_lamp" else 16.0
		ol.light_energy = 1.6
		ol.light_color = Color(1.0, 0.86, 0.6)
		ol.shadow_enabled = false
		ol.distance_fade_enabled = true
		ol.distance_fade_begin = 55.0
		ol.distance_fade_length = 20.0
		root.add_child(ol)
		ol.visible = false
		night_lights.append(ol)
		lcount += 1
	return root

func _door_local(d: Dictionary, root: Node3D) -> Vector3:
	# d["pos"] 在建築局部座標（含 y），直接使用
	return d["pos"]

func _spawn_furniture(root: Node3D, f: Dictionary) -> void:
	var kind: String = f["kind"]
	var mesh := FurnitureModels.get_mesh(kind, f["variant"])
	var holder := Interactable.new()
	holder.position = f["pos"]
	holder.rotation_degrees.y = f["rot"]
	var sc: float = f.get("scale", 1.0)
	holder.scale = Vector3.ONE * sc
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	holder.add_child(mi)
	var ab := mesh.get_aabb()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = ab.size.max(Vector3(0.1, 0.1, 0.1))
	cs.shape = sh
	cs.position = ab.get_center()
	holder.add_child(cs)
	holder.setup_furniture(kind, f["variant"])
	root.add_child(holder)

# ---------------- 城市綠化 ----------------
func _build_city_greenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	var inst: Dictionary = {}
	var centers := [-180.0, -90.0, 0.0, 90.0, 180.0]
	for cx in centers:
		for cz in centers:
			if cx == 0.0 and cz == 0.0:
				continue
			# 街區四周行道樹
			for k in 8:
				var t := -34.0 + k * 9.8
				for side in 4:
					var px: float = cx
					var pz: float = cz
					match side:
						0: px += t; pz += 38.0
						1: px += t; pz -= 38.0
						2: px += 38.0; pz += t
						_: px -= 38.0; pz += t
					if wd.is_blocked(px, pz, 1.0):
						continue
					var kind := "tree_round" if rng.randf() < 0.6 else "tree_maple"
					_add_inst(inst, kind, Vector3(px, WorldData.CITY_H + 0.1, pz), rng.randf() * TAU, rng.randf_range(0.7, 0.95))
			# 住宅區草地花叢
			if absf(cx) > 90.0 or absf(cz) > 90.0:
				for k in 26:
					var px2: float = cx + rng.randf_range(-36, 36)
					var pz2: float = cz + rng.randf_range(-36, 36)
					if wd.is_blocked(px2, pz2, 2.0):
						continue
					var kind2: String = ["bush", "daisy", "flower_pink", "rose", "wildflower", "lavender", "grass_tuft"][rng.randi() % 7]
					_add_inst(inst, kind2, Vector3(px2, WorldData.CITY_H + 0.17, pz2), rng.randf() * TAU, rng.randf_range(0.8, 1.2))
	_add_multimesh_set(inst, veg_root, "city")

func _add_inst(inst: Dictionary, kind: String, pos: Vector3, yaw: float, scl: float) -> void:
	if not inst.has(kind):
		inst[kind] = []
	inst[kind].append(Transform3D(Basis.from_euler(Vector3(0, yaw, 0)).scaled(Vector3.ONE * scl), pos))

func _build_park() -> void:
	var y := WorldData.CITY_H + 0.17
	var rng := RandomNumberGenerator.new()
	rng.seed = 321
	var inst: Dictionary = {}
	# 噴泉
	var b := MeshKit.Builder.new(9)
	b.use(Mats.m("stone"))
	b.lathe([Vector2(0, 0), Vector2(7.0, 0), Vector2(7.0, 0.7), Vector2(6.5, 0.7), Vector2(6.5, 0.4), Vector2(0.0, 0.4)], 28, Color("#d9d3c6"), Color("#bfb8aa"), 0.01)
	b.lathe([Vector2(0.9, 0.4), Vector2(0.9, 1.6), Vector2(2.2, 2.0), Vector2(2.0, 2.2), Vector2(0.4, 1.9), Vector2(0.35, 3.2), Vector2(0.9, 3.5)], 20, Color("#d9d3c6"))
	b.use(Mats.m("glass"))
	b.pushv(Vector3(0, 0.62, 0)); b.cylinder(6.4, 6.4, 0.02, 28, Color(0.55, 0.78, 0.9, 1.0), true); b.pop()
	var fm := MeshInstance3D.new()
	fm.mesh = b.build()
	fm.position = Vector3(0, y, 0)
	prop_root.add_child(fm)
	var fb := StaticBody3D.new()
	fb.position = Vector3(0, y + 1.0, 0)
	var fcs := CollisionShape3D.new()
	var fcy := CylinderShape3D.new()
	fcy.radius = 7.0
	fcy.height = 2.0
	fcs.shape = fcy
	fb.add_child(fcs)
	prop_root.add_child(fb)
	# 長椅（圍繞）
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var holder := Interactable.new()
		holder.position = Vector3(cos(a) * 14.0, y, sin(a) * 14.0)
		holder.rotation.y = -a - PI * 0.5
		var mi := MeshInstance3D.new()
		mi.mesh = FurnitureModels.get_mesh("bench")
		holder.add_child(mi)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.6, 0.9, 0.6)
		cs.shape = sh
		cs.position = Vector3(0, 0.45, 0)
		holder.add_child(cs)
		holder.setup_furniture("bench", 0)
		prop_root.add_child(holder)
	# 樹與花壇
	for k in 40:
		var a2 := rng.randf() * TAU
		var d2 := rng.randf_range(18.0, 36.0)
		var px := cos(a2) * d2
		var pz := sin(a2) * d2
		if absf(px) < 4.0 or absf(pz) < 4.0:
			continue
		var kind: String = ["tree_round", "tree_maple", "tree_round", "tree_forest"][rng.randi() % 4]
		_add_inst(inst, kind, Vector3(px, y, pz), rng.randf() * TAU, rng.randf_range(0.7, 1.0))
	for k in 160:
		var a3 := rng.randf() * TAU
		var d3 := rng.randf_range(9.0, 36.0)
		var px3 := cos(a3) * d3
		var pz3 := sin(a3) * d3
		if absf(px3) < 3.5 or absf(pz3) < 3.5:
			continue
		var kind3: String = ["rose", "daisy", "flower_pink", "lavender", "sunflower", "wildflower", "grass_tuft", "bush"][rng.randi() % 8]
		_add_inst(inst, kind3, Vector3(px3, y, pz3), rng.randf() * TAU, rng.randf_range(0.9, 1.3))
	_add_multimesh_set(inst, veg_root, "park")
	# 樹木碰撞
	var tb := StaticBody3D.new()
	for kind in inst:
		if NatureModels.trunk_radius(kind) > 0.0:
			for t in inst[kind]:
				var cs2 := CollisionShape3D.new()
				var cy := CylinderShape3D.new()
				cy.radius = NatureModels.trunk_radius(kind) * 0.8
				cy.height = 4.0
				cs2.shape = cy
				cs2.position = (t as Transform3D).origin + Vector3(0, 2.0, 0)
				tb.add_child(cs2)
	prop_root.add_child(tb)

# ---------------- 探索標記 ----------------
func _build_discovery_markers() -> void:
	for d in wd.discoveries:
		var area := DiscoverySpot.new()
		area.setup(d)
		interactables_root.add_child(area)

func _build_world_edge_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "EdgeWalls"
	var e := 790.0
	for s in [[Vector3(0, 20, e), Vector3(1600, 60, 2)], [Vector3(0, 20, -e), Vector3(1600, 60, 2)], [Vector3(e, 20, 0), Vector3(2, 60, 1600)], [Vector3(-e, 20, 0), Vector3(2, 60, 1600)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = s[1]
		cs.shape = sh
		cs.position = s[0]
		body.add_child(cs)
	add_child(body)

# ---------------- 夜間燈光 ----------------
var _night_amt_cur := -1.0

func set_night(a: float) -> void:
	if absf(a - _night_amt_cur) < 0.01:
		return
	_night_amt_cur = a
	for l in night_lights:
		if is_instance_valid(l):
			l.visible = a > 0.35
	var tm: StandardMaterial3D = Mats.m("tower")
	tm.emission_energy_multiplier = 0.15 + a * 1.6
	var lm: StandardMaterial3D = Mats.m("lamp")
	lm.emission_energy_multiplier = 0.4 + a * 2.2
