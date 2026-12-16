extends Control
## 大地圖：全世界俯視圖，顯示島嶼、區域、任務光柱、目前目標與玩家位置。按 M／Tab／Esc 關閉。

signal closed

var player_pos := Vector3.ZERO
var player_yaw := 0.0
var markers: Array = []
var targets: Array = []
var show_vortex := false
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	Audio.sfx("map")

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _input(event: InputEvent) -> void:
	if (event.is_action_pressed("map") or event.is_action_pressed("pause")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		_close()
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	closed.emit()
	queue_free()

func _draw() -> void:
	var vs := size
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.08, 0.1, 0.2, 0.6))
	var side := minf(vs.x, vs.y) - 90.0
	var origin := Vector2((vs.x - side) * 0.5, 60.0)
	var paper := Rect2(origin - Vector2(14, 14), Vector2(side + 28, side + 28))
	draw_rect(paper, Color(0.96, 0.93, 0.85))
	draw_rect(Rect2(origin, Vector2(side, side)), Color(0.82, 0.88, 0.96))
	var half := 1850.0
	var span := 2 * half
	var to_map := func(w: Vector3) -> Vector2:
		var v := Vector2((w.x + half) / span, (w.z + half) / span).clamp(Vector2(0.01, 0.01), Vector2(0.99, 0.99))
		return origin + v * side
	var sc := side / span
	var f := Game.font
	# 雲紋
	for i in 6:
		var y := origin.y + side * (i + 0.5) / 6.0
		draw_line(Vector2(origin.x + 10, y), Vector2(origin.x + side - 10, y + 6), Color(1, 1, 1, 0.35), 2.0)
	# 區域名稱
	for r in WorldData.REGIONS:
		var c: Vector2 = to_map.call(r["center"])
		draw_string(f, c + Vector2(-80, -side * 0.09), r["name"], HORIZONTAL_ALIGNMENT_CENTER, 160, 22, Color(0.35, 0.4, 0.55, 0.85))
	# 雷雲範圍
	draw_circle(to_map.call(Vector3(-1250, 0, 0)), 650.0 * sc, Color(0.35, 0.35, 0.45, 0.18))
	for isl in WorldData.ISLANDS:
		if isl["kind"] == "hidden":
			continue
		var c: Vector2 = to_map.call(isl["pos"])
		var col := Color(0.47, 0.7, 0.38) if isl["kind"] == "grass" else (Color(0.62, 0.58, 0.5) if isl["kind"] == "rock" else Color(0.42, 0.42, 0.5))
		draw_circle(c, max(float(isl["r"]) * sc, 3.0), col)
		draw_arc(c, max(float(isl["r"]) * sc, 3.0), 0, TAU, 24, col.darkened(0.3), 1.5)
		if float(isl["r"]) >= 50.0:
			draw_string(f, c + Vector2(-60, float(isl["r"]) * sc + 16), isl["name"], HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color(0.25, 0.28, 0.38))
	for pl in WorldData.pillars():
		draw_circle(to_map.call(Vector3(pl.x, 0, pl.z)), max(pl.w * sc, 1.5), Color(0.55, 0.5, 0.45))
	if show_vortex:
		var vc: Vector2 = to_map.call(WorldData.VORTEX)
		draw_arc(vc, WorldData.VORTEX_R * sc + 4.0 + sin(_t * 3.0) * 2.0, 0, TAU, 24, Color(0.4, 0.45, 0.9), 3.0)
		draw_string(f, vc + Vector2(-40, -12), "雲渦", HORIZONTAL_ALIGNMENT_CENTER, 80, 16, Color(0.3, 0.35, 0.8))
	for mk in markers:
		var c: Vector2 = to_map.call(mk[0])
		draw_circle(c, 7, Color(0.15, 0.15, 0.25))
		draw_circle(c, 5.5, mk[1])
	for t in targets:
		var c: Vector2 = to_map.call(t["pos"])
		var rr := 8.0 + sin(_t * 5.0) * 2.0
		draw_arc(c, rr, 0, TAU, 20, t["col"], 3.0)
	# 玩家
	var pc: Vector2 = to_map.call(player_pos)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw))
	var right := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([pc + fwd * 14, pc - fwd * 8 + right * 8, pc - fwd * 4, pc - fwd * 8 - right * 8])
	draw_colored_polygon(pts, Color(0.95, 0.4, 0.25))
	# 圖例
	var ly := origin.y + side + 30
	draw_string(f, Vector2(origin.x, ly), "● 新任務　", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.7, 0.2))
	draw_string(f, Vector2(origin.x + 110, ly), "● 已完成（可重玩）", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.35, 0.65, 0.95))
	draw_string(f, Vector2(origin.x + 300, ly), "○ 目前目標", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1))
	draw_string(f, Vector2(origin.x + side - 260, ly), "按 M 或點擊關閉", HORIZONTAL_ALIGNMENT_RIGHT, 260, 18, Color(1, 1, 1))
	draw_string(f, Vector2(origin.x + side - 40, origin.y + 30), "北↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.8, 0.3, 0.2))
