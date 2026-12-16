extends Node3D
## 關卡主控：建構世界、生成角色與物件、規則判定、介面流程。

const AMBIENT_LIGHT := 0.1

var def: Dictionary
var builder: LevelBuilder
var player: Player
var hud: HUD
var guards: Array[Guard] = []
var sentinels: Array[Sentinel] = []
var boss: LanternLord
var exit_gate: ExitGate
var env: Environment
var start_pos := Vector3.ZERO

var frozen := true
var phase := "intro"      # intro / play / result / fail
var time := 0.0
var soul_taken := false
var coins := 0
var fragments_found: Array = []
var fragments_total := 0
var fragments_prev := 0
var cat_found := false
var chases := 0
var chasing := {}
var lives := 3
var invuln := 0.0
var tips_shown := {}
var braziers_left := 0
var _overlay: Control
var _ui_layer: CanvasLayer
var _sub_panel: Control
var _calm_t := 0.0

func _ready() -> void:
	add_to_group("env_listeners")
	def = Game.level_def(Game.current_level)
	if def.is_empty():
		Game.goto_select()
		return
	if Game.data.is_empty():
		Game.data = Game.default_data()
	builder = LevelBuilder.new(def["map"])
	builder.build(self)
	_setup_environment()
	_spawn_objects()
	_spawn_player()
	_spawn_guards()
	_spawn_ambience()
	hud = HUD.new()
	add_child(hud)
	hud.level_name.text = def["name"]
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	_ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui_layer)
	_update_objective()
	Audio.play_music(def.get("music", "mus_night"))
	_show_intro()

# ---------------------------------------------------------------- 環境
func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	var boss_level: bool = def.get("boss", false)
	sm.sky_top_color = Color(0.02, 0.03, 0.09) if not boss_level else Color(0.08, 0.02, 0.03)
	sm.sky_horizon_color = Color(0.1, 0.1, 0.2) if not boss_level else Color(0.25, 0.08, 0.05)
	sm.ground_bottom_color = Color(0.01, 0.01, 0.02)
	sm.ground_horizon_color = Color(0.08, 0.08, 0.14)
	sm.sun_angle_max = 0.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.24, 0.42)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.06, 0.12) if not boss_level else Color(0.15, 0.05, 0.04)
	env.fog_density = 0.012
	env.glow_intensity = 0.9
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.85
	we.environment = env
	add_child(we)
	apply_env_settings()
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.62, 0.95)
	moon.light_energy = 0.6
	moon.rotation = Vector3(deg_to_rad(-52), deg_to_rad(35), 0)
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 45.0
	add_child(moon)
	# 月亮與星星
	var center := Vector3(builder.w, 0, builder.h) * LevelBuilder.CELL * 0.5
	var moon_dir := moon.global_transform.basis.z
	var mm := MeshInstance3D.new()
	var ms := SphereMesh.new()
	ms.radius = 6.0; ms.height = 12.0
	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.albedo_color = Color(1.0, 0.95, 0.8) if not boss_level else Color(1.0, 0.4, 0.3)
	mmat.disable_fog = true
	ms.material = mmat
	mm.mesh = ms
	mm.position = center + moon_dir * 140.0
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mm)
	var stars := MultiMeshInstance3D.new()
	var mmesh := MultiMesh.new()
	mmesh.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.albedo_color = Color(0.9, 0.9, 1.0)
	smat.disable_fog = true
	q.material = smat
	mmesh.mesh = q
	mmesh.instance_count = 260
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in mmesh.instance_count:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.25, 1.0), rng.randf_range(-1, 1)).normalized()
		mmesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.5, 1.6)), center + d * 150.0))
	stars.multimesh = mmesh
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stars)

func apply_env_settings() -> void:
	if env:
		env.glow_enabled = Game.settings["glow"]

