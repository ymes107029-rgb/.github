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
var sweeps: Array = []        # 鎖鐮 {t, dur, a0, r, dmg, seg, evo, node, dir}
var clouds: Array = []        # 煙玉毒霧 {pos, r, dmg, ttl, tick, slow, evo, node}
var rays: Array = []          # 天照旋轉光束 {t, dur, a0, len, w, dmg, tick, node}


func _init(r: Run) -> void:
	run = r


var cur_mult := 1.0           # 目前發射中武器的「超越強化」傷害倍率


func st(k: String) -> float:
	if k == "might":
		return float(run.st[k]) * cur_mult
	return float(run.st[k])


## 5 級以上每級傷害 +12%（沒有上限）
static func over_mult(lvl: int) -> float:
	return 1.0 + 0.12 * maxi(0, lvl - 5)


## 5 級以上每 3 級冷卻 -5%（最低 50%）
static func over_cd(lvl: int) -> float:
	return maxf(0.5, pow(0.95, floori(maxi(0, lvl - 5) / 3.0)))


func amount() -> int:
	return int(run.st["amount"])


func update(delta: float) -> void:
	for w in run.weapons:
		if w["id"] == "spirit" or w["id"] == "aura":
			continue
		w["t"] -= delta
		if w["t"] <= 0.0:
			cur_mult = over_mult(int(w["lvl"]))
			w["t"] = fire(w) * st("cooldown") * over_cd(int(w["lvl"]))
			cur_mult = 1.0
	_update_orbs(delta)
	_update_aura(delta)
	_update_quakes(delta)
	_update_sweeps(delta)
	_update_clouds(delta)
	_update_rays(delta)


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
		"kusari":
			# 鎖鐮：繞身甩一圈（分 8 段判定）
			var a0 := run.aim_dir().angle()
			if evo:
				for k in 3:
					_add_sweep(a0 + k * 0.4, 70.0 * st("area"), 16.0 * st("might"), k * 0.32, 0.3, true, 1 if k % 2 == 0 else -1)
					_add_sweep(a0 + PI + k * 0.4, 70.0 * st("area"), 16.0 * st("might"), k * 0.32, 0.3, true, 1 if k % 2 == 0 else -1)
				Snd.play("slash", 0.0, 0.1, 0.7)
				return 1.6
			var rk := 44.0 * (1.25 if lv >= 2 else 1.0) * st("area")
			var dk := 11.0 * (1.4 if lv >= 3 else 1.0) * (1.4 if lv >= 5 else 1.0) * st("might")
			_add_sweep(a0, rk, dk, 0.0, 0.32, false, 1)
			if lv >= 4:
				_add_sweep(a0, rk, dk, 0.36, 0.32, false, -1)
			Snd.play("slash", -4.0, 0.1, 0.9)
			return 2.0 * (0.8 if lv >= 5 else 1.0)
		"smoke":
			var nb := (3 if evo else 1 + (1 if lv >= 3 else 0) + (1 if lv >= 5 else 0)) + amount()
			var tg2: Array = run.random_enemies(nb, 220.0)
			for i in nb:
				var tp: Vector2
				if i < tg2.size():
					tp = (tg2[i] as Node2D).position
				else:
					tp = run.player.position + Vector2.from_angle(randf() * TAU) * randf_range(50, 130)
				var pb: Proj = run.spawn_proj("FX/Projectile/CanonBall.png", 5, p, (tp - p).normalized() * 180.0,
						(16.0 if evo else 10.0 * (1.5 if lv >= 5 else 1.0)) * st("might"), 6.0, 0, 2.0, Color(0.6, 0.9, 0.4, 0.45), 20.0, 1.3 if evo else 1.0)
				pb.target = tp
				pb.explode_r = (34.0 if evo else 26.0) * st("area")
				pb.weapon = "dokugiri" if evo else "smoke"
				pb.spin = 10.0
				pb.anim_frames = 1
				pb.set_meta("lv", lv)
			Snd.play("throw", -4.0, 0.1, 0.6)
			return 2.4 if evo else 2.6
		"wind":
			var nw := (3 if evo else 1 + (1 if lv >= 2 else 0) + (1 if lv >= 5 else 0)) + amount()
			var ab := run.aim_dir().angle()
			for i in nw:
				var aw := ab + (TAU * i / nw if evo else (i - (nw - 1) * 0.5) * 0.5)
				var big3 := evo
				var sz := (1.8 if big3 else (1.3 if lv >= 4 else 1.0)) * st("area")
				var pw: Proj = run.spawn_proj("FX/Magic/Aura/SpriteSheetWhite.png", 4, p, Vector2.from_angle(aw) * (70.0 if big3 else 85.0),
						(10.0 if big3 else 8.0 * (1.4 if lv >= 3 else 1.0) * (1.4 if lv >= 5 else 1.0)) * st("might"),
						14.0 * sz, -1, (4.0 if big3 else (3.5 if lv >= 4 else 2.5)), Color(0.55, 1.0, 0.85, 0.35), 40.0 * sz, 1.3 * sz)
				pw.rehit = 0.4 if big3 else 0.35
				pw.pull = 110.0 if big3 else 60.0
				pw.face_vel = false
				pw.anim_fps = 14.0
				pw.knock = 0.0
				pw.weapon = "kamikaze" if big3 else "wind"
				pw.sprite.modulate = Color(0.75, 1.0, 0.9, 0.9)
				pw.sprite.material = Fx.additive()
				pw.trail_color = Color(0.5, 1.0, 0.8, 0.15)
				if big3:
					pw.curve = 1.1
			Snd.play("dash", -6.0, 0.1, 1.3)
			return 2.2 if evo else 2.4
		"beam":
			var abm := run.aim_dir().angle()
			if evo:
				rays.append({"t": 0.0, "dur": 1.2, "a0": abm, "len": 260.0 * st("area"), "w": 16.0 * st("area"), "dmg": 18.0 * st("might"), "tick": 0.0, "node": null})
				Snd.play("magic", 0.0, 0.05, 0.6)
				run.shake(3.0)
				return 3.0
			var dirs2: Array = [abm]
			if lv >= 2:
				dirs2 = [abm, abm - 0.35, abm + 0.35]
			if lv >= 5:
				dirs2 = [abm, abm + PI * 0.5, abm + PI, abm + PI * 1.5]
			var bl := 200.0 * (1.3 if lv >= 4 else 1.0) * st("area")
			var bw := 10.0 * (1.5 if lv >= 4 else 1.0) * st("area")
			var bd := 17.0 * (1.4 if lv >= 3 else 1.0) * (1.3 if lv >= 5 else 1.0) * st("might")
			for a in dirs2:
				beam_line(p, Vector2.from_angle(a), bl, bw, bd, "beam")
			Snd.play("magic", -4.0, 0.1, 1.5)
			return 1.9
	return 1.0


