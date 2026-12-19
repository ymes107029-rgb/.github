extends Screen
## 動物管理：狀態、好感度、改名、飼料與水槽

var content: VBoxContainer
var tab := 0

func build() -> void:
	frame("動物管理", Vector2(1000, 620))
	_draw()

func _draw() -> void:
	KitClear.run(body)
	body.add_child(tab_bar(["農場動物", "寵物", "牧場設施"], tab, func(i):
		tab = i
		_draw()))
	content = UIKit.vbox(6)
	body.add_child(UIKit.scroll(content, 440))
	if tab == 0: _animals()
	elif tab == 1: _pets()
	else: _facilities()

func _row(d: Dictionary, pet: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 4))
	var h := UIKit.hbox(10)
	h.add_child(UIKit.icon(AnimalManager.species_icon(d.sp), 64))
	var v := UIKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm: String = Data.pets[d.sp].name if pet else Data.animals[d.sp].name
	v.add_child(UIKit.label("%s（%s）" % [d.name, nm], 20))
	var hr := UIKit.hbox(6)
	hr.add_child(UIKit.label("好感度", 14, UITheme.INK_SOFT))
	hr.add_child(UIKit.hearts_row(AnimalManager.hearts(d), 5, 16))
	v.add_child(hr)
	if not pet:
		var st := "今天已餵食" if d.fed else "尚未手動餵食（食槽有飼料也會自動吃）"
		v.add_child(UIKit.label("%s　%s" % [st, "　◆ 產物可收集" if d.prod else ""], 14, UITheme.INK_SOFT))
	h.add_child(v)
	h.add_child(UIKit.button("改名", func(): UI.prompt_name(d), Vector2(80, 36), 16))
	h.add_child(UIKit.button("送走", func():
		UI.confirm("確定要送走 %s 嗎？" % d.name, func():
			AnimalManager.release(d)
			_draw()), Vector2(80, 36), 16))
	p.add_child(h)
	return p

func _animals() -> void:
	if AnimalManager.farm_animals.is_empty():
		content.add_child(UIKit.label("還沒有養動物。到老王的牧場商店看看吧！", 20, UITheme.INK_SOFT))
	for d in AnimalManager.farm_animals:
		content.add_child(_row(d, false))

func _pets() -> void:
	if AnimalManager.pets.is_empty():
		content.add_child(UIKit.label("還沒有寵物。到老王的商店領養一隻貓或狗吧！", 20, UITheme.INK_SOFT))
	for d in AnimalManager.pets:
		content.add_child(_row(d, true))

func _facilities() -> void:
	for z in ["coop", "barn", "sheep", "pond"]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 6))
		var v := UIKit.vbox(2)
		var t: Dictionary = AnimalManager.troughs[z]
		v.add_child(UIKit.label("%s　容量 %d/%d" % [AnimalManager.ZONE_NAMES[z], AnimalManager.count_home(z), AnimalManager.housing_cap(z)], 20))
		var hb := UIKit.hbox(14)
		hb.add_child(UIKit.label("食槽 %d/6" % t.feed, 16))
		hb.add_child(UIKit.label("水槽 %d/6" % t.water, 16))
		v.add_child(hb)
		p.add_child(v)
		content.add_child(p)
	content.add_child(UIKit.label("提示：在食槽前按 E 放入飼料，水槽前按 E 用水壺加水；動物每天會自動取用。", 15, UITheme.INK_SOFT))