# ---------------------------------------------------------------- 生成
func _spawn_objects() -> void:
	var lid := int(def["id"])
	for c in builder.all("L"):
		var l := Lantern.new()
		add_child(l)
		l.global_position = LevelBuilder.cell_center(c)
		l.rotation.y = _open_yaw(c)
	for c in builder.all("c"):
		_add_pickup(Pickup.new("coin"), c)
	var frags: Array = builder.all("p")
	fragments_total = frags.size()
	for i in frags.size():
		var fid := "%d%s" % [lid, "abcdefgh"[i]]
		if Game.data["fragments"].has(fid):
			fragments_prev += 1
			continue
		_add_pickup(Pickup.new("fragment", fid), frags[i])
	for c in builder.all("O"):
		_add_pickup(Pickup.new("soul"), c)
	for c in builder.all("*"):
		var b := HideBasket.new()
		add_child(b)
		b.global_position = LevelBuilder.cell_center(c)
	for c in builder.all("k"):
		var cat := ShadowCat.new()
		add_child(cat)
		cat.global_position = LevelBuilder.cell_center(c)
		cat.rotation.y = randf() * TAU
		cat.petted.connect(_on_cat)
	var x := builder.first("X")
	if x.x >= 0:
		exit_gate = ExitGate.new()
		add_child(exit_gate)
		exit_gate.global_position = LevelBuilder.cell_center(x)
		exit_gate.rotation.y = _open_yaw(x) + PI
		exit_gate.reached.connect(_on_exit)
		exit_gate.set_active(def.get("boss", false))
	var sdefs: Array = def.get("sentinels", [])
	var rs: Array = builder.all("R")
	for i in rs.size():
		var s := Sentinel.new()
		s.level = self
		s.speed = float(sdefs[i]["speed"]) if i < sdefs.size() else 0.6
		s.angle = i * 1.7
		add_child(s)
		s.global_position = LevelBuilder.cell_center(rs[i])
		sentinels.append(s)
	for c in builder.all("B"):
		var b := Brazier.new()
		add_child(b)
		b.global_position = LevelBuilder.cell_center(c)
		b.extinguished.connect(_on_brazier)
		braziers_left += 1
	var e := builder.first("E")
	if e.x >= 0:
		boss = LanternLord.new()
		boss.level = self
		add_child(boss)
		boss.global_position = LevelBuilder.cell_center(e)
		soul_taken = true

func _add_pickup(p: Pickup, c: Vector2i) -> void:
	add_child(p)
	p.global_position = LevelBuilder.cell_center(c)
	p.collected.connect(_on_pickup)

## 面向最開闊方向的角度（讓燈籠、出口朝向走道）
func _open_yaw(c: Vector2i) -> float:
	var best := 0.0
	var best_n := -1
	for d in [[0, -1, 0.0], [-1, 0, PI / 2], [0, 1, PI], [1, 0, -PI / 2]]:
		var n := 0
		for k in range(1, 4):
			if not LevelBuilder.SOLID_PLAYER.contains(builder.at(c.x + d[0] * k, c.y + d[1] * k)):
				n += 1
			else:
				break
		if n > best_n:
			best_n = n
			best = d[2]
	return best

func _spawn_player() -> void:
	player = Player.new()
	player.level = self
	add_child(player)
	start_pos = LevelBuilder.cell_center(builder.first("S"))
	player.global_position = start_pos
	player.set_start_yaw(_open_yaw(builder.first("S")))
	player.yaw_node.global_position = start_pos

func _spawn_ambience() -> void:
	# 螢火與飄塵跟著玩家，粒子留在世界中
	var fire := FX.ambient_motes(player, Color(1.0, 0.8, 0.35, 0.9), 34, Vector3(13, 2.5, 13), 0.08)
	fire.position = Vector3(0, 1.8, 0)
	var dust := FX.ambient_motes(player, Color(0.55, 0.65, 1.0, 0.5), 70, Vector3(10, 3, 10), 0.04)
	dust.position = Vector3(0, 2.0, 0)
	if def.get("boss", false):
		var ember := FX.ambient_motes(player, Color(1.0, 0.4, 0.15, 0.9), 80, Vector3(14, 4, 14), 0.09)
		ember.gravity = Vector3(0, 0.4, 0)
		ember.position = Vector3(0, 2.0, 0)

func _spawn_guards() -> void:
	for gd in def.get("guards", []):
		var pts: Array[Vector3] = []
		for ch in String(gd["path"]):
			var c := builder.first(ch)
			if c.x >= 0:
				pts.append(LevelBuilder.cell_center(c))
		if pts.is_empty():
			continue
		var g := Guard.new()
		g.setup(self, pts, float(gd.get("wait", 1.5)))
		g.player = player
		add_child(g)
		guards.append(g)

