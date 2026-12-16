extends Control
## 燈籠城地圖：選擇夜晚、查看紀錄、在「影坊」購買升級。

const NODE_POS := {
	1: Vector2(0.14, 0.72), 2: Vector2(0.3, 0.5), 3: Vector2(0.46, 0.68),
	4: Vector2(0.6, 0.42), 5: Vector2(0.76, 0.24), 6: Vector2(0.9, 0.62),
}

var selected := 1
var map_view: MapView
var info_box: VBoxContainer
var header: Label
var toast: Label
var shop_layer: Control
var _toast_t := 0.0

class MapView extends Control:
	var t := 0.0
	var unlocked := 1
	var hidden_ok := false
	var selected := 1
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
	func p(id: int) -> Vector2:
		return Vector2(NODE_POS[id].x * size.x, NODE_POS[id].y * size.y)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.06, 0.05, 0.08))
		# 宣紙底與河流
		draw_rect(r.grow(-12), Color(0.16, 0.12, 0.1), false, 3.0)
		var river := PackedVector2Array()
		for i in 41:
			var x := float(i) / 40.0
			river.append(Vector2(x * size.x, size.y * (0.86 - x * 0.35 + sin(x * 9.0) * 0.04)))
		draw_polyline(river, Color(0.12, 0.2, 0.35), 26.0, true)
		draw_polyline(river, Color(0.18, 0.3, 0.5, 0.6), 8.0, true)
		# 房舍剪影
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		for i in 70:
			var c := Vector2(rng.randf() * size.x, rng.randf_range(0.1, 0.95) * size.y)
			var w := rng.randf_range(18, 46)
			var h := rng.randf_range(12, 26)
			draw_rect(Rect2(c, Vector2(w, h)), Color(0.1, 0.09, 0.12))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(w + 6, 0), c + Vector2(w * 0.5, -h * 0.6)]), Color(0.13, 0.11, 0.15))
			if rng.randf() < 0.35:
				var a := 0.5 + sin(t * 2.0 + i) * 0.3
				draw_circle(c + Vector2(w * 0.5, h * 0.5), 3.0, Color(1.0, 0.6, 0.25, a))
		# 路線
		for id in range(1, 5):
			var col := Color(0.9, 0.6, 0.3, 0.8) if id < unlocked else Color(0.35, 0.3, 0.3, 0.5)
			_dashed(p(id), p(id + 1), col)
		if hidden_ok:
			_dashed(p(5), p(6), Color(0.7, 0.5, 1.0, 0.8))
		# 夜晚節點光暈
		for id in NODE_POS:
			if id == 6 and not hidden_ok:
				continue
			var open: bool = id <= unlocked or (id == 6 and hidden_ok)
			var glow := Color(1.0, 0.6, 0.25) if id != 6 else Color(0.7, 0.5, 1.0)
			if not open:
				glow = Color(0.35, 0.32, 0.32)
			var pulse := 1.0 + sin(t * 3.0 + id) * 0.08
			if id == selected:
				draw_circle(p(id), 58 * pulse, Color(glow, 0.18))
			draw_circle(p(id), 40 * pulse, Color(glow, 0.25))
	func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
		var n := int(a.distance_to(b) / 18.0)
		for i in n:
			if i % 2 == 0:
				draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), col, 4.0)

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Game.data.is_empty():
		Game.data = Game.default_data()
	Audio.play_music("mus_title")
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 2.0
	root.add_child(left)
	var top := MarginContainer.new()
	top.add_theme_constant_override("margin_left", 24)
	top.add_theme_constant_override("margin_top", 16)
	left.add_child(top)
	header = UIKit.label("", 26, Color(1.0, 0.85, 0.6))
	top.add_child(header)
	map_view = MapView.new()
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.unlocked = int(Game.data["unlocked"])
	map_view.hidden_ok = Game.hidden_unlocked()
	left.add_child(map_view)
	map_view.resized.connect(_place_nodes)
	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(520, 0)
	root.add_child(right)
	info_box = UIKit.vbox(12)
	info_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	right.add_child(info_box)
	toast = UIKit.label("", 26, Color(1.0, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
	toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast.position = Vector2(-500, -70)
	toast.size = Vector2(1000, 40)
	toast.add_theme_constant_override("outline_size", 6)
	toast.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(toast)
	selected = clampi(int(Game.data["unlocked"]), 1, Game.normal_level_count())
	if Game.hidden_unlocked() and not Game.data["cleared"].has(6):
		selected = 6
	_refresh()
	_place_nodes.call_deferred()
	if Game.all_fragments() and not Game.data["cleared"].has(Game.normal_level_count()):
		show_toast("十片皮影殘片都找到了……擊敗燈主之後，戲台之後似乎會有什麼。")

func _place_nodes() -> void:
	for c in map_view.get_children():
		c.queue_free()
	for id in NODE_POS:
		var lv := Game.level_def(id)
		if lv.is_empty():
			continue
		if id == 6 and not Game.hidden_unlocked():
			continue
		var open: bool = id <= int(Game.data["unlocked"]) or id == 6
		var b := Button.new()
		b.text = ("第%s夜" % ["一", "二", "三", "四", "終", "隱"][id - 1]) if open else "？"
		if id == 5: b.text = "終夜" if open else "？"
		if id == 6: b.text = "隱夜"
		b.custom_minimum_size = Vector2(110, 56)
		b.add_theme_font_size_override("font_size", 24)
		b.disabled = not open
		b.position = map_view.p(id) - Vector2(55, 28)
		b.pressed.connect(func():
			Audio.sfx("ui_click", -4.0)
			selected = id
			_refresh())
		map_view.add_child(b)
		var st := UIKit.label("★".repeat(int(Game.data["stars"].get(str(id), 0))) + "☆".repeat(3 - int(Game.data["stars"].get(str(id), 0))), 22, Color(1.0, 0.8, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
		st.position = map_view.p(id) + Vector2(-60, 32)
		st.size = Vector2(120, 30)
		map_view.add_child(st)

func _refresh() -> void:
	map_view.selected = selected
	var d := Game.data
	var stars := 0
	for k in d["stars"]:
		stars += int(d["stars"][k])
	header.text = "燈籠城　｜　銅錢 %d　｜　★ %d / 18　｜　皮影殘片 %d / %d　｜　黑貓 %d / %d" % [
		d["coins"], stars, d["fragments"].size(), Game.TOTAL_FRAGMENTS, d["cats"].size(), Game.TOTAL_CATS]
	for c in info_box.get_children():
		c.queue_free()
	var lv := Game.level_def(selected)
	info_box.add_child(UIKit.title(lv.get("name", ""), 44))
	for line in lv.get("intro", []):
		var l := UIKit.label(line, 22, Color(0.85, 0.82, 0.78))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(460, 0)
		info_box.add_child(l)
	info_box.add_child(UIKit.label("◆ " + String(lv.get("goal", "")), 22, Color(1.0, 0.78, 0.4)))
	var key := str(selected)
	var best := float(d["best_time"].get(key, 0.0))
	var frag_here := 0
	for f in d["fragments"]:
		if String(f).begins_with(key):
			frag_here += 1
	var rec := "最佳紀錄：%s　｜　評價 %s" % [
		("%02d:%02d" % [int(best) / 60, int(best) % 60]) if best > 0 else "——",
		"★".repeat(int(d["stars"].get(key, 0))) + "☆".repeat(3 - int(d["stars"].get(key, 0)))]
	info_box.add_child(UIKit.label(rec, 22))
	if selected <= 5:
		info_box.add_child(UIKit.label("本夜殘片 %d / 2　｜　黑貓 %s" % [frag_here, "已找到" if d["cats"].has(selected) else "未找到"], 22))
	var go := UIKit.button("出發", func(): Game.start_level(selected), 460, 30)
	info_box.add_child(go)
	info_box.add_child(HSeparator.new())
	info_box.add_child(UIKit.button("影坊（升級能力）", _open_shop, 460))
	info_box.add_child(UIKit.button("儲存進度", func():
		if Game.save_current():
			show_toast("已儲存到存檔 %d。" % (Game.slot + 1))
		else:
			show_toast("目前沒有使用中的存檔位置。"), 460))
	info_box.add_child(UIKit.button("操作說明", _open_help, 460))
	if d["endings"]["normal"] or d["endings"]["true"]:
		info_box.add_child(UIKit.button("回顧結局", func(): Game.goto_ending("true" if d["endings"]["true"] else "normal"), 460))
	info_box.add_child(UIKit.button("返回主選單", func():
		Game.save_current()
		Game.goto_title(), 460))
	UIKit.focus_first(info_box)
	_place_nodes()

func show_toast(t: String) -> void:
	toast.text = t
	_toast_t = 3.5

func _process(delta: float) -> void:
	_toast_t -= delta
	toast.modulate.a = lerpf(toast.modulate.a, 1.0 if _toast_t > 0 else 0.0, 1.0 - exp(-6.0 * delta))

func _open_help() -> void:
	var ov := UIKit.overlay(0.75)
	add_child(ov)
	var h := HelpPanel.new()
	UIKit.center_of(ov).add_child(h)
	h.closed.connect(ov.queue_free)

func _open_shop() -> void:
	shop_layer = UIKit.overlay(0.75)
	add_child(shop_layer)
	_fill_shop()

func _fill_shop() -> void:
	var cc := UIKit.center_of(shop_layer)
	for c in cc.get_children():
		c.queue_free()
	var p := UIKit.panel(Vector2(980, 0))
	cc.add_child(p)
	UIKit.pop_in(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	v.add_child(UIKit.title("影坊", 52))
	v.add_child(UIKit.label("老皮影匠用銅錢替你修補身形。持有銅錢：%d" % Game.data["coins"], 24, Color(1.0, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER))
	for key in Game.UPGRADES:
		var u: Dictionary = Game.UPGRADES[key]
		var h := UIKit.hbox(16)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		var lvl := Game.up(key)
		var name_l := UIKit.label("%s  %s" % [u["name"], "◆".repeat(lvl) + "◇".repeat(2 - lvl)], 26, Color(1.0, 0.78, 0.4))
		name_l.custom_minimum_size = Vector2(240, 0)
		h.add_child(name_l)
		var desc := UIKit.label(u["desc"], 22)
		desc.custom_minimum_size = Vector2(430, 0)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(desc)
		var cost := Game.upgrade_cost(key)
		var b := UIKit.button("已滿級" if cost < 0 else "購買 %d" % cost, func():
			if Game.buy_upgrade(key):
				Audio.sfx("coin", 0.0)
				_fill_shop()
				_refresh()
			else:
				Audio.sfx("suspicious", -6.0), 200, 22)
		b.disabled = cost < 0 or int(Game.data["coins"]) < cost
		h.add_child(b)
		v.add_child(h)
	if Game.has_cat_bonus():
		v.add_child(UIKit.label("◆ 五隻黑貓都認得你了：「貓步」生效，所有腳步聲再降低 20%。", 22, Color(0.7, 1.0, 0.6), HORIZONTAL_ALIGNMENT_CENTER))
	else:
		v.add_child(UIKit.label("傳說找齊城裡的五隻黑貓，就能學會「貓步」……（%d / 5）" % Game.data["cats"].size(), 22, Color(0.7, 0.7, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UIKit.button("離開影坊", func(): shop_layer.queue_free(), 260))
	UIKit.focus_first(v)
