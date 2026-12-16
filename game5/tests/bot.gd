class_name GardenBot
extends RefCounted
## 自動測試用的簡單玩家：沿著害蟲路線種植物、升級，用來驗證每一關都打得過。

var sim: Sim
var picks := 0
var maze := true


func _init(p_sim: Sim, p_maze := true) -> void:
	sim = p_sim
	maze = p_maze


func path_cells() -> Array:
	## 回傳路線格子；多條路線重疊的格子會重複出現（權重較高）
	var cells: Array = []
	for s in sim.spawns:
		var seen := {}
		for p in sim.path_from(s):
			var c := Sim.pos_to_cell(p)
			if not seen.has(c):
				seen[c] = true
				cells.append(c)
	return cells


func _plant_order() -> Array:
	var order: Array = []
	var base := ["pine", "cactus", "pine", "chili", "mushroom", "frost", "pine", "bee", "flytrap"]
	if sim.level.plants.has("moon"):
		base = ["pine", "moon", "cactus", "moon", "pine", "mushroom", "frost", "moon", "chili"]
	for id in base:
		if sim.level.plants.has(id):
			order.append(id)
	return order


func _coverage(c: Vector2i, rng: float, path: Array, min_r := 0.0) -> int:
	var center := Sim.cell_center(c)
	var n := 0
	for pc in path:
		var d := center.distance_to(Sim.cell_center(pc))
		if d <= rng and d >= min_r:
			n += 1
	return n


func act() -> void:
	var guard := 0
	while guard < 12:
		guard += 1
		# 先用刺籬拉長路線（每關最多 14 段）
		if maze and sim.nectar >= 10 and _hedge_count() < 14 and not sim.wave_active and sim.towers.size() >= 2:
			if _try_maze():
				continue
		var order := _plant_order()
		var id: String = order[picks % order.size()]
		var cost := int(Data.TOWERS[id].cost)
		# 升級：花蜜夠時有機會升級最好的植物
		var best_up: Sim.Tower = null
		var best_cov := -1
		var path := path_cells()
		for tw in sim.towers:
			if tw.id == "hedge":
				continue
			var uc := Data.upgrade_cost(tw.id, tw.level)
			if uc < 0 or uc > sim.nectar:
				continue
			var cov := _coverage(Vector2i(tw.c, tw.r), sim.tower_range(tw), path)
			if cov > best_cov:
				best_cov = cov
				best_up = tw
		if best_up and sim.towers.size() >= 6 and (picks % 3 == 2 or sim.nectar < cost):
			sim.upgrade(best_up)
			picks += 1
			continue
		if sim.nectar < cost:
			return
		var best := Vector2i(-1, -1)
		var bs := -1
		var rng := float(Data.TOWERS[id].range)
		var min_r := 60.0 if id == "mushroom" else 0.0
		for r in Data.ROWS:
			for c in Data.COLS:
				var cell := Vector2i(c, r)
				if not sim.is_buildable_tile(cell):
					continue
				var sc := _coverage(cell, rng, path, min_r)
				if sc > bs and sim.can_place(id, cell) == "":
					bs = sc
					best = cell
		if best.x < 0:
			return
		sim.place(id, best)
		picks += 1


func _hedge_count() -> int:
	var n := 0
	for t in sim.towers:
		if t.id == "hedge":
			n += 1
	return n


func _path_len() -> int:
	var total := 0
	for s in sim.spawns:
		total += sim.dist_at(s)
	return total


func _try_maze() -> bool:
	var before := _path_len()
	var best := Vector2i(-1, -1)
	var gain := 0
	var uniq := {}
	for pc in path_cells():
		uniq[pc] = true
	for pc in uniq.keys():
		var cell: Vector2i = pc
		if not sim.is_buildable_tile(cell) or sim.can_place("hedge", cell) != "":
			continue
		sim.tower_at[cell] = Sim.Tower.new()
		sim.recompute_paths()
		var after := _path_len()
		sim.tower_at.erase(cell)
		sim.recompute_paths()
		if after - before > gain:
			gain = after - before
			best = cell
	if best.x >= 0 and gain >= 2:
		sim.place("hedge", best)
		return true
	return false


static func play(level_index: int, talents := {}, maze := true, max_time := 3000.0, verbose := false) -> Dictionary:
	var s := Sim.new(level_index, talents)
	var bot := GardenBot.new(s, maze)
	var t := 0.0
	var tick := 0.0
	while not s.victory and not s.defeat and t < max_time:
		if not s.wave_active:
			bot.act()
			if verbose:
				var desc: Array = []
				for tw in s.towers:
					if tw.id != "hedge":
						desc.append("%s%d" % [tw.id, tw.level])
				print("    第%d波前 生命%d 花蜜%d 刺籬%d 路長%d %s" % [s.wave + 1, s.lives, s.nectar, bot._hedge_count(), bot._path_len(), desc])
			s.start_wave()
		tick += 0.05
		if tick >= 1.0:
			tick = 0.0
			bot.act()
		s.step(0.05)
		s.events.clear()
		t += 0.05
	return {"victory": s.victory, "lives": s.lives, "max": s.max_lives, "wave": s.wave, "time": t, "towers": s.towers.size(), "stars": s.stars() if s.victory else 0}