# ---------------------------------------------------------------- 查詢
func light_at(pos: Vector3) -> float:
	var v := AMBIENT_LIGHT
	for l in get_tree().get_nodes_in_group("lanterns"):
		v = maxf(v, l.contribution(pos))
	for s in sentinels:
		v = maxf(v, s.contribution(pos))
	for b in get_tree().get_nodes_in_group("braziers"):
		if b.lit:
			var d := Vector2(pos.x - b.global_position.x, pos.z - b.global_position.z).length()
			v = maxf(v, clampf(1.0 - d / 7.0, 0.0, 1.0))
	for g in guards:
		var d := Vector2(pos.x - g.global_position.x, pos.z - g.global_position.z).length()
		if d < 2.5:
			v = maxf(v, (1.0 - d / 2.5) * 0.6)
	return clampf(v, 0.0, 1.0)

func has_los(a: Vector3, b: Vector3, exclude: Array = []) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	if not exclude.is_empty():
		q.exclude = Array(exclude, TYPE_RID, &"", null)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func player_invuln() -> bool:
	return invuln > 0.0

# ---------------------------------------------------------------- 打擊感
var _hitstop_id := 0

## 短暫慢動作（以真實時間計算）
func hit_stop(duration: float, scale := 0.25) -> void:
	_hitstop_id += 1
	var my := _hitstop_id
	Engine.time_scale = scale
	await get_tree().create_timer(duration, true, false, true).timeout
	if my == _hitstop_id:
		Engine.time_scale = 1.0

func _exit_tree() -> void:
	Engine.time_scale = 1.0

# ---------------------------------------------------------------- 事件
func emit_noise(pos: Vector3, radius: float, kind: String) -> void:
	for g in guards:
		g.hear_noise(pos, radius, kind)

func spawn_noise_ring(pos: Vector3, radius: float) -> void:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.92
	t.outer_radius = 1.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.9, 0.6, 0.7)
	t.material = m
	mi.mesh = t
	add_child(mi)
	mi.global_position = Vector3(pos.x, 0.1, pos.z)
	mi.scale = Vector3(0.3, 0.3, 0.3)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(radius, 1.0, radius), 0.7).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.7)
	tw.tween_callback(mi.queue_free)
	FX.burst(self, pos + Vector3(0, 0.1, 0), Color(0.75, 0.7, 0.6), 14, 2.5, 0.16, 0.6, -5.0, false, 70.0)

func on_guard_chase(g: Guard) -> void:
	if phase != "play":
		return
	if chasing.is_empty():
		chases += 1
	chasing[g] = true
	Audio.play_music("mus_tense", 0.4)
	FX.shockwave(self, g.global_position, Color(1.0, 0.15, 0.1, 0.9), 6.0, 0.55, 0.12)
	FX.burst(self, g.global_position + Vector3(0, 2.4, 0), Color(1.0, 0.3, 0.15), 30, 4.5, 0.2, 0.6, -3.0)
	FX.flash(self, g.global_position + Vector3(0, 2.0, 0), Color(1.0, 0.2, 0.1), 5.0, 8.0, 0.5)
	player.shake(0.35)
	if hud:
		hud.flash(Color(1.0, 0.1, 0.05, 0.35))
		hud.pulse_aberration(1.0)
	hit_stop(0.22, 0.3)
	for o in guards:
		if o != g and o.global_position.distance_to(g.global_position) < 14.0:
			o.alarm_to(player.global_position)

func on_guard_calm(g: Guard) -> void:
	chasing.erase(g)

func sentinel_alarm(s: Sentinel, pos: Vector3) -> void:
	if phase != "play":
		return
	chases += 1
	Audio.sfx_at("gong", s.global_position + Vector3(0, 3, 0), self, 4.0)
	show_toast("眼燈發現了你！附近的守衛正趕過來。")
	FX.shockwave(self, s.global_position, Color(1.0, 0.2, 0.1, 0.9), 12.0, 0.9, 0.06)
	FX.shockwave(self, s.global_position, Color(1.0, 0.5, 0.2, 0.7), 7.0, 0.6, 0.1)
	FX.burst(self, s.global_position + Vector3(0, 3.6, 0), Color(1.0, 0.35, 0.15), 40, 5.0, 0.2, 0.8)
	if hud:
		hud.flash(Color(1.0, 0.25, 0.1, 0.25))
		hud.pulse_aberration(0.7)
	player.shake(0.3)
	for g in guards:
		if g.global_position.distance_to(s.global_position) < 22.0:
			g.alarm_to(pos)

