class_name HUD
extends Control
## 遊戲中的抬頭顯示：日期時間、金錢、體力、快捷列、訊息、任務追蹤、區域名稱

var date_l: Label
var time_l: Label
var money_l: Label
var weather_icon: TextureRect
var season_icon: TextureRect
var energy_box: Control
var hotbar: HBoxContainer
var toast_box: VBoxContainer
var quest_box: VBoxContainer
var region_l: Label
var hint_l: Label
var _last_region := ""
var _toasts: Array = []
var _top: PanelContainer
var tip: PanelContainer
var tip_l: Label

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func build() -> void:
	KitClear.run(self)
	# ---- 左上：時間面板 ----
	_top = PanelContainer.new()
	_top.position = Vector2(12, 10)
	_top.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/panel.png", 10, 2, 2))
	add_child(_top)
	var v := UIKit.vbox(2)
	_top.add_child(v)
	var r1 := UIKit.hbox(6)
	season_icon = UIKit.icon(Data.ui_icon("s0"), 26)
	weather_icon = UIKit.icon(Data.ui_icon("sun"), 26)
	date_l = UIKit.label("", 17)
	r1.add_child(season_icon); r1.add_child(date_l); r1.add_child(weather_icon)
	v.add_child(r1)
	var r2 := UIKit.hbox(6)
	r2.add_child(UIKit.icon(Data.ui_icon("clock"), 22))
	time_l = UIKit.label("", 20, UITheme.INK)
	r2.add_child(time_l)
	v.add_child(r2)
	var r3 := UIKit.hbox(6)
	r3.add_child(UIKit.icon(Data.ui_icon("coin"), 22))
	money_l = UIKit.label("", 20, Color("9a6a10"))
	r3.add_child(money_l)
	v.add_child(r3)
	# ---- 右下：體力 ----
	energy_box = Control.new()
	energy_box.position = Vector2(1280 - 78, 720 - 190)
	add_child(energy_box)
	# ---- 下方快捷列 ----
	hotbar = UIKit.hbox(2)
	hotbar.position = Vector2((1280 - 10 * 58) / 2.0, 720 - 66)
	add_child(hotbar)
	# ---- 訊息 ----
	toast_box = UIKit.vbox(2)
	toast_box.position = Vector2(12, 720 - 130 - 160)
	toast_box.size = Vector2(520, 160)
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)
	# ---- 任務追蹤 ----
	quest_box = UIKit.vbox(2)
	quest_box.position = Vector2(1280 - 330, 10)
	quest_box.custom_minimum_size = Vector2(318, 0)
	quest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(quest_box)
	# ---- 區域名稱 ----
	region_l = UIKit.label("", 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	region_l.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.05))
	region_l.add_theme_constant_override("outline_size", 8)
	region_l.position = Vector2(1280 / 2.0 - 200, 110)
	region_l.size = Vector2(400, 50)
	region_l.modulate.a = 0
	add_child(region_l)
	# 操作提示
	hint_l = UIKit.label("", 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	hint_l.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.03))
	hint_l.add_theme_constant_override("outline_size", 5)
	hint_l.position = Vector2(1280 / 2.0 - 300, 720 - 96)
	hint_l.size = Vector2(600, 24)
	add_child(hint_l)
	# 物品提示框
	tip = PanelContainer.new()
	tip.add_theme_stylebox_override("panel", UITheme.tooltip_box())
	tip.visible = false
	tip_l = UIKit.label("", 15)
	tip.add_child(tip_l)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tip)
	# 信號
	if not GameManager.money_changed.is_connected(_on_money):
		GameManager.money_changed.connect(_on_money)
		GameManager.energy_changed.connect(func(_v): _refresh_energy())
		GameManager.message.connect(_on_message)
		GameManager.toast.connect(func(t): _push_toast(t, "info"))
		InventoryManager.changed.connect(refresh_hotbar)
		InventoryManager.selected_changed.connect(func(_i): refresh_hotbar())
		QuestManager.quest_updated.connect(refresh_quests)
		WeatherManager.weather_changed.connect(func(_w): _refresh_time())
		TimeManager.minute_changed.connect(func(_m): _refresh_time())
		TimeManager.day_started.connect(_refresh_time)
	_on_money(GameManager.money)
	_refresh_energy()
	_refresh_time()
	refresh_hotbar()
	refresh_quests()

func _on_money(v: int) -> void:
	money_l.text = UIKit.money_text(v)

func _refresh_time() -> void:
	if date_l == null: return
	date_l.text = "%s %d日 %s" % [Data.season_names[TimeManager.season] + "季", TimeManager.day, TimeManager.weekday_name()]
	time_l.text = TimeManager.clock_text()
	season_icon.texture = Data.ui_icon("s%d" % TimeManager.season)
	weather_icon.texture = Data.ui_icon(WeatherManager.ICONS[WeatherManager.today])

