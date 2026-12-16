extends Node2D
## 關卡主控：依 LevelMaps 建立地形、實體、鏡頭、HUD，並處理勝敗流程。

const T := 40.0
const SOLID_CHARS := "#IX^"
const THEMES := {
	"bamboo": {"ground": Color(0.30, 0.34, 0.30), "far": Color(0.55, 0.62, 0.56, 0.55), "mid": Color(0.4, 0.48, 0.42, 0.6), "near": Color(0.25, 0.3, 0.27, 0.55), "paper": Color(1, 1, 1)},
	"stream": {"ground": Color(0.27, 0.31, 0.36), "far": Color(0.5, 0.58, 0.66, 0.55), "mid": Color(0.36, 0.44, 0.52, 0.6), "near": Color(0.22, 0.27, 0.33, 0.55), "paper": Color(0.97, 0.98, 1.0)},
	"snow": {"ground": Color(0.38, 0.4, 0.45), "far": Color(0.7, 0.74, 0.8, 0.5), "mid": Color(0.55, 0.6, 0.68, 0.55), "near": Color(0.4, 0.44, 0.5, 0.5), "paper": Color(0.94, 0.97, 1.0)},
	"nest": {"ground": Color(0.25, 0.19, 0.17), "far": Color(0.55, 0.38, 0.32, 0.5), "mid": Color(0.4, 0.26, 0.22, 0.55), "near": Color(0.25, 0.15, 0.13, 0.55), "paper": Color(0.95, 0.85, 0.78)},
	"desk": {"ground": Color(0.42, 0.28, 0.17), "far": Color(0.6, 0.62, 0.6, 0.25), "mid": Color(0.5, 0.52, 0.5, 0.2), "near": Color(0.4, 0.42, 0.4, 0.15), "paper": Color(1.0, 0.92, 0.78)},
}

var level_id := 0
var data: Dictionary
var theme_name := "bamboo"
var grid: Array = []
var W := 0
var H := 0
var world: Node2D
var player: Player
var brush: Brush
var camera: Camera2D
var hud
var pause_menu
var tile_art
var fake_art
var splats
var checkpoints: Array = []
var checkpoint_index := -1
var spawn_pos := Vector2.ZERO
var stats := {"time": 0.0, "pearls": 0, "damage": 0, "kills": 0}
var shake_amt := 0.0
var finished := false
var x_regions := {}     # cell -> region id
var x_bodies := {}      # region id -> StaticBody2D
var pearl_combo := 0.0
var pearl_pitch := 1.0
var devourer
var boss: BookDemon
var boss_started := false
var arena_gate_x := 0.0
var arena_top := 0.0
var exit_node
var _thorn_cd := 0.0
var screen_fx
var _hitstop_until := 0
var _hitstop_id := 0
var _fell := false

func _ready() -> void:
	level_id = clampi(Game.pending_level, 0, LevelMaps.LEVELS.size() - 1)
	data = LevelMaps.LEVELS[level_id]
	theme_name = data["theme"]
	for row in data["rows"]:
		var arr := []
		for ch in row:
			arr.append(ch)
		grid.append(arr)
	H = grid.size()
	W = grid[0].size()
	Game.playing = true
	_build_background()
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	_build_decor()
	_build_tiles()
	splats = Splats.new()
	world.add_child(splats)
	_spawn_entities()
	_build_camera()
	_build_ui()
	Audio.play_music(data["music"])
	if Game.pending_checkpoint >= 0 and Game.pending_checkpoint < checkpoints.size():
		var cp = checkpoints[Game.pending_checkpoint]
		cp.active = true
		checkpoint_index = Game.pending_checkpoint
		spawn_pos = cp.global_position + Vector2(0, -30)
		player.global_position = spawn_pos
		player.reset_scarf()
		if devourer and cp.global_position.x > devourer.stop_x - 200:
			devourer.finish()
	camera.global_position = player.global_position
	camera.reset_smoothing()
	hud.banner(Game.LEVEL_NAMES[level_id], _subtitle())
	if level_id == 0 and not Game.data.get("seen_tutorial", false):
		Game.data["seen_tutorial"] = true
		Game.save_game()

func _subtitle() -> String:
	return ["一滴墨醒在竹林深處", "水聲在紙上奔流", "寒風吹不散墨香", "畫卷的盡頭，有東西在啃食", "畫的外面，還有世界"][level_id]

# ---------- 建構 ----------
func _build_background() -> void:
	var th: Dictionary = THEMES[theme_name]
	var bg := CanvasLayer.new()
	bg.layer = -100
	add_child(bg)
	var paper := TextureRect.new()
	paper.texture = load("res://assets/textures/paper.png")
	paper.stretch_mode = TextureRect.STRETCH_TILE
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.modulate = th["paper"]
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(paper)
	var layers := [["mountains_far.png", 0.12, "far", 120.0], ["mountains_mid.png", 0.25, "mid", 200.0], ["mountains_near.png", 0.45, "near", 300.0]]
	var z := -60
	for l in layers:
		var px := Parallax2D.new()
		px.scroll_scale = Vector2(l[1], l[1] * 0.4)
		px.repeat_size = Vector2(2048, 0)
		px.repeat_times = 3
		px.z_index = z
		z += 3
		var spr := Sprite2D.new()
		spr.texture = load("res://assets/textures/" + l[0])
		spr.centered = false
		spr.position = Vector2(0, H * T - 512 - l[3] * 0.3 - (H - 18) * T * 0.5 * (1.0 - l[1]))
		spr.modulate = th[l[2]]
		px.add_child(spr)
		add_child(px)

func _build_decor() -> void:
	var d := Decor.new()
	d.level = self
	world.add_child(d)
	var amb := Vfx.Ambient.new()
	amb.name = "Ambient"
	amb.setup(theme_name)
	add_child(amb)
	screen_fx = Vfx.ScreenFx.new(theme_name)
	add_child(screen_fx)

func _build_tiles() -> void:
	var solid := StaticBody2D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	world.add_child(solid)
	var ice := StaticBody2D.new()
	ice.collision_layer = 1
	ice.collision_mask = 0
	ice.set_meta("ice", true)
	world.add_child(ice)
	var oneway := StaticBody2D.new()
	oneway.collision_layer = 16
	oneway.collision_mask = 0
	oneway.set_meta("oneway", true)
	world.add_child(oneway)
	for y in H:
		var x := 0
		while x < W:
			var ch: String = grid[y][x]
			if ch in "#^I=":
				var x2 := x
				while x2 + 1 < W and _run_char(grid[y][x2 + 1]) == _run_char(ch):
					x2 += 1
				var n := x2 - x + 1
				var cs := CollisionShape2D.new()
				var r := RectangleShape2D.new()
				if ch == "=":
					r.size = Vector2(n * T, 12)
					cs.position = Vector2((x + n * 0.5) * T, y * T + 6)
					cs.one_way_collision = true
					oneway.add_child(cs)
				else:
					r.size = Vector2(n * T, T)
					cs.position = Vector2((x + n * 0.5) * T, (y + 0.5) * T)
					if ch == "I":
						ice.add_child(cs)
					else:
						solid.add_child(cs)
				cs.shape = r
				x = x2 + 1
			else:
				x += 1
	# 破紙牆：依連通區域建立可破壞的實體
	var region := 0
	for y in H:
		for x in W:
			if grid[y][x] == "X" and not x_regions.has(Vector2i(x, y)):
				var body := StaticBody2D.new()
				body.collision_layer = 1
				world.add_child(body)
				var stack := [Vector2i(x, y)]
				x_regions[Vector2i(x, y)] = region
				while stack.size() > 0:
					var c: Vector2i = stack.pop_back()
					var cs := CollisionShape2D.new()
					var r := RectangleShape2D.new()
					r.size = Vector2(T, T)
					cs.shape = r
					cs.position = Vector2((c.x + 0.5) * T, (c.y + 0.5) * T)
					body.add_child(cs)
					for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var nb: Vector2i = c + dv
						if nb.x >= 0 and nb.y >= 0 and nb.x < W and nb.y < H and grid[nb.y][nb.x] == "X" and not x_regions.has(nb):
							x_regions[nb] = region
							stack.append(nb)
				x_bodies[region] = body
				region += 1
	tile_art = TileArt.new()
	tile_art.level = self
	world.add_child(tile_art)
	fake_art = FakeArt.new()
	fake_art.level = self
	world.add_child(fake_art)
	var anim := AnimArt.new()
	anim.level = self
	world.add_child(anim)

