extends Node
## 自動測試：godot --headless --path . res://tests/test_runner.tscn
## 會備份並還原真實的存檔與設定檔。

var passed := 0
var failed := 0
var _backup := {}


func ok(cond: bool, name: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  ✗ ", name)


func _ready() -> void:
	Game.test_mode = true
	Game.block_nav = true
	_backup_user()
	await _run()
	_restore_user()
	print("\n測試結果：通過 %d，失敗 %d" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _backup_user() -> void:
	var paths := [Game.SETTINGS_PATH]
	for i in Game.SAVE_SLOTS:
		paths += [Game.slot_path(i), Game.slot_path(i) + ".bak"]
	for p in paths:
		if FileAccess.file_exists(p):
			_backup[p] = FileAccess.get_file_as_bytes(p)
			DirAccess.remove_absolute(p)


func _restore_user() -> void:
	for i in Game.SAVE_SLOTS:
		Game.delete_slot(i)
	for p in _backup.keys():
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_buffer(_backup[p])


func _run() -> void:
	print("== 譜面")
	_test_charts()
	print("== 存檔")
	_test_saves()
	print("== 成長與解鎖")
	_test_progress()
	print("== 場景")
	await _test_scenes()
	print("== 自動演奏（全部歌曲、全部難度）")
	await _test_autoplay()
	print("== 失敗流程")
	await _test_fail()
	print("== 長押提早放開、空按")
	await _test_hold_break()


func _test_charts() -> void:
	for s in Game.SONGS:
		var ch := Game.load_chart(s["id"])
		ok(not ch.is_empty(), "譜面存在 " + s["id"])
		ok(float(ch.get("bpm", 0)) > 0, "BPM " + s["id"])
		for d in Game.DIFFS:
			var notes: Array = ch["charts"][d]
			ok(notes.size() > 40, "音符數量 %s %s = %d" % [s["id"], d, notes.size()])
			var prev := -1.0
			var golds := 0
			var sorted := true
			var lanes_ok := true
			var parents_ok := true
			var overlap_ok := true
			var lane_end := [-1.0, -1.0, -1.0, -1.0]
			for i in notes.size():
				var n: Array = notes[i]
				if float(n[0]) < prev - 1e-6:
					sorted = false
				prev = float(n[0])
				if int(n[1]) < 0 or int(n[1]) > 3:
					lanes_ok = false
				if int(n[3]) & 1:
					golds += 1
				if int(n[3]) & 2:
					var p := int(n[4])
					if p < 0 or p >= i or not (int(notes[p][3]) & 8):
						parents_ok = false
				var l := int(n[1])
				if float(n[0]) < lane_end[l] - 1e-4:
					overlap_ok = false
				lane_end[l] = float(n[0]) + float(n[2])
			ok(sorted, "時間排序 %s %s" % [s["id"], d])
			ok(lanes_ok, "軌道範圍 %s %s" % [s["id"], d])
			ok(parents_ok, "回聲母音符 %s %s" % [s["id"], d])
			ok(overlap_ok, "同軌不重疊 %s %s" % [s["id"], d])
			var want := 1 if s["id"] in ["market", "tram", "neon", "clock", "sewer"] else 0
			ok(golds == want, "金色音叉數 %s %s = %d" % [s["id"], d, golds])
			ok(float(notes[0][0]) >= 0.9, "第一個音符不會太早 %s %s" % [s["id"], d])
		# 音檔
		for stem in ["drums", "bass", "harm", "lead"]:
			ok(ResourceLoader.exists("res://assets/audio/music/%s_%s.ogg" % [s["id"], stem]), "分軌 %s %s" % [s["id"], stem])
	var tower := Game.load_chart("tower")
	var ghosts := 0
	for n in tower["charts"]["hard"]:
		if int(n[3]) & 4:
			ghosts += 1
	ok(ghosts > 30, "緘默之塔有隱形音符 %d" % ghosts)
	var echoes := 0
	for n in Game.load_chart("neon")["charts"]["normal"]:
		if int(n[3]) & 2:
			echoes += 1
	ok(echoes >= 3, "霓虹天橋有回聲音符 %d" % echoes)
	var st := Game.make_song_stream("market")
	ok(st.stream_count == 4 and st.get_sync_stream(3) != null, "四軌同步串流")


func _test_saves() -> void:
	Game.start_new(0)
	ok(Game.slot == 0 and Game.slot_exists(0), "建立存檔")
	Game.data["crystals"] = 321
	Game.data["forks"] = ["market"]
	Game.save_slot()
	Game.save_slot()
	ok(FileAccess.file_exists(Game.slot_path(0) + ".bak"), "保留 .bak 備份")
	Game.data = {}
	ok(Game.load_slot(0), "讀取存檔")
	ok(Game.data["crystals"] == 321 and Game.data["forks"] == ["market"], "讀回內容正確")
	# 損毀：主檔壞掉時改讀 .bak
	var f := FileAccess.open(Game.slot_path(0), FileAccess.WRITE)
	f.store_string("{壞掉的檔案")
	f.close()
	ok(Game.load_slot(0) and Game.data["crystals"] == 321, "主檔損毀時讀取備份")
	# 竄改：型別錯誤的欄位
	var bad := {"crystals": "很多", "upgrades": {"shield": 99, "heal": "x"}, "songs": {"market": {"best": {"hard": 5e9}, "cleared": {"hard": true}}, "fake": {}},
		"forks": ["market", "market", "nope", 3], "skin": "unknown", "last_diff": "insane", "playtime": "abc"}
	var clean := Game.sanitize(bad)
	ok(clean["crystals"] == 0, "竄改：音晶型別")
	ok(clean["upgrades"]["shield"] == 3 and clean["upgrades"]["heal"] == 0, "竄改：升級等級夾限")
	ok(clean["songs"]["market"]["best"]["hard"] == 1000000 and not clean["songs"].has("fake"), "竄改：分數夾限、未知歌曲")
	ok(clean["forks"] == ["market"], "竄改：音叉清單")
	ok(clean["skin"] == "xiaolu" and clean["last_diff"] == "normal", "竄改：造型與難度")
	ok(typeof(clean["playtime"]) == TYPE_FLOAT, "竄改：遊玩時間")
	# 刪除
	Game.start_new(2)
	Game.delete_slot(2)
	ok(not Game.slot_exists(2) and Game.slot == -1, "刪除存檔")
	ok(Game.peek_slot(2).is_empty(), "空欄位")
	# 設定
	Game.settings["offset_ms"] = 35
	Game.save_settings()
	Game.settings["offset_ms"] = 0
	Game.load_settings()
	ok(Game.settings["offset_ms"] == 35, "設定存讀")
	var sf := FileAccess.open(Game.SETTINGS_PATH, FileAccess.WRITE)
	sf.store_string(JSON.stringify({"master": 9, "speed": -4, "keys": 77, "offset_ms": "x"}))
	sf.close()
	Game.load_settings()
	ok(Game.settings["master"] == 1.0 and Game.settings["speed"] == 1 and Game.settings["keys"] == Game.KEY_PRESETS.size() - 1, "設定夾限")
	Game.settings["offset_ms"] = 0
	Game.settings["master"] = 0.8
	Game.settings["speed"] = 5
	Game.settings["keys"] = 0
	Game.save_settings()


func _test_progress() -> void:
	Game.start_new(1)
	ok(Game.is_unlocked("tutorial") and not Game.is_unlocked("market"), "初始只開放教學")
	var r := {"song": "tutorial", "diff": "easy", "score": 950000, "rank": "S", "cleared": true, "full_combo": true, "fork": false}
	var rw := Game.record_result(r)
	ok(rw["first"] and rw["crystals"] > 0, "首次通關獎勵 %d" % rw["crystals"])
	ok(Game.is_unlocked("market") and not Game.is_unlocked("tram"), "通關解鎖下一區")
	var before: int = Game.data["crystals"]
	var fail := Game.record_result({"song": "market", "diff": "hard", "score": 400000, "rank": "F", "cleared": false, "full_combo": false, "fork": true})
	ok(fail["crystals"] > 0 and fail["crystals"] < 40 and not fail["fork"], "失敗只拿部分音晶、不給音叉")
	ok(not Game.is_cleared("market"), "失敗不算通關")
	ok(Game.data["crystals"] == before + fail["crystals"], "音晶累加")
	Game.data["crystals"] = 1000
	ok(Game.buy_upgrade("shield") and Game.max_hp() == 125.0, "購買護盾")
	ok(Game.data["crystals"] == 880, "扣款正確")
	ok(Game.buy_upgrade("revive") and not Game.buy_upgrade("revive"), "滿級無法再買")
	Game.data["crystals"] = 10
	ok(not Game.buy_upgrade("heal"), "音晶不足")
	Game.data["crystals"] = 500
	ok(Game.buy_skin("night") and Game.owns_skin("night"), "購買造型")
	Game.settings["cat_found"] = false
	ok(not Game.owns_skin("dongdong") and not Game.buy_skin("dongdong"), "隱藏角色無法購買")
	Game.settings["cat_found"] = true
	ok(Game.owns_skin("dongdong") and Game.owns_note_skin("paw"), "月亮彩蛋解鎖咚咚")
	Game.settings["cat_found"] = false
	ok(not Game.is_unlocked("musicbox"), "八音盒預設隱藏")
	Game.data["forks"] = ["market", "tram", "neon", "clock", "sewer"]
	ok(Game.is_unlocked("musicbox"), "五支音叉解鎖八音盒")
	var r2 := Game.crystal_reward(1000000, "hard", true, true, true)
	ok(r2 > Game.crystal_reward(1000000, "easy", true, true, true), "困難獎勵較多")


func _test_scenes() -> void:
	Game.start_new(0)
	for path in ["res://scenes/title.tscn", "res://scenes/map.tscn", "res://scenes/workshop.tscn", "res://scenes/result.tscn"]:
		var sc: Node = load(path).instantiate()
		add_child(sc)
		for i in 5:
			await get_tree().process_frame
		ok(is_instance_valid(sc), "場景運作 " + path)
		sc.queue_free()
		await get_tree().process_frame
	Game.set_meta("ending_kind", "ending")
	var e: Node = load("res://scenes/ending.tscn").instantiate()
	add_child(e)
	for i in 5:
		await get_tree().process_frame
	ok(is_instance_valid(e), "結局場景")
	e.queue_free()
	# 對話框跑完
	var d := DialogBox.show_lines(self, Story.LINES["intro"])
	var done := [false]
	d.finished.connect(func(): done[0] = true)
	for i in 40:
		d._advance()
		await get_tree().process_frame
		if done[0]:
			break
	ok(done[0], "對話框可逐句跑完")
	# 設定與說明視窗
	var s := SettingsPanel.open(self)
	await get_tree().process_frame
	s.get_meta("close").call()
	var h := HelpPanel.open(self)
	await get_tree().process_frame
	h.get_meta("close").call()
	var c := Calibration.open(self, func(_ms): pass)
	await get_tree().process_frame
	c.queue_free()
	ok(true, "設定／說明／校正視窗")
	await get_tree().process_frame


func _play(song: String, diff: String, miss := 0.0) -> Node:
	Game.play_song = song
	Game.play_diff = diff
	var p: Node = load("res://scenes/play.tscn").instantiate()
	add_child(p)
	p.autoplay = true
	p.autoplay_miss = miss
	var limit := 4000
	while not p.finished and not p.failed and limit > 0:
		await get_tree().process_frame
		limit -= 1
	return p


func _test_autoplay() -> void:
	Engine.time_scale = 20.0
	Engine.max_fps = 0
	Game.start_new(0)
	for s in Game.SONGS:
		for d in Game.DIFFS:
			var p := await _play(s["id"], d)
			ok(p.finished, "完成演奏 %s %s" % [s["id"], d])
			ok(p.score() == 1000000, "自動演奏滿分 %s %s = %d" % [s["id"], d, p.score()])
			ok(p.counts["miss"] == 0 and p.cancelled == 0, "無失誤 %s %s" % [s["id"], d])
			ok(Game.last_result.get("rank", "") == "S", "評價 S %s %s" % [s["id"], d])
			if s["id"] in ["market", "tram", "neon", "clock", "sewer"]:
				ok(Game.last_result.get("fork", false), "取得音叉 %s %s" % [s["id"], d])
			p.queue_free()
			await get_tree().process_frame
	ok(Game.forks_count() == 5, "五支音叉")
	ok(Game.cleared_count() == Game.SONGS.size(), "全部通關")
	ok(Game.nav_log.has("res://scenes/result.tscn"), "結束後前往結算")
	Engine.time_scale = 1.0


func _test_fail() -> void:
	Engine.time_scale = 20.0
	Game.start_new(0)
	var crystals: int = Game.data["crystals"]
	var p := await _play("tower", "hard", 0.7)
	ok(p.failed, "大量失誤會中斷")
	ok(not Game.is_cleared("tower"), "中斷不算通關")
	ok(Game.data["crystals"] >= crystals, "中斷仍有音晶")
	ok(p.cancelled >= 0 and p.counts["miss"] > 0, "失誤統計")
	p.queue_free()
	await get_tree().process_frame
	# 教學不會中斷
	var t := await _play("tutorial", "hard", 0.9)
	ok(t.finished and not t.failed, "教學不會失敗")
	t.queue_free()
	await get_tree().process_frame
	# 復活
	Game.data["upgrades"]["revive"] = 1
	var r := await _play("sewer", "hard", 0.5)
	ok(r.revive_left == 0, "第二樂章觸發")
	r.queue_free()
	await get_tree().process_frame
	Engine.time_scale = 1.0


func _test_hold_break() -> void:
	Game.start_new(0)
	Game.play_song = "market"
	Game.play_diff = "hard"
	var p: Node = load("res://scenes/play.tscn").instantiate()
	add_child(p)
	await get_tree().process_frame
	var hold := -1
	for i in p.notes.size():
		if p.notes[i]["dur"] > 0.5:
			hold = i
			break
	ok(hold >= 0, "找到長押音符")
	var n: Dictionary = p.notes[hold]
	p.started = true
	p.song_t = n["t"]
	p.judge_t = n["t"]
	# 把之前的音符都標記完成，避免干擾
	for i in hold:
		p.notes[i]["state"] = 2
	for l in 4:
		p._advance_ptr(l)
	p.press(n["lane"], n["t"] + 0.01)
	ok(n["state"] == 1 and p.counts["perfect"] == 1, "長押開始（完美）")
	p.release(n["lane"], n["t"] + 0.1)
	ok(n["state"] == 3 and p.counts["miss"] == 1 and p.counts["perfect"] == 0, "提早放開＝失誤")
	ok(p.combo == 0, "連擊中斷")
	var misses: int = p.counts["miss"]
	p.press((n["lane"] + 1) % 4, n["t"] - 5.0)
	ok(p.counts["miss"] == misses, "空按不扣分")
	# 判定窗
	ok(p.rank_of(950000) == "S" and p.rank_of(949999) == "A" and p.rank_of(10) == "D", "評價門檻")
	p.paused = false
	p._pause()
	ok(p.paused, "暫停")
	p._resume()
	ok(not p.paused and p.resume_count > 0, "繼續時倒數")
	p.queue_free()
	await get_tree().process_frame
