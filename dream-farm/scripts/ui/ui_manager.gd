extends Node
## UI 總管：HUD、各畫面開關、對話框、快捷鍵

var layer: CanvasLayer
var hud: HUD
var stack: Array = []
var main: Node
var theme_root: Control
var _scripts := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	theme_root = Control.new()
	theme_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	theme_root.theme = UITheme.get_theme()
	theme_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(theme_root)
	_scripts = {
		"title": preload("res://scripts/ui/screen_title.gd"),
		"inventory": preload("res://scripts/ui/screen_inventory.gd"),
		"quests": preload("res://scripts/ui/screen_quests.gd"),
		"map": preload("res://scripts/ui/screen_map.gd"),
		"build": preload("res://scripts/ui/screen_build.gd"),
		"animals": preload("res://scripts/ui/screen_animals.gd"),
		"book": preload("res://scripts/ui/screen_book.gd"),
		"cook": preload("res://scripts/ui/screen_cook.gd"),
		"pause": preload("res://scripts/ui/screen_pause.gd"),
		"saveload": preload("res://scripts/ui/screen_saveload.gd"),
		"settings": preload("res://scripts/ui/screen_settings.gd"),
		"help": preload("res://scripts/ui/screen_help.gd"),
		"stats": preload("res://scripts/ui/screen_stats.gd"),
	}

func setup(m: Node) -> void:
	main = m

func start_hud() -> void:
	if hud == null or not is_instance_valid(hud):
		hud = HUD.new()
		theme_root.add_child(hud)
		theme_root.move_child(hud, 0)
	hud.visible = true
	hud.build()

func hide_hud() -> void:
	if hud: hud.visible = false

func is_open() -> bool:
	return stack.size() > 0

func open(name: String, arg = null) -> Control:
	if not _scripts.has(name):
		push_warning("未知畫面 " + name)
		return null
	for s in stack:
		if s.screen_name == name: return s
	var s: Screen = _scripts[name].new()
	s.screen_name = name
	_push(s, arg)
	return s

func _push(s: Screen, arg = null) -> void:
	theme_root.add_child(s)
	stack.append(s)
	GameManager.paused_ui = true
	if arg != null and s.has_method("setup"):
		s.setup(arg)
	s.build()
	AudioManager.sfx("open")

func push_custom(s: Screen) -> void:
	_push(s)

func close(s: Control) -> void:
	if s in stack:
		stack.erase(s)
	if is_instance_valid(s):
		s.queue_free()
	AudioManager.sfx("close")
	if stack.is_empty() and not _title_open():
		GameManager.paused_ui = false

func close_all() -> void:
	for s in stack.duplicate():
		if is_instance_valid(s): s.queue_free()
	stack.clear()
	GameManager.paused_ui = false

func _title_open() -> bool:
	return false

func top() -> Screen:
	return stack.back() if stack.size() > 0 else null

func refresh_top() -> void:
	var t := top()
	if t: t.refresh()

# ---------- 快捷鍵 ----------
func _unhandled_input(ev: InputEvent) -> void:
	if main == null or not main.started: return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var t := top()
		if ev.is_action_pressed("pause"):
			if main.get("_transition"): return
			if BuildingManager.placing != "" or BuildingManager.edit_mode:
				BuildingManager.cancel_place(); BuildingManager.edit_mode = false
				BuildingManager.mode_changed.emit(false)
			elif FishingManager.active:
				pass
			elif t != null:
				if t.on_cancel(): close(t)
			else:
				open("pause")
			get_viewport().set_input_as_handled()
			return
		var map := {"inventory": "inventory", "quests": "quests", "map": "map", "animals": "animals", "book": "book", "help": "help", "farm": "stats"}
		for a in map:
			if ev.is_action_pressed(a):
				if t != null and t.screen_name == map[a]:
					close(t)
				elif t == null:
					open(map[a])
				get_viewport().set_input_as_handled()
				return
		if ev.is_action_pressed("build") and t == null:
			if main.in_interior and main.interior.is_house or not main.in_interior:
				open("build")
			else:
				GameManager.say("只能在自己的家或農場裝飾。", "info")
			get_viewport().set_input_as_handled()
		elif ev.is_action_pressed("cook") and t == null:
			if main.in_interior and main.interior.id == "house" and _has_kitchen():
				open("cook")
			else:
				GameManager.say("需要在家中擺放廚房才能料理。", "info")
		elif ev.is_action_pressed("screenshot"):
			var d := "user://screenshots"
			DirAccess.make_dir_recursive_absolute(d)
			var p := "%s/shot_%d.png" % [d, Time.get_ticks_msec()]
			get_viewport().get_texture().get_image().save_png(p)
			GameManager.say("已儲存截圖：" + ProjectSettings.globalize_path(p), "info")
		elif BuildingManager.placing != "" or BuildingManager.edit_mode:
			_build_keys(ev)

func _has_kitchen() -> bool:
	for it in BuildingManager.house_items:
		if it.id == "kitchen": return true
	return false