func _run_char(ch: String) -> String:
	return "#" if ch == "^" else ch

func _spawn_entities() -> void:
	var seals_taken: Array = Game.seal_list(level_id)
	var seal_chars: Array = Game.SEAL_CHARS[level_id]
	for y in H:
		for x in W:
			var ch: String = grid[y][x]
			var base := Vector2((x + 0.5) * T, (y + 1) * T)  # 格子底部中央
			var mid := Vector2((x + 0.5) * T, (y + 0.5) * T)
			match ch:
				"P":
					spawn_pos = base + Vector2(0, -22)
					_clear_cell(x, y)
				"o", "H", "G", "1", "2", "3":
					var pk := Props.Pickup.new()
					pk.level = self
					pk.position = mid
					if ch == "o":
						pk.kind = "pearl"
					elif ch == "H":
						pk.kind = "heart"
					elif ch == "G":
						pk.kind = "gold"
						if Game.data.get("gold_ink", false):
							pk.free()
							pk = null
					else:
						var idx := int(ch) - 1
						pk.kind = "seal"
						pk.seal_index = idx
						pk.seal_char = seal_chars[idx]
						if seals_taken[idx]:
							pk.modulate.a = 0.3
							pk.kind = "seal"
							pk.set_meta("ghost", true)
					if pk:
						world.add_child(pk)
					_clear_cell(x, y)
				"C":
					var cp := Props.Checkpoint.new()
					cp.level = self
					cp.index = checkpoints.size()
					cp.position = base
					checkpoints.append(cp)
					world.add_child(cp)
					_clear_cell(x, y)
				"E":
					_make_exit(base)
					_clear_cell(x, y)
				"b", "r", "L":
					spawn_enemy(ch, base if ch != "r" else mid)
					_clear_cell(x, y)
				"K", "A":
					var npc := Props.Npc.new()
					npc.level = self
					npc.who = "cat" if ch == "K" else "painter"
					npc.position = base
					world.add_child(npc)
					_clear_cell(x, y)
				"B":
					_setup_boss(base)
					_clear_cell(x, y)
				"D":
					devourer = Devourer.new()
					devourer.level = self
					devourer.x = base.x - 300.0
					devourer.start_x = devourer.x
					world.add_child(devourer)
					_clear_cell(x, y)
	for s in data["signs"]:
		var sg := Props.Sign.new()
		sg.level = self
		sg.text = s[2]
		sg.position = Vector2((s[0] + 0.5) * T, (s[1] + 0.5) * T)
		world.add_child(sg)
	for m in data["movers"]:
		var mv := Props.Mover.new()
		mv.level = self
		mv.w_tiles = int(m[2])
		mv.axis = m[3]
		mv.dist = float(m[4])
		mv.speed = float(m[5])
		mv.theme = theme_name
		mv.position = Vector2(m[0] * T, m[1] * T)
		world.add_child(mv)
	player = Player.new()
	player.level = self
	player.position = spawn_pos
	world.add_child(player)
	brush = Brush.new()
	brush.level = self
	brush.player = player
	world.add_child(brush)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.player = player
	if devourer:
		devourer.stop_x = (checkpoints[0].global_position.x - 260.0) if checkpoints.size() > 0 else W * T
	if boss:
		boss.player = player

func _clear_cell(x: int, y: int) -> void:
	# 實體生成後，把格子還原成周圍的地形（留白房間內仍是留白，風區內仍有風）
	var fill := " "
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx >= 0 and ny >= 0 and nx < W and ny < H:
			var c: String = grid[ny][nx]
			if c == "F" or c == "w":
				fill = c
				if c == "F":
					break
	grid[y][x] = fill

func _is_wind_neighbor(x: int, y: int) -> bool:
	return (x > 0 and grid[y][x - 1] == "w") or (x + 1 < W and grid[y][x + 1] == "w")

func _make_exit(pos: Vector2) -> void:
	exit_node = Props.Exit.new()
	exit_node.level = self
	exit_node.position = pos
	world.add_child(exit_node)

func spawn_enemy(ch: String, pos: Vector2) -> Enemy:
	var e: Enemy
	match ch:
		"b":
			e = Bookworm.new()
			pos += Vector2(0, -8)
		"r":
			e = Crow.new()
		"L":
			e = StoneLion.new()
	e.level = self
	e.player = player
	e.position = pos
	world.add_child(e)
	return e

func _setup_boss(base: Vector2) -> void:
	boss = BookDemon.new()
	boss.level = self
	boss.floor_y = base.y
	# 場地邊界：往左右找牆
	var row := 2   # 以場地上方的一列尋找左右牆壁
	var cx := int(base.x / T)
	var lx := cx
	while lx > 0 and not (grid[row][lx - 1] in "#"):
		lx -= 1
	var rx := cx
	while rx < W - 1 and not (grid[row][rx + 1] in "#"):
		rx += 1
	boss.arena_left = lx * T
	boss.arena_right = (rx + 1) * T
	arena_gate_x = lx * T
	arena_top = T
	boss.setup()
	world.add_child(boss)
	var holes := BookDemon.HoleArt.new()
	holes.boss = boss
	world.add_child(holes)
	boss.defeated.connect(_on_boss_defeated)
	boss.hp_changed.connect(func(hp, mx): hud.set_boss(hp, mx))

func _build_camera() -> void:
	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(W * T)
	camera.limit_bottom = int(H * T)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	add_child(camera)
	camera.make_current()

func _build_ui() -> void:
	hud = load("res://scripts/ui/hud.gd").new()
	hud.level = self
	add_child(hud)
	hud.bind(player)
	pause_menu = load("res://scripts/ui/pause_menu.gd").new()
	pause_menu.level = self
	add_child(pause_menu)

# ---------- 每幀 ----------
func _physics_process(delta: float) -> void:
	if not finished and not get_tree().paused:
		stats["time"] += delta
	_thorn_cd = maxf(0.0, _thorn_cd - delta)
	pearl_combo = maxf(0.0, pearl_combo - delta)
	if pearl_combo <= 0.0:
		pearl_pitch = 1.0
	if player and not player.dead:
		_env_checks()
	_update_camera(delta)
	_boss_logic()
	var amb := get_node_or_null("Ambient")
	if amb:
		amb.global_position = camera.get_screen_center_position()
	if screen_fx and player:
		screen_fx.danger = 1.0 if (player.hearts == 1 and not player.dead) else 0.0

