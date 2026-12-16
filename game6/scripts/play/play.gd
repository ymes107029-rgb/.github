extends Control
## 演奏核心：四軌分軌同步播放、判定、長押、回聲音符、隱形音符、生命、分數、特效。

const LANES := 4
const LANE_W := 100.0
const X0 := 440.0
const JUDGE_Y := 610.0
const TOP_Y := -30.0
const PREROLL := 2.2
const W_PERFECT := 0.045
const W_GREAT := 0.090
const W_GOOD := 0.135
const GRADE_NAMES := {"perfect": "完美", "great": "很好", "good": "不錯", "miss": "失誤"}
const GRADE_COLORS := {"perfect": Color("ffe27a"), "great": Color("8fd3ff"), "good": Color("a0ffa0"), "miss": Color("ff8080")}
const GRADE_W := {"perfect": 1.0, "great": 0.7, "good": 0.35, "miss": 0.0}

const THEMES := {
	"tutorial": ["0a1030", "203a6a", "8fd3ff", ""],
	"market": ["1d2350", "e07a5a", "ffb35c", ""],
	"tram": ["0b1430", "2c3e66", "6fa8ff", "rain"],
	"neon": ["12051f", "3a0b4a", "ff5bd1", "beams"],
	"clock": ["0d0b24", "4a3a20", "ffd35b", ""],
	"sewer": ["031014", "0b3a3a", "3fe0c5", "fog"],
	"tower": ["05030c", "221437", "c9b6ff", "fog"],
	"musicbox": ["0a0a2e", "3a2a6e", "fff3b0", "beams"],
}

var song_id := ""
var diff := ""
var info := {}
var chart := {}
var bpm := 120.0
var beat := 0.5
var offset := 1.0
var length := 60.0
var sections := []
var notes := []            ## 每個音符：Dictionary
var lane_idx := [[], [], [], []]
var lane_ptr := [0, 0, 0, 0]
var holding := [-1, -1, -1, -1]
var lane_down := [false, false, false, false]
var lane_flash := [0.0, 0.0, 0.0, 0.0]
var stem_db := [0.0, 0.0, 0.0, 0.0]
var stem_mute_until := [-99.0, -99.0, -99.0, -99.0]

var song_t := -PREROLL
var judge_t := -PREROLL
var started := false
var paused := false
var finished := false
var failed := false
var resume_count := 0.0
var _frame_us := 0
var _mouse_lane := -1

var counts := {"perfect": 0, "great": 0, "good": 0, "miss": 0}
var combo := 0
var max_combo := 0
var acc := 0.0
var cancelled := 0
var hp := 100.0
var hp_max := 100.0
var revive_left := 0
var fork_got := false
var approach := 1.4
var great_w := W_GREAT
var good_w := W_GOOD
var autoplay := false
var autoplay_miss := 0.0   ## 測試用：自動演奏故意漏掉的機率

var player: AudioStreamPlayer
var stream: AudioStreamSynchronized
var bg: CityBG
var hero: Hero
var stage: Control
var _modal: Control
var _bursts := []
var _parts := []
var fx: Control             ## 加亮（ADD 混色）光效層
var overlay: Control        ## 畫面暈影、閃光
var _shake := 0.0
var _flash := Color(1, 1, 1, 0)
var _miss_glow := 0.0
var _rays := []             ## [位置, 時間, 顏色]
var _waves := []            ## 全畫面環形波 [位置, 時間, 顏色]
var _combo_pop := 0.0
var _beat_zoom := 0.0
var _lane_energy := [0.0, 0.0, 0.0, 0.0]
var _popup := ["", Color.WHITE, 0.0]
var _banner := ["", 0.0]
var _last_beat := -1
var _section := ""
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _note_skin := "default"
var _fx := 2


func _ready() -> void:
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	song_id = Game.play_song
	diff = Game.play_diff
	info = Game.song_info(song_id)
	chart = Game.load_chart(song_id)
	bpm = float(chart.get("bpm", 120))
	beat = 60.0 / bpm
	offset = float(chart.get("offset", 1.0))
	length = float(chart.get("length", 60.0))
	sections = chart.get("sections", [])
	_fx = int(Game.settings.get("effects", 2))
	_note_skin = Game.data.get("note_skin", "default")
	approach = 1.9 - 0.13 * (int(Game.settings.get("speed", 5)) - 1)
	great_w = W_GREAT + 0.012 * Game.up_level("lenient")
	good_w = W_GOOD + 0.012 * Game.up_level("lenient")
	hp_max = Game.max_hp()
	hp = hp_max
	revive_left = 1 if Game.up_level("revive") > 0 else 0
	_build_notes()
	# 背景
	bg = CityBG.new()
	var th: Array = THEMES.get(song_id, THEMES["tutorial"])
	bg.sky_top = Color(th[0])
	bg.sky_bottom = Color(th[1])
	bg.accent = Color(th[2])
	bg.rain = th[3] == "rain"
	bg.beams = th[3] == "beams"
	bg.fog = 1.0 if th[3] == "fog" else 0.0
	bg.seed_value = hash(song_id) % 1000
	bg.light = 0.1
	bg.moon_pos = Vector2(1120, 110)
	add_child(bg)
	hero = Hero.new()
	hero.position = Vector2(250, 640)
	hero.scale = Vector2(1.25, 1.25)
	hero.skin = Game.data.get("skin", "xiaolu")
	add_child(hero)
	stage = Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.draw.connect(_draw_stage)
	stage.pivot_offset = Vector2(640, 360)
	add_child(stage)
	fx = Control.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = add_mat
	fx.pivot_offset = Vector2(640, 360)
	fx.draw.connect(_draw_fx)
	add_child(fx)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	# 音樂
	stream = Game.make_song_stream(song_id)
	player = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "Music"
	add_child(player)
	_banner = ["%s　%s" % [info.get("title", ""), Game.DIFF_NAMES.get(diff, "")], 3.0]
	_frame_us = Time.get_ticks_usec()


func _build_notes() -> void:
	var raw: Array = chart.get("charts", {}).get(diff, [])
	notes.clear()
	for i in raw.size():
		var r: Array = raw[i]
		var flags := int(r[3])
		notes.append({
			"t": float(r[0]), "lane": int(r[1]), "dur": float(r[2]), "flags": flags, "parent": int(r[4]),
			"state": 0, "grade": "", "hidden": (flags & 2) != 0, "appear": 0.0, "i": i,
		})
	for i in notes.size():
		lane_idx[notes[i]["lane"]].append(i)


