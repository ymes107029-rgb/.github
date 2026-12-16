extends Control
## 寶箱開啟演出：寶箱震動、光柱、金幣噴發、逐一揭曉獎勵。

var run: Run
var final := false
var can_close := false


var grace := 0.4   # 開啟後短暫忽略輸入，避免衝刺時按空白鍵誤選


func _process(delta: float) -> void:
	grace -= delta


func open(r: Run, items: Array, gold: int, is_final: bool) -> void:
	run = r
	final = is_final
	theme = G.theme
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(self, 0.7)
	var center := Control.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	# 光柱
	var rays := TextureRect.new()
	rays.texture = Fx.tex("FX/Environment/Raylight.png")
	rays.material = Fx.additive()
	rays.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rays.modulate = Color(1, 0.85, 0.4, 0.0)
	rays.size = Vector2(300, 220)
	rays.position = Vector2(-150, -190)
	center.add_child(rays)
	var glow := TextureRect.new()
	glow.texture = Fx.glow_tex()
	glow.material = Fx.additive()
	glow.modulate = Color(1, 0.8, 0.3, 0.0)
	glow.size = Vector2(220, 220)
	glow.position = Vector2(-110, -150)
	center.add_child(glow)
	# 寶箱
	var chest := Sprite2D.new()
	chest.texture = Fx.tex("Items/Treasure/BigTreasureChest.png")
	chest.hframes = 2
	chest.scale = Vector2(5, 5)
	chest.position = Vector2(0, -40)
	center.add_child(chest)
	var title := UiKit.label("寶箱！" if not final else "首領的寶藏！", 22, Color(1, 0.9, 0.5), 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(-150, -150)
	title.size = Vector2(300, 24)
	center.add_child(title)
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	for i in 6:
		tw.tween_property(chest, "rotation", 0.12 if i % 2 == 0 else -0.12, 0.06)
	tw.tween_property(chest, "rotation", 0.0, 0.05)
	tw.tween_callback(func() -> void:
		chest.frame = 1
		Snd.play("success_big")
		Snd.play("gold_big")
		Fx.burst(center, chest.position + Vector2(0, -10), Color(1, 0.85, 0.3), 40, 260.0, 1.2, 1.5, "Items/Treasure/Coin2.png", 4, 300.0))
	tw.tween_property(rays, "modulate:a", 0.8, 0.3)
	tw.parallel().tween_property(glow, "modulate:a", 0.7, 0.3)
	tw.parallel().tween_property(chest, "scale", Vector2(5.6, 4.6), 0.1)
	tw.tween_property(chest, "scale", Vector2(5, 5), 0.15)
	# 獎勵卡
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.position = Vector2(-240, 4)
	row.size = Vector2(480, 80)
	center.add_child(row)
	for i in items.size():
		var o: Dictionary = items[i]
		var info := UiKit.upgrade_info(o, run)
		var p := UiKit.panel(3 if o["type"] != "evo" else 9, Vector4(8, 6, 8, 6))
		p.custom_minimum_size = Vector2(140, 0)
		var v := VBoxContainer.new()
		p.add_child(v)
		var h := HBoxContainer.new()
		h.add_child(UiKit.icon(info["icon"], 24))
		var nm := UiKit.label(info["name"], 11, Color(0.3, 0.12, 0.05), 0)
		nm.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		h.add_child(nm)
		v.add_child(h)
		var tg := UiKit.label(info["tag"], 11, Color(0.8, 0.3, 0.05), 0)
		tg.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		v.add_child(tg)
		row.add_child(p)
		p.modulate.a = 0.0
		tw.tween_callback(func() -> void:
			Snd.play("powerup" if o["type"] != "evo" else "success_big")
			UiKit.pop_in(p))
		tw.tween_interval(0.35)
	var gl := UiKit.label("+%d 金幣" % gold, 11, Color(1, 0.85, 0.35))
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.position = Vector2(-100, 90)
	gl.size = Vector2(200, 14)
	gl.modulate.a = 0.0
	center.add_child(gl)
	tw.tween_property(gl, "modulate:a", 1.0, 0.2)
	var btn := UiKit.button("太棒了！" if not final else "凱旋而歸", _close, 120)
	btn.position = Vector2(-60, 112)
	btn.modulate.a = 0.0
	center.add_child(btn)
	tw.tween_property(btn, "modulate:a", 1.0, 0.2)
	tw.tween_callback(func() -> void:
		can_close = true
		btn.grab_focus())
	var rt := rays.create_tween().set_loops()
	rt.tween_property(rays, "modulate:a", 0.5, 1.0)
	rt.tween_property(rays, "modulate:a", 0.85, 1.0)


func _close() -> void:
	if grace > 0.0:
		return
	if not can_close:
		return
	can_close = false
	queue_free()
	run.chest_closed(final)
