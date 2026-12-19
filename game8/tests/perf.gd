extends Node
## 效能檢查：第四關後期（約 280 隻敵人＋全武器滿級），量測每幀腳本處理時間。

func _ready() -> void:
	G.test_mode = true
	if "--nodmg" in OS.get_cmdline_user_args(): G.settings["damage_numbers"] = false
	var main := preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var inf := "--inf" in OS.get_cmdline_user_args()
	G.pending_run = {"stage": 5 if inf else 4, "char": "kage", "seed": 7, "auto_test": true, "god": true, "endless": true}
	main.show_screen("run", {})
	var r: Run = main.current
	await get_tree().process_frame
	for id in (["kusari", "smoke", "wind", "beam", "thunder", "aura"] if inf else ["shuriken", "kunai", "rock", "arrow", "thunder", "aura"]):
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 5
		w["evo"] = inf
	r.passives = {"amount": 4, "area": 5, "haste": 5, "might": 5}
	r.recalc_stats()
	r.time = DB.FLOOR_TIME * 11 + 5.0 if inf else 700.0
	r.racoon_time = -1.0
	for i in 600:
		await get_tree().physics_frame
	if "--rage" in OS.get_cmdline_user_args():
		r._rage_start()
		r.rage_t = 1e6
	r.prof = [0, 0, 0, 0, 0, 0, 0]
	var worst := 0.0
	var total := 0.0
	var frames := 0
	var wall0 := Time.get_ticks_usec()
	var max_enemies := 0
	for i in 600:
		await get_tree().physics_frame
		var t: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) + Performance.get_monitor(Performance.TIME_PROCESS)
		total += t
		worst = maxf(worst, t)
		frames += 1
		max_enemies = maxi(max_enemies, r.enemies.size())
	print("PERF 實際每幀 %.2f ms" % ((Time.get_ticks_usec() - wall0) / 1000.0 / frames))
	print("PERF 敵人最多 %d，投射物 %d，節點 %d" % [max_enemies, r.projs.size(), get_tree().get_node_count()])
	var cnt := {}
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var key := n.get_class() + ("*" if n.get_script() != null else "")
		cnt[key] = int(cnt.get(key, 0)) + 1
		stack.append_array(n.get_children())
	print("PERF 節點：", cnt)
	var names := ["玩家/生成", "網格", "敵人", "投射物", "拾取物", "區域/雜項", "武器"]
	for i in 7:
		print("PERF  %s：%.2f ms" % [names[i], r.prof[i] / 1000.0 / frames])
	get_tree().quit()
