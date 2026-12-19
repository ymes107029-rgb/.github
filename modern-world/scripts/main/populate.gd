class_name Populate
extends RefCounted
## 在世界中放置 NPC、動物、載具、可撿取物與任務道具。

static var _kn := 0

static func spawn_all(level: Level) -> void:
	var w: World = level.world
	var wd: WorldData = w.wd
	var root := Node3D.new()
	root.name = "Actors"
	level.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7731
	_kn = 0
	_npcs(root, wd)
	_animals(root, wd, rng)
	_vehicles(root, wd, rng)
	_pickups(w, wd, rng)

static func free_spot(wd: WorldData, cx: float, cz: float, rad: float, rng: RandomNumberGenerator, margin := 1.5, min_h := 3.4) -> Vector3:
	for i in 40:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * rad
		var x := cx + cos(a) * d
		var z := cz + sin(a) * d
		var h := wd.height_at(x, z)
		if h > min_h and not wd.is_blocked(x, z, margin) and wd.road_distance(x, z) > 2.5:
			return Vector3(x, h, z)
	return Vector3(cx, wd.height_at(cx, cz), cz)

static func _npcs(root: Node3D, wd: WorldData) -> void:
	for id in NpcDB.NPCS:
		var d: Dictionary = NpcDB.NPCS[id]
		var p2: Vector2 = d["pos"]
		var n := Npc.new()
		n.name = "NPC_" + id
		n.setup(id, d, Vector3(p2.x, wd.height_at(p2.x, p2.y), p2.y))
		root.add_child(n)

static func _animals(root: Node3D, wd: WorldData, rng: RandomNumberGenerator) -> void:
	var R := WorldData.REGION_CENTER
	var plan := [
		["dog", 3, R[WorldData.Region.CITY] if R.has(WorldData.Region.CITY) else Vector2.ZERO, 180.0],
		["dog", 2, Vector2(0, 480), 80.0],
		["cat", 3, Vector2(0, 0), 190.0],
		["cat", 2, Vector2(0, 470), 70.0],
		["rabbit", 8, Vector2(-470, 0), 150.0],
		["rabbit", 5, Vector2(0, 480), 100.0],
		["deer", 8, Vector2(-470, 0), 160.0],
		["deer", 5, Vector2(0, -420), 70.0],
		["bird", 8, Vector2(0, 0), 190.0],
		["bird", 6, Vector2(-470, 0), 150.0],
		["bird", 6, Vector2(0, 480), 120.0],
		["bird", 4, Vector2(560, 0), 60.0],
	]
	for pl in plan:
		var kind: String = pl[0]
		var cnt: int = pl[1]
		var c: Vector2 = pl[2]
		var r: float = pl[3]
		for i in cnt:
			var pos := free_spot(wd, c.x, c.y, r, rng, 2.0)
			var a := Animal.new()
			a.name = "%s_%d" % [kind, root.get_child_count()]
			a.setup(kind, rng.randi() % 3, pos)
			root.add_child(a)
	# 魚：湖與近海
	for i in 12:
		var a2 := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 34.0
		var f := Animal.new()
		f.setup("fish", rng.randi() % 3, Vector3(WorldData.LAKE_CENTER.x + cos(a2) * d, WorldData.LAKE_LEVEL - 0.7, WorldData.LAKE_CENTER.y + sin(a2) * d), WorldData.LAKE_LEVEL)
		root.add_child(f)
	for i in 14:
		var fx := rng.randf_range(480.0, 540.0)
		var fz := rng.randf_range(-120.0, 120.0)
		var f2 := Animal.new()
		f2.setup("fish", rng.randi() % 3, Vector3(fx, -1.2, fz), 0.0)
		root.add_child(f2)

