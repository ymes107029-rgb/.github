extends Screen
## 主選單

var bg: TextureRect
var menu: VBoxContainer
var t := 0.0

func build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	bg = TextureRect.new()
	bg.texture = Data.tex("res://assets/backgrounds/title.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.06, 0.02, 0.18)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var logo := UIKit.label("DREAM FARM", 78, Color("fff6d8"), HORIZONTAL_ALIGNMENT_CENTER)
	logo.add_theme_color_override("font_outline_color", Color("6a3a18"))
	logo.add_theme_constant_override("outline_size", 14)
	logo.position = Vector2(0, 40)
	logo.size = Vector2(1280, 100)
	add_child(logo)
	var sub := UIKit.label("夢 幻 農 場", 40, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER)
	sub.add_theme_color_override("font_outline_color", Color("6a3a18"))
	sub.add_theme_constant_override("outline_size", 10)
	sub.position = Vector2(0, 126)
	sub.size = Vector2(1280, 60)
	add_child(sub)
	var p := PanelContainer.new()
	p.position = Vector2(1280 / 2.0 - 190, 250)
	p.custom_minimum_size = Vector2(380, 0)
	add_child(p)
	menu = UIKit.vbox(10)
	p.add_child(menu)
	_main_menu()
	var ver := UIKit.label("版本 1.0　以 Godot 4 製作　所有美術與音效皆為原創", 14, Color("fff2cf"), HORIZONTAL_ALIGNMENT_CENTER)
	ver.add_theme_constant_override("outline_size", 4)
	ver.add_theme_color_override("font_outline_color", Color("3a2410"))
	ver.position = Vector2(0, 690)
	ver.size = Vector2(1280, 24)
	add_child(ver)
	AudioManager.play_bgm("bgm_menu")

func _main_menu() -> void:
	KitClear.run(menu)
	menu.add_child(UIKit.button("新遊戲", _new_game, Vector2(340, 52), 24))
	var cont := UIKit.button("繼續遊戲", _continue, Vector2(340, 52), 24)
	cont.disabled = not SaveManager.any_save()
	menu.add_child(cont)
	menu.add_child(UIKit.button("讀取存檔", func(): UI.open("saveload").set("mode_save", false), Vector2(340, 52), 24))
	menu.add_child(UIKit.button("設定", func(): UI.open("settings"), Vector2(340, 52), 24))
	menu.add_child(UIKit.button("操作說明", func(): UI.open("help"), Vector2(340, 52), 24))
	menu.add_child(UIKit.button("離開遊戲", func(): get_tree().quit(), Vector2(340, 52), 24))

func _continue() -> void:
	# 找最新的存檔
	var best := -1
	var best_t := ""
	for s in [0, 1, 2, 3]:
		var i := SaveManager.info(s)
		if i.get("exists", false) and not i.has("err"):
			if str(i.saved) > best_t:
				best_t = str(i.saved)
				best = s
	if best < 0:
		GameManager.say("沒有可讀取的存檔。", "warn")
		return
	var e := UI.load_game(best)
	if e != "": GameManager.say(e, "warn")

func _new_game() -> void:
	KitClear.run(menu)
	menu.add_child(UIKit.label("請輸入你的名字", 22, UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var le := LineEdit.new()
	le.text = "小農夫"
	le.max_length = 8
	le.custom_minimum_size = Vector2(340, 48)
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	le.add_theme_font_size_override("font_size", 24)
	menu.add_child(le)
	menu.add_child(UIKit.button("開始冒險", func():
		var n := le.text.strip_edges()
		UI.start_new_game(n if n != "" else "小農夫"), Vector2(340, 52), 24))
	menu.add_child(UIKit.button("返回", _main_menu, Vector2(340, 46), 20))
	le.grab_focus()
	le.select_all()

func on_cancel() -> bool:
	return false

func _process(delta: float) -> void:
	t += delta
