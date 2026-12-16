extends Control
## 飛行介面：速度、高度、耐久、風能、任務資訊、目標指示、小地圖、提示與通知。

var glider: Glider
var cam: Camera3D
var targets: Array = []          # [{pos, col, label}]
var mission_title := ""
var mission_line := ""
var timer_text := ""
var rival_text := ""
var hint_text := ""
var region_name := ""
var stall_warn := 0.0
var damage_flash := 0.0
var boost_flash := 0.0
var _toasts: Array = []          # [{text, col, t}]
var _banner := {"title": "", "sub": "", "t": 0.0}
var _countdown := ""
var _count_t := 0.0
var markers_map: Array = []      # 小地圖上的任務光柱 [pos, col]
var font: Font

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = Game.font

func toast(text: String, col: Color = Color(1, 1, 1)) -> void:
	_toasts.append({"text": text, "col": col, "t": 3.5})
	if _toasts.size() > 5:
		_toasts.pop_front()

func banner(title: String, sub: String = "", dur: float = 3.0) -> void:
	_banner = {"title": title, "sub": sub, "t": dur}

func countdown(text: String) -> void:
	_countdown = text
	_count_t = 0.9

func _process(delta: float) -> void:
	for t in _toasts:
		t["t"] -= delta
	_toasts = _toasts.filter(func(t): return t["t"] > 0.0)
	_banner["t"] = float(_banner["t"]) - delta
	_count_t = max(0.0, _count_t - delta)
	damage_flash = max(0.0, damage_flash - delta * 2.0)
	boost_flash = max(0.0, boost_flash - delta * 3.0)
	queue_redraw()

func _text(pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, outline := true) -> void:
	if outline:
		draw_string_outline(font, pos, s, align, width, size, 6, Color(0.1, 0.12, 0.22, 0.55))
	draw_string(font, pos, s, align, width, size, col)

