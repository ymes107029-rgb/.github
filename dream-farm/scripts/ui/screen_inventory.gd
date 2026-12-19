extends Screen
## 背包：分類、整理、收藏、使用、快捷列配置

var cat_filter := "all"
var sel := -1
var move_from := -1
var grid: GridContainer
var detail: VBoxContainer

func build() -> void:
	frame("背包", Vector2(1080, 620))
	var main_row := UIKit.hbox(12)
	main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(main_row)
	var left := UIKit.vbox(6)
	left.custom_minimum_size = Vector2(660, 0)
	main_row.add_child(left)
	var cats := ["all"] + Data.cats.keys()
	var names := ["全部"]
	for k in Data.cats.keys(): names.append(Data.cats[k])
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 2)
	row.add_theme_constant_override("v_separation", 2)
	for i in cats.size():
		var b := Button.new()
		b.text = names[i]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 15)
		var act: bool = cats[i] == cat_filter
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, UITheme.tab_box(act))
		var key: String = cats[i]
		b.pressed.connect(func():
			cat_filter = key
			sel = -1
			move_from = -1
			_rebuild())
		row.add_child(b)
	left.add_child(row)
	grid = GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	left.add_child(grid)
	var hb := UIKit.hbox(8)
	hb.add_child(UIKit.button("整理背包", func():
		InventoryManager.sort_items()
		_rebuild(), Vector2(130, 40)))
	hb.add_child(UIKit.button("移動物品", func():
		if sel >= 0 and InventoryManager.slots[sel] != null:
			move_from = sel
			GameManager.say("再點選目標格子即可交換位置。", "info"), Vector2(130, 40)))
	var tip := UIKit.label("前 10 格是快捷列。右鍵 = 收藏。", 15, UITheme.INK_SOFT)
	hb.add_child(tip)
	left.add_child(hb)
	detail = UIKit.vbox(8)
	detail.custom_minimum_size = Vector2(340, 0)
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UITheme.dark_panel())
	dp.add_child(detail)
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_row.add_child(dp)
	InventoryManager.changed.connect(_rebuild_deferred) if not InventoryManager.changed.is_connected(_rebuild_deferred) else null
	_rebuild()

func _exit_tree() -> void:
	if InventoryManager.changed.is_connected(_rebuild_deferred):
		InventoryManager.changed.disconnect(_rebuild_deferred)

func _rebuild_deferred() -> void:
	call_deferred("_rebuild")

func _rebuild() -> void:
	if grid == null or not is_instance_valid(grid): return
	KitClear.run(grid)
	for i in InventoryManager.SLOTS:
		var s = InventoryManager.slots[i]
		var show := true
		if cat_filter != "all":
			show = s != null and Data.item(s.id).get("cat", "") == cat_filter
		var sl := UIKit.slot("" if (s == null or not show) else s.id, 0 if (s == null or not show) else s.n, i == sel, 62)
		if s != null and show and InventoryManager.favorites.has(s.id):
			var st := UIKit.icon(Data.ui_icon("star"), 16)
			st.position = Vector2(4, 4)
			sl.add_child(st)
		if i < InventoryManager.HOTBAR:
			var k := UIKit.label(str((i + 1) % 10), 12, Color("a8783c"))
			k.position = Vector2(48, 2)
			sl.add_child(k)
		var idx := i
		sl.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed:
				if ev.button_index == MOUSE_BUTTON_LEFT:
					_click(idx, ev.double_click)
				elif ev.button_index == MOUSE_BUTTON_RIGHT:
					var ss = InventoryManager.slots[idx]
					if ss != null: InventoryManager.toggle_fav(ss.id))
		grid.add_child(sl)
	_detail()

func _click(i: int, dbl: bool) -> void:
	if move_from >= 0:
		if i != move_from:
			InventoryManager.swap(move_from, i)
		move_from = -1
		sel = i
		return
	sel = i
	_rebuild()
	if dbl: _use()

