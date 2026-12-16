extends Control
## 結局畫面：「靜默」與真結局「鯨歌」。

var t := 0.0
var lines: Array = []
var title_text := ""
var true_end := false
var shown := 0
var line_labels: Array = []
var box: VBoxContainer
var buttons: VBoxContainer
var notes: Array = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Game.ui_theme
	var r: Dictionary = Game.last_dive_result
	true_end = str(r.get("type", "")) == "true"
	if true_end:
		Audio.music("ending_true", 2.0)
		title_text = "真結局「鯨歌」"
		lines = [
			"古鯨唱完了最後一段歌。",
			"四段碎片與芮雅留下的錄音合而為一，整片深海都在共鳴。",
			"在海面上的鯨歌號裡，芮塔博士第一次聽見了妹妹完整的歌聲。",
			"「姐，別難過。我一直都在歌裡。」",
			"從那天起，鯨歌號的聲納每天都會對著深海，輕輕地唱一段歌。",
		]
	else:
		Audio.music("ending", 2.0)
		title_text = "結局「靜默」"
		lines = [
			"無聲者沉入了深淵的最底部。",
			"那吞噬一切的寂靜，第一次變得溫柔。",
			"澪之城的燈一盞一盞亮了起來——那是三十年來的第一次。",
			"可是芮雅的聲音，依然沒有出現在任何一個頻道上。",
		]
		if (Game.data["fragments"] as Array).size() >= 4:
			lines.append("……就在這時，四段鯨歌碎片同時發出了光。")
		else:
			lines.append("（深海裡還藏著古老鯨歌的碎片。也許，故事還沒有結束。）")
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.position = Vector2(140, 120)
	box.size = Vector2(1000, 420)
	add_child(box)
	for l in lines:
		var lb := Game.make_label(l, 26, Color(0.85, 0.97, 0.97) if not l.begins_with("「") else Color(1, 0.85, 0.75))
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.custom_minimum_size = Vector2(1000, 0)
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.modulate.a = 0.0
		box.add_child(lb)
		line_labels.append(lb)
	buttons = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.position = Vector2(490, 560)
	buttons.modulate.a = 0.0
	add_child(buttons)
	buttons.add_child(Game.make_button("回到母艦（繼續探索）", func(): Game.change_scene("res://scenes/base.tscn"), 300))
	buttons.add_child(Game.make_button("回主選單", func(): Game.change_scene("res://scenes/menu.tscn"), 300))
	for b in buttons.get_children():
		(b as Button).disabled = true
	for i in 40:
		notes.append(Vector3(randf() * 1280, randf() * 720, randf_range(0.3, 1.0)))
	var tw := create_tween()
	for lb in line_labels:
		tw.tween_interval(1.4)
		tw.tween_property(lb, "modulate:a", 1.0, 1.4)
	tw.tween_interval(1.6)
	tw.tween_callback(_show_end)

func _show_end() -> void:
	for lb in line_labels:
		var tw := create_tween()
		tw.tween_property(lb, "modulate:a", 0.0, 1.0)
	var d := Game.data
	var st: Dictionary = d["stats"]
	var tw2 := create_tween()
	tw2.tween_interval(1.1)
	tw2.tween_callback(func():
		for c in box.get_children():
			c.queue_free()
		var tl := Game.make_label(title_text, 54, Color(1, 0.92, 0.7) if true_end else Color(0.7, 1, 0.97))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.custom_minimum_size = Vector2(1000, 0)
		box.add_child(tl)
		var info := "遊玩時間 %s　｜　潛航 %d 次　｜　擊退生物 %d　｜　錄音 %d／%d　｜　鯨歌碎片 %d／4　｜　完成度 %d%%" % [Game.format_time(float(d["playtime"])), int(st["dives"]), int(st["kills"]), (d["logs"] as Array).size(), Game.LOGS.size(), (d["fragments"] as Array).size(), Game.completion_percent()]
		var il := Game.make_label(info, 19, Color(0.7, 0.85, 0.88))
		il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		il.custom_minimum_size = Vector2(1000, 0)
		box.add_child(il)
		var cr := Game.make_label("迴聲深淵　—　企劃・程式・美術・音樂：Claude　｜　引擎：Godot 4.5　｜　字型：霞鶩文楷 TC\n感謝遊玩。", 18, Color(0.55, 0.7, 0.72))
		cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cr.custom_minimum_size = Vector2(1000, 0)
		box.add_child(cr)
		for c in box.get_children():
			c.modulate.a = 0.0
			var tw3 := create_tween()
			tw3.tween_property(c, "modulate:a", 1.0, 1.2)
		var tw4 := create_tween()
		tw4.tween_property(buttons, "modulate:a", 1.0, 1.0)
		for b in buttons.get_children():
			(b as Button).disabled = false
		(buttons.get_child(0) as Button).grab_focus())

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var s := get_viewport_rect().size
	var top := Color(0.04, 0.08, 0.14) if true_end else Color(0.02, 0.05, 0.08)
	var bot := Color(0.1, 0.08, 0.06) if true_end else Color(0.0, 0.01, 0.02)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([top, top, bot, bot]))
	for n in notes:
		var y: float = fposmod(n.y - t * 20.0 * n.z, s.y)
		var x: float = n.x + sin(t * 0.5 + n.y) * 20.0
		var col := Color(1, 0.92, 0.7, 0.25 * n.z) if true_end else Color(0.6, 0.9, 1.0, 0.2 * n.z)
		draw_circle(Vector2(x, y), 1.5 + n.z * 1.5, col)
	for i in 3:
		var k := fmod(t * 0.15 + i / 3.0, 1.0)
		draw_arc(Vector2(s.x * 0.5, s.y + 50), k * s.x * 0.8, PI, TAU, 96, Color(0.5, 0.95, 0.9, (1.0 - k) * 0.25), 2.0)
