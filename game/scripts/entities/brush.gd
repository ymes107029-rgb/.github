class_name Brush
extends Node2D
## 畫筆：左鍵畫墨、右鍵朱砂斬、Q 換墨。

const RANGE := 440.0
const INK_PER_PX := 0.2
const GOLD_INK_PER_PX := 0.3
const MAX_LEN := 600.0
const MAX_STROKES := 3
const SLASH_COST := 12.0

var level: Node
var player: Player
var current: Stroke = null
var strokes: Array[Stroke] = []
var gold_mode := false
var slash_cd := 0.0
var enabled := true
var _empty_warned := 0.0
var _brush_sfx := 0.0
var test_mouse = null   # 自動測試用：指定游標的世界座標

func _ready() -> void:
	z_index = 20

func _physics_process(delta: float) -> void:
	slash_cd = maxf(0.0, slash_cd - delta)
	_empty_warned = maxf(0.0, _empty_warned - delta)
	strokes = strokes.filter(func(s): return is_instance_valid(s))
	var active := enabled and not player.dead and not player.frozen
	if not active:
		if current:
			_end_stroke()
		queue_redraw()
		return
	if Input.is_action_just_pressed("switch_ink"):
		toggle_gold()
	if Input.is_action_just_pressed("clear_strokes"):
		for s in strokes:
			s.dissolve()
		Audio.play("page", 0.1, -6.0)
	var mouse: Vector2 = test_mouse if test_mouse != null else get_global_mouse_position()
	if Input.is_action_just_pressed("draw"):
		_begin_stroke(mouse)
	elif Input.is_action_pressed("draw") and current:
		_continue_stroke(mouse, delta)
	elif current and not Input.is_action_pressed("draw"):
		_end_stroke()
	if Input.is_action_just_pressed("slash"):
		_slash(mouse)
	player.drawing = current != null
	queue_redraw()

func toggle_gold() -> void:
	if not Game.data.get("gold_ink", false):
		gold_mode = false
		if level:
			level.hint("你還沒有金墨。")
		return
	gold_mode = not gold_mode
	Audio.play("click")
	if level:
		level.hud.set_gold(gold_mode)

func _clamp_range(p: Vector2) -> Vector2:
	var c := player.global_position
	if p.distance_to(c) > RANGE:
		return c + (p - c).normalized() * RANGE
	return p

func _cost() -> float:
	return GOLD_INK_PER_PX if gold_mode else INK_PER_PX

func _begin_stroke(mouse: Vector2) -> void:
	if player.ink < 6.0:
		_no_ink()
		return
	var p := _clamp_range(mouse)
	if level.is_solid_at(p):
		return
	current = Stroke.new()
	current.gold = gold_mode
	current.player = player
	level.world.add_child(current)
	current.add_point(p)
	strokes.append(current)
	var alive := strokes.filter(func(s): return is_instance_valid(s) and not s._fade_out)
	while alive.size() > MAX_STROKES:
		alive[0].dissolve()
		alive.remove_at(0)

func _continue_stroke(mouse: Vector2, delta: float) -> void:
	var last := current.points[current.points.size() - 1]
	var p := _clamp_range(mouse)
	var d := last.distance_to(p)
	if d < Stroke.SEG_MIN:
		return
	# 長距離拖曳時分段補點，保持線條平滑
	var steps := int(ceil(d / 18.0))
	for i in steps:
		var q := last.lerp(p, float(i + 1) / steps)
		var seg_len := current.points[current.points.size() - 1].distance_to(q)
		var cost := seg_len * _cost()
		if player.ink < cost:
			_no_ink()
			_end_stroke()
			return
		if current.length + seg_len > MAX_LEN:
			_end_stroke()
			return
		if level.is_solid_at(q):
			# 筆畫碰到岩石就停筆，避免線段穿牆
			_end_stroke()
			return
		current.add_point(q)
		player.set_ink(player.ink - cost)
	_brush_sfx -= delta
	if _brush_sfx <= 0.0:
		_brush_sfx = 0.12
		Audio.play("brush", 0.15, -10.0)

func _end_stroke() -> void:
	if not current:
		return
	if current.points.size() >= 2:
		current.finish(Game.stroke_life())
		Game.add_stroke_count()
		Audio.play("stroke_done", 0.1, -8.0, 1.0 if not current.gold else 1.5)
	else:
		current.queue_free()
	current = null
	player.drawing = false

func _no_ink() -> void:
	if _empty_warned <= 0.0:
		_empty_warned = 1.5
		Audio.play("empty")
		if level:
			level.hint("墨不夠了！站在地上會更快回墨。")
			level.hud.flash_ink()

func _slash(mouse: Vector2) -> void:
	if slash_cd > 0.0:
		return
	if player.ink < SLASH_COST:
		_no_ink()
		return
	slash_cd = 0.32
	player.set_ink(player.ink - SLASH_COST)
	var origin := player.global_position + Vector2(0, -4)
	var dir := (mouse - origin).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(player.facing, 0)
	if absf(dir.x) > 0.2:
		player.facing = 1 if dir.x > 0 else -1
	var length := Game.slash_length()
	var end := origin + dir * length
	var fx := SlashFx.new()
	fx.a = origin + dir * 10.0
	fx.b = end
	level.world.add_child(fx)
	Audio.play("slash", 0.1)
	level.splats.sparks(end, 6, Color(0.78, 0.14, 0.1), 300.0, dir)
	level.shake(1.5)
	level.slash_hit(origin, end, Game.slash_damage())

func _draw() -> void:
	if not player or player.dead or player.frozen:
		return
	var c := to_local(player.global_position)
	var showing: bool = Game.settings.get("brush_range", true)
	if current or (showing and Input.is_action_pressed("draw")):
		draw_arc(c, RANGE, 0, TAU, 96, Color(0.1, 0.1, 0.12, 0.12), 2.0, true)
	elif showing:
		var m := get_global_mouse_position()
		if m.distance_to(player.global_position) > RANGE:
			draw_arc(c, RANGE, 0, TAU, 96, Color(0.72, 0.15, 0.12, 0.10), 2.0, true)


class SlashFx extends Node2D:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var t := 0.0

	func _ready() -> void:
		z_index = 15

	func _process(delta: float) -> void:
		t += delta
		if t > 0.32:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := clampf(t / 0.08, 0.0, 1.0)
		var fade := 1.0 - clampf((t - 0.08) / 0.24, 0.0, 1.0)
		var dir := (b - a).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var len := a.distance_to(b) * k
		if len < 8.0:
			return
		var pts := PackedVector2Array()
		var steps := 14
		for i in steps + 1:
			var u := float(i) / steps
			var bow := sin(u * PI) * 16.0
			pts.append(a + dir * len * u + nrm * bow)
		for i in steps + 1:
			var u := 1.0 - float(i) / steps
			var bow := sin(u * PI) * 4.0
			pts.append(a + dir * len * u + nrm * bow)
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color(0.78, 0.14, 0.1, 0.9 * fade))
		draw_line(a, a + dir * len, Color(1, 0.85, 0.75, 0.6 * fade), 2.0, true)
