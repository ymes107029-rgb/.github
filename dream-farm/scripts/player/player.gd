class_name Player
extends Node2D
## 玩家：移動、動畫、工具使用、互動

signal door_entered(cell)
signal used_tool(tool, cell)

const T := 32
const WALK := 108.0
const RUN := 176.0
const FW := 48
const FH := 64

var map                      # World 或 Interior（需有 blocked / hand_interact 等）
var facing := "down"         # down / up / left / right
var moving := false
var running := false
var busy := false            # 動作動畫中
var anim := "idle"
var frame_t := 0.0
var frame := 0
var sprite: Sprite2D
var held: Sprite2D
var shadow: Sprite2D
var cam: Camera2D
var step_t := 0.0
var _last_cell := Vector2i(-1, -1)
var can_move := true
var hold_use := 0.0
var target_cell := Vector2i.ZERO
var target_marker: Node2D
var fish_active := false

func _ready() -> void:
	y_sort_enabled = true
	shadow = Sprite2D.new()
	shadow.texture = _shadow_tex()
	shadow.position = Vector2(0, -2)
	shadow.modulate = Color(0, 0, 0, 0.3)
	shadow.z_index = -1
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = Data.tex("res://assets/characters/player.png")
	sprite.centered = false
	sprite.region_enabled = true
	sprite.offset = Vector2(-FW / 2.0, -57)
	add_child(sprite)
	held = Sprite2D.new()
	held.visible = false
	add_child(held)
	cam = Camera2D.new()
	cam.zoom = Vector2(2, 2)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 9.0
	cam.position = Vector2(0, -24)
	add_child(cam)
	_set_frame()

static func _shadow_tex() -> Texture2D:
	var img := Image.create(24, 10, false, Image.FORMAT_RGBA8)
	for y in 10:
		for x in 24:
			var dx := (x - 11.5) / 11.5
			var dy := (y - 4.5) / 4.5
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, Color.WHITE)
	var t := ImageTexture.create_from_image(img)
	return t

func cell() -> Vector2i:
	return Vector2i(int(floor(position.x / T)), int(floor((position.y - 4) / T)))

func place_at_cell(c: Vector2i) -> void:
	position = Vector2(c.x * T + T / 2.0, c.y * T + T - 2)
	cam.reset_smoothing()

func facing_vec() -> Vector2:
	match facing:
		"up": return Vector2.UP
		"down": return Vector2.DOWN
		"left": return Vector2.LEFT
	return Vector2.RIGHT

func facing_cell() -> Vector2i:
	var c := cell()
	var v := facing_vec()
	return c + Vector2i(int(v.x), int(v.y))

func _blocked_at(p: Vector2) -> bool:
	# 腳底 12×6 的碰撞盒
	for ox in [-6.0, 6.0]:
		for oy in [-5.0, 0.0]:
			var q := Vector2(p.x + ox, p.y + oy - 2)
			var c := Vector2i(int(floor(q.x / T)), int(floor(q.y / T)))
			if map.blocked(c):
				return true
	return false

func _physics_process(delta: float) -> void:
	if map == null: return
	var dir := Vector2.ZERO
	if can_move and not busy and not GameManager.paused_ui and not get_tree().paused:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	moving = dir.length() > 0.1
	running = Input.is_action_pressed("run") and moving and GameManager.energy > 3
	if moving:
		var sp := RUN if running else WALK
		if WeatherManager.today == WeatherManager.W.SNOW: sp *= 0.92
		var vel := dir.normalized() * sp * delta
		if abs(dir.x) > abs(dir.y):
			facing = "right" if dir.x > 0 else "left"
		else:
			facing = "down" if dir.y > 0 else "up"
		var np := position + Vector2(vel.x, 0)
		var hit := false
		if not _blocked_at(np): position = np
		else: hit = true
		np = position + Vector2(0, vel.y)
		if not _blocked_at(np): position = np
		else: hit = true
		if hit: _warn_locked()
		step_t += delta * (1.8 if running else 1.0)
		if step_t > 0.32:
			step_t = 0.0
			_footstep()
	_check_cell()
	_animate(delta)

var _warn_t := 0.0
func _warn_locked() -> void:
	if not (map is World): return
	var t := Time.get_ticks_msec() / 1000.0
	if t - _warn_t < 3.0: return
	var fc := facing_cell()
	var rid: String = map.region_locked(fc)
	if rid != "":
		_warn_t = t
		var qid: String = Data.world.unlocks.get(rid, "")
		var qt: String = Data.quests[qid].title if Data.quests.has(qid) else ""
		GameManager.say("「%s」尚未開放。完成任務「%s」即可通行。" % [Data.world.regions[rid].name, qt], "warn")

func _footstep() -> void:
	var c := cell()
	var kind := "grass"
	if map is World:
		var w: World = map
		var g := w.ground[w.idx(c)] if w.inb(c) else 0
		if g in [World.G.SAND, World.G.COBBLE, World.G.PLANK, World.G.ROCK] or w.path_row[w.idx(c)] >= 0 or w.soil.has(c):
			kind = "dirt"
	else:
		kind = "dirt"
	AudioManager.sfx_var("step_" + kind, 3)

func _check_cell() -> void:
	var c := cell()
	if c != _last_cell:
		_last_cell = c
		if map is World and (map as World).doors.has(c):
			door_entered.emit(c)
		elif map.has_method("is_exit") and map.is_exit(c):
			door_entered.emit(c)

func _row_for(a: String) -> String:
	var d := facing
	if d == "left": d = "right"
	return "%s_%s" % [a, d]

func _animate(delta: float) -> void:
	var a := anim
	if not busy:
		a = ("run" if running else "walk") if moving else "idle"
		if a != anim:
			anim = a
			frame = 0
			frame_t = 0.0
	var key := _row_for(anim)
	var info = Data.anim_char.rows.get(key, null)
	if info == null:
		info = Data.anim_char.rows["idle_down"]
	var n: int = info[1]
	var fps := {"idle": 2.0, "walk": 9.0, "run": 12.0}.get(anim, 9.0)
	frame_t += delta * fps
	if frame_t >= 1.0:
		frame_t = 0.0
		frame += 1
		if frame >= n:
			frame = 0
	_set_frame()

func _set_frame() -> void:
	var key := _row_for(anim)
	var info = Data.anim_char.rows.get(key, null)
	if info == null:
		info = Data.anim_char.rows["idle_down"]
	var f := mini(frame, int(info[1]) - 1)
	sprite.region_rect = Rect2(f * FW, int(info[0]) * FH, FW, FH)
	sprite.flip_h = facing == "left"
	sprite.offset = Vector2(-FW / 2.0, -57)

## 播放一次性動作動畫（鋤地、澆水…），完成後回傳
func play_action(name: String, speed := 9.0) -> void:
	busy = true
	anim = name
	var info = Data.anim_char.rows.get(_row_for(name), null)
	if info == null:
		busy = false
		return
	var n: int = info[1]
	for i in n:
		frame = i
		_set_frame()
		await get_tree().create_timer(1.0 / speed).timeout
	busy = false
	anim = "idle"
	frame = 0
	_set_frame()

func face_toward(c: Vector2i) -> void:
	var me := cell()
	var d := c - me
	if d == Vector2i.ZERO: return
	if abs(d.x) > abs(d.y):
		facing = "right" if d.x > 0 else "left"
	else:
		facing = "down" if d.y > 0 else "up"
	_set_frame()
