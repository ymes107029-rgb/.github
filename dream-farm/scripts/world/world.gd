class_name World
extends Node2D
## 大地圖：地形生成、物件、碰撞格、區域解鎖、四季外觀

const W := 128
const H := 96
const T := 32
const SEED := 20260101

enum G { GRASS, FLOWER, FOREST, LUSH, ROCK, SAND, COBBLE, PLANK, WATER }
const SEASON_KEYS := ["spring", "summer", "autumn", "winter"]

var ground := PackedInt32Array()
var variant := PackedInt32Array()
var path_row := PackedInt32Array()     # -1 無 / 0 土徑 1 沙 2 石磚 3 岩
var deep := PackedByteArray()
var solid := PackedByteArray()          # 1: 靜態阻擋
var objs := {}                          # Vector2i -> 物件資料
var extra_solid := {}                   # 玩家擺放物件造成的阻擋
var soil := {}                          # Vector2i -> 0 乾 / 1 濕
var doors := {}                         # Vector2i -> 室內 id
var building_nodes := {}
var extra_nodes := {}                   # 擺放的室外裝飾節點
var dirty_nav := true

var base_layer: TileMapLayer
var path_layer: TileMapLayer
var water_layer: TileMapLayer
var soil_layer: TileMapLayer
var ysort: Node2D
var overlay_layer: Node2D
var season := 0
var rng := RandomNumberGenerator.new()
var _gates := {}
var _lamps: Array = []
var _fountain_nodes: Array = []
var _anim_t := 0.0

func _ready() -> void:
	y_sort_enabled = false

func idx(c: Vector2i) -> int:
	return c.y * W + c.x