# ------------------------------------------------------------ 時鐘
func _process(delta: float) -> void:
	_t += delta
	_frame_us = Time.get_ticks_usec()
	if paused:
		_update_effects(delta)
		_redraw()
		return
	if resume_count > 0:
		var before := ceili(resume_count / (beat if beat < 0.6 else 0.5))
		resume_count -= delta
		var after := ceili(resume_count / (beat if beat < 0.6 else 0.5))
		if after != before and after > 0:
			Audio.play("count")
		if resume_count <= 0:
			Audio.play("go")
			player.stream_paused = false
		_update_effects(delta)
		_redraw()
		return
	if not started:
		song_t += delta
		if song_t >= 0.0:
			started = true
			song_t = 0.0
			player.play(0.0)
	else:
		song_t += delta
		if not Game.test_mode and player.playing:
			var at := player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
			if absf(at - song_t) > 0.08:
				song_t = at
			else:
				song_t = lerpf(song_t, at, 0.12)
	judge_t = song_t - float(Game.settings.get("offset_ms", 0)) / 1000.0
	if not failed and not finished:
		if autoplay:
			_autoplay()
		_update_holds()
		_update_misses()
		_update_stems(delta)
		_update_beat()
		bg.light = lerpf(bg.light, 0.08 + 0.92 * restoration(), delta * 3.0)
		if song_t > length + 0.6 and _all_done():
			_finish()
	_update_effects(delta)
	_redraw()


func _redraw() -> void:
	# 畫面震動與節拍縮放
	var off := Vector2.ZERO
	if _shake > 0 and _fx > 0:
		off = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 14.0
	position = off
	var z := 1.0 + _beat_zoom * (0.014 if _fx == 2 else 0.006)
	stage.scale = Vector2(z, z)
	fx.scale = stage.scale
	stage.queue_redraw()
	fx.queue_redraw()
	overlay.queue_redraw()


func _now_judge() -> float:
	return judge_t + float(Time.get_ticks_usec() - _frame_us) / 1000000.0 if started else judge_t


func _update_beat() -> void:
	var b := floori((song_t - offset) / beat)
	var ph := fposmod((song_t - offset) / beat, 1.0)
	hero.beat_phase = ph if song_t > offset else 0.0
	if b != _last_beat and song_t >= offset:
		_last_beat = b
		if _fx > 0:
			bg.pulse = 1.0 if b % 4 == 0 else 0.5
			if _section in ["chorus", "listen"] or combo >= 50:
				_beat_zoom = 1.0 if b % 2 == 0 else 0.6
			if b % 4 == 0 and combo >= 30:
				bg.spawn_note()
	var sec := ""
	for s in sections:
		if song_t >= float(s[0]):
			sec = s[1]
	if sec != _section:
		_section = sec
		if sec == "listen":
			_banner = ["聆聽段落——用耳朵感受節奏！", 2.5]
		elif sec == "chorus" and _fx > 0:
			_flash = Color(bg.accent, 0.35)
			_waves.append([Vector2(640, JUDGE_Y), 0.0, bg.accent])
			for i in 30:
				_spawn_part(Vector2(randf_range(X0, X0 + LANE_W * 4), JUDGE_Y), Vector2(randf_range(-160, 160), randf_range(-520, -200)), Color(bg.accent, 0.9), 1.2)


func _all_done() -> bool:
	for n in notes:
		if n["state"] == 0 or n["state"] == 1:
			return false
	return true


# ------------------------------------------------------------ 輸入
func _input(e: InputEvent) -> void:
	if finished or failed:
		return
	if e is InputEventKey and not e.echo:
		if e.pressed and (e.keycode == KEY_ESCAPE or e.keycode == KEY_P):
			if paused:
				if not _close_sub_panel():
					_resume()
			else:
				_pause()
			get_viewport().set_input_as_handled()
			return
		if paused:
			if e.pressed and e.keycode == KEY_R:
				_retry()
			return
		var keys := Game.lane_keys()
		for l in LANES:
			if e.physical_keycode == keys[l] or (e.physical_keycode == 0 and e.keycode == keys[l]):
				if e.pressed:
					press(l, _now_judge())
				else:
					release(l, _now_judge())
				get_viewport().set_input_as_handled()
				return
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not paused and resume_count <= 0:
		var lane := int(floor((e.position.x - X0) / LANE_W))
		if e.pressed and lane >= 0 and lane < LANES and e.position.y > 80:
			_mouse_lane = lane
			press(lane, _now_judge())
		elif not e.pressed and _mouse_lane >= 0:
			release(_mouse_lane, _now_judge())
			_mouse_lane = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and started and not paused and not finished and not failed and not Game.test_mode:
		_pause()


func press(lane: int, t: float) -> void:
	if paused or resume_count > 0:
		return
	lane_down[lane] = true
	lane_flash[lane] = 1.0
	if Game.settings.get("hitsound", true):
		Audio.play("tick", 1.0 + lane * 0.08, -8.0)
	var idx: Array = lane_idx[lane]
	for k in range(lane_ptr[lane], idx.size()):
		var n: Dictionary = notes[idx[k]]
		if n["state"] != 0:
			continue
		if n["hidden"]:
			continue
		var dt: float = t - n["t"]
		if dt < -good_w:
			break
		if absf(dt) <= good_w:
			_judge(idx[k], dt)
		break


func release(lane: int, t: float) -> void:
	lane_down[lane] = false
	var i: int = holding[lane]
	if i < 0:
		return
	var n: Dictionary = notes[i]
	holding[lane] = -1
	if t >= n["t"] + n["dur"] - 0.16:
		_complete_hold(i)
	else:
		# 長押提早放開：視為失誤
		counts[n["grade"]] -= 1
		acc -= GRADE_W[n["grade"]]
		n["state"] = 3
		_on_miss(n, "斷了！")