func _env_checks() -> void:
	var pr := player.get_rect()
	var c := player.global_position
	var ch := char_at(c)
	player.in_updraft = ch == "u" or char_at(c + Vector2(0, 18)) == "u"
	player.in_wind = ch == "w" or char_at(c + Vector2(0, 16)) == "w"
	# 墨淵
	if char_at(c + Vector2(0, 10)) == "~" or c.y > H * T + 60.0:
		_player_fell()
		return
	# 墨棘
	if _thorn_cd <= 0.0:
		var feet := pr.grow(3)
		for sx in [feet.position.x + 2, feet.get_center().x, feet.end.x - 2]:
			if char_at(Vector2(sx, feet.end.y)) == "^":
				player.hurt(Vector2(sx, feet.end.y + 20))
				player.velocity.y = -620.0
				_thorn_cd = 0.4
				break
	# 吞噬之牆
	if devourer and devourer.active and c.x < devourer.x + 18.0:
		_player_fell()

func _update_camera(delta: float) -> void:
	if not player:
		return
	var look := Vector2(player.facing * 70.0, -30.0)
	if player.velocity.y > 500.0:
		look.y = 90.0
	camera.global_position = player.global_position + look
	if shake_amt > 0.0:
		shake_amt = move_toward(shake_amt, 0.0, delta * 30.0)
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
	else:
		camera.offset = Vector2.ZERO

func shake(amount: float) -> void:
	if Game.settings.get("shake", true):
		shake_amt = maxf(shake_amt, amount)

# ---------- 查詢 ----------
func char_at(p: Vector2) -> String:
	var x := int(floor(p.x / T))
	var y := int(floor(p.y / T))
	if x < 0 or x >= W or y < 0 or y >= H:
		return " "
	return grid[y][x]

func is_solid_at(p: Vector2) -> bool:
	var ch := char_at(p)
	return ch in SOLID_CHARS

func is_solid_cell(x: int, y: int) -> bool:
	if x < 0 or x >= W or y < 0 or y >= H:
		return false
	return grid[y][x] in SOLID_CHARS

# ---------- 特效 ----------
func splat(pos: Vector2, size: float, count: int) -> void:
	splats.burst(pos, size, count)

func footprint(pos: Vector2) -> void:
	splats.footprint(pos)

## 命中停頓：極短時間把遊戲放慢，讓打擊更有份量。
func hitstop(ms: int, slow := 0.05) -> void:
	if not Game.settings.get("shake", true) and ms > 60:
		ms = 60
	var until := Time.get_ticks_msec() + ms
	if until <= _hitstop_until:
		return
	_hitstop_until = until
	_hitstop_id += 1
	var my := _hitstop_id
	Engine.time_scale = slow
	await get_tree().create_timer(ms / 1000.0, true, false, true).timeout
	# 只有最後（也就是結束最晚）的那次停頓負責恢復正常速度
	if my == _hitstop_id:
		Engine.time_scale = 1.0
		_hitstop_until = 0

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func impact(pos: Vector2, power := 1.0, col := Color(0.08, 0.07, 0.09)) -> void:
	splats.ring(pos, 34.0 * power, col, 5.0 * power, 0.3)
	splats.sparks(pos, int(6 * power) + 2, col, 420.0 * power)

func hint(text: String) -> void:
	if hud:
		hud.show_hint(text)

# ---------- 戰鬥 ----------
func slash_hit(a: Vector2, b: Vector2, dmg: int) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead:
			continue
		var cp := Geometry2D.get_closest_point_to_segment(e.center(), a, b)
		if cp.distance_to(e.center()) < e.radius + 14.0:
			e.damage(dmg, a)
	for pj in get_tree().get_nodes_in_group("projectile"):
		var cp2 := Geometry2D.get_closest_point_to_segment(pj.global_position, a, b)
		if cp2.distance_to(pj.global_position) < 22.0:
			pj.pop()
	if boss and boss_started and boss.hit_test(a, b, 12.0):
		boss.damage(dmg)
	# 破紙牆
	var steps := int(a.distance_to(b) / 10.0) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		var cell := Vector2i(int(floor(p.x / T)), int(floor(p.y / T)))
		if x_regions.has(cell):
			_break_region(x_regions[cell])
			break

func _break_region(id: int) -> void:
	if not x_bodies.has(id):
		return
	x_bodies[id].queue_free()
	x_bodies.erase(id)
	var cells := []
	for c in x_regions.keys():
		if x_regions[c] == id:
			cells.append(c)
	for c in cells:
		x_regions.erase(c)
		grid[c.y][c.x] = " "
		splats.paper_bits(Vector2((c.x + 0.5) * T, (c.y + 0.5) * T))
		if randf() < 0.5:
			splats.dust(Vector2((c.x + 0.5) * T, (c.y + 0.5) * T), 2, 1.2)
	hitstop(40)
	Audio.play("crumble", 0.1)
	shake(5.0)
	tile_art.queue_redraw()

func drop_pearl(pos: Vector2) -> void:
	var pk := Props.Pickup.new()
	pk.level = self
	pk.kind = "pearl"
	pk.dropped = true
	pk.vel = Vector2(randf_range(-120, 120), randf_range(-380, -240))
	world.add_child(pk)
	pk.global_position = pos

func spawn_ink_rain(pos: Vector2, delay: float) -> void:
	var r := RainDrop.new()
	r.level = self
	r.delay = 0.9 + delay
	r.target_y = boss.floor_y if boss else H * T
	world.add_child(r)
	r.global_position = pos

# ---------- 收集 ----------
func collect_pearl() -> void:
	stats["pearls"] += 1
	Game.add_pearls(1)
	pearl_combo = 0.6
	if player:
		var pp := player.global_position + Vector2(0, -30)
		splats.glint(pp + Vector2(randf_range(-8, 8), 10), Color(1, 1, 1), 16.0)
		var combo := int(round((pearl_pitch - 1.0) / 0.06)) + 1
		splats.float_text(pp, "+1" if combo < 3 else "+1 ×%d" % combo, Color(0.1, 0.09, 0.11), 20)
	Audio.play("pearl", 0.0, -3.0, pearl_pitch)
	pearl_pitch = minf(pearl_pitch + 0.06, 2.0)

func collect_seal(idx: int, ch: String) -> void:
	var list: Array = Game.seal_list(level_id)
	if list[idx]:
		Audio.play("pearl", 0.0, -6.0, 0.6)
		hint("這枚印章「%s」已經收藏過了。" % ch)
		return
	Game.take_seal(level_id, idx)
	Game.save_game()
	Audio.play("seal")
	shake(4.0)
	if player:
		splats.ring(player.global_position, 120.0, Color(0.72, 0.15, 0.12), 8.0, 0.6)
		splats.ring(player.global_position, 70.0, Color(0.72, 0.15, 0.12, 0.7), 5.0, 0.45)
		splats.glint(player.global_position, Color(1, 0.85, 0.7), 26.0, 6)
		splats.colored_burst(player.global_position, 22, 14, Color(0.72, 0.15, 0.12))
	screen_fx.hit_flash(Color(0.95, 0.75, 0.65), 0.35)
	var n := 0
	for v in Game.seal_list(level_id):
		if v:
			n += 1
	hud.banner("獲得印章「%s」" % ch, "本卷印章 %d / 3　　全部 %d / 12" % [n, Game.count_seals()])
	hud.refresh_seals()
	if Game.secret_unlocked():
		hint("十二方印已齊……長卷的盡頭，似乎多了一扇門。")