func _draw() -> void:
	if glider == null:
		return
	var vs := get_viewport_rect().size
	# 受傷紅框
	if damage_flash > 0.0:
		var c := Color(0.9, 0.2, 0.15, damage_flash * 0.35)
		draw_rect(Rect2(0, 0, vs.x, 18), c)
		draw_rect(Rect2(0, vs.y - 18, vs.x, 18), c)
		draw_rect(Rect2(0, 0, 18, vs.y), c)
		draw_rect(Rect2(vs.x - 18, 0, 18, vs.y), c)
	_draw_targets(vs)
	_draw_gauges(vs)
	_draw_minimap(Vector2(vs.x - 110, 115), 92.0)
	# 任務資訊（左上）
	var y := 44.0
	if mission_title != "":
		draw_rect(Rect2(16, 14, 430, 64 + (26 if rival_text != "" else 0)), Color(0.1, 0.13, 0.25, 0.42), true)
		_text(Vector2(30, y), mission_title, 24, Color(1.0, 0.88, 0.55))
		if timer_text != "":
			_text(Vector2(30, y), timer_text, 24, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_RIGHT, 400)
		y += 28
		_text(Vector2(30, y), mission_line, 19, Color(0.95, 0.97, 1.0))
		y += 26
		if rival_text != "":
			_text(Vector2(30, y), rival_text, 19, Color(0.75, 0.85, 1.0))
	elif region_name != "":
		_text(Vector2(26, 42), region_name, 22, Color(1, 1, 1, 0.85))
	# 提示
	if hint_text != "" and Game.settings["hints"]:
		var w := minf(vs.x - 200.0, 760.0)
		var r := Rect2((vs.x - w) * 0.5, vs.y - 210, w, 56)
		draw_rect(r, Color(0.1, 0.13, 0.25, 0.55), true)
		_text(Vector2(r.position.x, r.position.y + 36), hint_text, 21, Color(1, 1, 0.92), HORIZONTAL_ALIGNMENT_CENTER, w, false)
	# 失速警告
	if glider.speed < Glider.STALL_SPEED + 2.0 and not glider.frozen:
		var a := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)
		_text(Vector2(0, vs.y * 0.36), "失速！壓低機頭取得速度", 30, Color(1.0, 0.45, 0.3, a), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# 通知
	var ty := vs.y * 0.25
	for t in _toasts:
		var a := clampf(float(t["t"]) / 0.6, 0.0, 1.0)
		var col: Color = t["col"]
		col.a = a
		_text(Vector2(0, ty), t["text"], 26, col, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		ty += 36
	# 大標題
	if float(_banner["t"]) > 0.0:
		var a := clampf(float(_banner["t"]) / 0.8, 0.0, 1.0)
		_text(Vector2(0, vs.y * 0.17), _banner["title"], 48, Color(1, 0.95, 0.85, a), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		if _banner["sub"] != "":
			_text(Vector2(0, vs.y * 0.17 + 42), _banner["sub"], 24, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	if _count_t > 0.0:
		var sc := 1.0 + (0.9 - _count_t) * 0.6
		_text(Vector2(0, vs.y * 0.45), _countdown, int(90 * sc), Color(1, 0.85, 0.4, clampf(_count_t * 2.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, vs.x)

func _bar(pos: Vector2, w: float, h: float, frac: float, col: Color, label: String) -> void:
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.1, 0.13, 0.25, 0.5), true)
	draw_rect(Rect2(pos + Vector2(2, 2), Vector2((w - 4) * clampf(frac, 0.0, 1.0), h - 4)), col, true)
	_text(pos + Vector2(6, h - 5), label, 16, Color(1, 1, 1))

func _draw_gauges(vs: Vector2) -> void:
	var base := Vector2(28, vs.y - 120)
	draw_rect(Rect2(base - Vector2(12, 14), Vector2(300, 118)), Color(0.1, 0.13, 0.25, 0.38), true)
	var spd := int(glider.speed * 3.6)
	_text(base + Vector2(0, 32), "%d" % spd, 44, Color(1, 1, 1))
	_text(base + Vector2(96, 32), "公里/時", 18, Color(0.85, 0.9, 1.0))
	var alt := int(glider.global_position.y)
	_text(base + Vector2(180, 32), "高度 %d" % alt, 20, Color(0.85, 0.9, 1.0))
	var hull_frac := glider.hull / Game.stat_max_hull()
	var hc := Color(0.4, 0.85, 0.45).lerp(Color(0.95, 0.3, 0.25), 1.0 - hull_frac)
	_bar(base + Vector2(0, 48), 270, 20, hull_frac, hc, "機身 %d" % int(glider.hull))
	var bf := glider.boost / Game.stat_max_boost()
	var bc := Color(0.35, 0.85, 1.0).lerp(Color(1, 1, 1), boost_flash)
	if glider.boosting:
		bc = Color(0.6, 1.0, 0.95)
	_bar(base + Vector2(0, 74), 270, 20, bf, bc, "風能 %d" % int(glider.boost))
	if glider.updraft > 1.0:
		_text(base + Vector2(190, -4), "↑ 上升氣流", 18, Color(1.0, 0.95, 0.6))

func _draw_targets(vs: Vector2) -> void:
	if cam == null:
		return
	var center := vs * 0.5
	for t in targets:
		var p: Vector3 = t["pos"]
		var col: Color = t["col"]
		var dist := cam.global_position.distance_to(p)
		var behind := cam.is_position_behind(p)
		var sp := cam.unproject_position(p)
		var margin := 60.0
		var on_screen := not behind and sp.x > margin and sp.x < vs.x - margin and sp.y > margin and sp.y < vs.y - margin
		if on_screen:
			draw_arc(sp, 16, 0, TAU, 24, col, 3.0)
			_text(sp + Vector2(-60, -24), "%s %dm" % [t.get("label", ""), int(dist)], 18, col, HORIZONTAL_ALIGNMENT_CENTER, 120)
		else:
			var dir := (sp - center)
			if behind:
				dir = -dir
			if dir.length() < 1.0:
				dir = Vector2(0, -1)
			dir = dir.normalized()
			var edge := center + dir * minf((vs.x * 0.5 - margin) / max(abs(dir.x), 0.001), (vs.y * 0.5 - margin) / max(abs(dir.y), 0.001))
			var ang := dir.angle()
			var pts := PackedVector2Array([edge + Vector2(22, 0).rotated(ang), edge + Vector2(-10, 13).rotated(ang), edge + Vector2(-10, -13).rotated(ang)])
			draw_colored_polygon(pts, col)
			_text(edge - dir * 34 + Vector2(-50, 6), "%dm" % int(dist), 18, col, HORIZONTAL_ALIGNMENT_CENTER, 100)

func _draw_minimap(c: Vector2, r: float) -> void:
	draw_circle(c, r + 4, Color(0.1, 0.13, 0.25, 0.45))
	draw_circle(c, r, Color(0.82, 0.88, 0.97, 0.55))
	var scale := r / 700.0
	var gp := glider.global_position
	var rot := glider.yaw
	var to_map := func(w: Vector3) -> Vector2:
		var d := Vector2(w.x - gp.x, w.z - gp.z).rotated(rot)
		return d * scale
	for isl in WorldData.ISLANDS:
		if isl["kind"] == "hidden" and not Game.flag("true_end"):
			continue
		var m: Vector2 = to_map.call(isl["pos"])
		var rr: float = float(isl["r"]) * scale
		if m.length() - rr < r:
			var col := Color(0.45, 0.68, 0.38) if isl["kind"] == "grass" else (Color(0.55, 0.5, 0.45) if isl["kind"] == "rock" else Color(0.4, 0.4, 0.5))
			_clip_circle(c, r, m, max(rr, 2.5), col)
	for pl in WorldData.pillars():
		var m: Vector2 = to_map.call(Vector3(pl.x, 0, pl.z))
		if m.length() < r:
			draw_circle(c + m, max(pl.w * scale, 1.5), Color(0.5, 0.46, 0.42))
	for mk in markers_map:
		var m: Vector2 = to_map.call(mk[0])
		if m.length() > r - 6:
			m = m.normalized() * (r - 6)
		draw_circle(c + m, 5, mk[1])
	for t in targets:
		var m: Vector2 = to_map.call(t["pos"])
		if m.length() > r - 6:
			m = m.normalized() * (r - 6)
		draw_circle(c + m, 6, Color(0.1, 0.1, 0.2))
		draw_circle(c + m, 4.5, t["col"])
	# 玩家箭頭（永遠朝上）
	var pts := PackedVector2Array([c + Vector2(0, -10), c + Vector2(7, 8), c + Vector2(0, 4), c + Vector2(-7, 8)])
	draw_colored_polygon(pts, Color(0.95, 0.4, 0.25))
	var north: Vector2 = Vector2(0, -1).rotated(rot) * (r - 12)
	_text(c + north + Vector2(-9, 7), "北", 17, Color(0.95, 0.35, 0.25))

var _clip_poly := PackedVector2Array()

func _circle_poly(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		pts.append(c + Vector2(r, 0).rotated(TAU * i / n))
	return pts

func _clip_circle(c: Vector2, r: float, m: Vector2, rr: float, col: Color) -> void:
	if m.length() + rr <= r:
		draw_circle(c + m, rr, col)
		return
	if _clip_poly.is_empty():
		_clip_poly = _circle_poly(Vector2.ZERO, r, 48)
	for poly in Geometry2D.intersect_polygons(_circle_poly(m, rr, 24), _clip_poly):
		var moved := PackedVector2Array()
		for p in poly:
			moved.append(c + p)
		if moved.size() >= 3 and not Geometry2D.triangulate_polygon(moved).is_empty():
			draw_colored_polygon(moved, col)
