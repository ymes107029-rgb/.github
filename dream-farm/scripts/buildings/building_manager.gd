extends Node
## 建造 / 裝飾：室內家具、室外裝飾、壁紙地板、房屋升級

signal changed
signal mode_changed(placing)

var house_items: Array = []     # {id, x, y, flip}
var out_items: Array = []
var wall_idx := 0
var floor_idx := 0
var placing := ""               # 目前擺放的家具 id（如 bed_single）
var place_flip := false
var edit_mode := false
var ghost: Node2D
var world: World
var _out_nodes := {}
var _main: Node

func reset_new() -> void:
	house_items = [
		{"id": "bed_single", "x": 1, "y": 3, "flip": false},
		{"id": "table_coffee", "x": 5, "y": 5, "flip": false},
		{"id": "chair", "x": 4, "y": 5, "flip": false},
	]
	out_items = []
	wall_idx = 0
	floor_idx = 0
	cancel_place()
	edit_mode = false

func bind(w: World) -> void:
	world = w
	_out_nodes.clear()
	for it in out_items:
		_spawn_out(it)

func dims() -> Vector2i:
	var t = Data.house_tiers[GameManager.house_tier]
	return Vector2i(t.iw + GameManager.house_extra * 2, t.ih + GameManager.house_extra)

func fdef(id: String) -> Dictionary:
	return Data.furn.get(id, {})

# ---------- 精靈 ----------
func make_sprite(id: String, x: int, y: int, flip: bool) -> Node2D:
	var d := fdef(id)
	var t := Data.tex("res://assets/furniture/%s.png" % id)
	var holder := Node2D.new()
	holder.position = Vector2((x + d.w / 2.0) * 32, (y + d.h) * 32)
	holder.y_sort_enabled = true
	if t:
		var s := Sprite2D.new()
		s.texture = t
		s.centered = false
		s.position = Vector2(-t.get_width() / 2.0, -t.get_height())
		if d.mode == "wall":
			s.position = Vector2(-16, -32)
		if d.mode == "rug":
			holder.z_index = -1
			holder.y_sort_enabled = false
		s.flip_h = flip
		holder.add_child(s)
	return holder

# ---------- 擺放流程 ----------
func begin_place(item_id: String) -> void:
	var it := Data.item(item_id)
	if not it.has("furn"):
		return
	placing = it.furn
	place_flip = false
	edit_mode = false
	_make_ghost()
	GameManager.say("擺放模式：左鍵/空白鍵放下，R 翻轉，Esc 取消。", "info")
	mode_changed.emit(true)

func cancel_place() -> void:
	placing = ""
	if ghost and is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null
	mode_changed.emit(false)

func toggle_edit() -> void:
	edit_mode = not edit_mode
	if edit_mode:
		GameManager.say("編輯模式：左鍵撿起家具並重新擺放，X 收回背包，再按 B 離開。", "info")
	cancel_place() if placing != "" else null
	mode_changed.emit(edit_mode)

func _make_ghost() -> void:
	if ghost and is_instance_valid(ghost): ghost.queue_free()
	ghost = make_sprite(placing, 0, 0, place_flip)
	ghost.modulate = Color(1, 1, 1, 0.7)
	ghost.z_index = 60
	ghost.y_sort_enabled = false

func rotate_place() -> void:
	if placing == "": return
	place_flip = not place_flip
	_make_ghost()
	AudioManager.sfx("click")

func current_map():
	return _main_ref().interior if _main_ref().in_interior else _main_ref().world

func _main_ref():
	if _main == null:
		_main = GameManager.main
	return _main

func update_ghost(cell: Vector2i) -> void:
	if ghost == null or placing == "": return
	var m = current_map()
	var d := fdef(placing)
	if ghost.get_parent() != m:
		if ghost.get_parent(): ghost.get_parent().remove_child(ghost)
		m.add_child(ghost)
	ghost.position = Vector2((cell.x + d.w / 2.0) * 32, (cell.y + d.h) * 32)
	var ok := can_place(placing, cell)
	ghost.modulate = Color(0.7, 1, 0.7, 0.75) if ok else Color(1, 0.45, 0.45, 0.75)

