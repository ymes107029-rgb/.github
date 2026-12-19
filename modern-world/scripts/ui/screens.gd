class_name Screens
extends CanvasLayer
## 全螢幕介面管理：背包、世界地圖、暫停選單、對話、儲物箱、建造選單。

signal quit_to_menu
signal save_requested(slot: String)
signal load_requested(slot: String)

var level: Level
var stack: Array[Control] = []
var _pause_overlay: ColorRect
var _dlg: Control
var _dlg_active := false
var inv_cat := "全部"
var inv_sel := ""
var _inv_refresh: Callable

func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup(lv: Level) -> void:
	level = lv
	Game.dialogue_requested.connect(_on_dialogue)
	Game.dialogue_closed.connect(_close_dialogue)
	Game.request_menu.connect(_on_request_menu)
	Inventory.changed.connect(_on_inv_changed)
	ItemIcons.build_all(self)

func is_open() -> bool:
	return stack.size() > 0 or _dlg_active

# ---------------- 堆疊管理 ----------------
func _push(c: Control, dim := true) -> void:
	var wrap := Control.new()
	wrap.theme = UIKit.theme()
	UIKit.full_rect(wrap)
	wrap.process_mode = Node.PROCESS_MODE_ALWAYS
	if dim:
		var cr := ColorRect.new()
		cr.color = Color(0, 0, 0, 0.55)
		UIKit.full_rect(cr)
		wrap.add_child(cr)
	wrap.add_child(c)
	if c.has_meta("kind"):
		wrap.set_meta("kind", c.get_meta("kind"))
	add_child(wrap)
	stack.append(wrap)
	if stack.size() == 1:
		Game.ui_open += 1
		Game.set_paused(true)

func _pop() -> void:
	if stack.is_empty():
		return
	var w: Control = stack.pop_back()
	if w.get_meta("kind", "") == "inventory":
		_inv_refresh = Callable()
	w.queue_free()
	if stack.is_empty():
		Game.ui_open = maxi(0, Game.ui_open - 1)
		Game.set_paused(false)
		if _dlg_active:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_all() -> void:
	while not stack.is_empty():
		_pop()

func _center(c: Control) -> CenterContainer:
	var cc := UIKit.center_container()
	cc.add_child(c)
	return cc

func _unhandled_input(event: InputEvent) -> void:
	if level == null or level.loading or not Game.in_game:
		return
	if event.is_action_pressed("pause"):
		if level.builder.active and stack.is_empty() and not _dlg_active:
			level.builder.set_active(false)
		elif not stack.is_empty():
			_pop()
		elif _dlg_active:
			_close_dialogue()
		else:
			open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		if stack.is_empty() and not _dlg_active:
			open_inventory()
		elif stack.size() == 1 and stack[0].has_meta("kind") and stack[0].get_meta("kind") == "inventory":
			_pop()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map"):
		if stack.is_empty() and not _dlg_active:
			open_map()
		elif stack.size() == 1 and stack[0].get_meta("kind", "") == "map":
			_pop()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("build_select") and level.builder.active and stack.is_empty():
		open_build_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("journal"):
		if stack.is_empty() and not _dlg_active:
			open_journal()
		elif stack.size() == 1 and stack[0].get_meta("kind", "") == "journal":
			_pop()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quicksave") and stack.is_empty():
		save_requested.emit("slot1")
		get_viewport().set_input_as_handled()

