extends Node
## 動物：購買、飼養、產出、好感度、寵物

signal changed

const ZONE_NAMES := {"coop": "雞舍", "barn": "牛棚", "sheep": "羊圈", "pond": "鴨池", "rabbit": "兔舍"}
const NAMES := ["小白", "小黑", "麻糬", "布丁", "可可", "豆豆", "糖糖", "毛毛", "球球", "奶茶", "年糕", "阿福", "旺來", "咪咪", "花花", "小米", "饅頭", "湯圓"]

var farm_animals: Array = []     # 資料 dict
var pets: Array = []
var actors := {}                 # uid -> AnimalActor
var troughs := {}                # zone -> {feed, water}
var world: World
var next_uid := 1
var trough_nodes := {}
var zone_rects := {}

func reset_new() -> void:
	farm_animals.clear()
	pets.clear()
	actors.clear()
	troughs = {}
	for z in ["coop", "barn", "sheep", "pond", "rabbit"]:
		troughs[z] = {"feed": 0, "water": 0}
	next_uid = 1

func _zone_of(sp: String) -> String:
	if sp == "rabbit": return "rabbit"
	return Data.animals[sp].zone

func zone_rect(z: String) -> Rect2i:
	var r: Array = Data.world.zones[z] if z != "rabbit" else [110, 50, 116, 56]
	# 內縮一格（圍欄在邊界）
	return Rect2i(r[0] + 1, r[1] + 1, r[2] - r[0] - 1, r[3] - r[1] - 1)

func stall(z: String) -> Dictionary:
	if z == "rabbit":
		return {"feed": [111, 52], "water": [114, 52]}
	return Data.world.stalls[z]

func bind(w: World) -> void:
	world = w
	for a in actors.values():
		if is_instance_valid(a): a.queue_free()
	actors.clear()
	for n in trough_nodes.values():
		if is_instance_valid(n): n.queue_free()
	trough_nodes.clear()
	if not troughs.has("rabbit"):
		troughs["rabbit"] = {"feed": 0, "water": 0}
	for z in troughs.keys():
		_make_trough_nodes(z)
	for a in farm_animals:
		_spawn(a)
	for p in pets:
		_spawn(p, true)

func _make_trough_nodes(z: String) -> void:
	var st := stall(z)
	for kind in ["feed", "water"]:
		var c := Vector2i(st[kind][0], st[kind][1])
		var holder := Node2D.new()
		holder.position = Vector2(c.x * 32 + 16, c.y * 32 + 30)
		holder.y_sort_enabled = true
		var s := Sprite2D.new()
		s.texture = Data.tex("res://assets/objects/trough_%s.png" % kind)
		s.centered = false
		s.position = Vector2(-16, -s.texture.get_height() + 2)
		holder.add_child(s)
		world.ysort.add_child(holder)
		trough_nodes[z + kind] = holder
		world.extra_solid[c] = true
	_refresh_trough(z)

func _refresh_trough(z: String) -> void:
	for kind in ["feed", "water"]:
		var n: Node2D = trough_nodes.get(z + kind)
		if n and is_instance_valid(n):
			var full: bool = troughs[z][kind] > 0
			n.get_child(0).modulate = Color(1, 1, 1) if full else Color(0.78, 0.78, 0.78)

func _spawn(d: Dictionary, pet := false) -> void:
	var a := AnimalActor.new()
	var z := Rect2i()
	if not pet:
		z = zone_rect(_zone_of(d.sp))
	else:
		z = Rect2i(55, 38, 14, 10)
	a.setup(d, world, z, pet)
	world.ysort.add_child(a)
	actors[d.uid] = a
	if pet:
		a.follow = GameManager.main.player if GameManager.main.player else null

# ---------- 房舍容量 ----------
func housing_cap(home: String) -> int:
	var lv: int = GameManager.animal_housing.get(home, 0)
	return int(Data.animal_cap[home][lv])

func count_home(home: String) -> int:
	var n := 0
	for a in farm_animals:
		if Data.animals[a.sp].home == home: n += 1
	return n

func housing_room(home: String) -> int:
	return housing_cap(home) - count_home(home)

func count_species(sp: String) -> int:
	var n := 0
	for a in farm_animals:
		if a.sp == sp: n += 1
	return n

func species_icon(sp: String) -> Texture2D:
	var t := Data.tex("res://assets/animals/%s_%s.png" % [sp, _variants(sp)[0]])
	if t == null: return null
	var at := AtlasTexture.new()
	at.atlas = t
	at.region = Rect2(0, 0, 64, 48)
	return at

func _variants(sp: String) -> Array:
	if Data.animals.has(sp): return Data.animals[sp].variants
	return Data.pets[sp].variants