func collect_gold() -> void:
	Game.data["gold_ink"] = true
	Game.unlock("gold_ink")
	Game.save_game()
	Audio.play("seal")
	if player:
		splats.ring(player.global_position, 140.0, Color(0.86, 0.66, 0.18), 9.0, 0.7)
		splats.glint(player.global_position, Color(1, 0.9, 0.55), 30.0, 8)
		splats.colored_burst(player.global_position, 24, 18, Color(0.9, 0.72, 0.25))
	screen_fx.hit_flash(Color(1, 0.92, 0.6), 0.45)
	hud.banner("獲得金墨", "按 Q 或 Tab 切換墨色。金色墨跡會把你高高彈起！")
	hud.set_gold(false)

func touch_checkpoint(cp) -> void:
	player.set_ink(player.max_ink)
	if cp.active and checkpoint_index == cp.index:
		return
	for other in checkpoints:
		other.active = false
	cp.active = true
	checkpoint_index = cp.index
	spawn_pos = cp.global_position + Vector2(0, -30)
	Game.data["checkpoint"] = {"level": level_id, "index": cp.index}
	Game.save_game()
	Audio.play("checkpoint")
	splats.ring(cp.global_position + Vector2(-5, -10), 90.0, Color(0.72, 0.15, 0.12, 0.8), 6.0, 0.55)
	splats.glint(cp.global_position + Vector2(-5, -30), Color(1, 0.9, 0.8), 20.0, 4)
	splats.float_text(cp.global_position + Vector2(0, -60), "墨已補滿", Color(0.72, 0.15, 0.12), 22)
	hint("墨已補滿，進度已自動存檔。")
	if devourer and devourer.active and cp.global_position.x >= devourer.stop_x:
		devourer.finish()

# ---------- 受傷與死亡 ----------
func on_player_hurt() -> void:
	stats["damage"] += 1
	shake(7.0)

func _player_fell() -> void:
	if _fell or finished:
		return
	_fell = true
	Audio.play("hurt")
	player.hearts -= 1
	player.hearts_changed.emit(player.hearts, player.max_hearts)
	stats["damage"] += 1
	splat(player.global_position, 26, 12)
	if player.hearts <= 0:
		player.die()
		_fell = false
		return
	player.frozen = true
	player.visible = false
	await get_tree().create_timer(0.6).timeout
	player.visible = true
	player.frozen = false
	player.revive(spawn_pos)
	camera.global_position = player.global_position
	camera.reset_smoothing()
	if devourer and devourer.active:
		devourer.reset_behind(spawn_pos.x)
	_fell = false

func on_player_dead() -> void:
	Game.data["deaths"] = int(Game.data["deaths"]) + 1
	await get_tree().create_timer(1.3).timeout
	hud.show_game_over()

func respawn_from_checkpoint() -> void:
	player.revive(spawn_pos, true)
	player.frozen = false
	camera.global_position = player.global_position
	camera.reset_smoothing()
	if devourer and devourer.active:
		devourer.reset_behind(spawn_pos.x)
	if boss and boss_started and not boss.dead:
		# 頭目戰重來：書魔回滿血
		boss.hp = BookDemon.MAX_HP
		boss.holes.clear()
		hud.set_boss(boss.hp, BookDemon.MAX_HP)

func restart_level() -> void:
	Game.data["checkpoint"] = {}
	Game.play_level(level_id)

# ---------- 頭目 ----------
func _boss_logic() -> void:
	if not boss or boss_started or not player:
		return
	if player.global_position.x > arena_gate_x + 2.5 * T:
		boss_started = true
		_close_gate()
		hud.show_boss("書魔・千年蠹", BookDemon.MAX_HP)
		hud.banner("書魔・千年蠹", "以朱砂斬或踩踏擊中牠露出的頭！")
		await get_tree().create_timer(1.2).timeout
		boss.start()

func _close_gate() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(T, 4 * T)
	cs.shape = r
	cs.position = Vector2(arena_gate_x - T * 0.5, boss.floor_y - 2 * T)
	body.add_child(cs)
	world.add_child(body)
	var gy := int(boss.floor_y / T) - 4
	var gx := int(arena_gate_x / T) - 1
	for y in range(gy, gy + 4):
		grid[y][gx] = "#"
	tile_art.queue_redraw()
	splats.burst(Vector2(arena_gate_x - 20, boss.floor_y - 80), 30, 14)
	Audio.play("crumble")
	shake(8.0)

func _on_boss_defeated() -> void:
	hud.hide_boss()
	hud.banner("書魔伏誅", "長卷保住了！前往卷軸的結吧。")
	_make_exit(Vector2((boss.arena_left + boss.arena_right) * 0.5 + 200, boss.floor_y))
	for e in get_tree().get_nodes_in_group("enemy"):
		e.die()

# ---------- 對話 ----------
func talk_to(npc) -> void:
	if npc.who == "cat":
		if level_id == SECRET_LEVEL():
			hud.dialogue(Dialogue.CAT_DESK, Callable())
		elif not Game.data.get("met_cat", false):
			Game.data["met_cat"] = true
			Game.unlock("cat")
			Game.save_game()
			hud.dialogue(Dialogue.CAT_FIRST, Callable())
		else:
			hud.dialogue([Dialogue.CAT_AGAIN[randi() % Dialogue.CAT_AGAIN.size()]], Callable())
	else:
		hud.dialogue(Dialogue.PAINTER, func():
			finished = true
			Game.mark_cleared(level_id)
			if not ("true" in Game.data["endings"]):
				Game.data["endings"].append("true")
			Game.unlock("true_end")
			Game.save_game()
			Game.ending_type = "true"
			Game.playing = false
			Game.goto("res://scenes/ending.tscn"))

func SECRET_LEVEL() -> int:
	return Game.SECRET_LEVEL

# ---------- 過關 ----------
func complete_level() -> void:
	if finished:
		return
	finished = true
	player.frozen = true
	brush.enabled = false
	Audio.play("seal")
	Game.mark_cleared(level_id)
	if stats["damage"] == 0:
		Game.unlock("no_damage")
	var key := str(level_id)
	var best: Dictionary = Game.records.get("best_times", {})
	if not best.has(key) or float(best[key]) > float(stats["time"]):
		best[key] = stats["time"]
		Game.records["best_times"] = best
		Game.save_records()
	Game.save_game()
	await get_tree().create_timer(0.6).timeout
	hud.show_level_complete(stats)

func after_complete() -> void:
	Game.playing = false
	if level_id == 3:
		if not ("normal" in Game.data["endings"]):
			Game.data["endings"].append("normal")
		Game.save_game()
		Game.ending_type = "normal"
		Game.goto("res://scenes/ending.tscn")
	else:
		Game.goto("res://scenes/map.tscn")