## 光束：線段判定＋發光線條
func beam_line(from: Vector2, dirv: Vector2, length: float, width: float, dmg: float, src: String, fx: bool = true) -> void:
	var to := from + dirv * length
	for e in run.query(from + dirv * length * 0.5, length * 0.5 + width):
		var en: Enemy = e
		var q := Geometry2D.get_closest_point_to_segment(en.position + Vector2(0, -6), from, to)
		if q.distance_to(en.position + Vector2(0, -6)) <= width + en.radius:
			run.damage_enemy(en, dmg, from, 20.0, src, fx)
	run._hit_breakables(from + dirv * length * 0.5, minf(length * 0.5, 60.0))
	if not fx:
		return
	for k in 2:
		var ln := Line2D.new()
		ln.points = PackedVector2Array([from, to])
		ln.width = width * (2.2 if k == 0 else 0.9)
		ln.default_color = Color(1.0, 0.9, 0.55, 0.45) if k == 0 else Color(1.0, 1.0, 0.95, 0.95)
		ln.material = Fx.additive()
		ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
		ln.end_cap_mode = Line2D.LINE_CAP_ROUND
		run.fx_layer.add_child(ln)
		var tw := ln.create_tween()
		tw.tween_property(ln, "width", 0.0, 0.22).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(ln, "modulate:a", 0.0, 0.22)
		tw.tween_callback(ln.queue_free)
	Fx.glow(run.fx_layer, from, Color(1.0, 0.95, 0.6, 0.8), width * 4.0, 0.2)
	Fx.glow(run.fx_layer, to, Color(1.0, 0.9, 0.5, 0.6), width * 3.0, 0.2)


