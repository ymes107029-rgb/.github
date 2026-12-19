extends Node
## 村民：日程、移動、對話、送禮、好感度

signal changed

var friend := {}          # id -> 好感點數
var talked := {}          # id -> 今日已聊天
var gifted := {}          # id -> 今日已送禮
var world: World
var actors := {}          # id -> NPCActor（世界中）
var state := {}           # id -> {place: String, target: String, cell: Vector2i}
var astar: AStarGrid2D
var interior: Interior
var inner_actors := {}
var _spawned_interior := ""

func reset_new() -> void:
	friend = {}
	for n in Data.npc_list:
		friend[n.id] = 0
	talked = {}
	gifted = {}
	state = {}
	actors.clear()

func _ready() -> void:
	TimeManager.hour_changed.connect(func(h): _on_hour())
	TimeManager.day_started.connect(func(): _on_hour())
	WeatherManager.weather_changed.connect(func(w): _on_hour())

func hearts(id: String) -> int:
	return clampi(int(friend.get(id, 0)) / 100, 0, 10)

func max_hearts() -> int:
	var m := 0
	for k in friend: m = maxi(m, hearts(k))
	return m

func add_friend(id: String, n: int) -> void:
	if not friend.has(id): friend[id] = 0
	friend[id] = clampi(int(friend[id]) + n, 0, 1000)
	QuestManager.refresh_stats()
	changed.emit()

# ---------- 導航 ----------
func rebuild_nav() -> void:
	if world == null: return
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, World.W, World.H)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for y in World.H:
		for x in World.W:
			if world.blocked(Vector2i(x, y), false):
				astar.set_point_solid(Vector2i(x, y), true)

func find_path(a: Vector2i, b: Vector2i) -> Array:
	if astar == null: rebuild_nav()
	if not world.inb(a) or not world.inb(b): return []
	if astar.is_point_solid(b):
		b = _nearest_free(b)
	if astar.is_point_solid(a):
		a = _nearest_free(a)
	var p := astar.get_id_path(a, b)
	var out := []
	for i in range(1, p.size()): out.append(p[i])
	return out

func _nearest_free(c: Vector2i) -> Vector2i:
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if world.inb(q) and not astar.is_point_solid(q): return q
	return c

# ---------- 日程 ----------
func scheduled(npc: Dictionary) -> Array:
	var h := TimeManager.minute / 60
	var cur: Array = npc.sched[0]
	for e in npc.sched:
		if h >= int(e[0]): cur = e
	# 下雨 / 下雪時回家
	if cur[1] == "w" and (WeatherManager.is_wet() or WeatherManager.today == WeatherManager.W.SNOW) and h >= 8:
		return [h, npc.home, _home_cell(npc), 0]
	return cur

func _home_cell(npc: Dictionary) -> int:
	for e in npc.sched:
		if e[1] == npc.home: return int(e[2])
	return 4

func _door_of(interior_id: String) -> Vector2i:
	for b in Data.world.buildings:
		if b.interior == interior_id and b.door != null:
			return Vector2i(b.door[0], b.door[1] + 1)
	return Vector2i(63, 41)

func bind(w: World) -> void:
	world = w
	for a in actors.values():
		if is_instance_valid(a): a.queue_free()
	actors.clear()
	if friend.is_empty():
		for n in Data.npc_list: friend[n.id] = 0
	rebuild_nav()
	for n in Data.npc_list:
		var s := scheduled(n)
		state[n.id] = {"place": s[1], "target": s[1]}
		if s[1] == "w":
			_spawn_world(n, Vector2i(int(s[2]), int(s[3])))
	_on_hour()

func _spawn_world(n: Dictionary, c: Vector2i) -> NPCActor:
	if actors.has(n.id) and is_instance_valid(actors[n.id]):
		return actors[n.id]
	var a := NPCActor.new()
	a.setup(n.id, n.sprite, n.name)
	world.ysort.add_child(a)
	a.place(c)
	actors[n.id] = a
	return a

func _on_hour() -> void:
	if world == null or not GameManager.playing: return
	for n in Data.npc_list:
		var s := scheduled(n)
		var st: Dictionary = state.get(n.id, {"place": s[1], "target": s[1]})
		state[n.id] = st
		if st.target == s[1] and (s[1] != "w" or st.get("wc", Vector2i(-1, -1)) == Vector2i(int(s[2]), int(s[3]))):
			continue
		st.target = s[1]
		if s[1] == "w":
			var wc := Vector2i(int(s[2]), int(s[3]))
			st.wc = wc
			var a: NPCActor
			if actors.has(n.id) and is_instance_valid(actors[n.id]):
				a = actors[n.id]
			else:
				# 從室內走出來
				var door := _door_of(st.place if st.place != "w" else n.home)
				a = _spawn_world(n, door)
			st.place = "w"
			a.walk(find_path(a.cell(), wc))
		else:
			# 回室內：走到門口後消失
			if actors.has(n.id) and is_instance_valid(actors[n.id]):
				var a: NPCActor = actors[n.id]
				var door := _door_of(s[1])
				var nid: String = n.id
				var dest: String = s[1]
				a.walk(find_path(a.cell(), door), func():
					if actors.has(nid):
						actors[nid].queue_free()
						actors.erase(nid)
					state[nid].place = dest)
			else:
				st.place = s[1]
	_refresh_inner()

# ---------- 室內 ----------
func enter_interior(i: Interior, id: String) -> void:
	interior = i
	_spawned_interior = id
	_refresh_inner()