# ======================================================================
# 內部類別：繪製與特效
# ======================================================================

class TileArt extends Node2D:
	var level
	var rock: Texture2D

	func _ready() -> void:
		rock = load("res://assets/textures/rock.png")
		z_index = 0

	func _solidish(x: int, y: int) -> bool:
		if x < 0 or x >= level.W:
			return true
		if y < 0 or y >= level.H:
			return y >= level.H
		return level.grid[y][x] in "#IX^F"

	func _draw() -> void:
		var T: float = level.T
		var th: Dictionary = level.THEMES[level.theme_name]
		var gcol: Color = th["ground"]
		var tname: String = level.theme_name
		for y in level.H:
			for x in level.W:
				var ch: String = level.grid[y][x]
				var r := Rect2(x * T, y * T, T, T)
				match ch:
					"#", "^":
						draw_rock(r, x, y, gcol, tname)
						if ch == "^":
							draw_thorns(r)
					"I":
						draw_rect(r, Color(0.78, 0.85, 0.9))
						draw_texture_rect_region(rock, r, Rect2(fmod(x * T, 320.0), fmod(y * T, 320.0), T, T), Color(0.8, 0.9, 1.0, 0.25))
						if not _solidish(x, y - 1):
							draw_line(r.position, r.position + Vector2(T, 0), Color(1, 1, 1, 0.95), 5.0)
						draw_line(r.position + Vector2(6, 30), r.position + Vector2(18, 14), Color(1, 1, 1, 0.6), 2.0)
						draw_line(r.position + Vector2(20, 34), r.position + Vector2(30, 22), Color(1, 1, 1, 0.4), 1.5)
					"X":
						draw_rect(r, Color(0.9, 0.85, 0.72))
						draw_rect(r.grow(-2), Color(0.55, 0.45, 0.3, 0.8), false, 2.0)
						var h := float((x * 73 + y * 37) % 17)
						draw_polyline(PackedVector2Array([r.position + Vector2(6, 4 + h), r.position + Vector2(18, 16), r.position + Vector2(14, 26), r.position + Vector2(30, 36)]), Color(0.35, 0.25, 0.15, 0.8), 1.5)
						draw_line(r.position + Vector2(18, 16), r.position + Vector2(32, 10 + h * 0.5), Color(0.35, 0.25, 0.15, 0.6), 1.2)
						if (x + y) % 3 == 0:
							draw_rect(Rect2(r.position + Vector2(24, 24), Vector2(10, 10)), Color(0.72, 0.15, 0.12, 0.7))
					"=":
						draw_platform(r, tname)

	func draw_rock(r: Rect2, x: int, y: int, gcol: Color, tname: String) -> void:
		var T: float = level.T
		draw_texture_rect_region(rock, r, Rect2(fmod(x * T, 320.0), fmod(y * T, 320.0), T, T), gcol)
		# 由上而下漸淡的水墨暈染
		var depth := 0
		while depth < 4 and _solidish(x, y - depth - 1) and y - depth - 1 >= 0:
			depth += 1
		draw_rect(r, Color(0.95, 0.92, 0.85, 0.05 * depth))
		var top_open := not _solidish(x, y - 1)
		if top_open:
			var j := sin(x * 1.7) * 2.0
			draw_line(r.position + Vector2(-1, 2 + j * 0.5), r.position + Vector2(T + 1, 2 - j * 0.5), Color(0.06, 0.06, 0.07), 6.0)
			match tname:
				"bamboo":
					for k in 3:
						var gx := r.position.x + 6 + k * 13 + sin(x * 3.1 + k) * 3
						draw_line(Vector2(gx, r.position.y), Vector2(gx - 3, r.position.y - 7 - (k % 2) * 4), Color(0.2, 0.3, 0.22), 2.0)
				"stream":
					if x % 3 == 0:
						draw_circle(r.position + Vector2(20, 0), 6.0, Color(0.25, 0.4, 0.3, 0.8))
				"snow":
					draw_rect(Rect2(r.position + Vector2(-1, -5), Vector2(T + 2, 9)), Color(0.98, 0.99, 1.0))
					draw_circle(r.position + Vector2(10 + sin(x) * 6, -3), 6.0, Color(0.98, 0.99, 1.0))
				"nest":
					if x % 2 == 0:
						draw_line(r.position + Vector2(10, 2), r.position + Vector2(14, 12), Color(0.55, 0.12, 0.08, 0.8), 2.0)
				"desk":
					draw_line(r.position + Vector2(0, 5), r.position + Vector2(T, 5), Color(0.65, 0.45, 0.28), 2.0)
		if not _solidish(x - 1, y):
			draw_line(r.position, r.position + Vector2(0, T), Color(0.06, 0.06, 0.07, 0.8), 3.0)
		if not _solidish(x + 1, y):
			draw_line(r.position + Vector2(T, 0), r.position + Vector2(T, T), Color(0.06, 0.06, 0.07, 0.8), 3.0)
		if tname == "desk" and (y % 2 == 0):
			draw_line(r.position + Vector2(0, 20 + sin(x * 0.7) * 4), r.position + Vector2(T, 20 + sin(x * 0.7 + 0.7) * 4), Color(0.3, 0.18, 0.1, 0.35), 1.5)

	func draw_thorns(r: Rect2) -> void:
		var T: float = level.T
		draw_rect(Rect2(r.position, Vector2(T, 10)), Color(0.95, 0.92, 0.85, 0.0))
		for k in 4:
			var bx := r.position.x + k * 10.0
			var tip := Vector2(bx + 5, r.position.y - 16 - (k % 2) * 5)
			draw_colored_polygon(PackedVector2Array([Vector2(bx, r.position.y + 2), tip, Vector2(bx + 10, r.position.y + 2)]), Color(0.08, 0.07, 0.08))
			draw_circle(tip + Vector2(0, 3), 2.0, Color(0.75, 0.13, 0.1))

	func draw_platform(r: Rect2, tname: String) -> void:
		var T: float = level.T
		var p := r.position
		match tname:
			"bamboo", "stream":
				draw_rect(Rect2(p + Vector2(0, 1), Vector2(T, 10)), Color(0.42, 0.55, 0.35))
				draw_line(p + Vector2(0, 3), p + Vector2(T, 3), Color(0.7, 0.8, 0.6), 2.0)
				draw_line(p + Vector2(T - 3, 0), p + Vector2(T - 3, 12), Color(0.22, 0.3, 0.18), 3.0)
			"snow":
				draw_rect(Rect2(p + Vector2(0, 2), Vector2(T, 9)), Color(0.4, 0.3, 0.22))
				draw_rect(Rect2(p + Vector2(0, -2), Vector2(T, 5)), Color(0.98, 0.99, 1.0))
			"desk":
				draw_rect(Rect2(p + Vector2(0, 1), Vector2(T, 11)), Color(0.55, 0.32, 0.18))
				draw_line(p + Vector2(0, 4), p + Vector2(T, 4), Color(0.75, 0.55, 0.3), 2.0)
			_:
				draw_rect(Rect2(p + Vector2(0, 1), Vector2(T, 10)), Color(0.45, 0.38, 0.3))
				draw_line(p + Vector2(0, 3), p + Vector2(T, 3), Color(0.7, 0.6, 0.5), 2.0)


