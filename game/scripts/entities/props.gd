class_name Props
extends RefCounted
## 關卡中的道具與機關：墨珠、印章、硯台、題字、NPC、出口、移動平台。

class Pickup extends Node2D:
	var level: Node
	var kind := "pearl"   # pearl / seal / heart / gold
	var seal_index := 0
	var seal_char := ""
	var t := 0.0
	var taken := false
	var vel := Vector2.ZERO
	var dropped := false
	var magnet := false

	func _ready() -> void:
		z_index = 4
		t = randf() * 10.0

	func _physics_process(delta: float) -> void:
		t += delta
		if taken:
			return
		if dropped:
			vel.y += 1400.0 * delta
			var np := global_position + vel * delta
			if level.is_solid_at(np + Vector2(0, 8)):
				vel = Vector2(vel.x * 0.5, -absf(vel.y) * 0.35)
				if absf(vel.y) < 40.0:
					dropped = false
			else:
				global_position = np
		var p: Player = level.player
		if p and not p.dead:
			var d := p.global_position.distance_to(global_position)
			if kind == "pearl" and d < 70.0:
				global_position = global_position.move_toward(p.global_position, 360.0 * delta)
			if d < 28.0:
				collect()
		queue_redraw()

	func collect() -> void:
		taken = true
		match kind:
			"pearl":
				level.collect_pearl()
			"seal":
				level.collect_seal(seal_index, seal_char)
			"heart":
				level.player.heal(1)
				Audio.play("checkpoint", 0.0, -4.0, 1.5)
			"gold":
				level.collect_gold()
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(self, "scale", Vector2(1.8, 1.8), 0.25)
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(queue_free)

	func _draw() -> void:
		var bob := sin(t * 3.0) * 3.0
		match kind:
			"pearl":
				draw_circle(Vector2(0, bob), 7.5, Color(0.1, 0.09, 0.11))
				draw_circle(Vector2(-2.5, bob - 2.5), 2.5, Color(1, 1, 1, 0.7))
				draw_arc(Vector2(0, bob), 9.5, t * 2.0, t * 2.0 + 1.2, 10, Color(0.1, 0.09, 0.11, 0.35), 1.5)
			"seal":
				var s := 15.0 + sin(t * 4.0) * 1.0
				draw_circle(Vector2(0, bob), 26.0, Color(0.85, 0.2, 0.15, 0.12 + 0.08 * sin(t * 5.0)))
				draw_rect(Rect2(-s, bob - s, s * 2, s * 2), Color(0.75, 0.13, 0.1))
				draw_rect(Rect2(-s + 3, bob - s + 3, s * 2 - 6, s * 2 - 6), Color(0.96, 0.9, 0.8), false, 1.5)
				if seal_char != "":
					var f: Font = Game.font
					draw_string(f, Vector2(-11, bob + 9), seal_char, HORIZONTAL_ALIGNMENT_CENTER, 22, 22, Color(0.97, 0.92, 0.85))
			"heart":
				_heart(Vector2(0, bob), 11.0, Color(0.8, 0.15, 0.13))
			"gold":
				draw_circle(Vector2(0, bob), 30.0, Color(1, 0.85, 0.3, 0.15 + 0.1 * sin(t * 4.0)))
				draw_rect(Rect2(-7, bob - 20, 14, 36), Color(0.85, 0.65, 0.18))
				draw_rect(Rect2(-7, bob - 20, 14, 36), Color(0.5, 0.35, 0.05), false, 2.0)
				draw_string(Game.font, Vector2(-9, bob + 6), "金", HORIZONTAL_ALIGNMENT_CENTER, 18, 18, Color(0.45, 0.2, 0.02))
				for k in 4:
					var a := t * 2.0 + k * PI * 0.5
					draw_circle(Vector2(cos(a) * 22, bob + sin(a) * 22), 2.0, Color(1, 0.95, 0.6))

	func _heart(c: Vector2, r: float, col: Color) -> void:
		draw_circle(c + Vector2(-r * 0.5, -r * 0.2), r * 0.55, col)
		draw_circle(c + Vector2(r * 0.5, -r * 0.2), r * 0.55, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(r, 0), c + Vector2(0, r)]), col)


