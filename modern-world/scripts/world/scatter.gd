class_name Scatter
extends RefCounted
## 植被與岩石散佈：以 MultiMesh 為單位，依區域與地形決定種類與密度。

var wd: WorldData
const R := WorldData.Region

# kind → 可見距離
const VIS := {
	"tree_forest": 320.0, "tree_round": 300.0, "tree_pine": 330.0, "tree_maple": 300.0, "tree_palm": 280.0, "tree_dead": 260.0,
	"bush": 140.0, "fern": 70.0, "mushroom": 55.0, "rose": 60.0, "flower_pink": 60.0, "sunflower": 80.0, "daisy": 55.0, "lavender": 60.0,
	"wildflower": 55.0, "grass_tuft": 42.0, "lily": 120.0, "reed": 110.0,
	"rock_pebble": 80.0, "rock_boulder": 240.0, "rock_mountain": 360.0, "rock_cracked": 240.0, "rock_river": 90.0, "rock_moss": 200.0,
}
const SHADOW_OFF := ["grass_tuft", "fern", "mushroom", "rose", "flower_pink", "sunflower", "daisy", "lavender", "wildflower", "lily", "reed", "rock_pebble", "rock_river"]

func _init(world_data: WorldData) -> void:
	wd = world_data

func _pick(rng: RandomNumberGenerator, table: Array) -> String:
	var total := 0.0
	for e in table:
		total += e[1]
	var r := rng.randf() * total
	for e in table:
		r -= e[1]
		if r <= 0.0:
			return e[0]
	return table[0][0]

