class_name Interior
extends Node2D
## 室內場景：自己的家、商店、餐廳、NPC 的家、礦坑

const T := 32
var id := ""
var iw := 10
var ih := 7
var floor_i := 0
var wall_i := 0
var ysort: Node2D
var floor_layer: TileMapLayer
var wall_layer: TileMapLayer
var furn_root: Node2D
var counters: Array = []       # [{cells:[Vector2i], shop:String}]
var statics := {}              # Vector2i -> 阻擋
var interact_cells := {}       # Vector2i -> 字串事件
var ores := {}
var rng := RandomNumberGenerator.new()
var is_house := false
var is_cave := false
var _item_nodes: Array = []

# 各場景規格：iw 寬、ih 地板列數、floor/wall 樣式、物件
const SPECS := {
	"shop_seed": {"iw": 12, "ih": 7, "floor": 2, "wall": 1, "shop": "shop_seed", "shelf": "shelf_seed"},
	"shop_animal": {"iw": 12, "ih": 7, "floor": 4, "wall": 3, "shop": "shop_animal", "shelf": "shelf_animal"},
	"shop_furniture": {"iw": 12, "ih": 7, "floor": 1, "wall": 3, "shop": "shop_furniture", "shelf": "shelf_furn"},
	"shop_tool": {"iw": 12, "ih": 7, "floor": 5, "wall": 5, "shop": "shop_tool", "shelf": "shelf_tool"},
	"restaurant": {"iw": 12, "ih": 8, "floor": 3, "wall": 0, "shop": "restaurant", "shelf": "shelf_food"},
	"home_hua": {"iw": 10, "ih": 7, "floor": 0, "wall": 1},
	"home_hai": {"iw": 9, "ih": 7, "floor": 4, "wall": 2},
	"home_eileen": {"iw": 10, "ih": 7, "floor": 2, "wall": 4},
	"home_grandma": {"iw": 10, "ih": 7, "floor": 1, "wall": 0},
	"cave": {"iw": 16, "ih": 11, "floor": 5, "wall": 5},
}

func build(room_id: String) -> void:
	id = room_id
	rng.seed = hash(room_id) + TimeManager.total_days * 17
	var spec: Dictionary
	if id == "house":
		is_house = true
		var d := BuildingManager.dims()
		spec = {"iw": d.x, "ih": d.y, "floor": BuildingManager.floor_idx, "wall": BuildingManager.wall_idx}
	else:
		spec = SPECS.get(id, SPECS.home_hua)
	iw = spec.iw
	ih = spec.ih
	floor_i = spec.floor
	wall_i = spec.wall
	is_cave = id == "cave"
	RenderingServer.set_default_clear_color(Color(0.08, 0.06, 0.07))
	floor_layer = TileMapLayer.new()
	wall_layer = TileMapLayer.new()
	floor_layer.tile_set = TileSetBuilder.interior()
	wall_layer.tile_set = TileSetBuilder.interior()
	add_child(floor_layer)
	add_child(wall_layer)
	ysort = Node2D.new()
	ysort.y_sort_enabled = true
	add_child(ysort)
	furn_root = Node2D.new()
	furn_root.y_sort_enabled = true
	ysort.add_child(furn_root)
	_paint_room()
	_decorate(spec)
	if is_house:
		refresh_furniture()
	if is_cave:
		_cave_ores()

func _paint_room() -> void:
	floor_layer.clear()
	wall_layer.clear()
	for y in range(2, 2 + ih):
		for x in iw:
			floor_layer.set_cell(Vector2i(x, y), 0, Vector2i(floor_i, 0))
	for x in iw:
		wall_layer.set_cell(Vector2i(x, 0), 0, Vector2i(wall_i, 1))
		wall_layer.set_cell(Vector2i(x, 1), 0, Vector2i(wall_i, 2))
	# 側牆與牆頂線條（用深色矩形）
	for ch in get_children():
		if ch.name == "Frame": ch.queue_free()
	var frame := Node2D.new()
	frame.name = "Frame"
	frame.z_index = -5
	add_child(frame)
	var r := ColorRect.new()
	r.color = Color(0.2, 0.14, 0.12)
	r.position = Vector2(-16, -16)
	r.size = Vector2(iw * T + 32, (ih + 2) * T + 48)
	r.z_index = -6
	frame.add_child(r)

func refresh_room() -> void:
	if is_house:
		floor_i = BuildingManager.floor_idx
		wall_i = BuildingManager.wall_idx
	_paint_room()

func entry_cell() -> Vector2i:
	return Vector2i(iw / 2, 1 + ih - 1)

func exit_cell() -> Vector2i:
	return Vector2i(iw / 2, 1 + ih)

func is_exit(c: Vector2i) -> bool:
	return c == exit_cell()

func is_exit_zone(c: Vector2i) -> bool:
	return abs(c.x - iw / 2) <= 1 and c.y >= ih

