extends Node2D
## 潛航主場景：產生洞穴、放置生物與物品、處理聲音事件、結算。

const PlayerScript := preload("res://scripts/dive/player.gd")
const PickupScript := preload("res://scripts/dive/pickup.gd")
const MarkerScript := preload("res://scripts/dive/marker.gd")
const MerchantScript := preload("res://scripts/dive/merchant.gd")
const BossScript := preload("res://scripts/dive/boss.gd")
const WhaleScript := preload("res://scripts/dive/whale.gd")
const SonarRing := preload("res://scripts/dive/sonar_ring.gd")
const FxScript := preload("res://scripts/dive/fx.gd")
const PlanktonScript := preload("res://scripts/dive/plankton.gd")
const HudScript := preload("res://scripts/ui/hud.gd")
const PauseScript := preload("res://scripts/ui/pause_menu.gd")
const ENEMY_SCRIPTS := {
	"jelly": preload("res://scripts/dive/jelly.gd"),
	"eel": preload("res://scripts/dive/eel.gd"),
	"shrimp": preload("res://scripts/dive/shrimp.gd"),
	"crab": preload("res://scripts/dive/crab.gd"),
	"angler": preload("res://scripts/dive/angler.gd"),
	"vent": preload("res://scripts/dive/vent.gd"),
}

var zone := 0
var cave: Dictionary
var terrain: Terrain
var entities: Node2D
var fx: Node2D
var player: Node2D
var camera: Camera2D
var hud: CanvasLayer
var pause_menu: CanvasLayer
var lamp_glow: Node2D
var boss: Node2D = null
var whale: Node2D = null
var gate_node: Node2D = null
var beacon_node: Node2D = null
var gate_found := false
var now := 0.0
var run_crystals := 0
var run_kills := 0
var shake_amt := 0.0
var drain_mult := 1.0
var dark := 1.0
var ambient := 0.0
var ending := false
var rng := RandomNumberGenerator.new()
var tut_step := -1
var tut_timer := 0.0
var boss_spawned := false
var pending_true_end := false
var arena_center := Vector2.ZERO
var pillars: Array[Vector2] = []
var plankton: Node2D
var zoom_kick := 0.0
var hitstop_left := 0.0

func _ready() -> void:
	zone = Game.current_zone
	rng.randomize()
	var seed_value := rng.randi()
	cave = CaveGen.generate(zone, seed_value)
	_build_world()
	_populate()
	Audio.listener_active = true
	Game.data["stats"]["dives"] = int(Game.data["stats"]["dives"]) + 1
	match zone:
		Game.ZONE_BOSS:
			Audio.music("abyss")
			hud.title("無聲之淵\n深度 2000 公尺以下")
		Game.ZONE_SECRET:
			Audio.music("whale")
			hud.title("鯨落\n古歌的源頭")
		_:
			Audio.music(Game.ZONES[zone]["music"])
			hud.title("%s\n水深 %d–%d 公尺" % [Game.ZONES[zone]["name"], Game.ZONES[zone]["depth"][0], Game.ZONES[zone]["depth"][1]])
	if zone == 0 and not Game.data["tutorial_done"]:
		tut_step = 0
		tut_timer = 3.5
	elif zone == Game.ZONE_SECRET:
		get_tree().create_timer(3.5).timeout.connect(func(): hint("前方有巨大的影子……對牠發出聲納（右鍵）。"))

func _zone_colors() -> Array:
	match zone:
		Game.ZONE_BOSS:
			return [Color(0.85, 0.3, 0.4), Color(0.1, 0.03, 0.05), Color(0.05, 0.01, 0.02), Color(0.01, 0.0, 0.005)]
		Game.ZONE_SECRET:
			return [Color(0.6, 0.85, 1.0), Color(0.06, 0.1, 0.16), Color(0.03, 0.06, 0.12), Color(0.01, 0.02, 0.05)]
		_:
			var z: Dictionary = Game.ZONES[zone]
			return [z["edge"], z["rock"], z["bg_top"], z["bg_bot"]]