func _judge(i: int, dt: float) -> void:
	var n: Dictionary = notes[i]
	var ad := absf(dt)
	var g := "good"
	if ad <= W_PERFECT:
		g = "perfect"
	elif ad <= great_w:
		g = "great"
	n["grade"] = g
	if n["dur"] > 0:
		n["state"] = 1
		holding[n["lane"]] = i
	else:
		n["state"] = 2
	counts[g] += 1
	acc += GRADE_W[g]
	combo += 1
	max_combo = maxi(max_combo, combo)
	if g == "perfect":
		hp = minf(hp_max, hp + 0.8)
	elif g == "great":
		hp = minf(hp_max, hp + 0.4)
	_combo_pop = 1.0
	_lane_energy[n["lane"]] = 1.0
	bg.levels[n["lane"]] = 1.0
	if combo % 50 == 0:
		Audio.play("combo")
		_flash = Color(1, 0.95, 0.8, 0.28)
		_waves.append([Vector2(X0 + LANE_W * 2, JUDGE_Y), 0.0, Color("ffe27a")])
		_shake = maxf(_shake, 0.25)
		bg.shooting_star()
		var heal := 4.0 * Game.up_level("heal")
		if heal > 0:
			hp = minf(hp_max, hp + heal)
		_banner = ["%d 連擊！" % combo, 1.2]
	stem_mute_until[n["lane"]] = -99.0
	var x: float = X0 + LANE_W * (n["lane"] + 0.5)
	_popup = [GRADE_NAMES[g] + ("" if g == "perfect" else ("　早" if dt < 0 else "　晚")), GRADE_COLORS[g], 0.5]
	_bursts.append([Vector2(x, JUDGE_Y), 0.0, Game.LANE_COLORS[n["lane"]], g])
	if _fx > 0:
		var lc: Color = Game.LANE_COLORS[n["lane"]]
		_rays.append([Vector2(x, JUDGE_Y), 0.0, lc.lerp(Color.WHITE, 0.3 if g == "perfect" else 0.0), 1.0 if g == "perfect" else 0.6])
		for k in (14 if g == "perfect" else 6) * (1 if _fx == 1 else 2) / 2:
			var ang := randf_range(-PI * 0.95, -PI * 0.05)
			var sp := randf_range(180, 520)
			_spawn_part(Vector2(x, JUDGE_Y), Vector2(cos(ang), sin(ang)) * sp, lc.lerp(Color.WHITE, randf() * 0.4), randf_range(0.35, 0.7), randi() % 3)
	hero.joy = 1.0
	hero.swing = 1.0
	if (n["flags"] & 8) != 0:
		for c in notes:
			if c["parent"] == i:
				c["hidden"] = false
				c["appear"] = 1.0
	if (n["flags"] & 1) != 0:
		if g == "perfect":
			fork_got = true
			Audio.play("fork")
			_banner = ["取得「失落音叉」！", 2.5]
			for k in 40:
				_spawn_part(Vector2(x, JUDGE_Y), Vector2(randf_range(-260, 260), randf_range(-600, -100)), Color("ffe27a"), 1.4, 2)
			_flash = Color(1, 0.9, 0.5, 0.45)
			_waves.append([Vector2(x, JUDGE_Y), 0.0, Color("ffe27a")])
			_shake = maxf(_shake, 0.4)
		else:
			_banner = ["音叉的光芒消失了……（需要「完美」）", 2.0]
	_advance_ptr(n["lane"])


func _complete_hold(i: int) -> void:
	var n: Dictionary = notes[i]
	n["state"] = 2
	var x: float = X0 + LANE_W * (n["lane"] + 0.5)
	_bursts.append([Vector2(x, JUDGE_Y), 0.0, Game.LANE_COLORS[n["lane"]], "perfect"])
	if _fx > 0:
		_rays.append([Vector2(x, JUDGE_Y), 0.0, Game.LANE_COLORS[n["lane"]].lerp(Color.WHITE, 0.4), 1.3])
		for k in 12:
			_spawn_part(Vector2(x, JUDGE_Y), Vector2(randf_range(-220, 220), randf_range(-520, -160)), Game.LANE_COLORS[n["lane"]], 0.7, 2)
	_advance_ptr(n["lane"])


func _on_miss(n: Dictionary, text := "失誤") -> void:
	counts["miss"] += 1
	combo = 0
	var dmg: float = {"easy": 6.0, "normal": 8.0, "hard": 10.0}.get(diff, 8.0)
	if info.get("boss", false):
		dmg *= 1.25
	hp -= dmg
	if info.get("tutorial", false):
		hp = maxf(hp, 1.0)
	stem_mute_until[n["lane"]] = song_t + beat * 1.5
	_popup = [text, GRADE_COLORS["miss"], 0.5]
	hero.hurt = 1.0
	_miss_glow = 1.0
	_shake = maxf(_shake, 0.45)
	bg.levels[n["lane"]] = 0.0
	Audio.play("miss", 1.0, -6.0)
	var my: int = n["i"]
	if (n["flags"] & 8) != 0:
		for c in notes:
			if c["parent"] == my and c["state"] == 0:
				c["state"] = 4
				cancelled += 1
	if hp <= 0:
		if revive_left > 0:
			revive_left -= 1
			hp = 40.0
			_banner = ["第二樂章！生命回復了！", 2.0]
			Audio.play("unlock")
		else:
			_fail()
	_advance_ptr(n["lane"])


func _advance_ptr(lane: int) -> void:
	var idx: Array = lane_idx[lane]
	while lane_ptr[lane] < idx.size() and notes[idx[lane_ptr[lane]]]["state"] >= 2:
		lane_ptr[lane] += 1


func _update_holds() -> void:
	for l in LANES:
		var i: int = holding[l]
		if i < 0:
			continue
		var n: Dictionary = notes[i]
		if judge_t >= n["t"] + n["dur"]:
			holding[l] = -1
			_complete_hold(i)
		elif _fx > 0 and randf() < 0.5:
			_spawn_part(Vector2(X0 + LANE_W * (l + 0.5) + randf_range(-30, 30), JUDGE_Y), Vector2(randf_range(-30, 30), randf_range(-260, -120)), Game.LANE_COLORS[l], 0.4, 1)
			_lane_energy[l] = maxf(_lane_energy[l], 0.7)
			bg.levels[l] = maxf(bg.levels[l], 0.8)


func _update_misses() -> void:
	for l in LANES:
		var idx: Array = lane_idx[l]
		for k in range(lane_ptr[l], idx.size()):
			var n: Dictionary = notes[idx[k]]
			if n["t"] > judge_t:
				break
			if n["state"] == 0 and not n["hidden"] and judge_t > n["t"] + good_w:
				n["state"] = 3
				_on_miss(n)
				if failed:
					return
			elif n["state"] == 0 and n["hidden"] and judge_t > n["t"] + good_w:
				n["state"] = 4
				cancelled += 1
		_advance_ptr(l)


func _update_stems(delta: float) -> void:
	for l in LANES:
		var target := -26.0 if song_t < stem_mute_until[l] else 0.0
		var speed := 400.0 if target < stem_db[l] else 70.0
		stem_db[l] = move_toward(stem_db[l], target, speed * delta)
		stream.set_sync_stream_volume(l, stem_db[l])


