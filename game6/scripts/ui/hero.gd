class_name Hero
extends Node2D
## 主角繪製：小律（兩種造型）與隱藏角色黑貓「咚咚」。全部即時向量繪製，隨節拍擺動。

var skin := "xiaolu"
var beat_phase := 0.0   ## 0~1，每拍循環
var joy := 0.0          ## 打中時 1，漸弱
var hurt := 0.0         ## 失誤時 1，漸弱
var swing := 0.0        ## 揮動音叉
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	joy = maxf(0, joy - delta * 3)
	hurt = maxf(0, hurt - delta * 2.5)
	swing = maxf(0, swing - delta * 5)
	queue_redraw()


func _draw() -> void:
	var bob := -absf(sin(beat_phase * PI)) * 10.0
	var shake := Vector2(sin(_t * 60) * 5 * hurt, 0)
	draw_set_transform(Vector2(0, bob) + shake, 0, Vector2.ONE)
	# 影子
	draw_set_transform(shake, 0, Vector2(1, 0.25))
	draw_circle(Vector2(0, 0), 46 + bob * 0.5, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2(0, bob) + shake, 0, Vector2.ONE)
	if skin == "dongdong":
		_draw_cat()
	else:
		_draw_girl(skin == "night")


func _draw_girl(night: bool) -> void:
	var coat := Color("2b3a8f") if night else Color("e0605a")
	var coat_d := Color("1a2460") if night else Color("b4443f")
	var hair := Color("2a2346")
	var skin_c := Color("ffe0c8")
	# 披風（夜行版）
	if night:
		var wave := sin(_t * 3) * 6
		draw_colored_polygon(PackedVector2Array([Vector2(-22, -92), Vector2(22, -92), Vector2(44 + wave, -4), Vector2(-44 + wave, -4)]), Color("141a45"))
		for i in 5:
			draw_circle(Vector2(-30 + i * 15 + wave * 0.5, -20 - (i % 2) * 22), 2, Color(1, 1, 0.8, 0.7 + 0.3 * sin(_t * 4 + i)))
	# 腳
	draw_rect(Rect2(-16, -26, 11, 26), Color("2a2346"))
	draw_rect(Rect2(5, -26, 11, 26), Color("2a2346"))
	draw_rect(Rect2(-19, -6, 16, 7), Color("4a3a2a"))
	draw_rect(Rect2(3, -6, 16, 7), Color("4a3a2a"))
	# 外套
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -92), Vector2(20, -92), Vector2(32, -24), Vector2(-32, -24)]), coat)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -92), Vector2(4, -92), Vector2(6, -24), Vector2(-6, -24)]), coat_d)
	for i in 3:
		draw_circle(Vector2(0, -80 + i * 18), 2.5, Color("ffd35b"))
	# 手與音叉
	var ang := -0.4 - swing * 0.9 + sin(beat_phase * TAU) * 0.08
	var hand := Vector2(30, -62)
	draw_line(Vector2(18, -84), hand, coat, 10)
	draw_circle(hand, 6, skin_c)
	var dir := Vector2(sin(ang), -cos(ang))
	var side := Vector2(dir.y, -dir.x)
	var stem_end := hand + dir * 40
	draw_line(hand - dir * 16, stem_end, Color("c8d2e8"), 5)
	var glow := 0.4 + joy * 0.6
	for s in [-1, 1]:
		var a: Vector2 = stem_end + side * 10 * s
		draw_line(stem_end, a, Color("c8d2e8"), 5)
		draw_line(a, a + dir * 46, Color("e8f0ff"), 5)
		draw_circle(a + dir * 46, 4 + joy * 4, Color(0.6, 0.9, 1, glow))
	draw_line(Vector2(-18, -84), Vector2(-30, -58), coat, 10)
	draw_circle(Vector2(-30, -56), 6, skin_c)
	# 頭
	var head := Vector2(0, -120)
	draw_circle(head + Vector2(0, 4), 30, hair)
	draw_circle(head, 26, skin_c)
	# 瀏海
	draw_colored_polygon(PackedVector2Array([head + Vector2(-28, -2), head + Vector2(-20, -26), head + Vector2(0, -32), head + Vector2(22, -24), head + Vector2(28, 0), head + Vector2(14, -12), head + Vector2(4, -6), head + Vector2(-8, -14)]), hair)
	# 呆毛
	draw_polyline(PackedVector2Array([head + Vector2(2, -30), head + Vector2(10, -48), head + Vector2(18, -42)]), hair, 4)
	# 眼睛
	var blink := fmod(_t, 3.7) < 0.12
	for s in [-1, 1]:
		var e := head + Vector2(10 * s, 2)
		if blink or joy > 0.5:
			draw_arc(e, 5, PI + 0.3, TAU - 0.3, 8, Color("2a2346"), 3)
		elif hurt > 0.3:
			draw_line(e + Vector2(-4, -4), e + Vector2(4, 4), Color("2a2346"), 3)
			draw_line(e + Vector2(-4, 4), e + Vector2(4, -4), Color("2a2346"), 3)
		else:
			draw_circle(e, 5, Color("2a2346"))
			draw_circle(e + Vector2(-1.5, -2), 1.8, Color.WHITE)
	draw_circle(head + Vector2(-16, 12), 5, Color(1, 0.5, 0.5, 0.35))
	draw_circle(head + Vector2(16, 12), 5, Color(1, 0.5, 0.5, 0.35))
	if joy > 0.3:
		draw_arc(head + Vector2(0, 12), 6, 0.2, PI - 0.2, 8, Color("a0404a"), 2.5)
	else:
		draw_line(head + Vector2(-4, 15), head + Vector2(4, 15), Color("a0404a"), 2.5)
	# 耳機
	var hp_col := Color("ffd35b") if night else Color("8fd3ff")
	draw_arc(head, 31, PI + 0.25, TAU - 0.25, 20, Color("3a3a5a"), 5)
	for s in [-1, 1]:
		draw_rect(Rect2(head + Vector2(29 * s - 7, -10), Vector2(14, 22)), Color("3a3a5a"))
		draw_circle(head + Vector2(29 * s, 1), 6, hp_col)
	if night:
		_star(head + Vector2(-29, 1), 5, Color.WHITE)