func _refresh_energy() -> void:
	if energy_box == null: return
	KitClear.run(energy_box)
	var h := 130.0
	var bg := ColorRect.new()
	bg.color = Color(0.25, 0.15, 0.08, 0.85)
	bg.position = Vector2(4, 0)
	bg.size = Vector2(30, h)
	energy_box.add_child(bg)
	var frac := clampf(GameManager.energy / float(GameManager.MAX_ENERGY), 0, 1)
	var fill := ColorRect.new()
	fill.color = Color("6ccf4a") if frac > 0.4 else (Color("f2b640") if frac > 0.2 else Color("e0583c"))
	fill.size = Vector2(22, (h - 8) * frac)
	fill.position = Vector2(8, 4 + (h - 8) * (1.0 - frac))
	energy_box.add_child(fill)
	var ic := UIKit.icon(Data.ui_icon("energy"), 28)
	ic.position = Vector2(5, h + 2)
	energy_box.add_child(ic)
	var n := UIKit.label(str(int(GameManager.energy)), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	n.add_theme_constant_override("outline_size", 4)
	n.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.05))
	n.position = Vector2(-6, h + 30)
	n.size = Vector2(52, 20)
	energy_box.add_child(n)

func refresh_hotbar() -> void:
	if hotbar == null: return
	KitClear.run(hotbar)
	for i in InventoryManager.HOTBAR:
		var s = InventoryManager.slots[i]
		var sl := UIKit.slot("" if s == null else s.id, 0 if s == null else s.n, i == InventoryManager.selected, 56)
		var k := UIKit.label(str((i + 1) % 10), 12, Color("fff2cf"))
		k.add_theme_constant_override("outline_size", 3)
		k.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.05))
		k.position = Vector2(5, 2)
		sl.add_child(k)
		if s != null and Data.item(s.id).get("cat", "") == "tool":
			var t: String = Data.item(s.id).tool
			var d: int = GameManager.tool_dur.get(t, 1)
			var mx: int = GameManager.max_dur(t)
			var bar := ColorRect.new()
			bar.color = Color("6ccf4a") if d > mx * 0.3 else Color("e0583c")
			bar.position = Vector2(8, 49)
			bar.size = Vector2(40.0 * clampf(d / float(mx), 0, 1), 3)
			sl.add_child(bar)
		var idx := i
		sl.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				InventoryManager.select(idx))
		sl.mouse_entered.connect(func():
			var ss = InventoryManager.slots[idx]
			if ss != null: show_tip(Data.item_name(ss.id)))
		sl.mouse_exited.connect(hide_tip)
		hotbar.add_child(sl)
	var s = InventoryManager.slots[InventoryManager.selected]
	if s != null:
		hint_l.text = Data.item_name(s.id)
		var it: Dictionary = Data.item(s.id)
		if it.get("cat", "") == "tool":
			hint_l.text = GameManager.tool_name(it.tool)
			if it.tool == "can":
				hint_l.text += "  水量 %d/%d" % [ToolActions.can_water(), ToolActions.CAN_CAP[GameManager.tool_level.can]]
	else:
		hint_l.text = ""

func show_tip(t: String) -> void:
	tip_l.text = t
	tip.visible = true
	tip.position = get_viewport().get_mouse_position() + Vector2(14, -50)

func hide_tip() -> void:
	tip.visible = false

func refresh_quests() -> void:
	if quest_box == null: return
	KitClear.run(quest_box)
	var n := 0
	for qid in QuestManager.active:
		if n >= 3: break
		n += 1
		var q := QuestManager.qdef(qid)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/panel.png", 8, 2, 0))
		var v := UIKit.vbox(0)
		v.add_child(UIKit.label("◆ " + q.title, 16, UITheme.INK))
		for t in QuestManager.progress_text(qid):
			var l := UIKit.label("   " + t, 13, UITheme.INK_SOFT)
			v.add_child(l)
		p.add_child(v)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		quest_box.add_child(p)

func _on_message(text: String, kind: String) -> void:
	_push_toast(text, kind)

func _push_toast(text: String, kind: String) -> void:
	if toast_box == null: return
	var col := Color.WHITE
	match kind:
		"warn": col = Color("ffd5a0")
		"good": col = Color("c9ff9a")
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.13, 0.07, 0.82)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 3; sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l := UIKit.label(text, 16, col)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.add_child(p)
	while toast_box.get_child_count() > 6:
		toast_box.get_child(0).queue_free()
		toast_box.remove_child(toast_box.get_child(0))
	var tw := p.create_tween()
	tw.tween_interval(4.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)

func _process(_d: float) -> void:
	var main = GameManager.main
	if main == null or not main.started or main.player == null: return
	var rid: String = "" if main.in_interior else GameManager.region_at(main.player.cell())
	if main.in_interior:
		rid = "_in"
	if rid != _last_region and rid != "" and rid != "_in":
		_last_region = rid
		region_l.text = Data.world.regions[rid].name
		var tw := create_tween()
		tw.tween_property(region_l, "modulate:a", 1.0, 0.4)
		tw.tween_interval(1.8)
		tw.tween_property(region_l, "modulate:a", 0.0, 0.8)
	elif rid == "_in":
		_last_region = ""
	_top.modulate.a = 1.0