func _autoplay() -> void:
	for l in LANES:
		var idx: Array = lane_idx[l]
		for k in range(lane_ptr[l], idx.size()):
			var n: Dictionary = notes[idx[k]]
			if n["t"] > judge_t:
				break
			if n["state"] == 0 and not n["hidden"]:
				if autoplay_miss > 0 and _rng.randf() < autoplay_miss:
					n["state"] = 3
					_on_miss(n)
					if failed:
						return
					continue
				_judge(idx[k], 0.0)
				break
		var h: int = holding[l]
		if h >= 0 and judge_t >= notes[h]["t"] + notes[h]["dur"] - 0.05:
			release(l, judge_t + 0.06)


# ------------------------------------------------------------ 分數
func effective_total() -> int:
	return maxi(1, notes.size() - cancelled)


func score() -> int:
	var n := float(effective_total())
	return clampi(int(floor(900000.0 * acc / n + 100000.0 * max_combo / n)), 0, 1000000)


func restoration() -> float:
	return clampf(acc / effective_total(), 0.0, 1.0)


static func rank_of(s: int) -> String:
	if s >= 950000:
		return "S"
	if s >= 900000:
		return "A"
	if s >= 800000:
		return "B"
	if s >= 700000:
		return "C"
	return "D"


func result_dict(cleared: bool) -> Dictionary:
	var s := score()
	return {
		"song": song_id, "diff": diff, "score": s, "rank": rank_of(s) if cleared else "F", "cleared": cleared,
		"counts": counts.duplicate(), "max_combo": max_combo, "total": effective_total(),
		"full_combo": cleared and counts["miss"] == 0, "fork": fork_got and cleared,
		"accuracy": acc / effective_total(),
	}


func _finish() -> void:
	finished = true
	var r := result_dict(true)
	r["reward"] = Game.record_result(r)
	Game.last_result = r
	Audio.play("clear")
	await get_tree().create_timer(0.8 if not Game.test_mode else 0.01).timeout
	Game.goto("res://scenes/result.tscn")


