class_name Panels
extends RefCounted
## 主選單與暫停選單共用的面板：設定、操作說明、成就。

static func settings(parent: Node, on_close: Callable = Callable()) -> Control:
	var m := UiKit.modal(parent, "遊戲設定", Vector2(640, 0))
	var root: Control = m[0]
	var v: VBoxContainer = m[1]
	var s: Dictionary = Game.settings
	for item in [["master", "主音量"], ["music", "音樂音量"], ["sfx", "音效音量"]]:
		var key: String = item[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var l := UiKit.label(item[1], 24)
		l.custom_minimum_size = Vector2(140, 0)
		row.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0
		sl.max_value = 100
		sl.step = 5
		sl.value = float(s[key]) * 100.0
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.custom_minimum_size = Vector2(300, 30)
		var val := UiKit.label("%d%%" % int(sl.value), 22, UiKit.INK_SOFT)
		val.custom_minimum_size = Vector2(70, 0)
		sl.value_changed.connect(func(x: float):
			Game.settings[key] = x / 100.0
			val.text = "%d%%" % int(x)
			Audio.apply_volumes()
			if key == "sfx":
				Audio.play("pearl", 0.0, -6.0))
		row.add_child(sl)
		row.add_child(val)
		v.add_child(row)
	for item in [["fullscreen", "全螢幕"], ["shake", "畫面震動"], ["brush_range", "顯示畫筆可及範圍"], ["hints", "顯示操作提示"]]:
		var key: String = item[0]
		var cb := CheckButton.new()
		cb.text = item[1]
		cb.button_pressed = bool(s[key])
		cb.add_theme_font_size_override("font_size", 24)
		cb.toggled.connect(func(on: bool):
			Game.settings[key] = on
			Audio.play("click")
			Game.apply_settings())
		v.add_child(cb)
	v.add_child(UiKit.label("提示：設定會自動保存。按 F11 也可切換全螢幕。", 18, UiKit.INK_SOFT))
	var back := UiKit.button("返回", func():
		Game.save_settings()
		root.queue_free()
		if on_close.is_valid():
			on_close.call())
	v.add_child(back)
	back.grab_focus.call_deferred()
	return root

const HELP_TEXT := [
	["移動", "A / D 或 ← / →"],
	["跳躍", "空白鍵 / W / ↑（按住跳得更高；學會「輕身」後可二段跳）"],
	["下穿竹台", "在竹製平台上按 S / ↓"],
	["畫墨", "按住滑鼠左鍵拖曳：畫出可以站立的墨跡（消耗墨量）"],
	["朱砂斬", "滑鼠右鍵（或 J）：朝游標方向揮出朱砂筆鋒，攻擊敵人、劈開破紙牆"],
	["換墨", "Q / Tab：切換一般墨與金墨（金墨會把你彈得很高）"],
	["清除墨跡", "R：收回自己畫的所有墨跡"],
	["互動", "E / F：與角色對話、閱讀題字"],
	["暫停", "Esc / P：暫停、存檔、設定、重新開始"],
]

const TIPS := [
	"墨量會自動回復，站在地上回得更快；碰觸「硯台」會立刻補滿並記錄進度。",
	"墨跡只會存在幾秒，畫完記得快點走過去。",
	"每一卷藏有 3 枚印章。有些藏在「留白」的牆後——看起來是牆，未必是牆。",
	"踩踏敵人或用朱砂斬都能擊退牠們，敵人會掉落墨珠。",
	"墨珠可在長卷地圖的「硯台工坊」升級能力。",
	"蠹魚會啃食墨跡，別讓牠們爬上你的橋。",
]

static func help(parent: Node, on_close: Callable = Callable()) -> Control:
	var m := UiKit.modal(parent, "操作說明", Vector2(860, 0))
	var root: Control = m[0]
	var v: VBoxContainer = m[1]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	for row in HELP_TEXT:
		grid.add_child(UiKit.label(row[0], 22, UiKit.CINNABAR))
		var l := UiKit.label(row[1], 21)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(640, 0)
		grid.add_child(l)
	v.add_child(grid)
	v.add_child(HSeparator.new())
	for tip in TIPS:
		var l := UiKit.label("・" + tip, 19, UiKit.INK_SOFT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(800, 0)
		v.add_child(l)
	var back := UiKit.button("返回", func():
		root.queue_free()
		if on_close.is_valid():
			on_close.call())
	v.add_child(back)
	back.grab_focus.call_deferred()
	return root

static func achievements(parent: Node, on_close: Callable = Callable()) -> Control:
	var m := UiKit.modal(parent, "成就與收藏", Vector2(860, 0))
	var root: Control = m[0]
	var v: VBoxContainer = m[1]
	var got := 0
	for id in Game.ACHIEVEMENTS:
		if Game.has_achievement(id):
			got += 1
	v.add_child(UiKit.label("已達成 %d / %d" % [got, Game.ACHIEVEMENTS.size()], 22, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(800, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for id in Game.ACHIEVEMENTS:
		var a: Dictionary = Game.ACHIEVEMENTS[id]
		var has := Game.has_achievement(id)
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(380, 64)
		var title := ("◆ " if has else "◇ ") + (str(a["name"]) if (has or not a["hidden"]) else "？？？")
		box.add_child(UiKit.label(title, 23, UiKit.CINNABAR if has else UiKit.INK_SOFT))
		var desc := str(a["desc"]) if (has or not a["hidden"]) else "隱藏成就——繼續探索吧。"
		var dl := UiKit.label(desc, 18, UiKit.INK if has else Color(0.4, 0.38, 0.36))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(370, 0)
		box.add_child(dl)
		grid.add_child(box)
	var back := UiKit.button("返回", func():
		root.queue_free()
		if on_close.is_valid():
			on_close.call())
	v.add_child(back)
	back.grab_focus.call_deferred()
	return root