func inb(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H

# ================== 生成 ==================
func generate(new_game: bool) -> void:
	rng.seed = SEED
	ground.resize(W * H); variant.resize(W * H); path_row.resize(W * H)
	deep.resize(W * H); solid.resize(W * H)
	for i in W * H:
		ground[i] = G.GRASS
		variant[i] = 0
		path_row[i] = -1
		deep[i] = 0
		solid[i] = 0
	_gen_terrain()
	_gen_buildings()
	if new_game:
		_gen_objects()
	dirty_nav = true

func _noise(x: float, y: float, s := 1.0) -> float:
	return (sin(x * 0.37 * s + 1.3) * cos(y * 0.29 * s + 0.7) + sin((x + y) * 0.21 * s)) * 0.5

func _set_g(c: Vector2i, g: int) -> void:
	if inb(c): ground[idx(c)] = g

func _fill_rect(r: Array, g: int) -> void:
	for y in range(r[1], r[3] + 1):
		for x in range(r[0], r[2] + 1):
			_set_g(Vector2i(x, y), g)

func _blob_fill(r: Array, g: int, amp: float) -> void:
	for y in range(r[1], r[3] + 1):
		for x in range(r[0], r[2] + 1):
			var e: int = mini(mini(x - r[0], r[2] - x), mini(y - r[1], r[3] - y))
			var th := amp * (0.55 + 0.45 * _noise(x * 1.7, y * 1.7, 1.0))
			if e >= th:
				_set_g(Vector2i(x, y), g)

func _path(r_from: Vector2i, r_to: Vector2i, row: int, width := 1) -> void:
	var c := r_from
	var step_x := signi(r_to.x - r_from.x)
	var step_y := signi(r_to.y - r_from.y)
	while c.x != r_to.x:
		_dot(c, row, width); c.x += step_x
	while c.y != r_to.y:
		_dot(c, row, width); c.y += step_y
	_dot(c, row, width)

func _dot(c: Vector2i, row: int, width: int) -> void:
	for dx in width:
		for dy in width:
			var p := Vector2i(c.x + dx, c.y + dy)
			if inb(p) and ground[idx(p)] != G.WATER:
				path_row[idx(p)] = row

func _gen_terrain() -> void:
	var R = Data.world.regions
	# 區域基底
	_blob_fill(R.forest.rect, G.FOREST, 3.0)
	_fill_rect(R.mountain.rect, G.ROCK)
	for y in range(R.mountain.rect[1], R.mountain.rect[3] + 1):
		for x in range(R.mountain.rect[0], R.mountain.rect[2] + 1):
			var edge: int = mini(mini(x - R.mountain.rect[0], R.mountain.rect[2] - x), mini(y - R.mountain.rect[1], R.mountain.rect[3] - y))
			if edge < 2 + int(2 * _noise(x, y, 2.0) + 2) % 3 and _noise(x, y, 1.3) > -0.2:
				_set_g(Vector2i(x, y), G.GRASS)
	_blob_fill(R.beach.rect, G.SAND, 2.5)
	for y in range(R.beach.rect[1], R.beach.rect[3] + 1):
		for x in range(R.beach.rect[0], R.beach.rect[2] + 1):
			var wave := 86 + int(round(1.6 * sin(x * 0.45) + 1.0 * sin(x * 0.17 + 2.0)))
			if y >= wave:
				_set_g(Vector2i(x, y), G.WATER)
			elif y < R.beach.rect[1] + 3 and _noise(x, y, 1.7) > -0.1:
				_set_g(Vector2i(x, y), G.GRASS)
	_blob_fill(R.secret.rect, G.LUSH, 3.0)
	for y in range(R.secret.rect[1], R.secret.rect[3] + 1):
		for x in range(R.secret.rect[0], R.secret.rect[2] + 1):
			if ground[idx(Vector2i(x, y))] == G.LUSH and rng.randf() < 0.07:
				_set_g(Vector2i(x, y), G.FLOWER)
	# 祕密花園小池塘（彩虹魚）
	for y in range(80, 91):
		for x in range(12, 29):
			var sdx = (x - 20.0) / 6.0
			var sdy = (y - 86.0) / 3.6
			if sdx * sdx + sdy * sdy < 1.0:
				_set_g(Vector2i(x, y), G.WATER)
	# 湖
	var L = R.lake.rect
	var cx = (L[0] + L[2]) * 0.5
	var cy = (L[1] + L[3]) * 0.5 + 1
	for y in range(L[1], L[3] + 1):
		for x in range(L[0], L[2] + 1):
			var dx = (x - cx) / 19.0
			var dy = (y - cy) / 11.5
			var d = dx * dx + dy * dy + 0.05 * _noise(x, y, 2.4)
			if d < 1.0:
				_set_g(Vector2i(x, y), G.WATER)
			elif d < 1.22:
				_set_g(Vector2i(x, y), G.SAND)
	# 牧場池塘
	var pr: Array = Data.world.pond
	var pcx = (pr[0] + pr[2]) * 0.5
	var pcy = (pr[1] + pr[3]) * 0.5
	for y in range(pr[1] - 1, pr[3] + 2):
		for x in range(pr[0] - 1, pr[2] + 2):
			var ddx = (x - pcx) / 4.6
			var ddy = (y - pcy) / 3.9
			if ddx * ddx + ddy * ddy < 1.0:
				_set_g(Vector2i(x, y), G.WATER)
	# 農場旁的花草
	for i in W * H:
		if ground[i] == G.GRASS and rng.randf() < 0.05:
			ground[i] = G.FLOWER
	# 農場/村莊偏淺色草地保持 GRASS
	# 廣場與道路
	_fill_rect([64, 11, 76, 17], G.COBBLE)
	_path(Vector2i(46, 10), Vector2i(94, 10), 2, 2)
	_path(Vector2i(50, 23), Vector2i(86, 23), 2, 2)
	_path(Vector2i(68, 10), Vector2i(68, 40), 2, 2)
	_path(Vector2i(95, 10), Vector2i(112, 10), 0, 2)
	_path(Vector2i(112, 10), Vector2i(112, 12), 0, 1)
	_path(Vector2i(63, 41), Vector2i(63, 43), 0, 1)
	_path(Vector2i(63, 41), Vector2i(69, 41), 0, 1)
	_path(Vector2i(38, 44), Vector2i(47, 44), 0, 1)
	_path(Vector2i(86, 50), Vector2i(96, 50), 0, 1)
	_path(Vector2i(63, 67), Vector2i(63, 80), 0, 1)
	_path(Vector2i(63, 80), Vector2i(70, 80), 1, 1)
	_path(Vector2i(70, 80), Vector2i(70, 85), 1, 1)
	_path(Vector2i(44, 14), Vector2i(33, 14), 0, 1)
	_path(Vector2i(39, 11), Vector2i(39, 14), 0, 1)
	_path(Vector2i(48, 36), Vector2i(48, 44), 0, 1)
	_path(Vector2i(44, 80), Vector2i(38, 80), 0, 1)
	_path(Vector2i(44, 80), Vector2i(63, 80), 1, 1)
	_path(Vector2i(20, 44), Vector2i(38, 44), 0, 1)
	_path(Vector2i(20, 44), Vector2i(20, 60), 0, 1)
	_path(Vector2i(112, 12), Vector2i(112, 22), 0, 1)
	# 湖畔碼頭與海邊棧橋（木板）
	for x in range(25, 34):
		_set_g(Vector2i(x, 14), G.PLANK)
		_set_g(Vector2i(x, 15), G.PLANK)
		path_row[idx(Vector2i(x, 14))] = -1
		path_row[idx(Vector2i(x, 15))] = -1
	for y in range(80, 90):
		_set_g(Vector2i(70, y), G.PLANK)
		_set_g(Vector2i(71, y), G.PLANK)
		path_row[idx(Vector2i(70, y))] = -1
		path_row[idx(Vector2i(71, y))] = -1
	# 動物牧場圍欄區地面
	# 變體與深水
	for i in W * H:
		variant[i] = (i * 7 + (i / W) * 3 + rng.randi() % 3) % 8
	for y in H:
		for x in W:
			var c := Vector2i(x, y)
			if ground[idx(c)] == G.WATER:
				var all_water := true
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						var p := Vector2i(x + dx, y + dy)
						if inb(p) and ground[idx(p)] != G.WATER:
							all_water = false
				deep[idx(c)] = 1 if all_water else 0
	# 水域不可有疊層
	for i in W * H:
		if ground[i] == G.WATER:
			path_row[i] = -1

func _gen_buildings() -> void:
	for b in Data.world.buildings:
		var f: Array = b.foot
		for y in range(f[1], f[3] + 1):
			for x in range(f[0], f[2] + 1):
				solid[idx(Vector2i(x, y))] = 1
		if b.get("door", null) != null:
			var d := Vector2i(b.door[0], b.door[1])
			solid[idx(d)] = 0
			if b.interior != null and b.interior != "":
				doors[d] = b.interior
	# 農場地面：房前廣場感
	for y in range(30, 36):
		pass

# ---------------- 物件 ----------------
func _free_cell(c: Vector2i) -> bool:
	if not inb(c) or solid[idx(c)] == 1 or ground[idx(c)] == G.WATER or ground[idx(c)] == G.PLANK:
		return false
	if path_row[idx(c)] >= 0 or objs.has(c) or doors.has(c):
		return false
	for b in Data.world.buildings:
		var f: Array = b.foot
		if c.x >= f[0] - 1 and c.x <= f[2] + 1 and c.y >= f[1] - 1 and c.y <= f[3] + 2:
			return false
	return true

func _put(c: Vector2i, k: String, t: String, hp := 1, cells: Array = []) -> void:
	var o := {"k": k, "t": t, "v": rng.randi() % 3, "hp": hp, "c": c, "cells": cells}
	objs[c] = o
	if cells.is_empty():
		solid_obj(c, o, true)
	else:
		for cc in cells:
			objs[cc] = {"ref": c}
		solid_obj(c, o, true)

func solid_obj(c: Vector2i, o: Dictionary, on: bool) -> void:
	var blocks := ["tree", "stump", "rock", "ore", "gate_obj", "well", "board"]
	if o.k in blocks:
		var cells: Array = o.cells if not o.cells.is_empty() else [c]
		for cc in cells:
			solid[idx(cc)] = 1 if on else 0

func _gen_objects() -> void:
	var R = Data.world.regions
	var start := Vector2i(Data.world.start[0], Data.world.start[1])
	var protect_farm := Rect2i(50, 40, 26, 20)
	# --- 森林：樹木 ---
	var species := ["oak", "birch", "maple", "pine", "cherry_blossom"]
	for y in range(R.forest.rect[1], R.forest.rect[3] + 1):
		for x in range(R.forest.rect[0], R.forest.rect[2] + 1):
			var c := Vector2i(x, y)
			if not _free_cell(c): continue
			var r := rng.randf()
			var dens := 0.15 + 0.1 * _noise(x, y, 1.1)
			if r < dens:
				var sp: String = species[(x * 3 + y * 5 + rng.randi() % 3) % species.size()]
				_put(c, "tree", sp, 6)
			elif r < dens + 0.05:
				_put(c, "bush", ["plain", "berry", "flower"][rng.randi() % 3], 1)
			elif r < dens + 0.065:
				_put(c, "rock", "s", 2)
			elif r < dens + 0.08:
				_put(c, "stump", "stump", 3)
	# --- 農場：邊緣樹木、岩石、雜草（起始區保持空曠）---
	var fr: Array = R.farm.rect
	for y in range(fr[1], fr[3] + 1):
		for x in range(fr[0], fr[2] + 1):
			var c := Vector2i(x, y)
			if not _free_cell(c): continue
			if abs(c.x - start.x) < 3 and abs(c.y - start.y) < 3: continue
			# 初始農地（等級 0）保持乾淨，一開始就能直接翻土
			var f0: Array = Data.farm_levels[0]
			if c.x >= f0[0] - 1 and c.x <= f0[2] + 1 and c.y >= f0[1] - 1 and c.y <= f0[3] + 1: continue
			var inner := protect_farm.has_point(c)
			var r := rng.randf()
			if not inner and r < 0.05:
				_put(c, "tree", species[rng.randi() % 3], 6)
			elif r < 0.05 + (0.04 if inner else 0.02):
				_put(c, "weeds", "w", 1)
			elif r < 0.10 + (0.012 if inner else 0.01):
				_put(c, "rock", "s", 2)
			elif r < 0.114 and inner:
				_put(c, "stump", "stump", 3)
	# --- 村莊與其他區域的點綴 ---
	for rid in ["village", "pasture", "lake", "beach", "mountain", "secret"]:
		var rr: Array = R[rid].rect
		for y in range(rr[1], rr[3] + 1):
			for x in range(rr[0], rr[2] + 1):
				var c := Vector2i(x, y)
				if not _free_cell(c): continue
				var r := rng.randf()
				match rid:
					"village":
						if r < 0.03 and (y < 5 or y > 25 or x < 48 or x > 92): _put(c, "tree", species[rng.randi() % 4], 6)
						elif r < 0.045: _put(c, "bush", "flower", 1)
					"pasture":
						if r < 0.01: _put(c, "tree", "oak", 6)
						elif r < 0.02: _put(c, "weeds", "w", 1)
					"lake":
						if ground[idx(c)] == G.GRASS and r < 0.05: _put(c, "tree", species[rng.randi() % 3], 6)
						elif ground[idx(c)] == G.SAND and r < 0.08: _put(c, "reeds", "r", 1)
					"beach":
						if ground[idx(c)] == G.SAND and r < 0.012: _put(c, "tree", "palm", 6)
						elif ground[idx(c)] == G.SAND and r < 0.02: _put(c, "rock", "s", 2)
						elif ground[idx(c)] == G.GRASS and r < 0.04: _put(c, "bush", "plain", 1)
					"mountain":
						if ground[idx(c)] == G.ROCK:
							if r < 0.06: _put(c, "rock", "s", 2)
							elif r < 0.075: _put(c, "ore", ["coal", "copper_ore", "iron_ore", "silver_ore", "gold_ore", "crystal"][mini(5, int(maxf(0.0, (x - 96) / 5.0)))], 4)
							elif r < 0.09 and not ((x * 7 + y) % 5 == 0): _put(c, "tree", "pine", 6) if r < 0.083 else _put(c, "bush", "plain", 1)
						elif r < 0.04: _put(c, "tree", "pine", 6)
					"secret":
						if r < 0.07: _put(c, "tree", "cherry_blossom", 6)
						elif r < 0.10: _put(c, "glow", "g", 1)
						elif r < 0.12: _put(c, "bush", "flower", 1)
	# 小水池睡蓮
	for i in 14:
		var c := Vector2i(rng.randi_range(8, 40), rng.randi_range(5, 24))
		if inb(c) and ground[idx(c)] == G.WATER and deep[idx(c)] == 0 and not objs.has(c):
			objs[c] = {"k": "lily", "t": "l", "v": rng.randi() % 2, "hp": 1, "c": c, "cells": []}
	# 固定景物：水井、公告欄
	var sp = Data.world.spots
	_put_fixed("board", Vector2i(sp.board[0], sp.board[1]), [])
	_put_fixed("well", Vector2i(sp.well[0], sp.well[1]), [])
	_put_fixed("well", Vector2i(sp.well2[0], sp.well2[1]), [])
	_put_fixed("fountain", Vector2i(sp.fountain[0], sp.fountain[1]), [])
	_put_fixed("lamp", Vector2i(66, 10), [])
	_put_fixed("lamp", Vector2i(72, 10), [])
	_put_fixed("lamp", Vector2i(66, 24), [])
	_put_fixed("lamp", Vector2i(72, 24), [])
	_put_fixed("lamp", Vector2i(70, 28), [])
	_put_fixed("lamp", Vector2i(61, 42), [])
	# 動物圍欄
	_gen_fences()
	# 解鎖大門（視覺）
	_put_fixed("gate_mountain", Vector2i(96, 10), [])
	_put_fixed("gate_beach", Vector2i(63, 68), [])
	_put_fixed("gate_secret", Vector2i(38, 80), [])
	# 園遊會寶藏閃光
	for i in 4:
		_spawn_sparkle()

func _gen_fences() -> void:
	var zr := {"coop": Data.world.zones.coop, "barn": Data.world.zones.barn, "sheep": Data.world.zones.sheep, "pond": Data.world.zones.pond, "rabbit": [110, 50, 116, 56]}
	var cells := {}
	for z in zr:
		var r: Array = zr[z]
		for x in range(r[0], r[2] + 1):
			for y in [r[1], r[3]]:
				cells[Vector2i(x, y)] = z
		for y in range(r[1], r[3] + 1):
			for x in [r[0], r[2]]:
				cells[Vector2i(x, y)] = z
	# 出入口：每區南側（或西側）留兩格
	var gates := {"coop": [Vector2i(93, 56), Vector2i(94, 56)], "barn": [Vector2i(103, 57), Vector2i(104, 57)],
		"sheep": [Vector2i(99, 60), Vector2i(100, 60)], "pond": [Vector2i(108, 62), Vector2i(108, 63)], "rabbit": [Vector2i(112, 56), Vector2i(113, 56)]}
	for z in gates:
		for g in gates[z]:
			cells.erase(g)
	for c in cells:
		if not inb(c) or ground[idx(c)] == G.WATER: continue
		if objs.has(c): remove_obj(c)
		if solid[idx(c)] == 1: continue
		objs[c] = {"k": "fence", "t": "f", "v": 0, "hp": 99, "c": c, "cells": []}
		solid[idx(c)] = 1
		path_row[idx(c)] = -1

func _put_fixed(k: String, c: Vector2i, cells: Array) -> void:
	var cl := []
	match k:
		"well": cl = [c]
		"board": cl = [c]
		"fountain": cl = [c, c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, -1), c + Vector2i(1, -1), c + Vector2i(-1, -1)]
		"lamp": cl = [c]
	var o := {"k": k, "t": k, "v": 0, "hp": 99, "c": c, "cells": cl}
	if objs.has(c) and objs[c].has("k"):
		remove_obj(c)
	objs[c] = o
	for cc in cl:
		if cc != c:
			if objs.has(cc) and objs[cc].has("k"): remove_obj(cc)
			objs[cc] = {"ref": c}
		solid[idx(cc)] = 1