class Checkpoint extends Node2D:
	var level: Node
	var index := 0
	var active := false
	var t := 0.0

	func _ready() -> void:
		z_index = 2

	func _physics_process(delta: float) -> void:
		t += delta
		var p: Player = level.player
		if p and not p.dead and p.global_position.distance_to(global_position + Vector2(0, -16)) < 46.0:
			level.touch_checkpoint(self)
		queue_redraw()

	func _draw() -> void:
		# 硯台
		var stone := Color(0.22, 0.21, 0.23)
		draw_rect(Rect2(-24, -14, 48, 14), stone)
		draw_rect(Rect2(-20, -12, 30, 8), Color(0.08, 0.07, 0.08))
		draw_rect(Rect2(-24, -14, 48, 14), Color(0.05, 0.05, 0.05), false, 2.0)
		# 墨條
		draw_rect(Rect2(12, -34, 8, 22), Color(0.12, 0.1, 0.1))
		draw_rect(Rect2(12, -34, 8, 6), Color(0.75, 0.6, 0.25))
		if active:
			var glow := 0.25 + 0.1 * sin(t * 3.0)
			draw_circle(Vector2(-5, -10), 26.0, Color(0.72, 0.15, 0.12, glow * 0.5))
			# 裊裊墨煙
			for k in 3:
				var y := -18.0 - fmod(t * 22.0 + k * 14.0, 42.0)
				var x := -5.0 + sin(t * 2.0 + k * 2.0 + y * 0.08) * 6.0
				draw_circle(Vector2(x, y), 3.0 + (-y - 18.0) * 0.08, Color(0.1, 0.1, 0.12, 0.35 * (1.0 + (y + 18.0) / 42.0)))
		else:
			draw_circle(Vector2(-5, -8), 3.0, Color(0.5, 0.5, 0.5, 0.5))


class Sign extends Node2D:
	var level: Node
	var text := ""
	var alpha := 0.0
	var width := 0.0

	func _ready() -> void:
		z_index = 8
		width = Game.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x

	func _process(delta: float) -> void:
		var p: Player = level.player
		var d := p.global_position.distance_to(global_position) if p else 9999.0
		var target := clampf((420.0 - d) / 160.0, 0.0, 1.0)
		alpha = move_toward(alpha, target, delta * 3.0)
		queue_redraw()

	func _draw() -> void:
		var w := width + 36.0
		var r := Rect2(-w * 0.5, -22, w, 40)
		draw_rect(r, Color(0.96, 0.93, 0.85, 0.85 * alpha))
		draw_line(r.position + Vector2(0, 0), r.position + Vector2(w, 0), Color(0.12, 0.11, 0.12, 0.8 * alpha), 3.0)
		draw_line(r.position + Vector2(0, 40), r.position + Vector2(w, 40), Color(0.12, 0.11, 0.12, 0.8 * alpha), 3.0)
		draw_rect(Rect2(r.end.x - 14, r.position.y + 4, 9, 9), Color(0.72, 0.15, 0.12, alpha))
		draw_string(Game.font, Vector2(-width * 0.5, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.12, 0.11, 0.12, alpha))