# ---------- 購買 ----------
func buy_animal(sp: String) -> Dictionary:
	var z := _zone_of(sp)
	var r := zone_rect(z)
	var vs := _variants(sp)
	var d := {"uid": next_uid, "sp": sp, "var": vs[randi() % vs.size()], "name": NAMES[randi() % NAMES.size()],
		"aff": 0, "fed": false, "wet": false, "petted": false, "prod": false, "since": 0,
		"x": (r.position.x + r.size.x / 2.0) * 32.0 + randf_range(-30, 30), "y": (r.position.y + r.size.y / 2.0) * 32.0 + randf_range(-20, 20)}
	next_uid += 1
	farm_animals.append(d)
	if world: _spawn(d)
	GameManager.emit_event("buy_animal", sp, 1)
	GameManager.stat_add("animals_bought")
	GameManager.toast.emit("買了一隻%s！" % Data.animals[sp].name)
	AudioManager.sfx(Data.animals[sp].sound)
	QuestManager.refresh_stats()
	changed.emit()
	UI.prompt_name(d)
	return d

func adopt_pet(sp: String) -> Dictionary:
	var vs := _variants(sp)
	var p := Vector2(70, 44) * 32
	var pl = GameManager.main.player
	if pl: p = pl.position + Vector2(-24, 6)
	var d := {"uid": next_uid, "sp": sp, "var": vs[randi() % vs.size()], "name": NAMES[randi() % NAMES.size()],
		"aff": 0, "petted": false, "x": p.x, "y": p.y, "pet": true}
	next_uid += 1
	pets.append(d)
	if world: _spawn(d, true)
	GameManager.emit_event("adopt_pet", sp, 1)
	QuestManager.refresh_stats()
	AudioManager.sfx("fanfare")
	changed.emit()
	UI.prompt_name(d)
	return d

func rename(d: Dictionary, n: String) -> void:
	d.name = n.strip_edges() if n.strip_edges() != "" else d.name
	changed.emit()

func release(d: Dictionary) -> void:
	if actors.has(d.uid):
		actors[d.uid].queue_free()
		actors.erase(d.uid)
	farm_animals.erase(d)
	pets.erase(d)
	changed.emit()

func hearts(d: Dictionary) -> int:
	return clampi(int(d.aff) / 50, 0, 5)

# ---------- 互動 ----------
func _nearest(pos: Vector2, rng := 40.0) -> Dictionary:
	var best := {}
	var bd := rng
	for d in farm_animals + pets:
		var a = actors.get(d.uid)
		if a == null or not a.visible: continue
		var dist = a.position.distance_to(pos + Vector2(0, 0))
		if dist < bd:
			bd = dist
			best = d
	return best

func try_interact(player_pos: Vector2, c: Vector2i, feed_item := false) -> bool:
	# 食槽 / 水槽
	for z in troughs.keys():
		var st := stall(z)
		for kind in ["feed", "water"]:
			if Vector2i(st[kind][0], st[kind][1]) == c:
				return _use_trough(z, kind)
	var cpos := Vector2(c.x * 32 + 16, c.y * 32 + 16)
	var d := _nearest(cpos, 34.0)
	if d.is_empty():
		d = _nearest(player_pos + Vector2(0, -8), 30.0)
	if d.is_empty(): return false
	var a: AnimalActor = actors[d.uid]
	if d.get("pet", false):
		if d.petted:
			a.show_bubble("♥")
			GameManager.say("%s 很喜歡你！" % d.name, "info")
		else:
			d.petted = true
			d.aff = int(d.aff) + 10
			a.show_bubble("♥")
			AudioManager.sfx("pet")
			AudioManager.sfx(d.sp)
			GameManager.stat_add("pet_total")
		return true
	# 農場動物
	if feed_item:
		if InventoryManager.has("feed", 1) and not d.fed:
			InventoryManager.remove("feed", 1)
			d.fed = true
			d.aff = int(d.aff) + 5
			a.state = "eat"; a.timer = 2.0
			a.show_bubble("♥")
			AudioManager.sfx("eat")
			GameManager.emit_event("feed_animal", d.sp, 1)
			GameManager.stat_add("feed_total")
			return true
		else:
			GameManager.say("%s 已經吃飽了。" % d.name, "info")
			return true
	if d.prod and Data.animals[d.sp].product != "wool":
		_collect(d)
		return true
	if not d.petted:
		d.petted = true
		d.aff = int(d.aff) + 8
		a.show_bubble("♥")
		AudioManager.sfx("pet")
		AudioManager.sfx(Data.animals[d.sp].sound)
		GameManager.emit_event("pet_animal", d.sp, 1)
		GameManager.stat_add("pet_total")
		GameManager.say("摸了摸 %s（好感 %d 顆心）" % [d.name, hearts(d)], "info")
	else:
		GameManager.say("%s 看起來很開心。好感：%d 顆心。%s" % [d.name, hearts(d), "（有產物可收集）" if d.prod else ""], "info")
		AudioManager.sfx(Data.animals[d.sp].sound)
	return true

func shear_at(player_pos: Vector2, c: Vector2i) -> bool:
	var d := _nearest(Vector2(c.x * 32 + 16, c.y * 32 + 16), 36.0)
	if d.is_empty() or d.get("pet", false): return false
	if Data.animals[d.sp].product != "wool": return false
	if d.prod:
		_collect(d)
		return true
	GameManager.say("%s 的毛還沒長好。" % d.name, "info")
	return true

