class_name Run
extends Node2D
## 一局遊戲的總控：地圖、玩家、妖怪生成、武器、碰撞、掉落、升級、事件、首領、存檔。

const CELL := 24.0
const VIEW_R := 380.0

var stage := 1
var char_id := "aoi"
var seed_v := 0
var time := 0.0
var level := 1
var xp := 0.0
var xp_need := 5.0
var kills := 0
var gold := 0
var ult := 0.0
var revives_left := 0
var rerolls_left := 0
var weapons: Array = []          # [{id, lvl, evo, t}]
var passives := {}               # id -> lvl
var blessings := {}              # 祠堂加成 id -> 次數
var st := {}
var dmg_stats := {}
var shrines_used: Array = []
var scrolls_got: Array = []
var midboss_done := false
var boss_spawned := false
var boss_dead := false
var victory := false
var over := false
var pending_levels := 0
var no_hit_boss := true
var racoon_time := -1.0
var racoon_done := false

var world: WorldGen
var root2d: Node2D
var actors: Node2D
var fx_layer: Node2D
var ground_fx: Node2D
var camera: Camera2D
var player: Player
var wpn: Weapons
var hud: Node
var post: ShaderMaterial
var post_rect: ColorRect
var overlay_layer: CanvasLayer

var enemies: Array = []
var projs: Array = []
var prof: Array = []  # 效能分析用（測試時設為 7 個 0）
var pickups: Array = []
var breakables: Array = []
var shrines: Array = []
var zones: Array = []             # 火焰地帶 [pos, r, dmg, ttl, tick]
var grid := {}
var boss: Boss
var spawn_t := 0.0
var elite_t := 50.0
var shake_amt := 0.0
var hurt_flash := 0.0
var flash_amt := 0.0
var regen_acc := 0.0
var tick_hits := {}               # "key:id" -> 剩餘冷卻
var events_done := {}
var paused_by_menu := false
var hitstop := 0.0
var time_scale_target := 1.0
var near_breakables: Array = []
var near_t := 0.0
var auto_test := false            # 測試用：自動選升級
var test_god := false
var ai_move := false             # 測試用：自動走位但升級與寶箱走正常介面
var pet: Node2D
var lights_on := false
# 模式與新系統
var endless := false              # 無盡模式
var hard := false                 # 修羅難度
var bosses_killed := 0
var next_boss_t := -1.0
var combo := 0
var combo_t := 0.0
var best_combo := 0
var ult_active := false
var meteors: Array = []           # 鬼火雨 [剩餘秒數, 位置, 已預警]
const COMBO_WINDOW := 2.5
# v1.5 爽快系統：殺氣→鬼神化、多重斬殺、屍體飛散、衝刺斬
const RAGE_MAX := 100.0
const RAGE_TIME := 12.0
const HORDE_GAP := 45.0            # v1.6 妖怪大潮間隔
const RESONANCE := 0.1             # v1.6 進化共鳴：每把進化武器全傷害 +10%
const MULTI_TIERS := [10, 25, 50, 100]
const MULTI_NAMES := ["十人斬！", "二十五人斬！", "五十人斬！！", "百人斬！！！"]
const SPLAT_CAP := 90
var rage := 0.0                    # 殺氣（集滿自動鬼神化）
var rage_t := 0.0                  # 鬼神化剩餘秒數
var rage_count := 0
var rage_booms: Array = []         # 鬼神化擊殺連爆待處理位置
var rage_aura: Sprite2D
var rage_after_t := 0.0
var kill_times: Array = []         # 最近 1 秒的擊殺時間（多重斬殺）
var multi_tier := 0
var best_multi := 0
var splats: Array = []
var xp_chain := 0
var xp_chain_t := 0.0
var dash_hits := {}
var oni_slash_t := 0.0
var last_ult_t := -99.0
var rage_pending := false
var horde_t := 60.0
var hordes := 0
var frame_kills := 0
const BASE_MIGHT := 1.2            # 全角色基礎傷害（v1.4 由 1.0 提高為 1.2）
const PERF_CAP := 380              # 同時存在的妖怪上限（效能），超過的「數量」轉成精英與血量
var shield_charges := 0
var shield_t := 0.0
var shield_node: Node2D
var laststand_cd := 0.0
var leech_budget := 0.0
var floor_n := 1
var resume_bosses: Array = []                   # 無限城目前樓層
var pressure := 1.0                # 數量超過效能上限時，轉成的額外血量倍率
# 百鬼夜行（收服的妖怪夥伴）
var allies: Array = []
var trail: Array = []              # 玩家走過的位置（新的在前），夥伴沿著它排隊
var parade_cd := 0.0
var parade_line: Line2D
const PARADE_CD := 14.0
const TRAIL_STEP := 5.0
const BOSS_MUL := 1.3
const ENDLESS_BOSS_GAP := 120.0
const ENDLESS_BOSSES := ["giantfrog", "giantflam", "giantspirit", "giantracoon", "bluesamurai", "tengu", "demoncyclop", "redsamurai"]


# ============================================================ 建立
func _ready() -> void:
	var args: Dictionary = G.pending_run
	var resume: Dictionary = args.get("resume", {})
	if not resume.is_empty():
		stage = int(resume["stage"])
		char_id = String(resume["char"])
		seed_v = int(resume["seed"])
		endless = bool(resume.get("endless", false))
		hard = bool(resume.get("hard", false))
	else:
		stage = int(args.get("stage", 1))
		char_id = String(args.get("char", "aoi"))
		seed_v = int(args.get("seed", randi()))
		endless = bool(args.get("endless", false))
		hard = bool(args.get("hard", false))
	if stage == 5:
		endless = true      # 無限城一定是無盡
	auto_test = bool(args.get("auto_test", false))
	test_god = bool(args.get("god", false))
	ai_move = bool(args.get("ai_move", false))
	_build_world()
	_build_layers()
	revives_left = G.shop_level("revive")
	rerolls_left = G.shop_level("reroll")
	if resume.is_empty():
		add_weapon(DB.CHARACTERS[char_id]["weapon"])
		recalc_stats()
		player.hp = st["max_hp"]
		racoon_time = randf_range(150.0, 400.0) if randf() < 0.35 else -1.0
		if char_id == "seimei":
			_add_ally(String(DB.STAGES[stage]["enemies"][0][0]), 1, false)
		if char_id == "kage":
			var first: Array = DB.STAGES[stage]["enemies"][0]
			_add_ally(String(first[0]), 1, false)
			_add_ally(String(first[0]), 1, false)
	else:
		_apply_resume(resume)
	_spawn_breakables()
	_spawn_shrines()
	_spawn_scrolls()
	if G.meta.get("pet", false):
		_spawn_pet()
	Snd.music(DB.STAGES[stage]["music"])
	hud.call("setup", self)
	floor_n = int(time / DB.FLOOR_TIME) + 1 if stage == 5 else 1
	if not resume_bosses.is_empty():
		floor_n = int(time / DB.FLOOR_TIME) + 1
		for rb in resume_bosses:
			spawn_boss(String(rb[0]), bool(rb[1]))
	if stage == 5:
		floor_n = int(time / DB.FLOOR_TIME) + 1
		_floor_tag()
	elif endless or hard:
		hud.call("mode_tag", ("無盡模式" if endless else "") + ("・" if endless and hard else "") + ("修羅難度" if hard else ""), Color(1.0, 0.55, 0.5) if hard else Color(0.7, 0.85, 1.0))
	if resume.is_empty():
		hud.call("banner", DB.STAGES[stage]["sub"], DB.STAGES[stage]["name"], Color(1, 0.9, 0.6))
		var seen: Array = G.meta.get("story_seen", [])
		if not auto_test and not G.test_mode and not seen.has(stage) and DB.STORY.has(stage):
			seen.append(stage)
			G.meta["story_seen"] = seen
			_play_story()
		elif not G.meta["tutorial_done"]:
			hud.call("show_tutorial")
	else:
		hud.call("banner", "繼續冒險", DB.STAGES[stage]["name"], Color(0.7, 0.9, 1.0))
	G.meta["runs"] = int(G.meta["runs"]) + (1 if resume.is_empty() else 0)



func _play_story() -> void:
	var c: Dictionary = DB.CHARACTERS[char_id]
	var ls: Array = []
	for l in DB.STORY[stage]:
		if String(l[0]) == "@":
			ls.append([c["face"], c["name"], l[2]])
		else:
			ls.append(l)
	get_tree().paused = true
	var d := preload("res://scripts/ui/dialog_ui.gd").new()
	overlay_layer.add_child(d)
	d.open(ls, func() -> void:
		get_tree().paused = false
		if not G.meta["tutorial_done"]:
			hud.call("show_tutorial"))


func _build_world() -> void:
	root2d = Node2D.new()
	add_child(root2d)
	world = WorldGen.new()
	world.generate(root2d, stage, seed_v)
	ground_fx = Node2D.new()
	ground_fx.z_index = -10
	root2d.add_child(ground_fx)
	actors = Node2D.new()
	actors.y_sort_enabled = true
	root2d.add_child(actors)
	world.place_props(actors)
	# 樹木搖擺
	var sway := ShaderMaterial.new()
	sway.shader = load("res://shaders/sway.gdshader")
	for c in actors.get_children():
		var s := c as Sprite2D
		if s and s.region_rect.size.y >= 32:
			s.material = sway
	fx_layer = Node2D.new()
	fx_layer.z_index = 10
	root2d.add_child(fx_layer)
	player = Player.new()
	player.setup(char_id)
	player.position = Vector2(WorldGen.SIZE, WorldGen.SIZE) * 0.5
	actors.add_child(player)
	camera = Camera2D.new()
	camera.position = player.position
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	root2d.add_child(camera)
	camera.make_current()
	wpn = Weapons.new(self)
	_build_ambience()


func _build_ambience() -> void:
	var fk := world.floor_key
	# 雲影
	if fk == "grass" or fk == "sand":
		for i in 7:
			var c := Sprite2D.new()
			c.texture = Fx.soft_tex()
			c.modulate = Color(0.05, 0.08, 0.15, 0.13)
			c.scale = Vector2(randf_range(9, 16), randf_range(5, 9))
			c.position = Vector2(randf() * WorldGen.SIZE, randf() * WorldGen.SIZE)
			c.z_index = -12
			c.set_meta("cloud", true)
			root2d.add_child(c)
	# 環境粒子（跟著鏡頭）
	var p := CPUParticles2D.new()
	p.amount = 40
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(380, 220)
	p.position = Vector2(0, -60)
	p.z_index = 30
	var mat := CanvasItemMaterial.new()
	mat.particles_animation = true
	mat.particles_anim_v_frames = 1
	match fk:
		"grass":
			p.texture = Fx.tex("FX/Particle/LeafPink.png")
			mat.particles_anim_h_frames = 6
			p.direction = Vector2(1, 0.6)
			p.gravity = Vector2(0, 6)
			p.initial_velocity_min = 12
			p.initial_velocity_max = 24
			p.angular_velocity_min = -60
			p.angular_velocity_max = 60
			p.amount = 26
		"sand":
			p.texture = Fx.soft_tex()
			mat.particles_anim_h_frames = 1
			p.direction = Vector2(1, 0.1)
			p.spread = 5
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 60
			p.initial_velocity_max = 110
			p.scale_amount_min = 0.05
			p.scale_amount_max = 0.12
			p.color = Color(1.0, 0.85, 0.6, 0.45)
			p.amount = 60
		"snow":
			p.texture = Fx.tex("FX/Particle/Snow.png")
			mat.particles_anim_h_frames = 7
			p.direction = Vector2(0.3, 1)
			p.gravity = Vector2(0, 4)
			p.initial_velocity_min = 14
			p.initial_velocity_max = 30
			p.amount = 90
		"dungeon":
			p.texture = Fx.tex("FX/Particle/Spark.png")
			mat.particles_anim_h_frames = 7
			p.direction = Vector2(0, -1)
			p.gravity = Vector2(0, -6)
			p.initial_velocity_min = 6
			p.initial_velocity_max = 18
			p.color = Color(1.0, 0.5, 0.3)
			p.amount = 50
	p.material = mat
	p.anim_offset_max = 1.0
	p.spread = maxf(p.spread, 20.0) if fk != "sand" else 5.0
	camera.add_child(p)
	if fk == "dungeon":
		lights_on = true
		var cm := CanvasModulate.new()
		cm.color = Color(0.42, 0.36, 0.5)
		root2d.add_child(cm)
		var pl := PointLight2D.new()
		pl.texture = Fx.glow_tex()
		pl.texture_scale = 5.0
		pl.color = Color(1.0, 0.75, 0.5)
		pl.energy = 1.1
		player.add_child(pl)


func _build_layers() -> void:
	# 後製
	var pl := CanvasLayer.new()
	pl.layer = 5
	add_child(pl)
	post_rect = ColorRect.new()
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pl.add_child(post_rect)
	post_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post = ShaderMaterial.new()
	post.shader = load("res://shaders/post.gdshader")
	var tints := {"grass": Color(1.03, 1.0, 0.94), "sand": Color(1.07, 0.98, 0.86), "snow": Color(0.94, 0.99, 1.08), "dungeon": Color(1.08, 0.9, 0.98)}
	post.set_shader_parameter("tint", tints[world.floor_key])
	post_rect.material = post
	# 霧
	if world.floor_key == "snow" or world.floor_key == "dungeon":
		var fogl := CanvasLayer.new()
		fogl.layer = 4
		add_child(fogl)
		var fog := TextureRect.new()
		fog.texture = Fx.tex("FX/Environment/Fog.png")
		fog.stretch_mode = TextureRect.STRETCH_TILE
		fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fog.modulate = Color(1, 1, 1, 0.16) if world.floor_key == "snow" else Color(0.7, 0.4, 0.6, 0.2)
		fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		fogl.add_child(fog)
		fog.position = Vector2(-320, -180)
		fog.size = Vector2(1600, 900)
		fog.set_meta("fog", true)
		var tw := fog.create_tween().set_loops()
		tw.tween_property(fog, "position", Vector2(0, -60), 30.0)
		tw.tween_property(fog, "position", Vector2(-320, -180), 30.0)
	elif world.floor_key == "grass":
		var rl := CanvasLayer.new()
		rl.layer = 4
		add_child(rl)
		var ray := TextureRect.new()
		ray.texture = Fx.tex("FX/Environment/Raylight.png")
		ray.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ray.material = Fx.additive()
		ray.modulate = Color(1, 0.95, 0.75, 0.09)
		ray.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ray.stretch_mode = TextureRect.STRETCH_SCALE
		rl.add_child(ray)
		ray.position = Vector2(-40, -20)
		ray.size = Vector2(520, 260)
	hud = preload("res://scripts/run/hud.gd").new()
	add_child(hud)
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 20
	overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_layer)


func _spawn_breakables() -> void:
	var defs := [["Backgrounds/Tilesets/TilesetElement.png", Rect2(0, 0, 16, 16)], ["Backgrounds/Tilesets/TilesetElement.png", Rect2(16, 0, 16, 16)],
		["Backgrounds/Tilesets/TilesetElement.png", Rect2(48, 0, 16, 16)], ["Backgrounds/Tilesets/TilesetElement.png", Rect2(64, 0, 16, 16)]]
	for pos in world.breakable_spots:
		var b := Node2D.new()
		b.position = pos
		var sh := Sprite2D.new()
		sh.texture = Fx.tex("Actor/Characters/Shadow.png")
		sh.modulate = Color(1, 1, 1, 0.5)
		b.add_child(sh)
		var s := Sprite2D.new()
		var d: Array = defs[randi() % defs.size()]
		s.texture = Fx.tex(d[0])
		s.region_enabled = true
		s.region_rect = d[1]
		s.offset = Vector2(0, -7)
		s.modulate = WorldGen.PROP_TINT[world.floor_key]
		b.add_child(s)
		if lights_on and randf() < 0.3:
			var l := PointLight2D.new()
			l.texture = Fx.glow_tex()
			l.texture_scale = 2.5
			l.color = Color(1.0, 0.5, 0.3)
			l.energy = 0.8
			b.add_child(l)
		actors.add_child(b)
		breakables.append(b)