class Npc extends Node2D:
	var level: Node
	var who := "cat"   # cat / painter
	var t := 0.0
	var near := false
	var talked := false

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		t += delta
		var p: Player = level.player
		near = p and not p.dead and p.global_position.distance_to(global_position + Vector2(0, -20)) < 90.0
		if near and Input.is_action_just_pressed("interact") and not p.frozen:
			level.talk_to(self)
		queue_redraw()

	func _draw() -> void:
		if who == "cat":
			_draw_cat()
		else:
			_draw_painter()
		if near:
			var s := "按 E 對話"
			var w := Game.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_rect(Rect2(-w * 0.5 - 8, -96, w + 16, 28), Color(0.96, 0.93, 0.85, 0.9))
			draw_string(Game.font, Vector2(-w * 0.5, -76), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.72, 0.15, 0.12))

	func _draw_cat() -> void:
		var ink := Color(0.1, 0.09, 0.1)
		var breathe := sin(t * 2.0) * 1.0
		draw_circle(Vector2(0, -12 + breathe * 0.3), 15.0, ink)
		draw_circle(Vector2(12, -26 + breathe), 11.0, ink)
		draw_colored_polygon(PackedVector2Array([Vector2(4, -32), Vector2(6, -44), Vector2(12, -35)]), ink)
		draw_colored_polygon(PackedVector2Array([Vector2(14, -35), Vector2(20, -44), Vector2(21, -31)]), ink)
		var tail_a := sin(t * 2.5) * 0.6
		draw_line(Vector2(-14, -8), Vector2(-26, -20).rotated(tail_a * 0.3) + Vector2(0, 0), ink, 5.0, true)
		draw_line(Vector2(-26, -20).rotated(tail_a * 0.3), Vector2(-24, -34).rotated(tail_a * 0.5), ink, 4.0, true)
		var blink := fmod(t, 3.7) < 0.15
		if blink:
			draw_line(Vector2(7, -27), Vector2(11, -27), Color(0.95, 0.85, 0.3), 1.5)
			draw_line(Vector2(15, -27), Vector2(19, -27), Color(0.95, 0.85, 0.3), 1.5)
		else:
			draw_circle(Vector2(9, -27), 2.5, Color(0.95, 0.85, 0.3))
			draw_circle(Vector2(17, -27), 2.5, Color(0.95, 0.85, 0.3))
		draw_line(Vector2(-6, 2), Vector2(-6, -2), ink, 4.0)
		draw_line(Vector2(8, 2), Vector2(8, -2), ink, 4.0)

	func _draw_painter() -> void:
		# 伏案沉睡的老畫師（巨大，只露出頭與手臂）
		var robe := Color(0.35, 0.42, 0.5)
		var skin := Color(0.88, 0.76, 0.62)
		var hair := Color(0.85, 0.85, 0.83)
		var breathe := sin(t * 1.2) * 3.0
		draw_rect(Rect2(-110, -40 + breathe * 0.3, 220, 40), robe)
		draw_circle(Vector2(0, -58 + breathe), 42.0, hair)
		draw_circle(Vector2(0, -50 + breathe), 34.0, skin)
		draw_rect(Rect2(-36, -96 + breathe, 72, 30), hair)
		draw_circle(Vector2(0, -104 + breathe), 12.0, Color(0.3, 0.3, 0.32))
		draw_line(Vector2(-14, -52 + breathe), Vector2(-5, -50 + breathe), Color(0.3, 0.25, 0.2), 2.0)
		draw_line(Vector2(5, -50 + breathe), Vector2(14, -52 + breathe), Color(0.3, 0.25, 0.2), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-16, -36 + breathe), Vector2(16, -36 + breathe), Vector2(0, -6 + breathe)]), hair)
		# Zzz
		for k in 3:
			var z := fmod(t * 0.6 + k * 0.33, 1.0)
			draw_string(Game.font, Vector2(40 + z * 40, -100 - z * 60), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 + z * 14), Color(0.2, 0.2, 0.25, 1.0 - z))
		# 手中的筆
		draw_line(Vector2(70, -10), Vector2(140, -50), Color(0.45, 0.3, 0.15), 6.0)
		draw_colored_polygon(PackedVector2Array([Vector2(140, -50), Vector2(156, -58), Vector2(146, -46)]), Color(0.1, 0.1, 0.1))


