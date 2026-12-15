class_name Stroke
extends StaticBody2D
## 玩家畫出的一筆墨跡：可以站立，數秒後淡去。

const SEG_MIN := 9.0

var points := PackedVector2Array()
var gold := false
var life := 5.0
var max_life := 5.0
var finished := false
var length := 0.0
var player: Node2D
var _pulse := 0.0
var _seed := 0.0
var _fade_out := false

func _init() -> void:
	collision_layer = 1
	collision_mask = 0
	_seed = randf() * 100.0

func _ready() -> void:
	add_to_group("stroke")
	z_index = 3

func add_point(p: Vector2) -> void:
	if points.size() > 0:
		var a := points[points.size() - 1]
		length += a.distance_to(p)
		var safe := true
		if player:
			var pr: Rect2 = player.get_rect().grow(5)
			safe = not _segment_hits_rect(a, p, pr)
		if safe:
			var seg := SegmentShape2D.new()
			seg.a = a
			seg.b = p
			var cs := CollisionShape2D.new()
			cs.shape = seg
			add_child(cs)
	points.append(p)
	queue_redraw()

static func _segment_hits_rect(a: Vector2, b: Vector2, r: Rect2) -> bool:
	if r.has_point(a) or r.has_point(b):
		return true
	var steps := int(a.distance_to(b) / 4.0) + 1
	for i in steps + 1:
		if r.has_point(a.lerp(b, float(i) / steps)):
			return true
	return false

func finish(lifetime: float) -> void:
	finished = true
	life = lifetime
	max_life = lifetime
	if points.size() < 2:
		queue_free()

func dissolve() -> void:
	# 快速消失（例如超過同時存在上限）
	if finished:
		life = minf(life, 0.35)
	else:
		finished = true
		life = 0.35
		max_life = maxf(max_life, 0.35)

func nibble(amount: float) -> void:
	life -= amount
	_pulse = 0.4

func pulse() -> void:
	_pulse = 1.0

func _process(delta: float) -> void:
	_pulse = maxf(0.0, _pulse - delta * 3.0)
	if finished:
		life -= delta
		if life <= 0.0 and not _fade_out:
			_fade_out = true
			for c in get_children():
				if c is CollisionShape2D:
					c.set_deferred("disabled", true)
			var t := create_tween()
			t.tween_property(self, "modulate:a", 0.0, 0.25)
			t.tween_callback(queue_free)
	queue_redraw()

func _draw() -> void:
	var n := points.size()
	if n < 1:
		return
	var base_col := Color(0.86, 0.66, 0.18) if gold else Color(0.08, 0.075, 0.09)
	var a := 1.0
	if finished and life < 1.2:
		a = 0.45 + 0.55 * absf(sin(life * 10.0))
	var col := Color(base_col, 0.92 * a)
	if _pulse > 0.0:
		col = col.lerp(Color(1, 1, 1, a), _pulse * 0.4)
	var total := maxf(length, 1.0)
	var run := 0.0
	for i in n:
		var t := run / total
		if i > 0:
			run += points[i - 1].distance_to(points[i])
			t = run / total
		var w := 6.5 * (0.35 + 0.65 * pow(sin(PI * clampf(t, 0.0, 1.0)), 0.4))
		if not finished and i == n - 1:
			w = 5.0
		w *= 1.0 + 0.12 * sin(_seed + i * 1.7)
		if i > 0:
			draw_line(points[i - 1], points[i], col, w * 2.0, true)
		draw_circle(points[i], w, col)
	# 乾筆飛白
	var dry := Color(0.95, 0.92, 0.84, 0.35 * a) if not gold else Color(1, 0.95, 0.7, 0.5 * a)
	for i in range(1, n):
		var off := Vector2(0, -2.0 + sin(_seed + i) * 1.5)
		draw_line(points[i - 1] + off, points[i] + off, dry, 1.0)
	if gold:
		for i in range(0, n, 4):
			var s := absf(sin(Time.get_ticks_msec() * 0.004 + i))
			draw_circle(points[i] + Vector2(0, -3), 1.5 * s, Color(1, 1, 0.85, a))