func _spawn_shrines() -> void:
	for i in world.shrine_spots.size():
		var pos: Vector2 = world.shrine_spots[i]
		var s := Node2D.new()
		s.position = pos
		var ring := Sprite2D.new()
		ring.texture = Fx.ring_tex()
		ring.material = Fx.additive()
		ring.scale = Vector2(0.55, 0.36)
		ring.modulate = Color(1.0, 0.85, 0.4, 0.8)
		ring.z_index = -5
		s.add_child(ring)
		var st2 := Sprite2D.new()
		st2.texture = Fx.tex("Backgrounds/Tilesets/TilesetVillageAbandoned.png")
		st2.region_enabled = true
		st2.region_rect = Rect2(0, 48, 32, 48)
		st2.offset = Vector2(0, -20)
		s.add_child(st2)
		var g := Sprite2D.new()
		g.texture = Fx.glow_tex()
		g.material = Fx.additive()
		g.modulate = Color(1.0, 0.85, 0.4, 0.35)
		g.scale = Vector2(1.4, 1.4)
		g.position = Vector2(0, -20)
		s.add_child(g)
		s.set_meta("charge", 0.0)
		s.set_meta("idx", i)
		actors.add_child(s)
		shrines.append(s)
		if i in shrines_used:
			_dim_shrine(s)
		world._add_obstacle(pos + Vector2(0, -6), 10.0)


func _dim_shrine(s: Node2D) -> void:
	s.set_meta("used", true)
	(s.get_child(0) as Sprite2D).visible = false
	(s.get_child(2) as Sprite2D).visible = false
	(s.get_child(1) as Sprite2D).modulate = Color(0.6, 0.6, 0.65)


func _spawn_scrolls() -> void:
	for i in world.scroll_spots.size():
		var sid := "s%d_%d" % [stage, i]
		if sid in G.meta["scrolls"] or sid in scrolls_got:
			continue
		var pk := _make_pickup("scroll", i, world.scroll_spots[i])
		pk.extra = sid


func _spawn_pet() -> void:
	pet = Node2D.new()
	var s := Sprite2D.new()
	s.texture = Fx.tex("Actor/Animals/Cat/SpriteSheet.png")
	s.hframes = 2
	s.offset = Vector2(0, -7)
	pet.add_child(s)
	pet.position = player.position + Vector2(20, 10)
	actors.add_child(pet)


# ============================================================ 存讀
func to_save() -> Dictionary:
	var ws: Array = []
	for w in weapons:
		ws.append({"id": w["id"], "lvl": w["lvl"], "evo": w["evo"]})
	return {
		"stage": stage, "char": char_id, "seed": seed_v, "time": time, "level": level, "xp": xp,
		"kills": kills, "gold": gold, "ult": ult, "hp": player.hp, "revives": revives_left, "rerolls": rerolls_left,
		"weapons": ws, "passives": passives, "blessings": blessings, "dmg": dmg_stats,
		"shrines": shrines_used, "scrolls": scrolls_got, "midboss": midboss_done, "boss": boss_spawned,
		"events": events_done.keys(), "racoon": racoon_time, "racoon_done": racoon_done,
		"pending": pending_levels, "endless": endless, "hard": hard, "bosses_killed": bosses_killed,
		"next_boss": next_boss_t, "best_combo": best_combo, "rage": rage if rage_t <= 0.0 else 0.0, "allies": allies.map(func(a: Ally) -> Array: return [a.id, a.tier]),
		"alive_bosses": alive_bosses().filter(func(b: Enemy) -> bool: return (b as Boss).is_mid or stage == 5) \
			.map(func(b: Enemy) -> Array: return [(b as Boss).boss_id, (b as Boss).is_mid]),
		"laststand_cd": laststand_cd, "shield": shield_charges,
	}


func _apply_resume(r: Dictionary) -> void:
	time = float(r["time"])
	level = int(r["level"])
	xp = float(r["xp"])
	xp_need = _xp_req(level)
	kills = int(r["kills"])
	gold = int(r["gold"])
	ult = float(r["ult"])
	for w in r["weapons"]:
		weapons.append({"id": String(w["id"]), "lvl": int(w["lvl"]), "evo": bool(w["evo"]), "t": 0.5})
	for k in r["passives"]:
		passives[k] = int(r["passives"][k])
	for k in r.get("blessings", {}):
		blessings[k] = int(r["blessings"][k])
	for k in r.get("dmg", {}):
		dmg_stats[k] = float(r["dmg"][k])
	for i in r.get("shrines", []):
		shrines_used.append(int(i))
	for s in r.get("scrolls", []):
		scrolls_got.append(String(s))
	midboss_done = bool(r.get("midboss", false))
	for e in r.get("events", []):
		events_done[String(e)] = true
	racoon_time = float(r.get("racoon", -1.0))
	racoon_done = bool(r.get("racoon_done", false))
	recalc_stats()
	revives_left = int(r.get("revives", revives_left))
	rerolls_left = int(r.get("rerolls", rerolls_left))
	player.hp = minf(float(r["hp"]), st["max_hp"])
	pending_levels = int(r.get("pending", 0))
	for a in r.get("allies", []):
		_add_ally(String(a[0]), int(a[1]), false)
	bosses_killed = int(r.get("bosses_killed", 0))
	next_boss_t = float(r.get("next_boss", -1.0))
	best_combo = int(r.get("best_combo", 0))
	rage = float(r.get("rage", 0.0))
	# 存檔時首領還活著 → 讀檔後重新出現
	if bool(r.get("boss", false)) and bosses_killed == 0:
		events_done.erase("boss")
		time = minf(time, DB.STAGE_TIME - 3.0)
	# 存檔時還活著的中頭目（與無限城的首領）→ 讀檔後重新出現
	resume_bosses = r.get("alive_bosses", [])
	if not r.has("alive_bosses") and events_done.has("midboss") and not midboss_done:
		resume_bosses = [[DB.STAGES[stage]["midboss"], true]]
	laststand_cd = float(r.get("laststand_cd", 0.0))
	shield_charges = int(r.get("shield", 0))
	if endless and bosses_killed > 0:
		next_boss_t = minf(next_boss_t, time + 20.0) if next_boss_t > 0.0 else time + 20.0


func save_and_quit() -> void:
	G.save_run(to_save())
	_commit_meta(false)
	G.goto("title")


# ============================================================ 能力值
func recalc_stats() -> void:
	var cb: Dictionary = DB.CHARACTERS[char_id]["bonus"]
	var pl := func(k: String) -> int: return int(passives.get(k, 0))
	# 被動等級無上限：原本上限內用 lo，超過的部分用 hi（效果較小、有封頂）
	var lo := func(k: String) -> int: return mini(int(passives.get(k, 0)), int(DB.PASSIVES[k]["max"]))
	var hi := func(k: String) -> int: return maxi(0, int(passives.get(k, 0)) - int(DB.PASSIVES[k]["max"]))
	var bl := func(k: String) -> int: return int(blessings.get(k, 0))
	var sh := func(k: String) -> int: return mini(G.shop_level(k), int(DB.SHOP_SOFT_CAP.get(k, 999)))
	var s := {}
	s["max_hp"] = (100.0 + float(cb.get("max_hp", 0.0)) + pl.call("vital") * 20.0 + bl.call("hp") * 20.0) \
		* (1.0 + sh.call("hp") * 0.1) * (1.0 + lo.call("armor") * 0.1 + hi.call("armor") * 0.05)
	s["regen"] = pl.call("vital") * 0.3 + bl.call("hp") * 0.2 + float(cb.get("regen", 0.0))
	s["armor"] = float(cb.get("armor", 0.0)) + sh.call("armor") + pl.call("armor")
	var spd_mul: float = 1.0 + float(cb.get("speed", 0.0)) + lo.call("speed") * 0.08 + hi.call("speed") * 0.03 + sh.call("speed") * 0.05 + bl.call("speed") * 0.1
	s["speed"] = 74.0 * minf(spd_mul, 2.0)
	# BASE_MIGHT：v1.4 全角色基礎傷害提高 20%
	s["might"] = BASE_MIGHT + float(cb.get("might", 0.0)) + pl.call("might") * 0.1 + sh.call("might") * 0.05 + bl.call("might") * 0.15 \
		+ maxi(0, pl.call("amount") - 8) * 0.06
	s["area"] = minf(2.4, 1.0 + float(cb.get("area", 0.0)) + lo.call("area") * 0.1 + hi.call("area") * 0.05)
	s["cooldown"] = maxf(0.25, 1.0 - float(cb.get("cooldown", 0.0)) - lo.call("haste") * 0.08 - hi.call("haste") * 0.03 - sh.call("cooldown") * 0.03)
	s["amount"] = int(floor(mini(pl.call("amount"), 8) / 2.0))
	s["magnet"] = 48.0 * minf(8.0, 1.0 + float(cb.get("magnet", 0.0)) + lo.call("magnet") * 0.3 + hi.call("magnet") * 0.15 + sh.call("magnet") * 0.15)
	s["luck"] = 1.0 + pl.call("luck") * 0.1
	s["crit"] = minf(0.8, 0.05 + float(cb.get("crit", 0.0)) + pl.call("luck") * 0.05)
	s["crit_dmg"] = 2.0 + hi.call("luck") * 0.1
	s["xp"] = 1.0 + float(cb.get("xp", 0.0)) + G.shop_level("xp") * 0.06
	s["gold"] = 1.0 + G.shop_level("gold") * 0.1
	s["ally"] = 1.0 + float(cb.get("ally", 0.0))
	# 保命裝
	var shl: int = pl.call("shield")
	s["shield_cd"] = 0.0 if shl == 0 else maxf(4.0, 16.0 - lo.call("shield") * 2.0 - hi.call("shield") * 0.5)
	s["shield_max"] = 0 if shl == 0 else 1 + (1 if shl >= 3 else 0) + (1 if shl >= 6 else 0)
	s["dmg_taken"] = 1.0 - minf(0.7, lo.call("guard") * 0.08 + hi.call("guard") * 0.04)
	s["leech"] = lo.call("leech") * 0.15 + hi.call("leech") * 0.1 + float(cb.get("leech", 0.0))
	s["ult_gain"] = 1.0 + float(cb.get("ult_gain", 0.0))
	s["dash_cd"] = 1.0 - float(cb.get("dash", 0.0))
	var lsl: int = pl.call("laststand")
	s["ls_cd"] = 0.0 if lsl == 0 else maxf(20.0, 66.0 - lo.call("laststand") * 6.0 - hi.call("laststand") * 2.0)
	s["ls_heal"] = 0.0 if lsl == 0 else 0.12 + lsl * 0.03
	s["ls_inv"] = 2.0 + hi.call("laststand") * 0.2
	var evo_n := 0
	for w in weapons:
		if bool(w.get("evo", false)):
			evo_n += 1
	s["resonance"] = evo_n
	s["might"] = float(s["might"]) * (1.0 + evo_n * RESONANCE)
	if rage_t > 0.0:
		s["amount"] = int(s["amount"]) + 2
		s["magnet"] = float(s["magnet"]) * 3.0
		s["might"] = float(s["might"]) * 1.5
		s["cooldown"] = maxf(0.15, float(s["cooldown"]) * 0.6)
		s["speed"] = float(s["speed"]) * 1.25
	var old_max: float = st.get("max_hp", s["max_hp"])
	st = s
	if player and old_max < s["max_hp"]:
		player.hp += s["max_hp"] - old_max
	if shield_charges > int(s["shield_max"]):
		shield_charges = int(s["shield_max"])


func _xp_req(lv: int) -> float:
	return 5.0 + (lv - 1) * 8.0 + maxf(0.0, lv - 20.0) * 12.0 + maxf(0.0, lv - 35.0) * 30.0


# ============================================================ 主迴圈
func _physics_process(delta: float) -> void:
	if over:
		return
	if hitstop > 0.0:
		hitstop -= delta
		return
	var dt := delta
	time += dt
	G.meta["play_time"] = float(G.meta["play_time"]) + dt
	var t0 := Time.get_ticks_usec()
	_update_player(dt)
	_director(dt)
	var t1 := Time.get_ticks_usec()
	_build_grid()
	var t2 := Time.get_ticks_usec()
	_update_enemies(dt)
	var t3 := Time.get_ticks_usec()
	_update_projs(dt)
	var t4 := Time.get_ticks_usec()
	_update_pickups(dt)
	var t5 := Time.get_ticks_usec()
	_update_zones(dt)
	_update_misc(dt)
	_update_combo(dt)
	_update_allies(dt)
	_update_meteors(dt)
	_update_survival(dt)
	_update_rage(dt)
	var t6 := Time.get_ticks_usec()
	wpn.update(dt)
	var t7 := Time.get_ticks_usec()
	if frame_kills >= 8:
		shake(2.0 + minf(4.0, frame_kills * 0.1))
		flash_amt = maxf(flash_amt, minf(0.25, frame_kills * 0.01))
	frame_kills = 0
	if prof.size() == 7:
		var tt := [t1 - t0, t2 - t1, t3 - t2, t4 - t3, t5 - t4, t6 - t5, t7 - t6]
		for i in 7:
			prof[i] += tt[i]
	for k in tick_hits.keys():
		tick_hits[k] -= dt
		if tick_hits[k] <= 0.0:
			tick_hits.erase(k)
	if pending_levels > 0 and not get_tree().paused and not over:
		_open_levelup()


func _process(delta: float) -> void:
	# 鏡頭震動與後製
	camera.position = player.position + Vector2(0, -8)
	if shake_amt > 0.0 and G.settings["shake"]:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
		shake_amt = maxf(0.0, shake_amt - delta * 30.0)
	else:
		camera.offset = Vector2.ZERO
	hurt_flash = maxf(0.0, hurt_flash - delta * 2.5)
	flash_amt = maxf(0.0, flash_amt - delta * 2.0)
	if flash_amt <= 0.0:
		post.set_shader_parameter("flash_color", Color.WHITE)
	post.set_shader_parameter("hurt", hurt_flash)
	var fl := 1.0 if G.settings.get("flash", true) else 0.2
	post.set_shader_parameter("aberration", (hurt_flash * 3.0 + flash_amt * 2.0) * fl)
	post.set_shader_parameter("flash", flash_amt * 0.6 * fl)
	var ratio: float = player.hp / float(st["max_hp"])
	post.set_shader_parameter("low_hp", clampf((0.3 - ratio) / 0.3, 0.0, 1.0))
	Engine.time_scale = move_toward(Engine.time_scale, time_scale_target, delta * 2.0) if not get_tree().paused else Engine.time_scale


func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)


func aim_dir() -> Vector2:
	if not G.settings["auto_aim"] and not auto_test:
		var m := get_global_mouse_position() - (player.position + Vector2(0, -6))
		if m.length() > 4.0:
			return m.normalized()
	var n := nearest_enemies(player.position, 1, 220.0)
	if not n.is_empty():
		return ((n[0] as Node2D).position - player.position).normalized()
	return player.facing.normalized() if player.facing != Vector2.ZERO else Vector2.DOWN


