extends Screen
## 收藏圖鑑：魚、珍藏品、料理、作物

var tab := 0
var content: Control

func build() -> void:
	frame("收藏圖鑑", Vector2(1000, 620))
	_draw()

func _draw() -> void:
	KitClear.run(body)
	body.add_child(tab_bar(["魚類圖鑑", "珍藏品", "料理", "作物"], tab, func(i):
		tab = i
		_draw()))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	content = g
	body.add_child(UIKit.scroll(g, 440))
	match tab:
		0: _fish()
		1: _collect()
		2: _food()
		3: _crops()

func _card(icon_id: String, name: String, sub: String, have: bool, tex: Texture2D = null) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(228, 86)
	p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 4))
	var h := UIKit.hbox(8)
	var ic := UIKit.icon(tex if tex else Data.icon(icon_id), 48)
	if not have: ic.modulate = Color(0, 0, 0, 0.55)
	h.add_child(ic)
	var v := UIKit.vbox(0)
	v.add_child(UIKit.label(name if have else "？？？", 18, UITheme.INK if have else UITheme.INK_SOFT))
	var l := UIKit.label(sub, 13, UITheme.INK_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(150, 0)
	v.add_child(l)
	h.add_child(v)
	p.add_child(h)
	return p

func _fish() -> void:
	var n := 0
	for f in Data.fish_list:
		var c: int = int(FishingManager.caught.get(f.id, 0))
		if c > 0: n += 1
		var seasons := "四季" if f.seasons == null else "".join(f.seasons.map(func(s): return Data.season_names[s]))
		var water = {"lake": "湖泊", "sea": "海邊", "secret": "秘密花園"}[f.water]
		content.add_child(_card("fish_" + f.id, f.name, "%s・%s・$%d" % [water, seasons, int(f.price)] if c > 0 else "尚未釣到", c > 0))
	title_label.text = "收藏圖鑑　魚類 %d/%d" % [n, Data.fish_list.size()]

func _collect() -> void:
	for t in Data.treasures:
		var have: bool = GameManager.collection.get(t, 0) > 0
		content.add_child(_card(t, Data.item_name(t), Data.item(t).desc if have else "在各地的閃光處挖掘", have))
	for id in ["glow_seed", "rusty_key", "letter"]:
		pass

func _food() -> void:
	for r in Data.recipe_list:
		var have: bool = CookingManager.known.get(r.id, false)
		var ing := []
		for i in r.ingredients: ing.append("%s×%d" % [Data.item_name(i[0]), int(i[1])])
		content.add_child(_card(r.id, r.name, "、".join(ing), have))

func _crops() -> void:
	for id in Data.crops:
		var c: Dictionary = Data.crops[id]
		var have: bool = int(GameManager.collection.get(id, 0)) > 0
		var ss := "".join(c.seasons.map(func(s): return Data.season_names[s]))
		content.add_child(_card(id, c.name, "%s季・%d天・$%d" % [ss, c.days, c.price], have))