func obj_at(c: Vector2i) -> Dictionary:
	var o = objs.get(c, null)
	if o == null: return {}
	if o.has("ref"):
		return objs.get(o.ref, {})
	return o

func remove_obj(c: Vector2i) -> void:
	var o := obj_at(c)
	if o.is_empty(): return
	var cells: Array = o.cells if not o.cells.is_empty() else [o.c]
	for cc in cells:
		if inb(cc): solid[idx(cc)] = 0
		objs.erase(cc)
	objs.erase(o.c)
	solid[idx(o.c)] = 0
	if o.get("node") != null and is_instance_valid(o.node):
		o.node.queue_free()
	dirty_nav = true

func _spawn_sparkle() -> void:
	for tries in 40:
		var rid: String = ["beach", "mountain", "secret", "forest", "farm"][rng.randi() % 5]
		var rr: Array = Data.world.regions[rid].rect
		var c := Vector2i(rng.randi_range(rr[0], rr[2]), rng.randi_range(rr[1], rr[3]))
		if _free_cell(c) and ground[idx(c)] != G.WATER:
			objs[c] = {"k": "sparkle", "t": "s", "v": 0, "hp": 1, "c": c, "cells": []}
			return

# ================== 視覺 ==================
func build_visual() -> void:
	for ch in get_children():
		ch.queue_free()
	base_layer = TileMapLayer.new(); base_layer.name = "Base"
	water_layer = TileMapLayer.new(); water_layer.name = "Water"
	path_layer = TileMapLayer.new(); path_layer.name = "Path"
	soil_layer = TileMapLayer.new(); soil_layer.name = "Soil"
	for l in [water_layer, base_layer, path_layer, soil_layer]:
		l.rendering_quadrant_size = 16
		add_child(l)
	ysort = Node2D.new(); ysort.name = "Objects"; ysort.y_sort_enabled = true
	add_child(ysort)
	overlay_layer = Node2D.new(); overlay_layer.name = "Overlay"
	add_child(overlay_layer)
	farm_border = Node2D.new(); farm_border.name = "FarmBorder"
	farm_border.set_script(load("res://scripts/world/farm_border.gd"))
	farm_border.z_index = 1
	add_child(farm_border)
	refresh_farm_border()
	_fill_tiles()
	_build_buildings()
	for c in objs.keys():
		var o: Dictionary = objs[c]
		if o.has("k"):
			_make_node(o)
	apply_season(TimeManager.season)