func _update_player(dt: float) -> void:
	var mv := Vector2.ZERO
	if auto_test or ai_move:
		mv = _auto_move()
	else:
		mv = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if Input.is_physical_key_pressed(KEY_A): mv.x -= 1
		if Input.is_physical_key_pressed(KEY_D): mv.x += 1
		if Input.is_physical_key_pressed(KEY_W): mv.y -= 1
		if Input.is_physical_key_pressed(KEY_S): mv.y += 1
		# 按住滑鼠左鍵：朝游標方向移動
		if mv == Vector2.ZERO and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var to := get_global_mouse_position() - player.position
			if to.length() > 8.0:
				mv = to.normalized()
		mv = mv.limit_length(1.0)
		if mv.length() > 0.0:
			mv = mv.normalized() * minf(1.0, mv.length() * 1.5)
	player.move_dir = mv
	if player.dash_cd > 0.0:
		player.dash_cd -= dt
	var vel: Vector2 = mv * float(st["speed"])
	if player.dash_t > 0.0:
		player.dash_t -= dt
		vel = player.dash_vec * 300.0
		if int(player.dash_t * 60.0) % 2 == 0:
			Fx.afterimage(fx_layer, player.sprite, Color(1.0, 0.35, 0.25, 0.6) if rage_t > 0.0 else Color(0.5, 0.8, 1.0, 0.55))
		_dash_slash()
	elif rage_t > 0.0 and mv != Vector2.ZERO:
		rage_after_t -= dt
		if rage_after_t <= 0.0:
			rage_after_t = 0.07
			Fx.afterimage(fx_layer, player.sprite, Color(1.0, 0.3, 0.2, 0.45))
	player.position = world.resolve(player.position + vel * dt, player.radius)
	player.animate(dt)
	if trail.is_empty() or player.position.distance_to(trail[0]) >= TRAIL_STEP:
		trail.push_front(player.position)
		if trail.size() > 240:
			trail.pop_back()
	# 腳步塵土
	if mv != Vector2.ZERO and player.dash_t <= 0.0:
		player.step_t -= dt
		if player.step_t <= 0.0:
			player.step_t = 0.28
			var dust := Fx.anim(ground_fx, "FX/Smoke/SmokeCircular/SpriteSheet.png", player.position + Vector2(randf_range(-2, 2), 1), 10, 22.0, 0.5)
			dust.modulate = Color(1, 1, 1, 0.5)
	# 回復
	if float(st["regen"]) > 0.0 and player.hp < float(st["max_hp"]):
		player.hp = minf(float(st["max_hp"]), player.hp + float(st["regen"]) * dt)
	player.update_bar(player.hp / float(st["max_hp"]))


func try_dash() -> void:
	if player.dash_cd > 0.0 or player.dash_t > 0.0 or over:
		return
	var d := player.move_dir if player.move_dir != Vector2.ZERO else player.facing
	player.dash_vec = d.normalized()
	player.dash_t = 0.16
	player.dash_cd = dash_max_cd()
	dash_hits.clear()
	player.invuln = maxf(player.invuln, 0.3)
	Snd.play("dash", -2.0)
	Fx.anim(ground_fx, "FX/Smoke/Smoke/SpriteSheet.png", player.position, 6, 18.0, 0.8)


func dash_max_cd() -> float:
	return (0.5 if rage_t > 0.0 else 1.2) * float(st.get("dash_cd", 1.0))


## 衝刺斬：衝刺路徑上的妖怪受到傷害並被撞飛。
func _dash_slash() -> void:
	var hit := false
	var dmg := (16.0 + level * 1.5) * float(st["might"])
	for e in query(player.position, 16.0):
		var en: Enemy = e
		var key := en.get_instance_id()
		if dash_hits.has(key) or en.dead:
			continue
		dash_hits[key] = true
		hit = true
		damage_enemy(en, dmg * (0.5 if en.is_boss else 1.0), player.position - player.dash_vec * 10.0, 150.0, "dash")
		Fx.anim(fx_layer, "FX/SlashFx/Cut/SpriteSheet.png", en.position + Vector2(0, -6), 5, 24.0, 1.0, player.dash_vec.angle(), true, Color(1, 0.9, 0.7))
	if hit and dash_hits.size() <= 6:
		Snd.play("slash", -4.0, 0.1, 1.2)
		shake(2.0)


func _auto_move() -> Vector2:
	# 測試用 AI：繞圈風箏、避開敵群、順路撿寶石與寶箱
	var push := Vector2.ZERO
	var danger := 0.0
	for e in nearest_enemies(player.position, 10, 110.0):
		var d: Vector2 = player.position - (e as Node2D).position
		var w := 1.0 / maxf(8.0, d.length())
		push += d.normalized() * w * 70.0
		danger += w * 70.0
	# 繞圈：沿著敵群切線方向移動，不會被逼到角落
	if push.length() > 0.01:
		push += push.orthogonal().normalized() * minf(1.0, danger) * 0.8
	var center := Vector2(WorldGen.SIZE, WorldGen.SIZE) * 0.5
	var off := player.position - center
	if off.length() > 700.0:
		push -= off.normalized() * 0.6
	var best: Pickup = null
	var bd := 1e9
	for p in pickups:
		var pk: Pickup = p
		if pk.kind == "xp" or pk.kind == "chest" or pk.kind == "food":
			var d2 := pk.position.distance_squared_to(player.position)
			if d2 < bd:
				bd = d2
				best = pk
	if best and bd < 260.0 * 260.0:
		push += (best.position - player.position).normalized() * (1.0 if danger < 1.2 else 0.35)
	if push.length() < 0.2:
		push += Vector2.from_angle(time * 0.7)
	return push.normalized()


# ============================================================ 生成
func _director(dt: float) -> void:
	var sdef: Dictionary = DB.STAGES[stage]
	var minute := time / 60.0
	# 數量無限增加：超過效能上限的部分轉成精英機率與血量倍率（pressure）
	var want := 20.0 + time * 0.75
	var cap := float(PERF_CAP) if (endless or stage == 5) else 280.0
	var target_alive := int(minf(want, cap))
	var excess := maxf(0.0, want - cap) / cap
	pressure = 1.0 + excess * 0.8
	if boss_spawned and not boss_dead and is_instance_valid(boss) and not boss.dead:
		target_alive = mini(target_alive, 60 if bosses_killed == 0 else 140)
	if boss_dead:
		target_alive = 0
	spawn_t -= dt
	if spawn_t <= 0.0:
		spawn_t = 0.35
		var deficit := target_alive - enemies.size()
		var n := clampi(deficit, 0, 6 + int(minute) * 2)
		for i in n:
			spawn_enemy(_pick_enemy(sdef), _edge_pos(), randf() < minf(0.25, excess * 0.15))
	# 精英
	elite_t -= dt
	if elite_t <= 0.0 and not boss_dead:
		elite_t = 55.0
		var el: Array = sdef["elite"]
		spawn_enemy(el[0] if minute < 4.0 else el[1], _edge_pos(), true)
		hud.call("toast", "精英妖怪出現了！", Color(1.0, 0.8, 0.3))
	if stage == 5:
		_director_infinite()
	else:
		_director_events()
	# v1.6 妖怪大潮：定期一大群弱小妖怪從四面八方衝來
	horde_t -= dt
	if horde_t <= 0.0:
		horde_t = HORDE_GAP
		if not boss_dead and not (boss_spawned and is_instance_valid(boss) and not boss.dead and bosses_killed == 0 and stage != 5):
			_ev_horde()
	if racoon_time > 0.0 and not racoon_done and time >= racoon_time:
		racoon_done = true
		var r := spawn_enemy("goldracoon", player.position + Vector2.from_angle(randf() * TAU) * 160.0, false)
		r.max_hp *= 1.0 + minute * 0.5
		r.hp = r.max_hp
		hud.call("banner", "稀有事件", "金色浣熊出現了！", Color(1.0, 0.85, 0.3))
		Snd.play("secret")


func _director_events() -> void:
	# 事件
	_event_at(110.0, "ring1", _ev_ring)
	_event_at(205.0, "parade1", _ev_parade)
	_event_at(DB.MIDBOSS_TIME, "midboss", _ev_midboss)
	_event_at(DB.MIDBOSS2_TIME, "midboss2", _ev_midboss2)
	_event_at(320.0, "ring2", _ev_ring)
	_event_at(400.0, "parade2", _ev_parade)
	_event_at(270.0, "meteor1", _ev_meteor)
	_event_at(DB.STAGE_TIME, "boss", _ev_boss)
	if endless and bosses_killed > 0:
		var k := int((time - DB.STAGE_TIME) / 100.0)
		if k >= 1:
			_event_at(DB.STAGE_TIME + k * 100.0, "endless_ev%d" % k, [_ev_ring, _ev_parade, _ev_meteor][k % 3])
		if next_boss_t > 0.0 and time >= next_boss_t and (not is_instance_valid(boss) or boss.dead):
			next_boss_t = time + ENDLESS_BOSS_GAP
			var bid: String = ENDLESS_BOSSES[(bosses_killed - 1) % ENDLESS_BOSSES.size()]
			hud.call("warning")
			Snd.play("alert")
			spawn_boss(bid, false)
		if time >= 900.0:
			_achieve("endless_15")


# ============================================================ 無限城
func _director_infinite() -> void:
	var f := int(time / DB.FLOOR_TIME) + 1
	if f != floor_n:
		floor_n = f
		_new_floor()
	if time >= 900.0:
		_achieve("endless_15")


func _floor_tag() -> void:
	hud.call("mode_tag", "無限城・第 %d 層%s" % [floor_n, "・修羅" if hard else ""], Color(1.0, 0.55, 0.5) if hard else Color(0.85, 0.75, 1.0))


func alive_bosses() -> Array:
	return enemies.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e.is_boss and not e.dead)


func _new_floor() -> void:
	var f := floor_n
	_floor_tag()
	flash_amt = 0.6
	shake(5.0)
	Snd.play("alert2")
	Fx.ring(fx_layer, player.position, Color(0.8, 0.6, 1.0), 8.0, 260.0, 0.8)
	hud.call("banner", "無限城", "第 %d 層　妖氣更濃了……" % f, Color(0.85, 0.7, 1.0))
	G.meta["infinite_best"] = maxi(int(G.meta.get("infinite_best", 0)), f)
	if f >= 5:
		_achieve("infinite_5")
	if f >= 10:
		_achieve("infinite_10")
	if f >= 20:
		_achieve("infinite_20")
	var pool: Array = DB.INFINITE_BOSSES
	if f % 3 == 0:
		# 每 3 層一隻首領；每 15 層（同時是 5 的倍數）兩隻
		hud.call("warning")
		Snd.play("alert")
		Snd.music(DB.STAGES[stage]["boss_music"])
		spawn_boss(pool[(f / 3 - 1) % pool.size()], false)
		if f % 5 == 0:
			spawn_boss(pool[(f / 3 + 5) % pool.size()], false)
	elif f % 5 == 0:
		# 5 的倍數層：兩隻首領同時出現
		hud.call("warning")
		Snd.play("alert")
		Snd.music(DB.STAGES[stage]["boss_music"])
		spawn_boss(pool[(f / 5 + 1) % pool.size()], false)
		spawn_boss(pool[(f / 5 + 6) % pool.size()], false)
	elif f >= 4 and alive_bosses().size() < 3:
		# 第 4 層起的其他樓層：中頭目
		var mids := ["giantfrog", "giantflam", "giantspirit", "demoncyclop", "giantfrog2"]
		spawn_boss(mids[f % mids.size()], true)
		Snd.play("alert")
	if f % 2 == 0:
		_ev_ring()
	else:
		_ev_meteor()


func _event_at(t: float, key: String, f: Callable) -> void:
	if time >= t and not events_done.has(key):
		events_done[key] = true
		f.call()


func _hp_mul() -> float:
	var m := time / 60.0
	var b := float(DB.STAGES[stage]["hp_mul"]) * (1.0 + m * 0.33 + maxf(0.0, m - 5.0) * 0.25) * (1.6 if hard else 1.0)
	if stage == 5:
		b *= pow(1.13, floor_n - 1)                                  # 無限城：每層 ×1.13，沒有上限
	elif time > DB.STAGE_TIME:
		b *= pow(1.10, (time - DB.STAGE_TIME) / 60.0)                # 無盡：8 分鐘後每分鐘 ×1.10，沒有上限
	return b * pressure


func _dmg_mul() -> float:
	var d := 1.0 + minf(time / 600.0, 0.35)
	if stage == 5:
		d += (floor_n - 1) * 0.06
	elif time > DB.STAGE_TIME:
		d += (time - DB.STAGE_TIME) / 900.0
	return d


func _pick_enemy(sdef: Dictionary) -> String:
	var avail: Array = []
	for pair in sdef["enemies"]:
		if time >= float(pair[1]):
			avail.append(pair[0])
	if avail.size() >= 2 and randf() < 0.55:
		return avail[avail.size() - 1 - randi() % mini(3, avail.size())]
	return avail[randi() % avail.size()]


func _edge_pos() -> Vector2:
	var a := randf() * TAU
	var p := player.position + Vector2(cos(a) * 360.0, sin(a) * 230.0)
	return clamp_world(p)


func clamp_world(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 20.0, WorldGen.SIZE - 20.0), clampf(p.y, 20.0, WorldGen.SIZE - 20.0))


func spawn_enemy(id: String, pos: Vector2, elite: bool) -> Enemy:
	var e := Enemy.new()
	e.setup(id, _hp_mul(), _dmg_mul(), elite)
	if hard:
		e.dmg *= 1.3
	e.position = pos
	actors.add_child(e)
	enemies.append(e)
	G.meta["seen_enemies"][id] = int(G.meta["seen_enemies"].get(id, 0))
	# 出現特效
	e.modulate = Color(1, 1, 1, 0)
	e.create_tween().tween_property(e, "modulate:a", 1.0, 0.3)
	if elite:
		Fx.ring(fx_layer, pos, Color(1, 0.8, 0.3), 4.0, 30.0, 0.5)
	return e


func spawn_boss(bid: String, mid: bool) -> void:
	var b := Boss.new()
	# v1.4：首領整體 ×1.3；無盡每擊倒一隻再 +90%；無限城每層 ×1.15
	var bm := float(DB.STAGES[stage]["hp_mul"]) * (1.0 + time / 60.0 * 0.15) * (1.6 if hard else 1.0) * (1.0 + bosses_killed * 0.9) * BOSS_MUL
	if stage == 5:
		bm = 0.6 * pow(1.15, floor_n - 1) * (1.0 + floor_n * 0.1) * (1.6 if hard else 1.0) * BOSS_MUL
	b.setup_boss(bid, bm, mid, self)
	b.position = clamp_world(player.position + Vector2.from_angle(-PI * 0.5 + randf_range(-0.8, 0.8)) * 150.0)
	actors.add_child(b)
	enemies.append(b)
	boss = b
	G.meta["seen_enemies"][bid] = int(G.meta["seen_enemies"].get(bid, 0))
	Fx.ring(fx_layer, b.position, Color(1, 0.3, 0.3), 10, 120, 0.8)
	Fx.anim(fx_layer, "FX/Smoke/Smoke/SpriteSheet.png", b.position, 6, 12.0, 3.0)
	shake(6.0)
	no_hit_boss = true
	var d: Dictionary = DB.BOSSES[bid]
	hud.call("boss_intro", d["name"], d["title"], Fx.tex(d["face"]), mid)
	hud.call("show_boss_bar", b)


func _ev_ring() -> void:
	var sdef: Dictionary = DB.STAGES[stage]
	var id := _pick_enemy(sdef)
	var n := 36
	for i in n:
		var p := player.position + Vector2.from_angle(TAU * i / n) * 200.0
		spawn_enemy(id, clamp_world(p), false)
	hud.call("toast", "被包圍了！", Color(1.0, 0.5, 0.4))
	Snd.play("alert2")


