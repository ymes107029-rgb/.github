class_name Weapons
extends RefCounted
## 八種忍術武器與其進化型的發射邏輯。

var run: Run
var orbs: Array = []          # 式神靈火 Node2D
var orb_angle := 0.0
var orb_burst_t := 0.0
var aura_node: Node2D
var aura_t := 0.0
var zero_t := 6.0
var quakes: Array = []        # 岩突排程 [延遲, 位置, 半徑, 傷害, 暈眩秒數]


func _init(r: Run) -> void:
	run = r


func st(k: String) -> float:
	return float(run.st[k])


func amount() -> int:
	return int(run.st["amount"])


func update(delta: float) -> void:
	for w in run.weapons:
		if w["id"] == "spirit" or w["id"] == "aura":
			continue
		w["t"] -= delta
		if w["t"] <= 0.0:
			w["t"] = fire(w) * st("cooldown")
	_update_orbs(delta)
	_update_aura(delta)
	_update_quakes(delta)


func has(id: String) -> Dictionary:
	for w in run.weapons:
		if w["id"] == id:
			return w
	return {}


## 發射武器，回傳冷卻秒數。
func fire(w: Dictionary) -> float:
	var lv: int = w["lvl"]
	var evo: bool = w["evo"]
	var p: Vector2 = run.player.position + Vector2(0, -6)
	match w["id"]:
		"shuriken":
			if evo:
				var n := 2 + amount()
				for i in n:
					var a := run.aim_dir().angle() + TAU * i / n
					var pr: Proj = run.spawn_proj("FX/Projectile/BigShuriken.png", 2, p, Vector2.from_angle(a) * 230.0,
							34.0 * st("might"), 14.0 * st("area"), -1, 3.0, Color(0.5, 0.85, 1.0, 0.5), 60.0, 1.3 * st("area"))
					pr.spin = 18.0
					pr.boomerang = true
					pr.rehit = 0.3
					pr.weapon = "fuma"
					pr.trail_color = Color(0.4, 0.8, 1.0, 0.35)
					pr.sprite.self_modulate = Color(1.4, 1.7, 2.0)
				Snd.play("throw", 0.0, 0.1, 0.7)
				return 1.5
			var cnt := 1 + (1 if lv >= 2 else 0) + (1 if lv >= 4 else 0) + amount()
			var dmg := 9.0 * (1.4 if lv >= 3 else 1.0) * (1.4 if lv >= 5 else 1.0) * st("might")
			var targets: Array = run.nearest_enemies(p, cnt, 260.0)
			for i in cnt:
				var dirv: Vector2
				if i < targets.size():
					dirv = ((targets[i] as Node2D).position + Vector2(0, -6) - p).normalized()
				else:
					dirv = Vector2.from_angle(run.aim_dir().angle() + randf_range(-0.6, 0.6))
				var pr2: Proj = run.spawn_proj("FX/Projectile/Shuriken.png", 2, p, dirv * (260.0 if lv >= 5 else 210.0),
						dmg, 6.0 * st("area"), 1 + (1 if lv >= 4 else 0), 1.3, Color(0.6, 0.9, 1.0, 0.35), 22.0, st("area"))
				pr2.spin = 22.0
				pr2.weapon = "shuriken"
			Snd.play("throw", -4.0)
			return 1.05
		"kunai":
			var base_a := run.aim_dir().angle()
			if evo:
				var n2 := 7 + amount() * 2
				for i in n2:
					var a2 := base_a + lerpf(-0.65, 0.65, float(i) / maxf(1.0, n2 - 1.0))
					var pr3: Proj = run.spawn_proj("FX/Projectile/BigKunai.png", 1, p, Vector2.from_angle(a2) * 320.0,
							13.0 * st("might"), 6.0, 2, 1.0, Color(1.0, 0.9, 0.6, 0.35), 18.0, 0.8)
					pr3.homing = 3.0
					pr3.weapon = "senbon"
					pr3.trail_color = Color(1.0, 0.85, 0.5, 0.25)
				Snd.play("throw", 0.0, 0.1, 1.3)
				return 0.5
			var c2 := 1 + (1 if lv >= 2 else 0) + (2 if lv >= 4 else 0) + amount()
			var d2 := 7.0 * (1.3 if lv >= 3 else 1.0) * st("might")
			for i in c2:
				var a3 := base_a + (i - (c2 - 1) * 0.5) * 0.11
				var pr4: Proj = run.spawn_proj("FX/Projectile/Kunai.png", 1, p + Vector2.from_angle(a3 + PI * 0.5) * (i - (c2 - 1) * 0.5) * 3.0,
						Vector2.from_angle(a3) * 330.0, d2, 5.0, 2 if lv >= 5 else 0, 0.9, Color(1, 1, 1, 0.0), 0.0, 1.0)
				pr4.weapon = "kunai"
			Snd.play("throw", -6.0, 0.1, 1.4)
			return 0.55 * (0.85 if lv >= 3 else 1.0)
		"katana":
			var ad := run.aim_dir()
			run.player.attack_pose = 0.18
			if evo:
				var r := 62.0 * st("area")
				run.damage_area(p, r, 42.0 * st("might"), 90.0, "mikazuki")
				Fx.anim(run.fx_layer, "FX/SlashFx/CircularSlash/SpriteSheet.png", p, 4, 16.0, 2.2, randf() * TAU, true, Color(1.0, 0.8, 0.9, 0.85))
				Fx.ring(run.fx_layer, p, Color(1.0, 0.6, 0.8, 0.9), 10.0, r, 0.3)
				Fx.ring(run.fx_layer, p, Color(1.0, 0.9, 1.0, 0.6), 6.0, r * 0.7, 0.22)
				for k2 in 6:
					var a6 := TAU * k2 / 6.0 + randf() * 0.3
					Fx.anim(run.fx_layer, "FX/SlashFx/SlashCurved/SpriteSheet.png", p + Vector2.from_angle(a6) * r * 0.65, 4, 18.0, 1.4, a6 + PI * 0.5, true, Color(1.0, 0.75, 0.9, 0.8))
				for k in 2:
					var dv := ad if k == 0 else -ad
					var pr5: Proj = run.spawn_proj("FX/SlashFx/SlashCurved/SpriteSheet.png", 4, p, dv * 240.0,
							30.0 * st("might"), 16.0 * st("area"), -1, 0.7, Color(1.0, 0.5, 0.8, 0.5), 50.0, 1.4)
					pr5.anim_fps = 10.0
					pr5.weapon = "mikazuki"
					pr5.sprite.material = Fx.additive()
					pr5.knock = 60.0
				Snd.play("slash", 2.0, 0.1, 0.8)
				run.shake(2.0)
				return 1.1
			var rr := 36.0 * (1.25 if lv >= 2 else 1.0) * st("area")
			var dd := 18.0 * (1.5 if lv >= 3 else 1.0) * (1.5 if lv >= 5 else 1.0) * st("might")
			var dirs := [ad]
			if lv >= 4:
				dirs.append(-ad)
			for dv2 in dirs:
				var dvv: Vector2 = dv2
				run.damage_sector(p, dvv, rr, 1.25, dd, 70.0, "katana")
				Fx.anim(run.fx_layer, "FX/SlashFx/SlashCurved/SpriteSheet.png", p + dvv * rr * 0.45, 4, 18.0, minf(rr / 13.0, 2.0), dvv.angle(), true, Color(1.0, 0.95, 0.85, 0.8))
				var arc := Line2D.new()
				var apts := PackedVector2Array()
				for ai in 9:
					apts.append(p + dvv.rotated(lerpf(-1.1, 1.1, ai / 8.0)) * rr * 0.85)
				arc.points = apts
				arc.width = 3.0
				arc.default_color = Color(1.0, 0.97, 0.85, 0.85)
				arc.material = Fx.additive()
				arc.begin_cap_mode = Line2D.LINE_CAP_ROUND
				arc.end_cap_mode = Line2D.LINE_CAP_ROUND
				run.fx_layer.add_child(arc)
				var atw := arc.create_tween()
				atw.tween_property(arc, "width", 0.0, 0.18)
				atw.parallel().tween_property(arc, "modulate:a", 0.0, 0.18)
				atw.tween_callback(arc.queue_free)
			Snd.play("slash")
			return 1.3 * (0.85 if lv >= 5 else 1.0)
		"fireball":
			var cnt3 := 1 + (1 if lv >= 3 else 0) + (1 if lv >= 5 else 0) + amount()
			var targets3: Array = run.random_enemies(cnt3, 230.0)
			for i in cnt3:
				var tpos: Vector2
				if i < targets3.size():
					tpos = (targets3[i] as Node2D).position
				else:
					tpos = run.player.position + Vector2.from_angle(randf() * TAU) * randf_range(60, 140)
				var big := evo
				var pr6: Proj = run.spawn_proj("FX/Projectile/BigEnergyBall.png" if big else "FX/Projectile/Fireball.png", 4,
						p, (tpos - p).normalized() * 170.0, (40.0 if big else 16.0 * (1.5 if lv >= 4 else 1.0)) * st("might"),
						8.0, 0, 2.0, Color(1.0, 0.5, 0.15, 0.7), 46.0 if big else 30.0, 1.0)
				pr6.target = tpos
				pr6.explode_r = (50.0 if big else 26.0 * (1.3 if lv >= 2 else 1.0)) * st("area")
				pr6.weapon = "gouka" if big else ("fireball5" if lv >= 5 else "fireball")
				pr6.trail_color = Color(1.0, 0.45, 0.1, 0.45)
			Snd.play("fire", -3.0)
			return 2.3 if not evo else 2.0
		"thunder":
			var cnt4 := 2 + (1 if lv >= 2 else 0) + (2 if lv >= 4 else 0) + amount()
			var targets4: Array = run.random_enemies(cnt4, 300.0)
			var dmg4 := (34.0 if evo else 20.0 * (1.4 if lv >= 3 else 1.0)) * st("might")
			var rad4 := 20.0 * (1.5 if lv >= 5 else 1.0) * st("area")
			for e in targets4:
				var en: Enemy = e
				run.lightning(en.position, dmg4, rad4)
				if evo:
					var chain: Array = run.nearest_enemies(en.position, 5, 110.0)
					var prev := en.position
					for c in chain:
						var cn: Enemy = c
						if cn == en:
							continue
						run.chain_line(prev, cn.position)
						run.damage_enemy(cn, dmg4 * 0.6, prev, 10.0, "raijin")
						prev = cn.position
			if not targets4.is_empty():
				Snd.play("thunder", -2.0)
			return 1.8 if not evo else 1.6
		"ice":
			var n5 := 6 + (2 if lv >= 2 else 0) + (2 if lv >= 4 else 0) + amount() * 2
			var d5 := 10.0 * (1.4 if lv >= 3 else 1.0) * (1.5 if lv >= 5 else 1.0) * st("might")
			var off := randf() * TAU
			for i in n5:
				var a5 := off + TAU * i / n5
				var pr7: Proj = run.spawn_proj("FX/Projectile/IceSpike.png", 9, p, Vector2.from_angle(a5) * 190.0,
						d5 * (1.6 if evo else 1.0), 6.0, 1, 0.8, Color(0.5, 0.85, 1.0, 0.45), 26.0, 1.2)
				pr7.slow = 0.6 if lv >= 4 else 0.4
				pr7.weapon = "ice"
				pr7.anim_frames = 1
				pr7.sprite.frame = 0
			Snd.play("ice", -4.0)
			if evo:
				zero_t -= 2.0
				if zero_t <= 0.0:
					zero_t = 6.0
					run.absolute_zero(30.0 * st("might"))
			return 2.0
		"rock":
			var ad2 := run.aim_dir()
			if evo:
				for k in 8:
					var dv3 := ad2.rotated(TAU * k / 8.0)
					for j in 6:
						quakes.append([j * 0.06, run.player.position + dv3 * (26.0 + j * 24.0) * st("area"), 20.0 * st("area"), 26.0 * st("might"), 0.6])
				run.shake(3.0)
				Snd.play("explode", -4.0, 0.1, 0.7)
				return 2.2
			var n6 := 5 + (2 if lv >= 2 else 0)
			var dmg6 := 14.0 * (1.4 if lv >= 3 else 1.0) * (1.3 if lv >= 5 else 1.0) * st("might")
			var rr6 := 15.0 * (1.3 if lv >= 5 else 1.0) * st("area")
			var lines := [ad2] if lv < 4 else [ad2.rotated(-0.3), ad2.rotated(0.3)]
			for dv4 in lines:
				for j in n6:
					quakes.append([j * 0.07, run.player.position + (dv4 as Vector2) * (22.0 + j * rr6 * 1.4), rr6, dmg6, 0.0])
			Snd.play("explode", -9.0, 0.1, 0.8)
			return 1.6
		"arrow":
			var na := 1 + (1 if lv >= 2 else 0) + (1 if lv >= 4 else 0) + amount()
			var da := 22.0 * (1.5 if lv >= 3 else 1.0) * (1.5 if lv >= 5 else 1.0) * st("might")
			var big2 := evo
			if big2:
				na = 3 + amount()
				da = 46.0 * st("might")
			var tg := _strongest(320.0)
			var base_d := ((tg.position + Vector2(0, -6) - p).normalized()) if tg else run.aim_dir()
			for i in na:
				var ang := base_d.angle() + (i - (na - 1) * 0.5) * 0.09
				var pa: Proj = run.spawn_proj("FX/Projectile/Arrow.png", 1, p, Vector2.from_angle(ang) * 430.0, da,
						(9.0 if big2 else 5.0) * st("area"), -1, 1.2, Color(1.0, 0.9, 0.5, 0.5), 30.0 if big2 else 18.0, 2.2 if big2 else 1.3)
				pa.weapon = "hamaya" if big2 else "arrow"
				pa.trail_color = Color(1.0, 0.9, 0.5, 0.3)
				pa.knock = 30.0
			if big2:
				for e in run.random_enemies(10, 300.0):
					sky_arrow((e as Node2D).position, 30.0 * st("might"))
			Snd.play("throw", -2.0, 0.1, 1.6)
			return (1.4 * (0.8 if lv >= 5 else 1.0)) if not big2 else 1.3
	return 1.0


