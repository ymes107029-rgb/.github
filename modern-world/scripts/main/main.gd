extends Node
## 遊戲主控：主選單 → 載入畫面 → 遊戲 → 回主選單。含自動存檔。

var menu: MainMenu
var level: Level
var hud: Hud
var screens: Screens
var loading_layer: CanvasLayer
var load_bar: ProgressBar
var load_label: Label
var _autosave_t := 0.0
var _starting := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Color("#0b1220"))
	show_menu()
	var args := OS.get_cmdline_user_args()
	if "--autostart" in args:
		start_game("")
	elif "--autoload" in args:
		start_game(SaveSystem.latest_slot())

func show_menu() -> void:
	Game.in_game = false
	Game.ui_open = 0
	Game.set_paused(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioFX.stop_all_loops()
	menu = MainMenu.new()
	add_child(menu)
	menu.new_game.connect(func(): start_game(""))
	menu.continue_game.connect(func(s: String): start_game(s))
	menu.load_slot.connect(func(s: String): start_game(s))
	AudioFX.set_loop("music", 0.6)

func _make_loading() -> void:
	loading_layer = CanvasLayer.new()
	loading_layer.layer = 50
	loading_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var c := Control.new()
	c.theme = UIKit.theme()
	UIKit.full_rect(c)
	var bgc := ColorRect.new()
	bgc.color = Color("#0b1220")
	UIKit.full_rect(bgc)
	c.add_child(bgc)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-300, -60)
	v.custom_minimum_size = Vector2(600, 0)
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	v.add_child(UIKit.label("MODERN WORLD", 48, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	load_label = UIKit.label("載入中…", 20, UIKit.C_ACCENT, false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(load_label)
	load_bar = UIKit.bar(UIKit.C_ACCENT, 600, 18)
	v.add_child(load_bar)
	loading_layer.add_child(c)
	add_child(loading_layer)

func _on_progress(f: float, text: String) -> void:
	if load_bar:
		load_bar.value = f * 100.0
		load_label.text = text

func start_game(slot: String) -> void:
	if _starting:
		return
	_starting = true
	var data := {}
	if slot != "":
		data = SaveSystem.read(slot)
		if data.is_empty():
			_starting = false
			Game.notify("存檔讀取失敗。", "warn")
			return
	if menu:
		menu.queue_free()
		menu = null
	AudioFX.set_loop("music", 0.0)
	_make_loading()
	await get_tree().process_frame
	if level:
		_free_level()
	level = Level.new()
	level.name = "Level"
	add_child(level)
	if data.is_empty():
		await level.start_new(_on_progress)
	else:
		await level.start_loaded(data, _on_progress)
	hud = Hud.new()
	screens = Screens.new()
	add_child(screens)
	add_child(hud)
	screens.setup(level)
	hud.setup(level)
	screens.save_requested.connect(save_game)
	screens.load_requested.connect(func(s: String): start_game(s))
	screens.quit_to_menu.connect(back_to_menu)
	loading_layer.queue_free()
	loading_layer = null
	_starting = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.apply_settings()
	AudioFX.set_loop("music", 0.45)
	_autosave_t = 0.0
	Game.notify("歡迎來到 MODERN WORLD！按 Esc 開啟選單，E 互動。" if data.is_empty() else "已讀取存檔。", "info")

func _free_level() -> void:
	AudioFX.stop_all_loops()
	if hud:
		hud.queue_free()
		hud = null
	if screens:
		screens.queue_free()
		screens = null
	if level:
		level.queue_free()
		level = null
	Game.player = null
	Game.world = null
	Game.in_game = false
	Game.ui_open = 0

func back_to_menu() -> void:
	save_game("auto")
	_free_level()
	Game.set_paused(false)
	show_menu()

func save_game(slot: String) -> void:
	if level == null or level.loading:
		return
	if SaveSystem.write(level, slot):
		Game.notify("已儲存遊戲（%s）" % {"auto": "自動存檔", "slot1": "存檔 1", "slot2": "存檔 2", "slot3": "存檔 3"}.get(slot, slot), "reward")
	else:
		Game.notify("存檔失敗！", "warn")

func _process(delta: float) -> void:
	if level == null or level.loading or not Game.in_game:
		return
	var mins: int = int(Game.settings.get("autosave_minutes", 3))
	if mins > 0 and not get_tree().paused:
		_autosave_t += delta
		if _autosave_t >= mins * 60.0:
			_autosave_t = 0.0
			save_game("auto")