func _ev_horde() -> void:
	var room := PERF_CAP + 40 - enemies.size()
	var n := mini(48 + int(time / 60.0) * 4, room)
	if n < 12:
		return
	hordes += 1
	var sdef: Dictionary = DB.STAGES[stage]
	var id := _pick_enemy(sdef)
	for i in n:
		var a := TAU * i / n + randf_range(-0.05, 0.05)
		var p := player.position + Vector2.from_angle(a) * randf_range(230.0, 290.0)
		var e := spawn_enemy(id, clamp_world(p), false)
		e.max_hp *= 0.4
		e.hp = e.max_hp
		e.spd *= 1.25
		e.horde = true
		e.sprite.modulate = Color(1.0, 0.85, 0.85)
	hud.call("banner", "妖怪大潮", "%d 隻妖怪蜂擁而至！砍個痛快！" % n, Color(1.0, 0.5, 0.35))
	Snd.play("alert2")
	shake(3.0)


func _ev_parade() -> void:
	hud.call("banner", "妖怪大遊行", "一大群妖怪橫越戰場！", Color(1.0, 0.6, 0.9))
	Snd.play("strange")
	var side := 1.0 if randf() < 0.5 else -1.0
	var ids := ["lantern", "flam", "skull", "spirit"]
	for i in 34:
		var y := player.position.y + randf_range(-150, 150)
		var x := player.position.x - side * (360.0 + i * 14.0)
		var e := spawn_enemy(ids[randi() % ids.size()], clamp_world(Vector2(x, y)), false)
		e.fixed_dir = Vector2(side, 0)
		e.life_t = 0.0


func _ev_meteor() -> void:
	hud.call("banner", "天災", "鬼火雨從天而降！留意紅圈", Color(1.0, 0.5, 0.3))
	Snd.play("alert2")
	for i in 26:
		var pos := clamp_world(player.position + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 210.0))
		meteors.append([1.0 + i * 0.22, pos, false])


func _update_meteors(dt: float) -> void:
	if meteors.is_empty():
		return
	var keep: Array = []
	for m in meteors:
		m[0] -= dt
		if m[0] <= 0.9 and not m[2]:
			m[2] = true
			# 落下中的火球與預警圈（追蹤玩家附近）
			if randf() < 0.5:
				m[1] = clamp_world(player.position + Vector2(randf_range(-40, 40), randf_range(-30, 30)))
			telegraph_circle(m[1], 26.0, 0.9)
			var fb := Sprite2D.new()
			fb.texture = Fx.tex("FX/Projectile/BigEnergyBall.png")
			fb.hframes = 4
			fb.modulate = Color(1.0, 0.55, 0.3)
			fb.material = Fx.additive()
			fb.position = m[1] + Vector2(60, -220)
			fb.z_index = 40
			fx_layer.add_child(fb)
			var tw := fb.create_tween()
			tw.tween_property(fb, "position", m[1], 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(fb.queue_free)
		if m[0] <= 0.0:
			var pos: Vector2 = m[1]
			damage_area(pos, 30.0, 30.0 + time * 0.12, 60.0, "meteor")
			Fx.anim(fx_layer, "FX/Elemental/Flam/SpriteSheet.png", pos, 5, 14.0, 2.4, 0.0, true, Color(1, 0.7, 0.5))
			Fx.glow(fx_layer, pos, Color(1.0, 0.5, 0.2, 0.8), 90.0, 0.35, 1.3)
			Fx.burst(fx_layer, pos, Color(1.0, 0.6, 0.2), 10, 90.0, 0.5, 1.5, "FX/Particle/Fire.png", 8)
			Snd.play("explode", -7.0, 0.1)
			shake(2.0)
			if player.position.distance_to(pos) < 28.0:
				hurt_player(18.0 * (1.3 if hard else 1.0), pos)
		else:
			keep.append(m)
	meteors = keep


func _ev_midboss2() -> void:
	# v1.4：每關 6 分鐘多一隻中頭目（借用下一關的中頭目）
	spawn_boss(DB.STAGES[stage % 4 + 1]["midboss"], true)
	hud.call("toast", "第二隻中頭目來襲！", Color(1.0, 0.6, 0.4))
	Snd.play("alert")


func _ev_midboss() -> void:
	spawn_boss(DB.STAGES[stage]["midboss"], true)
	Snd.play("alert")


func _ev_boss() -> void:
	boss_spawned = true
	Snd.music(DB.STAGES[stage]["boss_music"])
	hud.call("warning")
	Snd.play("alert")
	get_tree().create_timer(2.4, false).timeout.connect(_ev_boss_spawn)


func _ev_boss_spawn() -> void:
	if over or not is_inside_tree():
		return
	# 清掉部分小怪，讓舞台留給首領
	for e in enemies.duplicate():
		if not (e as Enemy).is_boss and randf() < 0.7:
			kill_enemy(e, false)
	spawn_boss(DB.STAGES[stage]["boss"], false)


# ============================================================ 空間網格
func _build_grid() -> void:
	grid.clear()
	enemies = enemies.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Enemy).dead)
	for e in enemies:
		var en: Enemy = e
		var k := Vector2i(floori(en.position.x / CELL), floori(en.position.y / CELL))
		if grid.has(k):
			grid[k].append(en)
		else:
			grid[k] = [en]


func query(pos: Vector2, r: float) -> Array:
	var out: Array = []
	var c0 := Vector2i(floori((pos.x - r) / CELL), floori((pos.y - r) / CELL))
	var c1 := Vector2i(floori((pos.x + r) / CELL), floori((pos.y + r) / CELL))
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			var k := Vector2i(x, y)
			if grid.has(k):
				for e in grid[k]:
					if not is_instance_valid(e):
						continue
					var en: Enemy = e
					var rr := r + en.radius
					if not en.dead and en.position.distance_squared_to(pos) <= rr * rr:
						out.append(en)
	return out


func nearest_enemies(pos: Vector2, n: int, max_r: float) -> Array:
	var cands := query(pos, max_r)
	cands.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.position.distance_squared_to(pos) < b.position.distance_squared_to(pos))
	return cands.slice(0, n)


func random_enemies(n: int, max_r: float) -> Array:
	var cands := query(player.position, max_r)
	cands.shuffle()
	# 首領優先
	for c in cands:
		if (c as Enemy).is_boss:
			cands.erase(c)
			cands.push_front(c)
			break
	return cands.slice(0, n)


# ============================================================ 妖怪
func _update_enemies(dt: float) -> void:
	var pp := player.position
	for e in enemies:
		var en: Enemy = e
		if en.dead:
			continue
		if en.freeze_t > 0.0:
			en.freeze_t -= dt
		if en.slow_t > 0.0:
			en.slow_t -= dt
		var want := en.think(dt, pp, self)
		# 分離
		var sep := Vector2.ZERO
		var k := Vector2i(floori(en.position.x / CELL), floori(en.position.y / CELL))
		if grid.has(k):
			var cnt := 0
			for o in grid[k]:
				if o == en or cnt > 6:
					continue
				cnt += 1
				var on: Enemy = o
				var d := en.position - on.position
				var min_d := en.radius + on.radius
				var l2 := d.length_squared()
				if l2 < min_d * min_d and l2 > 0.0001:
					sep += d / sqrt(l2) * (min_d - sqrt(l2)) * 6.0
		var mv := want + sep + en.knock
		en.knock = en.knock.move_toward(Vector2.ZERO, dt * 400.0)
		en.position += mv * dt
		if en.fixed_dir != Vector2.ZERO:
			if en.life_t > 9.0:
				en.dead = true
				en.queue_free()
				continue
		elif not en.is_boss:
			en.position = world.resolve(en.position, en.radius) if en.position.distance_squared_to(pp) < 90000.0 else clamp_world(en.position)
			# 太遠就搬到前方
			if en.position.distance_squared_to(pp) > 600.0 * 600.0:
				en.position = _edge_pos()
		else:
			en.position = clamp_world(en.position)
		en.animate(dt, mv)
		# 碰撞玩家
		if not en.dead and en.dmg > 0.0:
			var dist := en.position.distance_to(pp)
			if dist < en.radius + player.radius + (2.0 if not en.is_boss else 6.0):
				hurt_player(en.dmg, en.position)
	enemies = enemies.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Enemy).dead)


func hurt_player(amount: float, from: Vector2) -> void:
	if player.invuln > 0.0 or over or test_god:
		return
	# 不動護符：護盾完全抵擋一次
	if shield_charges > 0:
		shield_charges -= 1
		player.invuln = 0.5
		Snd.play("ice", -2.0, 0.05, 1.4)
		Fx.anim(fx_layer, "FX/Magic/Shield/SpriteSheetBlue.png", player.position + Vector2(0, -6), 6, 18.0, 2.2, 0.0, true)
		Fx.ring(fx_layer, player.position + Vector2(0, -6), Color(0.5, 0.85, 1.0), 6.0, 46.0, 0.35)
		return
	# 護甲最多只能擋掉 80%，金剛身再按比例減傷
	var a := maxf(maxf(1.0, amount * 0.2), amount - float(st["armor"])) * float(st["dmg_taken"])
	player.hp -= a
	player.invuln = 0.6
	player.hurt_t = 0.15
	hurt_flash = 1.0
	shake(4.0)
	hitstop = 0.04
	Snd.play("hurt")
	Fx.damage_number(fx_layer, player.position, a, false, Color(1.0, 0.35, 0.35))
	Fx.burst(fx_layer, player.position + Vector2(0, -6), Color(1, 0.3, 0.3), 8, 60.0)
	if boss and is_instance_valid(boss) and not boss.dead:
		no_hit_boss = false
	if player.hp < float(st["max_hp"]) * 0.3 and float(st["ls_cd"]) > 0.0 and laststand_cd <= 0.0:
		player.hp = maxf(player.hp, 1.0)   # 致命一擊也能撐住
		_last_stand()
	if player.hp <= 0.0:
		_player_down()


## 九死一生：低血量時爆發
func _last_stand() -> void:
	laststand_cd = float(st["ls_cd"])
	player.invuln = float(st["ls_inv"])
	player.hp = minf(float(st["max_hp"]), player.hp + float(st["max_hp"]) * float(st["ls_heal"]))
	flash_amt = 0.8
	shake(8.0)
	Snd.play("powerup", 2.0)
	hud.call("toast", "九死一生！", Color(1.0, 0.85, 0.4))
	Fx.ring(fx_layer, player.position, Color(1.0, 0.85, 0.4), 10.0, 150.0, 0.6)
	Fx.anim(fx_layer, "FX/Magic/Circle/SpriteSheetSpark2.png", player.position + Vector2(0, -6), 5, 14.0, 3.0, 0.0, true, Color(1.0, 0.9, 0.5))
	for e in query(player.position, 120.0):
		var en: Enemy = e
		damage_enemy(en, 30.0 * float(st["might"]), player.position, 260.0, "laststand")
	_achieve("last_stand")


func _update_survival(dt: float) -> void:
	leech_budget = minf(leech_budget + dt * (3.0 + int(passives.get("leech", 0))), 3.0 + int(passives.get("leech", 0)))
	if laststand_cd > 0.0:
		laststand_cd -= dt
	var smax := int(st.get("shield_max", 0))
	if smax > 0 and shield_charges < smax:
		shield_t += dt
		if shield_t >= float(st["shield_cd"]):
			shield_t = 0.0
			shield_charges += 1
			Fx.ring(fx_layer, player.position + Vector2(0, -6), Color(0.5, 0.85, 1.0, 0.8), 4.0, 26.0, 0.3)
	if smax > 0:
		if shield_node == null:
			shield_node = Node2D.new()
			var g := Sprite2D.new()
			g.texture = Fx.ring_tex()
			g.material = Fx.additive()
			shield_node.add_child(g)
			fx_layer.add_child(shield_node)
		shield_node.visible = shield_charges > 0
		shield_node.position = player.position + Vector2(0, -6)
		var g2 := shield_node.get_child(0) as Sprite2D
		var pul := 1.0 + sin(time * 5.0) * 0.05
		g2.scale = Vector2.ONE * (20.0 + shield_charges * 3.0) * 2.0 / 128.0 * pul
		g2.modulate = Color(0.5, 0.85, 1.0, 0.25 + 0.15 * shield_charges)


func _player_down() -> void:
	if revives_left > 0:
		revives_left -= 1
		player.hp = float(st["max_hp"])
		player.invuln = 2.5
		flash_amt = 1.0
		hud.call("banner", "替身術！", "以替身躲過致命一擊", Color(0.7, 0.9, 1.0))
		Snd.play("powerup")
		Fx.ring(fx_layer, player.position, Color(0.7, 0.9, 1.0), 10, 260, 0.8)
		for e in query(player.position, 220.0):
			if not (e as Enemy).is_boss:
				damage_enemy(e, 9999.0, player.position, 150.0, "revive")
		return
	over = true
	player.dead = true
	if rage_t > 0.0:
		_rage_end()
	Snd.play("gameover")
	Snd.music("lament")
	time_scale_target = 1.0
	var tw := create_tween()
	tw.tween_property(player.sprite, "rotation", PI * 0.5, 0.4)
	tw.tween_interval(1.2)
	var won := boss_dead or bosses_killed > 0
	tw.tween_callback(func() -> void: _end_run(won))


func enemy_shoot(pos: Vector2, dirv: Vector2, dmg: float, style: int) -> void:
	var tex := "FX/Projectile/EnergyBall.png"
	var col := Color(1.0, 0.4, 0.8, 0.7)
	var spd := 85.0
	if style == 2:
		col = Color(1.0, 0.35, 0.3, 0.8)
		spd = 95.0
	elif style == 3:
		col = Color(0.6, 0.5, 1.0, 0.8)
		spd = 80.0
	var p := spawn_proj(tex, 4, pos, dirv * spd, dmg, 4.0, 0, 6.0, col, 26.0, 1.0)
	p.hostile = true
	p.face_vel = false
	p.sprite.modulate = Color(1.0, 0.75, 0.9) if style != 3 else Color(0.8, 0.8, 1.2)


# ============================================================ 投射物
func spawn_proj(tex: String, frames: int, pos: Vector2, vel: Vector2, dmg: float, r: float, pierce: int,
		ttl: float, glow: Color, glow_size: float, scl: float) -> Proj:
	var p := Proj.new()
	p.make(tex, frames, glow, glow_size, scl)
	p.position = pos
	p.vel = vel
	p.dmg = dmg
	p.radius = r
	p.pierce = pierce
	p.ttl = ttl
	fx_layer.add_child(p)
	projs.append(p)
	return p


func _update_projs(dt: float) -> void:
	var pp := player.position + Vector2(0, -6)
	for p in projs:
		var pr: Proj = p
		if pr.dead:
			continue
		if pr.homing > 0.0:
			var n := nearest_enemies(pr.position, 1, 90.0)
			if not n.is_empty():
				var want := ((n[0] as Node2D).position - pr.position).normalized() * pr.vel.length()
				pr.vel = pr.vel.lerp(want, minf(1.0, dt * pr.homing))
		pr.step(dt, pp)
		if pr.pull > 0.0:
			for e in query(pr.position, pr.radius * 2.6):
				var pe: Enemy = e
				if not pe.is_boss:
					pe.knock = (pr.position - pe.position).normalized() * pr.pull
		if pr.hostile:
			if pr.position.distance_to(pp) < pr.radius + 4.0:
				hurt_player(pr.dmg, pr.position)
				_kill_proj(pr)
				continue
		else:
			if pr.target != Vector2.INF and pr.position.distance_to(pr.target) < 6.0:
				_explode(pr)
				continue
			for e in query(pr.position, pr.radius):
				var en: Enemy = e
				var iid := en.get_instance_id()
				if pr.hit_ids.has(iid):
					continue
				if pr.explode_r > 0.0:
					_explode(pr)
					break
				pr.hit_ids[iid] = pr.rehit if pr.rehit > 0.0 else 999.0
				damage_enemy(en, pr.dmg, pr.position - pr.vel.normalized() * 6.0, pr.knock, pr.weapon)
				if pr.slow > 0.0:
					en.slow_t = 1.5
					en.slow_amt = pr.slow
				if Fx.allow("spark", 14):
					Fx.anim(fx_layer, "FX/Particle/Spark.png", pr.position, 7, 30.0, 1.0, randf() * TAU, true)
				if pr.pierce == 0:
					_kill_proj(pr)
					break
				elif pr.pierce > 0:
					pr.pierce -= 1
			_hit_breakables(pr.position, pr.radius)
		if pr.ttl <= 0.0 and not pr.dead:
			if pr.explode_r > 0.0:
				_explode(pr)
			else:
				_kill_proj(pr)
	projs = projs.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Proj).dead)