## 生成一個區塊的散佈資料：{kind: [Transform3D...]}，以及碰撞物 [[pos, radius, height]]。
func generate_chunk(cx: int, cz: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = wd.seed_value * 31 + cx * 1009 + cz * 7919
	var out: Dictionary = {}
	var colliders: Array = []
	var x0 := -WorldData.HALF + cx * WorldData.CHUNK_CELLS * WorldData.CELL
	var z0 := -WorldData.HALF + cz * WorldData.CHUNK_CELLS * WorldData.CELL
	var size := WorldData.CHUNK_CELLS * WorldData.CELL
	# ---- 樹與大型物件（間距 6m 抖動格）----
	var step := 6.0
	var gx := 0.0
	while gx < size:
		var gz := 0.0
		while gz < size:
			var x := x0 + gx + rng.randf() * step
			var z := z0 + gz + rng.randf() * step
			gz += step
			if absf(x) > 780.0 or absf(z) > 780.0:
				continue
			_try_place_big(rng, out, colliders, x, z)
		gx += step
	# ---- 草叢 ----
	var gstep := 3.4
	gx = 0.0
	while gx < size:
		var gz2 := 0.0
		while gz2 < size:
			var x := x0 + gx + rng.randf() * gstep
			var z := z0 + gz2 + rng.randf() * gstep
			gz2 += gstep
			_try_place_grass(rng, out, x, z)
		gx += gstep
	# ---- 花叢 / 蘑菇 / 蕨 ----
	for k in 9:
		var x := x0 + rng.randf() * size
		var z := z0 + rng.randf() * size
		_try_place_patch(rng, out, x, z)
	return {"inst": out, "colliders": colliders}

func _add(out: Dictionary, kind: String, pos: Vector3, yaw: float, scl: float, tilt := Vector3.ZERO) -> void:
	if not out.has(kind):
		out[kind] = []
	var b := Basis.from_euler(Vector3(tilt.x, yaw, tilt.z)).scaled(Vector3.ONE * scl)
	out[kind].append(Transform3D(b, pos))

func _try_place_big(rng: RandomNumberGenerator, out: Dictionary, col: Array, x: float, z: float) -> void:
	var cheb := maxf(absf(x), absf(z))
	if cheb < 246.0:
		return
	var h := wd.height_at(x, z)
	if h < 0.9:
		return
	if wd.road_distance(x, z) < 9.0 or wd.is_blocked(x, z, 4.0):
		return
	var w := wd.region_weights(x, z)
	var slope := wd.slope_at(x, z)
	var yaw := rng.randf() * TAU
	var pos := Vector3(x, h - 0.1, z)
	var r := rng.randf()
	# 森林
	if w[R.FOREST] > 0.12 and r < 0.8 * w[R.FOREST] and slope < 0.5:
		var ld := Vector2(x, z).distance_to(WorldData.LAKE_CENTER)
		if ld < WorldData.LAKE_R * 1.35:
			if rng.randf() < 0.8:
				return
		var kind := _pick(rng, [["tree_forest", 45], ["tree_pine", 24], ["tree_round", 14], ["tree_maple", 10], ["tree_dead", 4], ["bush", 12], ["rock_moss", 3], ["rock_boulder", 2]])
		var s := rng.randf_range(0.8, 1.3)
		_place_kind(out, col, kind, pos, yaw, s, rng)
		return
	# 山區
	if w[R.MOUNTAIN] > 0.1:
		var alt := h
		var table: Array
		if alt < 45.0:
			table = [["tree_pine", 40], ["tree_round", 6], ["bush", 8], ["rock_boulder", 9], ["rock_mountain", 3]]
		elif alt < 85.0:
			table = [["tree_pine", 12], ["tree_dead", 10], ["rock_boulder", 18], ["rock_mountain", 14], ["rock_cracked", 4]]
		else:
			table = [["rock_mountain", 16], ["rock_cracked", 5], ["rock_boulder", 8]]
		var dens := 0.6 * w[R.MOUNTAIN] + 0.1 * slope
		if r < dens * (0.5 if alt >= 85.0 else 1.0):
			var kind2 := _pick(rng, table)
			_place_kind(out, col, kind2, pos, yaw, rng.randf_range(0.8, 1.5), rng)
			return
	# 廢棄設施
	if w[R.ABANDONED] > 0.2 and r < 0.14 * w[R.ABANDONED] + 0.04:
		var kind3 := _pick(rng, [["tree_dead", 50], ["rock_boulder", 12], ["bush", 10], ["rock_cracked", 8], ["rock_pebble", 20]])
		_place_kind(out, col, kind3, pos, yaw, rng.randf_range(0.8, 1.3), rng)
		return
	# 海岸
	if w[R.COAST] > 0.15:
		if h > 1.2 and h < 6.5 and r < 0.12 * w[R.COAST]:
			_place_kind(out, col, "tree_palm", pos, yaw, rng.randf_range(0.8, 1.2), rng, Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1)))
			return
		if h > 0.9 and h < 12.0 and r < 0.05 * w[R.COAST] + 0.01:
			var kind4 := _pick(rng, [["rock_boulder", 30], ["rock_river", 30], ["bush", 24], ["rock_moss", 8]])
			_place_kind(out, col, kind4, pos, yaw, rng.randf_range(0.7, 1.3), rng)
			return
	# 鄉村
	if w[R.VILLAGE] > 0.2 and r < 0.1 * w[R.VILLAGE]:
		var kind5 := _pick(rng, [["tree_round", 40], ["tree_maple", 25], ["bush", 30], ["rock_boulder", 4]])
		_place_kind(out, col, kind5, pos, yaw, rng.randf_range(0.85, 1.25), rng)
		return
	# 零星
	if w[R.CITY] < 0.2 and r < 0.012:
		_place_kind(out, col, "rock_boulder", pos, yaw, rng.randf_range(0.5, 1.2), rng)

func _place_kind(out: Dictionary, col: Array, kind: String, pos: Vector3, yaw: float, s: float, rng: RandomNumberGenerator, tilt := Vector3.ZERO) -> void:
	if kind.begins_with("rock_") and kind != "rock_pebble" and kind != "rock_river":
		tilt = Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
		pos.y -= 0.15 * s
	_add(out, kind, pos, yaw, s, tilt)
	var tr := NatureModels.trunk_radius(kind)
	if tr > 0.0:
		col.append([pos, tr * s, 5.0 * s if kind.begins_with("tree") else 2.0 * s, kind])

