extends Control
## 升級三選一卡片。

var run: Run
var opts: Array = []
var cards: Array = []
var reroll_btn: Button
var done := false


var grace := 0.4   # 開啟後短暫忽略輸入，避免衝刺時按空白鍵誤選


func _process(delta: float) -> void:
	grace -= delta


func open(r: Run, o: Array) -> void:
	run = r
	opts = o
	theme = G.theme
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(self, 0.55)
	var title := UiKit.label("升級！  Lv %d" % run.level, 22, Color(1, 0.9, 0.45), 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -200
	title.offset_right = 200
	title.offset_top = 34
	var sub := UiKit.label("選擇一項強化（滑鼠點擊或按 1～%d）" % opts.size(), 11, Color(0.85, 0.85, 0.9))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	sub.offset_left = -200
	sub.offset_right = 200
	sub.offset_top = 62
	_build_cards()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.offset_left = -200
	row.offset_right = 200
	row.offset_top = -50
	row.offset_bottom = -26
	reroll_btn = UiKit.button("重抽（剩 %d）" % run.rerolls_left, _reroll, 110)
	reroll_btn.disabled = run.rerolls_left <= 0
	row.add_child(reroll_btn)
	row.add_child(UiKit.button("略過（+15 金幣）", _skip, 120))
	row.add_child(UiKit.button("之後自動升級", _auto, 120))
	if run.pending_levels > 0:
		var more := UiKit.label("還有 %d 次升級" % run.pending_levels, 11, Color(1, 0.85, 0.5))
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(more)
		more.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		more.offset_left = -200
		more.offset_right = 200
		more.offset_top = 76


func _build_cards() -> void:
	for c in cards:
		(c as Control).queue_free()
	cards.clear()
	var n := opts.size()
	var cw := 132.0
	var gap := 10.0
	var total := n * cw + (n - 1) * gap
	var rec: Dictionary = run.best_option(opts)
	for i in n:
		var o: Dictionary = opts[i]
		var info := UiKit.upgrade_info(o, run)
		var card := Button.new()
		card.focus_mode = Control.FOCUS_ALL
		card.add_theme_stylebox_override("normal", UiKit.TB.np(3, 5))
		var hv := UiKit.TB.np(3, 5)
		hv.modulate_color = Color(1.25, 1.18, 1.05)
		var pr := UiKit.TB.np(3, 5)
		pr.modulate_color = Color(0.85, 0.8, 0.75)
		card.add_theme_stylebox_override("hover", hv)
		card.add_theme_stylebox_override("focus", hv)
		card.add_theme_stylebox_override("pressed", pr)
		add_child(card)
		card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		card.offset_left = -total * 0.5 + i * (cw + gap)
		card.offset_right = card.offset_left + cw
		card.offset_top = -95
		card.offset_bottom = 95
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 9
		v.offset_right = -9
		v.offset_top = 9
		v.offset_bottom = -9
		var tag_txt: String = info["tag"]
		if o == rec:
			tag_txt = "★推薦　" + tag_txt
		var tag := UiKit.label(tag_txt, 11, Color(0.75, 0.2, 0.1) if o["type"] != "evo" else Color(0.85, 0.4, 0.0), 0)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(tag)
		var icbg := Panel.new()
		icbg.custom_minimum_size = Vector2(0, 48)
		icbg.add_theme_stylebox_override("panel", UiKit.TB.np(12, 5))
		icbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(icbg)
		var ic := UiKit.icon(info["icon"], 40)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icbg.add_child(ic)
		ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		ic.offset_left = -20
		ic.offset_right = 20
		ic.offset_top = -20
		ic.offset_bottom = 20
		var glow := TextureRect.new()
		glow.texture = Fx.glow_tex()
		glow.material = Fx.additive()
		glow.modulate = Color((info["color"] as Color).r, (info["color"] as Color).g, (info["color"] as Color).b, 0.35)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icbg.add_child(glow)
		glow.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		glow.offset_left = -32
		glow.offset_right = 32
		glow.offset_top = -32
		glow.offset_bottom = 32
		icbg.move_child(glow, 0)
		var nm := UiKit.label(info["name"], 11, Color(0.25, 0.12, 0.06), 0)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var kind := UiKit.label("【%s】" % info["kind"], 11, Color(0.5, 0.35, 0.2), 0)
		kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(kind)
		var ds := UiKit.label(info["desc"], 11, Color(0.3, 0.2, 0.15), 0)
		ds.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		ds.custom_minimum_size = Vector2(110, 0)
		v.add_child(ds)
		for lab in [tag, nm, kind, ds]:
			(lab as Label).add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
			(lab as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var idx := i
		card.pressed.connect(func() -> void: _choose(idx))
		card.mouse_entered.connect(func() -> void:
			Snd.play("ui_move", -8.0)
			card.grab_focus())
		cards.append(card)
		UiKit.pop_in(card, 0.05 * i)
	if not cards.is_empty():
		(cards[0] as Button).call_deferred("grab_focus")


func _choose(i: int) -> void:
	if grace > 0.0:
		return
	if done or i >= opts.size():
		return
	done = true
	Snd.play("powerup")
	run.apply_upgrade(opts[i])
	var card: Control = cards[i]
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2(1.12, 1.12), 0.08)
	tw.tween_property(card, "modulate:a", 0.0, 0.15)
	tw.tween_callback(_close)


## 開啟自動升級：這次選推薦項目，之後的升級都不再跳出選單（可在設定關閉）。
func _auto() -> void:
	if grace > 0.0 or done:
		return
	G.settings["auto_level"] = true
	G.save_game()
	run.hud.call("toast", "已開啟自動升級（可在設定關閉）", Color(0.7, 0.95, 1.0))
	_choose(opts.find(run.best_option(opts)))


func _reroll() -> void:
	if run.rerolls_left <= 0:
		return
	run.rerolls_left -= 1
	opts = run.upgrade_options(opts.size())
	reroll_btn.text = "重抽（剩 %d）" % run.rerolls_left
	reroll_btn.disabled = run.rerolls_left <= 0
	_build_cards()


func _skip() -> void:
	if grace > 0.0:
		return
	if done:
		return
	done = true
	run.gold += 15
	_close()


func _close() -> void:
	get_tree().paused = false
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k >= KEY_1 and k <= KEY_4:
			_choose(k - KEY_1)
			get_viewport().set_input_as_handled()
