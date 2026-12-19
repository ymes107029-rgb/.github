class_name Panels
extends RefCounted
## 可重用面板：設定、操作說明、存讀檔欄位。

static func _row(label_text: String, ctrl: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var l := UIKit.label(label_text, 18, UIKit.C_TEXT)
	l.custom_minimum_size.x = 170
	h.add_child(l)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(ctrl)
	return h

static func _slider(key: String, mn: float, mx: float, step: float, fmt: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.value = Game.settings[key]
	s.custom_minimum_size = Vector2(280, 24)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	var v := UIKit.label(fmt.call(s.value), 16, UIKit.C_ACCENT)
	v.custom_minimum_size.x = 64
	s.value_changed.connect(func(val: float):
		Game.settings[key] = val
		v.text = fmt.call(val)
		Game.apply_settings())
	h.add_child(s)
	h.add_child(v)
	return h

static func _check(key: String, text: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = Game.settings[key]
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 18)
	c.toggled.connect(func(b: bool):
		Game.settings[key] = b
		Game.apply_settings())
	return c

static func settings_panel(on_close: Callable) -> Control:
	var p := UIKit.panel(Vector2(680, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UIKit.label("設定", 30, UIKit.C_ACCENT, true, HORIZONTAL_ALIGNMENT_CENTER))
	var pct := func(x: float) -> String: return "%d%%" % int(x * 100.0)
	v.add_child(_row("主音量", _slider("master_volume", 0.0, 1.0, 0.05, pct)))
	v.add_child(_row("音樂音量", _slider("music_volume", 0.0, 1.0, 0.05, pct)))
	v.add_child(_row("音效音量", _slider("sfx_volume", 0.0, 1.0, 0.05, pct)))
	v.add_child(_row("滑鼠靈敏度", _slider("mouse_sensitivity", 0.0008, 0.006, 0.0002, func(x: float): return "%.1f" % (x * 1000.0))))
	v.add_child(_row("視野角度 (FOV)", _slider("fov", 55.0, 100.0, 1.0, func(x: float): return "%d°" % int(x))))
	v.add_child(_row("可視距離", _slider("view_distance", 0.5, 1.5, 0.1, func(x: float): return "×%.1f" % x)))
	var ob := OptionButton.new()
	ob.add_item("低（無陰影，省效能）", 0)
	ob.add_item("中（建議）", 1)
	ob.add_item("高（遠距陰影、抗鋸齒）", 2)
	ob.select(Game.settings["quality"])
	ob.focus_mode = Control.FOCUS_NONE
	ob.item_selected.connect(func(i: int):
		Game.settings["quality"] = i
		Game.apply_settings())
	v.add_child(_row("畫質", ob))
	var asv := OptionButton.new()
	for m in [0, 2, 3, 5, 10]:
		asv.add_item("關閉" if m == 0 else "每 %d 分鐘" % m, m)
	for i in asv.item_count:
		if asv.get_item_id(i) == int(Game.settings["autosave_minutes"]):
			asv.select(i)
	asv.focus_mode = Control.FOCUS_NONE
	asv.item_selected.connect(func(i: int): Game.settings["autosave_minutes"] = asv.get_item_id(i))
	v.add_child(_row("自動存檔", asv))
	v.add_child(_check("fullscreen", "全螢幕"))
	v.add_child(_check("invert_y", "反轉滑鼠 Y 軸"))
	v.add_child(_check("show_fps", "顯示 FPS"))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(UIKit.button("完成", func():
		Game.save_settings()
		on_close.call(), 20, 160))
	v.add_child(UIKit.spacer(4))
	v.add_child(hb)
	return p

static func controls_panel(on_close: Callable) -> Control:
	var p := UIKit.panel(Vector2(720, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(UIKit.label("操作說明", 30, UIKit.C_ACCENT, true, HORIZONTAL_ALIGNMENT_CENTER))
	var rows := [
		["W A S D", "移動"], ["Shift", "奔跑（消耗體力）"], ["空白鍵", "跳躍／游泳上浮／起身／汽車手煞車"],
		["Ctrl", "蹲下（按住）"], ["滑鼠", "轉動視角（鏡頭不會穿牆）"], ["滾輪", "拉近／拉遠鏡頭"], ["V", "切換第一／第三人稱"],
		["E", "互動：拾取、開門、交談、上下車、搜尋、使用家具"], ["Q", "使用手持工具（斧頭／鎬／釣竿／望遠鏡）"],
		["F", "手電筒／車燈"], ["Tab", "背包"], ["M", "世界地圖"], ["J", "任務日誌"], ["B", "建造模式（左鍵放置、右鍵拆除、R 旋轉、滾輪切換）"], ["G", "建造模式中：開啟零件選單"],
		["H", "汽車喇叭"], ["Esc", "暫停選單"], ["F5", "快速存檔"],
	]
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	g.add_theme_constant_override("v_separation", 4)
	for r in rows:
		var k := UIKit.label(r[0], 17, UIKit.C_ACCENT, true)
		k.custom_minimum_size.x = 110
		g.add_child(k)
		g.add_child(UIKit.label(r[1], 17, UIKit.C_TEXT))
	v.add_child(g)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(UIKit.button("返回", on_close, 20, 160))
	v.add_child(UIKit.spacer(6))
	v.add_child(hb)
	return p

static func format_time(h: float) -> String:
	return "%02d:%02d" % [int(h), int((h - int(h)) * 60.0)]

## 存讀檔面板。mode: "save" / "load"
static func slots_panel(mode: String, on_pick: Callable, on_close: Callable) -> Control:
	var p := UIKit.panel(Vector2(640, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UIKit.label("儲存遊戲" if mode == "save" else "讀取遊戲", 30, UIKit.C_ACCENT, true, HORIZONTAL_ALIGNMENT_CENTER))
	var slots := ["slot1", "slot2", "slot3"] if mode == "save" else ["auto", "slot1", "slot2", "slot3"]
	for s in slots:
		var info := SaveSystem.slot_info(s)
		var name_txt: String = {"auto": "自動存檔", "slot1": "存檔 1", "slot2": "存檔 2", "slot3": "存檔 3"}[s]
		var txt := name_txt
		if info.is_empty():
			txt += "　—　（空）"
		else:
			var t := Time.get_datetime_dict_from_unix_time(int(info["stamp"]))
			txt += "　第 %d 天 %s　$%d　遊玩 %d 分　(%04d-%02d-%02d %02d:%02d UTC)" % [info["day"], format_time(info["time"]), info["money"], int(info["play"] / 60.0), t["year"], t["month"], t["day"], t["hour"], t["minute"]]
		var b := UIKit.button(txt, func(): on_pick.call(s), 17)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = (mode == "load" and info.is_empty())
		v.add_child(b)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(UIKit.button("返回", on_close, 20, 160))
	v.add_child(hb)
	return p