func _strongest(r: float) -> Enemy:
	var best: Enemy = null
	for e in run.query(run.player.position, r):
		var en: Enemy = e
		if best == null or en.hp > best.hp:
			best = en
	return best


## 從天而降的破魔箭（天之破魔矢、疾矢的奧義）
func sky_arrow(pos: Vector2, dmg: float) -> void:
	var pr: Proj = run.spawn_proj("FX/Projectile/Arrow.png", 1, pos + Vector2(randf_range(-30, 30), -200), Vector2.ZERO, dmg,
			0.5, 0, 0.0, Color(1.0, 0.95, 0.6, 0.6), 24.0, 1.6)
	pr.vel = (pos - pr.position).normalized() * 600.0
	pr.ttl = pr.position.distance_to(pos) / 600.0
	pr.target = pos
	pr.explode_r = 18.0 * st("area")
	pr.weapon = "hamaya_rain"
	pr.trail_color = Color(1.0, 0.9, 0.5, 0.35)


func _update_quakes(delta: float) -> void:
	if quakes.is_empty():
		return
	var keep: Array = []
	for q in quakes:
		q[0] -= delta
		if q[0] > 0.0:
			keep.append(q)
			continue
		var pos: Vector2 = q[1]
		var r: float = q[2]
		Fx.anim(run.fx_layer, "FX/Elemental/Rock/SpriteSheet.png", pos + Vector2(0, 4), 14, 34.0, r / 12.0)
		Fx.burst(run.fx_layer, pos, Color(0.75, 0.65, 0.55), 4, 70.0, 0.45, 1.0, "FX/Particle/Rock.png", 5, 220.0)
		for e in run.query(pos, r):
			var en: Enemy = e
			run.damage_enemy(en, q[3], pos + Vector2(0, 8), 35.0, "chiretsu" if q[4] > 0.0 else "rock")
			if q[4] > 0.0:
				en.freeze_t = maxf(en.freeze_t, q[4] if not en.is_boss else 0.15)
		run._hit_breakables(pos, r)
	quakes = keep


