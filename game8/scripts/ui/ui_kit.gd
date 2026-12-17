class_name UiKit
extends RefCounted
## 介面共用元件。

const TB := preload("res://scripts/ui/theme_builder.gd")


static func label(text: String, size: int = 11, color: Color = Color(1, 0.96, 0.88), outline: int = 3) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.1))
		l.add_theme_constant_override("outline_size", outline)
	return l


static func button(text: String, cb: Callable, min_w: float = 120.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 22)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void:
		Snd.play("ui_ok")
		cb.call())
	b.mouse_entered.connect(func() -> void:
		Snd.play("ui_move", -8.0)
		b.grab_focus())
	b.focus_entered.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.06, 1.06), 0.08)
		tw.tween_property(b, "scale", Vector2(1.0, 1.0), 0.1))
	return b


static func panel(idx: int = 2, pad: Vector4 = Vector4(12, 10, 12, 10)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", TB.np(idx, 5, pad))
	return p


static func dim(parent: Control, a: float = 0.6) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.04, 0.02, 0.06, a)
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func icon(t: Texture2D, size: float = 16.0) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = t
	tr.custom_minimum_size = Vector2(size, size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return tr


static func pop_in(c: Control, delay: float = 0.0) -> void:
	c.modulate.a = 0.0
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.85, 0.85)
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.18).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 武器 / 被動 / 進化的圖示與名稱。
static func upgrade_info(o: Dictionary, run: Node) -> Dictionary:
	var t: String = o["type"]
	var id: String = o["id"]
	match t:
		"weapon":
			var d: Dictionary = DB.WEAPONS[id]
			var lv: int = o["lvl"]
			var nm: String = d["name"]
			var ic := _atlas(d["icon"], int(d["icon_frames"]))
			if bool(o.get("evo", false)):
				var ed: Dictionary = DB.EVOLUTIONS[d["evo"]]
				nm = ed["name"]
				ic = _atlas(ed["icon"], int(ed["icon_frames"]))
			var desc: String
			if lv <= 5:
				desc = d["desc"][lv - 1]
			else:
				# 超越強化：等級沒有上限
				desc = "超越強化：此武器傷害 +12%%（目前 +%d%%）。" % [(lv - 5) * 12]
				if (lv - 5) % 3 == 0:
					desc += "冷卻 -5%。"
			return {"name": nm, "icon": ic, "tag": "新武器！" if lv == 1 else "Lv %d → %d" % [lv - 1, lv],
				"desc": desc, "color": Color(0.55, 0.85, 1.0) if lv <= 5 else Color(0.75, 0.7, 1.0), "kind": "忍術" if lv <= 5 else "超越強化"}
		"passive":
			var p: Dictionary = DB.PASSIVES[id]
			var lv2: int = o["lvl"]
			var over := lv2 > int(p["max"])
			return {"name": p["name"], "icon": Fx.tex(p["icon"]), "tag": "新道具！" if lv2 == 1 else "Lv %d → %d" % [lv2 - 1, lv2],
				"desc": String(p["over"]) if over else String(p["desc"]), "color": Color(0.6, 1.0, 0.6) if not over else Color(0.75, 0.7, 1.0),
				"kind": "道具" if not over else "超越強化"}
		"evo":
			var e: Dictionary = DB.EVOLUTIONS[DB.WEAPONS[id]["evo"]]
			return {"name": e["name"], "icon": _atlas(e["icon"], int(e["icon_frames"])), "tag": "進化！", "desc": e["desc"],
				"color": Color(1.0, 0.8, 0.3), "kind": "奧義忍術"}
		"heal":
			return {"name": "熱騰騰的拉麵", "icon": Fx.tex("Items/Food/Noodle.png"), "tag": "回復", "desc": "回復 40 點生命。", "color": Color(1, 0.6, 0.6), "kind": "料理"}
		_:
			return {"name": "錢袋", "icon": Fx.tex("Items/Treasure/GoldCoin.png"), "tag": "金幣", "desc": "獲得 40 金幣。", "color": Color(1, 0.85, 0.4), "kind": "財寶"}


static func _atlas(path: String, frames: int) -> Texture2D:
	var t := Fx.tex(path)
	if frames <= 1:
		return t
	var a := AtlasTexture.new()
	a.atlas = t
	a.region = Rect2(0, 0, t.get_width() / frames, t.get_height())
	return a