func _build_world() -> void:
	var cols := _zone_colors()
	var bg := CanvasLayer.new()
	bg.layer = -5
	add_child(bg)
	var bgd := BgDraw.new()
	bgd.top = cols[2]
	bgd.bot = cols[3]
	bgd.dive = self
	bgd.set_anchors_preset(Control.PRESET_FULL_RECT)
	bgd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(bgd)
	if zone != Game.ZONE_BOSS and zone != Game.ZONE_SECRET:
		dark = float(Game.ZONES[zone]["dark"])
	if zone == Game.ZONE_SECRET:
		ambient = 0.12
	lamp_glow = LampGlow.new()
	lamp_glow.dive = self
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lamp_glow.material = mat
	add_child(lamp_glow)
	terrain = Terrain.new()
	terrain.dive = self
	terrain.setup(cave, cols[0], cols[1])
	add_child(terrain)
	entities = Node2D.new()
	add_child(entities)
	fx = FxScript.new()
	fx.dive = self
	fx.z_index = 6
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = add_mat
	add_child(fx)
	player = PlayerScript.new()
	player.dive = self
	player.position = terrain.tile_center(cave["start"])
	add_child(player)
	plankton = PlanktonScript.new()
	plankton.dive = self
	plankton.color = cols[0].lerp(Color(0.6, 1.0, 0.95), 0.4)
	plankton.material = add_mat
	plankton.z_index = 1
	add_child(plankton)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.position = player.position
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = terrain.w * Terrain.T
	camera.limit_bottom = terrain.h * Terrain.T
	add_child(camera)
	camera.make_current()
	hud = HudScript.new()
	hud.dive = self
	add_child(hud)
	hud.setup_map(terrain.w, terrain.h)
	pause_menu = PauseScript.new()
	pause_menu.dive = self
	add_child(pause_menu)
	# 起點附近立刻顯影一次
	terrain.mark_explored_circle(player.position, 160.0)

func _add(e: Node2D, pos: Vector2) -> Node2D:
	e.set("dive", self)
	e.position = pos
	entities.add_child(e)
	return e

func _pickup(item: String, pos: Vector2, id: int = -1) -> Node2D:
	var p: Node2D = PickupScript.new()
	p.item = item
	p.data_id = id
	return _add(p, pos)