func _kill_proj(p: Proj) -> void:
	p.dead = true
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 0.0, 0.06)
	tw.tween_callback(p.queue_free)


func _explode(p: Proj) -> void:
	if p.weapon == "hamaya_rain":
		damage_area(p.position, p.explode_r, p.dmg, 20.0, "hamaya")
		Fx.anim(fx_layer, "FX/Magic/Circle/SpriteSheetSpark2.png", p.position, 5, 20.0, p.explode_r / 14.0, 0.0, true, Color(1.0, 0.95, 0.6))
		Fx.glow(fx_layer, p.position, Color(1.0, 0.9, 0.5, 0.7), p.explode_r * 3.0, 0.25, 1.2)
		Snd.play("hit", -8.0, 0.2, 1.3)
		_kill_proj(p)
		return
	if p.weapon == "smoke" or p.weapon == "dokugiri":
		var ev := p.weapon == "dokugiri"
		damage_area(p.position, p.explode_r, p.dmg, 40.0, p.weapon)
		Fx.anim(fx_layer, "FX/Smoke/Smoke/SpriteSheet.png", p.position, 6, 14.0, p.explode_r / 10.0, 0.0, true, Color(0.75, 1.0, 0.6))
		Fx.ring(fx_layer, p.position, Color(0.6, 1.0, 0.5, 0.8), 4.0, p.explode_r * 1.1, 0.3)
		Snd.play("explode", -9.0, 0.1, 1.2)
		wpn.add_cloud(p.position, int(p.get_meta("lv", 1)), ev)
		_kill_proj(p)
		return
	var big := p.weapon == "gouka"
	var r := p.explode_r
	damage_area(p.position, r, p.dmg, 50.0, p.weapon)
	Fx.anim(fx_layer, "FX/Elemental/Flam/SpriteSheet.png", p.position, 5, 14.0, minf(r / 11.0, 2.4), 0.0, true, Color(1, 0.8, 0.6))
	Fx.glow(fx_layer, p.position, Color(1.0, 0.5, 0.15, 0.8), r * 3.0, 0.35, 1.3)
	Fx.ring(fx_layer, p.position, Color(1.0, 0.6, 0.2, 0.9), 4.0, r * 1.1, 0.3)
	Fx.burst(fx_layer, p.position, Color(1.0, 0.7, 0.2), 12, 90.0, 0.5, 1.5, "FX/Particle/Fire.png", 8)
	Snd.play("explode", -5.0 if not big else 0.0)
	shake(2.5 if not big else 5.0)
	if p.weapon == "fireball5" or big:
		zones.append([p.position, r * 0.8, p.dmg * 0.25, 2.0 if not big else 3.0, 0.0])
		var z := Fx.anim(ground_fx, "FX/Elemental/Flam/SpriteSheet.png", p.position, 5, 3.0 if not big else 2.0, minf(r / 14.0, 2.4), 0.0, true, Color(1, 0.5, 0.3, 0.6))
		z.z_index = 1
	if big:
		var pd := p.dmg
		for i in 4:
			var q := p.position + Vector2.from_angle(TAU * i / 4.0 + randf()) * r * 0.9
			get_tree().create_timer(0.12 * (i + 1), false).timeout.connect(func() -> void:
				if over or not is_inside_tree():
					return
				damage_area(q, r * 0.6, pd * 0.5, 30.0, "gouka")
				Fx.anim(fx_layer, "FX/Elemental/Flam/SpriteSheet.png", q, 5, 14.0, r / 16.0, 0.0, true)
				Snd.play("explode", -8.0))
	_kill_proj(p)


func _update_zones(dt: float) -> void:
	for z in zones:
		z[3] -= dt
		z[4] -= dt
		if z[4] <= 0.0:
			z[4] = 0.3
			for e in query(z[0], z[1]):
				damage_enemy(e, z[2], z[0], 0.0, "fire_zone", false)
	zones = zones.filter(func(z: Array) -> bool: return z[3] > 0.0)


# ============================================================ 傷害
func damage_enemy(en: Enemy, amount: float, from: Vector2, knock: float, src: String, show_fx: bool = true) -> void:
	if en.dead:
		return
	var crit := randf() < float(st["crit"])
	var a := amount * (float(st.get("crit_dmg", 2.0)) if crit else 1.0) * randf_range(0.9, 1.1)
	en.hp -= a
	en.last_from = from
	dmg_stats[src] = float(dmg_stats.get(src, 0.0)) + a
	en.hit_flash()
	if knock > 0.0 and not en.is_boss:
		en.knock = (en.position - from).normalized() * knock * (0.4 if en.elite else 1.0)
	if show_fx or crit:
		Fx.damage_number(fx_layer, en.position + Vector2(0, -8), a, crit)
	if en.is_boss:
		hud.call("boss_hit")
	if show_fx:
		Snd.play("hit", -10.0, 0.15)
	if en.hp <= 0.0:
		if src == "dokugiri":
			player.hp = minf(float(st["max_hp"]), player.hp + 0.5)
		kill_enemy(en, true)


func damage_area(pos: Vector2, r: float, dmg: float, knock: float, src: String) -> void:
	for e in query(pos, r):
		damage_enemy(e, dmg, pos, knock, src)
	_hit_breakables(pos, r)


func damage_sector(pos: Vector2, dirv: Vector2, r: float, half_angle: float, dmg: float, knock: float, src: String) -> void:
	for e in query(pos, r):
		var en: Enemy = e
		var d := en.position - pos
		if d.length() < 10.0 or absf(dirv.angle_to(d)) <= half_angle:
			damage_enemy(en, dmg, pos, knock, src)
	_hit_breakables(pos + dirv * r * 0.5, r * 0.6)


func damage_circle_tick(pos: Vector2, r: float, dmg: float, key: String, cd: float, knock: float) -> void:
	for e in query(pos, r):
		var en: Enemy = e
		var k := key + ":" + str(en.get_instance_id())
		if tick_hits.has(k):
			continue
		tick_hits[k] = cd
		damage_enemy(en, dmg, pos, knock, "spirit")
		Fx.glow(fx_layer, en.position + Vector2(0, -6), Color(0.6, 0.8, 1.0, 0.7), 20.0, 0.2)
	_hit_breakables(pos, r)


func aura_tick(pos: Vector2, r: float, dmg: float, slow: float, evo: bool) -> void:
	for e in query(pos, r):
		var en: Enemy = e
		damage_enemy(en, dmg, pos, 0.0, "aura", false)
		if slow > 0.0:
			en.slow_t = 0.6
			en.slow_amt = maxf(en.slow_amt, slow)
		if evo and not en.is_boss:
			en.knock = (pos - en.position).normalized() * 25.0


func lightning(pos: Vector2, dmg: float, r: float) -> void:
	# 從天而降的閃電
	var l := Line2D.new()
	var pts := PackedVector2Array()
	var top := pos + Vector2(randf_range(-20, 20), -220)
	for i in 9:
		var t := i / 8.0
		var p := top.lerp(pos, t)
		if i > 0 and i < 8:
			p.x += randf_range(-7, 7)
		pts.append(p)
	l.points = pts
	l.width = 3.0
	l.default_color = Color(0.85, 0.95, 1.0)
	l.material = Fx.additive()
	l.z_index = 20
	fx_layer.add_child(l)
	var l2 := l.duplicate() as Line2D
	l2.width = 9.0
	l2.default_color = Color(0.4, 0.6, 1.0, 0.5)
	fx_layer.add_child(l2)
	for ln in [l, l2]:
		var tw := (ln as Line2D).create_tween()
		tw.tween_property(ln, "modulate:a", 0.0, 0.25)
		tw.tween_callback((ln as Line2D).queue_free)
	Fx.anim(fx_layer, "FX/Elemental/Thunder/SpriteSheet.png", pos + Vector2(0, -10), 5, 20.0, r / 12.0, 0.0, true)
	Fx.glow(fx_layer, pos, Color(0.6, 0.75, 1.0, 0.9), r * 4.0, 0.3, 1.2)
	damage_area(pos, r, dmg, 20.0, "thunder")
	shake(1.5)


func chain_line(a: Vector2, b: Vector2) -> void:
	var l := Line2D.new()
	var pts := PackedVector2Array()
	for i in 6:
		var p := a.lerp(b, i / 5.0) + Vector2(0, -6)
		if i > 0 and i < 5:
			p += Vector2(randf_range(-5, 5), randf_range(-5, 5))
		pts.append(p)
	l.points = pts
	l.width = 2.0
	l.default_color = Color(0.7, 0.85, 1.0)
	l.material = Fx.additive()
	fx_layer.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.2)
	tw.tween_callback(l.queue_free)


func absolute_zero(dmg: float) -> void:
	post.set_shader_parameter("frost", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: post.set_shader_parameter("frost", v), 1.0, 0.0, 2.5)
	Snd.play("ice", 2.0, 0.0, 0.6)
	Fx.ring(fx_layer, player.position, Color(0.6, 0.9, 1.0), 10, 300, 0.7)
	for e in query(player.position, 330.0):
		var en: Enemy = e
		en.freeze_t = 2.5
		damage_enemy(en, dmg, player.position, 0.0, "zero", false)
		Fx.anim(fx_layer, "FX/Elemental/Ice/SpriteSheet.png", en.position, 10, 18.0, 0.8, 0.0, true)


func kill_enemy(en: Enemy, reward: bool) -> void:
	if en.dead:
		return
	en.dead = true
	if reward:
		kills += 1
		G.meta["kills_total"] = int(G.meta["kills_total"]) + 1
		G.meta["seen_enemies"][en.id] = int(G.meta["seen_enemies"].get(en.id, 0)) + 1
		ult = minf(100.0, ult + (1.5 if not en.elite else 10.0) * float(st.get("ult_gain", 1.0)))
		frame_kills += 1
		_drop(en)
		_add_combo()
		_on_kill_juice(en)
		if wpn.has("aura").get("evo", false) and en.position.distance_to(player.position) < 80.0:
			player.hp = minf(float(st["max_hp"]), player.hp + 0.4)
		var lh := float(st.get("leech", 0.0))
		if lh > 0.0 and leech_budget > 0.0:
			var h := minf(lh, leech_budget)
			leech_budget -= h
			player.hp = minf(float(st["max_hp"]), player.hp + h)
	# 死亡特效
	var pos := en.position
	if en.elite or en.is_boss or Fx.allow("kill_smoke", 18):
		Fx.anim(fx_layer, "FX/Smoke/Smoke/SpriteSheet.png", pos + Vector2(0, -5), 6, 20.0, 0.7 if not en.elite else 1.4)
	if en.elite or en.is_boss or Fx.allow("kill_burst", 8):
		Fx.burst(fx_layer, pos + Vector2(0, -5), Color(1, 0.95, 0.85), 6, 50.0, 0.35, 1.5)
	if reward:
		Snd.play("kill", -9.0, 0.08, 1.0 + minf(0.5, combo * 0.002))
	if en.is_boss:
		_boss_killed(en as Boss)
		var tw0 := en.create_tween()
		tw0.tween_property(en, "scale", en.scale * Vector2(1.4, 0.3), 0.12)
		tw0.tween_callback(en.queue_free)
	else:
		_launch_corpse(en)
	if kills == 1000:
		_achieve("kill_1000")


