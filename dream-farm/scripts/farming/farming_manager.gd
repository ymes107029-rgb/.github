extends Node
## 農耕：耕地、播種、澆水、生長、收成、季節枯萎

signal crop_changed(cell)

var world: World
var crops := {}          # Vector2i -> {id, age, wet, dead, tree}
var nodes := {}          # Vector2i -> Node2D

func reset_new() -> void:
	crops.clear()
	nodes.clear()

func bind(w: World) -> void:
	world = w
	nodes.clear()
	for c in crops.keys():
		_make_node(c)

func crop_def(id: String) -> Dictionary:
	return Data.crops.get(id, {})

func stage_of(cr: Dictionary) -> int:
	if cr.dead: return 5
	var d: int = crop_def(cr.id).days
	if cr.age >= d: return 4
	return clampi(int(float(cr.age) / float(d) * 4.0), 0, 3)

func is_ripe(c: Vector2i) -> bool:
	return crops.has(c) and not crops[c].dead and stage_of(crops[c]) == 4

# ---------- 行動 ----------
func till(c: Vector2i) -> bool:
	if not world.can_till(c): return false
	world.soil[c] = 1 if WeatherManager.is_wet() else 0
	world.refresh_soil_cell(c)
	GameManager.emit_event("till", "*", 1)
	GameManager.stat_add("till_total")
	return true

func can_plant(c: Vector2i, seed_id: String) -> String:
	## 回傳空字串表示可以；否則為原因
	var it := Data.item(seed_id)
	if it.is_empty() or not it.has("crop"): return "這不是種子。"
	if not world.soil.has(c): return "要先用鋤頭翻土。"
	if crops.has(c): return "這裡已經有作物了。"
	var cd := crop_def(it.crop)
	if not (TimeManager.season in cd.seasons):
		return "%s不適合在%s季種植。" % [cd.name, Data.season_names[TimeManager.season]]
	return ""

func plant(c: Vector2i, seed_id: String) -> bool:
	if can_plant(c, seed_id) != "": return false
	var cid: String = Data.item(seed_id).crop
	crops[c] = {"id": cid, "age": 0, "wet": world.soil.get(c, 0) == 1, "dead": false, "tree": crop_def(cid).tree}
	if crops[c].tree:
		world.extra_solid[c] = true
	_make_node(c)
	GameManager.emit_event("plant", cid, 1)
	GameManager.stat_add("plant_total")
	return true

func water(c: Vector2i) -> bool:
	if not world.soil.has(c): return false
	if world.soil[c] == 1 and not crops.has(c):
		return false
	world.soil[c] = 1
	world.refresh_soil_cell(c)
	if crops.has(c):
		crops[c].wet = true
	GameManager.emit_event("water", "*", 1)
	GameManager.stat_add("water_total")
	return true

func harvest(c: Vector2i) -> bool:
	if not crops.has(c): return false
	var cr: Dictionary = crops[c]
	if cr.dead:
		# 清除枯萎作物
		_remove(c)
		return true
	if stage_of(cr) != 4: return false
	var cd := crop_def(cr.id)
	var amount := 1
	if cd.tree: amount = 2 + (randi() % 2)
	if not InventoryManager.can_add(cr.id, amount):
		GameManager.say("背包滿了，收不下了。", "warn")
		return false
	InventoryManager.add(cr.id, amount)
	GameManager.emit_event("harvest", cr.id, amount)
	GameManager.emit_event("harvest_cat", cd.cat, amount)
	GameManager.stat_add("harvest_total", amount)
	GameManager.toast.emit("收成 +%d %s" % [amount, cd.name])
	if cd.regrow > 0:
		cr.age = cd.days - cd.regrow
		_refresh_node(c)
	else:
		_remove(c)
	return true

func _remove(c: Vector2i) -> void:
	crops.erase(c)
	world.extra_solid.erase(c)
	if nodes.has(c):
		nodes[c].queue_free()
		nodes.erase(c)
	world.dirty_nav = true

# ---------- 視覺 ----------
func _make_node(c: Vector2i) -> void:
	var cr: Dictionary = crops[c]
	var holder := Node2D.new()
	holder.position = Vector2(c.x * 32 + 16, c.y * 32 + 30)
	var s := Sprite2D.new()
	s.name = "S"
	s.centered = false
	holder.add_child(s)
	world.ysort.add_child(holder)
	nodes[c] = holder
	if cr.tree: world.extra_solid[c] = true
	_refresh_node(c)

func _refresh_node(c: Vector2i) -> void:
	if not nodes.has(c): return
	var cr: Dictionary = crops[c]
	var cd := crop_def(cr.id)
	var fw := 64 if cd.tree else 32
	var fh := 96 if cd.tree else 48
	var at := AtlasTexture.new()
	at.atlas = Data.tex("res://assets/crops/%s.png" % cr.id)
	var st := stage_of(cr)
	at.region = Rect2(st * fw, 0, fw, fh)
	var s: Sprite2D = nodes[c].get_node("S")
	s.texture = at
	s.position = Vector2(-fw / 2.0, -(fh - 2) if not cd.tree else -(fh - 8))
	if st == 4 and not cr.dead:
		s.modulate = Color(1.0, 1.0, 1.0)
	crop_changed.emit(c)

# ---------- 每日 ----------
func advance_day(new_season: bool) -> void:
	var rain := WeatherManager.is_wet()
	for c in crops.keys():
		var cr: Dictionary = crops[c]
		var cd := crop_def(cr.id)
		if cr.dead: continue
		var in_season: bool = TimeManager.season in cd.seasons
		if not in_season:
			if cd.tree:
				pass  # 果樹跨季存活，只是不再長
			else:
				cr.dead = true
				continue
		var watered: bool = cr.wet or rain or world.soil.get(c, 0) == 1 and rain
		if watered and in_season:
			cr.age += 1
		cr.wet = false
	# 土壤：下雨全濕，否則變乾
	for c in world.soil.keys():
		world.soil[c] = 1 if rain else 0
		if rain and crops.has(c): crops[c].wet = true
	world.refresh_soil()
	for c in crops.keys():
		_refresh_node(c)

func to_array() -> Array:
	var arr := []
	for c in crops.keys():
		var cr: Dictionary = crops[c]
		arr.append([c.x, c.y, cr.id, cr.age, cr.dead])
	return arr

func soil_to_array() -> Array:
	var arr := []
	for c in world.soil.keys():
		arr.append([c.x, c.y, world.soil[c]])
	return arr

func from_arrays(carr: Array, sarr: Array) -> void:
	crops.clear()
	for e in sarr:
		world.soil[Vector2i(int(e[0]), int(e[1]))] = int(e[2])
	for e in carr:
		var c := Vector2i(int(e[0]), int(e[1]))
		var cd := crop_def(e[2])
		crops[c] = {"id": e[2], "age": int(e[3]), "wet": false, "dead": e[4], "tree": cd.tree}
