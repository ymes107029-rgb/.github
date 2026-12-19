extends Control
## 修行商店：用金幣購買永久強化。

var gold_label: Label
var grid: GridContainer
var info: Label


func open(_args: Dictionary) -> void:
	theme = G.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Snd.music("good_time")
	Backdrop.make(self, 2, 0.5)
	var title := UiKit.label("修行商店", 22, Color(1, 0.9, 0.5), 4)
	title.position = Vector2(16, 10)
	add_child(title)
	# 商人
	var npc := Sprite2D.new()
	npc.texture = Fx.tex("Actor/Characters/OldMan/SpriteSheet.png")
	npc.hframes = 4
	npc.vframes = 7
	npc.scale = Vector2(3, 3)
	npc.position = Vector2(560, 70)
	add_child(npc)
	var bubble := UiKit.panel(8, Vector4(8, 4, 8, 4))
	var bl := UiKit.label("修行永不嫌晚，\n金幣拿來換實力吧！", 11, Color(0.3, 0.2, 0.15), 0)
	bl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	bubble.add_child(bl)
	add_child(bubble)
	bubble.position = Vector2(420, 20)
	var row := HBoxContainer.new()
	row.position = Vector2(200, 16)
	add_child(row)
	row.add_child(UiKit.icon(UiKit._atlas("Items/Treasure/Coin2.png", 4), 14))
	gold_label = UiKit.label("", 22, Color(1, 0.85, 0.35), 4)
	row.add_child(gold_label)
	var p := UiKit.panel(2, Vector4(10, 8, 10, 8))
	add_child(p)
	p.position = Vector2(16, 48)
	p.size = Vector2(608, 250)
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	p.add_child(grid)
	info = UiKit.label("", 11, Color(0.9, 0.9, 0.95))
	add_child(info)
	info.position = Vector2(20, 306)
	var back := UiKit.button("返回", func() -> void: G.goto("title"), 100)
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	back.offset_left = -116
	back.offset_top = -36
	back.offset_right = -16
	back.offset_bottom = -14
	_refresh()
	back.call_deferred("grab_focus")


func _refresh() -> void:
	gold_label.text = str(int(G.meta["gold"]))
	for c in grid.get_children():
		c.queue_free()
	for id in DB.SHOP:
		var d: Dictionary = DB.SHOP[id]
		var lv := G.shop_level(id)
		var mx: int = d["max"]
		var h := HBoxContainer.new()
		h.custom_minimum_size = Vector2(290, 22)
		h.add_theme_constant_override("separation", 6)
		h.add_child(UiKit.icon(Fx.tex(d["icon"]), 16))
		var nm := UiKit.label(d["name"], 11)
		nm.custom_minimum_size = Vector2(56, 0)
		h.add_child(nm)
		# 等級無上限：前 mx 級用寶石表示，之後顯示等級數字
		var pips := UiKit.label(("◆".repeat(lv) + "◇".repeat(mx - lv)) if lv < mx else "Lv %d ＋" % lv, 11, Color(1, 0.75, 0.3) if lv < mx else Color(0.8, 0.7, 1.0))
		pips.custom_minimum_size = Vector2(62, 0)
		h.add_child(pips)
		var cost: int = DB.shop_cost(lv)
		var b := UiKit.button("%d 金" % cost, func() -> void: _buy(id), 76)
		b.disabled = int(G.meta["gold"]) < cost
		var desc: String = d["desc"]
		var capn: String = ("（效果最多算到 Lv %d）" % int(DB.SHOP_SOFT_CAP[id])) if DB.SHOP_SOFT_CAP.has(id) else ""
		b.mouse_entered.connect(func() -> void: info.text = "%s：%s（目前 Lv %d，等級無上限）%s" % [d["name"], desc, lv, capn])
		b.focus_entered.connect(func() -> void: info.text = "%s：%s（目前 Lv %d，等級無上限）%s" % [d["name"], desc, lv, capn])
		h.add_child(b)
		grid.add_child(h)


func _buy(id: String) -> void:
	var lv := G.shop_level(id)
	var cost: int = DB.shop_cost(lv)
	if int(G.meta["gold"]) < cost:
		Snd.play("ui_back")
		return
	G.meta["gold"] = int(G.meta["gold"]) - cost
	G.meta["shop"][id] = lv + 1
	G.save_game()
	Snd.play("ui_buy")
	Snd.play("gold")
	Fx.burst(self, gold_label.position + Vector2(220, 30), Color(1, 0.85, 0.3), 14, 80.0, 0.6, 1.0, "Items/Treasure/Coin2.png", 4, 150.0)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		G.goto("title")
