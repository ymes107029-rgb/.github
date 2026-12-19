class_name SkyWeather
extends Node
## 日夜循環與天氣：天空、太陽、霧、雨／雪粒子、音效。

var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var rain: GPUParticles3D
var snow: GPUParticles3D
var world: Node3D
var _weather_timer := 240.0
var _w_cur := {"fog": 0.0005, "cloud": 0.1, "dark": 0.0, "rain": 0.0, "snow": 0.0}
var _rng := RandomNumberGenerator.new()
var forced := false
var _lightning := 0.0

const KEYS := [  # 小時, 天空頂, 地平線, 太陽色, 太陽能量, 環境光色, 環境光能量
	[0.0, Color("#05070f"), Color("#0b1222"), Color("#7a8cc0"), 0.05, Color("#2a3a60"), 0.5],
	[5.0, Color("#0e1630"), Color("#2a2c4a"), Color("#8a8cb0"), 0.1, Color("#2a3050"), 0.4],
	[6.3, Color("#4a6a9a"), Color("#f08a5a"), Color("#ffb070"), 0.9, Color("#7a7a9a"), 0.55],
	[8.0, Color("#3f7fd0"), Color("#a8cce8"), Color("#fff2dc"), 1.0, Color("#a8bcd8"), 0.65],
	[12.0, Color("#2f78d8"), Color("#a0cdf0"), Color("#fff8ec"), 1.05, Color("#b4c8e0"), 0.62],
	[16.5, Color("#3a78c8"), Color("#b4cce0"), Color("#fff0d0"), 1.0, Color("#b0bcd0"), 0.62],
	[18.2, Color("#4a5a90"), Color("#f09050"), Color("#ff9a58"), 0.9, Color("#8a7a90"), 0.55],
	[19.6, Color("#141a38"), Color("#40304a"), Color("#8a80b0"), 0.12, Color("#2a3050"), 0.4],
	[21.0, Color("#070a16"), Color("#0e1428"), Color("#7a8cc0"), 0.05, Color("#2a3a60"), 0.5],
	[24.0, Color("#05070f"), Color("#0b1222"), Color("#7a8cc0"), 0.05, Color("#2a3a60"), 0.5],
]

func setup(world_node: Node3D) -> void:
	world = world_node
	_rng.randomize()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_curve = 0.25
	sky_mat.ground_curve = 0.1
	sky_mat.sun_angle_max = 25.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color("#b4c8e0")
	env.fog_density = 0.0005
	env.fog_sky_affect = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.5
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color("#8aa0d8")
	moon.light_energy = 0.0
	add_child(moon)
	_make_particles()
	Game.weather_changed.connect(_on_weather)
	Game.settings_applied.connect(apply_quality)
	apply_quality()
	_update_visuals(1.0)

func apply_quality() -> void:
	var q: int = Game.settings.get("quality", 1)
	sun.shadow_enabled = q > 0
	sun.directional_shadow_max_distance = [40.0, 90.0, 150.0][clampi(q, 0, 2)]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func _make_particles() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 1400
	rain.lifetime = 0.9
	rain.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 0.5, 24)
	pm.direction = Vector3(0.12, -1, 0.05)
	pm.spread = 3.0
	pm.initial_velocity_min = 26.0
	pm.initial_velocity_max = 32.0
	pm.gravity = Vector3(0, -10, 0)
	rain.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.025, 0.55)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.82, 0.92, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = mat
	rain.draw_pass_1 = qm
	rain.emitting = false
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	snow = GPUParticles3D.new()
	snow.amount = 1500
	snow.lifetime = 6.0
	snow.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	var sm := ParticleProcessMaterial.new()
	sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sm.emission_box_extents = Vector3(24, 0.5, 24)
	sm.direction = Vector3(0.2, -1, 0.1)
	sm.spread = 25.0
	sm.initial_velocity_min = 1.5
	sm.initial_velocity_max = 3.0
	sm.gravity = Vector3(0, -0.4, 0)
	sm.turbulence_enabled = true
	snow.process_material = sm
	var sq := QuadMesh.new()
	sq.size = Vector2(0.09, 0.09)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1, 1, 1, 0.9)
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sq.material = smat
	snow.draw_pass_1 = sq
	snow.emitting = false
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)

func _on_weather(_w: int) -> void:
	pass

func _target_for(w: int) -> Dictionary:
	match w:
		Game.Weather.CLEAR: return {"fog": 0.0004, "cloud": 0.05, "dark": 0.0, "rain": 0.0, "snow": 0.0}
		Game.Weather.CLOUDY: return {"fog": 0.0012, "cloud": 0.8, "dark": 0.35, "rain": 0.0, "snow": 0.0}
		Game.Weather.RAIN: return {"fog": 0.0022, "cloud": 1.0, "dark": 0.5, "rain": 1.0, "snow": 0.0}
		Game.Weather.HEAVY_RAIN: return {"fog": 0.0035, "cloud": 1.0, "dark": 0.68, "rain": 2.0, "snow": 0.0}
		Game.Weather.FOG: return {"fog": 0.012, "cloud": 0.6, "dark": 0.3, "rain": 0.0, "snow": 0.0}
		_: return {"fog": 0.003, "cloud": 0.9, "dark": 0.4, "rain": 0.0, "snow": 1.0}