func _fail() -> void:
	if failed:
		return
	failed = true
	hp = 0
	var r := result_dict(false)
	r["reward"] = Game.record_result(r)
	Game.last_result = r
	Audio.play("fail")
	var tw := create_tween()
	tw.tween_property(player, "pitch_scale", 0.3, 1.4)
	tw.parallel().tween_property(player, "volume_db", -40.0, 1.4)
	tw.tween_callback(player.stop)
	if Game.test_mode:
		return
	await get_tree().create_timer(1.0).timeout
	var m := UI.modal(self, "樂曲中斷了……", 560)
	_modal = m[0]
	var vb: VBoxContainer = m[1]
	vb.add_child(UI.label("城市又暗了下來。再試一次吧！", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label("進度 %d%%　｜　最高連擊 %d　｜　獲得音晶 %d" % [int(clampf(song_t / length, 0, 1) * 100), max_combo, r["reward"]["crystals"]], 18, Color("8fd3ff"), HORIZONTAL_ALIGNMENT_CENTER))
	var b := UI.button("重新開始", _retry)
	vb.add_child(b)
	vb.add_child(UI.button("返回城市地圖", _to_map))
	b.grab_focus.call_deferred()


# ------------------------------------------------------------ 暫停
func _pause() -> void:
	if paused or finished or failed:
		return
	paused = true
	resume_count = 0
	player.stream_paused = true
	Audio.play("pause")
	for l in LANES:
		if holding[l] >= 0:
			release(l, judge_t)
		lane_down[l] = false
	var m := UI.modal(self, "暫停", 460)
	_modal = m[0]
	var vb: VBoxContainer = m[1]
	vb.add_child(UI.label("%s（%s）" % [info.get("title", ""), Game.DIFF_NAMES.get(diff, "")], 20, Color("8fd3ff"), HORIZONTAL_ALIGNMENT_CENTER))
	var b := UI.button("繼續演奏", _resume)
	vb.add_child(b)
	vb.add_child(UI.button("重新開始（R）", _retry))
	vb.add_child(UI.button("設定", func():
		var s := SettingsPanel.open(self)
		s.tree_exited.connect(func():
			_fx = int(Game.settings.get("effects", 2))
			approach = 1.9 - 0.13 * (int(Game.settings.get("speed", 5)) - 1)
			if is_instance_valid(b):
				b.grab_focus())))
	vb.add_child(UI.button("返回城市地圖", _to_map))
	b.grab_focus.call_deferred()


## 暫停時若開著設定或校正視窗，Esc 先關閉它
func _close_sub_panel() -> bool:
	for c in get_children():
		if c is ColorRect and c != _modal and c.has_meta("close"):
			for sub in c.get_children():
				if sub is Calibration:
					sub.queue_free()
					return true
			c.get_meta("close").call()
			return true
	return false


func _resume() -> void:
	if not paused:
		return
	if is_instance_valid(_modal):
		_modal.queue_free()
	_modal = null
	paused = false
	if started:
		resume_count = 1.5
	Audio.play("click")


func _retry() -> void:
	player.stop()
	Game.goto("res://scenes/play.tscn")


func _to_map() -> void:
	player.stop()
	Game.goto("res://scenes/map.tscn")


# ------------------------------------------------------------ 特效
## 粒子種類：0 圓點、1 光痕（沿速度拉長）、2 星形
func _spawn_part(p: Vector2, v: Vector2, c: Color, life: float, kind := 0) -> void:
	if _parts.size() > 500:
		return
	_parts.append([p, v, life, life, c, kind, randf() * TAU])


func _update_effects(delta: float) -> void:
	for l in LANES:
		lane_flash[l] = maxf(0.0, lane_flash[l] - delta * 5.0)
	for b in _bursts:
		b[1] += delta
	_bursts = _bursts.filter(func(b): return b[1] < 0.45)
	for p in _parts:
		p[1] += Vector2(0, 520) * delta
		p[0] += p[1] * delta
		p[2] -= delta
	_parts = _parts.filter(func(p): return p[2] > 0)
	_popup[2] = maxf(0.0, _popup[2] - delta)
	_shake = maxf(0.0, _shake - delta * 2.2)
	_flash.a = maxf(0.0, _flash.a - delta * 1.6)
	_miss_glow = maxf(0.0, _miss_glow - delta * 2.0)
	_combo_pop = maxf(0.0, _combo_pop - delta * 6.0)
	_beat_zoom = maxf(0.0, _beat_zoom - delta * 5.0)
	for l in LANES:
		_lane_energy[l] = maxf(0.0, _lane_energy[l] - delta * 2.5)
	for r in _rays:
		r[1] += delta
	_rays = _rays.filter(func(r): return r[1] < 0.35)
	for w in _waves:
		w[1] += delta
	_waves = _waves.filter(func(w): return w[1] < 0.9)
	_banner[1] = maxf(0.0, _banner[1] - delta)
	for n in notes:
		if n["appear"] > 0:
			n["appear"] = maxf(0.0, n["appear"] - delta * 4)


# ------------------------------------------------------------ 繪製
func note_y(t: float) -> float:
	return JUDGE_Y - (t - judge_t) / approach * (JUDGE_Y - TOP_Y)


func _draw_stage() -> void:
	var font := get_theme_default_font()
	var listen := _section == "listen"
	# 軌道底
	stage.draw_rect(Rect2(X0 - 8, -10, LANE_W * 4 + 16, 740), Color(0.02, 0.02, 0.08, 0.72))
	for l in LANES:
		var x := X0 + LANE_W * l
		var c: Color = Game.LANE_COLORS[l]
		var muted: bool = song_t < stem_mute_until[l]
		stage.draw_rect(Rect2(x, -10, LANE_W, 740), Color(c, 0.05 if not muted else 0.0))
		if lane_down[l] or lane_flash[l] > 0:
			var a: float = 0.25 if lane_down[l] else lane_flash[l] * 0.25
			stage.draw_polygon(PackedVector2Array([Vector2(x, JUDGE_Y), Vector2(x + LANE_W, JUDGE_Y), Vector2(x + LANE_W, JUDGE_Y - 360), Vector2(x, JUDGE_Y - 360)]),
				PackedColorArray([Color(c, a), Color(c, a), Color(c, 0), Color(c, 0)]))
		stage.draw_line(Vector2(x, -10), Vector2(x, 730), Color(1, 1, 1, 0.08), 1)
	stage.draw_line(Vector2(X0 + LANE_W * 4, -10), Vector2(X0 + LANE_W * 4, 730), Color(1, 1, 1, 0.08), 1)
	# 聆聽段落：緘默王的帷幕
	if listen:
		var veil := Color(0.08, 0.02, 0.15, 0.55)
		stage.draw_polygon(PackedVector2Array([Vector2(X0 - 8, 180), Vector2(X0 + LANE_W * 4 + 8, 180), Vector2(X0 + LANE_W * 4 + 8, JUDGE_Y - 20), Vector2(X0 - 8, JUDGE_Y - 20)]),
			PackedColorArray([Color(veil, 0), Color(veil, 0), veil, veil]))
	# 判定線
	var pulse := bg.pulse
	stage.draw_rect(Rect2(X0 - 8, JUDGE_Y - 3, LANE_W * 4 + 16, 6), Color(1, 1, 1, 0.75 + pulse * 0.25))
	stage.draw_rect(Rect2(X0 - 8, JUDGE_Y - 10, LANE_W * 4 + 16, 20), Color(bg.accent, 0.12 + pulse * 0.1))
	# 長押本體
	for l in LANES:
		var idx: Array = lane_idx[l]
		for k in range(lane_ptr[l], idx.size()):
			var n: Dictionary = notes[idx[k]]
			if n["t"] - judge_t > approach + 0.1:
				break
			if n["dur"] > 0 and n["state"] <= 1 and not n["hidden"]:
				_draw_hold(n)
	# 音符
	for l in LANES:
		var idx: Array = lane_idx[l]
		for k in range(lane_ptr[l], idx.size()):
			var n: Dictionary = notes[idx[k]]
			if n["t"] - judge_t > approach + 0.1:
				break
			if n["state"] == 0 and not n["hidden"]:
				_draw_note(n)
	# 按鍵標示
	for l in LANES:
		var x := X0 + LANE_W * l
		var c: Color = Game.LANE_COLORS[l]
		var r := Rect2(x + 8, JUDGE_Y + 16, LANE_W - 16, 58)
		stage.draw_rect(r, Color(c, 0.85 if lane_down[l] else 0.25))
		stage.draw_rect(r, Color(c, 1), false, 2)
		var key := Game.key_label(l)
		var kw := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		stage.draw_string(font, Vector2(x + LANE_W / 2 - kw / 2, JUDGE_Y + 46), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		var nm: String = Game.LANE_NAMES[l]
		var nw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		stage.draw_string(font, Vector2(x + LANE_W / 2 - nw / 2, JUDGE_Y + 68), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.8))
		if song_t < stem_mute_until[l]:
			stage.draw_string(font, Vector2(x + 26, JUDGE_Y - 18), "消音", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.5, 0.5, 0.9))
	# 連擊與判定
	var cx := X0 + LANE_W * 2
	if combo >= 3:
		var cs := str(combo)
		var size := 64 + int(minf(combo, 200) / 20) + int(_combo_pop * 14)
		var w := font.get_string_size(cs, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		stage.draw_string_outline(font, Vector2(cx - w / 2, 316), cs, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0, 0, 0.1, 0.7))
		stage.draw_string(font, Vector2(cx - w / 2, 316), cs, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 0.92))
		if combo >= 50:
			var ft := "共鳴中 ×%d" % (1 + combo / 50)
			var fw := font.get_string_size(ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			var fc: Color = Game.LANE_COLORS[int(_t * 6) % 4].lerp(Color.WHITE, 0.3)
			stage.draw_string(font, Vector2(cx - fw / 2, 240), ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, fc)
		var cw := font.get_string_size("連擊", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		stage.draw_string(font, Vector2(cx - cw / 2, 346), "連擊", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(bg.accent, 0.9))
	if _popup[2] > 0:
		var k: float = _popup[2] / 0.5
		var s := 34 + int(8 * k)
		var w := font.get_string_size(_popup[0], HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		stage.draw_string_outline(font, Vector2(cx - w / 2, 410 - (1 - k) * 10), _popup[0], HORIZONTAL_ALIGNMENT_LEFT, -1, s, 6, Color(0, 0, 0.1, 0.8 * k))
		stage.draw_string(font, Vector2(cx - w / 2, 410 - (1 - k) * 10), _popup[0], HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(_popup[1], minf(1, k * 2)))
	_draw_hud(font)
	if info.get("boss", false):
		_draw_boss()
	if info.get("tutorial", false):
		_draw_tutorial(font)
	# 倒數
	if not started and not paused:
		var n := ceili(-song_t)
		if n <= 2 and n >= 1:
			_center_text(font, str(n), 90, Color.WHITE, 400)
	if resume_count > 0:
		var step := beat if beat < 0.6 else 0.5
		_center_text(font, str(ceili(resume_count / step)), 90, Color("ffe27a"), 400)


func _center_text(font: Font, t: String, size: int, c: Color, y: float) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	stage.draw_string_outline(font, Vector2(640 - w / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 10, Color(0, 0, 0.1, 0.8))
	stage.draw_string(font, Vector2(640 - w / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func _note_alpha(n: Dictionary) -> float:
	if (n["flags"] & 4) == 0:
		return 1.0
	var prog: float = 1.0 - (n["t"] - judge_t) / approach
	return 1.0 - smoothstep(0.42, 0.7, prog)


func _draw_note(n: Dictionary) -> void:
	var y := note_y(n["t"])
	if y < TOP_Y - 30:
		return
	var l: int = n["lane"]
	var x := X0 + LANE_W * (l + 0.5)
	var c: Color = Game.LANE_COLORS[l]
	var a := _note_alpha(n)
	if a <= 0.01:
		return
	var gold: bool = (n["flags"] & 1) != 0
	if gold:
		c = Color("ffe27a")
	var sc: float = 1.0 + n["appear"] * 0.8
	if (n["flags"] & 2) != 0:
		c = c.lerp(Color("ff9cf0"), 0.5)
	match _note_skin:
		"crystal":
			var pts := PackedVector2Array([Vector2(x, y - 18 * sc), Vector2(x + 40 * sc, y), Vector2(x, y + 18 * sc), Vector2(x - 40 * sc, y)])
			stage.draw_colored_polygon(pts, Color(c, a))
			stage.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 10), Vector2(x + 20, y), Vector2(x, y + 2), Vector2(x - 20, y)]), Color(1, 1, 1, 0.6 * a))
		"candy":
			stage.draw_circle(Vector2(x, y), 20 * sc, Color(c, a))
			stage.draw_arc(Vector2(x, y), 12 * sc, 0, TAU, 16, Color(1, 1, 1, 0.8 * a), 4)
			stage.draw_line(Vector2(x - 34 * sc, y), Vector2(x - 20 * sc, y), Color(c, a), 8)
			stage.draw_line(Vector2(x + 20 * sc, y), Vector2(x + 34 * sc, y), Color(c, a), 8)
		"paw":
			stage.draw_circle(Vector2(x, y + 4), 14 * sc, Color(c, a))
			for k in 4:
				stage.draw_circle(Vector2(x - 18 + k * 12, y - 12 - (4 if k in [1, 2] else 0)) , 6 * sc, Color(c, a))
		_:
			var r := Rect2(x - 42 * sc, y - 12 * sc, 84 * sc, 24 * sc)
			stage.draw_rect(r, Color(c, a))
			stage.draw_rect(Rect2(r.position + Vector2(6, 8 * sc), Vector2(r.size.x - 12, 6 * sc)), Color(1, 1, 1, 0.75 * a))
			stage.draw_rect(r, Color(1, 1, 1, 0.5 * a), false, 2)
	if gold:
		_draw_fork(Vector2(x, y), a)
	if (n["flags"] & 8) != 0:
		stage.draw_arc(Vector2(x, y), 30 + 4 * sin(_t * 10), 0, TAU, 24, Color("ff9cf0", a), 3)


func _draw_fork(p: Vector2, a: float) -> void:
	var c := Color(1, 1, 1, a)
	stage.draw_line(p + Vector2(0, 10), p + Vector2(0, 2), c, 3)
	stage.draw_line(p + Vector2(-6, 2), p + Vector2(6, 2), c, 3)
	stage.draw_line(p + Vector2(-6, 2), p + Vector2(-6, -10), c, 3)
	stage.draw_line(p + Vector2(6, 2), p + Vector2(6, -10), c, 3)
	for k in 3:
		var ang := _t * 3 + k * TAU / 3
		stage.draw_circle(p + Vector2(cos(ang), sin(ang)) * 46, 3, Color(1, 0.95, 0.6, a))


func _draw_hold(n: Dictionary) -> void:
	var l: int = n["lane"]
	var x := X0 + LANE_W * (l + 0.5)
	var c: Color = Game.LANE_COLORS[l]
	var y_head := note_y(n["t"])
	var y_tail := note_y(n["t"] + n["dur"])
	if n["state"] == 1:
		y_head = JUDGE_Y
	y_tail = maxf(y_tail, TOP_Y - 40)
	if y_head <= y_tail:
		return
	var a := _note_alpha(n) if n["state"] == 0 else 1.0
	var active: bool = n["state"] == 1
	stage.draw_rect(Rect2(x - 26, y_tail, 52, y_head - y_tail), Color(c, (0.55 if active else 0.35) * maxf(a, 0.15)))
	stage.draw_rect(Rect2(x - 6, y_tail, 12, y_head - y_tail), Color(1, 1, 1, (0.6 if active else 0.3) * maxf(a, 0.15)))
	stage.draw_rect(Rect2(x - 34, y_tail - 6, 68, 12), Color(c, 0.9 * maxf(a, 0.15)))


func _draw_hud(font: Font) -> void:
	# 左上：歌名
	stage.draw_string(font, Vector2(24, 44), info.get("title", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
	stage.draw_string(font, Vector2(24, 72), "%s　%s　BPM %d" % [info.get("district", ""), Game.DIFF_NAMES.get(diff, ""), int(bpm)], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("8fd3ff"))
	# 進度條
	var prog := clampf(song_t / length, 0, 1)
	stage.draw_rect(Rect2(0, 0, 1280, 5), Color(1, 1, 1, 0.1))
	stage.draw_rect(Rect2(0, 0, 1280 * prog, 5), bg.accent)
	# 右上：分數
	var sc := "%07d" % score()
	var w := font.get_string_size(sc, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	stage.draw_string(font, Vector2(1256 - w, 52), sc, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
	var rs := "城市復甦度 %d%%" % int(restoration() * 100)
	var rw := font.get_string_size(rs, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	stage.draw_string(font, Vector2(1256 - rw, 80), rs, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, bg.accent)
	# 生命
	var hx := 24.0
	var hy := 96.0
	stage.draw_string(font, Vector2(hx, hy + 2), "生命", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	stage.draw_rect(Rect2(hx + 48, hy - 14, 300, 16), Color(0.1, 0.1, 0.2, 0.8))
	var f := clampf(hp / hp_max, 0, 1)
	var hc := Color("6dff9a") if f > 0.5 else (Color("ffd35b") if f > 0.25 else Color("ff6b5b"))
	stage.draw_rect(Rect2(hx + 48, hy - 14, 300 * f, 16), hc)
	stage.draw_rect(Rect2(hx + 48, hy - 14, 300, 16), Color(1, 1, 1, 0.4), false, 1)
	if revive_left > 0:
		stage.draw_string(font, Vector2(hx + 356, hy + 2), "♪復活×1", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe27a"))
	# 判定統計
	var y := 140.0
	for g in ["perfect", "great", "good", "miss"]:
		stage.draw_string(font, Vector2(hx, y), "%s　%d" % [GRADE_NAMES[g], counts[g]], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(GRADE_COLORS[g], 0.9))
		y += 24
	if fork_got:
		stage.draw_string(font, Vector2(hx, y + 6), "★ 失落音叉", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffe27a"))
	# 橫幅
	if _banner[1] > 0:
		var a := minf(1.0, _banner[1] * 2)
		var bw := font.get_string_size(_banner[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		stage.draw_rect(Rect2(640 - bw / 2 - 24, 120, bw + 48, 48), Color(0.03, 0.03, 0.12, 0.75 * a))
		stage.draw_string(font, Vector2(640 - bw / 2, 155), _banner[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 0.95, 0.75, a))
	stage.draw_string(font, Vector2(1100, 706), "Esc／P 暫停", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.45))


func _draw_boss() -> void:
	var c := Vector2(1080, 380)
	var bob := sin(_t * 1.5) * 8
	var silence := 1.0 - restoration()
	var listen := _section == "listen"
	var cloak := Color(0.07, 0.04, 0.14, 0.95)
	stage.draw_colored_polygon(PackedVector2Array([c + Vector2(-110, 280), c + Vector2(110, 280), c + Vector2(60, -40 + bob), c + Vector2(0, -120 + bob), c + Vector2(-60, -40 + bob)]), cloak)
	for i in 6:
		var a := float(i) / 6.0 * PI + _t * 0.5
		var tip := c + Vector2(cos(a) * 140, 200 + sin(a * 2) * 30)
		stage.draw_line(c + Vector2(cos(a) * 60, 120), tip, Color(0.15, 0.08, 0.25, 0.6), 6)
	stage.draw_circle(c + Vector2(0, -50 + bob), 44, Color(0.02, 0.01, 0.05))
	var glow := 0.5 + 0.5 * bg.pulse
	var ec := Color(0.8, 0.7, 1.0) if not listen else Color(1.0, 0.5, 0.8)
	for k in 4:
		stage.draw_circle(c + Vector2(0, -50 + bob), 14 + k * 8, Color(ec, 0.08 * glow))
	stage.draw_circle(c + Vector2(0, -50 + bob), 12, Color(ec, 0.9))
	stage.draw_circle(c + Vector2(0, -50 + bob), 5, Color.WHITE)
	# 沉默值
	var font := get_theme_default_font()
	stage.draw_string(font, Vector2(c.x - 100, c.y - 140), "緘默王的沉默", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("c9b6ff"))
	stage.draw_rect(Rect2(c.x - 100, c.y - 130, 200, 10), Color(0.1, 0.1, 0.2))
	stage.draw_rect(Rect2(c.x - 100, c.y - 130, 200 * silence, 10), Color("c9b6ff"))


func _draw_tutorial(font: Font) -> void:
	var bar := (song_t - offset) / (beat * 4)
	for tip in Story.TUTORIAL_TIPS:
		if bar >= tip[0] and bar < tip[1]:
			var text: String = tip[2]
			if "%s" in text:
				var lane := Story.TUTORIAL_TIPS.find(tip) - 1
				text = text % Game.key_label(clampi(lane, 0, 3))
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			var r := Rect2(640 - w / 2 - 20, 186, w + 40, 44)
			stage.draw_rect(r, Color(0.05, 0.1, 0.25, 0.85))
			stage.draw_rect(r, Color("8fd3ff"), false, 2)
			stage.draw_string(font, Vector2(640 - w / 2, 217), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
			break


# ------------------------------------------------------------ 光效層（加亮混色）
func _glow(p: Vector2, r: float, c: Color, a: float) -> void:
	for k in 4:
		var f := 1.0 - k * 0.22
		fx.draw_circle(p, r * f, Color(c, a * 0.22))


func _draw_fx() -> void:
	if _fx == 0:
		return
	var fever := combo >= 50
	# 判定線光帶
	var lw := LANE_W * 4 + 16
	var band := Color(bg.accent, 0.10 + bg.pulse * 0.12 + (0.08 if fever else 0.0))
	fx.draw_polygon(PackedVector2Array([Vector2(X0 - 8, JUDGE_Y - 40), Vector2(X0 - 8 + lw, JUDGE_Y - 40), Vector2(X0 - 8 + lw, JUDGE_Y), Vector2(X0 - 8, JUDGE_Y)]),
		PackedColorArray([Color(band, 0), Color(band, 0), band, band]))
	fx.draw_polygon(PackedVector2Array([Vector2(X0 - 8, JUDGE_Y), Vector2(X0 - 8 + lw, JUDGE_Y), Vector2(X0 - 8 + lw, JUDGE_Y + 30), Vector2(X0 - 8, JUDGE_Y + 30)]),
		PackedColorArray([band, band, Color(band, 0), Color(band, 0)]))
	# 軌道能量（剛打中的軌道發亮）
	for l in LANES:
		var e: float = _lane_energy[l]
		if e <= 0.01:
			continue
		var x := X0 + LANE_W * l
		var c: Color = Game.LANE_COLORS[l]
		fx.draw_polygon(PackedVector2Array([Vector2(x, JUDGE_Y), Vector2(x + LANE_W, JUDGE_Y), Vector2(x + LANE_W - 20, JUDGE_Y - 520 * e), Vector2(x + 20, JUDGE_Y - 520 * e)]),
			PackedColorArray([Color(c, 0.35 * e), Color(c, 0.35 * e), Color(c, 0), Color(c, 0)]))
	# 共鳴狀態：軌道邊緣流光
	if fever:
		var lvl := clampf((combo - 50) / 150.0, 0.0, 1.0)
		for side in [X0 - 8, X0 + LANE_W * 4 + 8]:
			for k in 6:
				var y := fmod(_t * 420.0 + k * 130.0, 760.0) - 20
				var col: Color = Game.LANE_COLORS[k % 4]
				fx.draw_polygon(PackedVector2Array([Vector2(side - 3, y), Vector2(side + 3, y), Vector2(side + 3, y + 90), Vector2(side - 3, y + 90)]),
					PackedColorArray([Color(col, 0), Color(col, 0), Color(col, 0.6 + lvl * 0.4), Color(col, 0.6 + lvl * 0.4)]))
	# 音符光暈與拖尾
	for l in LANES:
		var idx: Array = lane_idx[l]
		var c: Color = Game.LANE_COLORS[l]
		for k in range(lane_ptr[l], idx.size()):
			var n: Dictionary = notes[idx[k]]
			if n["t"] - judge_t > approach + 0.1:
				break
			if n["hidden"] or n["state"] >= 2:
				continue
			var x := X0 + LANE_W * (l + 0.5)
			if n["state"] == 1:
				# 長押中：光柱
				var yt := maxf(note_y(n["t"] + n["dur"]), TOP_Y)
				var pc := Color(c, 0.35 + 0.15 * sin(_t * 30))
				fx.draw_polygon(PackedVector2Array([Vector2(x - 30, JUDGE_Y), Vector2(x + 30, JUDGE_Y), Vector2(x + 18, yt), Vector2(x - 18, yt)]),
					PackedColorArray([pc, pc, Color(c, 0.05), Color(c, 0.05)]))
				_glow(Vector2(x, JUDGE_Y), 60 + sin(_t * 25) * 6, c, 0.9)
				continue
			var y := note_y(n["t"])
			var a := _note_alpha(n)
			if a <= 0.02 or y < TOP_Y - 30:
				continue
			var gc: Color = Color("ffe27a") if (n["flags"] & 1) else c
			var sc: float = 1.0 + n["appear"] * 0.8
			_glow(Vector2(x, y), 46 * sc, gc, 0.55 * a)
			var tl := 70.0 * (1.9 / approach) * 0.6
			fx.draw_polygon(PackedVector2Array([Vector2(x - 34, y - 10), Vector2(x + 34, y - 10), Vector2(x + 10, y - 10 - tl), Vector2(x - 10, y - 10 - tl)]),
				PackedColorArray([Color(gc, 0.28 * a), Color(gc, 0.28 * a), Color(gc, 0), Color(gc, 0)]))
			if n["appear"] > 0:
				fx.draw_arc(Vector2(x, y), 40 + (1.0 - n["appear"]) * 50, 0, TAU, 32, Color("ff9cf0", n["appear"]), 4)
	# 放射光芒
	for r in _rays:
		var k: float = r[1] / 0.35
		var col: Color = r[2]
		var size: float = r[3]
		for i in 10:
			var ang: float = i * TAU / 10.0 + r[1] * 2.0
			var len := (70.0 + 90.0 * k) * size * (1.0 if i % 2 == 0 else 0.6)
			var dir := Vector2(cos(ang), sin(ang))
			var side := Vector2(-dir.y, dir.x) * 5.0 * (1.0 - k)
			fx.draw_colored_polygon(PackedVector2Array([r[0] + side, r[0] - side, r[0] + dir * len]), Color(col, 0.55 * (1.0 - k)))
	# 爆裂
	for b in _bursts:
		var k: float = b[1] / 0.45
		var col: Color = b[2]
		if b[3] == "perfect":
			col = col.lerp(Color.WHITE, 0.35)
		fx.draw_arc(b[0], 22 + k * 64, 0, TAU, 36, Color(col, 1.0 - k), 8 * (1.0 - k) + 1)
		fx.draw_arc(b[0], 12 + k * 34, 0, TAU, 24, Color(col, 0.6 * (1.0 - k)), 3)
		_glow(b[0], 70 * (1.0 - k * 0.5), col, 0.8 * (1.0 - k))
	# 粒子
	for p in _parts:
		var a: float = p[2] / p[3]
		var col: Color = p[4]
		match p[5]:
			1:
				var v: Vector2 = p[1]
				fx.draw_line(p[0], p[0] - v * 0.05, Color(col, a), 3.0 * a + 1)
			2:
				_star4(p[0], 4 + 7 * a, p[6] + _t * 6.0, Color(col, a))
			_:
				fx.draw_circle(p[0], 2 + 3 * a, Color(col, a))
	# 環形波
	for w in _waves:
		var k: float = w[1] / 0.9
		fx.draw_arc(w[0], 40 + k * 900, 0, TAU, 64, Color(w[2], 0.5 * (1.0 - k)), 14 * (1.0 - k) + 2)


func _star4(c: Vector2, r: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var rr := r if i % 2 == 0 else r * 0.32
		var a := rot + i * PI / 4
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	fx.draw_colored_polygon(pts, col)


# ------------------------------------------------------------ 畫面覆蓋（暈影、閃光）
func _edge(c: Color, w: float) -> void:
	var W := 1280.0
	var H := 720.0
	var t := Color(c, 0)
	overlay.draw_polygon(PackedVector2Array([Vector2(-60, -60), Vector2(W + 60, -60), Vector2(W + 60, w), Vector2(-60, w)]), PackedColorArray([c, c, t, t]))
	overlay.draw_polygon(PackedVector2Array([Vector2(-60, H - w), Vector2(W + 60, H - w), Vector2(W + 60, H + 60), Vector2(-60, H + 60)]), PackedColorArray([t, t, c, c]))
	overlay.draw_polygon(PackedVector2Array([Vector2(-60, -60), Vector2(w, -60), Vector2(w, H + 60), Vector2(-60, H + 60)]), PackedColorArray([c, t, t, c]))
	overlay.draw_polygon(PackedVector2Array([Vector2(W - w, -60), Vector2(W + 60, -60), Vector2(W + 60, H + 60), Vector2(W - w, H + 60)]), PackedColorArray([t, c, c, t]))


func _draw_overlay() -> void:
	_edge(Color(0, 0, 0.04, 0.45), 120)
	var low := clampf(1.0 - hp / (hp_max * 0.3), 0.0, 1.0) if not failed else 1.0
	var red := maxf(_miss_glow * 0.5, low * (0.25 + 0.15 * sin(_t * 6.0)))
	if red > 0.01:
		_edge(Color(0.9, 0.05, 0.1, red), 170)
	if _flash.a > 0.005 and _fx > 0:
		overlay.draw_rect(Rect2(-60, -60, 1400, 840), _flash)