func is_floor(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < iw and c.y >= 2 and c.y < 2 + ih

func is_wall_cell(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < iw and c.y == 1

func furniture_solid(c: Vector2i) -> bool:
	return statics.has(c)

func blocked(c: Vector2i, _for_player := true) -> bool:
	if is_exit(c): return false
	if not is_floor(c): return true
	return statics.has(c)

func bed_cell() -> Vector2i:
	for it in BuildingManager.house_items:
		if it.id.begins_with("bed"):
			return Vector2i(it.x + 1, it.y + BuildingManager.fdef(it.id).h)
	return entry_cell()

func ysort_root() -> Node2D:
	return ysort

# ---------- 物件配置 ----------
func _obj(tex_name: String, cell: Vector2i, w_cells: int, solid_rows := 1, folder := "objects") -> Node2D:
	var t := Data.tex("res://assets/%s/%s.png" % [folder, tex_name])
	var holder := Node2D.new()
	holder.position = Vector2((cell.x + w_cells / 2.0) * T, (cell.y + solid_rows) * T)
	holder.y_sort_enabled = true
	if t:
		var s := Sprite2D.new()
		s.texture = t
		s.centered = false
		s.position = Vector2(-t.get_width() / 2.0, -t.get_height())
		holder.add_child(s)
	ysort.add_child(holder)
	for yy in solid_rows:
		for xx in w_cells:
			statics[cell + Vector2i(xx, yy)] = true
	return holder

func _decorate(spec: Dictionary) -> void:
	statics.clear()
	counters.clear()
	interact_cells.clear()
	# 窗戶
	var wx := 2
	while wx < iw - 1:
		if not (iw / 2 - 1 <= wx and wx <= iw / 2 + 1) or is_house:
			var win := Sprite2D.new()
			win.texture = Data.tex("res://assets/objects/window.png")
			win.centered = false
			win.position = Vector2(wx * T, 8)
			win.z_index = -2
			add_child(win)
		wx += 4
	var mat := Sprite2D.new()
	mat.texture = Data.tex("res://assets/objects/doormat.png")
	mat.centered = false
	mat.position = Vector2((iw / 2) * T, (1 + ih) * T)
	mat.z_index = -3
	add_child(mat)
	if spec.has("shop"):
		_shop_layout(spec)
		return
	match id:
		"house": pass
		"home_hua":
			_furn("bed_single", 1, 2); _furn("wardrobe", 3, 2); _furn("bookshelf", 6, 2)
			_furn("table_dining", 5, 5); _furn("chair", 4, 5); _furn("chair", 7, 5)
			_furn("rug_red", 1, 5); _furn("vase", 8, 2, true)
		"home_hai":
			_furn("bed_single", 1, 2); _furn("table_dining", 5, 4); _furn("chair", 4, 5)
			_furn("chest", 7, 2); _furn("rug_round", 2, 5); _furn("lamp_wall", 4, 1)
		"home_eileen":
			_furn("bed_single", 1, 2); _furn("bookshelf", 4, 2); _furn("table_coffee", 6, 4)
			_furn("flowerpot", 8, 2); _furn("flowerpot", 8, 3); _furn("flowerpot", 1, 5); _furn("flowerpot", 2, 5)
			_furn("rug_round", 5, 5)
		"home_grandma":
			_furn("sofa", 1, 2); _furn("bookshelf", 5, 2); _furn("tv", 7, 2)
			_furn("table_dining", 4, 5); _furn("chair", 3, 5); _furn("chair", 6, 5)
			_furn("rug_red", 1, 5); _furn("painting", 4, 1, true)
		"cave":
			_obj("torch", Vector2i(2, 1), 1, 0)
			_obj("torch", Vector2i(iw - 3, 1), 1, 0)
			var ch := _furn("chest", iw - 3, 3)
			interact_cells[Vector2i(iw - 3, 3)] = "cave_chest"

func _furn(fid: String, x: int, y: int, _wall := false) -> Node2D:
	var d := BuildingManager.fdef(fid)
	var n := BuildingManager.make_sprite(fid, x, y, false)
	if d.mode == "wall":
		n.position.y = (y + 1) * T
	ysort.add_child(n)
	if d.mode == "floor":
		for yy in d.h:
			for xx in d.w:
				statics[Vector2i(x + xx, y + yy)] = true
		if fid == "chest": interact_cells[Vector2i(x, y)] = "msg:箱子裡裝滿了舊東西。"
	return n

func _shop_layout(spec: Dictionary) -> void:
	var cx := iw / 2 - 1
	var cn := _obj("counter", Vector2i(cx, 4), 3, 1)
	var cells := [Vector2i(cx, 4), Vector2i(cx + 1, 4), Vector2i(cx + 2, 4)]
	counters.append({"cells": cells, "shop": spec.shop})
	for c in cells: interact_cells[c] = "shop:" + spec.shop
	# 貨架靠牆
	var sx := 1
	while sx < iw - 2:
		if sx < cx - 1 or sx > cx + 3:
			_obj(spec.shelf, Vector2i(sx, 2), 2, 1)
		sx += 2
	_furn("flowerpot", 0, 6) if id == "shop_seed" else null
	_furn("rug_red", cx, 6) if iw >= 12 else null

# ---------- 玩家家具 ----------
func refresh_furniture() -> void:
	for n in _item_nodes:
		if is_instance_valid(n): n.queue_free()
	_item_nodes.clear()
	# 只保留物件自帶的靜態阻擋（無）
	statics.clear()
	interact_cells.clear()
	for it in BuildingManager.house_items:
		var d := BuildingManager.fdef(it.id)
		if d.is_empty(): continue
		var n := BuildingManager.make_sprite(it.id, it.x, it.y, it.flip)
		if d.mode == "wall":
			n.position.y = (it.y + 1) * T
		ysort.add_child(n)
		_item_nodes.append(n)
		if d.mode == "floor":
			for yy in d.h:
				for xx in d.w:
					var cc := Vector2i(it.x + xx, it.y + yy)
					statics[cc] = true
					_set_furn_action(cc, it.id)

func _set_furn_action(c: Vector2i, fid: String) -> void:
	if fid.begins_with("bed"): interact_cells[c] = "bed"
	elif fid == "kitchen": interact_cells[c] = "cook"
	elif fid == "fridge": interact_cells[c] = "cook"
	elif fid == "tv": interact_cells[c] = "msg:電視正在播放農業新聞：今天是%s。" % WeatherManager.name_of(WeatherManager.today)
	elif fid == "bookshelf": interact_cells[c] = "book"
	elif fid == "wardrobe": interact_cells[c] = "msg:衣櫃裡掛著幾件工作服。"
	elif fid == "chest": interact_cells[c] = "msg:箱子裡裝著一些舊東西。"
	elif fid == "sofa": interact_cells[c] = "sit"
	elif fid.begins_with("table"): interact_cells[c] = "msg:一張結實的桌子。"
	elif fid == "vase": interact_cells[c] = "msg:花瓶裡插著新鮮的花。"

# ---------- 互動 ----------
func interact(player: Player, c: Vector2i) -> void:
	var pc := player.cell()
	# 編輯 / 放置模式
	if BuildingManager.placing != "" or BuildingManager.edit_mode:
		return
	if NPCManager.try_talk(c) or NPCManager.try_talk(player.facing_cell()):
		return
	for cell in [c, player.facing_cell(), pc]:
		if interact_cells.has(cell):
			_do_action(interact_cells[cell], player)
			return
	for k in interact_cells.keys():
		if (k - pc).length() <= 1.5 and interact_cells[k] != "":
			_do_action(interact_cells[k], player)
			return

func _do_action(a: String, player: Player) -> void:
	if a.begins_with("shop:"):
		UI.open_shop(a.substr(5))
	elif a.begins_with("msg:"):
		GameManager.say(a.substr(4), "info")
	elif a == "bed":
		UI.confirm("要上床睡覺，結束這一天嗎？", func(): GameManager.main.sleep(false))
	elif a == "cook":
		UI.open("cook")
	elif a == "book":
		UI.open("book")
	elif a == "sit":
		GameManager.say("在沙發上坐了一會兒，體力恢復一些。", "good")
		GameManager.add_energy(6)
	elif a == "cave_chest":
		if not GameManager.flags.get("key_found", false):
			GameManager.flags["key_found"] = true
			InventoryManager.add("rusty_key", 1)
			GameManager.say("在箱子深處找到了一把生鏽的老鑰匙！", "good")
			AudioManager.sfx("fanfare")
		else:
			GameManager.say("箱子裡已經空了。", "info")

# ---------- 礦坑 ----------
func _cave_ores() -> void:
	ores.clear()
	var kinds := ["coal", "coal", "copper_ore", "copper_ore", "iron_ore", "silver_ore", "gold_ore", "crystal"]
	var cnt := 0
	var tries := 0
	while cnt < 16 and tries < 200:
		tries += 1
		var c := Vector2i(rng.randi_range(1, iw - 2), rng.randi_range(3, ih))
		if statics.has(c) or ores.has(c) or c == entry_cell() or is_exit_zone(c): continue
		var k: String = kinds[rng.randi() % kinds.size()]
		var holder := _obj("ore_%s_%d" % [k, rng.randi() % 2], c, 1, 1)
		ores[c] = {"t": k, "hp": 4, "node": holder}
		cnt += 1

func tool_hit(tool: String, c: Vector2i, level: int) -> Dictionary:
	if not ores.has(c): return {"ok": false}
	var o: Dictionary = ores[c]
	var need: int = {"coal": 0, "copper_ore": 0, "iron_ore": 1, "silver_ore": 2, "gold_ore": 3, "crystal": 3}.get(o.t, 0)
	if level < need:
		GameManager.say("需要 %s 以上的鐵鎬才能挖這個。" % Data.tool_levels[need], "warn")
		return {"ok": false}
	o.hp -= 1 + level
	if o.hp <= 0:
		var n := rng.randi_range(1, 2)
		InventoryManager.add(o.t, n)
		GameManager.toast.emit("+%d %s" % [n, Data.item_name(o.t)])
		GameManager.emit_event("mine_ore", o.t, 1)
		GameManager.stat_add("ore_total")
		o.node.queue_free()
		statics.erase(c)
		ores.erase(c)
	return {"ok": true, "sfx": "mine"}