func can_place(id: String, c: Vector2i) -> bool:
	var d := fdef(id)
	var m = current_map()
	if m == null: return false
	var indoor = _main_ref().in_interior
	if d.indoor != indoor:
		return false
	var pc: Vector2i = _main_ref().player.cell()
	for yy in d.h:
		for xx in d.w:
			var cc := c + Vector2i(xx, yy)
			if d.mode != "rug" and cc == pc: return false
	if indoor:
		var it = m
		if d.mode == "wall":
			return it.is_wall_cell(c) and not _wall_taken(c)
		for yy in d.h:
			for xx in d.w:
				var cc := c + Vector2i(xx, yy)
				if not it.is_floor(cc): return false
				if d.mode == "floor" and (it.furniture_solid(cc) or it.is_exit_zone(cc)): return false
		return true
	else:
		for yy in d.h:
			for xx in d.w:
				var cc := c + Vector2i(xx, yy)
				if not world.inb(cc) or GameManager.region_at(cc) not in ["farm", "village", "pasture"]: return false
				if world.is_water(cc) or world.objs.has(cc): return false
				if d.mode == "tile":
					if world.solid[world.idx(cc)] == 1 or world.extra_solid.has(cc) or _out_at(cc) >= 0: return false
				else:
					if world.blocked(cc, false) or _out_at(cc) >= 0 or FarmingManager.crops.has(cc) or world.soil.has(cc): return false
					if world.doors.has(cc): return false
		return true

func _wall_taken(c: Vector2i) -> bool:
	for it in house_items:
		if fdef(it.id).mode == "wall" and it.x == c.x and it.y == c.y: return true
	return false

func _out_at(c: Vector2i) -> int:
	for i in out_items.size():
		var it = out_items[i]
		var d := fdef(it.id)
		if c.x >= it.x and c.x < it.x + d.w and c.y >= it.y and c.y < it.y + d.h:
			return i
	return -1

func confirm_place(cell: Vector2i) -> bool:
	if placing == "": return false
	if not can_place(placing, cell):
		GameManager.say("這裡放不下。", "warn")
		AudioManager.sfx("error")
		return false
	var item_id := "f_" + placing
	var d := fdef(placing)
	var rec := {"id": placing, "x": cell.x, "y": cell.y, "flip": place_flip}
	if not InventoryManager.has(item_id, 1):
		cancel_place()
		return false
	InventoryManager.remove(item_id, 1)
	if d.indoor:
		house_items.append(rec)
		current_map().refresh_furniture()
		GameManager.emit_event("place_indoor", placing, 1)
	else:
		out_items.append(rec)
		_spawn_out(rec)
		GameManager.emit_event("place_outdoor", placing, 1)
	GameManager.stat_add("place_total")
	AudioManager.sfx("build")
	changed.emit()
	if not InventoryManager.has(item_id, 1):
		cancel_place()
	return true

func _spawn_out(rec: Dictionary) -> void:
	var d := fdef(rec.id)
	var node: Node2D
	if rec.id == "fence_wood":
		node = Node2D.new()
		node.position = Vector2(rec.x * 32 + 16, (rec.y + 1) * 32)
		var s := Sprite2D.new()
		s.name = "S"
		s.centered = false
		node.add_child(s)
		world.ysort.add_child(node)
		_out_nodes[Vector2i(rec.x, rec.y)] = node
		_refresh_fences()
	else:
		node = make_sprite(rec.id, rec.x, rec.y, rec.flip)
		if d.mode == "tile":
			node.z_index = -1
			node.y_sort_enabled = false
		world.ysort.add_child(node)
		_out_nodes[Vector2i(rec.x, rec.y)] = node
		if rec.id == "fountain":
			pass
	if d.mode != "tile":
		for yy in d.h:
			for xx in d.w:
				world.extra_solid[Vector2i(rec.x + xx, rec.y + yy)] = true
	world.dirty_nav = true

func _refresh_fences() -> void:
	var fences := {}
	for it in out_items:
		if it.id == "fence_wood": fences[Vector2i(it.x, it.y)] = true
	for c in fences:
		var m := 0
		if fences.has(c + Vector2i(1, 0)): m |= 1
		if fences.has(c + Vector2i(-1, 0)): m |= 2
		if fences.has(c + Vector2i(0, 1)): m |= 4
		if fences.has(c + Vector2i(0, -1)): m |= 8
		if _out_nodes.has(c):
			var s: Sprite2D = _out_nodes[c].get_node("S")
			s.texture = Data.tex("res://assets/furniture/fence_%d.png" % m)
			s.position = Vector2(-16, -(s.texture.get_height() - 2))

