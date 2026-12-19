extends Screen
## 建造選單：房屋、農地、家具清單與編輯模式

var tab := 0
var content: VBoxContainer

func build() -> void:
	frame("建造與裝飾", Vector2(1000, 620))
	_draw()

func _draw() -> void:
	KitClear.run(body)
	body.add_child(tab_bar(["室內家具", "戶外裝飾", "房屋與農地", "編輯模式"], tab, func(i):
		tab = i
		_draw()))
	content = UIKit.vbox(6)
	body.add_child(UIKit.scroll(content, 450))
	match tab:
		0: _list(true)
		1: _list(false)
		2: _status()
		3: _edit()

func _list(indoor: bool) -> void:
	var any := false
	var seen := {}
	for s in InventoryManager.slots:
		if s == null or seen.has(s.id): continue
		var it := Data.item(s.id)
		if it.get("use", "") != "place": continue
		var d := BuildingManager.fdef(it.furn)
		if d.indoor != indoor: continue
		seen[s.id] = true
		any = true
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 4))
		var h := UIKit.hbox(10)
		h.add_child(UIKit.icon(Data.icon(s.id), 44))
		var v := UIKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UIKit.label("%s ×%d" % [it.name, InventoryManager.count(s.id)], 20))
		v.add_child(UIKit.label("佔地 %d×%d　%s" % [d.w, d.h, {"floor": "地面家具", "wall": "牆面掛飾", "rug": "地毯", "out": "戶外", "tile": "地面鋪設"}.get(d.mode, "")], 14, UITheme.INK_SOFT))
		h.add_child(v)
		var id: String = s.id
		var b := UIKit.button("擺放", func():
			UI.close(self)
			BuildingManager.begin_place(id), Vector2(100, 40))
		var main = GameManager.main
		b.disabled = (indoor and not (main.in_interior and main.interior.is_house)) or (not indoor and main.in_interior)
		h.add_child(b)
		p.add_child(h)
		content.add_child(p)
	if not any:
		content.add_child(UIKit.label("背包裡沒有這類家具。到阿福木工坊購買後就能擺放。", 20, UITheme.INK_SOFT))
	content.add_child(UIKit.label("提示：必須人在家裡才能擺放室內家具；室外裝飾只能放在農場、村莊與牧場。", 15, UITheme.INK_SOFT))

func _status() -> void:
	var t = Data.house_tiers[GameManager.house_tier]
	var d := BuildingManager.dims()
	content.add_child(UIKit.label("目前房屋：%s　室內 %d×%d" % [t.name, d.x, d.y], 22))
	var fr = Data.farm_levels[GameManager.farm_level]
	content.add_child(UIKit.label("農地等級：%d　可耕範圍 %d×%d 格" % [GameManager.farm_level, fr[2] - fr[0] + 1, fr[3] - fr[1] + 1], 22))
	content.add_child(UIKit.label("房屋升級、室內擴建與農地擴建，請到阿福木工坊購買。", 16, UITheme.INK_SOFT))
	content.add_child(UIKit.spacer(0, 6))
	content.add_child(UIKit.label("壁紙：", 18))
	var h := HFlowContainer.new()
	for i in Data.wallpapers.size():
		var b := UIKit.button(Data.wallpapers[i][1], func():
			if GameManager.main.in_interior: BuildingManager.apply_wallpaper(i), Vector2(0, 36), 15)
		b.disabled = not (GameManager.main.in_interior and GameManager.main.interior.is_house)
		h.add_child(b)
	content.add_child(h)
	content.add_child(UIKit.label("地板：", 18))
	var h2 := HFlowContainer.new()
	for i in Data.floors.size():
		var b := UIKit.button(Data.floors[i][1], func():
			if GameManager.main.in_interior: BuildingManager.apply_floor(i), Vector2(0, 36), 15)
		b.disabled = not (GameManager.main.in_interior and GameManager.main.interior.is_house)
		h2.add_child(b)
	content.add_child(h2)
	content.add_child(UIKit.label("（在自己家裡可以免費切換已擁有款式之外的預覽；購買後才會永久使用。）", 13, UITheme.INK_SOFT))

func _edit() -> void:
	var l := UIKit.label("編輯模式：\n• 左鍵點家具＝撿起並重新擺放\n• X 鍵＝收回背包\n• R 鍵＝翻轉方向\n• Esc 或再按 B＝離開編輯模式", 20)
	content.add_child(l)
	content.add_child(UIKit.button("進入編輯模式", func():
		UI.close(self)
		BuildingManager.toggle_edit(), Vector2(240, 48), 20))