class Exit extends Node2D:
	var level: Node
	var t := 0.0
	var used := false

	func _ready() -> void:
		z_index = 3

	func _physics_process(delta: float) -> void:
		t += delta
		var p: Player = level.player
		if not used and p and not p.dead and p.global_position.distance_to(global_position + Vector2(0, -40)) < 50.0:
			used = true
			level.complete_level()
		queue_redraw()

	func _draw() -> void:
		# 卷軸軸桿 + 朱紅繩結
		var glow := 0.3 + 0.15 * sin(t * 3.0)
		draw_circle(Vector2(0, -40), 60.0, Color(0.95, 0.75, 0.35, glow * 0.4))
		draw_rect(Rect2(-6, -110, 12, 110), Color(0.45, 0.28, 0.15))
		draw_rect(Rect2(-10, -116, 20, 10), Color(0.75, 0.6, 0.3))
		draw_rect(Rect2(-10, -6, 20, 8), Color(0.75, 0.6, 0.3))
		draw_rect(Rect2(6, -104, 40, 92), Color(0.93, 0.89, 0.78))
		draw_line(Vector2(10, -88), Vector2(40, -88), Color(0.3, 0.3, 0.3, 0.5), 2.0)
		draw_line(Vector2(10, -70), Vector2(34, -70), Color(0.3, 0.3, 0.3, 0.5), 2.0)
		var sway := sin(t * 2.0) * 4.0
		var knot := Vector2(-2, -60)
		draw_circle(knot, 7.0, Color(0.75, 0.13, 0.1))
		draw_line(knot, knot + Vector2(-14 + sway, 26), Color(0.75, 0.13, 0.1), 4.0, true)
		draw_line(knot, knot + Vector2(-4 + sway, 30), Color(0.75, 0.13, 0.1), 4.0, true)
		draw_arc(knot + Vector2(-8, -6), 7.0, 0, TAU, 12, Color(0.75, 0.13, 0.1), 3.0)
		draw_arc(knot + Vector2(6, -6), 7.0, 0, TAU, 12, Color(0.75, 0.13, 0.1), 3.0)


class Mover extends AnimatableBody2D:
	var level: Node
	var axis := "x"
	var dist := 4.0
	var speed := 1.0
	var w_tiles := 3
	var origin := Vector2.ZERO
	var t := 0.0
	var theme := "stream"

	func _ready() -> void:
		collision_layer = 16
		collision_mask = 0
		set_meta("oneway", true)
		sync_to_physics = true
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(w_tiles * 40.0, 14.0)
		cs.shape = r
		cs.position = Vector2(w_tiles * 20.0, 7.0)
		cs.one_way_collision = true
		add_child(cs)
		origin = position
		z_index = 2

	func _physics_process(delta: float) -> void:
		t += delta * speed
		var off := sin(t) * dist * 20.0
		if axis == "x":
			position = origin + Vector2(off, 0)
		else:
			position = origin + Vector2(0, off)
		queue_redraw()

	func _draw() -> void:
		var w := w_tiles * 40.0
		if theme == "stream":
			# 漂流的大葉子
			var pts := PackedVector2Array()
			for i in 17:
				var u := float(i) / 16.0
				pts.append(Vector2(u * w, 2 - sin(u * PI) * 6.0))
			for i in 17:
				var u := 1.0 - float(i) / 16.0
				pts.append(Vector2(u * w, 6 + sin(u * PI) * 10.0))
			draw_colored_polygon(pts, Color(0.3, 0.42, 0.33))
			draw_line(Vector2(4, 5), Vector2(w - 4, 5), Color(0.15, 0.22, 0.17), 2.0)
			for k in range(1, 6):
				var x := w * k / 6.0
				draw_line(Vector2(x, 5), Vector2(x + 10, 12), Color(0.15, 0.22, 0.17, 0.7), 1.2)
		else:
			draw_rect(Rect2(0, 0, w, 14), Color(0.3, 0.29, 0.3))
			draw_rect(Rect2(0, 0, w, 4), Color(0.9, 0.92, 0.95))