class FakeArt extends Node2D:
	## 「留白」假牆：外觀與岩石相同。玩家靠近時，該區塊會變透明，露出裡面的祕密。
	var level
	var regions: Array = []   # 每個區塊：{"cells": [...], "rect": Rect2, "alpha": float}

	func _ready() -> void:
		z_index = 7
		var seen := {}
		for y in level.H:
			for x in level.W:
				if level.grid[y][x] == "F" and not seen.has(Vector2i(x, y)):
					var cells := []
					var stack := [Vector2i(x, y)]
					seen[Vector2i(x, y)] = true
					var rect := Rect2(x * level.T, y * level.T, level.T, level.T)
					while stack.size() > 0:
						var c: Vector2i = stack.pop_back()
						cells.append(c)
						rect = rect.merge(Rect2(c.x * level.T, c.y * level.T, level.T, level.T))
						for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							var n: Vector2i = c + d
							if n.x >= 0 and n.y >= 0 and n.x < level.W and n.y < level.H and level.grid[n.y][n.x] == "F" and not seen.has(n):
								seen[n] = true
								stack.append(n)
					regions.append({"cells": cells, "rect": rect, "alpha": 1.0})

	func _process(delta: float) -> void:
		if regions.is_empty() or not level.player:
			return
		var pr: Rect2 = level.player.get_rect()
		var changed := false
		for r in regions:
			var near: bool = (r["rect"] as Rect2).grow(20).intersects(pr)
			var target := 0.18 if near else 1.0
			var a: float = move_toward(r["alpha"], target, delta * 2.5)
			if absf(a - r["alpha"]) > 0.0001:
				r["alpha"] = a
				changed = true
		if changed:
			queue_redraw()

	func _draw() -> void:
		var art = level.tile_art
		var th: Dictionary = level.THEMES[level.theme_name]
		var T: float = level.T
		for r in regions:
			var a: float = r["alpha"]
			var g: Color = th["ground"]
			for c in r["cells"]:
				var rc := Rect2(c.x * T, c.y * T, T, T)
				draw_texture_rect_region(art.rock, rc, Rect2(fmod(c.x * T, 320.0), fmod(c.y * T, 320.0), T, T), Color(g, a))
				var depth := 0
				while depth < 4 and c.y - depth - 1 >= 0 and art._solidish(c.x, c.y - depth - 1):
					depth += 1
				draw_rect(rc, Color(0.95, 0.92, 0.85, 0.05 * depth * a))
				if not art._solidish(c.x, c.y - 1):
					draw_line(rc.position + Vector2(0, 2), rc.position + Vector2(T, 2), Color(0.06, 0.06, 0.07, a), 6.0)
				if not art._solidish(c.x - 1, c.y):
					draw_line(rc.position, rc.position + Vector2(0, T), Color(0.06, 0.06, 0.07, 0.8 * a), 3.0)
				if not art._solidish(c.x + 1, c.y):
					draw_line(rc.position + Vector2(T, 0), rc.position + Vector2(T, T), Color(0.06, 0.06, 0.07, 0.8 * a), 3.0)


class AnimArt extends Node2D:
	## 會動的地形：墨淵、上升氣流（飛瀑水氣）、寒風。
	var level
	var t := 0.0

	func _ready() -> void:
		z_index = 8

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var T: float = level.T
		var vp := get_viewport_rect()
		var inv := get_canvas_transform().affine_inverse()
		var tl: Vector2 = inv * vp.position
		var br: Vector2 = inv * vp.end
		var x0 := maxi(0, int(tl.x / T) - 1)
		var x1 := mini(level.W - 1, int(br.x / T) + 1)
		var y0 := maxi(0, int(tl.y / T) - 1)
		var y1 := mini(level.H - 1, int(br.y / T) + 1)
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var ch: String = level.grid[y][x]
				var p := Vector2(x * T, y * T)
				if ch == "~":
					var top: bool = y == 0 or level.grid[y - 1][x] != "~"
					draw_rect(Rect2(p, Vector2(T, T)), Color(0.07, 0.06, 0.08, 0.96))
					if top:
						var pts := PackedVector2Array()
						for k in 9:
							var xx := p.x + k * 5.0
							pts.append(Vector2(xx, p.y + 2 + sin(t * 2.5 + xx * 0.05) * 3.0))
						draw_polyline(pts, Color(0.45, 0.45, 0.5, 0.7), 2.0)
						if (x * 7 + int(t * 2)) % 5 == 0:
							draw_circle(p + Vector2(20, 12 + sin(t * 3 + x) * 3), 2.0, Color(0.5, 0.5, 0.55, 0.5))
				elif ch == "u":
					for k in 2:
						var yy := p.y + T - fmod(t * 160.0 + x * 31.0 + k * 20.0, T)
						draw_line(Vector2(p.x + 8 + k * 20, yy), Vector2(p.x + 8 + k * 20, yy - 14), Color(0.85, 0.92, 1.0, 0.55), 2.0)
					draw_rect(Rect2(p, Vector2(T, T)), Color(0.75, 0.85, 0.95, 0.12))
				elif ch == "w":
					var xx2 := p.x + T - fmod(t * 300.0 + y * 53.0, T)
					draw_line(Vector2(xx2, p.y + 12), Vector2(xx2 + 18, p.y + 12), Color(1, 1, 1, 0.45), 1.5)
					if (x + y) % 3 == 0:
						draw_circle(Vector2(p.x + T - fmod(t * 220.0 + x * 13.0, T), p.y + 28 + sin(t * 4 + x) * 4), 2.0, Color(1, 1, 1, 0.8))