func _build_keys(ev: InputEvent) -> void:
	if ev.is_action_pressed("rotate"):
		BuildingManager.rotate_place()
	elif ev.is_action_pressed("remove_deco"):
		var c: Vector2i = main.target_cell()
		BuildingManager.pickup_at(c)

# ---------- 對話框 ----------
func confirm(text: String, yes: Callable, no: Callable = Callable()) -> void:
	var s := Screen.new()
	s.screen_name = "confirm"
	s.frame("請確認", Vector2(560, 260))
	s.body.add_child(UIKit.spacer(0, 10))
	var l := UIKit.label(text, 22, UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(480, 80)
	s.body.add_child(l)
	var h := UIKit.hbox(20)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(UIKit.button("確定", func():
		close(s)
		yes.call(), Vector2(150, 46), 20))
	h.add_child(UIKit.button("取消", func():
		close(s)
		if no.is_valid(): no.call(), Vector2(150, 46), 20))
	s.body.add_child(h)
	push_custom_noinit(s)

func push_custom_noinit(s: Screen) -> void:
	theme_root.add_child(s)
	stack.append(s)
	GameManager.paused_ui = true
	AudioManager.sfx("open")

func prompt_name(d: Dictionary) -> void:
	var s := Screen.new()
	s.screen_name = "name"
	s.frame("為牠取個名字", Vector2(520, 300))
	var sp: String = d.sp
	var disp: String = Data.animals[sp].name if Data.animals.has(sp) else Data.pets[sp].name
	var row := UIKit.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(UIKit.icon(AnimalManager.species_icon(sp), 64))
	row.add_child(UIKit.label("新夥伴：" + disp, 22))
	s.body.add_child(row)
	var le := LineEdit.new()
	le.text = d.name
	le.max_length = 8
	le.custom_minimum_size = Vector2(300, 44)
	le.add_theme_font_size_override("font_size", 22)
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.body.add_child(le)
	var ok := UIKit.button("決定", func():
		AnimalManager.rename(d, le.text)
		close(s), Vector2(200, 46), 20)
	s.body.add_child(ok)
	push_custom_noinit(s)
	le.grab_focus()
	le.select_all()

func open_shop(id: String) -> void:
	var s := preload("res://scripts/ui/screen_shop.gd").new()
	s.screen_name = "shop"
	s.setup(id)
	_push(s)

func open_dialogue(npc_id: String) -> void:
	var s := preload("res://scripts/ui/screen_dialogue.gd").new()
	s.screen_name = "dialogue"
	s.setup(npc_id)
	_push(s)

func day_summary() -> void:
	var s := Screen.new()
	s.screen_name = "summary"
	s.frame("新的一天", Vector2(620, 420))
	s.body.add_child(UIKit.label(TimeManager.date_text(), 24, UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var r := UIKit.hbox(10)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(UIKit.icon(Data.ui_icon(WeatherManager.ICONS[WeatherManager.today]), 40))
	r.add_child(UIKit.label("今天天氣：" + WeatherManager.name_of(WeatherManager.today), 22))
	s.body.add_child(r)
	s.body.add_child(UIKit.label("明天預報：" + WeatherManager.name_of(WeatherManager.tomorrow), 18, UITheme.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var lines := []
	var ripe := 0
	for c in FarmingManager.crops:
		if FarmingManager.is_ripe(c): ripe += 1
	lines.append("可收成的作物：%d" % ripe)
	var prod := 0
	for a in AnimalManager.farm_animals:
		if a.prod: prod += 1
	lines.append("等待收集的動物產物：%d" % prod)
	lines.append("目前金錢：%s" % UIKit.money_text(GameManager.money))
	lines.append("進行中的任務：%d" % QuestManager.active.size())
	for t in lines:
		s.body.add_child(UIKit.label("• " + t, 20))
	if TimeManager.day == 1:
		s.body.add_child(UIKit.label("新的一季開始了！現在是%s季。" % Data.season_names[TimeManager.season], 20, Color("b8501c"), HORIZONTAL_ALIGNMENT_CENTER))
	s.body.add_child(UIKit.spacer(0, 6, true))
	s.body.add_child(UIKit.button("開始新的一天", func(): close(s), Vector2(240, 48), 20))
	push_custom_noinit(s)

func fishing_game(fish: Dictionary, level: int) -> bool:
	var g := preload("res://scripts/ui/fishing_game.gd").new()
	theme_root.add_child(g)
	GameManager.paused_ui = true
	g.setup(fish, level)
	var res: bool = await g.finished
	g.queue_free()
	GameManager.paused_ui = false
	return res

func start_new_game(player_name: String) -> void:
	close_all()
	main.start_new(player_name)

func load_game(slot: int) -> String:
	var r := SaveManager.read(slot)
	if not r.ok:
		return r.err
	close_all()
	main.start_from_save(r.data)
	return ""

func to_title() -> void:
	close_all()
	main.started = false
	GameManager.playing = false
	TimeManager.running = false
	hide_hud()
	open("title")