func _fill_tiles() -> void:
	for y in H:
		for x in W:
			var c := Vector2i(x, y)
			var g := ground[idx(c)]
			if g == G.WATER:
				water_layer.set_cell(c, 0, Vector2i(0, 1) if deep[idx(c)] == 1 else Vector2i(_water_mask(c) * 4, 0))
				# 水底以淺水鋪滿，使岸邊半透明部分不透空
			else:
				base_layer.set_cell(c, 0, Vector2i(variant[idx(c)], g))
	refresh_paths()

func _water_mask(c: Vector2i) -> int:
	var m := 0
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for i in 4:
		var p: Vector2i = c + dirs[i]
		if inb(p) and ground[idx(p)] != G.WATER:
			m |= (1 << i)
	return m

func refresh_paths() -> void:
	path_layer.clear()
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for y in H:
		for x in W:
			var c := Vector2i(x, y)
			var r := path_row[idx(c)]
			if r < 0: continue
			var m := 0
			for i in 4:
				var p: Vector2i = c + dirs[i]
				if not inb(p) or path_row[idx(p)] != r:
					m |= (1 << i)
			path_layer.set_cell(c, 0, Vector2i(m, r))
	refresh_soil()

func refresh_soil() -> void:
	soil_layer.clear()
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for c in soil.keys():
		var m := 0
		for i in 4:
			if not soil.has(c + dirs[i]):
				m |= (1 << i)
		soil_layer.set_cell(c, 0, Vector2i(m, 5 if soil[c] == 1 else 4))