func _populate() -> void:
	var start: Vector2i = cave["start"]
	var spawns: Array = (cave["spawns"] as Array).duplicate()
	# 洗牌
	for i in range(spawns.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = spawns[i]
		spawns[i] = spawns[j]
		spawns[j] = tmp
	var used: Array[Vector2i] = []
	var take := func(min_start: float, min_sep: float) -> Vector2:
		for k in spawns.size():
			var s: Vector2i = spawns[k]
			if Vector2(s).distance_to(Vector2(start)) < min_start:
				continue
			var ok := true
			for u in used:
				if Vector2(u).distance_to(Vector2(s)) < min_sep:
					ok = false
					break
			if ok:
				used.append(s)
				spawns.remove_at(k)
				return terrain.tile_center(s)
		return Vector2.INF
	if zone == Game.ZONE_BOSS:
		_populate_arena()
		return
	beacon_node = MarkerScript.new()
	beacon_node.mtype = "beacon"
	_add(beacon_node, terrain.tile_center(start) + Vector2(0, -40))
	if zone == Game.ZONE_SECRET:
		_populate_secret(take)
		return
	var z: Dictionary = Game.ZONES[zone]
	gate_node = MarkerScript.new()
	gate_node.mtype = "boss_gate" if zone == 3 else "gate"
	_add(gate_node, terrain.tile_center(cave["goal"]))
	# 錄音帶
	for i in range(zone * 3, min(zone * 3 + 3, 11)):
		if not (Game.data["logs"] as Array).has(i):
			var p: Vector2 = take.call(16.0, 8.0)
			if p != Vector2.INF:
				_pickup("log", p, i)
	# 鯨歌碎片：放在密室裡
	var sec: Vector2i = cave["secret"]
	if sec.x >= 0:
		if not (Game.data["fragments"] as Array).has(zone):
			_pickup("fragment", terrain.tile_center(sec), zone)
		for k in 3:
			_pickup("bigcrystal", terrain.tile_center(sec) + Vector2.from_angle(k * TAU / 3.0) * 44.0)
	# 共鳴晶（成群出現）
	var n := int(z["crystals"])
	while n > 0:
		var c: Vector2 = take.call(4.0, 3.0)
		if c == Vector2.INF:
			break
		var group := rng.randi_range(2, 4)
		for g in group:
			_pickup("crystal", c + Vector2(rng.randf_range(-22, 22), rng.randf_range(-22, 22)))
		n -= group
	for k in 3:
		var bc: Vector2 = take.call(20.0, 6.0)
		if bc != Vector2.INF:
			_pickup("bigcrystal", bc)
	for k in 4:
		var bp: Vector2 = take.call(10.0, 8.0)
		if bp != Vector2.INF:
			_pickup("battery", bp)
	for k in 2:
		var rp: Vector2 = take.call(14.0, 8.0)
		if rp != Vector2.INF:
			_pickup("repair", rp)
	var dp: Vector2 = take.call(12.0, 8.0)
	if dp != Vector2.INF:
		_pickup("decoy_pack", dp)
	# 生物
	var enemies: Dictionary = z["enemies"]
	for k in enemies.keys():
		for i in int(enemies[k]):
			var ep: Vector2 = take.call(13.0, 4.0)
			if ep == Vector2.INF:
				break
			_add(ENEMY_SCRIPTS[k].new(), ep)
	# 寄居蟹商人
	var merchant_chance := 0.0 if zone == 0 else 0.5
	if zone == 1 and not Game.data["merchant_met"]:
		merchant_chance = 1.0
	if rng.randf() < merchant_chance:
		var mp: Vector2 = take.call(15.0, 6.0)
		if mp != Vector2.INF:
			_add(MerchantScript.new(), mp)
			Game.data["merchant_met"] = true

func _populate_arena() -> void:
	beacon_node = MarkerScript.new()
	beacon_node.mtype = "beacon"
	_add(beacon_node, terrain.tile_center(cave["start"]) + Vector2(-50, 0))
	var disp: Node2D = MarkerScript.new()
	disp.mtype = "dispenser"
	_add(disp, terrain.tile_center(Vector2i(24, 9)) + Vector2(50, 0))
	arena_center = Vector2(cave["center"]) * Terrain.T + Vector2(0, 0)
	for pc in cave["pillars"]:
		var pp := Vector2(pc) * Terrain.T
		pillars.append(pp)
		var deco := PillarGlow.new()
		deco.position = pp
		entities.add_child(deco)
	Game.data["decoys"] = max(int(Game.data["decoys"]), 3)
	for k in 6:
		_pickup("battery" if k % 2 == 0 else "repair", arena_center + Vector2.from_angle(k * TAU / 6.0) * 180.0)

func _populate_secret(take: Callable) -> void:
	var dist: PackedInt32Array = cave["dist"]
	var w: int = cave["w"]
	var maxd := 0
	for d in dist:
		maxd = max(maxd, d)
	var wps: Array[Vector2] = []
	for f in [0.3, 0.55, 0.8, 1.0]:
		var want := int(maxd * f)
		var best := -1
		var bd := 999999
		for i in dist.size():
			if dist[i] >= 0 and abs(dist[i] - want) < bd and terrain.grid[i] == 0:
				var tt := Vector2i(i % w, i / w)
				if CaveGen._open_around(terrain.grid, w, cave["h"], tt, 2):
					bd = abs(dist[i] - want)
					best = i
		if best >= 0:
			wps.append(terrain.tile_center(Vector2i(best % w, best / w)))
	whale = WhaleScript.new()
	whale.waypoints = wps
	_add(whale, terrain.tile_center(cave["start"]) + Vector2(320, 200))
	if terrain.solid_at(whale.position) and wps.size() > 0:
		whale.position = wps[0]
		wps.remove_at(0)
	for i in 40:
		var c: Vector2 = take.call(3.0, 2.0)
		if c != Vector2.INF:
			_pickup("crystal", c)

# ── 可見度 ───────────────────────────────────────────
func light_at(pos: Vector2) -> float:
	if player == null:
		return ambient
	var d := pos - player.global_position
	var dist := d.length()
	if not player.lamp_on:
		return maxf(ambient, clampf(1.0 - dist / 80.0, 0.0, 1.0) * 0.8)
	var R: float = Game.stat_lamp_radius() * dark
	if dist > R * 1.4:
		return ambient
	var omni := 1.0 - pow(dist / (R * 0.6), 2.0)
	var cone := 0.0
	if dist > 1.0:
		var ang := absf(angle_difference(d.angle(), player.aim.angle()))
		if ang < 0.6:
			var reach := R * 1.4 * (1.0 - ang / 0.6 * 0.3)
			cone = 1.0 - pow(dist / reach, 2.0)
	return clampf(maxf(maxf(omni, cone), ambient), 0.0, 1.0)

func sonar_targets() -> Array:
	var out: Array = []
	for c in entities.get_children():
		if c is Entity and not c.dead:
			out.append(c)
	return out

func sonar_ping(pos: Vector2, rng_r: float, from_player: bool, col: Color = Color(0.45, 1.0, 0.95)) -> void:
	var r: Node2D = SonarRing.new()
	r.dive = self
	r.max_r = rng_r
	r.color = col
	r.position = pos
	add_child(r)
	fx.glow(pos, 60.0, col, 0.5)
	fx.shockwave(pos, 70.0, col, 0.35)
	if from_player:
		zoom_punch(0.025)
		Audio.sfx("sonar", 0.0, randf_range(0.97, 1.03))
		emit_noise(pos, rng_r * 1.15, 1.0)

func emit_noise(pos: Vector2, radius: float, loud: float) -> void:
	for c in entities.get_children():
		if c is Entity and not c.dead and c.hearing > 0.0:
			if c.global_position.distance_to(pos) < radius:
				c.hear(pos, loud)
	if loud >= 0.4 and loud < 1.0:
		fx.ripple(pos, 60.0 + radius * 0.1, Color(1, 0.8, 0.6))

func find_hit(pos: Vector2, r: float) -> Node:
	for c in entities.get_children():
		if c is Entity and not c.dead and c.is_enemy and c.hit_test(pos, r):
			return c
	return null

func nearest_interactable() -> Node:
	if player == null or player.dead:
		return null
	var best: Node = null
	var bd := 70.0
	for c in entities.get_children():
		if c.has_method("prompt") and c.has_method("interact"):
			var d: float = c.global_position.distance_to(player.global_position)
			if d < bd and c.prompt() != "":
				bd = d
				best = c
	return best

func try_interact() -> void:
	var it := nearest_interactable()
	if it:
		it.interact()

func ui_blocking() -> bool:
	return hud.shop_panel.visible or hud.log_open or hud.big_map.visible

# ── 特效 ─────────────────────────────────────────────
func spawn_bubble(p: Vector2, v: Vector2) -> void:
	fx.bubble(p, v)

func spawn_spark(p: Vector2, col: Color, n: int) -> void:
	fx.spark(p, col, n)

## 頓幀：短暫放慢時間，讓打擊更有份量。
func hitstop(dur: float, scale: float = 0.08) -> void:
	if ending:
		return
	Engine.time_scale = scale
	hitstop_left = max(hitstop_left, dur)

func zoom_punch(a: float) -> void:
	zoom_kick = max(zoom_kick, a)

func flash(col: Color, a: float) -> void:
	hud.screen_flash(col, a)

func damage_text(p: Vector2, dmg: float, col: Color = Color(1, 0.95, 0.7)) -> void:
	fx.text(p + Vector2(0, -18), str(int(round(dmg))), col, 18 if dmg < 25 else 24)

func shake(a: float) -> void:
	if Game.settings["shake"]:
		shake_amt = max(shake_amt, a)

func toast(msg: String) -> void:
	hud.toast(msg)

func hint(msg: String) -> void:
	hud.hint(msg)

func open_shop(m: Node) -> void:
	hud.open_shop(m)

func reveal_gate() -> void:
	gate_found = true
	if gate_node:
		terrain.mark_explored_circle(gate_node.global_position, 120.0)
	toast("海圖上標出了深淵閘門的位置（按 M 查看）")

func zone_name() -> String:
	match zone:
		Game.ZONE_BOSS: return "無聲之淵"
		Game.ZONE_SECRET: return "鯨落"
	return Game.ZONES[zone]["name"]

func depth_m() -> int:
	var frac := 0.0
	if player:
		frac = clampf(player.global_position.y / (terrain.h * Terrain.T), 0.0, 1.0)
	match zone:
		Game.ZONE_BOSS: return int(2000 + 300 * frac)
		Game.ZONE_SECRET: return int(2600 + 200 * frac)
	var dr: Array = Game.ZONES[zone]["depth"]
	return int(lerp(float(dr[0]), float(dr[1]), frac))

# ── 主迴圈 ───────────────────────────────────────────
func _process(delta: float) -> void:
	now += delta
	if hitstop_left > 0.0:
		hitstop_left -= delta / max(Engine.time_scale, 0.01)
		if hitstop_left <= 0.0:
			Engine.time_scale = 1.0
	zoom_kick = max(zoom_kick - delta * 0.12, 0.0)
	var z := 1.0 + zoom_kick
	camera.zoom = Vector2(z, z)
	if player:
		Audio.listener = player.global_position
		var look := Vector2.ZERO
		if not player.dead:
			look = (get_global_mouse_position() - player.global_position).limit_length(220.0) * 0.18
			if player.lamp_on and Engine.get_process_frames() % 6 == 0:
				terrain.mark_explored_circle(player.global_position, Game.stat_lamp_radius() * dark * 0.6)
		camera.position = player.global_position + look
	shake_amt = max(shake_amt - delta * 30.0, 0.0)
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
	_tutorial(delta)
	if zone == Game.ZONE_BOSS and not boss_spawned and player and player.global_position.y > 15 * Terrain.T:
		_spawn_boss()
	if pending_true_end and not hud.log_open:
		pending_true_end = false
		_true_end()

func _unhandled_input(event: InputEvent) -> void:
	if ending:
		return
	if event.is_action_pressed("pause"):
		if hud.shop_panel.visible or hud.log_open:
			return
		if hud.big_map.visible:
			hud.toggle_map()
		else:
			pause_menu.open()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map"):
		hud.toggle_map()
		get_viewport().set_input_as_handled()

# ── 教學 ─────────────────────────────────────────────
const TUT := [
	["move", "用 W A S D（或方向鍵）移動，滑鼠控制方向。"],
	["sonar", "四周一片漆黑。按滑鼠右鍵（或空白鍵）發出聲納！"],
	["", "聲納照亮了岩壁和生物。但要小心——聲音也會吸引看不見的獵食者。"],
	["lamp", "按 F 可以開關探照燈。開燈看得清楚，但比較耗電，也會吸引趨光生物。"],
	["fire", "按滑鼠左鍵發射脈衝魚叉。"],
	["", "收集發光的共鳴晶，找到深處的深淵閘門！回到起點的綠色信標可以隨時返回母艦。"],
]

func _tutorial(delta: float) -> void:
	if tut_step < 0 or tut_step >= TUT.size():
		return
	tut_timer -= delta
	if tut_timer > 0.0:
		return
	var step: Array = TUT[tut_step]
	if hud.hint_time <= 0.5 or step[0] == "":
		hud.hint(step[1], 6.0 if step[0] == "" else 999.0)
	if step[0] == "":
		tut_step += 1
		tut_timer = 5.5
		if tut_step >= TUT.size():
			Game.data["tutorial_done"] = true
	else:
		tut_timer = 99999.0

func on_player_action(a: String) -> void:
	if tut_step < 0 or tut_step >= TUT.size():
		return
	if TUT[tut_step][0] == a:
		tut_step += 1
		tut_timer = 0.8
		hud.hint_time = 0.6

# ── 撿取 ─────────────────────────────────────────────
func crystal_value() -> int:
	if zone >= Game.ZONES.size():
		return 3
	return int(Game.ZONES[zone]["crystal_value"])

func collect(p: Node) -> void:
	match p.item:
		"crystal":
			run_crystals += crystal_value()
			Audio.sfx("crystal", -4.0, randf_range(0.95, 1.25))
			spawn_spark(p.global_position, Color(0.6, 1, 0.95), 5)
			fx.glow(p.global_position, 26.0, Color(0.5, 1, 0.95), 0.3)
			fx.text(p.global_position, "+%d" % crystal_value(), Color(0.6, 1, 0.95), 15)
		"bigcrystal":
			run_crystals += crystal_value() * 5
			Audio.sfx("crystal", 0.0, 0.8)
			fx.burst(p.global_position, Color(0.8, 0.7, 1), 0.8)
			fx.text(p.global_position, "+%d" % (crystal_value() * 5), Color(0.85, 0.75, 1), 22)
			toast("大型共鳴晶 +%d" % (crystal_value() * 5))
		"battery":
			player.recharge(35.0)
			Audio.sfx("pickup", 0.0, 1.1)
			toast("電量 +35")
		"repair":
			player.heal(30.0)
			Audio.sfx("pickup", 0.0, 0.9)
			toast("船殼修補 +30")
		"decoy_pack":
			Game.data["decoys"] = int(Game.data["decoys"]) + 2
			Audio.sfx("pickup")
			toast("誘餌浮標 +2")
		"log":
			Game.add_unique("logs", p.data_id)
			Game.save_game()
			Audio.sfx("tape")
			var lg: Array = Game.LOGS[p.data_id]
			hud.show_log(lg[0], lg[1])
			if p.data_id == 11:
				pending_true_end = true
		"fragment":
			Game.add_unique("fragments", p.data_id)
			Game.save_game()
			Audio.sfx("fragment")
			shake(4.0)
			fx.burst(p.global_position, Color(1, 0.9, 0.6), 2.0)
			flash(Color(1, 0.95, 0.8), 0.45)
			sonar_ping(p.global_position, 700.0, false, Color(1, 0.9, 0.6))
			var n := (Game.data["fragments"] as Array).size()
			hud.show_log("鯨歌碎片（%d／4）" % n, "一段古老而溫柔的旋律流進回聲的聲納陣列。\n" + ("四段碎片終於湊齊了。母艦上的芮塔博士或許能解讀它……" if n >= 4 else "還有其他碎片沉睡在別的海域。仔細聽，牠們藏在有裂痕的岩壁後面。"))

func on_enemy_killed(e: Node) -> void:
	run_kills += 1
	Game.data["stats"]["kills"] = int(Game.data["stats"]["kills"]) + 1
	Audio.sfx_at("enemy_die", e.global_position)
	fx.burst(e.global_position, Color(0.6, 0.95, 1.0), 1.0)
	hitstop(0.06)
	shake(4.0)
	var drops := 1 if e.kind in ["jelly", "shrimp"] else 2
	if e.kind == "boss":
		return
	for i in drops:
		var c := _pickup("crystal", e.global_position + Vector2(randf_range(-14, 14), randf_range(-14, 14)))
		c.call_deferred("set", "magnet", true)
	if randf() < 0.18:
		_pickup("battery", e.global_position)

# ── 頭目 ─────────────────────────────────────────────
func _spawn_boss() -> void:
	boss_spawned = true
	boss = BossScript.new()
	boss.arena_center = arena_center
	boss.pillars = pillars
	_add(boss, arena_center + Vector2(0, -60))
	boss.sonar_time = now
	Audio.sfx("boss_roar", 3.0)
	shake(16.0)
	zoom_punch(0.08)
	flash(Color(1, 0.3, 0.35), 0.35)
	sonar_ping(boss.global_position, 900.0, false, Color(1.0, 0.35, 0.4))
	Audio.music("boss")
	Game.discover("boss")
	hint("牠看不見，只聽得見聲音。用誘餌浮標（Q）或魚叉打牆的聲響，引牠撞上石柱！")

func boss_dying() -> void:
	Audio.stop_music(2.0)
	flash(Color(1, 1, 1), 0.8)
	zoom_punch(0.12)
	hitstop(0.35, 0.05)
	if boss:
		for i in 6:
			get_tree().create_timer(0.4 * i).timeout.connect(func():
				if is_instance_valid(boss):
					var sp: Vector2 = boss.segs[randi() % boss.segs.size()]
					fx.burst(sp, Color(0.6, 1.0, 0.95), 1.6)
					shake(10.0)
					Audio.sfx("enemy_die", 0.0, 0.6))
	hint("……")

func on_boss_dead() -> void:
	Game.data["boss_defeated"] = true
	Game.add_unique("cleared", Game.ZONE_BOSS)
	Game.data["crystals"] = int(Game.data["crystals"]) + run_crystals + 150
	Game.save_game()
	ending = true
	player.input_enabled = false
	Game.last_dive_result = {"type": "boss"}
	get_tree().create_timer(2.0).timeout.connect(func():
		hud.fade_out(2.0, func(): Game.change_scene("res://scenes/ending.tscn")))

func whale_arrived() -> void:
	shake(6.0)
	Audio.sfx("whale", 2.0, 0.8)
	toast("古鯨在一副巨大的骨骸旁停了下來。")
	hint("骨骸中間有一卷錄音帶在閃爍。")
	_pickup("log", whale.global_position + Vector2(0, 90), 11)

func _true_end() -> void:
	Game.data["true_end"] = true
	Game.save_game()
	ending = true
	Game.last_dive_result = {"type": "true"}
	Audio.stop_music(3.0)
	hud.fade_out(3.0, func(): Game.change_scene("res://scenes/ending.tscn"))

# ── 結算 ─────────────────────────────────────────────
func finish(kind: String) -> void:
	if ending:
		return
	ending = true
	player.input_enabled = false
	var kept := run_crystals
	if kind == "abort":
		kept = int(run_crystals * 0.7)
	Game.data["crystals"] = int(Game.data["crystals"]) + kept
	Game.data["stats"]["crystals_total"] = int(Game.data["stats"]["crystals_total"]) + kept
	var first_clear := false
	if kind == "clear" and zone < Game.ZONES.size():
		first_clear = Game.add_unique("cleared", zone)
		Game.data["unlocked"] = max(int(Game.data["unlocked"]), zone + 1)
	Game.save_game()
	Game.last_dive_result = {"type": kind, "zone": zone, "crystals": kept, "found": run_crystals, "kills": run_kills, "first_clear": first_clear}
	Audio.sfx("ascend" if kind != "clear" else "gate")
	fx.burst(player.global_position, Color(0.5, 1.0, 0.8) if kind != "clear" else Color(1, 0.85, 0.4), 1.6)
	zoom_punch(0.15)
	if kind == "clear" and zone == 3:
		Game.current_zone = Game.ZONE_BOSS
		hud.fade_out(1.5, func(): Game.change_scene("res://scenes/dive.tscn"))
	else:
		hud.fade_out(1.2, func(): Game.change_scene("res://scenes/base.tscn"))

func on_player_dead() -> void:
	if ending:
		return
	ending = true
	player.input_enabled = false
	spawn_spark(player.global_position, Color(1, 0.6, 0.4), 30)
	Audio.sfx("explode")
	shake(14.0)
	fx.burst(player.global_position, Color(1, 0.6, 0.4), 2.2)
	flash(Color(1, 0.4, 0.3), 0.6)
	var kept := int(run_crystals * 0.5)
	Game.data["crystals"] = int(Game.data["crystals"]) + kept
	Game.data["stats"]["losses"] = int(Game.data["stats"]["losses"]) + 1
	Game.save_game()
	Game.last_dive_result = {"type": "lost", "zone": zone, "crystals": kept, "found": run_crystals, "kills": run_kills, "first_clear": false}
	player.visible = false
	Audio.stop_music(1.5)
	get_tree().create_timer(1.4).timeout.connect(func(): hud.show_game_over(run_crystals - kept, kept))

func restart_dive() -> void:
	Game.change_scene("res://scenes/dive.tscn")

func go_base() -> void:
	Game.change_scene("res://scenes/base.tscn")

func _exit_tree() -> void:
	Audio.listener_active = false
	Engine.time_scale = 1.0

# ── 內部繪製類別 ─────────────────────────────────────
class BgDraw extends Control:
	var top: Color
	var bot: Color
	var dive: Node
	var snow: Array = []
	func _ready() -> void:
		for i in 90:
			snow.append(Vector3(randf(), randf(), randf_range(0.3, 1.0)))
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var s := size
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([top, top, bot, bot]))
		var cam := Vector2.ZERO
		var tt := 0.0
		if dive and dive.camera:
			cam = dive.camera.get_screen_center_position()
			tt = dive.now
		# 光束（淺海與鯨落）
		if dive and dive.zone in [0, 1, Game.ZONE_SECRET]:
			var ra := 0.03 if dive.zone != 1 else 0.015
			for i in 6:
				var x0 := fposmod(i * 260.0 - cam.x * 0.08 + sin(tt * 0.15 + i) * 40.0, s.x + 400) - 200
				draw_colored_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x0 + 60, 0), Vector2(x0 + 260, s.y), Vector2(x0 + 120, s.y)]), Color(0.6, 0.95, 1.0, ra * (0.6 + 0.4 * sin(tt * 0.5 + i * 1.7))))
		# 海雪：深海中緩緩下沉的有機微粒
		for p in snow:
			var x := fposmod(p.x * s.x - cam.x * p.z * 0.5 + sin(tt * 0.3 + p.y * 20.0) * 10.0, s.x)
			var y := fposmod(p.y * s.y - cam.y * p.z * 0.5 + tt * 12.0 * p.z, s.y)
			draw_circle(Vector2(x, y), 0.8 + p.z, Color(0.7, 0.85, 0.9, 0.1 + 0.15 * p.z))

