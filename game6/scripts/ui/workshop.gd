extends Control
## 調音工坊：用音晶升級能力、購買角色與音符造型。

var _list: VBoxContainer
var _money: Label
var _msg: Label
var _hero: Hero
var _t := 0.0


func _ready() -> void:
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := CityBG.new()
	bg.sky_top = Color("140c22")
	bg.sky_bottom = Color("4a2a3a")
	bg.accent = Color("ffb35c")
	bg.light = 0.6
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.08, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_hero = Hero.new()
	_hero.position = Vector2(1100, 600)
	_hero.scale = Vector2(1.6, 1.6)
	add_child(_hero)
	var title := UI.label("調音工坊", 40, Color("ffd35b"))
	title.position = Vector2(40, 20)
	add_child(title)
	_money = UI.label("", 24, Color("8fd3ff"))
	_money.position = Vector2(40, 74)
	add_child(_money)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(40, 116)
	scroll.size = Vector2(860, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(840, 0)
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_msg = UI.label("", 20, Color("ffe9a8"))
	_msg.position = Vector2(40, 644)
	add_child(_msg)
	var back := UI.button("返回城市地圖", func():
		Game.save_slot()
		Game.goto("res://scenes/map.tscn"), 240)
	back.position = Vector2(1000, 650)
	add_child(back)
	_rebuild()
	UI.stagger_in(_list, 0.0, 0.03)
	Audio.play_music("workshop")


func _rebuild(focus_key := "") -> void:
	for c in _list.get_children():
		c.queue_free()
	_money.text = "持有音晶：%d　　（完成歌曲即可獲得）" % Game.data.get("crystals", 0)
	_hero.skin = Game.data.get("skin", "xiaolu")
	var focus_btn: Button = null
	_list.add_child(UI.label("— 能力升級 —", 22, Color("ffd35b")))
	for key in Game.UPGRADES.keys():
		var u: Dictionary = Game.UPGRADES[key]
		var lv := Game.up_level(key)
		var mx: int = u["costs"].size()
		var cost := Game.upgrade_cost(key)
		var txt := "%s　Lv %d/%d　—　%s" % [u["name"], lv, mx, u["desc"]]
		var b_txt := "已滿級" if cost < 0 else "升級（%d 音晶）" % cost
		var b := _row(txt, b_txt, func():
			if Game.buy_upgrade(key):
				Audio.play("buy")
				_msg.text = "%s 升到 Lv %d！" % [u["name"], Game.up_level(key)]
			else:
				Audio.play("deny")
				_msg.text = "音晶不足。"
			_rebuild(key))
		b.disabled = cost < 0
		if key == focus_key or focus_btn == null:
			focus_btn = b if (key == focus_key or focus_key == "") else focus_btn
	_list.add_child(UI.label("— 角色造型 —", 22, Color("ffd35b")))
	for id in Game.SKINS.keys():
		var s: Dictionary = Game.SKINS[id]
		var owned := Game.owns_skin(id)
		var equipped: bool = Game.data.get("skin", "") == id
		var b_txt := "使用中" if equipped else ("換上" if owned else ("隱藏條件" if s["cost"] < 0 else "購買（%d）" % s["cost"]))
		var desc: String = s["desc"] if (owned or s["cost"] >= 0) else "？？？（似乎跟標題畫面的月亮有關）"
		var b := _row("%s　—　%s" % [s["name"] if (owned or s["cost"] >= 0) else "？？？", desc], b_txt, func():
			if Game.owns_skin(id):
				Game.data["skin"] = id
				Game.save_slot()
				Audio.play("click")
				if id == "dongdong":
					Audio.play("meow")
			elif Game.buy_skin(id):
				Audio.play("buy")
				Game.data["skin"] = id
				Game.save_slot()
			else:
				Audio.play("deny")
				_msg.text = "音晶不足。" if s["cost"] >= 0 else "還沒有找到牠……"
			_rebuild("skin_" + id))
		b.disabled = equipped
		if focus_key == "skin_" + id:
			focus_btn = b
	_list.add_child(UI.label("— 音符造型 —", 22, Color("ffd35b")))
	for id in Game.NOTE_SKINS.keys():
		var s: Dictionary = Game.NOTE_SKINS[id]
		var owned := Game.owns_note_skin(id)
		var equipped: bool = Game.data.get("note_skin", "") == id
		var b_txt := "使用中" if equipped else ("換上" if owned else ("隱藏條件" if s["cost"] < 0 else "購買（%d）" % s["cost"]))
		var b := _row(s["name"] if (owned or s["cost"] >= 0) else "？？？", b_txt, func():
			if Game.owns_note_skin(id):
				Game.data["note_skin"] = id
				Game.save_slot()
				Audio.play("click")
			elif Game.buy_skin(id, true):
				Audio.play("buy")
				Game.data["note_skin"] = id
				Game.save_slot()
			else:
				Audio.play("deny")
				_msg.text = "音晶不足。" if s["cost"] >= 0 else "還沒有找到牠……"
			_rebuild("note_" + id))
		b.disabled = equipped
		if focus_key == "note_" + id:
			focus_btn = b
	if focus_btn:
		focus_btn.grab_focus.call_deferred()


func _row(text: String, btn_text: String, cb: Callable) -> Button:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var l := UI.label(text, 19)
	l.custom_minimum_size = Vector2(580, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(l)
	var b := UI.button(btn_text, cb, 230, 18)
	b.custom_minimum_size.y = 42
	hb.add_child(b)
	_list.add_child(hb)
	return b


func _process(delta: float) -> void:
	_t += delta
	_hero.beat_phase = fmod(_t * 1.6, 1.0)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		Game.save_slot()
		Game.goto("res://scenes/map.tscn")
