extends Control
## 結局：劇情對話 → 煙火與工作人員名單 → 統計。

const CREDITS := [
	["調律之城　CITY OF TUNES", 40],
	["", 20],
	["遊戲設計・程式・美術・作曲・音效", 22],
	["Claude（Anthropic）", 28],
	["", 20],
	["遊戲引擎", 22],
	["Godot Engine 4", 28],
	["", 20],
	["字型", 22],
	["霞鶩文楷 TC（SIL Open Font License）", 26],
	["", 20],
	["所有音樂與音效皆以程式即時合成", 22],
	["所有角色與場景皆以向量程式繪製", 22],
	["", 20],
	["感謝你，把聲音還給這座城市。", 28],
]

var kind := "ending"
var bg: CityBG
var hero: Hero
var _layer: Control
var _phase := 0
var _t := 0.0
var _scroll := 0.0
var _sparks := []
var _btns: HBoxContainer


func _ready() -> void:
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	kind = Game.get_meta("ending_kind", "ending")
	bg = CityBG.new()
	bg.light = 1.0
	if kind == "true_ending":
		bg.sky_top = Color("0a0a2e")
		bg.sky_bottom = Color("3a2a6e")
		bg.accent = Color("fff3b0")
	add_child(bg)
	hero = Hero.new()
	hero.skin = Game.data.get("skin", "xiaolu")
	hero.position = Vector2(1180, 490)
	hero.scale = Vector2(1.4, 1.4)
	add_child(hero)
	_layer = Control.new()
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.draw.connect(_draw_layer)
	add_child(_layer)
	Audio.play_music("ending", false)
	var d := DialogBox.show_lines(self, Story.LINES[kind])
	d.finished.connect(func():
		_phase = 1
		if not (kind in Game.data["story_seen"]):
			Game.data["story_seen"].append(kind)
		Game.data["ending"] = maxi(int(Game.data.get("ending", 0)), 2 if kind == "true_ending" else 1)
		Game.save_slot())


func _process(delta: float) -> void:
	_t += delta
	hero.beat_phase = fmod(_t / (60.0 / 72.0), 1.0)
	if _phase >= 1:
		_scroll += delta * 46.0
		if randf() < delta * 2.5:
			_firework()
		if _phase == 1 and _scroll > CREDITS.size() * 48 + 760:
			_phase = 2
			_show_buttons()
	for s in _sparks:
		s[1] += Vector2(0, 90) * delta
		s[0] += s[1] * delta
		s[2] -= delta
	_sparks = _sparks.filter(func(s): return s[2] > 0)
	_layer.queue_redraw()


func _firework() -> void:
	var c := Vector2(randf_range(150, 1130), randf_range(90, 330))
	var col: Color = Game.LANE_COLORS[randi() % 4].lerp(Color.WHITE, 0.2)
	for i in 40:
		var a := i * TAU / 40.0
		_sparks.append([c, Vector2(cos(a), sin(a)) * randf_range(90, 170), randf_range(1.0, 1.6), col])
	Audio.play("tick", randf_range(0.6, 1.2), -10)
	bg.pulse = 1.0


func _show_buttons() -> void:
	_btns = HBoxContainer.new()
	_btns.position = Vector2(370, 600)
	_btns.add_theme_constant_override("separation", 20)
	add_child(_btns)
	var b := UI.button("返回城市地圖", func(): Game.goto("res://scenes/map.tscn"), 260)
	_btns.add_child(b)
	_btns.add_child(UI.button("回到標題畫面", func(): Game.goto("res://scenes/title.tscn"), 260))
	b.grab_focus.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if _phase == 1 and ((e is InputEventKey and e.pressed and e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]) or (e is InputEventMouseButton and e.pressed)):
		_scroll = CREDITS.size() * 48 + 760
		get_viewport().set_input_as_handled()


func _draw_layer() -> void:
	var font := get_theme_default_font()
	for s in _sparks:
		var a: float = clampf(s[2], 0, 1)
		_layer.draw_circle(s[0], 3, Color(s[3], a))
	if _phase == 1:
		_layer.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0.05, 0.35))
		var y := 760.0 - _scroll
		for line in CREDITS:
			var t: String = line[0]
			var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, line[1]).x
			_layer.draw_string_outline(font, Vector2(640 - w / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], 6, Color(0, 0, 0.1, 0.8))
			_layer.draw_string(font, Vector2(640 - w / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, line[1], Color.WHITE)
			y += 48
	if _phase == 2:
		var title := "真結局　—　守夜人的搖籃曲" if kind == "true_ending" else "結局　—　城市甦醒"
		var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		_layer.draw_rect(Rect2(240, 140, 800, 420), Color(0.03, 0.04, 0.12, 0.85))
		_layer.draw_string(font, Vector2(640 - w / 2, 210), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("ffd35b"))
		var lines := [
			"遊玩時間　%s" % Game.format_time(Game.data.get("playtime", 0.0)),
			"通關街區　%d / %d" % [Game.cleared_count(), Game.SONGS.size()],
			"失落音叉　%d / 5" % Game.forks_count(),
			"累積音晶　%d" % Game.data.get("total_earned", 0),
			"演奏次數　%d" % Game.data.get("plays", 0),
		]
		if kind == "ending" and Game.forks_count() < 5:
			lines.append("提示：以「完美」打中各街區的金色音符，收集五支失落音叉……")
		elif kind == "ending":
			lines.append("五支音叉已到齊——星空中的「星之八音盒」正等著你。")
		else:
			lines.append("恭喜你看到了真正的結局！試著挑戰所有歌曲的困難 S 評價吧。")
		var y := 270.0
		for l in lines:
			var lw := font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			_layer.draw_string(font, Vector2(640 - lw / 2, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
			y += 44
