extends Control
## 妖怪圖鑑與成就。

var tab := "enemy"
var body: Control
var info: Label


func open(_args: Dictionary) -> void:
	theme = G.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Snd.music("chill")
	Backdrop.make(self, 3, 0.55)
	var title := UiKit.label("妖怪圖鑑・成就", 22, Color(1, 0.9, 0.5), 4)
	title.position = Vector2(16, 10)
	add_child(title)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(272, 14)
	tabs.add_theme_constant_override("separation", 6)
	add_child(tabs)
	tabs.add_child(UiKit.button("妖怪", func() -> void: _show("enemy"), 60))
	tabs.add_child(UiKit.button("首領", func() -> void: _show("boss"), 60))
	tabs.add_child(UiKit.button("忍術", func() -> void: _show("wpn"), 60))
	tabs.add_child(UiKit.button("成就", func() -> void: _show("ach"), 60))
	tabs.add_child(UiKit.button("紀錄", func() -> void: _show("rec"), 60))
	var p := UiKit.panel(2, Vector4(10, 8, 10, 8))
	add_child(p)
	p.position = Vector2(16, 46)
	p.size = Vector2(608, 256)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(588, 238)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	info = UiKit.label("", 11, Color(0.9, 0.9, 0.95))
	info.position = Vector2(20, 308)
	add_child(info)
	var back := UiKit.button("返回", func() -> void: G.goto("title"), 100)
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	back.offset_left = -116
	back.offset_top = -36
	back.offset_right = -16
	back.offset_bottom = -14
	_show("enemy")
	back.call_deferred("grab_focus")


