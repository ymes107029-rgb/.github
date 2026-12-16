extends Node
## 截圖工具（需要顯示環境，例如 xvfb-run）。輸出到 user://shots/ 或參數指定的資料夾。

var out_dir := "/tmp/shots"

func _ready() -> void:
	var dummy := Node.new()
	get_tree().root.add_child.call_deferred(dummy)
	await get_tree().process_frame
	get_tree().current_scene = dummy
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(out_dir)
	var backup := TestUserBackup.backup()
	Game.start_new_game(2)
	Game.data["gold_ink"] = false
	await shot_scene("res://scenes/main_menu.tscn", "00_menu", 150)
	await shot_scene("res://scenes/map.tscn", "01_map", 40)
	await shot_scene("res://scenes/prologue.tscn", "02_prologue", 200)
	var spots := {
		0: [[3, 13], [33, 12], [52, 13], [96, 13], [118, 4], [163, 13]],
		1: [[3, 15], [30, 12], [53, 8], [66, 7], [100, 15], [130, 6], [175, 15]],
		2: [[3, 17], [30, 16], [62, 16], [90, 15], [103, 5], [140, 15], [170, 12]],
		3: [[4, 13], [40, 12], [90, 11], [116, 13], [140, 13]],
		4: [[3, 13], [40, 6], [100, 13], [115, 13]],
	}
	for lv in spots:
		Game.pending_level = lv
		Game.pending_checkpoint = -1
		get_tree().change_scene_to_file("res://scenes/level.tscn")
		await frames(10)
		var level = get_tree().current_scene
		var i := 0
		for s in spots[lv]:
			get_tree().paused = false
			level.player.hearts = 99
			level.player.dead = false
			level.player.global_position = Vector2((s[0] + 0.5) * 40, (s[1] + 0.5) * 40)
			level.player.velocity = Vector2.ZERO
			level.camera.global_position = level.player.global_position
			level.camera.reset_smoothing()
			if lv == 3 and level.devourer:
				level.devourer.x = level.player.global_position.x - 500
				level.devourer.active = true
			await frames(50)
			if i == 1:
				# 畫一筆
				var b = level.brush
				var st: Vector2 = level.player.global_position + Vector2(40, 30)
				b.test_mouse = st
				Input.action_press("draw")
				await frames(2)
				for k in 16:
					b.test_mouse = st + Vector2(k * 14, -k * 4)
					await frames(1)
				Input.action_release("draw")
				b.test_mouse = st + Vector2(200, -80)
				Input.action_press("slash")
				await frames(3)
				Input.action_release("slash")
				b.test_mouse = null
				await frames(2)
			await snap("lv%d_%d" % [lv, i])
			i += 1
		if lv == 0 or lv == 2:
			# 特效展示：打擊墨環、火花、閃光、飄字、標題、受傷紅暈
			var pp: Vector2 = level.player.global_position
			level.splats.ring(pp + Vector2(90, -10), 70.0, Color(0.08, 0.07, 0.09), 7.0, 0.4)
			level.splats.sparks(pp + Vector2(90, -10), 14, Color(0.72, 0.15, 0.12), 520.0)
			level.splats.glint(pp + Vector2(-60, -40), Color(1, 0.95, 0.75), 26.0, 4)
			level.splats.float_text(pp + Vector2(0, -50), "+1 ×3", Color(0.1, 0.09, 0.11), 22)
			level.splats.dust(pp + Vector2(0, 26), 6, 1.2)
			level.hud.banner("獲得印章「竹」", "本卷印章 1 / 3　　全部 1 / 12")
			if lv == 2:
				level.player.hearts = 1
				level.screen_fx.hurt_pulse()
			await frames(10)
			await snap("lv%d_fx" % lv)
			level.player.hearts = 99
		if lv == 3:
			level.player.global_position = Vector2(level.arena_gate_x + 160, level.boss.floor_y - 30)
			level.player.invuln = 999
			if level.devourer:
				level.devourer.finish()
			await frames(500)
			print("boss state ", level.boss.state, " player ", level.player.global_position, " dead ", level.player.dead, " started ", level.boss_started)
			await snap("lv3_boss_a")
			level.boss.hp = 4
			await frames(300)
			await snap("lv3_boss_b")
		if lv == 1:
			for n in level.world.get_children():
				if n is Props.Npc:
					level.player.global_position = n.global_position + Vector2(-40, -30)
					await frames(30)
					level.talk_to(n)
					await frames(60)
					await snap("lv1_dialogue")
					break
	Game.ending_type = "true"
	get_tree().change_scene_to_file("res://scenes/ending.tscn")
	await frames(60)
	get_tree().current_scene._finish()
	await frames(60)
	await snap("09_ending")
	TestUserBackup.restore(backup)
	get_tree().quit()

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot_scene(path: String, name: String, wait: int) -> void:
	get_tree().change_scene_to_file(path)
	await frames(wait)
	await snap(name)

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir + "/" + name + ".png")
	print("shot ", name)