## 取回家具（室內 / 室外）
func pickup_at(cell: Vector2i) -> bool:
	var indoor: bool = _main_ref().in_interior
	var arr: Array = house_items if indoor else out_items
	for i in range(arr.size() - 1, -1, -1):
		var it = arr[i]
		var d := fdef(it.id)
		if cell.x >= it.x and cell.x < it.x + d.w and cell.y >= it.y and cell.y < it.y + d.h:
			if not InventoryManager.can_add("f_" + it.id, 1):
				GameManager.say("背包滿了，放不下這件家具。", "warn")
				return false
			InventoryManager.add("f_" + it.id, 1)
			arr.remove_at(i)
			if indoor:
				current_map().refresh_furniture()
			else:
				_despawn_out(it)
			AudioManager.sfx("pickup")
			changed.emit()
			return true
	return false

func item_at(cell: Vector2i) -> Dictionary:
	var indoor: bool = _main_ref().in_interior
	var arr: Array = house_items if indoor else out_items
	for i in range(arr.size() - 1, -1, -1):
		var it = arr[i]
		var d := fdef(it.id)
		if cell.x >= it.x and cell.x < it.x + d.w and cell.y >= it.y and cell.y < it.y + d.h:
			return it
	return {}

func _despawn_out(rec: Dictionary) -> void:
	var c := Vector2i(rec.x, rec.y)
	if _out_nodes.has(c):
		_out_nodes[c].queue_free()
		_out_nodes.erase(c)
	var d := fdef(rec.id)
	for yy in d.h:
		for xx in d.w:
			world.extra_solid.erase(Vector2i(rec.x + xx, rec.y + yy))
	if rec.id == "fence_wood": _refresh_fences()
	world.dirty_nav = true

func interact_outdoor(c: Vector2i) -> bool:
	var it := item_at(c)
	if it.is_empty(): return false
	match it.id:
		"mailbox":
			GameManager.say("信箱裡空空的。有朋友寄信時會放在這裡。", "info")
		"bench":
			GameManager.say("坐著休息一下……體力恢復了一點。", "good")
			GameManager.add_energy(8)
		"swing":
			GameManager.say("盪鞦韆好開心！", "good")
		"birdhouse":
			GameManager.say("小鳥在屋子裡探頭探腦。", "info")
		_:
			return false
	return true

func leave_interior(_i) -> void:
	cancel_place()
	edit_mode = false
	mode_changed.emit(false)

# ---------- 壁紙 / 地板 / 房屋升級 ----------
func apply_wallpaper(i: int) -> void:
	wall_idx = i
	if _main_ref().in_interior: current_map().refresh_room()
	changed.emit()

func apply_floor(i: int) -> void:
	floor_idx = i
	if _main_ref().in_interior: current_map().refresh_room()
	changed.emit()

func upgrade_house() -> String:
	var nt := GameManager.house_tier + 1
	if nt >= Data.house_tiers.size(): return "房屋已經是最高等級了。"
	var t = Data.house_tiers[nt]
	if not GameManager.spend(t.price): return "金錢不足。"
	GameManager.house_tier = nt
	GameManager.house_extra = 0
	GameManager.stat_add("house_build")
	if world: world.refresh_house_sprite()
	_reclamp_items()
	AudioManager.sfx("build")
	return ""

func expand_house() -> String:
	if GameManager.house_extra >= 2: return "室內空間已經擴建到最大。"
	var price: int = Data.house_expand[GameManager.house_extra]
	if not GameManager.spend(price): return "金錢不足。"
	GameManager.house_extra += 1
	AudioManager.sfx("build")
	return ""

func _reclamp_items() -> void:
	pass

func expand_farm() -> String:
	var nl := GameManager.farm_level + 1
	if nl >= Data.farm_levels.size(): return "農地已是最大。"
	var price: int = Data.farm_levels[nl][4]
	if not GameManager.spend(price): return "金錢不足。"
	GameManager.farm_level = nl
	if world: world.refresh_farm_border()
	GameManager.emit_event("expand_farm", "*", 1)
	AudioManager.sfx("build")
	return ""

func daily() -> void:
	pass

func to_dict() -> Dictionary:
	return {"hi": house_items, "oi": out_items, "w": wall_idx, "f": floor_idx}

func from_dict(d: Dictionary) -> void:
	house_items = []
	for e in d.get("hi", []):
		house_items.append({"id": e.id, "x": int(e.x), "y": int(e.y), "flip": e.flip})
	out_items = []
	for e in d.get("oi", []):
		out_items.append({"id": e.id, "x": int(e.x), "y": int(e.y), "flip": e.flip})
	wall_idx = int(d.get("w", 0))
	floor_idx = int(d.get("f", 0))