func refresh_soil_cell(c: Vector2i) -> void:
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var cells := [c]
	for d in dirs: cells.append(c + d)
	for cc in cells:
		if soil.has(cc):
			var m := 0
			for i in 4:
				if not soil.has(cc + dirs[i]):
					m |= (1 << i)
			soil_layer.set_cell(cc, 0, Vector2i(m, 5 if soil[cc] == 1 else 4))
		else:
			soil_layer.erase_cell(cc)

func _build_buildings() -> void:
	for b in Data.world.buildings:
		var style: String = b.style
		var path := "res://assets/buildings/%s.png" % style
		if style == "house":
			path = "res://assets/buildings/house_%d.png" % GameManager.house_tier
		var t := Data.tex(path)
		if t == null: continue
		var f: Array = b.foot
		var s := Sprite2D.new()
		s.texture = t
		s.centered = false
		s.position = Vector2(f[0] * T - 8, (f[3] + 1) * T - t.get_height())
		s.set_meta("foot_y", (f[3] + 1) * T)
		s.y_sort_enabled = true
		var holder := Node2D.new()
		holder.position = Vector2(0, (f[3] + 1) * T - 1)
		holder.y_sort_enabled = true
		s.position -= holder.position
		holder.add_child(s)
		ysort.add_child(holder)
		building_nodes[b.id] = holder
		holder.set_meta("name", b.get("name", ""))
		if b.get("door", null) != null:
			var dm := Sprite2D.new()
			dm.texture = Data.tex("res://assets/objects/doormat.png")
			dm.centered = false
			dm.position = Vector2(b.door[0] * T, b.door[1] * T + T)
			overlay_layer.add_child(dm)

func refresh_house_sprite() -> void:
	var holder = building_nodes.get("farmhouse")
	if holder == null: return
	var s: Sprite2D = holder.get_child(0)
	var t := Data.tex("res://assets/buildings/house_%d.png" % GameManager.house_tier)
	s.texture = t