func _draw_cat() -> void:
	var black := Color("1b1726")
	var hi := Color("3a3350")
	# 鼓
	draw_rect(Rect2(-40, -40, 80, 38), Color("c0504a"))
	draw_rect(Rect2(-40, -46, 80, 8), Color("e8e0d0"))
	for i in 5:
		draw_line(Vector2(-36 + i * 18, -38), Vector2(-28 + i * 18, -4), Color("ffd35b"), 2)
	# 身體
	draw_circle(Vector2(0, -74), 30, black)
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -70), Vector2(26, -70), Vector2(22, -44), Vector2(-22, -44)]), black)
	# 尾巴
	var tw := sin(_t * 4) * 12
	draw_polyline(PackedVector2Array([Vector2(24, -56), Vector2(48, -70), Vector2(52 + tw, -100), Vector2(40 + tw, -118)]), black, 9)
	# 頭
	var head := Vector2(0, -122)
	draw_circle(head, 30, black)
	for s in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([head + Vector2(10 * s, -24), head + Vector2(30 * s, -40), head + Vector2(28 * s, -10)]), black)
		draw_colored_polygon(PackedVector2Array([head + Vector2(14 * s, -22), head + Vector2(26 * s, -32), head + Vector2(25 * s, -14)]), Color("e88aa0"))
	var blink := fmod(_t, 3.1) < 0.12
	for s in [-1, 1]:
		var e := head + Vector2(11 * s, 0)
		if blink or joy > 0.5:
			draw_arc(e, 6, PI + 0.3, TAU - 0.3, 8, Color("ffd35b"), 3)
		else:
			draw_circle(e, 7, Color("ffd35b"))
			draw_rect(Rect2(e - Vector2(1.5, 6), Vector2(3, 12)), Color("1b1726"))
	draw_colored_polygon(PackedVector2Array([head + Vector2(-3, 9), head + Vector2(3, 9), head + Vector2(0, 13)]), Color("e88aa0"))
	for s in [-1, 1]:
		for k in 2:
			draw_line(head + Vector2(14 * s, 12 + k * 5), head + Vector2(36 * s, 8 + k * 9), hi, 1.5)
	# 鼓棒
	var hit := absf(sin(beat_phase * PI))
	for s in [-1, 1]:
		var paw := Vector2(24 * s, -60)
		var tip := paw + Vector2(18 * s, -20 + hit * 30 * (1 if s < 0 else 0) + (1 - hit) * 30 * (1 if s > 0 else 0))
		draw_line(paw, tip, Color("d8b88a"), 4)
		draw_circle(tip, 4, Color("f0e0c0"))
		draw_circle(paw, 8, black)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