func _update_orbs(delta: float) -> void:
	var w := has("spirit")
	if w.is_empty():
		return
	var lv: int = w["lvl"]
	var evo: bool = w["evo"]
	var n := (8 if evo else 2 + (1 if lv >= 2 else 0) + (1 if lv >= 4 else 0)) + amount()
	var r := (54.0 if evo else (48.0 if lv >= 5 else 36.0)) * st("area")
	var spd := 4.0 if lv >= 3 or evo else 3.0
	var dmg := (18.0 if evo else 8.0 * (1.4 if lv >= 3 else 1.0)) * st("might")
	while orbs.size() < n:
		var o := Node2D.new()
		var g := Sprite2D.new()
		g.texture = Fx.glow_tex()
		g.material = Fx.additive()
		g.modulate = Color(0.5, 0.7, 1.0, 0.55) if not evo else Color(0.8, 0.4, 1.0, 0.6)
		g.scale = Vector2.ONE * 0.6
		o.add_child(g)
		var s := Sprite2D.new()
		s.texture = Fx.tex("FX/Magic/Spirit/SpriteSheetBlue.png" if not evo else "FX/Magic/Spirit/SpriteSheet.png")
		s.hframes = 5
		s.material = Fx.additive()
		o.add_child(s)
		run.fx_layer.add_child(o)
		orbs.append(o)
	while orbs.size() > n:
		(orbs.pop_back() as Node2D).queue_free()
	orb_angle += delta * spd
	var burst := 0.0
	if evo:
		orb_burst_t += delta
		var ph := fmod(orb_burst_t, 3.0)
		if ph > 2.4:
			burst = sin((ph - 2.4) / 0.6 * PI) * 70.0
	var center: Vector2 = run.player.position + Vector2(0, -6)
	for i in orbs.size():
		var o2: Node2D = orbs[i]
		var a := orb_angle + TAU * i / orbs.size()
		o2.position = center + Vector2.from_angle(a) * (r + burst)
		var s2: Sprite2D = o2.get_child(1)
		s2.frame = int(Time.get_ticks_msec() / 90.0 + i) % 5
		run.damage_circle_tick(o2.position, 9.0, dmg, "spirit%d" % i, 0.45, 25.0)