func _tex_for(o: Dictionary) -> Texture2D:
	var sn: String = SEASON_KEYS[season]
	var v: int = o.v
	match o.k:
		"tree":
			var t: String = o.t
			if t == "palm": return Data.tex("res://assets/trees/palm_%d.png" % v)
			return Data.tex("res://assets/trees/%s_%s_%d.png" % [t, sn, v])
		"stump":
			return Data.tex("res://assets/trees/stump%s.png" % ("_snow" if season == 3 else ""))
		"bush":
			return Data.tex("res://assets/objects/bush_%s_%s_%d.png" % [o.t, sn, v % 2])
		"weeds":
			return Data.tex("res://assets/objects/weeds_%s_%d.png" % [sn, v])
		"rock":
			if o.t == "l":
				return Data.tex("res://assets/objects/rock_l_%s%d.png" % ["snow_" if season == 3 else "", v % 2])
			return Data.tex("res://assets/objects/rock_s_%s%d.png" % ["snow_" if season == 3 else "", v % 2 if season == 3 else v])
		"ore": return Data.tex("res://assets/objects/ore_%s_%d.png" % [o.t, v % 2])
		"forage": return Data.tex("res://assets/objects/forage_%s.png" % o.t)
		"reeds": return Data.tex("res://assets/objects/reeds_%d.png" % (v % 2))
		"lily": return Data.tex("res://assets/objects/lilypad_%d.png" % (v % 2))
		"glow": return Data.tex("res://assets/objects/glow_flower_%d.png" % v)
		"sparkle": return Data.tex("res://assets/objects/sparkle_0.png")
		"well": return Data.tex("res://assets/objects/well.png")
		"board": return Data.tex("res://assets/objects/noticeboard.png")
		"fountain": return Data.tex("res://assets/furniture/fountain.png")
		"lamp": return Data.tex("res://assets/furniture/streetlamp.png")
		"fence": return Data.tex("res://assets/furniture/fence_%d.png" % _fence_mask(o.c))
		"gate_mountain": return Data.tex("res://assets/objects/rockfall.png")
		"gate_beach": return Data.tex("res://assets/objects/beach_gate.png")
		"gate_secret": return Data.tex("res://assets/objects/vinegate.png")
	return null

func _fence_mask(c: Vector2i) -> int:
	var m := 0
	for e in [[Vector2i(1, 0), 1], [Vector2i(-1, 0), 2], [Vector2i(0, 1), 4], [Vector2i(0, -1), 8]]:
		var o = objs.get(c + e[0], null)
		if o != null and o.get("k", "") == "fence": m |= e[1]
	return m

func _make_node(o: Dictionary) -> void:
	var t := _tex_for(o)
	if t == null: return
	var c: Vector2i = o.c
	var s := Sprite2D.new()
	s.texture = t
	s.centered = false
	var w := t.get_width()
	var h := t.get_height()
	var base := Vector2(c.x * T + 16, c.y * T + T - 2)
	var k: String = o.k
	match k:
		"tree": s.position = Vector2(-w / 2.0, -(h - 6))
		"well": s.position = Vector2(-w / 2.0 + 16 - 16, -(h - 6)) ; base = Vector2(c.x * T + 16, c.y * T + T)
		"board": s.position = Vector2(-w / 2.0, -(h - 6))
		"fountain": s.position = Vector2(-w / 2.0, -(h - 8)); base = Vector2(c.x * T + 16, c.y * T + T)
		"lamp": s.position = Vector2(-w / 2.0, -(h - 4))
		"fence": s.position = Vector2(-16, -(h - 2))
		"gate_mountain", "gate_beach", "gate_secret": s.position = Vector2(-w / 2.0, -(h - 4)); base = Vector2(c.x * T + 16, c.y * T + T)
		"lily": s.position = Vector2(-16, -30); s.z_index = -1
		"sparkle": s.position = Vector2(-16, -26)
		"glow": s.position = Vector2(-16, -30)
		_: s.position = Vector2(-w / 2.0, -(h - 2))
	var holder := Node2D.new()
	holder.position = base
	holder.add_child(s)
	if k == "lily":
		holder.z_index = -1
	ysort.add_child(holder)
	o["node"] = holder
	o["spr"] = s
	if k == "sparkle" or k == "glow":
		var tw := holder.create_tween().set_loops()
		tw.tween_property(s, "modulate:a", 0.45, 0.9)
		tw.tween_property(s, "modulate:a", 1.0, 0.9)
	if k == "lamp":
		var g := Sprite2D.new()
		g.texture = Data.tex("res://assets/objects/glow.png")
		g.position = Vector2(0, -h + 20)
		g.modulate = Color(1, 0.9, 0.55, 0.0)
		g.z_index = 5
		g.material = _add_mat()
		holder.add_child(g)
		o["glow"] = g
		_lamps.append(g)
	if k == "bush" and o.t == "berry" and not o.get("ready", true):
		s.modulate = Color(0.85, 0.85, 0.85)

var _add: CanvasItemMaterial
func _add_mat() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add

func set_night_lights(night: float) -> void:
	for g in _lamps:
		if is_instance_valid(g):
			g.modulate.a = night * 0.85

func apply_season(s: int) -> void:
	season = s
	base_layer.tile_set = TileSetBuilder.base(s)
	path_layer.tile_set = TileSetBuilder.overlay(s)
	soil_layer.tile_set = TileSetBuilder.overlay(s)
	water_layer.tile_set = TileSetBuilder.water(s)
	for c in objs.keys():
		var o: Dictionary = objs[c]
		if o.has("spr") and is_instance_valid(o.spr):
			var t := _tex_for(o)
			if t:
				o.spr.texture = t
				var w := t.get_width(); var h := t.get_height()
				if o.k == "tree": o.spr.position = Vector2(-w / 2.0, -(h - 6))

# ================== 查詢 ==================
func is_water(c: Vector2i) -> bool:
	return inb(c) and ground[idx(c)] == G.WATER

func blocked(c: Vector2i, for_player := true) -> bool:
	if not inb(c): return true
	var i := idx(c)
	if solid[i] == 1 or extra_solid.has(c): return true
	if ground[i] == G.WATER: return true
	if for_player:
		var rid := GameManager.region_at(c)
		if rid != "" and not GameManager.is_unlocked(rid): return true
	return false