static func _vehicles(root: Node3D, wd: WorldData, rng: RandomNumberGenerator) -> void:
	var list := [
		["sedan", 0, Vector3(45, 0, 100), 0.0],
		["suv", 1, Vector3(-45, 0, -100), PI],
		["sedan", 2, Vector3(135, 0, 100), 0.0],
		["offroad", 0, Vector3(6, 0, 452), 0.0],
		["offroad", 1, Vector3(-440, 0, -10), 1.2],
		["suv", 2, Vector3(24, 0, -405), 0.5],
	]
	for v in list:
		var pos: Vector3 = v[2]
		pos.y = wd.height_at(pos.x, pos.z) + 1.1
		var car := Car.new()
		car.setup(v[0], v[1], Transform3D(Basis(Vector3.UP, v[3]), pos))
		car.name = "Car_%s_%d" % [v[0], root.get_child_count()]
		root.add_child(car)
	for b in [Vector3(14, 0, 16), Vector3(-8, 0, 462), Vector3(430, 0, 14)]:
		var lv := LightVehicle.new()
		var fs := free_spot(wd, b.x + (46.0 if b.x < 100.0 and b.z < 100.0 else 0.0), b.z, 14.0, rng, 1.0)
		lv.setup("bicycle", rng.randi() % 3, fs, rng.randf() * TAU)
		lv.name = "Bike_%d" % root.get_child_count()
		root.add_child(lv)
	# 船：碼頭東側水面
	var bp := Vector3(468, 0, 8)
	for x in range(462, 540, 4):
		if wd.height_at(x, 14.0) < -1.0:
			bp = Vector3(x, 0, 14)
			break
	var boat := LightVehicle.new()
	boat.setup("boat", 0, Vector3(bp.x, -0.25, bp.z), PI * 0.5)
	boat.name = "Boat_0"
	root.add_child(boat)

static func _pickups(w: World, wd: WorldData, rng: RandomNumberGenerator) -> void:
	var par: Node3D = w.interactables_root
	# [item, count, center, radius, amount/stack, region-based]
	var spawns := [
		["rose_item", 14, Vector2(0, 0), 200.0], ["daisy_item", 14, Vector2(0, 0), 200.0],
		["lavender_item", 8, Vector2(0, 0), 200.0], ["sunflower_item", 8, Vector2(0, 480), 110.0],
		["rose_item", 6, Vector2(0, 480), 120.0], ["daisy_item", 6, Vector2(0, 480), 120.0],
		["grain", 36, Vector2(60, 505), 70.0], ["grain", 10, Vector2(0, 480), 100.0],
		["mushroom_food", 14, Vector2(-470, 0), 150.0], ["fern_item", 8, Vector2(-470, 0), 150.0],
		["berries", 10, Vector2(-470, 0), 160.0], ["herb", 8, Vector2(-470, 0), 160.0],
		["herb", 4, Vector2(0, -400), 100.0], ["apple", 6, Vector2(0, 0), 190.0],
		["apple", 6, Vector2(0, 480), 100.0],
		["seashell", 10, Vector2(430, 0), 90.0], ["pebble", 6, Vector2(430, 0), 90.0],
		["stone", 10, Vector2(0, -400), 140.0], ["stick", 12, Vector2(-470, 0), 150.0],
		["metal_scrap", 14, Vector2(-520, -470), 60.0], ["glass", 3, Vector2(-520, -470), 50.0],
		["stone", 6, Vector2(-520, -470), 60.0], ["coal", 5, Vector2(-520, -470), 60.0],
		["feather", 6, Vector2(-470, 0), 150.0], ["feather", 4, Vector2(0, 480), 100.0],
	]
	for s in spawns:
		var c: Vector2 = s[2]
		for i in s[1]:
			var pos := free_spot(wd, c.x, c.y, s[3], rng, 1.0)
			_kn += 1
			var k := "p%d" % _kn
			if Game.taken.has(k):
				continue
			Pickup.spawn(par, s[0], 1, pos, false).key = k
	# 固定位置道具
	var fixed := [
		["axe", Vector2(-425, -36)], ["pickaxe", Vector2(-33, -2)], ["binoculars", Vector2(446, 10)],
		["lost_cat_tag", Vector2(-472, 52)], ["toolbox", Vector2(-514, -468)], ["factory_key", Vector2(-505, -455)],
		["amber", Vector2(-565, -66)], ["antler", Vector2(-455, 70)], ["old_photo", Vector2(18, -30)],
		["old_coin", Vector2(-120, 556)], ["pearl", Vector2(438, 100)], ["crystal", Vector2(115, -478)],
		["gear", Vector2(-498, -470)], ["amber", Vector2(-60, -492)],
	]
	for f in fixed:
		var p2: Vector2 = f[1]
		var pos2 := Vector3(p2.x, wd.height_at(p2.x, p2.y), p2.y)
		if wd.is_blocked(pos2.x, pos2.z, 0.6):
			pos2 = free_spot(wd, p2.x, p2.y, 8.0, rng, 1.0)
		_kn += 1
		var k2 := "p%d" % _kn
		if Game.taken.has(k2):
			continue
		Pickup.spawn(par, f[0], 1, pos2, false).key = k2