func player_caught(_g: Guard) -> void:
	if phase != "play":
		return
	if def.get("boss", false):
		boss_hit_player()
		if phase == "play":
			_g._enter(Guard.S.RETURN)
		return
	_fail("被燈籠衛逮住了……")

func boss_hit_player() -> void:
	if invuln > 0.0 or phase != "play":
		return
	lives -= 1
	Audio.sfx("hurt", 0.0)
	player.shake(0.5)
	FX.ink(self, player.global_position + Vector3(0, 1.0, 0), 30, 5.0)
	FX.burst(self, player.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.5), 30, 6.0, 0.2, 0.5)
	if hud:
		hud.flash(Color(1.0, 0.9, 0.7, 0.55))
		hud.pulse_aberration(1.2)
	hit_stop(0.3, 0.2)
	if lives <= 0:
		_fail("影命耗盡，被燈主的光吞沒了……")
		return
	invuln = 2.5
	show_toast("被光照到了！剩下 %d 條影命。" % lives)
	player.respawn(start_pos)
	FX.ink(self, start_pos + Vector3(0, 0.8, 0), 24, 3.0)
	FX.shockwave(self, start_pos, Color(0.6, 0.3, 1.0, 0.8), 3.0, 0.5)
	_update_objective()

func show_toast(text: String) -> void:
	if hud:
		hud.show_toast(text)

func _on_pickup(p: Pickup) -> void:
	var at := p.global_position + Vector3(0, 0.9, 0)
	match p.kind:
		"coin":
			coins += 10
			Audio.sfx("coin", -4.0, 0.05)
			FX.burst(self, at, Color(1.0, 0.8, 0.3), 18, 3.0, 0.13, 0.55, -4.0)
			FX.float_text(self, at + Vector3(0, 0.4, 0), "+10", Color(1.0, 0.85, 0.4))
		"fragment":
			FX.burst(self, at, Color(1.0, 0.5, 0.2), 40, 4.5, 0.18, 0.9, -1.0)
			FX.shockwave(self, p.global_position, Color(1.0, 0.55, 0.2, 0.9), 4.0, 0.6)
			FX.flash(self, at, Color(1.0, 0.55, 0.25), 4.0, 6.0, 0.6)
			FX.float_text(self, at + Vector3(0, 0.5, 0), "皮影殘片", Color(1.0, 0.65, 0.35), 72)
			if hud:
				hud.flash(Color(1.0, 0.6, 0.3, 0.2))
			fragments_found.append(p.frag_id)
			Audio.sfx("fragment", 0.0)
			var total: int = Game.data["fragments"].size() + fragments_found.size()
			show_toast("找到皮影殘片！（全城 %d / %d）" % [total, Game.TOTAL_FRAGMENTS])
		"soul":
			soul_taken = true
			Audio.sfx("soul", 0.0)
			FX.burst(self, at, Color(0.55, 0.85, 1.0), 70, 6.0, 0.22, 1.2, 1.5)
			FX.shockwave(self, p.global_position, Color(0.5, 0.8, 1.0, 1.0), 9.0, 0.9, 0.08)
			FX.shockwave(self, p.global_position, Color(0.8, 0.95, 1.0, 0.8), 5.0, 0.6, 0.14)
			FX.flash(self, at, Color(0.55, 0.85, 1.0), 8.0, 12.0, 1.2)
			player.shake(0.25)
			if hud:
				hud.flash(Color(0.7, 0.9, 1.0, 0.45))
			hit_stop(0.35, 0.25)
			show_toast("取回魂火！前往戲台出口。")
			if exit_gate:
				exit_gate.set_active(true)
	_update_objective()