func _add_sweep(a0: float, r: float, dmg: float, delay: float, dur: float, evo: bool, dirn: int) -> void:
	sweeps.append({"t": -delay, "dur": dur, "a0": a0, "r": r, "dmg": dmg, "seg": 0, "evo": evo, "node": null, "dir": dirn})


func _update_sweeps(delta: float) -> void:
	if sweeps.is_empty():
		return
	var keep: Array = []
	var c: Vector2 = run.player.position + Vector2(0, -6)
	for sw in sweeps:
		sw["t"] += delta
		if sw["t"] < 0.0:
			keep.append(sw)
			continue
		var r: float = sw["r"]
		var prog := minf(1.0, float(sw["t"]) / float(sw["dur"]))
		var a: float = float(sw["a0"]) + TAU * prog * int(sw["dir"])
		if sw["node"] == null:
			var n := Node2D.new()
			var chain := Line2D.new()
			chain.width = 2.0
			chain.default_color = Color(0.75, 0.75, 0.82)
			chain.texture_mode = Line2D.LINE_TEXTURE_NONE
			n.add_child(chain)
			var trail := Line2D.new()
			trail.width = 7.0
			trail.default_color = Color(1.0, 0.55, 0.45, 0.45) if sw["evo"] else Color(0.75, 0.9, 1.0, 0.4)
			trail.material = Fx.additive()
			n.add_child(trail)
			var sickle := Sprite2D.new()
			sickle.texture = Fx.tex("Items/Weapons/Whip/Sprite.png")
			sickle.scale = Vector2.ONE * (1.6 if sw["evo"] else 1.2)
			n.add_child(sickle)
			run.fx_layer.add_child(n)
			sw["node"] = n
		var node: Node2D = sw["node"]
		var tip := c + Vector2.from_angle(a) * r
		(node.get_child(0) as Line2D).points = PackedVector2Array([c, tip])
		var tr := node.get_child(1) as Line2D
		var pts := PackedVector2Array()
		for k in 7:
			pts.append(c + Vector2.from_angle(a - int(sw["dir"]) * k * 0.12) * r * 0.97)
		tr.points = pts
		var sk := node.get_child(2) as Sprite2D
		sk.position = tip
		sk.rotation = a + PI * 0.5
		# 分 8 段判定
		var due := int(prog * 8.0)
		while int(sw["seg"]) < due:
			var sa: float = float(sw["a0"]) + TAU * (int(sw["seg"]) + 0.5) / 8.0 * int(sw["dir"])
			run.damage_sector(c, Vector2.from_angle(sa), r + 6.0, PI / 8.0 + 0.01, float(sw["dmg"]), 15.0 if sw["evo"] else 40.0, "shura" if sw["evo"] else "kusari")
			if sw["evo"]:
				for e in run.query(c + Vector2.from_angle(sa) * r * 0.6, r * 0.5):
					var en: Enemy = e
					if not en.is_boss:
						en.freeze_t = maxf(en.freeze_t, 0.3)
			sw["seg"] = int(sw["seg"]) + 1
		if prog >= 1.0:
			var nd: Node2D = sw["node"]
			var tw := nd.create_tween()
			tw.tween_property(nd, "modulate:a", 0.0, 0.1)
			tw.tween_callback(nd.queue_free)
		else:
			keep.append(sw)
	sweeps = keep


## 煙玉爆炸後留下毒霧（由 Run._explode 呼叫）
func add_cloud(pos: Vector2, lv: int, evo: bool) -> void:
	var r := (48.0 if evo else 32.0 * (1.3 if lv >= 2 else 1.0)) * st("area")
	var d := (6.0 if evo else 2.5 * (1.6 if lv >= 4 else 1.0)) * float(run.st["might"]) * over_mult(lv)
	var node := Node2D.new()
	node.position = pos
	node.z_index = -3
	for k in (7 if evo else 5):
		var b := Sprite2D.new()
		b.texture = Fx.soft_tex()
		b.material = Fx.additive()
		b.modulate = Color(0.55, 0.9, 0.35, 0.22) if k % 2 == 0 else Color(0.7, 0.45, 0.95, 0.18)
		b.position = Vector2.from_angle(TAU * k / 5.0) * r * 0.35
		b.scale = Vector2.ONE * r / 16.0
		node.add_child(b)
	run.ground_fx.add_child(node)
	node.scale = Vector2.ONE * 0.3
	node.create_tween().tween_property(node, "scale", Vector2.ONE, 0.3).set_ease(Tween.EASE_OUT)
	clouds.append({"pos": pos, "r": r, "dmg": d, "ttl": (6.0 if evo else (4.0 if lv >= 4 else 3.0)), "tick": 0.0,
		"slow": 0.6 if evo else 0.4, "evo": evo, "node": node})