func _update_aura(delta: float) -> void:
	var w := has("aura")
	if w.is_empty():
		return
	var lv: int = w["lvl"]
	var evo: bool = w["evo"]
	var r := (78.0 if evo else 30.0 * (1.2 if lv >= 2 else 1.0) * (1.2 if lv >= 4 else 1.0)) * st("area")
	if aura_node == null:
		aura_node = Node2D.new()
		aura_node.z_index = -5
		var g := Sprite2D.new()
		g.texture = Fx.ring_tex()
		g.material = Fx.additive()
		aura_node.add_child(g)
		var s := Sprite2D.new()
		s.texture = Fx.tex("FX/Magic/Circle/SpriteSheetSpark.png")
		s.hframes = 6
		s.material = Fx.additive()
		aura_node.add_child(s)
		var fill := Sprite2D.new()
		fill.texture = Fx.glow_tex()
		fill.material = Fx.additive()
		aura_node.add_child(fill)
		run.fx_layer.add_child(aura_node)
	aura_node.position = run.player.position
	var ring: Sprite2D = aura_node.get_child(0)
	var spark: Sprite2D = aura_node.get_child(1)
	var fill2: Sprite2D = aura_node.get_child(2)
	var col := Color(0.55, 1.0, 0.6) if not evo else Color(0.85, 0.45, 1.0)
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.04
	ring.scale = Vector2.ONE * r * 2.0 / 128.0 * pulse
	ring.modulate = Color(col.r, col.g, col.b, 0.38)
	fill2.scale = Vector2.ONE * r * 2.0 / 64.0
	fill2.modulate = Color(col.r, col.g, col.b, 0.06)
	spark.scale = Vector2.ONE * minf(r / 14.0, 2.4)
	spark.visible = r < 44.0
	spark.frame = int(Time.get_ticks_msec() / 80.0) % 6
	spark.rotation += delta * 0.8
	spark.modulate = Color(col.r, col.g, col.b, 0.32)
	aura_t -= delta
	if aura_t <= 0.0:
		aura_t = 0.4 if evo else 0.5
		var dmg := (14.0 if evo else 5.0 * (1.4 if lv >= 3 else 1.0) * (1.6 if lv >= 5 else 1.0)) * st("might")
		run.aura_tick(run.player.position, r, dmg, 0.25 if lv >= 4 or evo else 0.0, evo)
