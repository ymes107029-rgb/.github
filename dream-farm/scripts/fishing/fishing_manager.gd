extends Node
## 釣魚：拋竿 → 等待 → 咬餌 → 拉力小遊戲

signal fish_caught(id)

var caught := {}          # 魚種 -> 數量
var active := false
var _bobber: Node2D
var _cancel := false

func reset_new() -> void:
	caught = {}
	active = false

func water_type(c: Vector2i) -> String:
	var rid := GameManager.region_at(c)
	if rid == "beach": return "sea"
	if rid == "secret": return "secret"
	return "lake"

func pool(wtype: String) -> Array:
	var out := []
	var h := TimeManager.hour_f()
	var night := h >= 19.0 or h < 5.5
	for f in Data.fish_list:
		if f.water != wtype: continue
		if f.seasons != null and not (TimeManager.season in f.seasons): continue
		if f.time == "night" and not night: continue
		if f.time == "day" and night: continue
		if f.time == "rain" and not WeatherManager.is_wet(): continue
		out.append(f)
	return out

func pick(wtype: String, rod_level: int) -> Dictionary:
	var p := pool(wtype)
	if p.is_empty():
		p = pool("lake")
	var weights := []
	var total := 0.0
	for f in p:
		var w: float = [60.0, 32.0, 14.0, 6.0, 2.0, 0.8][int(f.rarity)] if int(f.rarity) < 6 else 1.0
		w *= 1.0 + 0.18 * rod_level * (int(f.rarity) - 1)
		if int(f.rarity) >= 5: w *= 0.6
		weights.append(w); total += w
	var r := randf() * total
	for i in p.size():
		r -= weights[i]
		if r <= 0: return p[i]
	return p[0]

func start(main, wc: Vector2i) -> void:
	if active: return
	active = true
	_cancel = false
	var p: Player = main.player
	p.face_toward(wc)
	var level: int = GameManager.tool_level.rod
	AudioManager.sfx("cast")
	p.busy = true
	p.anim = "fish"
	p.frame = 0
	await p.play_action("fish", 7.0)
	p.busy = true
	p.anim = "idle"
	# 浮標
	_bobber = Node2D.new()
	_bobber.position = Vector2(wc.x * 32 + 16, wc.y * 32 + 16)
	_bobber.z_index = 40
	var s := Sprite2D.new()
	s.texture = Data.tex("res://assets/objects/sparkle_0.png")
	s.modulate = Color(1, 0.5, 0.4)
	_bobber.add_child(s)
	var dot := ColorRect.new()
	dot.color = Color(0.95, 0.2, 0.2)
	dot.size = Vector2(6, 6)
	dot.position = Vector2(-3, -3)
	_bobber.add_child(dot)
	var white := ColorRect.new()
	white.color = Color.WHITE
	white.size = Vector2(6, 3)
	white.position = Vector2(-3, -6)
	_bobber.add_child(white)
	s.queue_free()
	main.world.add_child(_bobber)
	GameManager.say("等待魚兒上鉤……（Esc 收竿）", "info")
	var wait := randf_range(2.0, 6.0) * (1.0 - 0.1 * level) * (0.7 if WeatherManager.is_wet() else 1.0)
	var t := 0.0
	var bob_t := 0.0
	while t < wait:
		await main.get_tree().process_frame
		var d = main.get_process_delta_time()
		t += d
		bob_t += d
		_bobber.position.y = wc.y * 32 + 16 + sin(bob_t * 4.0) * 1.5
		if Input.is_action_just_pressed("pause") or _cancel or not is_instance_valid(main.player):
			_end(p)
			return
	# 咬餌
	AudioManager.sfx("bite")
	var ex := Label.new()
	ex.text = "！"
	ex.add_theme_font_size_override("font_size", 22)
	ex.add_theme_color_override("font_color", Color(1, 0.2, 0.2))
	ex.position = Vector2(-6, -80)
	ex.z_index = 90
	p.add_child(ex)
	var win := 1.1
	var hooked := false
	while win > 0:
		await main.get_tree().process_frame
		win -= main.get_process_delta_time()
		_bobber.position.y = wc.y * 32 + 16 + sin(Time.get_ticks_msec() / 40.0) * 3.0
		if Input.is_action_just_pressed("use_tool") or Input.is_action_just_pressed("interact"):
			hooked = true
			break
	ex.queue_free()
	if not hooked:
		GameManager.say("魚跑掉了……要在出現「！」時按下空白鍵。", "warn")
		_end(p)
		return
	var fish := pick(water_type(wc), level)
	var res: bool = await UI.fishing_game(fish, level)
	if res:
		_catch(fish)
	else:
		GameManager.say("線斷了，魚逃走了！", "warn")
		AudioManager.sfx("error")
	_end(p)

func _end(p: Player) -> void:
	if _bobber and is_instance_valid(_bobber): _bobber.queue_free()
	p.busy = false
	p.anim = "idle"
	active = false
	GameManager.paused_ui = false

func _catch(fish: Dictionary) -> void:
	if not InventoryManager.can_add("fish_" + fish.id, 1):
		GameManager.say("背包滿了，魚放生了。", "warn")
		return
	var is_new := not caught.has(fish.id)
	InventoryManager.add("fish_" + fish.id, 1)
	caught[fish.id] = int(caught.get(fish.id, 0)) + 1
	GameManager.stat_add("fish_total")
	GameManager.stat_set("fish_kinds", caught.size())
	GameManager.emit_event("fish", fish.id, 1)
	AudioManager.sfx("fanfare" if is_new or fish.rarity >= 4 else "pickup")
	GameManager.say("釣到了 %s！%s" % [fish.name, "（新魚種！）" if is_new else ""], "good")
	fish_caught.emit(fish.id)

func to_dict() -> Dictionary:
	return {"c": caught}

func from_dict(d: Dictionary) -> void:
	caught = {}
	for k in d.get("c", {}): caught[k] = int(d.c[k])
