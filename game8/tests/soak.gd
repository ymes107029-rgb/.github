extends Node
## 長時間自動遊玩（走正常介面）：所有角色 × 關卡 × 模式，穿插衝刺、奧義、暫停、存讀檔、劇情。
## 用法：godot --headless --path game8 --fixed-fps 60 res://tests/soak.tscn
## 結束時印出「SOAK 完成」；錯誤請搜尋輸出中的 SCRIPT ERROR。

var main: Node
var actions := 0


func _ready() -> void:
	G.test_mode = true
	G._reset_meta()
	main = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var plan := []
	var i := 0
	for cid in DB.CHAR_ORDER:
		var stage: int = (i % 4) + 1
		plan.append({"char": cid, "stage": stage, "endless": i % 3 == 1, "hard": i % 4 == 2})
		i += 1
	plan.append({"char": "aoi", "stage": 5, "endless": true, "hard": false})
	plan.append({"char": "kage", "stage": 5, "endless": true, "hard": true})
	var only := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = int(a.substr(7))
	for pi in plan.size():
		if only < 0 or pi == only:
			await _one_run(plan[pi])
	# 選單畫面
	for scr in ["title", "select", "shop", "codex", "howto"]:
		main.show_screen(scr, {})
		await _frames(30)
	print("SOAK 完成：%d 局，%d 次互動" % [plan.size(), actions])
	get_tree().quit()


func _frames(n: int) -> void:
	for k in n:
		await get_tree().physics_frame


func _one_run(p: Dictionary) -> void:
	print("SOAK 開始：", p)
	G.pending_run = {"stage": p["stage"], "char": p["char"], "seed": randi(), "ai_move": true, "god": true,
		"endless": p["endless"], "hard": p["hard"]}
	main.show_screen("run", {})
	var r: Run = main.current
	await get_tree().process_frame
	r._play_story()
	await _drive(r, 3.0)
	# v1.4 新武器與保命裝也一起跑
	var nw: Array = ["kusari", "smoke", "wind", "beam"]
	var sv: Array = ["shield", "guard", "leech", "laststand"]
	var k0 := DB.CHAR_ORDER.find(p["char"]) + int(p["stage"])
	for j in 2:
		var wid: String = nw[(k0 + j) % 4]
		if r.wpn.has(wid).is_empty():
			r.add_weapon(wid)
			r.weapons[-1]["lvl"] = 5
			r.weapons[-1]["evo"] = j == 1
	r.passives[sv[k0 % 4]] = 3
	r.passives[sv[(k0 + 1) % 4]] = 7
	r.recalc_stats()
	var checkpoints := [100.0, 195.0, 232.0, 262.0, 312.0, 395.0, 474.0]
	for t in checkpoints:
		if not is_instance_valid(r) or r.over:
			break
		r.time = maxf(r.time, t)
		await _drive(r, 9.0)
		if "--verbose" in OS.get_cmdline_user_args():
			print("SOAK  t=%.1f 時間倍率 %.2f 敵 %d 首領 %s 鬼神化 %.1f 暫停 %s" % [r.time, Engine.time_scale, r.enemies.size(), str(r.boss_spawned), r.rage_t, str(get_tree().paused)])
		# 中頭目／首領：打一陣子後擊殺
		if is_instance_valid(r) and r.boss and is_instance_valid(r.boss) and not r.boss.dead:
			await _drive(r, 4.0)
			if is_instance_valid(r.boss) and not r.boss.dead:
				r.damage_enemy(r.boss, 99999999.0, r.boss.position, 0.0, "soak")
			await _drive(r, 2.0)
	# 確保最終首領出現並擊破
	for k in 8:
		if not is_instance_valid(r) or r.over or r.bosses_killed > 0:
			break
		if r.boss and is_instance_valid(r.boss) and not r.boss.dead and not r.boss.is_mid:
			await _drive(r, 3.0)
			if is_instance_valid(r.boss) and not r.boss.dead:
				r.damage_enemy(r.boss, 99999999.0, r.boss.position, 0.0, "soak")
		await _drive(r, 2.0)
	print("SOAK 首領：擊破 %d 結束 %s" % [r.bosses_killed if is_instance_valid(r) else -1, r.over if is_instance_valid(r) else true])
	# 存檔→讀檔
	if is_instance_valid(r) and not r.over:
		r.save_and_quit()
		await get_tree().create_timer(1.0).timeout
		G.pending_run = {"resume": G.load_run(), "ai_move": true, "god": true}
		main.show_screen("run", {})
		r = main.current
		await _drive(r, 4.0)
	if p["endless"] and is_instance_valid(r) and not r.over:
		r.time = maxf(r.time, r.next_boss_t - 1.0)
		await _drive(r, 8.0)
		r.time = 905.0
		await _drive(r, 3.0)
	# 最後：讓玩家倒下，走結算畫面
	if is_instance_valid(r) and not r.over:
		r.test_god = false
		r.revives_left = 0
		r.player.invuln = 0.0
		r.shield_charges = 0
		r.laststand_cd = 9999.0
		r.hurt_player(99999.0, r.player.position)
		# 等結算畫面出現（期間若有升級介面就解除暫停）
		for w in 300:
			if r.victory or r.overlay_layer.get_children().any(func(c: Node) -> bool: return c.get_script().resource_path.get_file() == "result_ui.gd"):
				break
			get_tree().paused = false
			await get_tree().create_timer(0.02).timeout
	print("SOAK 結束：等級 %d 擊殺 %d 時間 %.0f 連斬最高 %d 勝利 %s" % [r.level, r.kills, r.time, r.best_combo, r.victory])
	main.show_screen("title", {})
	await _frames(10)


func _drive(r: Run, seconds: float) -> void:
	var frames := int(seconds * 60.0)
	for k in frames:
		if not is_instance_valid(r) or r.over:
			return
		# 處理介面
		for c in r.overlay_layer.get_children():
			if c.is_queued_for_deletion():
				continue
			var sp: String = c.get_script().resource_path.get_file()
			if sp == "levelup_ui.gd" and float(c.get("grace")) <= 0.0 and not bool(c.get("done")):
				if randf() < 0.1 and r.rerolls_left > 0:
					c.call("_reroll")
				c.call("_choose", randi() % (c.get("opts") as Array).size())
				actions += 1
			elif sp == "chest_ui.gd" and float(c.get("grace")) <= 0.0:
				c.call("_close")
				actions += 1
			elif sp == "dialog_ui.gd" and k % 20 == 0:
				c.call("_advance")
				actions += 1
			elif sp == "pause_ui.gd" and k % 30 == 0:
				c.call("_resume")
				actions += 1
		if not get_tree().paused:
			var roll := randf()
			if roll < 0.01:
				r.try_dash()
				actions += 1
			elif roll < 0.013:
				r.ult = 100.0
				r.try_ult()
				actions += 1
			elif roll < 0.0175:
				r.try_parade()
				actions += 1
			elif roll < 0.019:
				if r.allies.size() < 3:
					r.recruit(String(DB.STAGES[r.stage]["enemies"][randi() % 3][0]), 1 + int(randf() < 0.2))
				actions += 1
			elif roll < 0.0205:
				r.open_pause()
				actions += 1
		await get_tree().physics_frame