func _show(t: String) -> void:
	tab = t
	for c in body.get_children():
		c.queue_free()
	match t:
		"enemy":
			var g := GridContainer.new()
			g.columns = 8
			g.add_theme_constant_override("h_separation", 6)
			g.add_theme_constant_override("v_separation", 6)
			body.add_child(g)
			var seen := 0
			for id in DB.ENEMIES:
				var known: bool = G.meta["seen_enemies"].has(id)
				if known:
					seen += 1
				var d: Dictionary = DB.ENEMIES[id]
				var cell := Panel.new()
				cell.custom_minimum_size = Vector2(66, 56)
				cell.add_theme_stylebox_override("panel", UiKit.TB.np(12, 5))
				var a := AtlasTexture.new()
				a.atlas = Fx.tex(d["sheet"])
				a.region = Rect2(0, 0, 16, 16)
				var ic := UiKit.icon(a, 32)
				ic.position = Vector2(17, 4)
				ic.size = Vector2(32, 32)
				if not known:
					ic.modulate = Color(0, 0, 0, 0.8)
				cell.add_child(ic)
				var nl := UiKit.label(d["name"] if known else "？？？", 11)
				nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				nl.position = Vector2(0, 38)
				nl.size = Vector2(66, 12)
				cell.add_child(nl)
				var kills: int = int(G.meta["seen_enemies"].get(id, 0))
				var kind_txt := {"chase": "近戰追擊", "shooter": "遠程射擊", "dasher": "突進衝撞", "swarm": "成群高速", "flee": "稀有・會逃跑"}
				cell.mouse_entered.connect(func() -> void:
					info.text = ("%s　%s　擊敗 %d 隻" % [d["name"], kind_txt[d["kind"]], kills]) if known else "尚未遭遇")
				g.add_child(cell)
			info.text = "已發現 %d / %d 種妖怪" % [seen, DB.ENEMIES.size()]
		"boss":
			for id in DB.BOSSES:
				var known2: bool = G.meta["seen_enemies"].has(id)
				var d2: Dictionary = DB.BOSSES[id]
				var h := HBoxContainer.new()
				h.add_theme_constant_override("separation", 10)
				var fb := TextureRect.new()
				fb.texture = Fx.tex("Ui/Dialog/FacesetBox.png")
				var f := TextureRect.new()
				f.texture = Fx.tex(d2["face"])
				f.position = Vector2(5, 5)
				if not known2:
					f.modulate = Color(0, 0, 0, 0.85)
				fb.add_child(f)
				h.add_child(fb)
				var v := VBoxContainer.new()
				v.add_child(UiKit.label(d2["name"] if known2 else "？？？", 22, Color(1, 0.85, 0.7), 4))
				v.add_child(UiKit.label(d2["title"] if known2 else "尚未遭遇", 11, Color(0.85, 0.85, 0.9)))
				h.add_child(v)
				body.add_child(h)
			info.text = "中頭目在 4、6 分鐘出現，首領在 8 分鐘出現；無限城每 3 層一隻首領。"
		"wpn":
			for wid in DB.WEAPONS:
				var w: Dictionary = DB.WEAPONS[wid]
				var e: Dictionary = DB.EVOLUTIONS[w["evo"]]
				var hw := HBoxContainer.new()
				hw.add_theme_constant_override("separation", 6)
				hw.add_child(UiKit.icon(UiKit._atlas(w["icon"], int(w["icon_frames"])), 18))
				var wn := UiKit.label(w["name"], 11, Color(1, 0.9, 0.6))
				wn.custom_minimum_size = Vector2(80, 0)
				hw.add_child(wn)
				hw.add_child(UiKit.label("＋" + String(DB.PASSIVES[w["evo_need"]]["name"]) + "　→", 11, Color(0.75, 0.8, 0.9)))
				hw.add_child(UiKit.icon(UiKit._atlas(e["icon"], int(e["icon_frames"])), 18))
				var en := UiKit.label(e["name"], 11, Color(0.6, 0.9, 1.0))
				en.custom_minimum_size = Vector2(96, 0)
				hw.add_child(en)
				body.add_child(hw)
				var dl := UiKit.label("　　" + String(w["desc"][0]) + "　進化後：" + String(e["desc"]), 11, Color(0.7, 0.72, 0.8))
				dl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
				dl.custom_minimum_size = Vector2(570, 0)
				body.add_child(dl)
			info.text = "武器 5 級＋持有對應道具，開寶箱即進化。5 級後可無限升級，每級傷害 +12%。"
		"ach":
			var got := 0
			for id in DB.ACHIEVEMENTS:
				var has: bool = id in G.meta["achievements"]
				if has:
					got += 1
				var a2: Dictionary = DB.ACHIEVEMENTS[id]
				var h2 := HBoxContainer.new()
				h2.add_theme_constant_override("separation", 8)
				var ic2 := UiKit.icon(Fx.tex("Items/Treasure/GoldCup.png" if has else "Items/Treasure/SilverCup.png"), 16)
				if not has:
					ic2.modulate = Color(0.4, 0.4, 0.45)
				h2.add_child(ic2)
				var n := UiKit.label(a2["name"], 11, Color(1, 0.85, 0.4) if has else Color(0.6, 0.6, 0.65))
				n.custom_minimum_size = Vector2(110, 0)
				h2.add_child(n)
				var secret: bool = id == "lucky_cat" and not has
				h2.add_child(UiKit.label("？？？（某個角落藏著小秘密）" if secret else a2["desc"], 11, Color(0.9, 0.9, 0.95) if has else Color(0.6, 0.6, 0.65)))
				body.add_child(h2)
			info.text = "成就 %d / %d" % [got, DB.ACHIEVEMENTS.size()]
		"rec":
			var pt := int(G.meta["play_time"])
			var lines := [
				"遊玩次數：%d" % int(G.meta["runs"]),
				"總遊玩時間：%d 小時 %d 分" % [pt / 3600, (pt / 60) % 60],
				"累計擊敗：%d 隻" % int(G.meta["kills_total"]),
				"最高等級：%d" % int(G.meta["best_level"]),
				"最高連斬：%d" % int(G.meta.get("best_combo", 0)),
				"秘卷：%d / 9" % G.meta["scrolls"].size(),
				"已解鎖角色：%d / %d" % [G.meta["unlocked_chars"].size(), DB.CHAR_ORDER.size()],
			]
			for n2 in [1, 2, 3, 4]:
				if G.is_stage_unlocked(n2):
					var b: float = float(G.meta["best_time"].get(str(n2), 0.0))
					lines.append("%s 最佳存活：%02d:%02d%s" % [DB.STAGES[n2]["name"], int(b) / 60, int(b) % 60, "（已通關）" if ("clear_%d" % n2) in G.meta["cleared"] else ""])
			for n3 in [1, 2, 3, 4]:
				var eb: float = float(G.meta["endless_best"].get(str(n3), 0.0))
				if eb > 0.0:
					lines.append("%s 無盡最佳：%02d:%02d" % [DB.STAGES[n3]["name"], int(eb) / 60, int(eb) % 60])
			if int(G.meta.get("infinite_best", 0)) > 0:
				lines.append("無限城 最高樓層：第 %d 層" % int(G.meta["infinite_best"]))
			if not G.meta["hard_cleared"].is_empty():
				lines.append("修羅難度通關：%d 關" % G.meta["hard_cleared"].size())
			for l in lines:
				body.add_child(UiKit.label(l, 11))
			info.text = "秘卷散落在每張地圖的邊緣地帶，找齊 9 卷會發生好事。"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		G.goto("title")