func _on_cat() -> void:
	if not cat_found:
		cat_found = true
		var cat_pos := player.global_position + Vector3(0, 1.0, 0)
		for c in get_tree().get_nodes_in_group("interactable"):
			if c is ShadowCat:
				cat_pos = c.global_position + Vector3(0, 0.6, 0)
		FX.burst(self, cat_pos, Color(1.0, 0.45, 0.6), 26, 2.5, 0.2, 1.2, 1.2)
		var known: Array = Game.data["cats"]
		var n := known.size() + (0 if known.has(int(def["id"])) else 1)
		show_toast("黑貓墨點蹭了蹭你。（找到 %d / %d 隻）" % [n, Game.TOTAL_CATS])
		_update_objective()

func _on_brazier(_b: Brazier) -> void:
	braziers_left -= 1
	if boss:
		boss.on_brazier_out(braziers_left)
	player.shake(0.6)
	var bp := _b.global_position
	FX.smoke(self, bp + Vector3(0, 1.4, 0), Color(0.2, 0.18, 0.2), 30, 2.6, 1.1)
	FX.burst(self, bp + Vector3(0, 1.4, 0), Color(1.0, 0.55, 0.2), 60, 7.0, 0.2, 1.0, -6.0)
	FX.shockwave(self, bp, Color(1.0, 0.5, 0.2, 1.0), 10.0, 0.8, 0.08)
	FX.flash(self, bp + Vector3(0, 2, 0), Color(1.0, 0.6, 0.3), 8.0, 12.0, 0.8)
	if boss:
		FX.burst(self, boss.body.global_position, Color(1.0, 0.8, 0.4), 50, 8.0, 0.3, 1.0, -4.0)
	if hud:
		hud.flash(Color(1.0, 0.7, 0.4, 0.4))
		hud.pulse_aberration(1.0)
	hit_stop(0.3, 0.25)
	_update_objective()
	if braziers_left <= 0:
		show_toast("燈主墜落了！")
		_boss_finale()
		Audio.stop_music(2.0)
		phase = "ending"
		player.frozen = true
		for g in guards:
			g.queue_free()
		guards.clear()
		get_tree().create_timer(3.2).timeout.connect(_win)
	else:
		show_toast("火盆熄滅！燈主的光束變得更狂暴了。（剩 %d 座）" % braziers_left)

func _boss_finale() -> void:
	if not boss:
		return
	hit_stop(1.0, 0.3)
	for i in 6:
		var off := Vector3(randf_range(-2, 2), randf_range(-1.5, 1.5), randf_range(-2, 2))
		FX.burst(self, boss.body.global_position + off, Color(1.0, 0.6 + randf() * 0.3, 0.3), 50, 9.0, 0.3, 1.4, -5.0)
		FX.shockwave(self, boss.global_position, Color(1.0, 0.7, 0.3, 0.9), 14.0 + i * 3.0, 1.0 + i * 0.15, 0.05)
		if hud:
			hud.flash(Color(1.0, 0.85, 0.6, 0.35))
		player.shake(0.5)
		await get_tree().create_timer(0.35).timeout
		if not is_inside_tree() or boss == null:
			return
	FX.smoke(self, boss.global_position + Vector3(0, 1.5, 0), Color(0.15, 0.1, 0.12), 40, 3.5, 2.0)

func _on_exit() -> void:
	if phase != "play":
		return
	if not soul_taken:
		show_toast("還沒取回魂火。")
		return
	if boss and braziers_left > 0:
		show_toast("先熄滅所有火盆。")
		return
	_win()

func _update_objective() -> void:
	if not hud:
		return
	var t := ""
	if boss:
		t = "熄滅火盆：%d / 4" % (4 - braziers_left)
		hud.lives_label.text = "影命 " + "◆".repeat(maxi(lives, 0)) + "◇".repeat(3 - maxi(lives, 0))
	elif not soul_taken:
		t = "目標：找到魂火"
	else:
		t = "目標：前往戲台出口 ◎魂火"
	hud.objective.text = t