func _update_clouds(delta: float) -> void:
	if clouds.is_empty():
		return
	var keep: Array = []
	for cl in clouds:
		cl["ttl"] -= delta
		cl["tick"] -= delta
		var node: Node2D = cl["node"]
		node.rotation += delta * 0.4
		if cl["tick"] <= 0.0:
			cl["tick"] = 0.3
			for e in run.query(cl["pos"], cl["r"]):
				var en: Enemy = e
				run.damage_enemy(en, cl["dmg"], cl["pos"], 0.0, "dokugiri" if cl["evo"] else "smoke", false)
				en.slow_t = 0.6
				en.slow_amt = maxf(en.slow_amt, float(cl["slow"]))
			if randf() < 0.5:
				Fx.anim(run.fx_layer, "FX/Smoke/Smoke/SpriteSheet.png", cl["pos"] + Vector2.from_angle(randf() * TAU) * randf() * float(cl["r"]) * 0.7,
						6, 8.0, 0.8, 0.0, true, Color(0.6, 1.0, 0.5, 0.5))
		if cl["ttl"] <= 0.0:
			var tw := node.create_tween()
			tw.tween_property(node, "modulate:a", 0.0, 0.4)
			tw.tween_callback(node.queue_free)
		else:
			if cl["ttl"] < 0.6:
				node.modulate.a = cl["ttl"] / 0.6
			keep.append(cl)
	clouds = keep


func _update_rays(delta: float) -> void:
	if rays.is_empty():
		return
	var keep: Array = []
	var c: Vector2 = run.player.position + Vector2(0, -6)
	for ry in rays:
		ry["t"] += delta
		var prog := minf(1.0, float(ry["t"]) / float(ry["dur"]))
		var a: float = float(ry["a0"]) + PI * prog
		if ry["node"] == null:
			var n := Node2D.new()
			for k in 8:
				var ln := Line2D.new()
				ln.width = float(ry["w"]) * (2.4 if k % 2 == 0 else 0.9)
				ln.default_color = Color(1.0, 0.75, 0.35, 0.4) if k % 2 == 0 else Color(1.0, 1.0, 0.9, 0.95)
				ln.material = Fx.additive()
				ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
				ln.end_cap_mode = Line2D.LINE_CAP_ROUND
				n.add_child(ln)
			var core := Sprite2D.new()
			core.texture = Fx.glow_tex()
			core.material = Fx.additive()
			core.modulate = Color(1.0, 0.85, 0.5, 0.8)
			core.scale = Vector2.ONE * 1.2
			n.add_child(core)
			run.fx_layer.add_child(n)
			ry["node"] = n
		var node: Node2D = ry["node"]
		node.position = c
		var fade := 1.0 if prog < 0.85 else (1.0 - prog) / 0.15
		for k in 4:
			var dv := Vector2.from_angle(a + PI * 0.5 * k)
			for j in 2:
				var ln2 := node.get_child(k * 2 + j) as Line2D
				ln2.points = PackedVector2Array([Vector2.ZERO, dv * float(ry["len"])])
				ln2.modulate.a = fade
		ry["tick"] -= delta
		if ry["tick"] <= 0.0:
			ry["tick"] = 0.15
			for k in 4:
				beam_line(c, Vector2.from_angle(a + PI * 0.5 * k), ry["len"], ry["w"], ry["dmg"], "amaterasu", false)
		if prog >= 1.0:
			node.queue_free()
		else:
			keep.append(ry)
	rays = keep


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
	cur_mult = over_mult(int(w["lvl"]))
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
	cur_mult = 1.0


func _update_aura(delta: float) -> void:
	var w := has("aura")
	if w.is_empty():
		return
	cur_mult = over_mult(int(w["lvl"]))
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
	cur_mult = 1.0
