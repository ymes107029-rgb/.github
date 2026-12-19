extends Node
## 任務與成就

signal quest_updated
signal quest_completed(id)
signal achievement_done(id)

var active := {}       # id -> {prog:[int...]}
var done := {}         # id -> true
var ach_done := {}
var _busy := false

func _ready() -> void:
	GameManager.event_fired.connect(_on_event)
	GameManager.stats_changed.connect(check_achievements)

func reset_new() -> void:
	active.clear()
	done.clear()
	ach_done.clear()

func give_start_quests() -> void:
	accept("q_meet")
	accept("q_first_steps")

func qdef(id: String) -> Dictionary:
	return Data.quests.get(id, {})

func is_available(id: String) -> bool:
	if active.has(id) or done.has(id): return false
	var q := qdef(id)
	if q.is_empty(): return false
	for p in q.pre:
		if not done.has(p): return false
	if TimeManager.total_days < int(q.minday): return false
	if q.season != null and int(q.season) != TimeManager.season: return false
	return true

func available_for(npc_id: String) -> Array:
	var out := []
	for q in Data.quest_list:
		if q.giver == npc_id and is_available(q.id):
			out.append(q)
	return out

func all_available() -> Array:
	var out := []
	for q in Data.quest_list:
		if is_available(q.id): out.append(q)
	return out

func accept(id: String) -> bool:
	if not is_available(id): return false
	var q := qdef(id)
	var prog := []
	for o in q.objectives:
		prog.append(0)
	active[id] = {"prog": prog}
	# 立即同步可由現況推算的目標
	_sync_state(id)
	GameManager.toast.emit("接受任務：" + q.title)
	AudioManager.sfx("notify")
	quest_updated.emit()
	_check_done(id)
	return true

func abandon(id: String) -> void:
	active.erase(id)
	quest_updated.emit()

func _sync_state(id: String) -> void:
	var q := qdef(id)
	var a = active[id]
	for i in q.objectives.size():
		var o = q.objectives[i]
		if o.kind == "deliver":
			a.prog[i] = mini(InventoryManager.count(o.target), int(o.n))
		elif o.kind == "fish_kinds":
			a.prog[i] = mini(GameManager.stat("fish_kinds"), int(o.n))

func _on_event(kind: String, id: String, n: int) -> void:
	if kind == "talk":
		pass
	var changed := false
	for qid in active.keys():
		var q := qdef(qid)
		var a = active[qid]
		for i in q.objectives.size():
			var o = q.objectives[i]
			if a.prog[i] >= int(o.n): continue
			if _matches(o, kind, id):
				a.prog[i] = mini(int(o.n), a.prog[i] + (n if kind in ["earn", "collect", "harvest", "harvest_cat"] else 1 if kind in ["talk", "fish"] else n))
				changed = true
			elif o.kind == "deliver" and kind == "collect":
				a.prog[i] = mini(InventoryManager.count(o.target), int(o.n)); changed = true
			elif o.kind == "fish_kinds" and kind == "fish":
				a.prog[i] = mini(GameManager.stat("fish_kinds"), int(o.n)); changed = true
	if changed:
		quest_updated.emit()
		for qid in active.keys():
			_check_done(qid)

func _matches(o: Dictionary, kind: String, id: String) -> bool:
	if o.kind == "forage_prefix":
		return kind == "forage" and id.begins_with(o.target)
	if o.kind != kind: return false
	return o.target == "*" or o.target == id

func _check_done(qid: String) -> void:
	if not active.has(qid): return
	var q := qdef(qid)
	var a = active[qid]
	_sync_state(qid)
	for i in q.objectives.size():
		if a.prog[i] < int(q.objectives[i].n): return
	# 完成：扣除繳交物品並發獎
	for o in q.objectives:
		if o.kind == "deliver":
			InventoryManager.remove(o.target, int(o.n))
	active.erase(qid)
	done[qid] = true
	var r = q.reward
	if r.has("money"): GameManager.add_money(int(r.money), false)
	for it in r.get("items", []):
		InventoryManager.add(it[0], int(it[1]))
	for npc in r.get("friend", {}):
		NPCManager.add_friend(npc, int(r.friend[npc]))
	for u in r.get("unlock", []):
		GameManager.unlock_region(u)
	var st := q.season != null
	if st: GameManager.stat_add("spring_done") if int(q.season) == 0 else null
	AudioManager.sfx("fanfare")
	GameManager.toast.emit("任務完成：%s（獎勵 %d 金幣）" % [q.title, int(r.get("money", 0))])
	GameManager.say("任務完成：" + q.title, "good")
	quest_completed.emit(qid)
	quest_updated.emit()
	check_achievements()

func daily() -> void:
	for qid in active.keys():
		_check_done(qid)
	refresh_stats()
	check_achievements()

func refresh_stats() -> void:
	var lv := 0
	for t in GameManager.tool_level:
		lv = maxi(lv, int(GameManager.tool_level[t]))
	GameManager.stats["tool_level"] = lv
	GameManager.stats["areas_unlocked"] = GameManager.unlocked_regions.size()
	var col := 0
	for t in Data.treasures:
		if GameManager.collection.get(t, 0) > 0: col += 1
	GameManager.stats["collectibles"] = col
	GameManager.stats["animals_own"] = AnimalManager.farm_animals.size()
	GameManager.stats["own_chicken"] = AnimalManager.count_species("chicken")
	GameManager.stats["pets"] = AnimalManager.pets.size()
	GameManager.stats["max_hearts"] = NPCManager.max_hearts()

func check_achievements() -> void:
	if _busy: return
	_busy = true
	for a in Data.achievements:
		if ach_done.has(a.id): continue
		if GameManager.stat(a.stat) >= int(a.goal):
			ach_done[a.id] = true
			GameManager.add_money(int(a.reward), false)
			GameManager.toast.emit("成就達成：" + a.name)
			AudioManager.sfx("fanfare")
			achievement_done.emit(a.id)
	_busy = false

func progress_text(qid: String) -> Array:
	var q := qdef(qid)
	var out := []
	var a = active.get(qid, null)
	for i in q.objectives.size():
		var o = q.objectives[i]
		var p: int = a.prog[i] if a != null else 0
		out.append("%s（%d/%d）" % [o.label, p, int(o.n)])
	return out

func to_dict() -> Dictionary:
	return {"a": active, "d": done, "ach": ach_done}

func from_dict(d: Dictionary) -> void:
	active = {}
	for k in d.get("a", {}):
		var prog := []
		for v in d.a[k].prog: prog.append(int(v))
		active[k] = {"prog": prog}
	done = d.get("d", {})
	ach_done = d.get("ach", {})