# ---------------------------------------------------------------- 主迴圈
func _process(delta: float) -> void:
	if player and builder:
		builder.set_cutaway_target(player.global_position)
	if phase != "play":
		if player and hud:
			hud.update_player(player, light_at(player.global_position))
		return
	time += delta
	invuln = maxf(0.0, invuln - delta)
	if player.model:
		player.model.visible = invuln <= 0.0 or fmod(invuln, 0.2) < 0.12
	# 竹簍藏身
	var in_basket := false
	for b in get_tree().get_nodes_in_group("baskets"):
		if b.contains_player(player):
			in_basket = true
			break
	var close_chaser := false
	for g in chasing:
		if is_instance_valid(g) and g.can_see and g.global_position.distance_to(player.global_position) < 4.0:
			close_chaser = true
	var was := player.hidden_in_basket
	player.hidden_in_basket = in_basket and not close_chaser
	if player.hidden_in_basket and not was:
		Audio.sfx("hide", -4.0)
	# 教學提示
	var tips: Dictionary = def.get("tips", {})
	for k in tips:
		if tips_shown.has(k) or String(tips[k]) == "":
			continue
		var c := builder.first(k)
		if c.x < 0:
			continue
		if LevelBuilder.cell_center(c).distance_to(player.global_position) < 2.6:
			tips_shown[k] = true
			hud.show_tip(tips[k])
	# 介面
	var light := light_at(player.global_position)
	player.light_level = light
	hud.update_player(player, light)
	var target := Vector3.ZERO
	var tname := ""
	if boss:
		var best := 1e9
		for b in get_tree().get_nodes_in_group("braziers"):
			if b.lit and b.global_position.distance_to(player.global_position) < best:
				best = b.global_position.distance_to(player.global_position)
				target = b.global_position
				tname = "火盆"
	elif not soul_taken:
		var o := builder.first("O")
		target = LevelBuilder.cell_center(o)
		tname = "魂火"
	elif exit_gate:
		target = exit_gate.global_position
		tname = "出口"
	hud.set_compass(player.yaw, player.global_position, target, tname)
	var max_alert := 0.0
	for g in guards:
		max_alert = maxf(max_alert, g.alert / 100.0)
	for g in chasing.keys():
		if not is_instance_valid(g):
			chasing.erase(g)
	hud.set_alert(1.0 if not chasing.is_empty() else minf(max_alert, 0.95))
	if chasing.is_empty() and Audio.current_music() == "mus_tense":
		_calm_t += delta
		if _calm_t > 1.5:
			Audio.play_music(def.get("music", "mus_night"), 2.0)
	else:
		_calm_t = 0.0
	var mins := int(time) / 60
	var secs := int(time) % 60
	var lines := ["時間 %02d:%02d（標準 %d:%02d）" % [mins, secs, int(def.get("par", 300)) / 60, int(def.get("par", 300)) % 60]]
	lines.append("銅錢 %d" % coins)
	if fragments_total > 0:
		lines.append("皮影殘片 %d / %d" % [fragments_prev + fragments_found.size(), fragments_total])
	if cat_found:
		lines.append("黑貓 ◎")
	lines.append("被發現 %d 次" % chases)
	hud.stats.text = "\n".join(lines)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if phase == "play" and not get_tree().paused:
			_pause()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_cones"):
		Game.settings["show_cones"] = not Game.settings["show_cones"]
		Game.save_settings()
		show_toast("守衛視野顯示：" + ("開" if Game.settings["show_cones"] else "關"))
	if phase == "play" and event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and phase == "play" and not get_tree().paused:
		_pause()

# ---------------------------------------------------------------- 介面流程
func _clear_overlay() -> void:
	if _overlay and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null