func leave_interior() -> void:
	for a in inner_actors.values():
		if is_instance_valid(a): a.queue_free()
	inner_actors.clear()
	interior = null
	_spawned_interior = ""

func _refresh_inner() -> void:
	if interior == null or not is_instance_valid(interior): return
	for a in inner_actors.values():
		if is_instance_valid(a): a.queue_free()
	inner_actors.clear()
	for n in Data.npc_list:
		var s := scheduled(n)
		if s[1] == _spawned_interior and (state.get(n.id, {}).get("place", "") == s[1] or true):
			var a := NPCActor.new()
			a.setup(n.id, n.sprite, n.name)
			interior.ysort.add_child(a)
			a.place(Vector2i(int(s[2]), int(s[3])))
			a.facing = "down"
			inner_actors[n.id] = a
			interior.statics[Vector2i(int(s[2]), int(s[3]))] = true

# ---------- 營業 ----------
func shop_closed_reason(interior_id: String) -> String:
	var h := TimeManager.minute / 60
	if interior_id == "house" or interior_id == "cave": return ""
	for n in Data.npc_list:
		if n.get("shop", null) == interior_id:
			var s := scheduled(n)
			if s[1] != interior_id:
				return "%s 現在不營業（營業時間約 %s）。" % [Data.world.get("shop_names", {}).get(interior_id, n.title), _open_hours(n)]
			return ""
	if interior_id.begins_with("home_") and (h >= 22 or h < 6):
		return "屋裡已經熄燈了，大家都睡了。"
	return ""

func _open_hours(n: Dictionary) -> String:
	var a := 8
	var b := 18
	for i in n.sched.size():
		var e = n.sched[i]
		if e[1] == n.shop:
			a = int(e[0])
			b = int(n.sched[(i + 1) % n.sched.size()][0])
	return "%d:00–%d:00" % [a, b]

# ---------- 對話 ----------
func npc_at(c: Vector2i) -> String:
	if GameManager.main and GameManager.main.in_interior:
		for id in inner_actors:
			var a: NPCActor = inner_actors[id]
			if is_instance_valid(a) and (a.cell() == c or (a.position.distance_to(Vector2(c.x * 32 + 16, c.y * 32 + 16)) < 22.0)):
				return id
		return ""
	for id in actors:
		var a: NPCActor = actors[id]
		if is_instance_valid(a) and a.position.distance_to(Vector2(c.x * 32 + 16, c.y * 32 + 16)) < 26.0:
			return id
	return ""

func try_talk(c: Vector2i) -> bool:
	var id := npc_at(c)
	if id == "": return false
	UI.open_dialogue(id)
	return true

func line_for(id: String) -> String:
	var n: Dictionary = Data.npcs[id]
	var h := hearts(id)
	var tier := "low" if h < 3 else ("mid" if h < 6 else "high")
	var arr: Array = n.lines[tier]
	var weather_line := ""
	if randf() < 0.25:
		match WeatherManager.today:
			WeatherManager.W.RAIN: weather_line = "下雨天呢，作物不用澆水了，真輕鬆。"
			WeatherManager.W.STORM: weather_line = "外面雷聲好大，你要小心喔。"
			WeatherManager.W.SNOW: weather_line = "下雪了！今年的冬天特別冷呢。"
			WeatherManager.W.SUNNY: weather_line = "今天天氣真好，適合出門走走。"
		if weather_line != "": return weather_line
	return arr[randi() % arr.size()]

func chat(id: String) -> void:
	if not talked.get(id, false):
		talked[id] = true
		add_friend(id, 10)
		GameManager.emit_event("talk", id, 1)
		GameManager.stat_add("talk_total")

func gift(id: String, item_id: String) -> Dictionary:
	## 回傳 {pts, reaction}
	var n: Dictionary = Data.npcs[id]
	if gifted.get(id, false):
		return {"pts": 0, "text": "今天已經送過禮物了。", "ok": false}
	var key := item_id
	var it := Data.item(item_id)
	# 作物 id 與物品 id 相同；花卉種子等不算
	var pts := 20
	var text := "謝謝你的禮物！"
	if item_id in n.loves or key in n.loves:
		pts = int(Data.gifts.loved); text = "哇！這正是我最喜歡的！"
	elif item_id in n.likes:
		pts = int(Data.gifts.liked); text = "我很喜歡，謝謝你！"
	elif item_id in n.hates:
		pts = -40; text = "呃……這個我不太需要。"
	InventoryManager.remove(item_id, 1)
	gifted[id] = true
	add_friend(id, pts)
	GameManager.stat_add("gift_total")
	AudioManager.sfx("notify" if pts > 0 else "error")
	return {"pts": pts, "text": text, "ok": true}

func daily() -> void:
	talked = {}
	gifted = {}
	for n in Data.npc_list:
		var s := scheduled(n)
		state[n.id] = {"place": s[1], "target": s[1]}
		if actors.has(n.id) and is_instance_valid(actors[n.id]):
			actors[n.id].queue_free()
			actors.erase(n.id)
		if s[1] == "w":
			_spawn_world(n, Vector2i(int(s[2]), int(s[3])))
	_on_hour()

func to_dict() -> Dictionary:
	return {"f": friend, "t": talked, "g": gifted}

func from_dict(d: Dictionary) -> void:
	friend = {}
	for k in d.get("f", {}): friend[k] = int(d.f[k])
	for n in Data.npc_list:
		if not friend.has(n.id): friend[n.id] = 0
	talked = d.get("t", {})
	gifted = d.get("g", {})