func _collect(d: Dictionary) -> void:
	var prod: String = Data.animals[d.sp].product
	var n := 1
	if hearts(d) >= 3 and randf() < 0.25: n = 2
	if not InventoryManager.can_add(prod, n):
		GameManager.say("背包滿了。", "warn")
		return
	InventoryManager.add(prod, n)
	d.prod = false
	d.since = 0
	d.aff = int(d.aff) + 3
	AudioManager.sfx("pickup")
	GameManager.toast.emit("收集到 %d %s" % [n, Data.item_name(prod)])
	GameManager.stat_add("product_total", n)
	var a = actors.get(d.uid)
	if a: a.show_bubble("+%d" % n)

func _use_trough(z: String, kind: String) -> bool:
	var t: Dictionary = troughs[z]
	var cap := 6
	if kind == "feed":
		var have := InventoryManager.count("feed")
		if have <= 0:
			GameManager.say("需要飼料！到老王的商店買，或砍草取得。", "warn")
			return true
		var put: int = mini(cap - t.feed, have)
		if put <= 0:
			GameManager.say("%s的食槽已經滿了。" % ZONE_NAMES[z], "info")
			return true
		InventoryManager.remove("feed", put)
		t.feed += put
		AudioManager.sfx("pickup")
		GameManager.toast.emit("%s食槽 +%d 飼料" % [ZONE_NAMES[z], put])
	else:
		var water := ToolActions.can_water()
		if t.water >= cap:
			GameManager.say("%s的水槽已經滿了。" % ZONE_NAMES[z], "info")
			return true
		if water <= 0:
			GameManager.say("水壺沒水了，到湖邊或水井補水。", "warn")
			return true
		var put: int = mini(cap - t.water, water)
		GameManager.flags["water"] = water - put
		t.water += put
		AudioManager.sfx("water")
		GameManager.toast.emit("%s水槽 +%d" % [ZONE_NAMES[z], put])
	_refresh_trough(z)
	return true

# ---------- 每日 ----------
func daily_update() -> void:
	for d in farm_animals:
		var z := _zone_of(d.sp)
		var t: Dictionary = troughs[z]
		var ate: bool = d.fed
		if not ate and t.feed > 0:
			t.feed -= 1
			ate = true
		var drank: bool = d.wet
		if not drank and t.water > 0:
			t.water -= 1
			drank = true
		if ate and drank:
			d.aff = int(d.aff) + 4
			d.since = int(d.since) + 1
			if d.since >= int(Data.animals[d.sp].every):
				d.prod = true
		else:
			d.aff = maxi(0, int(d.aff) - 6)
		d.fed = false
		d.wet = false
		d.petted = false
	for p in pets:
		p.petted = false
		if hearts(p) >= 2 and randf() < 0.4:
			var gift = "wild_berry" if p.sp == "cat" else ["mushroom_wild", "wf_dandelion", "chestnut", "herb_mint"][randi() % 4]
			if InventoryManager.can_add(gift, 1):
				InventoryManager.add(gift, 1)
				GameManager.toast.emit("%s 帶回來一份禮物：%s" % [p.name, Data.item_name(gift)])
	for z in troughs.keys():
		_refresh_trough(z)
	QuestManager.refresh_stats()
	changed.emit()

func hourly_visibility(night: bool, stormy: bool) -> void:
	for d in farm_animals:
		var a = actors.get(d.uid)
		if a: a.visible = not (night or stormy)

func _process(_delta: float) -> void:
	if world == null: return
	var main = GameManager.main
	if main == null or not main.started: return
	var night: bool = TimeManager.hour_f() >= 20.0 or TimeManager.hour_f() < 6.0
	var storm: bool = WeatherManager.today == WeatherManager.W.STORM
	for d in farm_animals:
		var a = actors.get(d.uid)
		if a:
			a.visible = not (night or storm)
			d.x = a.position.x
			d.y = a.position.y
	for p in pets:
		var a = actors.get(p.uid)
		if a:
			a.visible = not main.in_interior
			p.x = a.position.x
			p.y = a.position.y
			if a.follow == null and main.player: a.follow = main.player

func to_dict() -> Dictionary:
	return {"a": farm_animals, "p": pets, "t": troughs, "n": next_uid}

func from_dict(d: Dictionary) -> void:
	reset_new()
	next_uid = int(d.get("n", 1))
	troughs = d.get("t", troughs)
	for e in d.get("a", []):
		e.uid = int(e.uid); e.aff = int(e.aff); e.since = int(e.since)
		farm_animals.append(e)
	for e in d.get("p", []):
		e.uid = int(e.uid); e.aff = int(e.aff)
		pets.append(e)
	for z in troughs.keys():
		troughs[z].feed = int(troughs[z].feed)
		troughs[z].water = int(troughs[z].water)
