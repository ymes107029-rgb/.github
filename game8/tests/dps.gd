extends Node
## 武器強度比較：每把武器單獨在 Lv5（與進化）對一群木樁打 10 秒，輸出總傷害。

func _ready() -> void:
	G.test_mode = true
	G._reset_meta()
	var out := []
	var only := OS.get_cmdline_user_args()
	for id in (only if only.size() > 0 else DB.WEAPONS.keys()):
		for evo in [false, true]:
			G.pending_run = {"stage": 1, "char": "aoi", "seed": 5, "auto_test": true, "god": true}
			var r := Run.new()
			add_child(r)
			await get_tree().process_frame
			r.weapons.clear()
			r.add_weapon(id)
			r.weapons[0]["lvl"] = 5
			r.weapons[0]["evo"] = evo
			r.passives = {}
			r.recalc_stats()
			r.spawn_t = 9999.0
			r.elite_t = 9999.0
			r.time = 30.0
			r.events_done = {"ring1": true, "parade1": true, "midboss": true, "midboss2": true, "ring2": true, "parade2": true, "meteor1": true, "boss": true}
			for e in r.enemies.duplicate():
				r.kill_enemy(e, false)
			for k in 40:
				var t := r.spawn_enemy("slime", r.player.position + Vector2.from_angle(k * 2.4) * (24.0 + (k % 8) * 18.0), false)
				t.hp = 1e9
				t.max_hp = 1e9
				t.spd = 0.0
			r.ai_move = false
			r.auto_test = true
			r.dmg_stats.clear()
			for f in 600:
				r.player.position = Vector2(WorldGen.SIZE * 0.5, WorldGen.SIZE * 0.5)
				await get_tree().physics_frame
			var tot := 0.0
			for k in r.dmg_stats:
				tot += float(r.dmg_stats[k])
			out.append("%s%s：%.0f %s" % [id, "(進化)" if evo else "", tot / 10.0, str(r.dmg_stats)])
			r.queue_free()
			await get_tree().process_frame
	for l in out:
		print("DPS ", l)
	get_tree().quit()