func _process(delta: float) -> void:
	if not Game.in_game:
		return
	# 自動換天氣
	if not forced:
		_weather_timer -= delta
		if _weather_timer <= 0.0:
			_weather_timer = _rng.randf_range(180.0, 420.0)
			var r := _rng.randf()
			var w: int = Game.Weather.CLEAR
			if r < 0.4: w = Game.Weather.CLEAR
			elif r < 0.62: w = Game.Weather.CLOUDY
			elif r < 0.78: w = Game.Weather.RAIN
			elif r < 0.85: w = Game.Weather.HEAVY_RAIN
			elif r < 0.93: w = Game.Weather.FOG
			else: w = Game.Weather.SNOW
			Game.set_weather(w)
			Game.notify("天氣轉為：" + Game.WEATHER_NAMES[w])
	var tgt := _target_for(Game.weather)
	var k := clampf(delta * 0.35, 0.0, 1.0)
	for key in tgt:
		_w_cur[key] = lerpf(_w_cur[key], tgt[key], k)
	_update_visuals(delta)
	# 粒子跟隨玩家
	var p: Node3D = Game.player
	if p:
		var base: Vector3 = p.global_position + Vector3(0, 14, 0)
		rain.global_position = base
		snow.global_position = base
	rain.emitting = _w_cur["rain"] > 0.2
	rain.amount_ratio = clampf(_w_cur["rain"] * 0.6, 0.1, 1.0)
	snow.emitting = _w_cur["snow"] > 0.2
	# 室內不下雨音：簡化為依區域
	var in_rain: float = clampf(_w_cur["rain"], 0.0, 2.0)
	AudioFX.set_loop("rain", clampf(in_rain, 0.0, 1.0) * 0.55 if in_rain < 1.5 else 0.0)
	AudioFX.set_loop("rain_heavy", clampf(in_rain - 1.0, 0.0, 1.0) * 0.7)
	var night := _night_amt()
	AudioFX.set_loop("crickets", night * (1.0 - clampf(in_rain, 0.0, 1.0)) * 0.35)
	var coast := 0.0
	if p:
		var sx: float = p.global_position.x
		coast = clampf((sx - 380.0) / 120.0, 0.0, 1.0) * 0.5
	AudioFX.set_loop("waves", coast)
	var wind: float = 0.12 + float(_w_cur["dark"]) * 0.25
	if p and Game.world_data:
		wind += clampf((p.global_position.y - 25.0) / 80.0, 0.0, 0.5)
	AudioFX.set_loop("wind", wind)
	# 雷
	if Game.weather == Game.Weather.HEAVY_RAIN:
		_lightning -= delta
		if _lightning <= 0.0:
			_lightning = _rng.randf_range(8.0, 22.0)
			_flash()

func _flash() -> void:
	var tw := create_tween()
	tw.tween_property(env, "ambient_light_energy", 3.0, 0.05)
	tw.tween_property(env, "ambient_light_energy", 0.6, 0.35)
	AudioFX.play("wind", 0.0)

func _night_amt() -> float:
	var h: float = Game.hour
	if h >= 19.5 or h < 5.0:
		return 1.0
	if h >= 17.5:
		return (h - 17.5) / 2.0
	if h < 6.5:
		return 1.0 - (h - 5.0) / 1.5 if h >= 5.0 else 1.0
	return 0.0

func _sample(h: float) -> Array:
	for i in KEYS.size() - 1:
		var a: Array = KEYS[i]
		var b: Array = KEYS[i + 1]
		if h >= a[0] and h <= b[0]:
			var t: float = (h - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0]))
			return [a[1].lerp(b[1], t), a[2].lerp(b[2], t), a[3].lerp(b[3], t), lerpf(a[4], b[4], t), a[5].lerp(b[5], t), lerpf(a[6], b[6], t)]
	return [KEYS[0][1], KEYS[0][2], KEYS[0][3], KEYS[0][4], KEYS[0][5], KEYS[0][6]]

func _update_visuals(_delta: float) -> void:
	var h: float = Game.hour
	var s := _sample(h)
	var dark: float = _w_cur["dark"]
	var cloud: float = _w_cur["cloud"]
	var grey := Color(0.5, 0.54, 0.6) * clampf(0.35 + (s[5] * 0.6), 0.0, 1.0)
	var top: Color = (s[0] as Color).lerp(grey * 0.8, dark)
	var hor: Color = (s[1] as Color).lerp(grey, dark)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor
	sky_mat.ground_bottom_color = hor.darkened(0.4)
	sky_mat.sun_curve = 0.15 + dark * 0.6
	env.fog_light_color = hor.lerp(Color(0.6, 0.65, 0.7) * s[5], 0.3)
	env.fog_density = _w_cur["fog"]
	env.ambient_light_color = s[4]
	env.ambient_light_energy = s[5] * (1.0 - dark * 0.3)
	# 太陽軌跡：6 點日出（東）→ 12 點最高 → 18 點日落
	var ang := clampf((h - 5.5) / 13.0, -0.2, 1.2) * PI
	var elev := sin(ang)
	var yaw := lerp_angle(deg_to_rad(90.0), deg_to_rad(-90.0), clampf((h - 5.5) / 13.0, 0.0, 1.0))
	sun.rotation = Vector3(-asin(clampf(elev, 0.02, 1.0)), yaw, 0.0)
	var sun_vis := clampf(elev * 4.0, 0.0, 1.0)
	sun.light_color = s[2]
	sun.light_energy = s[3] * sun_vis * (1.0 - dark * 0.85)
	sun.visible = sun_vis > 0.01
	moon.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(30.0), 0.0)
	var na := _night_amt()
	moon.light_energy = na * 0.42 * (1.0 - dark * 0.5)
	moon.shadow_enabled = false
	# 夜間燈光與窗戶
	if world and world.has_method("set_night"):
		world.call("set_night", clampf(na + dark * 0.5, 0.0, 1.0))
