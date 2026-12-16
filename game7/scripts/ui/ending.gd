extends Control
## 結局：先播劇情卡，再顯示統計與「完」。

const StoryCard := preload("res://scripts/ui/story_card.gd")

var true_end := false
var _t := 0.0
var _stats_shown := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	true_end = Game.play_level == "5-4"
	Audio.music("ending_true" if true_end else "ending")
	var card := StoryCard.new()
	card.pages = Story.TRUE_ENDING if true_end else Story.ENDING
	card.night = true_end
	card.title_text = "終章　月門" if true_end else "終章　黃昏"
	add_child(card)
	card.finished.connect(_show_stats)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := size
	var top := Color(0.08, 0.09, 0.22) if true_end else Color(0.96, 0.62, 0.45)
	var bot := Color(0.2, 0.18, 0.36) if true_end else Color(0.42, 0.26, 0.4)
	for i in 20:
		var f := i / 19.0
		draw_rect(Rect2(0, s.y * f, s.x, s.y / 19.0 + 1), top.lerp(bot, f))
	if _stats_shown:
		for i in 60:
			var p := Vector2(fmod(i * 157.0 + _t * 10.0 * (1 + i % 3), s.x), fmod(i * 71.0 + _t * 20.0 * (1 + i % 4), s.y))
			draw_circle(p, 2 + i % 3, Color(1, 0.95, 0.75, 0.35))


func _show_stats() -> void:
	_stats_shown = true
	Game.save()
	var p := UI.panel(Color(0.98, 0.93, 0.82, 0.95))
	p.custom_minimum_size = Vector2(640, 0)
	UI.center(self, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UI.label("— 完 —" if true_end else "— 第一部 完 —", 46, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var done := 0
	for id in Game.data.levels:
		if Game.data.levels[id].done:
			done += 1
	for line in [
		"過關數：%d / %d" % [done, Levels.LIST.size()],
		"星星：★ %d / %d" % [Game.total_stars(), Game.max_stars()],
		"日輪碎片：☀ %d / %d" % [Game.total_shards(), Game.max_shards()],
		"墨貓：%d / 4" % Game.data.cats.size(),
		"總步數：%d　　遊玩時間：%s" % [int(Game.data.moves_total), Game.play_time_text()],
	]:
		v.add_child(UI.label(line, 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var tail := ""
	if true_end:
		tail = "衣櫥解鎖了「月冠」。謝謝你陪小影走回家。"
	elif not Game.moon_unlocked():
		tail = "還差 %d 枚日輪碎片……據說集齊之後，月亮會出來。" % (Game.max_shards() - Game.total_shards())
	else:
		tail = "日輪碎片已經集齊，選關畫面出現了「月下庭園」。"
	var tl := UI.label(tail, 22, UI.DUSK, HORIZONTAL_ALIGNMENT_CENTER)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.custom_minimum_size.x = 580
	v.add_child(tl)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	v.add_child(hb)
	var b1 := UI.button("繼續挑戰（選關）", 24)
	b1.pressed.connect(func(): Game.goto("levels"))
	var b2 := UI.button("回到主選單", 24)
	b2.pressed.connect(func(): Game.goto("menu"))
	hb.add_child(b1)
	hb.add_child(b2)
	b1.grab_focus.call_deferred()