class LampGlow extends Node2D:
	var dive: Node
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var p: Node2D = dive.player
		if p == null or p.dead:
			return
		var pos: Vector2 = p.global_position
		if not p.lamp_on:
			draw_circle(pos, 40.0, Color(0.2, 0.4, 0.45, 0.06))
			return
		var R: float = Game.stat_lamp_radius() * dive.dark
		var a: float = p.aim.angle()
		var pts := PackedVector2Array([pos])
		var cols := PackedColorArray([Color(1.0, 0.95, 0.75, 0.22)])
		for i in 13:
			var ang := a - 0.6 + 1.2 * i / 12.0
			pts.append(pos + Vector2.from_angle(ang) * R * 1.35)
			cols.append(Color(1.0, 0.95, 0.75, 0.0))
		draw_polygon(pts, cols)
		for k in 5:
			draw_circle(pos, R * 0.6 * (1.0 - k * 0.18), Color(0.8, 0.95, 1.0, 0.025))

class PillarGlow extends Node2D:
	var t := 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		for i in 10:
			var a := TAU * i / 10.0 + t * 0.2
			var c := 0.5 + 0.5 * sin(t * 2.0 + i)
			draw_circle(Vector2.from_angle(a) * 40.0, 2.5, Color(0.6, 1.0, 0.9, 0.3 + 0.5 * c))
		draw_arc(Vector2.ZERO, 44.0, 0, TAU, 32, Color(0.5, 0.9, 0.85, 0.18), 2.0)