class Decor extends Node2D:
	## 依主題繪製的中景裝飾（竹林、飛瀑、松樹、蛀洞、書案器物）。
	var level

	func _ready() -> void:
		z_index = -30

	func _draw() -> void:
		var T: float = level.T
		var w: float = level.W * T
		var h: float = level.H * T
		var rng := RandomNumberGenerator.new()
		rng.seed = 77 + level.level_id
		match level.theme_name:
			"bamboo":
				for i in int(w / 70.0):
					var x := rng.randf_range(0, w)
					var depth := rng.randf_range(0.25, 0.6)
					var col := Color(0.35, 0.45, 0.38, depth * 0.6)
					var bw := 6.0 + depth * 8.0
					draw_line(Vector2(x, h), Vector2(x + rng.randf_range(-20, 20), -20), col, bw)
					var seg := rng.randf_range(70, 110)
					var yy := h
					while yy > 0:
						draw_line(Vector2(x - bw, yy), Vector2(x + bw, yy), Color(col, col.a * 1.4), 2.0)
						if rng.randf() < 0.35:
							for k in 3:
								var a := rng.randf_range(-0.6, 0.6) + (PI if rng.randf() < 0.5 else 0.0)
								var leaf := PackedVector2Array([Vector2(x, yy), Vector2(x, yy) + Vector2(cos(a), sin(a) + 0.3) * 18 + Vector2(0, -4), Vector2(x, yy) + Vector2(cos(a), sin(a) + 0.4) * 40])
								draw_polyline(leaf, col, 4.0)
						yy -= seg
			"stream":
				for i in int(w / 600.0) + 1:
					var x := rng.randf_range(0, w)
					draw_rect(Rect2(x, 0, rng.randf_range(30, 60), h), Color(0.85, 0.9, 0.95, 0.25))
				for i in 4:
					var y := rng.randf_range(h * 0.3, h * 0.8)
					var bh := rng.randf_range(30, 60)
					for k in 6:
						draw_rect(Rect2(0, y + k * bh / 6.0, w, bh / 6.0), Color(1, 1, 1, 0.08 * sin(PI * (k + 0.5) / 6.0)))
			"snow":
				for i in int(w / 160.0):
					var x := rng.randf_range(0, w)
					var base := h - rng.randf_range(60, 300)
					var s := rng.randf_range(0.6, 1.3)
					var col := Color(0.3, 0.35, 0.38, 0.35)
					draw_line(Vector2(x, h), Vector2(x, base - 160 * s), Color(0.25, 0.2, 0.18, 0.35), 6.0 * s)
					for k in 4:
						var yy := base - k * 38.0 * s
						var ww := (70.0 - k * 14.0) * s
						draw_colored_polygon(PackedVector2Array([Vector2(x - ww, yy), Vector2(x, yy - 50 * s), Vector2(x + ww, yy)]), col)
						draw_colored_polygon(PackedVector2Array([Vector2(x - ww * 0.8, yy - 8), Vector2(x, yy - 50 * s), Vector2(x + ww * 0.3, yy - 30 * s)]), Color(1, 1, 1, 0.5))
			"nest":
				for i in int(w / 220.0):
					var c := Vector2(rng.randf_range(0, w), rng.randf_range(40, h - 200))
					var r := rng.randf_range(30, 90)
					var pts := PackedVector2Array()
					for k in 16:
						var a := TAU * k / 16.0
						pts.append(c + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.7, 1.15))
					draw_colored_polygon(pts, Color(0.12, 0.06, 0.05, 0.2))
					pts.append(pts[0])
					draw_polyline(pts, Color(0.6, 0.2, 0.1, 0.25), 3.0)
			"desk":
				# 巨大的器物剪影：筆筒、茶壺、鎮紙
				draw_rect(Rect2(300, 60, 260, h - 200), Color(0.45, 0.3, 0.2, 0.18))
				for k in 5:
					draw_line(Vector2(330 + k * 50, 60), Vector2(300 + k * 60, -400), Color(0.35, 0.2, 0.1, 0.2), 18.0)
				draw_circle(Vector2(2600, 380), 220, Color(0.3, 0.45, 0.45, 0.15))
				# 攤開的另一卷畫
				draw_rect(Rect2(3400, 330, 900, 90), Color(0.95, 0.9, 0.78, 0.35))
				draw_rect(Rect2(3388, 322, 14, 106), Color(0.4, 0.25, 0.12, 0.35))
				draw_rect(Rect2(4298, 322, 14, 106), Color(0.4, 0.25, 0.12, 0.35))
				draw_string(Game.font, Vector2(1300, 300), "千里江山", HORIZONTAL_ALIGNMENT_LEFT, -1, 160, Color(0.2, 0.15, 0.1, 0.08))


