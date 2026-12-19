class_name ToolActions
extends RefCounted
## 工具動作：鋤頭、水壺、斧頭、鐵鎬、鐮刀、魚竿

const COST := {"hoe": 2.0, "can": 1.0, "axe": 3.0, "pickaxe": 3.0, "sickle": 1.0, "rod": 2.0}
const CAN_CAP := [20, 35, 55, 80]
const HOE_LINE := [1, 2, 3, 5]
const ANIM := {"hoe": "hoe", "can": "water", "axe": "chop", "pickaxe": "tool", "sickle": "tool", "rod": "fish"}

static func can_water() -> int:
	return int(GameManager.flags.get("water", CAN_CAP[GameManager.tool_level.can]))

static func use_tool(main, tool: String, c: Vector2i) -> void:
	var p: Player = main.player
	var level: int = GameManager.tool_level[tool]
	if GameManager.tool_dur.get(tool, 1) <= 0:
		GameManager.say("%s 壞掉了！請到鐵匠鋪修理。" % GameManager.tool_name(tool), "warn")
		AudioManager.sfx("error")
		return
	var cost: float = maxf(1.0, COST[tool] - level * 0.5)
	if main.in_interior:
		if tool == "pickaxe" and main.interior.has_method("tool_hit"):
			if not GameManager.use_energy(cost): return
			p.face_toward(c)
			var r: Dictionary = main.interior.tool_hit(tool, c, level)
			if r.get("ok", false):
				_wear(tool)
				p.play_action("tool", 10.0)
				AudioManager.sfx(r.get("sfx", "mine"))
		else:
			GameManager.say("在室內不能這樣用。", "info")
		return
	var w: World = main.world
	match tool:
		"hoe":
			# 寶藏閃光
			if w.obj_at(c).get("k", "") == "sparkle":
				if not GameManager.use_energy(cost): return
				await p.play_action("hoe", 10.0)
				w.dig_sparkle(c); _wear(tool)
				AudioManager.sfx("hoe")
				return
			var cells := _line(c, p, HOE_LINE[level])
			var did := 0
			for cc in cells:
				if w.can_till(cc):
					if did == 0:
						if not GameManager.use_energy(cost): return
						p.play_action("hoe", 11.0)
					FarmingManager.till(cc)
					did += 1
			if did > 0:
				AudioManager.sfx("hoe"); _wear(tool)
			else:
				_hint_till(w, c)
		"can":
			if w.is_water(c) or w.obj_at(c).get("k", "") == "well":
				GameManager.flags["water"] = CAN_CAP[level]
				GameManager.say("水壺裝滿水了！（%d）" % CAN_CAP[level], "good")
				AudioManager.sfx("splash")
				p.play_action("water", 8.0)
				return
			var have := can_water()
			if have <= 0:
				GameManager.say("水壺沒水了，到湖邊或水井補水吧。", "warn")
				AudioManager.sfx("error")
				return
			var cells := _area(c, p, level)
			var did := 0
			for cc in cells:
				if have <= 0: break
				if FarmingManager.water(cc):
					if did == 0:
						if not GameManager.use_energy(cost): return
						p.play_action("water", 11.0)
						AudioManager.sfx("water")
					have -= 1
					did += 1
			if did > 0:
				GameManager.flags["water"] = have
				_wear(tool)
		"axe", "pickaxe":
			var r := w.tool_hit(tool, c, level)
			if r.get("ok", false):
				if r.get("fail", false):
					return
				if not GameManager.use_energy(cost): return
				p.play_action(ANIM[tool], 10.0)
				AudioManager.sfx(r.get("sfx", "chop"))
				_wear(tool)
			else:
				AudioManager.sfx("swing")
				p.play_action(ANIM[tool], 12.0)
		"sickle":
			# 收成 / 清除枯萎 / 割草 / 剪羊毛
			var cells := _area(c, p, level)
			var did := 0
			for cc in cells:
				if FarmingManager.crops.has(cc) and (FarmingManager.is_ripe(cc) or FarmingManager.crops[cc].dead):
					if did == 0 and not GameManager.use_energy(cost): return
					if FarmingManager.harvest(cc):
						did += 1
						AudioManager.sfx("harvest")
			if did == 0:
				var r := w.tool_hit("sickle", c, level)
				if r.get("ok", false):
					if not GameManager.use_energy(cost): return
					did += 1
					AudioManager.sfx("swing")
			if did == 0 and AnimalManager.shear_at(p.position, c):
				if not GameManager.use_energy(cost): return
				did += 1
			p.play_action("tool", 10.0)
			if did > 0: _wear(tool)
			else: AudioManager.sfx("swing")
		"rod":
			if w.is_water(c) or w.is_water(p.facing_cell()):
				var wc := c if w.is_water(c) else p.facing_cell()
				if not GameManager.use_energy(cost): return
				FishingManager.start(main, wc)
			else:
				GameManager.say("要對著水面才能釣魚。", "info")
				main._cooldown = 0.5

static func _hint_till(w: World, c: Vector2i) -> void:
	if not w.farm_area().has_point(c):
		GameManager.say("這裡不是你的農地。農地範圍在藍色虛線邊框內（家的南邊）。", "warn")
	elif w.soil.has(c):
		pass
	elif w.objs.has(c):
		GameManager.say("先把障礙物清掉才能耕地。", "warn")

static func _wear(tool: String) -> void:
	GameManager.tool_dur[tool] = int(GameManager.tool_dur.get(tool, 60)) - 1
	if GameManager.tool_dur[tool] == 10:
		GameManager.say("%s 快要壞了，記得去修理。" % GameManager.tool_name(tool), "warn")

static func _line(c: Vector2i, p: Player, n: int) -> Array:
	var dirv := Vector2i(int(p.facing_vec().x), int(p.facing_vec().y))
	var out := []
	for i in n:
		out.append(c + dirv * i)
	return out

static func _area(c: Vector2i, p: Player, level: int) -> Array:
	var out := [c]
	var dirv := Vector2i(int(p.facing_vec().x), int(p.facing_vec().y))
	match level:
		1: out.append(c + dirv)
		2: out.append_array([c + dirv, c + dirv * 2])
		3:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					if dx != 0 or dy != 0: out.append(c + Vector2i(dx, dy))
	return out