# ---------------- 暫停選單 ----------------
func open_pause() -> void:
	var p := UIKit.panel(Vector2(380, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UIKit.label("遊戲暫停", 32, UIKit.C_ACCENT, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UIKit.spacer(6))
	v.add_child(UIKit.button("繼續遊戲", func(): close_all(), 22))
	v.add_child(UIKit.button("儲存遊戲", func(): _open_slots("save"), 22))
	v.add_child(UIKit.button("讀取遊戲", func(): _open_slots("load"), 22))
	v.add_child(UIKit.button("設定", func(): _push_wrapped(Panels.settings_panel(func(): _pop())), 22))
	v.add_child(UIKit.button("操作說明", func(): _push_wrapped(Panels.controls_panel(func(): _pop())), 22))
	v.add_child(UIKit.button("回到主選單", func(): close_all(); quit_to_menu.emit(), 22))
	v.add_child(UIKit.button("離開遊戲", func(): get_tree().quit(), 22))
	var c := _center(p)
	c.set_meta("kind", "pause")
	_push(c)

func _push_wrapped(panel: Control) -> void:
	var c := _center(panel)
	_push(c)

func _open_slots(mode: String) -> void:
	var p := Panels.slots_panel(mode, func(slot: String):
		if mode == "save":
			save_requested.emit(slot)
			_pop()
		else:
			close_all()
			load_requested.emit(slot), func(): _pop())
	_push_wrapped(p)

# ---------------- 背包 ----------------
func open_inventory() -> void:
	var root := UIKit.panel(Vector2(1040, 600))
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	root.add_child(outer)
	var head := HBoxContainer.new()
	outer.add_child(head)
	head.add_child(UIKit.label("背包", 30, UIKit.C_ACCENT, true))
	var cap := UIKit.label("", 16, UIKit.C_DIM)
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(cap)
	head.add_child(UIKit.button("整理", func(): Inventory.sort_by_category(), 16))
	head.add_child(UIKit.button("關閉 (Tab)", func(): _pop(), 16))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	outer.add_child(tabs)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var detail := UIKit.panel(Vector2(340, 0))
	detail.add_theme_stylebox_override("panel", UIKit.box(UIKit.C_PANEL2, 12, Color(1, 1, 1, 0.08), 1, 14))
	body.add_child(detail)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	detail.add_child(dv)
	var refresh := func() -> void:
		cap.text = "容量 %d / %d　　持有金錢 $%d　　裝備中：%s" % [Inventory.slots.size(), Inventory.MAX_SLOTS, Game.money, ItemDB.item_name(Inventory.equipped_tool) if Inventory.equipped_tool != "" else "無"]
		for c in tabs.get_children():
			c.queue_free()
		for cat in ["全部"] + ItemDB.CATS:
			var b := UIKit.button(cat, func():
				inv_cat = cat
				_inv_refresh.call(), 14)
			if cat == inv_cat:
				b.add_theme_stylebox_override("normal", UIKit.box(Color(0.3, 0.26, 0.12), 8, UIKit.C_ACCENT, 2, 10))
			tabs.add_child(b)
		for c in grid.get_children():
			c.queue_free()
		var list := Inventory.sorted_slots(inv_cat)
		for s in list:
			grid.add_child(_slot_button(s))
		# 補空格
		var empty := maxi(0, 18 - list.size())
		for i in empty:
			var e := Panel.new()
			e.custom_minimum_size = Vector2(92, 92)
			e.add_theme_stylebox_override("panel", UIKit.box(Color(1, 1, 1, 0.04), 8, Color(1, 1, 1, 0.05), 1, 4))
			grid.add_child(e)
		_fill_detail(dv)
	_inv_refresh = refresh
	var cc := _center(root)
	cc.set_meta("kind", "inventory")
	_push(cc)
	refresh.call()

func _on_inv_changed() -> void:
	if _inv_refresh.is_valid():
		_inv_refresh.call()

func _slot_button(s: Dictionary) -> Control:
	var id: String = s["id"]
	var it := ItemDB.get_item(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(92, 92)
	b.focus_mode = Control.FOCUS_NONE
	var col: Color = it.get("color", Color.WHITE)
	var sel := id == inv_sel
	b.add_theme_stylebox_override("normal", UIKit.box(UIKit.C_PANEL2, 8, col if sel else col.darkened(0.45), 3 if sel else 1, 4))
	b.add_theme_stylebox_override("hover", UIKit.box(Color(0.24, 0.31, 0.42), 8, col, 2, 4))
	b.add_theme_stylebox_override("pressed", UIKit.box(Color(0.24, 0.31, 0.42), 8, col, 3, 4))
	b.tooltip_text = "%s\n%s" % [it["name"], it.get("desc", "")]
	var tr := TextureRect.new()
	tr.texture = ItemIcons.get_icon(id)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_left = 8
	tr.offset_right = -8
	tr.offset_top = 4
	tr.offset_bottom = -20
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tr)
	var nm := UIKit.label(it["name"], 13, UIKit.C_TEXT, false, HORIZONTAL_ALIGNMENT_CENTER)
	nm.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nm.offset_top = -22
	nm.clip_text = true
	b.add_child(nm)
	if s["n"] > 1:
		var cnt := UIKit.label("×%d" % s["n"], 15, UIKit.C_ACCENT, true, HORIZONTAL_ALIGNMENT_RIGHT)
		cnt.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		cnt.offset_left = -50
		cnt.offset_right = -6
		cnt.offset_top = 2
		b.add_child(cnt)
	if Inventory.equipped_tool == id:
		var eq := UIKit.label("裝備", 12, UIKit.C_GOOD, true)
		eq.position = Vector2(6, 2)
		b.add_child(eq)
	b.pressed.connect(func():
		inv_sel = id
		AudioFX.play("ui_click", 0.5)
		_inv_refresh.call())
	return b

func _fill_detail(dv: VBoxContainer) -> void:
	for c in dv.get_children():
		c.queue_free()
	if inv_sel == "" or not Inventory.has_item(inv_sel):
		inv_sel = ""
		dv.add_child(UIKit.label("選擇一個物品查看詳情", 18, UIKit.C_DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
		var col_ids := Inventory.collected_ids()
		var total := 0
		for k in ItemDB.ITEMS:
			if ItemDB.ITEMS[k].get("collect", false):
				total += 1
		dv.add_child(UIKit.spacer(10))
		dv.add_child(UIKit.label("收藏圖鑑：%d / %d" % [col_ids.size(), total], 17, UIKit.C_ACCENT2))
		for k in ItemDB.ITEMS:
			if ItemDB.ITEMS[k].get("collect", false):
				var got: bool = k in col_ids
				dv.add_child(UIKit.label(("✔ " if got else "？ ") + (ItemDB.ITEMS[k]["name"] if got else "尚未發現"), 15, UIKit.C_GOOD if got else UIKit.C_DIM))
		return
	var it := ItemDB.get_item(inv_sel)
	var n := Inventory.count(inv_sel)
	var tr := TextureRect.new()
	tr.texture = ItemIcons.get_icon(inv_sel)
	tr.custom_minimum_size = Vector2(120, 120)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dv.add_child(tr)
	dv.add_child(UIKit.label(it["name"], 26, it.get("color", Color.WHITE).lightened(0.3), true, HORIZONTAL_ALIGNMENT_CENTER))
	dv.add_child(UIKit.label("%s　　數量 ×%d　　堆疊上限 %d" % [it["cat"], n, it.get("stack", 1)], 14, UIKit.C_DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
	var d := UIKit.label(it.get("desc", ""), 16, UIKit.C_TEXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 300
	dv.add_child(d)
	var info := ""
	if it.has("hunger"): info += "飽食 +%d　" % it["hunger"]
	if it.has("heal"): info += "生命 +%d　" % it["heal"]
	if it.has("value"): info += "價值 $%d" % it["value"]
	if info != "":
		dv.add_child(UIKit.label(info, 15, UIKit.C_GOOD))
	var bt := ItemDB.use_text(inv_sel)
	if bt != "":
		var eq := Inventory.equipped_tool == inv_sel
		dv.add_child(UIKit.button("卸下" if eq and it.has("tool") else bt, func():
			Inventory.use(inv_sel)
			if not Inventory.has_item(inv_sel):
				inv_sel = ""
			_inv_refresh.call(), 18))
	if inv_sel == "log":
		dv.add_child(UIKit.button("鋸成木板（1 原木 → 2 木板）", func():
			if Inventory.remove("log", 1):
				Inventory.add("plank", 2, true)
				AudioFX.play("build")
				Game.notify("加工：原木 ×1 → 木板 ×2")
			_inv_refresh.call(), 16))
	if inv_sel == "stone":
		dv.add_child(UIKit.button("敲製磚塊（2 石頭 → 1 磚）", func():
			if Inventory.has_item("stone", 2) and Inventory.remove("stone", 2):
				Inventory.add("brick", 1, true)
				AudioFX.play("build")
				Game.notify("加工：石頭 ×2 → 磚 ×1")
			_inv_refresh.call(), 16))
	if not it.get("quest", false):
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		hb.add_child(UIKit.button("丟棄 1", func():
			Inventory.drop(inv_sel, 1), 16))
		if n > 1:
			hb.add_child(UIKit.button("全部丟棄", func():
				Inventory.drop(inv_sel, n), 16))
		dv.add_child(hb)
	else:
		dv.add_child(UIKit.label("（任務道具無法丟棄）", 14, UIKit.C_DIM))

# ---------------- 世界地圖 ----------------
func open_map() -> void:
	var m := WorldMapView.new()
	m.level = level
	m.set_meta("kind", "map")
	var p := UIKit.panel()
	var v := VBoxContainer.new()
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_child(UIKit.label("世界地圖", 28, UIKit.C_ACCENT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	h.add_child(UIKit.label("已探索地點 %d / %d　已造訪區域 %d / 6" % [Game.discovered_ids.filter(func(x): return not x.begins_with("seen_")).size(), Game.world_data.discoveries.size(), Game.visited_regions.size()], 16, UIKit.C_DIM))
	h.add_child(UIKit.spacer(0, 20))
	h.add_child(UIKit.button("關閉 (M)", func(): _pop(), 16))
	v.add_child(h)
	m.custom_minimum_size = Vector2(760, 700)
	v.add_child(m)
	var c := _center(p)
	c.set_meta("kind", "map")
	_push(c)

# ---------------- 對話 ----------------
func _on_dialogue(speaker: String, text: String, options: Array) -> void:
	if _dlg:
		_dlg.queue_free()
	var wrap := Control.new()
	wrap.theme = UIKit.theme()
	UIKit.full_rect(wrap)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := UIKit.panel(Vector2(900, 0))
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.offset_left = -450
	p.offset_right = 450
	p.offset_top = -280
	p.offset_bottom = -40
	wrap.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UIKit.label(speaker, 24, UIKit.C_ACCENT, true))
	var t := UIKit.label(text, 20, UIKit.C_TEXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(860, 60)
	v.add_child(t)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	for o in options:
		var act: Callable = o["action"]
		hb.add_child(UIKit.button(o["label"], act, 19, 140))
	v.add_child(hb)
	wrap.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(wrap)
	_dlg = wrap
	if not _dlg_active:
		_dlg_active = true
		Game.ui_open += 1
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _close_dialogue() -> void:
	if _dlg:
		_dlg.queue_free()
		_dlg = null
	if _dlg_active:
		_dlg_active = false
		Game.ui_open = maxi(0, Game.ui_open - 1)
		if stack.is_empty():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# 通知 NPC 結束
	for n in get_tree().get_nodes_in_group("npc_marker"):
		if n.talking:
			n.talking = false

# ---------------- 其他選單 ----------------
func _on_request_menu(name: String) -> void:
	if name.begins_with("chest:"):
		var id := int(name.substr(6))
		var ch := instance_from_id(id) as StorageChest
		if ch:
			open_chest(ch)

func open_chest(ch: StorageChest) -> void:
	var p := UIKit.panel(Vector2(820, 520))
	var v := VBoxContainer.new()
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_child(UIKit.label("儲物箱", 28, UIKit.C_ACCENT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	h.add_child(UIKit.button("關閉", func(): _pop(), 16))
	v.add_child(h)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 20)
	v.add_child(cols)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for col in [left, right]:
		col.custom_minimum_size = Vector2(380, 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	cols.add_child(right)
	var refresh: Callable
	refresh = func():
		for c in left.get_children(): c.queue_free()
		for c in right.get_children(): c.queue_free()
		left.add_child(UIKit.label("背包（點擊存入）", 18, UIKit.C_ACCENT2, true))
		right.add_child(UIKit.label("箱內（點擊取出）", 18, UIKit.C_ACCENT2, true))
		var ls := ScrollContainer.new()
		ls.custom_minimum_size = Vector2(380, 380)
		var lv := VBoxContainer.new()
		ls.add_child(lv)
		left.add_child(ls)
		for s in Inventory.slots:
			var sid: String = s["id"]
			if ItemDB.get_item(sid).get("quest", false):
				continue
			lv.add_child(UIKit.button("%s ×%d" % [ItemDB.item_name(sid), s["n"]], func():
				ch.deposit(sid, Input.is_key_pressed(KEY_SHIFT) and Inventory.count(sid) or 1)
				refresh.call(), 16))
		var rs := ScrollContainer.new()
		rs.custom_minimum_size = Vector2(380, 380)
		var rv := VBoxContainer.new()
		rs.add_child(rv)
		right.add_child(rs)
		for k in ch.items:
			var kid: String = k
			rv.add_child(UIKit.button("%s ×%d" % [ItemDB.item_name(kid), ch.items[k]], func():
				ch.withdraw(kid, ch.items.get(kid, 1) if Input.is_key_pressed(KEY_SHIFT) else 1)
				refresh.call(), 16))
	v.add_child(UIKit.label("點擊一次移動 1 個；按住 Shift 點擊移動全部。", 14, UIKit.C_DIM))
	refresh.call()
	_push(_center(p))

func open_build_menu() -> void:
	var b := level.builder
	var p := UIKit.panel(Vector2(900, 560))
	var v := VBoxContainer.new()
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_child(UIKit.label("建造選單", 28, UIKit.C_ACCENT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	h.add_child(UIKit.button("關閉", func(): _pop(), 16))
	v.add_child(h)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(860, 460)
	v.add_child(sc)
	var gv := VBoxContainer.new()
	sc.add_child(gv)
	for cat in BuildSystem.CATS:
		gv.add_child(UIKit.label(cat, 18, UIKit.C_ACCENT2, true))
		var g := GridContainer.new()
		g.columns = 3
		for id in BuildSystem.ORDER:
			if BuildSystem.PIECES[id]["cat"] != cat:
				continue
			var def: Dictionary = BuildSystem.PIECES[id]
			var bt := UIKit.button("%s\n%s" % [def["name"], b.cost_text(id)], func():
				b.select(id)
				b.set_active(true)
				_pop(), 15, 280)
			bt.disabled = false
			g.add_child(bt)
		gv.add_child(g)
	_push(_center(p))

# ---------------- 任務日誌 ----------------
func open_journal() -> void:
	var p := UIKit.panel(Vector2(860, 560))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_child(UIKit.label("任務日誌", 28, UIKit.C_ACCENT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	h.add_child(UIKit.button("關閉 (J)", func(): _pop(), 16))
	v.add_child(h)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(820, 470)
	v.add_child(sc)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	sc.add_child(lv)
	var act := Quests.active_ids()
	lv.add_child(UIKit.label("進行中（%d）" % act.size(), 18, UIKit.C_ACCENT2, true))
	if act.is_empty():
		lv.add_child(UIKit.label("沒有進行中的任務，去和居民聊聊吧。", 16, UIKit.C_DIM))
	for id in act:
		var q := QuestDB.get_q(id)
		var row := HBoxContainer.new()
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(UIKit.label("[%s] %s" % [q.get("category", ""), q["name"]], 18, UIKit.C_TEXT, true))
		var dl := UIKit.label("%s\n進度：%s" % [q["desc"], Quests.progress_text(id)], 15, UIKit.C_DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size.x = 600
		tv.add_child(dl)
		row.add_child(tv)
		var tracked: bool = Quests.tracked == id
		row.add_child(UIKit.button("追蹤中" if tracked else "追蹤", func():
			Quests.tracked = id
			Quests.changed.emit()
			_pop()
			open_journal(), 16, 100))
		lv.add_child(row)
	var done := Quests.done_ids()
	lv.add_child(UIKit.label("已完成（%d）" % done.size(), 18, UIKit.C_GOOD, true))
	for id in done:
		lv.add_child(UIKit.label("✔ " + QuestDB.get_q(id)["name"], 16, UIKit.C_DIM))
	var c := _center(p)
	c.set_meta("kind", "journal")
	_push(c)