func region_locked(c: Vector2i) -> String:
	var rid := GameManager.region_at(c)
	if rid != "" and not GameManager.is_unlocked(rid): return rid
	return ""

func walk_cost_ok(c: Vector2i) -> bool:
	return not blocked(c, false)

func can_till(c: Vector2i) -> bool:
	if not inb(c) or blocked(c, false): return false
	if objs.has(c) or soil.has(c): return false
	if FarmingManager.crops.has(c): return false
	var g := ground[idx(c)]
	if g == G.COBBLE or g == G.PLANK or g == G.SAND or g == G.ROCK: return false
	if path_row[idx(c)] >= 0: return false
	return farm_area().has_point(c)

var farm_border: Node2D
func refresh_farm_border() -> void:
	if farm_border: farm_border.set_area(farm_area())

func farm_area() -> Rect2i:
	var r: Array = Data.farm_levels[GameManager.farm_level]
	return Rect2i(r[0], r[1], r[2] - r[0] + 1, r[3] - r[1] + 1)

# ================== 互動 ==================
func daily_update() -> void:
	# 野外採集物、雜草、礦石、閃光補給
	var biome_forage = Data.forage
	var cnt := 0
	for c in objs.keys():
		if objs[c].has("k") and objs[c].k == "forage": cnt += 1
	var target := 70
	var tries := 0
	while cnt < target and tries < 400:
		tries += 1
		var rid: String = ["forest", "forest", "forest", "beach", "secret"][rng.randi() % 5]
		if not GameManager.is_unlocked(rid): continue
		var rr: Array = Data.world.regions[rid].rect
		var c := Vector2i(rng.randi_range(rr[0], rr[2]), rng.randi_range(rr[1], rr[3]))
		if not _free_cell(c): continue
		if rid == "beach" and ground[idx(c)] != G.SAND: continue
		var list: Array = biome_forage[rid]
		var opts := []
		for e in list:
			if TimeManager.season in e[1]: opts.append(e[0])
		if opts.is_empty(): continue
		_add_obj(c, "forage", opts[rng.randi() % opts.size()], 1)
		cnt += 1
	# 雜草
	for i in 12:
		var fr: Rect2i = farm_area()
		var c := Vector2i(rng.randi_range(fr.position.x, fr.end.x - 1), rng.randi_range(fr.position.y, fr.end.y - 1))
		if _free_cell(c) and not soil.has(c) and not FarmingManager.crops.has(c) and rng.randf() < 0.35:
			_add_obj(c, "weeds", "w", 1)
	# 礦石
	var mr: Array = Data.world.regions.mountain.rect
	for i in 6:
		var c := Vector2i(rng.randi_range(mr[0] + 3, mr[2] - 1), rng.randi_range(mr[1] + 3, mr[3] - 1))
		if _free_cell(c) and ground[idx(c)] == G.ROCK and rng.randf() < 0.5:
			var kinds := ["coal", "copper_ore", "iron_ore", "silver_ore", "gold_ore", "crystal"]
			_add_obj(c, "ore", kinds[mini(5, int(rng.randf() * rng.randf() * 6))], 4)
			_add_obj_solid(c)
	# 浮出新樹苗（森林）、閃光寶藏
	var spark := 0
	for c in objs.keys():
		if objs[c].has("k") and objs[c].k == "sparkle": spark += 1
	if spark < 5: _spawn_sparkle()
	# 莓果叢重新結果
	for c in objs.keys():
		var o: Dictionary = objs[c]
		if o.has("k") and o.k == "bush" and o.t == "berry" and not o.get("ready", true):
			o["wait"] = int(o.get("wait", 3)) - 1
			if o.wait <= 0:
				o["ready"] = true
				if o.has("spr"): o.spr.modulate = Color(1, 1, 1)
	dirty_nav = true

func _add_obj_solid(c: Vector2i) -> void:
	solid[idx(c)] = 1

func _add_obj(c: Vector2i, k: String, t: String, hp: int) -> void:
	var o := {"k": k, "t": t, "v": rng.randi() % 3, "hp": hp, "c": c, "cells": []}
	objs[c] = o
	if ysort != null:
		_make_node(o)

func tool_hit(tool: String, c: Vector2i, level: int) -> Dictionary:
	## 回傳 {ok, msg, sfx}
	var o := obj_at(c)
	if o.is_empty():
		return {"ok": false}
	var k: String = o.k
	match tool:
		"axe":
			if k == "tree" or k == "stump":
				o.hp -= 1 + level
				_shake(o)
				if o.hp <= 0:
					var n := rng.randi_range(4, 6) if k == "tree" else rng.randi_range(2, 3)
					_drop("wood", n, c)
					if k == "tree":
						var keep_stump := rng.randf() < 0.7
						var pos: Vector2i = o.c
						remove_obj(pos)
						if keep_stump:
							_put(pos, "stump", "stump", 3)
							_make_node(objs[pos])
					else:
						remove_obj(o.c)
					return {"ok": true, "sfx": "chop", "done": true}
				return {"ok": true, "sfx": "chop"}
			elif k == "bush":
				o.hp -= 1 + level
				_shake(o)
				if o.hp <= 0:
					remove_obj(o.c)
					_drop("wood", 1, c)
				return {"ok": true, "sfx": "chop"}
		"pickaxe":
			if k == "rock" or k == "ore":
				var need := 0
				if k == "ore":
					need = {"coal": 0, "copper_ore": 0, "iron_ore": 1, "silver_ore": 2, "gold_ore": 3, "crystal": 3}.get(o.t, 0)
				if level < need:
					GameManager.say("需要 %s 以上的鐵鎬才能挖這個。" % Data.tool_levels[need], "warn")
					return {"ok": true, "sfx": "error", "fail": true}
				o.hp -= 1 + level
				_shake(o)
				if o.hp <= 0:
					if k == "rock":
						_drop("stone", rng.randi_range(1, 3), c)
						var lucky := rng.randf()
						if lucky < 0.08: _drop("coal", 1, c)
						elif lucky < 0.12 and level >= 0: _drop("copper_ore", 1, c)
					else:
						_drop(o.t, rng.randi_range(1, 2), c)
						GameManager.emit_event("mine_ore", o.t, 1)
						GameManager.stat_add("ore_total")
					remove_obj(o.c)
					return {"ok": true, "sfx": "mine", "done": true}
				return {"ok": true, "sfx": "mine"}
		"sickle":
			if k == "weeds" or (k == "bush" and o.t != "berry") or k == "reeds":
				remove_obj(o.c)
				if rng.randf() < 0.35: _drop("feed", 1, c)
				return {"ok": true, "sfx": "swing", "done": true}
	return {"ok": false}