func _try_place_grass(rng: RandomNumberGenerator, out: Dictionary, x: float, z: float) -> void:
	if absf(x) > 780.0 or absf(z) > 780.0:
		return
	if maxf(absf(x), absf(z)) < 244.0:
		return
	var h := wd.height_at(x, z)
	if h < 3.4 or h > 80.0:
		return
	if wd.road_distance(x, z) < 6.5 or wd.is_blocked(x, z, 1.0):
		return
	var w := wd.region_weights(x, z)
	var p := 0.3 * w[R.FOREST] + 0.75 * w[R.VILLAGE] + 0.22 * w[R.COAST] + 0.3 * w[R.MOUNTAIN] * clampf((55.0 - h) / 40.0, 0.0, 1.0) + 0.08 * w[R.ABANDONED]
	if rng.randf() > p:
		return
	if wd.slope_at(x, z) > 0.3:
		return
	_add(out, "grass_tuft", Vector3(x, h - 0.02, z), rng.randf() * TAU, rng.randf_range(0.8, 1.5))

func _try_place_patch(rng: RandomNumberGenerator, out: Dictionary, x: float, z: float) -> void:
	if absf(x) > 780.0 or absf(z) > 780.0 or maxf(absf(x), absf(z)) < 246.0:
		return
	var h := wd.height_at(x, z)
	if h < 1.0:
		return
	var w := wd.region_weights(x, z)
	if wd.road_distance(x, z) < 8.0 or wd.is_blocked(x, z, 3.0):
		return
	var kinds: Array
	var n := rng.randi_range(8, 22)
	var rad := rng.randf_range(2.5, 6.0)
	if w[R.VILLAGE] > 0.35:
		kinds = [["sunflower", 30], ["daisy", 26], ["wildflower", 24], ["lavender", 14], ["rose", 6]]
	elif w[R.FOREST] > 0.35:
		var ld := Vector2(x, z).distance_to(WorldData.LAKE_CENTER)
		if ld < WorldData.LAKE_R * 1.1:
			return
		kinds = [["fern", 34], ["mushroom", 24], ["wildflower", 26], ["daisy", 8], ["rose", 4], ["flower_pink", 4]]
	elif w[R.COAST] > 0.35 and h > 2.5:
		kinds = [["flower_pink", 30], ["daisy", 24], ["lavender", 22], ["wildflower", 24]]
	elif w[R.MOUNTAIN] > 0.35 and h < 55.0:
		kinds = [["wildflower", 40], ["lavender", 24], ["daisy", 20], ["fern", 16]]
	else:
		return
	var main := _pick(rng, kinds)
	for k in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * rad
		var px := x + cos(a) * d
		var pz := z + sin(a) * d
		var ph := wd.height_at(px, pz)
		if ph < 1.0 or wd.road_distance(px, pz) < 6.0 or wd.is_blocked(px, pz, 1.0) or wd.slope_at(px, pz) > 0.35:
			continue
		var kind := main if rng.randf() < 0.65 else _pick(rng, kinds)
		_add(out, kind, Vector3(px, ph - 0.02, pz), rng.randf() * TAU, rng.randf_range(0.85, 1.3), Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08)))

## 湖泊水生植物
func lake_plants() -> Dictionary:
	var out: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var c := WorldData.LAKE_CENTER
	for i in 40:
		var a := rng.randf() * TAU
		var d := rng.randf_range(8.0, WorldData.LAKE_R * 0.85)
		_add(out, "lily", Vector3(c.x + cos(a) * d, WorldData.LAKE_LEVEL + 0.02, c.y + sin(a) * d), rng.randf() * TAU, rng.randf_range(0.8, 1.3))
	for i in 60:
		var a2 := rng.randf() * TAU
		var d2 := rng.randf_range(WorldData.LAKE_R * 0.78, WorldData.LAKE_R * 1.05)
		var px := c.x + cos(a2) * d2
		var pz := c.y + sin(a2) * d2
		var ph := wd.height_at(px, pz)
		if ph < WorldData.LAKE_LEVEL + 0.8 and ph > WorldData.LAKE_LEVEL - 2.0:
			_add(out, "reed", Vector3(px, ph - 0.05, pz), rng.randf() * TAU, rng.randf_range(0.8, 1.4))
	return out