class Splats extends Node2D:
	## 墨點粒子、腳印與各種打擊特效（集中繪製，效能友善）。
	var parts: Array = []
	var prints: Array = []
	var fx: Array = []   # 衝擊環、火花、塵煙、閃光、飄字

	func _ready() -> void:
		z_index = 6

	func burst(pos: Vector2, size: float, count: int) -> void:
		for i in count:
			var a := randf() * TAU
			var sp := randf_range(60, 220) * (size / 20.0)
			parts.append({"p": pos, "v": Vector2(cos(a), sin(a) - 0.6) * sp, "r": randf_range(2.0, 5.0) * (size / 18.0), "life": randf_range(0.4, 0.9), "c": Color(0.08, 0.07, 0.09)})

	func colored_burst(pos: Vector2, size: float, count: int, col: Color) -> void:
		for i in count:
			var a := randf() * TAU
			var sp := randf_range(60, 240) * (size / 20.0)
			parts.append({"p": pos, "v": Vector2(cos(a), sin(a) - 0.6) * sp, "r": randf_range(1.5, 4.0) * (size / 18.0), "life": randf_range(0.35, 0.8), "c": col})

	func paper_bits(pos: Vector2) -> void:
		for i in 6:
			var a := randf() * TAU
			parts.append({"p": pos, "v": Vector2(cos(a), sin(a) - 1.0) * randf_range(80, 220), "r": randf_range(3.0, 7.0), "life": randf_range(0.6, 1.1), "c": Color(0.9, 0.85, 0.72)})

	func footprint(pos: Vector2) -> void:
		prints.append({"p": pos + Vector2(randf_range(-2, 2), 0), "life": 1.6})
		if prints.size() > 40:
			prints.pop_front()

	## 向外擴散的墨環
	func ring(pos: Vector2, r1: float, col := Color(0.08, 0.07, 0.09), width := 5.0, life := 0.35) -> void:
		fx.append({"k": "ring", "p": pos, "r1": r1, "c": col, "w": width, "life": life, "max": life})

	## 放射狀的筆鋒火花
	func sparks(pos: Vector2, count: int, col := Color(0.08, 0.07, 0.09), speed := 520.0, dir := Vector2.ZERO) -> void:
		for i in count:
			var a := randf() * TAU
			var d := Vector2(cos(a), sin(a))
			if dir != Vector2.ZERO:
				d = (dir.normalized() + d * 0.7).normalized()
			var life := randf_range(0.12, 0.28)
			fx.append({"k": "spark", "p": pos, "v": d * speed * randf_range(0.5, 1.0), "c": col, "life": life, "max": life, "len": randf_range(10, 22)})

	## 落地、起跳揚起的淡墨煙
	func dust(pos: Vector2, count := 5, spread := 1.0) -> void:
		for i in count:
			var side := -1.0 if i % 2 == 0 else 1.0
			var life := randf_range(0.35, 0.6)
			fx.append({"k": "puff", "p": pos + Vector2(randf_range(-6, 6), -2), "v": Vector2(side * randf_range(40, 120) * spread, randf_range(-50, -15)), "r": randf_range(5, 9), "c": Color(0.15, 0.14, 0.16, 0.32), "life": life, "max": life})

	## 收集物的四角閃光
	func glint(pos: Vector2, col := Color(1, 0.95, 0.75), size := 18.0, count := 1) -> void:
		for i in count:
			var off := Vector2.ZERO if count == 1 else Vector2(randf_range(-22, 22), randf_range(-22, 22))
			var life := randf_range(0.3, 0.5)
			fx.append({"k": "glint", "p": pos + off, "v": Vector2(0, -20), "c": col, "s": size * randf_range(0.7, 1.1), "life": life, "max": life, "rot": randf() * 0.6})

	## 往上飄的小字（例：+1）
	func float_text(pos: Vector2, text: String, col := Color(0.1, 0.09, 0.11), size := 22) -> void:
		fx.append({"k": "text", "p": pos, "v": Vector2(randf_range(-15, 15), -70), "c": col, "t": text, "fs": size, "life": 0.9, "max": 0.9})

	func _process(delta: float) -> void:
		for p in parts:
			p["v"].y += 900.0 * delta
			p["p"] += p["v"] * delta
			p["life"] -= delta
		parts = parts.filter(func(p): return p["life"] > 0.0)
		for f in prints:
			f["life"] -= delta
		prints = prints.filter(func(f): return f["life"] > 0.0)
		for e in fx:
			e["life"] -= delta
			if e.has("v"):
				if e["k"] == "spark":
					e["v"] *= 1.0 - minf(1.0, 6.0 * delta)
				elif e["k"] == "puff":
					e["v"] *= 1.0 - minf(1.0, 4.0 * delta)
				elif e["k"] == "text":
					e["v"].y *= 1.0 - minf(1.0, 2.5 * delta)
				e["p"] += e["v"] * delta
		fx = fx.filter(func(e): return e["life"] > 0.0)
		if fx.size() > 400:
			fx = fx.slice(fx.size() - 400)
		queue_redraw()

	func _draw() -> void:
		for f in prints:
			draw_circle(f["p"], 2.5, Color(0.08, 0.07, 0.09, 0.35 * clampf(f["life"], 0, 1)))
		for p in parts:
			var c: Color = p["c"]
			draw_circle(p["p"], p["r"] * clampf(p["life"] * 2.0, 0.2, 1.0), Color(c, clampf(p["life"] * 2.0, 0.0, 0.9)))
		for e in fx:
			var k: float = 1.0 - float(e["life"]) / float(e["max"])   # 0 → 1
			var c: Color = e["c"]
			match e["k"]:
				"ring":
					var r: float = float(e["r1"]) * (1.0 - pow(1.0 - k, 3.0))
					draw_arc(e["p"], maxf(1.0, r), 0.0, TAU, 40, Color(c, c.a * (1.0 - k)), maxf(1.0, float(e["w"]) * (1.0 - k)), true)
				"spark":
					var v: Vector2 = e["v"]
					var tail: Vector2 = e["p"] - v.normalized() * float(e["len"]) * (1.0 - k * 0.5)
					draw_line(tail, e["p"], Color(c, c.a * (1.0 - k)), maxf(1.0, 3.0 * (1.0 - k)), true)
				"puff":
					draw_circle(e["p"], float(e["r"]) * (1.0 + k * 1.6), Color(c, c.a * (1.0 - k)))
				"glint":
					var s: float = float(e["s"]) * sin(k * PI)
					if s < 1.5:
						continue
					var rot: float = e["rot"]
					var pc: Vector2 = e["p"]
					var a := Color(c, 0.95 * (1.0 - k * 0.5))
					for i in 2:
						var ax := Vector2.from_angle(rot + i * PI * 0.5)
						var px := ax.orthogonal() * s * 0.16
						draw_colored_polygon(PackedVector2Array([pc - ax * s, pc + px, pc + ax * s, pc - px]), a)
					draw_circle(pc, s * 0.18, Color(1, 1, 1, a.a))
				"text":
					var f: Font = Game.font
					var fs: int = e["fs"]
					var alpha := 1.0 if k < 0.6 else (1.0 - k) / 0.4
					var tw := f.get_string_size(e["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
					var pos: Vector2 = e["p"] - Vector2(tw * 0.5, 0)
					draw_string_outline(f, pos, e["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.97, 0.94, 0.86, alpha))
					draw_string(f, pos, e["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(c, alpha))


class Devourer extends Node2D:
	## 第四卷的吞噬之牆：從左方追來，吃掉整幅畫。
	var level
	var x := 0.0
	var start_x := 0.0
	var stop_x := 99999.0
	var speed := 135.0
	var active := false
	var delay := 2.5
	var t := 0.0
	var done := false

	func _ready() -> void:
		z_index = 11

	func _physics_process(delta: float) -> void:
		t += delta
		if done:
			modulate.a = move_toward(modulate.a, 0.0, delta)
			if modulate.a <= 0.0:
				queue_free()
			queue_redraw()
			return
		if not active:
			delay -= delta
			if delay <= 0.0 or (level.player and level.player.global_position.x > start_x + 500.0):
				active = true
				Audio.play("roar")
				level.shake(8.0)
				level.hint("書魔追來了！別回頭！")
		else:
			var dist: float = level.player.global_position.x - x
			var sp := speed + (60.0 if dist > 900.0 else 0.0)
			x = minf(x + sp * delta, stop_x)
			if fmod(t, 0.5) < delta:
				level.shake(1.5)
		queue_redraw()

	func reset_behind(px: float) -> void:
		x = px - 520.0
		active = false
		delay = 1.6

	func finish() -> void:
		if done:
			return
		done = true
		active = false
		level.hint("吞噬之牆停下了……前方就是書魔的巢穴。")

	func _draw() -> void:
		var h: float = level.H * level.T
		draw_rect(Rect2(x - 4000, -100, 4000, h + 200), Color(0.05, 0.03, 0.03, 0.97))
		var pts := PackedVector2Array()
		var steps := int(h / 20.0) + 2
		for i in steps:
			var y := i * 20.0 - 20.0
			pts.append(Vector2(x + sin(y * 0.07 + t * 5.0) * 14.0 + sin(y * 0.23 - t * 9.0) * 8.0, y))
		pts.append(Vector2(x - 60, h + 100))
		pts.append(Vector2(x - 60, -100))
		draw_colored_polygon(pts, Color(0.05, 0.03, 0.03, 0.97))
		for i in range(0, steps, 3):
			var p: Vector2 = pts[i]
			var jaw := absf(sin(t * 8.0 + i))
			draw_circle(p + Vector2(4, 0), 8.0, Color(0.15, 0.08, 0.06))
			draw_line(p + Vector2(8, -4), p + Vector2(16 + jaw * 6, -8), Color(0.6, 0.15, 0.1), 2.0)
			draw_line(p + Vector2(8, 4), p + Vector2(16 + jaw * 6, 8), Color(0.6, 0.15, 0.1), 2.0)
			draw_circle(p + Vector2(6, -2), 1.5, Color(1, 0.4, 0.2))


class RainDrop extends Node2D:
	## 書魔第三階段的墨雨：先標記落點，再從天而降。
	var level
	var delay := 1.0
	var target_y := 0.0
	var falling := false
	var vy := 0.0
	var t := 0.0

	func _ready() -> void:
		z_index = 9

	func _physics_process(delta: float) -> void:
		t += delta
		if not falling:
			delay -= delta
			if delay <= 0.0:
				falling = true
		else:
			vy += 1500.0 * delta
			position.y += vy * delta
			var p: Player = level.player
			if p and not p.dead and p.get_rect().grow(6).has_point(global_position):
				p.hurt(global_position)
				_pop()
				return
			if global_position.y >= target_y - 4.0 or level.is_solid_at(global_position):
				_pop()
				return
		queue_redraw()

	func _pop() -> void:
		level.splat(global_position, 14, 8)
		queue_free()

	func _draw() -> void:
		if not falling:
			var y := target_y - global_position.y
			var a := 0.3 + 0.3 * absf(sin(t * 12.0))
			draw_line(Vector2(0, 0), Vector2(0, y), Color(0.72, 0.15, 0.12, a * 0.3), 2.0)
			draw_circle(Vector2(0, y - 3), 14.0, Color(0.72, 0.15, 0.12, a))
		else:
			draw_circle(Vector2.ZERO, 10.0, Color(0.08, 0.07, 0.09))
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -4), Vector2(0, -26), Vector2(8, -4)]), Color(0.08, 0.07, 0.09))