func _shake(o: Dictionary) -> void:
	if o.has("node") and is_instance_valid(o.node):
		var n: Node2D = o.node
		var tw := n.create_tween()
		tw.tween_property(n, "rotation", 0.06, 0.04)
		tw.tween_property(n, "rotation", -0.06, 0.08)
		tw.tween_property(n, "rotation", 0.0, 0.04)

func _drop(id: String, n: int, c: Vector2i) -> void:
	var left := InventoryManager.add(id, n)
	if left > 0:
		GameManager.say("背包滿了！" + Data.item_name(id) + " 掉在地上消失了。", "warn")
	else:
		GameManager.toast.emit("+%d %s" % [n, Data.item_name(id)])
	AudioManager.sfx("pickup")

func hand_interact(c: Vector2i) -> bool:
	var o := obj_at(c)
	if o.is_empty(): return false
	match o.k:
		"forage":
			if InventoryManager.can_add(o.t, 1):
				InventoryManager.add(o.t, 1)
				GameManager.emit_event("forage", o.t, 1)
				GameManager.stat_add("forage_total")
				GameManager.toast.emit("採到了 " + Data.item_name(o.t))
				AudioManager.sfx("pickup")
				remove_obj(o.c)
			else:
				GameManager.say("背包滿了。", "warn")
			return true
		"bush":
			if o.t == "berry" and o.get("ready", true):
				if InventoryManager.can_add("wild_berry", 2):
					InventoryManager.add("wild_berry", rng.randi_range(1, 3))
					GameManager.emit_event("forage", "wild_berry", 1)
					GameManager.stat_add("forage_total")
					o["ready"] = false
					o["wait"] = 3
					if o.has("spr"): o.spr.modulate = Color(0.8, 0.8, 0.8)
					AudioManager.sfx("pickup")
					GameManager.toast.emit("採到了野莓")
				return true
			return false
		"sparkle":
			GameManager.say("地上有東西在閃閃發光……用鋤頭挖挖看吧！", "info")
			return true
		"board":
			UI.open("quests")
			return true
		"well":
			GameManager.say("清澈的水井。用水壺對著水井可以補水。", "info")
			return true
	return false

func dig_sparkle(c: Vector2i) -> bool:
	var o := obj_at(c)
	if o.is_empty() or o.k != "sparkle": return false
	var pool := Data.treasures.duplicate()
	pool.shuffle()
	var pick: String = pool[0]
	for t in pool:
		if GameManager.collection.get(t, 0) == 0:
			pick = t
			break
	if rng.randf() < 0.4:
		pick = ["coal", "copper_ore", "iron_ore", "stone"][rng.randi() % 4]
	remove_obj(o.c)
	_drop(pick, 1, c)
	GameManager.say("挖到了 " + Data.item_name(pick) + "！", "good")
	return true

# ================== 存檔 ==================
func objs_to_array() -> Array:
	var arr := []
	for c in objs.keys():
		var o: Dictionary = objs[c]
		if not o.has("k"): continue
		arr.append([o.c.x, o.c.y, o.k, o.t, o.v, o.hp, o.get("ready", true), o.get("wait", 0)])
	return arr

func objs_from_array(arr: Array) -> void:
	objs.clear()
	for i in W * H:
		solid[i] = 0
	_gen_buildings()
	for e in arr:
		var c := Vector2i(int(e[0]), int(e[1]))
		var k: String = e[2]
		var o := {"k": k, "t": e[3], "v": int(e[4]), "hp": int(e[5]), "c": c, "cells": [], "ready": e[6], "wait": int(e[7])}
		if k == "fountain":
			o.cells = [c, c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, -1), c + Vector2i(1, -1), c + Vector2i(-1, -1)]
		elif k in ["well", "board", "lamp"]:
			o.cells = [c]
		objs[c] = o
		var blocks := ["tree", "stump", "rock", "ore", "well", "board", "fountain", "lamp", "fence"]
		if k in blocks:
			if o.cells.is_empty():
				solid[idx(c)] = 1
			else:
				for cc in o.cells:
					solid[idx(cc)] = 1
					if cc != c: objs[cc] = {"ref": c}
	dirty_nav = true