## 屍體被打飛：朝受擊反方向旋轉飛出並淡出，地上留下妖氣痕跡。
func _launch_corpse(en: Enemy) -> void:
	var pos := en.position
	var dv := pos - en.last_from
	dv = dv.normalized() if dv.length() > 0.5 else Vector2.from_angle(randf() * TAU)
	var dist := randf_range(26.0, 48.0) * (1.6 if rage_t > 0.0 else 1.0)
	en.z_index = 3
	var tw := en.create_tween().set_parallel(true)
	tw.tween_property(en, "position", pos + dv * dist, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(en.sprite, "position:y", -10.0, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(en.sprite, "rotation", (1.0 if dv.x >= 0.0 else -1.0) * randf_range(4.0, 8.0), 0.32)
	tw.tween_property(en, "modulate:a", 0.0, 0.18).set_delay(0.16)
	tw.chain().tween_callback(en.queue_free)
	if en.shadow:
		en.shadow.visible = false
	if randf() < (1.0 if en.elite else 0.5) and Fx.allow("splat", 10):
		_splat(pos + dv * dist * 0.8, 1.6 if en.elite else 1.0)


func _splat(pos: Vector2, sz: float) -> void:
	var s := Sprite2D.new()
	s.texture = Fx.soft_tex()
	s.position = pos
	s.rotation = randf() * TAU
	var k := randf_range(0.5, 0.9) * sz
	s.scale = Vector2(k * 1.3, k * 0.8)
	s.modulate = Color(0.3, 0.06, 0.2, 0.5) if rage_t <= 0.0 else Color(0.55, 0.08, 0.05, 0.55)
	ground_fx.add_child(s)
	splats.append(s)
	while splats.size() > SPLAT_CAP:
		var o: Node = splats.pop_front()
		if is_instance_valid(o):
			o.queue_free()
	var tw := s.create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(s, "modulate:a", 0.0, 1.5)
	tw.tween_callback(func() -> void:
		splats.erase(s)
		s.queue_free())


## 每次擊殺：殺氣、多重斬殺、精英頓幀、鬼神化連爆。
func _on_kill_juice(en: Enemy) -> void:
	if en.elite:
		hitstop = maxf(hitstop, 0.06)
		shake(4.0)
		flash_amt = maxf(flash_amt, 0.25)
		Fx.ring(fx_layer, en.position, Color(1, 0.8, 0.3), 6, 70, 0.4)
	if rage_t > 0.0:
		if not en.is_boss and rage_booms.size() < 24:
			rage_booms.append(en.position)
	elif not en.is_boss:
		rage = minf(RAGE_MAX, rage + (8.0 if en.elite else 1.0))
		if rage >= RAGE_MAX:
			_rage_start()
	kill_times.append(time)


func _rage_start() -> void:
	# 奧義切入畫面還在時先等一下，避免兩個橫幅疊在一起
	if time - last_ult_t < 1.0 or ult_active:
		rage = RAGE_MAX
		if not rage_pending:
			rage_pending = true
			get_tree().create_timer(1.0, false).timeout.connect(func() -> void:
				rage_pending = false
				if not over and rage_t <= 0.0:
					_rage_start())
		return
	rage_t = RAGE_TIME
	rage = RAGE_MAX
	rage_count += 1
	recalc_stats()
	hitstop = maxf(hitstop, 0.08)
	flash_amt = 0.7
	post.set_shader_parameter("flash_color", Color(1.0, 0.35, 0.2))
	shake(9.0)
	Snd.play("big_explode", 0.0, 0.0, 0.8)
	Snd.play("powerup", 0.0)
	Snd.music_pitch(1.08)
	hud.call("banner", "殺氣爆發", "鬼神化！ 傷害 ×1.5・冷卻 -40%・擊殺連爆", Color(1.0, 0.4, 0.25))
	Fx.ring(fx_layer, player.position, Color(1.0, 0.35, 0.2), 8, 200, 0.6)
	Fx.ring(fx_layer, player.position, Color(1.0, 0.8, 0.4), 4, 120, 0.4)
	for e in query(player.position, 90.0):
		damage_enemy(e, 30.0 * float(st["might"]), player.position, 160.0, "rage", false)
	if rage_aura == null or not is_instance_valid(rage_aura):
		rage_aura = Sprite2D.new()
		rage_aura.texture = Fx.glow_tex()
		rage_aura.material = Fx.additive()
		rage_aura.position = Vector2(0, -6)
		rage_aura.z_index = -1
		player.add_child(rage_aura)
	rage_aura.visible = true
	if rage_count == 1:
		_achieve("rage_first")


func _rage_end() -> void:
	rage_t = 0.0
	rage = 0.0
	rage_booms.clear()
	recalc_stats()
	Snd.music_pitch(1.0)
	post.set_shader_parameter("rage", 0.0)
	if rage_aura and is_instance_valid(rage_aura):
		rage_aura.visible = false
	hud.call("toast", "鬼神化結束", Color(1.0, 0.6, 0.5))


func _update_rage(dt: float) -> void:
	# 多重斬殺（1 秒內擊殺數）
	while not kill_times.is_empty() and time - float(kill_times[0]) > 1.0:
		kill_times.pop_front()
	var n := kill_times.size()
	if n < 5:
		multi_tier = 0
	elif multi_tier < MULTI_TIERS.size() and n >= int(MULTI_TIERS[multi_tier]):
		var tier := multi_tier
		while tier + 1 < MULTI_TIERS.size() and n >= int(MULTI_TIERS[tier + 1]):
			tier += 1
		multi_tier = tier + 1
		best_multi = maxi(best_multi, int(MULTI_TIERS[tier]))
		hud.call("multikill", MULTI_NAMES[tier], tier)
		shake(2.0 + tier * 2.0)
		Snd.play("success_big" if tier >= 2 else "success", -2.0)
		if tier >= 2:
			flash_amt = maxf(flash_amt, 0.2 + tier * 0.1)
			post.set_shader_parameter("flash_color", Color(1.0, 0.9, 0.6))
		if tier >= 3:
			hitstop = maxf(hitstop, 0.08)
			_achieve("multi_100")
		if rage_t <= 0.0:
			rage = minf(RAGE_MAX, rage + 6.0 * (tier + 1))
			if rage >= RAGE_MAX:
				_rage_start()
	if xp_chain_t > 0.0:
		xp_chain_t -= dt
		if xp_chain_t <= 0.0:
			xp_chain = 0
	if rage_t <= 0.0:
		return
	rage_t -= dt
	rage = RAGE_MAX * maxf(0.0, rage_t) / RAGE_TIME
	var pulse := 0.5 + 0.5 * sin(time * 10.0)
	post.set_shader_parameter("rage", 0.6 + 0.4 * pulse if rage_t > 2.0 else (0.6 + 0.4 * pulse) * rage_t / 2.0)
	if rage_aura and is_instance_valid(rage_aura):
		var k := 1.3 + 0.25 * pulse
		rage_aura.scale = Vector2(k, k)
		rage_aura.modulate = Color(1.0, 0.3, 0.15, 0.55)
	# 鬼神斬：每 1.2 秒以自己為中心迴旋斬
	oni_slash_t -= dt
	if oni_slash_t <= 0.0:
		oni_slash_t = 1.2
		var r := 110.0 * float(st["area"])
		Fx.anim(fx_layer, "FX/SlashFx/CircularSlash/SpriteSheet.png", player.position + Vector2(0, -6), 4, 18.0, r / 24.0, randf() * TAU, true, Color(1.0, 0.45, 0.3))
		Fx.ring(fx_layer, player.position, Color(1.0, 0.4, 0.25), 10, r, 0.3)
		Snd.play("slash", -3.0, 0.1, 0.8)
		shake(2.5)
		for e in query(player.position, r):
			var en: Enemy = e
			damage_enemy(en, (25.0 + level * 2.0) * float(st["might"]) * (0.5 if en.is_boss else 1.0), player.position, 160.0, "onislash", false)
	# 擊殺連爆（每幀最多 6 次）
	var cnt := 0
	while not rage_booms.is_empty() and cnt < 6:
		cnt += 1
		var bp: Vector2 = rage_booms.pop_front()
		Fx.anim(fx_layer, "FX/Elemental/Flam/SpriteSheet.png", bp + Vector2(0, -6), 5, 16.0, 0.9, 0.0, true, Color(1.0, 0.6, 0.4))
		Fx.glow(fx_layer, bp, Color(1.0, 0.35, 0.15, 0.7), 46.0, 0.25, 1.4)
		for e in query(bp, 28.0 * float(st["area"])):
			damage_enemy(e, 10.0 * float(st["might"]), bp, 70.0, "rage", false)
	if cnt > 0:
		Snd.play("explode", -12.0, 0.15)
	if rage_t <= 0.0:
		_rage_end()


func _add_combo() -> void:
	combo += 1
	combo_t = COMBO_WINDOW
	if combo > best_combo:
		best_combo = combo
	if combo == 100:
		_achieve("combo_100")
	elif combo == 500:
		_achieve("combo_500")
	if combo % 50 == 0:
		var idx := (combo / 50 - 1) % 4
		var txt := ""
		match idx:
			0:
				for i in 12:
					_toss(_make_pickup("gold", 1, player.position), 50.0)
				txt = "金幣散落"
			1:
				for p in pickups:
					var q: Pickup = p
					if q.kind == "xp":
						q.attracted = true
						q.spd = 0.0
				txt = "寶石全吸"
			2:
				ult = minf(100.0, ult + 25.0)
				txt = "奧義 +25"
			3:
				player.hp = minf(float(st["max_hp"]), player.hp + 25.0)
				txt = "生命 +25"
		if combo % 250 == 0:
			_make_pickup("chest", 1, player.position + Vector2(0, 20))
			txt += "、寶箱"
		if combo % 100 == 0:
			call_deferred("_combo_burst")
			txt += "、連斬爆發"
		hud.call("toast", "%d 連斬！獎勵：%s" % [combo, txt], Color(1.0, 0.8, 0.35))
		Snd.play("bonus", -4.0)
		Fx.ring(fx_layer, player.position, Color(1, 0.8, 0.35), 6, 60, 0.4)


## 每 100 連斬：以自己為中心的衝擊波，震飛並重創周圍妖怪。
func _combo_burst() -> void:
	var r := 160.0
	Fx.ring(fx_layer, player.position, Color(1.0, 0.85, 0.4), 8, r, 0.45)
	Fx.glow(fx_layer, player.position, Color(1.0, 0.8, 0.4, 0.8), 120.0, 0.4, 2.0)
	Snd.play("big_explode", -4.0, 0.05, 1.2)
	shake(5.0)
	for e in query(player.position, r):
		var en: Enemy = e
		damage_enemy(en, (40.0 + level * 3.0) * float(st["might"]) * (0.4 if en.is_boss else 1.0), player.position, 200.0, "comboburst", false)


func _update_combo(dt: float) -> void:
	if combo <= 0:
		return
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
		hud.call("combo", 0, 0.0)
	else:
		hud.call("combo", combo, combo_t / COMBO_WINDOW)


func _drop(en: Enemy) -> void:
	var pos := en.position
	if en.id == "goldracoon":
		_achieve("gold_racoon")
		for i in 40:
			var pk := _make_pickup("gold", 1, pos)
			_toss(pk, 60.0)
		hud.call("toast", "金幣雨！", Color(1, 0.85, 0.3))
		Snd.play("gold_big")
		return
	if not en.horde or randf() < 0.5:
		_make_pickup("xp", en.xp, pos)
	if en.elite or randf() < 0.011 * float(st["luck"]):
		var soul := _make_pickup("soul", 1, pos + Vector2(-6, 2))
		soul.extra = en.id
	if en.elite:
		_make_pickup("chest", 1, pos + Vector2(8, 0))
		for i in 10:
			_toss(_make_pickup("gold", 1, pos), 50.0)
		return
	var lk: float = float(st["luck"])
	if randf() < 0.07 * lk:
		_make_pickup("gold", 1, pos + Vector2(4, 2))
	elif randf() < 0.004 * lk:
		_make_pickup("food", 1, pos)


func _toss(pk: Pickup, spd: float) -> void:
	var to := pk.position + Vector2.from_angle(randf() * TAU) * randf_range(10.0, spd)
	pk.position = pk.position
	var tw := pk.create_tween()
	tw.tween_property(pk, "position", to, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _boss_killed(b: Boss) -> void:
	if hud.get("boss_ref") == b:
		hud.call("hide_boss_bar")
	hitstop = 0.15
	flash_amt = 1.0
	shake(10.0)
	Snd.play("big_explode", 2.0)
	time_scale_target = 0.35
	Engine.time_scale = 0.3
	get_tree().create_timer(1.0, true, false, true).timeout.connect(func() -> void: time_scale_target = 1.0)
	for i in 6:
		var q := b.position + Vector2(randf_range(-30, 30), randf_range(-30, 10))
		Fx.anim(fx_layer, "FX/Elemental/Flam/SpriteSheet.png", q, 5, 10.0, 2.0, 0.0, true)
	Fx.ring(fx_layer, b.position, Color(1, 0.9, 0.6), 10, 280, 1.0)
	for i in (20 if b.is_mid else 50):
		_toss(_make_pickup("gold", 1, b.position), 90.0)
	_make_pickup("xp", 100 if b.is_mid else 300, b.position + Vector2(-10, 0))
	if no_hit_boss:
		_achieve("no_hit_boss")
	var el: Array = DB.STAGES[stage]["elite"]
	var bsoul := _make_pickup("soul", 2, b.position + Vector2(12, 0))
	bsoul.extra = el[randi() % el.size()]
	if b.is_mid:
		midboss_done = true
		_make_pickup("chest", 2, b.position)
		hud.call("banner", "擊破！", DB.BOSSES[b.boss_id]["name"] + " 被擊敗了", Color(1, 0.85, 0.4))
		Snd.music(DB.STAGES[stage]["music"])
	elif endless:
		bosses_killed += 1
		next_boss_t = time + ENDLESS_BOSS_GAP
		_make_pickup("chest", 3, b.position)
		Snd.music(DB.STAGES[stage]["music"])
		if bosses_killed == 1 and stage <= 4:
			var key := "clear_%d" % stage
			if not key in G.meta["cleared"]:
				G.meta["cleared"].append(key)
			_achieve(key)
			hud.call("banner", "無盡之夜", DB.BOSSES[b.boss_id]["name"] + " 被擊敗了！妖怪仍在湧來……", Color(0.7, 0.85, 1.0))
		else:
			hud.call("banner", "擊破！", "第 %d 隻首領：%s" % [bosses_killed, DB.BOSSES[b.boss_id]["name"]], Color(1, 0.85, 0.4))
		if alive_bosses().filter(func(x: Enemy) -> bool: return x != b).size() > 0:
			Snd.music(DB.STAGES[stage]["boss_music"])
		for e in enemies:
			if e != b and not (e as Enemy).is_boss and randf() < 0.6:
				kill_enemy(e, true)
	else:
		boss_dead = true
		bosses_killed += 1
		_make_pickup("chest", 3, b.position)
		hud.call("banner", "勝利！", DB.BOSSES[b.boss_id]["name"] + " 被擊敗了", Color(1, 0.85, 0.4))
		for e in enemies:
			if e != b:
				kill_enemy(e, true)


func boss_enrage(b: Boss) -> void:
	hud.call("toast", DB.BOSSES[b.boss_id]["name"] + " 憤怒了！", Color(1.0, 0.35, 0.3))
	Fx.ring(fx_layer, b.position, Color(1, 0.2, 0.2), 10, 90, 0.5)
	Snd.play("voice", 0.0, 0.0, 0.6)
	shake(5.0)


func boss_slam(pos: Vector2, r: float, dmg: float) -> void:
	shake(8.0)
	Snd.play("explode", 0.0, 0.05, 0.6)
	Fx.ring(fx_layer, pos, Color(1.0, 0.8, 0.5), 6, r * 1.5, 0.4)
	Fx.anim(fx_layer, "FX/Elemental/Rock/SpriteSheet.png", pos, 14, 24.0, 2.0)
	Fx.burst(fx_layer, pos, Color(0.7, 0.6, 0.5), 16, 120.0, 0.6, 1.0, "FX/Particle/Rock.png", 5, 200.0)
	if player.position.distance_to(pos) < r:
		hurt_player(dmg * 1.3, pos)
	for i in 8:
		enemy_shoot(pos, Vector2.from_angle(TAU * i / 8.0), dmg * 0.5, 2)


func boss_summon(pos: Vector2, n: int) -> void:
	var sdef: Dictionary = DB.STAGES[stage]
	for i in n:
		var p := pos + Vector2.from_angle(TAU * i / n) * 40.0
		Fx.anim(fx_layer, "FX/Magic/Circle/SpriteSheetOrange.png", p, 4, 10.0, 1.0, 0.0, true)
		spawn_enemy(_pick_enemy(sdef), clamp_world(p), false)


func boss_slash(pos: Vector2, dirv: Vector2, dmg: float) -> void:
	Snd.play("slash", 4.0, 0.05, 0.6)
	shake(6.0)
	for k in 3:
		var p := pos + dirv * (25.0 + k * 28.0)
		Fx.anim(fx_layer, "FX/SlashFx/SlashDoubleCurved/SpriteSheet.png", p, 4, 16.0, 3.0, dirv.angle(), true, Color(1, 0.4, 0.4))
	var d := player.position - pos
	if d.length() < 100.0 and absf(dirv.angle_to(d)) < 0.8:
		hurt_player(dmg * 1.4, pos)


func teleport_fx(pos: Vector2) -> void:
	Fx.anim(fx_layer, "FX/Smoke/Smoke/SpriteSheet.png", pos, 6, 14.0, 2.5)
	Fx.ring(fx_layer, pos, Color(0.8, 0.5, 1.0), 4, 50, 0.4)
	Snd.play("magic", -2.0, 0.1, 0.8)


func telegraph_circle(pos: Vector2, r: float, t: float) -> Node2D:
	var s := Sprite2D.new()
	s.texture = Fx.ring_tex()
	s.modulate = Color(1, 0.2, 0.2, 0.0)
	s.position = pos
	s.scale = Vector2.ONE * r * 2.0 / 128.0
	ground_fx.add_child(s)
	var f := Sprite2D.new()
	f.texture = Fx.soft_tex()
	f.modulate = Color(1, 0.2, 0.2, 0.25)
	f.scale = Vector2.ONE * r * 2.0 / 32.0 * 0.01
	s.add_child(f)
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "modulate:a", 0.9, 0.15)
	tw.tween_property(f, "scale", Vector2.ONE * 128.0 / 32.0, t)
	tw.chain().tween_callback(s.queue_free)
	return s


func telegraph_line(pos: Vector2, dirv: Vector2, length: float, t: float) -> Node2D:
	var l := Line2D.new()
	l.points = PackedVector2Array([pos, pos + dirv * length])
	l.width = 18.0
	l.default_color = Color(1, 0.2, 0.2, 0.25)
	ground_fx.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "default_color:a", 0.55, t)
	tw.tween_callback(l.queue_free)
	return l


func telegraph_cone(pos: Vector2, dirv: Vector2, r: float, t: float) -> Node2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array([pos])
	for i in 9:
		pts.append(pos + dirv.rotated(lerpf(-0.8, 0.8, i / 8.0)) * r)
	poly.polygon = pts
	poly.color = Color(1, 0.2, 0.2, 0.15)
	ground_fx.add_child(poly)
	var tw := poly.create_tween()
	tw.tween_property(poly, "color:a", 0.45, t)
	tw.tween_callback(poly.queue_free)
	return poly


# ============================================================ 掉落物
func _make_pickup(kind: String, v: int, pos: Vector2) -> Pickup:
	var pk := Pickup.new()
	pk.setup(kind, v)
	pk.position = pos
	actors.add_child(pk)
	pickups.append(pk)
	if pickups.size() > 420 and kind == "xp":
		_merge_gems()
	return pk


func _merge_gems() -> void:
	# 太多寶石時把遠處的合併成一顆
	var far: Array = []
	var total := 0
	for p in pickups:
		var pk: Pickup = p
		if pk.kind == "xp" and not pk.attracted and pk.position.distance_to(player.position) > 250.0:
			far.append(pk)
			total += pk.value
	if far.size() < 30:
		return
	var anchor: Pickup = far[0]
	for i in range(1, far.size()):
		(far[i] as Pickup).queue_free()
		pickups.erase(far[i])
	pickups.erase(anchor)
	var pos := anchor.position
	anchor.queue_free()
	var big := Pickup.new()
	big.setup("xp", total)
	big.position = pos
	actors.add_child(big)
	pickups.append(big)


func _update_pickups(dt: float) -> void:
	var pp := player.position + Vector2(0, -4)
	var mr: float = float(st["magnet"])
	var to_remove: Array = []
	for p in pickups:
		var pk: Pickup = p
		pk.animate(dt)
		var d := pp - pk.position
		var dist := d.length()
		if get_tree().paused and pk.kind == "chest":
			continue
		if pk.kind == "chest" or pk.kind == "scroll":
			if pk.kind == "chest" and boss_dead and dist > 14.0:
				pk.position += d / maxf(dist, 0.01) * minf(dist, 140.0 * dt)
			if pk.kind == "chest" and get_tree().paused:
				continue
			if dist < 14.0:
				to_remove.append(pk)
				_collect(pk)
			continue
		if not pk.attracted and dist < mr:
			pk.attracted = true
			pk.spd = -60.0
		if pk.attracted:
			pk.spd += dt * 600.0
			pk.position += d / maxf(dist, 0.01) * pk.spd * dt
			if dist < 8.0:
				to_remove.append(pk)
				_collect(pk)
	for r in to_remove:
		pickups.erase(r)
		(r as Node).queue_free()


func _collect(pk: Pickup) -> void:
	match pk.kind:
		"xp":
			add_xp(pk.value)
			xp_chain = mini(xp_chain + 1, 40)
			xp_chain_t = 0.35
			Snd.play("xp", -14.0, 0.0, 1.0 + xp_chain * 0.025 + minf(0.3, float(pk.value) * 0.01))
		"gold":
			var g := int(ceil(pk.value * float(st["gold"])))
			gold += g
			Snd.play("gold", -8.0)
		"food":
			player.hp = minf(float(st["max_hp"]), player.hp + 30.0)
			Fx.float_text(fx_layer, player.position, "+30", Color(0.5, 1.0, 0.5))
			Snd.play("powerup", -4.0)
		"magnet":
			for p in pickups:
				var q: Pickup = p
				if q.kind == "xp" or q.kind == "gold":
					q.attracted = true
					q.spd = 0.0
			Snd.play("bonus")
			hud.call("toast", "招魂！所有寶石飛向你", Color(0.6, 0.9, 1.0))
		"soul":
			recruit(pk.extra, pk.value)
		"tear":
			post.set_shader_parameter("frost", 1.0)
			var ftw := create_tween()
			ftw.tween_method(func(v: float) -> void: post.set_shader_parameter("frost", v), 1.0, 0.0, 3.0)
			Snd.play("ice", 0.0, 0.0, 0.8)
			for e in query(player.position, 420.0):
				var en2: Enemy = e
				en2.freeze_t = 1.5 if en2.is_boss else 5.0
			Fx.ring(fx_layer, player.position, Color(0.6, 0.9, 1.0), 10, 330, 0.6)
			hud.call("toast", "雪女之淚：妖怪全被冰封了！", Color(0.6, 0.9, 1.0))
		"bomb":
			flash_amt = 0.8
			shake(7.0)
			Snd.play("big_explode")
			for e in query(player.position, 330.0):
				var en: Enemy = e
				damage_enemy(en, 200.0 if en.is_boss else 9999.0, player.position, 120.0, "bomb", false)
			Fx.ring(fx_layer, player.position, Color(1, 0.6, 0.3), 10, 330, 0.6)
		"chest":
			_open_chest(pk.value)
		"scroll":
			scrolls_got.append(pk.extra)
			if not pk.extra in G.meta["scrolls"]:
				G.meta["scrolls"].append(pk.extra)
			Snd.play("secret")
			var n: int = G.meta["scrolls"].size()
			hud.call("banner", "發現秘卷", "秘卷 %d / 9 —— 傳說中無名之忍的記憶" % n, Color(1.0, 0.95, 0.6))
			Fx.ring(fx_layer, pk.position, Color(1, 0.95, 0.6), 4, 80, 0.6)
			if n >= 9:
				_achieve("scroll_all")
				for c in G.check_unlocks():
					hud.call("toast", "解鎖新角色：" + DB.CHARACTERS[c]["name"], Color(1, 0.8, 1.0))
			G.save_game()


func add_xp(v: float) -> void:
	xp += v * float(st["xp"])
	while xp >= xp_need:
		xp -= xp_need
		level += 1
		xp_need = _xp_req(level)
		pending_levels += 1
	if level >= 30:
		_achieve("level_30")


func _hit_breakables(pos: Vector2, r: float) -> void:
	for b in near_breakables:
		if not is_instance_valid(b):
			continue
		var bn: Node2D = b
		if bn.has_meta("broken"):
			continue
		if bn.position.distance_to(pos) < r + 8.0:
			bn.set_meta("broken", true)
			Snd.play("hit_heavy", -6.0)
			Fx.burst(fx_layer, bn.position + Vector2(0, -6), Color(1, 1, 1), 10, 70.0, 0.5, 1.0, "FX/Particle/Vase.png", 6, 150.0)
			var roll := randf()
			if roll < 0.12:
				_make_pickup("food", 1, bn.position)
			elif roll < 0.2:
				_make_pickup("magnet", 1, bn.position)
			elif roll < 0.26:
				_make_pickup("bomb", 1, bn.position)
			elif roll < 0.31:
				_make_pickup("tear", 1, bn.position)
			else:
				for i in randi_range(2, 5):
					_toss(_make_pickup("gold", 1, bn.position), 22.0)
			breakables.erase(bn)
			bn.queue_free()


# ============================================================ 其他
func _update_misc(dt: float) -> void:
	near_t -= dt
	if near_t <= 0.0:
		near_t = 0.4
		near_breakables = breakables.filter(func(b: Node2D) -> bool: return b.position.distance_squared_to(player.position) < 400.0 * 400.0)
	# 雲影漂移
	for c in root2d.get_children():
		if c is Sprite2D and c.has_meta("cloud"):
			c.position += Vector2(9.0, 3.0) * dt
			if c.position.x > WorldGen.SIZE + 200:
				c.position.x = -200
			if c.position.y > WorldGen.SIZE + 200:
				c.position.y = -200
	# 祠堂
	for s in shrines:
		var sn: Node2D = s
		if sn.has_meta("used"):
			continue
		var d := sn.position.distance_to(player.position)
		var ch: float = sn.get_meta("charge")
		if d < 26.0:
			ch += dt
			if int(ch * 10.0) % 3 == 0:
				Fx.glow(fx_layer, sn.position + Vector2(randf_range(-14, 14), -4), Color(1, 0.85, 0.4, 0.6), 10, 0.6, 0.3)
			if ch >= 2.5:
				_shrine_bless(sn)
		else:
			ch = maxf(0.0, ch - dt)
		sn.set_meta("charge", ch)
		(sn.get_child(0) as Sprite2D).modulate.a = 0.5 + ch / 2.5 * 0.5
		hud.call("shrine_progress", sn, ch / 2.5, d < 26.0)
	# 寵物
	if pet:
		var target := player.position + Vector2(-16 if player.facing.x >= 0 else 16, 6)
		pet.position = pet.position.lerp(target, minf(1.0, dt * 4.0))
		var ps := pet.get_child(0) as Sprite2D
		ps.frame = int(time * 6.0) % 2 if pet.position.distance_to(target) > 3.0 else 0
		ps.flip_h = target.x < pet.position.x
		for p in pickups:
			var pk: Pickup = p
			if pk.kind == "gold" and not pk.attracted and pk.position.distance_to(player.position) < 110.0:
				pk.attracted = true
				pk.spd = 30.0


func _shrine_bless(sn: Node2D) -> void:
	var idx: int = sn.get_meta("idx")
	shrines_used.append(idx)
	_dim_shrine(sn)
	var opts := ["hp", "might", "speed", "gold", "level"]
	var pick: String = opts[randi() % opts.size()]
	var text := ""
	match pick:
		"hp":
			blessings["hp"] = int(blessings.get("hp", 0)) + 1
			text = "生命上限 +20、持續回復"
		"might":
			blessings["might"] = int(blessings.get("might", 0)) + 1
			text = "本局傷害 +15%"
		"speed":
			blessings["speed"] = int(blessings.get("speed", 0)) + 1
			text = "本局移動速度 +10%"
		"gold":
			for i in 30:
				_toss(_make_pickup("gold", 1, sn.position), 60.0)
			text = "金幣湧出！"
		"level":
			pending_levels += 1
			text = "立即獲得一次升級"
	recalc_stats()
	player.hp = float(st["max_hp"])
	Snd.play("success_big")
	flash_amt = 0.5
	Fx.ring(fx_layer, sn.position, Color(1, 0.9, 0.5), 10, 160, 0.8)
	hud.call("banner", "祠堂的祝福", text + "（生命全回復）", Color(1, 0.9, 0.5))


func _achieve(id: String) -> void:
	if G.add_achievement(id):
		hud.call("achievement", DB.ACHIEVEMENTS[id]["name"])
		Snd.play("success")


# ============================================================ 百鬼夜行
func ally_cap() -> int:
	return 8 + mini(G.shop_level("parade"), int(DB.SHOP_SOFT_CAP["parade"])) * 2


func recruit(id: String, tier: int) -> void:
	if not DB.ENEMIES.has(id):
		return
	if allies.size() >= ally_cap() and tier == 1:
		add_xp(8.0)
		gold += 5
		hud.call("toast", "隊伍已滿：妖魂化為經驗與金幣", Color(0.6, 0.8, 1.0))
		Snd.play("xp", -6.0)
		return
	if allies.size() >= ally_cap():
		# 大妖之魂：替換掉一隻一般夥伴
		for a in allies:
			if (a as Ally).tier == 1:
				_remove_ally(a)
				break
	_add_ally(id, tier, true)
	_check_fusion(id)
	if allies.size() >= ally_cap():
		_achieve("parade_full")


func _add_ally(id: String, tier: int, fx: bool) -> Ally:
	var a := Ally.new()
	a.setup(id, tier)
	a.position = player.position + Vector2(randf_range(-10, 10), 10)
	actors.add_child(a)
	allies.append(a)
	if fx:
		Snd.play("magic", -2.0, 0.1, 1.2)
		Fx.anim(fx_layer, "FX/Magic/Circle/SpriteSheetWhite.png", a.position, 4, 12.0, 1.2, 0.0, true, Color(0.6, 0.85, 1.0))
		Fx.ring(fx_layer, a.position, Color(0.6, 0.85, 1.0), 4, 40, 0.4)
		var nm: String = DB.ENEMIES[id]["name"]
		hud.call("toast", ("收服了%s！" if tier == 1 else "大妖之魂！收服了大%s！") % nm + "（百鬼 %d/%d）" % [allies.size(), ally_cap()], Color(0.6, 0.85, 1.0))
	return a


func _remove_ally(a: Ally) -> void:
	allies.erase(a)
	a.queue_free()


func _check_fusion(id: String) -> void:
	var same: Array = allies.filter(func(a: Ally) -> bool: return a.id == id and a.tier == 1)
	if same.size() < 3:
		return
	var center := Vector2.ZERO
	for i in 3:
		center += (same[i] as Ally).position
		_remove_ally(same[i])
	center /= 3.0
	var big := _add_ally(id, 2, false)
	big.position = center
	flash_amt = 0.5
	shake(5.0)
	Snd.play("powerup", 0.0, 0.0, 0.8)
	Fx.ring(fx_layer, center, Color(1.0, 0.85, 0.35), 10, 120, 0.6)
	Fx.anim(fx_layer, "FX/Magic/Circle/SpriteSheetSpark2.png", center + Vector2(0, -8), 5, 12.0, 3.0, 0.0, true, Color(1.0, 0.85, 0.4))
	Fx.burst(fx_layer, center, Color(1.0, 0.85, 0.4), 20, 120.0, 0.6)
	hud.call("banner", "大妖合體！", "三隻%s合而為一：大%s" % [DB.ENEMIES[id]["name"], DB.ENEMIES[id]["name"]], Color(1.0, 0.85, 0.4))
	_achieve("fusion")


func _update_allies(dt: float) -> void:
	if parade_cd > 0.0:
		parade_cd -= dt
	if allies.is_empty():
		return
	var gap := 0
	var idle := player.move_dir == Vector2.ZERO
	var pts := PackedVector2Array([player.position + Vector2(0, -6)])
	for i in allies.size():
		var a: Ally = allies[i]
		gap += 4 if a.tier == 1 else 6
		var target: Vector2
		if idle:
			# 停下時圍成一圈護衛
			var ring_r := 30.0 + (i / 6) * 18.0
			target = player.position + Vector2.from_angle(time * 0.6 + TAU * i / mini(allies.size(), 6)) * ring_r
		else:
			target = trail[mini(gap, trail.size() - 1)] if not trail.is_empty() else player.position
		a.tick(dt, self, target)
		pts.append(a.position + Vector2(0, -6))
	# 串起整支隊伍的靈火之線
	if parade_line == null:
		parade_line = Line2D.new()
		parade_line.width = 2.0
		parade_line.default_color = Color(0.45, 0.75, 1.0, 0.35)
		parade_line.material = Fx.additive()
		parade_line.joint_mode = Line2D.LINE_JOINT_ROUND
		parade_line.z_index = -4
		fx_layer.add_child(parade_line)
	parade_line.visible = not idle
	parade_line.points = pts


func try_parade() -> void:
	if allies.is_empty() or parade_cd > 0.0 or over or get_tree().paused:
		return
	parade_cd = PARADE_CD * float(st["cooldown"])
	var dirv := aim_dir()
	for i in allies.size():
		(allies[i] as Ally).start_charge(dirv.rotated(randf_range(-0.12, 0.12)), i * 0.03)
	Snd.play("strange", 2.0)
	Snd.play("dash", 0.0, 0.0, 0.7)
	shake(4.0)
	hud.call("toast", "百鬼突擊！", Color(0.6, 0.85, 1.0))
	Fx.ring(fx_layer, player.position, Color(0.6, 0.85, 1.0), 6, 90, 0.4)


# ============================================================ 奧義
func try_ult() -> void:
	if ult < 100.0 or over or get_tree().paused or ult_active:
		return
	ult = 0.0
	ult_active = true
	var cd: Dictionary = DB.CHARACTERS[char_id]
	hud.call("cutin", cd["ult"], Fx.tex(cd["face"]))
	Snd.play("voice", 2.0, 0.0, 1.1)
	time_scale_target = 0.2
	Engine.time_scale = 0.2
	player.invuln = 3.0
	get_tree().create_timer(0.55, false, false, true).timeout.connect(_ult_strike)


func _ult_strike() -> void:
	ult_active = false
	last_ult_t = time
	if over or not is_inside_tree():
		return
	time_scale_target = 1.0
	flash_amt = 1.0
	shake(12.0)
	Snd.play("big_explode", 3.0)
	Snd.play("slash", 4.0, 0.0, 0.7)
	var dmg := 60.0 + level * 18.0
	var col := {"aoi": Color(0.5, 0.85, 1.0), "akamaru": Color(1.0, 0.4, 0.3), "kitsune": Color(1.0, 0.95, 1.0), "master": Color(0.7, 0.8, 1.0), "kage": Color(0.75, 0.4, 1.0),
		"iwabo": Color(1.0, 0.75, 0.4), "hayate": Color(1.0, 0.9, 0.5), "yukimaru": Color(0.6, 0.95, 1.0),
		"bakumaru": Color(1.0, 0.55, 0.2), "karasu": Color(0.6, 1.0, 0.8), "tsukihime": Color(1.0, 0.95, 0.7), "yasha": Color(1.0, 0.25, 0.35),
		"tetsu": Color(0.6, 0.75, 1.0), "seimei": Color(0.85, 0.7, 1.0)}
	var c: Color = col.get(char_id, Color.WHITE)
	for i in 10:
		var a := randf() * TAU
		var center := player.position + Vector2(randf_range(-260, 260), randf_range(-150, 150))
		var l := Line2D.new()
		l.points = PackedVector2Array([center - Vector2.from_angle(a) * 260.0, center + Vector2.from_angle(a) * 260.0])
		l.width = 5.0
		l.default_color = c
		l.material = Fx.additive()
		l.z_index = 30
		fx_layer.add_child(l)
		var tw := l.create_tween()
		tw.tween_property(l, "width", 0.0, 0.35).set_delay(i * 0.03)
		tw.tween_callback(l.queue_free)
	# v1.6 全螢幕清場：畫面內小怪一擊必殺、精英扣 60%、首領扣 15%
	var n_fx := 0
	for e in query(player.position, 520.0):
		var en: Enemy = e
		var d := dmg
		if en.is_boss:
			d = en.max_hp * 0.15
		elif en.elite:
			d = maxf(dmg, en.max_hp * 0.6)
		else:
			d = maxf(dmg, en.hp * 1.2 + 1.0)
		damage_enemy(en, d, player.position, 220.0, "ult", n_fx < 40)
		if n_fx < 60:
			Fx.anim(fx_layer, "FX/SlashFx/Cut/SpriteSheet.png", en.position + Vector2(0, -6), 5, 20.0, 1.2, randf() * TAU, true, c)
		n_fx += 1
	for k in 3:
		Fx.ring(fx_layer, player.position, c, 10.0 + k * 20.0, 420.0 + k * 60.0, 0.6 + k * 0.15)
	post.set_shader_parameter("flash_color", c.lightened(0.4))
	rage = minf(RAGE_MAX, rage + RAGE_MAX * 0.5) if rage_t <= 0.0 else rage
	if rage >= RAGE_MAX and rage_t <= 0.0:
		_rage_start()
	# 角色專屬追加效果
	match char_id:
		"yukimaru":
			absolute_zero(dmg * 0.5)
		"iwabo":
			for i in 12:
				var q := player.position + Vector2.from_angle(TAU * i / 12.0) * randf_range(40.0, 170.0)
				Fx.anim(fx_layer, "FX/Elemental/Rock/SpriteSheet.png", q, 14, 26.0, 2.2)
				damage_area(q, 34.0, dmg * 0.6, 80.0, "ult")
		"hayate":
			for e in random_enemies(16, 320.0):
				var en3: Enemy = e
				wpn.sky_arrow(en3.position, dmg * 0.5)
		"bakumaru":
			# 大花火：身邊連續炸開 16 朵火焰花
			for i in 16:
				var q := player.position + Vector2.from_angle(TAU * i / 16.0 + randf() * 0.3) * randf_range(50.0, 230.0)
				get_tree().create_timer(0.05 * i, false).timeout.connect(func() -> void:
					if over:
						return
					Fx.anim(fx_layer, "FX/Elemental/Flam/SpriteSheet.png", q, 5, 14.0, 3.0, 0.0, true)
					Fx.ring(fx_layer, q, Color(1.0, 0.6, 0.3), 4, 48, 0.3)
					damage_area(q, 46.0, dmg * 0.7, 110.0, "ult")
					Snd.play("explode", -6.0, 0.2)
					shake(3.0))
		"karasu":
			# 颶風落：把周圍妖怪捲到身邊並吹到半空（暈眩）
			for e in query(player.position, 360.0):
				var en4: Enemy = e
				if not en4.is_boss:
					en4.knock = (player.position - en4.position) * 2.2
					en4.freeze_t = maxf(en4.freeze_t, 1.4)
			Fx.anim(fx_layer, "FX/SlashFx/CircularSlash/SpriteSheet.png", player.position + Vector2(0, -6), 4, 10.0, 9.0, 0.0, true, Color(0.6, 1.0, 0.8))
			get_tree().create_timer(0.5, false).timeout.connect(func() -> void:
				if not over:
					damage_area(player.position, 120.0, dmg * 1.2, 200.0, "ult")
					Fx.ring(fx_layer, player.position, Color(0.6, 1.0, 0.8), 10, 140, 0.4))
		"tsukihime":
			# 十二光輪：十二道光束朝四面八方射出
			for i in 12:
				wpn.beam_line(player.position + Vector2(0, -6), Vector2.from_angle(TAU * i / 12.0), 300.0, 18.0, dmg * 0.8, "ult")
			player.hp = minf(float(st["max_hp"]), player.hp + float(st["max_hp"]) * 0.15)
		"yasha":
			# 血月夜宴：吸取周圍妖怪的生命
			var n_hit := query(player.position, 360.0).size()
			player.hp = minf(float(st["max_hp"]), player.hp + float(st["max_hp"]) * 0.3 + n_hit * 0.5)
			Fx.ring(fx_layer, player.position, Color(1.0, 0.2, 0.3), 10, 360, 0.7)
			Fx.float_text(fx_layer, player.position, "吸血！", Color(1.0, 0.4, 0.45), 22)
		"tetsu":
			# 鎖獄：把所有小怪拉到身邊，再一記重擊
			for e in query(player.position, 420.0):
				var en5: Enemy = e
				if not en5.is_boss:
					en5.knock = (player.position - en5.position) * 2.6
			get_tree().create_timer(0.45, false).timeout.connect(func() -> void:
				if not over:
					damage_area(player.position, 110.0, dmg * 1.5, 160.0, "ult")
					Fx.anim(fx_layer, "FX/Elemental/Rock/SpriteSheet.png", player.position, 14, 26.0, 4.0)
					shake(10.0)
					Snd.play("big_explode", 0.0, 0.05, 0.8))
		"seimei":
			# 式神召來：召喚 3 隻妖怪夥伴
			var pool: Array = DB.STAGES[stage]["enemies"]
			for i in 3:
				var pick: Array = pool[randi() % mini(pool.size(), 3 + int(time / 120.0))]
				recruit(String(pick[0]), 1)


# ============================================================ 升級與寶箱
func add_weapon(id: String) -> void:
	weapons.append({"id": id, "lvl": 1, "evo": false, "t": 0.3})


func upgrade_options(n: int) -> Array:
	var cands: Array = []
	for w in weapons:
		# 等級無上限：5 級以後（含進化後）是「超越強化」
		var wl := int(w["lvl"])
		cands.append({"type": "weapon", "id": w["id"], "lvl": wl + 1, "w": 10 if wl < 5 else 5, "evo": bool(w["evo"])})
	if weapons.size() < 6:
		for id in DB.WEAPONS:
			if wpn.has(id).is_empty():
				cands.append({"type": "weapon", "id": id, "lvl": 1, "w": 7})
	for id in DB.PASSIVES:
		var lv := int(passives.get(id, 0))
		if lv == 0 and passives.size() >= 6:
			continue
		var pw := 6 if lv == 0 else (8 if lv < int(DB.PASSIVES[id]["max"]) else 4)
		cands.append({"type": "passive", "id": id, "lvl": lv + 1, "w": pw})
	var out: Array = []
	while out.size() < n and not cands.is_empty():
		var total := 0
		for c in cands:
			total += int(c["w"])
		var r := randi() % total
		for c in cands:
			r -= int(c["w"])
			if r < 0:
				out.append(c)
				cands.erase(c)
				break
	if out.is_empty():
		out.append({"type": "heal", "id": "heal", "lvl": 0})
		out.append({"type": "gold", "id": "gold", "lvl": 0})
	return out


func apply_upgrade(o: Dictionary) -> void:
	match String(o["type"]):
		"weapon":
			var w := wpn.has(o["id"])
			if w.is_empty():
				add_weapon(o["id"])
			else:
				w["lvl"] = int(w["lvl"]) + 1
				if int(w["lvl"]) >= 10:
					_achieve("weapon_10")
		"passive":
			passives[o["id"]] = int(passives.get(o["id"], 0)) + 1
		"evo":
			var w2 := wpn.has(o["id"])
			w2["evo"] = true
			_achieve("evolve")
			if hud:
				hud.call("toast", "進化共鳴！全傷害 +10%%（目前 +%d%%）" % ((_evo_count()) * 10), Color(1.0, 0.85, 0.4))
		"heal":
			player.hp = minf(float(st["max_hp"]), player.hp + 40.0)
		"gold":
			gold += 40
	recalc_stats()


func _evo_count() -> int:
	var n := 0
	for w in weapons:
		if bool(w.get("evo", false)):
			n += 1
	return n


func evolution_ready() -> Array:
	var out: Array = []
	for w in weapons:
		if int(w["lvl"]) >= 5 and not bool(w["evo"]):
			var need: String = DB.WEAPONS[w["id"]]["evo_need"]
			if int(passives.get(need, 0)) >= 1:
				out.append({"type": "evo", "id": w["id"], "lvl": 6})
	return out


func _open_levelup() -> void:
	hud.call("hide_tutorial")
	pending_levels -= 1
	Snd.play("levelup")
	Fx.ring(fx_layer, player.position, Color(1, 0.95, 0.6), 6, 70, 0.5)
	Fx.anim(fx_layer, "FX/Magic/Circle/SpriteSheetSpark2.png", player.position + Vector2(0, -6), 5, 12.0, 2.0, 0.0, true)
	var n := 3 + (1 if float(st["luck"]) >= 1.3 else 0)
	var opts := upgrade_options(n)
	if auto_test:
		apply_upgrade(opts[0])
		return
	# 自動升級（設定）：不暫停，直接選最推薦的一項
	if G.settings.get("auto_level", false):
		var best := best_option(opts)
		apply_upgrade(best)
		var info := UiKit.upgrade_info(best, self)
		hud.call("toast", "自動升級：%s" % String(info.get("name", "")), Color(0.7, 0.95, 1.0))
		return
	_ui_pause()
	var ui = preload("res://scripts/ui/levelup_ui.gd").new()
	overlay_layer.add_child(ui)
	ui.call("open", self, opts)


## 自動升級用：依「進化路線 > 武器升到 5 級 > 保命與輸出道具 > 超越強化」挑選。
func best_option(opts: Array) -> Dictionary:
	var best: Dictionary = opts[0]
	var best_s := -1.0
	var needs := {}
	for w in weapons:
		if not bool(w["evo"]):
			needs[String(DB.WEAPONS[w["id"]]["evo_need"])] = true
	for o in opts:
		var s := 10.0
		var t := String(o["type"])
		var lv := int(o.get("lvl", 0))
		if t == "evo":
			s = 200.0
		elif t == "weapon":
			var w := wpn.has(o["id"])
			if w.is_empty():
				s = 60.0 if weapons.size() < 4 else 35.0
			elif lv <= 5:
				var has_need := int(passives.get(String(DB.WEAPONS[o["id"]]["evo_need"]), 0)) > 0
				s = (100.0 if has_need else 75.0) + lv
			else:
				s = 40.0 + (10.0 if bool(w["evo"]) else 0.0)
		elif t == "passive":
			var id := String(o["id"])
			if needs.has(id) and lv == 1:
				s = 90.0
			elif id in ["might", "haste", "amount", "area"]:
				s = 55.0 if lv <= int(DB.PASSIVES[id]["max"]) else 38.0
			elif id in ["shield", "guard", "laststand", "vital"]:
				s = 50.0 if lv <= int(DB.PASSIVES[id]["max"]) else 30.0
			else:
				s = 32.0 if lv <= int(DB.PASSIVES[id]["max"]) else 20.0
		if s > best_s:
			best_s = s
			best = o
	return best


func _open_chest(tier: int) -> void:
	hud.call("hide_tutorial")
	var items: Array = []
	var count := 1 if tier <= 1 else (2 if tier == 2 else 3)
	for i in count:
		var evo := evolution_ready()
		var o: Dictionary
		if not evo.is_empty():
			o = evo[0]
		else:
			var opts := upgrade_options(1)
			o = opts[0]
		apply_upgrade(o)
		items.append(o)
	var g := randi_range(20, 40) * tier
	gold += g
	Snd.play("bonus")
	if auto_test:
		return
	_ui_pause()
	var ui = preload("res://scripts/ui/chest_ui.gd").new()
	overlay_layer.add_child(ui)
	ui.call("open", self, items, g, tier >= 3 and boss_dead and not endless)


func chest_closed(final: bool) -> void:
	get_tree().paused = false
	if final:
		over = true
		_end_run(true)


# ============================================================ 結束
func _end_run(win: bool) -> void:
	victory = win
	if rage_t > 0.0:
		_rage_end()
	G.delete_run_save()
	var cleared_now := false
	if win and stage <= 4:
		var key := "clear_%d" % stage
		if not key in G.meta["cleared"]:
			G.meta["cleared"].append(key)
			cleared_now = true
		_achieve(key)
		if hard:
			if not str(stage) in G.meta["hard_cleared"]:
				G.meta["hard_cleared"].append(str(stage))
			_achieve("hard_clear")
	if endless:
		var ek := str(stage)
		G.meta["endless_best"][ek] = maxf(float(G.meta["endless_best"].get(ek, 0.0)), time)
	_achieve("first_blood")
	var unlocked := _commit_meta(true)
	Snd.music("end_theme" if win else "lament")
	_ui_pause()
	var ui = preload("res://scripts/ui/result_ui.gd").new()
	overlay_layer.add_child(ui)
	ui.call("open", self, win, unlocked, cleared_now)


func _commit_meta(final: bool) -> Array:
	if final:
		G.meta["gold"] = int(G.meta["gold"]) + int(gold * (1.5 if hard else 1.0))
		G.meta["best_level"] = maxi(int(G.meta["best_level"]), level)
		var k := str(stage)
		G.meta["best_time"][k] = maxf(float(G.meta["best_time"].get(k, 0.0)), time)
	G.meta["best_combo"] = maxi(int(G.meta.get("best_combo", 0)), best_combo)
	var unlocked := G.check_unlocks()
	G.save_game()
	return unlocked


func _unhandled_input(event: InputEvent) -> void:
	if over:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE, KEY_P:
				if not get_tree().paused:
					open_pause()
			KEY_SPACE, KEY_SHIFT:
				try_dash()
			KEY_Q, KEY_E:
				try_ult()
			KEY_R, KEY_F:
				try_parade()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			try_dash()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			try_ult()


func _ui_pause() -> void:
	get_tree().paused = true
	Engine.time_scale = 1.0
	time_scale_target = 1.0


func open_pause() -> void:
	if ult_active:
		return
	_ui_pause()
	Snd.play("ui_open")
	var ui = preload("res://scripts/ui/pause_ui.gd").new()
	overlay_layer.add_child(ui)
	ui.call("open", self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not over and not get_tree().paused and not G.test_mode:
		open_pause()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Snd.music_pitch(1.0)