func _show_intro() -> void:
	frozen = true
	player.frozen = true
	phase = "intro"
	_clear_overlay()
	_overlay = UIKit.overlay(0.82)
	_ui_layer.add_child(_overlay)
	var v := UIKit.vbox(18)
	UIKit.center_of(_overlay).add_child(v)
	var t := UIKit.title(def["name"], 72)
	v.add_child(t)
	t.modulate.a = 0.0
	t.scale = Vector2(1.4, 1.4)
	t.resized.connect(func(): t.pivot_offset = t.size * 0.5)
	var ttw := t.create_tween().set_parallel(true)
	ttw.tween_property(t, "modulate:a", 1.0, 0.8)
	ttw.tween_property(t, "scale", Vector2.ONE, 1.0).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var lines: Array = def.get("intro", [])
	var delay := 0.4
	for line in lines:
		var l := UIKit.label(line, 28, Color(0.9, 0.86, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
		l.modulate.a = 0.0
		v.add_child(l)
		var tw := l.create_tween()
		tw.tween_interval(delay)
		tw.tween_property(l, "modulate:a", 1.0, 0.8)
		delay += 0.9
	var goal := UIKit.label("◆ " + String(def.get("goal", "")), 28, Color(1.0, 0.78, 0.4), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(goal)
	var hint := UIKit.label("按任意鍵或點擊滑鼠開始", 24, Color(0.7, 0.7, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(hint)
	var tw2 := hint.create_tween().set_loops()
	tw2.tween_property(hint, "modulate:a", 0.3, 0.8)
	tw2.tween_property(hint, "modulate:a", 1.0, 0.8)
	_overlay.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed):
			_begin_play())
	_overlay.focus_mode = Control.FOCUS_ALL
	_overlay.grab_focus.call_deferred()

func _begin_play() -> void:
	if phase != "intro":
		return
	_clear_overlay()
	phase = "play"
	frozen = false
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if int(def["id"]) == 1:
		hud.show_tip(def["tips"].get("A", ""))
		tips_shown["A"] = true

func _pause() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear_overlay()
	_overlay = UIKit.overlay(0.6)
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_ui_layer.add_child(_overlay)
	var p := UIKit.panel()
	UIKit.center_of(_overlay).add_child(p)
	UIKit.pop_in(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	v.add_child(UIKit.title("暫停", 56))
	v.add_child(UIKit.label(def["name"], 24, Color(0.8, 0.75, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UIKit.button("繼續", _resume))
	v.add_child(UIKit.button("重新開始本夜", func(): Game.start_level(int(def["id"]))))
	v.add_child(UIKit.button("設定", func(): _sub(SettingsPanel.new(), p)))
	v.add_child(UIKit.button("操作說明", func(): _sub(HelpPanel.new(), p)))
	v.add_child(UIKit.button("放棄本夜，返回地圖", func(): Game.goto_select()))
	v.add_child(UIKit.button("返回主選單", func(): Game.goto_title()))
	UIKit.focus_first(v)
	var catcher := PauseCatcher.new()
	catcher.cb = func():
		if _sub_panel == null:
			_resume()
	_overlay.add_child(catcher)

func _sub(panel: Control, hide_me: Control) -> void:
	hide_me.visible = false
	_sub_panel = panel
	UIKit.center_of(_overlay).add_child(panel)
	panel.closed.connect(func():
		_sub_panel = null
		if is_instance_valid(hide_me):
			hide_me.visible = true
			UIKit.focus_first(hide_me))

class PauseCatcher extends Node:
	var cb: Callable
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			cb.call()

func _resume() -> void:
	_clear_overlay()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _fail(reason: String) -> void:
	if phase != "play":
		return
	phase = "fail"
	player.caught()
	player.frozen = true
	Audio.sfx("caught", 0.0)
	FX.ink(self, player.global_position + Vector3(0, 1.0, 0), 40, 6.0)
	FX.shockwave(self, player.global_position, Color(1.0, 0.1, 0.05, 0.9), 5.0, 0.7)
	if hud:
		hud.flash(Color(0.8, 0.05, 0.02, 0.5))
		hud.pulse_aberration(1.5)
	hit_stop(0.6, 0.2)
	Audio.stop_music(1.0)
	get_tree().create_timer(1.6).timeout.connect(func(): _show_fail(reason))

const FAIL_TIPS := [
	"提示：蹲下（C）在黑暗中移動，守衛要很近才看得見你。",
	"提示：丟石子（左鍵）可以把守衛引到別處。",
	"提示：被追的時候，用影遁（空白鍵）甩開距離，再躲進竹簍。",
	"提示：吹熄燈籠能製造暗路，但守衛看到會回來點燈。",
	"提示：紙身（F）可以鑽過竹籬，守衛只能繞路。",
	"提示：木箱後面蹲下，可以擋住守衛的視線。",
]

func _show_fail(reason: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear_overlay()
	_overlay = UIKit.overlay(0.7)
	_ui_layer.add_child(_overlay)
	var p := UIKit.panel()
	UIKit.center_of(_overlay).add_child(p)
	UIKit.pop_in(p)
	var v := UIKit.vbox(16)
	p.add_child(v)
	v.add_child(UIKit.title("影子被捕", 64))
	v.add_child(UIKit.label(reason, 28, Color(0.9, 0.8, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UIKit.label(FAIL_TIPS[randi() % FAIL_TIPS.size()], 22, Color(0.75, 0.75, 0.8), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UIKit.button("重新開始本夜", func(): Game.start_level(int(def["id"]))))
	v.add_child(UIKit.button("返回地圖", func(): Game.goto_select()))
	UIKit.focus_first(v)

func _win() -> void:
	if phase == "result":
		return
	phase = "result"
	frozen = true
	player.frozen = true
	Audio.stop_music(0.5)
	Audio.sfx("clear", 0.0)
	FX.burst(self, player.global_position + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.5), 80, 7.0, 0.22, 1.4, 1.0)
	FX.shockwave(self, player.global_position, Color(1.0, 0.85, 0.5, 1.0), 10.0, 1.0, 0.06)
	FX.flash(self, player.global_position + Vector3(0, 2, 0), Color(1.0, 0.9, 0.6), 6.0, 12.0, 1.2)
	if hud:
		hud.flash(Color(1.0, 0.95, 0.8, 0.45))
	var info := {"time": time, "chases": chases, "coins": coins, "fragments": fragments_found, "cat": cat_found}
	var r := Game.record_result(int(def["id"]), info)
	get_tree().create_timer(0.8).timeout.connect(func(): _show_result(r))

func _show_result(r: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear_overlay()
	_overlay = UIKit.overlay(0.72)
	_ui_layer.add_child(_overlay)
	var p := UIKit.panel(Vector2(760, 0))
	UIKit.center_of(_overlay).add_child(p)
	UIKit.pop_in(p)
	var v := UIKit.vbox(10)
	p.add_child(v)
	v.add_child(UIKit.title("破曉前脫身", 60))
	v.add_child(UIKit.label(def["name"], 26, Color(0.85, 0.8, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	var star_l := UIKit.label("", 72, Color(1.0, 0.8, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(star_l)
	var stars: int = r["stars"]
	var tw := star_l.create_tween()
	for i in 3:
		tw.tween_interval(0.35)
		tw.tween_callback(func():
			star_l.text = "★".repeat(mini(i + 1, stars)) + "☆".repeat(3 - mini(i + 1, stars))
			if i < stars:
				Audio.sfx("coin", -2.0)
				star_l.pivot_offset = star_l.size * 0.5
				star_l.scale = Vector2(1.35, 1.35)
				star_l.create_tween().tween_property(star_l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	var par: int = int(def.get("par", 300))
	var rows := [
		["用時", "%02d:%02d（標準 %d:%02d）%s" % [int(r["time"]) / 60, int(r["time"]) % 60, par / 60, par % 60, " ★" if r["time"] <= par else ""]],
		["被發現", "%d 次%s" % [r["chases"], " ★" if r["chases"] == 0 else ""]],
		["銅錢", "+%d（拾得 %d＋評價獎勵 %d）" % [r["coins_gain"], r["coins"], r["bonus"]]],
		["持有銅錢", str(Game.data["coins"])],
		["皮影殘片", "%d / %d" % [Game.data["fragments"].size(), Game.TOTAL_FRAGMENTS]],
		["黑貓", "找到了！" if r["cat"] else "——"],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	for row in rows:
		grid.add_child(UIKit.label(row[0], 26, Color(1.0, 0.78, 0.4)))
		grid.add_child(UIKit.label(row[1], 26))
	var cc := CenterContainer.new()
	cc.add_child(grid)
	v.add_child(cc)
	var id := int(def["id"])
	if def.get("boss", false):
		v.add_child(UIKit.button("觀看結局", func(): Game.goto_ending("normal")))
	elif def.get("hidden", false):
		v.add_child(UIKit.button("觀看真結局", func(): Game.goto_ending("true")))
	elif Game.level_def(id + 1).size() > 0:
		v.add_child(UIKit.button("前往下一夜", func(): Game.start_level(id + 1)))
	v.add_child(UIKit.button("再玩一次", func(): Game.start_level(id)))
	v.add_child(UIKit.button("返回地圖", func(): Game.goto_select()))
	UIKit.focus_first(v)
