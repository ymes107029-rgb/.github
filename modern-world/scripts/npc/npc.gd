class_name Npc
extends StaticBody3D
## 居民：外觀、閒逛、對話、任務接取／交付。

var npc_id := ""
var info: Dictionary
var rig: CharacterRig
var home := Vector3.ZERO
var _goal := Vector3.ZERO
var _wait := randf_range(1.0, 6.0)
var yaw := 0.0
var talking := false
var marker: Label3D

func setup(id: String, data: Dictionary, pos: Vector3) -> void:
	npc_id = id
	info = data
	home = pos
	position = pos
	_goal = pos
	collision_layer = 2
	collision_mask = 0

func _ready() -> void:
	add_to_group("npc_marker")
	rig = CharacterModel.build(info.get("style", {}))
	add_child(rig)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	var nm := Label3D.new()
	nm.text = info["name"]
	nm.position = Vector3(0, 2.15 * float(info.get("style", {}).get("scale", 1.0)), 0)
	nm.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nm.pixel_size = 0.0045
	nm.font_size = 40
	nm.outline_size = 10
	nm.no_depth_test = false
	nm.modulate = Color("#fff4d0")
	nm.visibility_range_end = 25.0
	add_child(nm)
	marker = Label3D.new()
	marker.position = nm.position + Vector3(0, 0.3, 0)
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.pixel_size = 0.008
	marker.font_size = 48
	marker.outline_size = 12
	marker.no_depth_test = true
	marker.visibility_range_end = 60.0
	add_child(marker)
	Quests.changed.connect(_update_marker)
	_update_marker()

func _update_marker() -> void:
	var m := ""
	var col := Color("#ffd23f")
	for q in info.get("quests", []):
		if Quests.is_ready(q) and QuestDB.get_q(q).get("turn_in", info_id_of_giver(q)) == npc_id:
			m = "？"; col = Color("#5cff7a")
			break
		if Quests.is_available(q) and QuestDB.get_q(q).get("giver", "") == npc_id:
			m = "！"
	for q in Quests.active_ids():
		var qd := QuestDB.get_q(q)
		if qd.get("turn_in", "") == npc_id and Quests.is_ready(q):
			m = "？"; col = Color("#5cff7a")
	marker.text = m
	marker.modulate = col

func info_id_of_giver(q: String) -> String:
	return QuestDB.get_q(q).get("giver", "")

func get_prompt() -> String:
	return "與 %s 交談" % info["name"]

func interact(p: Node) -> void:
	if talking:
		return
	# 面向玩家
	var d := (p as Node3D).global_position - global_position
	yaw = atan2(d.x, d.z)
	rotation.y = yaw
	_open_dialog()

func _open_dialog() -> void:
	talking = true
	rig.set_state("idle")
	# 1) 可交付
	for qid in Quests.active_ids():
		var q := QuestDB.get_q(qid)
		if q.get("turn_in", q.get("giver", "")) == npc_id and Quests.is_ready(qid):
			_say("%s\n\n（任務「%s」已完成）" % [_ok_line(), q["name"]], [{"label": "交付任務", "action": func():
				Quests.complete(qid)
				_after_complete(qid)}])
			return
	# 2) 可接取
	for qid in info.get("quests", []):
		if Quests.is_available(qid) and QuestDB.get_q(qid).get("giver", "") == npc_id:
			var q2 := QuestDB.get_q(qid)
			_say("「%s」\n%s\n\n獎勵：%s" % [q2["name"], q2["desc"], _reward_text(q2)], [
				{"label": "接受任務", "action": func():
					Quests.accept(qid)
					_say("太感謝了！拜託你了。", [])},
				{"label": "之後再說", "action": func(): _end()}])
			return
	# 3) 進行中提示
	for qid in info.get("quests", []):
		if Quests.is_active(qid):
			var q3 := QuestDB.get_q(qid)
			_say("任務「%s」進行中：%s\n（%s）" % [q3["name"], q3["desc"], Quests.progress_text(qid)], [])
			return
	# 4) 閒聊
	var lines: Array = info.get("chat", NpcDB.AMBIENT_LINES)
	_say(lines[randi() % lines.size()], [])

func _after_complete(qid: String) -> void:
	# 完成任務後，若該 NPC 有後續任務，直接提示
	_say("謝謝你！%s" % ("" if QuestDB.get_q(qid).get("name", "") == "" else "「%s」就交給你處理，真是幫了大忙。" % QuestDB.get_q(qid)["name"]), [])

func _ok_line() -> String:
	return ["太好了，你辦到了！", "就是這個，謝謝你！", "你真可靠！"][randi() % 3]

func _reward_text(q: Dictionary) -> String:
	var rw: Dictionary = q.get("reward", {})
	var parts: Array[String] = []
	if rw.has("money"):
		parts.append("$%d" % rw["money"])
	for it in rw.get("items", {}):
		parts.append("%s×%d" % [ItemDB.item_name(it), rw["items"][it]])
	return "、".join(parts) if parts.size() > 0 else "（無）"

func _say(text: String, options: Array) -> void:
	var opts := options.duplicate()
	var wrapped: Array = []
	for o in opts:
		var act: Callable = o["action"]
		wrapped.append({"label": o["label"], "action": func():
			act.call()
			if not _has_followup():
				pass})
	wrapped.append({"label": "離開", "action": func(): _end()})
	Game.dialogue_requested.emit(info["name"], text, wrapped)
	if options.is_empty() and false:
		_end()

func _has_followup() -> bool:
	return false

func _end() -> void:
	talking = false
	Game.dialogue_closed.emit()

func _process(delta: float) -> void:
	if Game.world_data == null:
		return
	if talking:
		return
	_wait -= delta
	var to := _goal - global_position
	to.y = 0
	if _wait > 0.0 and to.length() < 0.4:
		rig.set_state("idle")
		return
	if to.length() < 0.4:
		# 選下一個點（家附近 5 公尺）
		var a := randf() * TAU
		var d := randf_range(1.0, 5.0)
		var g := home + Vector3(cos(a) * d, 0, sin(a) * d)
		if Game.world_data.is_blocked(g.x, g.z, 0.8):
			g = home
		_goal = g
		_wait = randf_range(3.0, 9.0)
		return
	var want := atan2(to.x, to.z)
	yaw = lerp_angle(yaw, want, clampf(8.0 * delta, 0.0, 1.0))
	var step := Vector3(sin(yaw), 0, cos(yaw)) * 1.2 * delta
	var np := global_position + step
	global_position = Vector3(np.x, Game.world_data.height_at(np.x, np.z), np.z)
	rotation.y = yaw
	rig.set_state("walk", 1.2)
