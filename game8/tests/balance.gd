extends Node
## 平衡檢查：AI 自動走位、不無敵，看各關能撐多久（升級隨機選）。

var main: Node


func _ready() -> void:
	G.test_mode = true
	G._reset_meta()
	main = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var stage := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 1
	G.pending_run = {"stage": stage, "char": "aoi", "seed": 77, "auto_test": true}
	main.show_screen("run", {})
	var r: Run = main.current
	var f := 0
	while is_instance_valid(r) and not r.over and f < 60 * (1800 if stage == 5 else 560):
		await get_tree().physics_frame
		f += 1
		if r.boss and is_instance_valid(r.boss) and not r.boss.is_mid and f % 600 == 0:
			print("BAL 首領血量 %.0f/%.0f" % [r.boss.hp, r.boss.max_hp])
	print("BAL 樓層 %d　" % r.floor_n if stage == 5 else "", "BAL 關卡 %d：時間 %.0f 等級 %d 擊殺 %d 首領擊破 %d 死亡 %s 武器 %s" % [stage, r.time, r.level, r.kills, r.bosses_killed, r.player.dead, str(r.weapons.map(func(w): return "%s%d" % [w["id"], w["lvl"]]))])
	get_tree().quit()
