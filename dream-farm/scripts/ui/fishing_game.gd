extends Control
## 釣魚拉力小遊戲：按住空白鍵讓綠色區塊上升，追著魚直到進度條滿

signal finished(success)

var fish: Dictionary
var level := 0
var track_h := 360.0
var zone_h := 100.0
var zone_y := 0.0     # 區塊上緣
var zone_v := 0.0
var fish_y := 0.0
var fish_target := 0.0
var fish_speed := 90.0
var progress := 30.0
var t := 0.0
var done := false
var timer_change := 0.0

func setup(f: Dictionary, lv: int) -> void:
	fish = f
	level = lv
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	zone_h = 96.0 + lv * 16.0 - (int(f.rarity) - 1) * 6.0
	zone_y = track_h - zone_h
	fish_y = track_h / 2.0
	fish_speed = 70.0 + int(f.rarity) * 28.0
	AudioManager.sfx("reel")

func _process(delta: float) -> void:
	if done: return
	t += delta
	var up := Input.is_action_pressed("use_tool") or Input.is_action_pressed("move_up") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	zone_v += (-420.0 if up else 380.0) * delta
	zone_v = clampf(zone_v, -260, 260)
	zone_y += zone_v * delta
	if zone_y < 0: zone_y = 0; zone_v = maxf(0, zone_v * -0.3)
	if zone_y > track_h - zone_h: zone_y = track_h - zone_h; zone_v = minf(0, zone_v * -0.3)
	timer_change -= delta
	if timer_change <= 0 or absf(fish_y - fish_target) < 4:
		fish_target = randf_range(14, track_h - 14)
		timer_change = randf_range(0.4, 1.4)
	fish_y = move_toward(fish_y, fish_target, fish_speed * delta)
	var inside := fish_y >= zone_y and fish_y <= zone_y + zone_h
	progress += (26.0 if inside else -(14.0 + int(fish.rarity) * 3.0)) * delta
	progress = clampf(progress, 0, 100)
	queue_redraw()
	if progress >= 100.0:
		_end(true)
	elif progress <= 0.0:
		_end(false)

func _end(ok: bool) -> void:
	done = true
	finished.emit(ok)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.08, 0.05, 0.02, 0.35))
	var x := 560.0
	var y := 170.0
	draw_rect(Rect2(x - 150, y - 50, 460, track_h + 100), Color("f6e7c1"))
	draw_rect(Rect2(x - 150, y - 50, 460, track_h + 100), Color("6a3a18"), false, 4.0)
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(x - 130, y - 18), "釣魚中！按住空白鍵／滑鼠左鍵拉起", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("4a3020"))
	draw_rect(Rect2(x, y, 60, track_h), Color("58b8d8"))
	draw_rect(Rect2(x, y, 60, track_h), Color("3a6a8a"), false, 3.0)
	draw_rect(Rect2(x + 3, y + zone_y, 54, zone_h), Color(0.4, 0.85, 0.3, 0.75))
	var ic := Data.icon("fish_" + fish.id)
	if ic:
		draw_texture_rect(ic, Rect2(x + 14, y + fish_y - 16, 32, 32), false)
	# 進度
	draw_rect(Rect2(x + 100, y, 26, track_h), Color("a88a6a"))
	var ph := track_h * progress / 100.0
	draw_rect(Rect2(x + 102, y + track_h - ph, 22, ph), Color("f2b640") if progress < 70 else Color("6ccf4a"))
	draw_rect(Rect2(x + 100, y, 26, track_h), Color("6a3a18"), false, 3.0)
	draw_string(f, Vector2(x + 140, y + 40), "想釣：？", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("4a3020"))
	draw_string(f, Vector2(x + 140, y + 70), "稀有度 " + "★".repeat(int(fish.rarity)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("b8791c"))