func _detail() -> void:
	KitClear.run(detail)
	var s = InventoryManager.slots[sel] if sel >= 0 else null
	if s == null:
		detail.add_child(UIKit.label("選擇一個物品查看詳情", 18, Color("e8d8b0")))
		var tl := UIKit.vbox(2)
		detail.add_child(UIKit.spacer(0, 10))
		detail.add_child(UIKit.label("工具狀態", 18, Color("ffe9a8")))
		for t in Data.tools:
			var lv: int = GameManager.tool_level[t.id]
			var row := UIKit.hbox(6)
			row.add_child(UIKit.icon(Data.icon("tool_%s_%d" % [t.id, lv]), 28))
			var l := UIKit.label("%s  %d/%d" % [GameManager.tool_name(t.id), GameManager.tool_dur.get(t.id, 0), GameManager.max_dur(t.id)], 15, Color("f6e7c1"))
			row.add_child(l)
			detail.add_child(row)
		return
	var it: Dictionary = Data.item(s.id)
	var head := UIKit.hbox(10)
	head.add_child(UIKit.icon(Data.icon(s.id), 56))
	var v := UIKit.vbox(0)
	var nm := UIKit.label(it.name, 24, Color("fff2cf"))
	v.add_child(nm)
	v.add_child(UIKit.label(Data.cats.get(it.cat, ""), 15, Color("e8d8b0")))
	head.add_child(v)
	detail.add_child(head)
	var d := UIKit.label(it.desc, 16, Color("f6e7c1"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(300, 0)
	detail.add_child(d)
	if s.has("n"):
		detail.add_child(UIKit.label("數量：%d" % s.n, 16, Color("f6e7c1")))
	if int(it.get("price", 0)) > 0 and Data.is_sellable(s.id):
		detail.add_child(UIKit.label("售價：%d 金幣" % Data.sell_price(s.id), 16, Color("ffd36a")))
	if it.has("energy"):
		detail.add_child(UIKit.label("恢復體力：%d" % int(it.energy), 16, Color("b8f09a")))
	if it.get("cat", "") == "seed":
		var cd: Dictionary = Data.crops[it.crop]
		var ss := []
		for x in cd.seasons: ss.append(Data.season_names[x])
		detail.add_child(UIKit.label("適合季節：%s　成熟：%d 天%s" % ["、".join(ss), cd.days, ("　可重複收成" if cd.regrow > 0 else "")], 15, Color("b8f09a")))
	if it.get("cat", "") == "tool":
		detail.add_child(UIKit.label("等級：%s　耐久 %d/%d" % [Data.tool_levels[GameManager.tool_level[it.tool]], GameManager.tool_dur.get(it.tool, 0), GameManager.max_dur(it.tool)], 15, Color("b8f09a")))
	detail.add_child(UIKit.spacer(0, 6, true))
	var use: String = it.get("use", "")
	var btns := UIKit.hbox(6)
	var label_map := {"eat": "食用", "place": "擺放", "plant": "拿在手上", "tool": "拿在手上", "wallpaper": "套用", "floor": "套用"}
	if label_map.has(use):
		btns.add_child(UIKit.button(label_map[use], _use, Vector2(110, 40)))
	btns.add_child(UIKit.button("取消收藏" if InventoryManager.favorites.has(s.id) else "收藏", func():
		InventoryManager.toggle_fav(s.id), Vector2(110, 40)))
	detail.add_child(btns)
	if sel >= InventoryManager.HOTBAR:
		detail.add_child(UIKit.button("移到快捷列", func():
			for j in InventoryManager.HOTBAR:
				if InventoryManager.slots[j] == null:
					InventoryManager.swap(sel, j); sel = j; return
			InventoryManager.swap(sel, InventoryManager.selected)
			sel = InventoryManager.selected, Vector2(230, 40)))

func _use() -> void:
	if sel < 0: return
	var s = InventoryManager.slots[sel]
	if s == null: return
	var it: Dictionary = Data.item(s.id)
	match it.get("use", ""):
		"eat":
			if GameManager.energy >= GameManager.MAX_ENERGY:
				GameManager.say("現在不餓。", "info"); return
			GameManager.add_energy(int(it.get("energy", 10)))
			InventoryManager.remove_at(sel, 1)
			AudioManager.sfx("eat")
		"place":
			UI.close(self)
			BuildingManager.begin_place(s.id)
		"wallpaper", "floor":
			if GameManager.main.in_interior and GameManager.main.interior.id == "house":
				if it.use == "wallpaper": BuildingManager.apply_wallpaper(int(it.idx))
				else: BuildingManager.apply_floor(int(it.idx))
				InventoryManager.remove_at(sel, 1)
				AudioManager.sfx("build")
				GameManager.say("已更換。", "good")
			else:
				GameManager.say("要在自己家裡才能更換。", "info")
		"plant", "tool":
			if sel >= InventoryManager.HOTBAR:
				InventoryManager.swap(sel, InventoryManager.selected)
			else:
				InventoryManager.select(sel)
			UI.close(self)
		_:
			pass
